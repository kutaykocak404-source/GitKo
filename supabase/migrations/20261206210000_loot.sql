-- Ganimet: mob ölünce monster_drops'tan şans hesabı yapılır, sandık (loot_boxes) oluşur.
-- Şans çarpanı TEST içindir: loot_carpan() değeri değiştirilerek ayarlanır (1.0 = KO oranı).
-- monster_drops.chance değerinin 10000 üzerinden olduğu varsayılır (KO sPersent).

alter table public.loot_boxes add column if not exists x real;
alter table public.loot_boxes add column if not exists z real;
alter table public.loot_boxes add column if not exists items jsonb not null default '[]'::jsonb;
alter table public.loot_boxes add column if not exists gold integer not null default 0;

create or replace function public.loot_carpan()
returns real
language sql
immutable
as $$ select 3.0::real $$;

-- Mob (sid) için sandık üretir; hiç eşya / altın yoksa null döner.
create or replace function public.loot_roll(p_sid integer, p_zone text, p_x real, p_z real)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_items jsonb;
  v_gold integer;
  v_box bigint;
begin
  select coalesce(jsonb_agg(jsonb_build_object('num', md.item_num, 'name', i."name", 'count', 1) order by md.id), '[]'::jsonb)
    into v_items
  from public.monster_drops md
  join public.items i on i.num = md.item_num
  where md.sid = p_sid
    and md.item_num > 0
    and random() * 10000 < md.chance * public.loot_carpan();

  select coalesce(m.money, 0) into v_gold from public.monsters m where m.sid = p_sid;

  if jsonb_array_length(v_items) = 0 and coalesce(v_gold, 0) <= 0 then
    return null;
  end if;

  insert into public.loot_boxes (zone, x, z, items, gold, expires_at)
  values (p_zone, p_x, p_z, v_items, coalesce(v_gold, 0), now() + interval '60 seconds')
  returning id into v_box;
  return v_box;
end;
$$;

-- mob_attack: ölümde sandık üretir ve yanıta 'box' (sandık kimliği) ekler.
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
  m_sid integer;
  m_zone text;
  m_x real;
  m_z real;
  m_box bigint;
begin
  select str into c_str from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;

  select sid, zone, x, z into m_sid, m_zone, m_x, m_z from public.mob_instances where id = p_mob;
  if not found then
    return jsonb_build_object('ok', false, 'reason', 'hedef yok');
  end if;

  dmg := greatest(1, floor(c_str * 0.6 + random() * 10))::integer;
  update public.mob_instances set hp = hp - dmg where id = p_mob returning hp into mb_hp;

  if mb_hp <= 0 then
    m_box := public.loot_roll(m_sid, m_zone, m_x, m_z);
    delete from public.mob_instances where id = p_mob;
    return jsonb_build_object(
      'ok', true, 'hit', true, 'damage', dmg, 'killed', true,
      'mob_hp', 0, 'yansit', dmg, 'dead', true, 'back', 0, 'box', m_box
    );
  end if;

  return jsonb_build_object(
    'ok', true, 'hit', true, 'damage', dmg, 'killed', false,
    'mob_hp', mb_hp, 'yansit', dmg, 'dead', false, 'back', 0
  );
end;
$$;

grant execute on function public.mob_attack(bigint, bigint, real, real, real, real) to anon, authenticated;

-- Sandıktan eşya / altın alma. p_num = -1 altın. Oyuncu sandığa en fazla 8 m uzakta olmalı.
create or replace function public.loot_take_num(p_char bigint, p_box bigint, p_num integer, p_x real, p_z real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  b public.loot_boxes%rowtype;
  v_idx integer;
  v_slot integer;
begin
  select * into b from public.loot_boxes where id = p_box for update;
  if not found or b.expires_at < now() then return jsonb_build_object('ok', false, 'reason', 'Sandık bulunamadı.'); end if;
  if sqrt(power(b.x - p_x, 2) + power(b.z - p_z, 2)) > 8 then return jsonb_build_object('ok', false, 'reason', 'Sandık çok uzakta.'); end if;

  if p_num = -1 then
    if b.gold <= 0 then return jsonb_build_object('ok', false, 'reason', 'Altın yok.'); end if;
    update public.characters set gold = gold + b.gold where id = p_char;
    update public.loot_boxes set gold = 0 where id = p_box;
    return jsonb_build_object('ok', true, 'gold', b.gold);
  end if;

  select (ord - 1)::integer into v_idx
  from jsonb_array_elements(b.items) with ordinality as t(elem, ord)
  where (elem->>'num')::integer = p_num
  limit 1;
  if v_idx is null then return jsonb_build_object('ok', false, 'reason', 'Eşya sandıkta yok.'); end if;

  -- çanta yuvaları 14..41
  select s into v_slot from generate_series(14, 41) s
  where not exists (select 1 from public.inventory where char_id = p_char and slot = s)
  order by s limit 1;
  if v_slot is null then return jsonb_build_object('ok', false, 'reason', 'Envanter dolu.'); end if;

  insert into public.inventory (char_id, slot, item_num, count) values (p_char, v_slot, p_num, 1);
  update public.loot_boxes set items = items - v_idx where id = p_box;
  return jsonb_build_object('ok', true, 'slot', v_slot);
end;
$$;

grant execute on function public.loot_take_num(bigint, bigint, integer, real, real) to anon, authenticated;

-- Sandıktan eşya çöpe atma (p_idx: sandıktaki sıra numarası).
create or replace function public.loot_cop(p_char bigint, p_box bigint, p_idx integer, p_x real, p_z real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  b public.loot_boxes%rowtype;
begin
  select * into b from public.loot_boxes where id = p_box for update;
  if not found or b.expires_at < now() then return jsonb_build_object('ok', false, 'reason', 'Sandık bulunamadı.'); end if;
  if sqrt(power(b.x - p_x, 2) + power(b.z - p_z, 2)) > 8 then return jsonb_build_object('ok', false, 'reason', 'Sandık çok uzakta.'); end if;
  if p_idx is null or p_idx < 0 or p_idx >= jsonb_array_length(b.items) then return jsonb_build_object('ok', false, 'reason', 'Geçersiz eşya.'); end if;
  update public.loot_boxes set items = items - p_idx where id = p_box;
  return jsonb_build_object('ok', true);
end;
$$;

grant execute on function public.loot_cop(bigint, bigint, integer, real, real) to anon, authenticated;
