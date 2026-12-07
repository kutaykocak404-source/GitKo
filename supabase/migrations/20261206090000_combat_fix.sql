-- Savaş yönleri düzeltildi (istemci sözleşmesine göre):
--   mob_attack : oyuncu mob'a vurur -> yansit (mob'a verilen hasar), mob_hp, dead (mob öldü mü)
--   mob_strike : mob oyuncuya vurur  -> back (oyuncunun aldığı hasar), hp, mp, dead (oyuncu öldü mü)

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
    return jsonb_build_object('ok', true, 'yansit', dmg, 'mob_hp', 0, 'dead', true, 'back', 0);
  end if;
  return jsonb_build_object('ok', true, 'yansit', dmg, 'mob_hp', mb_hp, 'dead', false, 'back', 0);
end;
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
  select m.damage into m_dmg
  from public.mob_instances mi join public.monsters m on m.sid = mi.sid
  where mi.id = p_mob;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Mob bulunamadı.'); end if;

  update public.characters set hp = greatest(0, hp - m_dmg) where id = p_char returning hp, mp into c_hp, c_mp;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Karakter bulunamadı.'); end if;

  return jsonb_build_object('ok', true, 'back', m_dmg, 'hp', c_hp, 'mp', c_mp, 'dead', c_hp <= 0);
end;
$$;

grant execute on function
  public.mob_attack(bigint, bigint, real, real, real, real),
  public.mob_strike(bigint, bigint)
to anon, authenticated;
