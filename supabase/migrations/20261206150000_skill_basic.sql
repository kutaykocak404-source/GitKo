-- skill_info: karakterin yetenek puanları ve sınıfı.
create or replace function public.skill_info(p_char bigint) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(
    (select jsonb_build_object('sinif', c."class", 'meslek', false) || coalesce(c.skill_points, '{}'::jsonb)
       from public.characters c where c.id = p_char),
    '{}'::jsonb)
$$;

-- skill_use: şimdilik sadece doğrudan hasar yetenekleri (magic.type1 = 1).
-- Hasar = (karakter gücü*0.6 + 0..9) * Hit% * AddDamage% ; ıska: hit_rate tutmazsa.
-- Buff (type1=4), iyileştirme (3) ve diğer tipler henüz desteklenmiyor.
create or replace function public.skill_use(p_char bigint, p_skill text, p_mob text, p_x real, p_z real, p_mx real, p_mz real)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  c_str integer; c_mp integer; c_dead boolean;
  mg record; mt record;
  mob_id bigint := nullif(p_mob, '')::bigint;
  base integer; dmg integer; mb_hp integer;
begin
  select str, mp, dead into c_str, c_mp, c_dead from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;
  if c_dead then return jsonb_build_object('ok', false, 'reason', 'ölü'); end if;

  select * into mg from public.magic where magic_num = nullif(p_skill, '')::integer;
  if not found then return jsonb_build_object('ok', false, 'reason', 'bilinmeyen yetenek'); end if;
  if mg.type1 <> 1 then return jsonb_build_object('ok', false, 'reason', 'bu yetenek henüz desteklenmiyor'); end if;

  select * into mt from public.magic_type1 where i_num = mg.magic_num;
  if not found then return jsonb_build_object('ok', false, 'reason', 'hasar verisi yok'); end if;

  if mob_id is null or not exists (select 1 from public.mob_instances where id = mob_id) then
    return jsonb_build_object('ok', false, 'reason', 'hedef yok');
  end if;

  if mg.msp > 0 and c_mp < mg.msp then
    return jsonb_build_object('ok', false, 'reason', 'Not enough MP/SP.');
  end if;
  if mg.msp > 0 then
    update public.characters set mp = mp - mg.msp where id = p_char returning mp into c_mp;
  end if;

  if random() * 100 >= mt.hit_rate then
    return jsonb_build_object('ok', true, 'hit', false, 'damage', 0, 'killed', false,
      'mob_hp', null, 'yansit', 0, 'dead', false, 'back', 0, 'mp', c_mp);
  end if;

  base := floor(c_str * 0.6 + random() * 10)::integer;
  dmg := greatest(1, floor(base * (mt.hit / 100.0) * (mt.add_damage / 100.0) * (mt.add_dmg_perc_to_npc / 100.0))::integer);

  update public.mob_instances set hp = hp - dmg where id = mob_id returning hp into mb_hp;
  if mb_hp <= 0 then
    delete from public.mob_instances where id = mob_id;
    return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', true,
      'mob_hp', 0, 'yansit', dmg, 'dead', true, 'back', 0, 'mp', c_mp);
  end if;

  return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', false,
    'mob_hp', mb_hp, 'yansit', dmg, 'dead', false, 'back', 0, 'mp', c_mp);
end;
$$;

grant execute on function public.skill_info(bigint) to anon, authenticated;
grant execute on function public.skill_use(bigint, text, text, real, real, real, real) to anon, authenticated;
