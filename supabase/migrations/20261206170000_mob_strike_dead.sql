-- mob_strike: can 0 olunca karakter dead = true olarak kaydedilir (sayfa yenilenince ölüm durumu korunsun).
create or replace function public.mob_strike(p_char bigint, p_mob bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  m_dmg integer;
  c_hp integer;
  c_mp integer;
begin
  select m.damage into m_dmg
  from public.mob_instances mi join public.monsters m on m.sid = mi.sid
  where mi.id = p_mob;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Mob bulunamadı.'); end if;

  update public.characters
     set hp = greatest(0, hp - m_dmg),
         dead = (greatest(0, hp - m_dmg) <= 0)
   where id = p_char
  returning hp, mp into c_hp, c_mp;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Karakter bulunamadı.'); end if;

  return jsonb_build_object('ok', true, 'back', m_dmg, 'hp', c_hp, 'mp', c_mp, 'dead', c_hp <= 0);
end;
$$;

grant execute on function public.mob_strike(bigint, bigint) to anon, authenticated;
