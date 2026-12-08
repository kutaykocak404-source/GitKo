-- Mob -> oyuncu saldirisi: OpenKO 1298 formulu (AIServer Npc.cpp GetFinalDamage)
-- Atak = mob sHitRate (monsters.hit_rate), Savunma = oyuncu kacinmasi
-- Hit = mob sDamage (monsters.damage), Ac = oyuncu toplam AC
-- HitB = Hit*200/(Ac+240); GREAT: (0.3*rnd(0..HitB)+0.85*HitB)*3/2; SUCCESS/NORMAL: 0.3*rnd(0..HitB)+0.85*HitB
-- Bu fonksiyon hesap yapar; cagrildigi yer (mob AI dongusu) henuz baglanmadi.

-- Isabet kademesi (GetHitRate tablosu): 'G' great, 'S' success, 'N' normal, 'F' fail
create or replace function public.oko_isabet_kademe(p_rate numeric)
returns text
language plpgsql
volatile
as $$
declare
  r integer := 1 + floor(random() * 10000)::integer;
  g integer; s integer; n integer;
begin
  if p_rate >= 5 then g := 3500; s := 7500; n := 9800;
  elsif p_rate >= 3 then g := 2500; s := 6000; n := 9600;
  elsif p_rate >= 2 then g := 2000; s := 5000; n := 9400;
  elsif p_rate >= 1.25 then g := 1500; s := 4000; n := 9200;
  elsif p_rate >= 0.8 then g := 1000; s := 3000; n := 9000;
  elsif p_rate >= 0.5 then g := 800; s := 2500; n := 8000;
  elsif p_rate >= 0.33 then g := 600; s := 2000; n := 7000;
  elsif p_rate >= 0.2 then g := 400; s := 1500; n := 6000;
  else return 'F';
  end if;
  if r <= g then return 'G';
  elsif r <= s then return 'S';
  elsif r <= n then return 'N';
  end if;
  return 'F';
end;
$$;

-- Oyuncunun toplam AC'si: cc.ac * (seviye + esya AC toplami)  (OpenKO m_sTotalAc)
create or replace function public.oko_oyuncu_ac(p_char bigint)
returns integer
language sql
stable
security definer
set search_path = public
as $$
  select round(coalesce(cc.ac, 1) * (c.level + coalesce((
      select sum(coalesce(i.ac, 0))::integer
      from public.inventory inv join public.items i on i.num = inv.item_num
      where inv.char_id = p_char and inv.slot between 0 and 13), 0)))::integer
  from public.characters c
  left join public.class_coefficient cc on cc.class_id = c.class
  where c.id = p_char
$$;

-- Oyuncunun kacinma orani (m_fTotalEvasionRate): (1 + Evasionrate*lvl*dex) * 1 * 1
create or replace function public.oko_oyuncu_kacinma(p_char bigint)
returns numeric
language sql
stable
security definer
set search_path = public
as $$
  select (1 + coalesce(cc.evasionrate, 0) * c.level * (c.dex + coalesce((
      select sum(coalesce((e.v->'stats'->>'dex')::integer, 0))
      from jsonb_each(c.buffs) as e(k, v)
      where (e.v->>'until')::bigint > floor(extract(epoch from now()))::bigint), 0)))::numeric
  from public.characters c
  left join public.class_coefficient cc on cc.class_id = c.class
  where c.id = p_char
$$;

-- Mob -> oyuncu hasar hesabi. Donus: {hit, kademe, damage}
create or replace function public.oko_mob_saldir_hesap(p_char bigint, p_sid integer)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  m_hit numeric; m_dmg integer;
  p_ac integer; p_kac numeric;
  kademe text; hit_b integer; dmg integer;
begin
  select coalesce(hit_rate, 0), coalesce(damage, 0) into m_hit, m_dmg
  from public.monsters where sid = p_sid;
  if not found then return jsonb_build_object('ok', false, 'reason', 'mob yok'); end if;

  p_ac  := public.oko_oyuncu_ac(p_char);
  p_kac := public.oko_oyuncu_kacinma(p_char);
  if p_ac is null or p_kac is null then
    return jsonb_build_object('ok', false, 'reason', 'karakter yok');
  end if;

  kademe := public.oko_isabet_kademe(m_hit / nullif(p_kac, 0));
  if kademe = 'F' then
    return jsonb_build_object('ok', true, 'hit', false, 'kademe', 'F', 'damage', 0);
  end if;

  hit_b := floor(m_dmg * 200.0 / (p_ac + 240))::integer;
  if hit_b <= 0 then
    return jsonb_build_object('ok', true, 'hit', true, 'kademe', kademe, 'damage', 0);
  end if;

  dmg := floor(0.3 * floor(random() * (hit_b + 1)) + 0.85 * hit_b)::integer;
  if kademe = 'G' then
    dmg := floor(dmg * 3 / 2.0)::integer;
  end if;

  return jsonb_build_object('ok', true, 'hit', true, 'kademe', kademe, 'damage', greatest(0, dmg));
end;
$$;
