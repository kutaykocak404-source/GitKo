-- Silah kendi damage değerini ekler. Formül:
--   AP = silah_damage + (str + dex*0.5) * weapon_coef * 10000

-- Kuşanılan silahların toplam damage'ı (slot 1 = ana el, slot 2 = sağ el / yay)
create or replace function public.esya_silah_damage(p_char bigint)
returns integer language sql stable as $$
  select coalesce(sum(
    coalesce(i.damage, 0)
    + case when inv.slot = 2 and coalesce(i.kind, 0) < 71 then 0   -- ikinci el yakın dövüş = kalkan, hasar katmaz
           else 0 end
  )::integer, 0)
  from public.inventory inv
  join public.items i on i.num = inv.item_num
  where inv.char_id = p_char
    and inv.slot in (1, 2)
    and coalesce(i.damage, 0) > 0
$$;

create or replace function public.hesapla_ap(p_char bigint)
returns integer language sql stable as $$
  select greatest(1, round(
    public.esya_silah_damage(p_char)
    + (c.str + c.dex * 0.5) * coalesce(public.weapon_coef(c.class, public.esya_silah_kind(p_char)), 0.0001) * 10000
    + c.level * 2
  )::integer)
  from public.characters c where c.id = p_char
$$;

-- mob_attack: silah damage + stat katsayısı
create or replace function public.mob_attack(p_char bigint, p_mob bigint, p_x real, p_z real, p_mx real, p_mz real)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  c_str integer; c_dex integer; c_class integer;
  dmg integer; mb_hp integer;
  m_sid integer; m_zone text; m_x real; m_z real; m_exp integer;
  m_box bigint; m_gain integer; ek jsonb;
  isabet numeric; wkoef real; wdmg integer;
  b_str integer := 0; b_dex integer := 0; b_att integer := 0;
  ch_hitrate real;
begin
  select coalesce(sum(coalesce((e.v->'stats'->>'str')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'dex')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'attack')::integer, 100) - 100), 0)
    into b_str, b_dex, b_att
  from jsonb_each((select buffs from public.characters where id = p_char)) as e(k, v)
  where (e.v->>'until')::bigint > floor(extract(epoch from now()))::bigint;

  select str, dex, class into c_str, c_dex, c_class from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;

  select mi.sid, mi.zone, mi.x, mi.z, coalesce(m.exp, 0) into m_sid, m_zone, m_x, m_z, m_exp
  from public.mob_instances mi left join public.monsters m on m.sid = mi.sid
  where mi.id = p_mob;
  if not found then return jsonb_build_object('ok', false, 'reason', 'hedef yok'); end if;

  select hitrate into ch_hitrate from public.class_coefficient where class_id = coalesce(c_class, 101);
  isabet := least(95, greatest(50, 50 + (c_dex + b_dex) * coalesce(ch_hitrate, 0.01) * 100));
  if random() * 100 >= isabet then
    return jsonb_build_object('ok', true, 'hit', false, 'damage', 0, 'killed', false,
      'mob_hp', null, 'yansit', 0, 'dead', false, 'back', 0);
  end if;

  wkoef := coalesce(public.weapon_coef(c_class, public.esya_silah_kind(p_char)), 0.0001);
  wdmg := public.esya_silah_damage(p_char);
  dmg := greatest(1, floor((wdmg + (c_str + b_str + (c_dex + b_dex) * 0.5) * wkoef * 10000 + random() * 10) * (100 + b_att) / 100.0))::integer;

  update public.mob_instances set hp = hp - dmg where id = p_mob returning hp into mb_hp;

  if mb_hp <= 0 then
    m_box := public.loot_roll(m_sid, m_zone, m_x, m_z);
    m_gain := floor(m_exp * public.exp_carpan())::integer;
    delete from public.mob_instances where id = p_mob;
    ek := public.exp_ekle(p_char, m_gain);
    return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', true,
      'mob_hp', 0, 'yansit', dmg, 'dead', true, 'back', 0, 'box', m_box,
      'gained', m_gain, 'exp', ek->'exp', 'level', ek->'level', 'levelup', ek->'levelup', 'points', ek->'points');
  end if;

  return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', false,
    'mob_hp', mb_hp, 'yansit', dmg, 'dead', false, 'back', 0);
