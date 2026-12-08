-- Oyuncu -> mob normal vurus: OpenKO 1298 formulu
-- Kaynak: Ebenezer User.cpp SetUserAbility (m_sTotalHit, m_fTotalHitRate), GetHitRate;
--         AIServer User.cpp GetDamage (mob hedefi: HitB, normal vurus). AI yolunda /3 YOK.
-- Varsayimlar:
--   * m_sItemHitrate = 1 (GitKo'da item isabet degeri yok)
--   * m_bAttackAmount = (100 + buff attack) / 100 (mevcut buff sistemi)
--   * GetACDamage (hedef silah direnci) bu asamada uygulanmaz: GitKo mobda silah direnci yok
--   * Skill ve mob->oyuncu saldirisi sonraki asamada

-- 1) Toplam vurus (m_sTotalHit): silah turune gore str (kol) veya dex (yay)
create or replace function public.oko_toplam_hit(p_char bigint)
returns integer
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  c_str integer; c_dex integer; c_lvl integer; c_class integer;
  b_str integer := 0; b_dex integer := 0;
  wkind integer; wkoef real; wdmg integer; s numeric;
begin
  select str, dex, level, class into c_str, c_dex, c_lvl, c_class
  from public.characters where id = p_char;
  if not found then return 0; end if;

  select coalesce(sum(coalesce((e.v->'stats'->>'str')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'dex')::integer, 0)), 0)
    into b_str, b_dex
  from jsonb_each((select buffs from public.characters where id = p_char)) as e(k, v)
  where (e.v->>'until')::bigint > floor(extract(epoch from now()))::bigint;

  wkind := public.esya_silah_kind(p_char);
  wkoef := coalesce(public.weapon_coef(c_class, wkind), 0.0001);
  wdmg  := public.esya_silah_damage(p_char);

  -- yay (81): dex ile; diger: str ile
  if coalesce(wkind, 11) = 81 then
    s := c_dex + b_dex;
  else
    s := c_str + b_str;
  end if;

  -- m_sTotalHit = 0.005*W*(s+40) + k*W*lvl*s + 3
  return floor(0.005 * wdmg * (s + 40) + wkoef * wdmg * c_lvl * s + 3)::integer;
end;
$$;

-- 2) Isabet olasiligi: GetHitRate oran tablosu (1298) -> hit olasiligi
create or replace function public.oko_isabet_olasiligi(p_rate numeric)
returns numeric
language sql
immutable
as $$
  select case
    when p_rate >= 5    then 0.98
    when p_rate >= 3    then 0.96
    when p_rate >= 2    then 0.94
    when p_rate >= 1.25 then 0.92
    when p_rate >= 0.8  then 0.90
    when p_rate >= 0.5  then 0.80
    when p_rate >= 0.33 then 0.70
    when p_rate >= 0.2  then 0.60
    else 0
  end
$$;

-- 3) mob_attack: vurus formulu OpenKO ile
create or replace function public.mob_attack(p_char bigint, p_mob bigint, p_x real, p_z real, p_mx real, p_mz real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c_dex integer; c_class integer; c_lvl integer;
  dmg integer; mb_hp integer;
  m_sid integer; m_zone text; m_x real; m_z real; m_exp integer;
  m_box bigint; m_gain integer; ek jsonb;
  m_ac integer; m_evade numeric;
  b_dex integer := 0; b_att integer := 0;
  fhit numeric; oran numeric; hit_b integer; vurus integer; toplam integer;
  ch_hitrate real;
begin
  select coalesce(sum(coalesce((e.v->'stats'->>'dex')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'attack')::integer, 100) - 100), 0)
    into b_dex, b_att
  from jsonb_each((select buffs from public.characters where id = p_char)) as e(k, v)
  where (e.v->>'until')::bigint > floor(extract(epoch from now()))::bigint;

  select dex, class, level into c_dex, c_class, c_lvl from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;

  select mi.sid, mi.zone, mi.x, mi.z, coalesce(m.exp, 0), coalesce(m.ac, 0), coalesce(m.evade_rate, 0)
    into m_sid, m_zone, m_x, m_z, m_exp, m_ac, m_evade
  from public.mob_instances mi left join public.monsters m on m.sid = mi.sid
  where mi.id = p_mob;
  if not found then return jsonb_build_object('ok', false, 'reason', 'hedef yok'); end if;

  -- m_fTotalHitRate = (1 + Hitrate * lvl * dex) * 1 (item) * 1 (ek)
  select hitrate into ch_hitrate from public.class_coefficient where class_id = coalesce(c_class, 101);
  fhit := 1 + coalesce(ch_hitrate, 0) * c_lvl * (c_dex + b_dex);
  oran := fhit / nullif(m_evade, 0);

  if oran is null or random() >= public.oko_isabet_olasiligi(oran) then
    return jsonb_build_object('ok', true, 'hit', false, 'damage', 0, 'killed', false,
      'mob_hp', null, 'yansit', 0, 'dead', false, 'back', 0);
  end if;

  -- m_sHitDamage (buff ile) ve HitB = Hit*200/(AC+240), tamsayi bolme
  toplam := public.oko_toplam_hit(p_char);
  toplam := floor(toplam * (100 + b_att) / 100.0)::integer;
  hit_b  := floor(toplam * 200.0 / (m_ac + 240))::integer;

  -- normal vurus: 0.85*HitB + 0.3*rastgele(0..HitB)
  vurus := floor(0.85 * hit_b + 0.3 * floor(random() * (hit_b + 1)))::integer;
  dmg   := greatest(0, vurus);

  update public.mob_instances set hp = hp - dmg where id = p_mob returning hp into mb_hp;

  if mb_hp <= 0 then
    m_box := public.loot_roll(m_sid, m_zone, m_x, m_z);
    m_gain := floor(m_exp * public.exp_carpan())::integer;
    delete from public.mob_instances where id = p_mob;
    perform public.quest_mob_kaydet(p_char, m_sid);
    ek := public.exp_ekle(p_char, m_gain);
    return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', true,
      'mob_hp', 0, 'yansit', dmg, 'dead', true, 'back', 0, 'box', m_box,
      'gained', m_gain, 'exp', ek->'exp', 'level', ek->'level', 'levelup', ek->'levelup', 'points', ek->'points');
  end if;

  return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', false,
    'mob_hp', mb_hp, 'yansit', dmg, 'dead', false, 'back', 0);
end;
$$;
