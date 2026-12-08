-- Oyuncu -> oyuncu (PvP) normal vurus: OpenKO 1298 Ebenezer User.cpp GetDamage + GetACDamage
-- Akis: temp_hit_B = toplam*(attackAmount)*200/100 / (hedef AC + 240)
--       isabet: GetHitRate(saldiran isabet / hedef kacinma)
--       hasar : 0.85*B + 0.3*rastgele(0..B)
--       GetACDamage: sag (slot 6) ve sol (slot 8) silah grubuna gore hedefin direnci: hasar -= hasar*R/200
--       sonuc: hasar / 3
-- Element (GetMagicDamage) bu fonksiyonda YOK.
-- Silah grubu: kind/10 -> 1 hancer(dagger_ac), 2 kilic(sword_ac), 3 balta(axe_ac),
--              4 mace/club(mace_ac), 5 mizrak(spear_ac), 8 yay(bow_ac). 6 pole, 7 staff: direnc yok.

-- Saldiranin isabet degeri (m_fTotalHitRate): (1 + Hitrate*lvl*dex) * 1 * 1
create or replace function public.oko_oyuncu_isabet(p_char bigint)
returns numeric
language sql
stable
security definer
set search_path = public
as $$
  select (1 + coalesce(cc.hitrate, 0) * c.level * (c.dex + coalesce((
      select sum(coalesce((e.v->'stats'->>'dex')::integer, 0))
      from jsonb_each(c.buffs) as e(k, v)
      where (e.v->>'until')::bigint > floor(extract(epoch from now()))::bigint), 0)))::numeric
  from public.characters c
  left join public.class_coefficient cc on cc.class_id = c.class
  where c.id = p_char
$$;

-- Hedefin silah direnci toplamlari (worn slot 0..13)
create or replace function public.oko_oyuncu_direnc(p_char bigint)
returns table(dagger integer, sword integer, axe integer, mace integer, spear integer, bow integer)
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(sum(i.dagger_ac), 0)::integer, coalesce(sum(i.sword_ac), 0)::integer,
         coalesce(sum(i.axe_ac), 0)::integer, coalesce(sum(i.mace_ac), 0)::integer,
         coalesce(sum(i.spear_ac), 0)::integer, coalesce(sum(i.bow_ac), 0)::integer
  from public.inventory inv join public.items i on i.num = inv.item_num
  where inv.char_id = p_char and inv.slot between 0 and 13
$$;

-- PvP hasar: donus {hit, kademe, damage}
create or replace function public.oko_pvp_hasar(p_att bigint, p_tgt bigint)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  b_att integer := 0;
  fhit numeric; kac numeric; tac integer; kademe text;
  tot integer; bb integer; dmg integer;
  kind6 integer; kind8 integer;
  r record;
  rd integer;
begin
  -- saldiranin buff saldiri yuzdesi (m_bAttackAmount)
  select coalesce(sum(coalesce((e.v->'stats'->>'attack')::integer, 100) - 100), 0) into b_att
  from public.characters c, jsonb_each(c.buffs) as e(k, v)
  where c.id = p_att and (e.v->>'until')::bigint > floor(extract(epoch from now()))::bigint;

  if not exists (select 1 from public.characters where id = p_att) then
    return jsonb_build_object('ok', false, 'reason', 'saldiran yok');
  end if;
  if not exists (select 1 from public.characters where id = p_tgt) then
    return jsonb_build_object('ok', false, 'reason', 'hedef yok');
  end if;

  fhit := public.oko_oyuncu_isabet(p_att);
  kac  := public.oko_oyuncu_kacinma(p_tgt);
  kademe := public.oko_isabet_kademe(fhit / nullif(kac, 0));
  if kademe = 'F' then
    return jsonb_build_object('ok', true, 'hit', false, 'kademe', 'F', 'damage', 0);
  end if;

  -- temp_hit_B = (toplam * attackAmount * 200/100) / (AC + 240)
  tot := floor(public.oko_toplam_hit(p_att) * (100 + b_att) / 100.0)::integer;
  tac := public.oko_oyuncu_ac(p_tgt);
  bb  := floor(tot * 200.0 / (tac + 240))::integer;
  if bb <= 0 then
    return jsonb_build_object('ok', true, 'hit', true, 'kademe', kademe, 'damage', 0);
  end if;

  -- normal vurus: 0.85*B + 0.3*rastgele(0..B)
  dmg := floor(0.85 * bb + 0.3 * floor(random() * (bb + 1)))::integer;

  -- GetACDamage: saldiranin sag (6) ve sol (8) elindeki silah grubuna gore hedef direnci
  select coalesce(max(case when inv.slot = 6 then i.kind end), 0),
         coalesce(max(case when inv.slot = 8 then i.kind end), 0)
    into kind6, kind8
  from public.inventory inv join public.items i on i.num = inv.item_num
  where inv.char_id = p_att and inv.slot in (6, 8);

  select * into r from public.oko_oyuncu_direnc(p_tgt);
  foreach rd in array array[
      case when kind6 / 10 = 1 then r.dagger when kind6 / 10 = 2 then r.sword
           when kind6 / 10 = 3 then r.axe when kind6 / 10 = 4 then r.mace
           when kind6 / 10 = 5 then r.spear when kind6 / 10 = 8 then r.bow else 0 end,
      case when kind8 / 10 = 1 then r.dagger when kind8 / 10 = 2 then r.sword
           when kind8 / 10 = 3 then r.axe when kind8 / 10 = 4 then r.mace
           when kind8 / 10 = 5 then r.spear when kind8 / 10 = 8 then r.bow else 0 end
    ] loop
    dmg := dmg - floor(dmg * rd / 200.0)::integer;
  end loop;

  -- son: /3
  dmg := floor(dmg / 3.0)::integer;

  return jsonb_build_object('ok', true, 'hit', true, 'kademe', kademe, 'damage', greatest(0, dmg));
end;
$$;