end;
$$;

grant execute on function public.mob_attack(bigint, bigint, real, real, real, real) to anon, authenticated;
grant execute on function public.esya_silah_damage(bigint) to anon, authenticated;

-- skill_use type1=1 de silah damage dahil olsun
drop function if exists public.skill_use(bigint, text, text, real, real, real, real, bigint);
create or replace function public.skill_use(p_char bigint, p_skill text, p_mob text, p_x real, p_z real, p_mx real, p_mz real, p_target bigint default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  c_str integer; c_dex integer; c_int integer; c_mp integer; c_dead boolean; c_class integer;
  mg record; mt record; mb record;
  mob_id bigint := nullif(p_mob, '')::bigint;
  base numeric; dmg integer; mb_hp integer;
  m_sid integer; m_zone text; m_x real; m_z real; m_exp integer;
  m_box bigint; m_gain integer; ek jsonb;
  b_until bigint;
  cd_ready timestamptz; cd_sn numeric;
  t_char bigint; t_dead boolean;
  b_str integer := 0; b_dex integer := 0; b_int integer := 0; b_att integer := 0;
  isabet numeric; wkoef real; ch_hitrate real; wdmg integer;
begin
  select str, dex, intel, mp, dead, class into c_str, c_dex, c_int, c_mp, c_dead, c_class
  from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;
  if c_dead then return jsonb_build_object('ok', false, 'reason', 'ölü'); end if;

  select * into mg from public.magic where magic_num = nullif(p_skill, '')::integer;
  if not found then return jsonb_build_object('ok', false, 'reason', 'bilinmeyen yetenek'); end if;

  select ready_at into cd_ready from public.skill_cooldowns where char_id = p_char and skill = mg.magic_num;
  if found and cd_ready > now() then
    return jsonb_build_object('ok', false, 'reason', 'Cool time', 'hazir', floor(extract(epoch from cd_ready)));
  end if;
  cd_sn := coalesce(mg.re_cast_time, 0) / 10.0;

  select coalesce(sum(coalesce((e.v->'stats'->>'str')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'dex')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'intel')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'attack')::integer, 100) - 100), 0)
    into b_str, b_dex, b_int, b_att
  from jsonb_each((select buffs from public.characters where id = p_char)) as e(k, v)
  where (e.v->>'until')::bigint > floor(extract(epoch from now()))::bigint;

  if mg.type1 = 4 then
    select * into mb from public.magic_type4 where inum = mg.magic_num;
    if not found then return jsonb_build_object('ok', false, 'reason', 'buff verisi yok'); end if;
    if mb.duration <= 0 then return jsonb_build_object('ok', false, 'reason', 'buff süresi yok'); end if;
    t_char := coalesce(p_target, p_char);
    if t_char <> p_char then
      select dead into t_dead from public.characters where id = t_char;
      if not found or t_dead then return jsonb_build_object('ok', false, 'reason', 'hedef yok'); end if;
    end if;
    if mg.msp > 0 and c_mp < mg.msp then
      return jsonb_build_object('ok', false, 'reason', 'Not enough MP/SP.');
    end if;
    if mg.msp > 0 then
      update public.characters set mp = mp - mg.msp where id = p_char returning mp into c_mp;
    end if;
    if cd_sn > 0 then
      insert into public.skill_cooldowns (char_id, skill, ready_at)
      values (p_char, mg.magic_num, now() + make_interval(secs => cd_sn))
      on conflict (char_id, skill) do update set ready_at = excluded.ready_at;
    end if;
    b_until := floor(extract(epoch from now()) + mb.duration)::bigint;
    update public.characters
       set buffs = coalesce(buffs, '{}'::jsonb) || jsonb_build_object(
             'skill_' || mg.magic_num,
             jsonb_build_object('skill', mg.magic_num, 'ad', mg.en_name, 'until', b_until,
                                'stats', jsonb_build_object('attack', mb.attack, 'magic_attack', mb.magic_attack,
                                                            'max_hp', mb.max_hp, 'str', mb.str, 'sta', mb.sta,
                                                            'dex', mb.dex, 'intel', mb.intel, 'speed', mb.speed,
                                                            'attack_speed', mb.attack_speed)))
     where id = t_char;
    return jsonb_build_object('ok', true, 'buff', true, 'kendine', t_char = p_char, 'hedef', t_char, 'skill', mg.magic_num,
                              'until', b_until, 'mp', c_mp, 'hiz', mb.speed, 'sure', mb.duration, 'bekleme', cd_sn);
  end if;

  if mg.type1 <> 1 then return jsonb_build_object('ok', false, 'reason', 'bu yetenek henüz desteklenmiyor'); end if;

  select * into mt from public.magic_type1 where i_num = mg.magic_num;
  if not found then return jsonb_build_object('ok', false, 'reason', 'hasar verisi yok'); end if;
  if mob_id is null then return jsonb_build_object('ok', false, 'reason', 'hedef yok'); end if;
  select mi.sid, mi.zone, mi.x, mi.z, coalesce(m.exp, 0) into m_sid, m_zone, m_x, m_z, m_exp
  from public.mob_instances mi left join public.monsters m on m.sid = mi.sid
  where mi.id = mob_id;
  if not found then return jsonb_build_object('ok', false, 'reason', 'hedef yok'); end if;

  if mg.msp > 0 and c_mp < mg.msp then
    return jsonb_build_object('ok', false, 'reason', 'Not enough MP/SP.');
  end if;
  if mg.msp > 0 then
    update public.characters set mp = mp - mg.msp where id = p_char returning mp into c_mp;
  end if;
  if cd_sn > 0 then
    insert into public.skill_cooldowns (char_id, skill, ready_at)
    values (p_char, mg.magic_num, now() + make_interval(secs => cd_sn))
    on conflict (char_id, skill) do update set ready_at = excluded.ready_at;
  end if;

  select hitrate into ch_hitrate from public.class_coefficient where class_id = coalesce(c_class, 101);
  isabet := least(99, greatest(30, mt.hit_rate * (1 + (c_dex + b_dex) * coalesce(ch_hitrate, 0.01))));
  if random() * 100 >= isabet then
    return jsonb_build_object('ok', true, 'hit', false, 'damage', 0, 'killed', false,
      'mob_hp', null, 'yansit', 0, 'dead', false, 'back', 0, 'mp', c_mp, 'bekleme', cd_sn);
  end if;

  wkoef := coalesce(public.weapon_coef(c_class, public.esya_silah_kind(p_char)), 0.0001);
  wdmg := public.esya_silah_damage(p_char);
  base := wdmg + ((c_str + b_str) + (c_int + b_int) * 0.5 + (c_dex + b_dex) * 0.5) * wkoef * 10000 + random() * 10;
  dmg := greatest(1, floor(base * (mt.hit / 100.0) * (mt.add_damage / 100.0) * (mt.add_dmg_perc_to_npc / 100.0) * (100 + b_att) / 100.0)::integer);

  update public.mob_instances set hp = hp - dmg where id = mob_id returning hp into mb_hp;
  if mb_hp <= 0 then
    m_box := public.loot_roll(m_sid, m_zone, coalesce(nullif(p_mx, 0), m_x), coalesce(nullif(p_mz, 0), m_z));
    m_gain := floor(m_exp * public.exp_carpan())::integer;
    delete from public.mob_instances where id = mob_id;
    ek := public.exp_ekle(p_char, m_gain);
    return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', true,
      'mob_hp', 0, 'yansit', dmg, 'dead', true, 'back', 0, 'mp', c_mp, 'box', m_box, 'bekleme', cd_sn,
      'gained', m_gain, 'exp', ek->'exp', 'level', ek->'level', 'levelup', ek->'levelup', 'points', ek->'points');
  end if;

  return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', false,
    'mob_hp', mb_hp, 'yansit', dmg, 'dead', false, 'back', 0, 'mp', c_mp, 'bekleme', cd_sn);
end;
$$;

grant execute on function public.skill_use(bigint, text, text, real, real, real, real, bigint) to anon, authenticated;
