-- Yaratık → oyuncu hasarı ölçekleme. KO hasar değerleri (örn. 32000) ham haliyle çok yüksek.
-- Oran tek yerde: bölen değeri buradan değiştirilir (100 = hasar/100, en az 1).
create or replace function public.mob_hasar_olcek(p_hasar integer)
returns integer
language sql
immutable
as $$
  select greatest(1, round(p_hasar / 100.0))::integer
$$;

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
  select public.mob_hasar_olcek(m.damage) into m_dmg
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
