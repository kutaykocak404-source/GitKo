-- Mob -> oyuncu hasar tavani: OpenKO GetFinalDamage
-- nMaxDamage = (int)(2.6 * mob sDamage); son hasar bu degeri asamaz.
-- Ornek: monsters.damage = 3 -> tavan 7.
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
  kademe text; hit_b integer; dmg integer; tavan integer;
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

  -- tavan: (int)(2.6 * sDamage)
  tavan := floor(2.6 * m_dmg)::integer;
  if dmg > tavan then dmg := tavan; end if;

  return jsonb_build_object('ok', true, 'hit', true, 'kademe', kademe, 'damage', greatest(0, dmg));
end;
$$;
