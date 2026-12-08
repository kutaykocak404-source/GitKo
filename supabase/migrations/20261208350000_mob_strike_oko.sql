-- mob_strike: mob -> oyuncu hasari OpenKO formulu ile (oko_mob_saldir_hesap)
-- Eski: mob_hasar_olcek(monsters.damage). Donus alanlari ayni: ok, back, hp, mp, dead.
-- Isabet olmazsa back = 0.
create or replace function public.mob_strike(p_char bigint, p_mob bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $function$
declare
  m_sid integer;
  hesap jsonb;
  m_dmg integer;
  c_hp integer;
  c_mp integer;
begin
  select mi.sid into m_sid from public.mob_instances mi where mi.id = p_mob;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Mob bulunamadı.'); end if;

  hesap := public.oko_mob_saldir_hesap(p_char, m_sid);
  if not coalesce((hesap->>'ok')::boolean, false) then
    return jsonb_build_object('ok', false, 'mesaj', hesap->>'reason');
  end if;
  m_dmg := coalesce((hesap->>'damage')::integer, 0);

  update public.characters
     set hp = greatest(0, hp - m_dmg),
         dead = (greatest(0, hp - m_dmg) <= 0)
   where id = p_char
  returning hp, mp into c_hp, c_mp;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Karakter bulunamadı.'); end if;

  return jsonb_build_object('ok', true, 'back', m_dmg, 'hit', hesap->'hit', 'kademe', hesap->>'kademe',
                            'hp', c_hp, 'mp', c_mp, 'dead', c_hp <= 0);
end;
$function$;
