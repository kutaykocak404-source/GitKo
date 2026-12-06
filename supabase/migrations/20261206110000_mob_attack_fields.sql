-- İstemci applyHit() sonucunda hit / damage / killed alanlarını bekliyor (combat.js).
-- mob_attack bunları da döndürsün diye yeniden tanımlıyoruz; yansit / mob_dead alanları da korunur.

create or replace function public.mob_attack(p_char bigint, p_mob bigint, p_x real, p_z real, p_mx real, p_mz real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c_str integer;
  dmg integer;
  mb_hp integer;
begin
  select str into c_str from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;

  if not exists (select 1 from public.mob_instances where id = p_mob) then
    return jsonb_build_object('ok', false, 'reason', 'hedef yok');
  end if;

  dmg := greatest(1, floor(c_str * 0.6 + random() * 10))::integer;
  update public.mob_instances set hp = hp - dmg where id = p_mob returning hp into mb_hp;

  if mb_hp <= 0 then
    delete from public.mob_instances where id = p_mob;
    return jsonb_build_object(
      'ok', true, 'hit', true, 'damage', dmg, 'killed', true,
      'mob_hp', 0, 'yansit', dmg, 'dead', true, 'back', 0
    );
  end if;

  return jsonb_build_object(
    'ok', true, 'hit', true, 'damage', dmg, 'killed', false,
    'mob_hp', mb_hp, 'yansit', dmg, 'dead', false, 'back', 0
  );
end;
$$;

grant execute on function public.mob_attack(bigint, bigint, real, real, real, real) to anon, authenticated;
