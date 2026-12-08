-- 1) Konum kaydı: istemci hareket ederken çağırır. Ani sıçramaları reddeder.
create or replace function public.pos_guncelle(p_char bigint, p_x real, p_z real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c record;
  v_adim real;
begin
  select x, z, dead into c from public.characters where id = p_char for update;
  if not found then return jsonb_build_object('ok', false, 'reason', 'Karakter bulunamadı.'); end if;
  if coalesce(c.dead, false) then return jsonb_build_object('ok', false, 'reason', 'Ölüyken hareket kaydedilmez.'); end if;

  -- tek çağrıda 20 metreden fazla sıçrama kabul edilmez (ışınlanma ayrı fonksiyonlarla yapılır)
  if c.x is not null and c.z is not null then
    v_adim := sqrt(power(c.x - p_x, 2) + power(c.z - p_z, 2));
    if v_adim > 20 then return jsonb_build_object('ok', false, 'reason', 'Konum sıçradı.'); end if;
  end if;

  update public.characters set x = p_x, z = p_z where id = p_char;
  return jsonb_build_object('ok', true);
end;
$$;

-- 2) Kutu alma / altın alma: mesafe artık sunucudaki kayıtlı konuma göre (OpenKO: sqrt(50) ≈ 7.07 m)
create or replace function public.loot_cop(p_char bigint, p_box bigint, p_idx integer, p_x real, p_z real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  b public.loot_boxes%rowtype;
  cx real;
  cz real;
begin
  select x, z into cx, cz from public.characters where id = p_char;
  if not found or cx is null then return jsonb_build_object('ok', false, 'reason', 'Konum bilinmiyor.'); end if;

  select * into b from public.loot_boxes where id = p_box for update;
  if not found or b.expires_at < now() then return jsonb_build_object('ok', false, 'reason', 'Sandık bulunamadı.'); end if;
  if sqrt(power(b.x - cx, 2) + power(b.z - cz, 2)) > 7.07 then return jsonb_build_object('ok', false, 'reason', 'Sandık çok uzakta.'); end if;
  if p_idx is null or p_idx < 0 or p_idx >= jsonb_array_length(b.items) then return jsonb_build_object('ok', false, 'reason', 'Geçersiz eşya.'); end if;

  update public.loot_boxes set items = items - p_idx where id = p_box;
  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.loot_take_num(p_char bigint, p_box bigint, p_num integer, p_x real, p_z real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  b public.loot_boxes%rowtype;
  cx real;
  cz real;
  v_idx integer;
  v_adet integer;
  v_slot integer;
begin
  select x, z into cx, cz from public.characters where id = p_char;
  if not found or cx is null then return jsonb_build_object('ok', false, 'reason', 'Konum bilinmiyor.'); end if;

  select * into b from public.loot_boxes where id = p_box for update;
  if not found or b.expires_at < now() then return jsonb_build_object('ok', false, 'reason', 'Sandık bulunamadı.'); end if;
  if sqrt(power(b.x - cx, 2) + power(b.z - cz, 2)) > 7.07 then return jsonb_build_object('ok', false, 'reason', 'Sandık çok uzakta.'); end if;

  if p_num = -1 then
    if b.gold <= 0 then return jsonb_build_object('ok', false, 'reason', 'Altın yok.'); end if;
    update public.characters set gold = gold + b.gold where id = p_char;
    update public.loot_boxes set gold = 0 where id = p_box;
    return jsonb_build_object('ok', true, 'gold', b.gold);
  end if;

  select (ord - 1)::integer, coalesce((elem->>'count')::integer, 1)
    into v_idx, v_adet
  from jsonb_array_elements(b.items) with ordinality as t(elem, ord)
  where (elem->>'num')::integer = p_num
  limit 1;
  if v_idx is null then return jsonb_build_object('ok', false, 'reason', 'Eşya sandıkta yok.'); end if;

  -- çanta yuvaları 14..41
  select s into v_slot from generate_series(14, 41) s
  where not exists (select 1 from public.inventory where char_id = p_char and slot = s)
  order by s limit 1;
  if v_slot is null then return jsonb_build_object('ok', false, 'reason', 'Envanter dolu.'); end if;

  insert into public.inventory (char_id, slot, item_num, count) values (p_char, v_slot, p_num, v_adet);
  update public.loot_boxes set items = items - v_idx where id = p_box;
  return jsonb_build_object('ok', true, 'slot', v_slot, 'count', v_adet);
end;
$$;
