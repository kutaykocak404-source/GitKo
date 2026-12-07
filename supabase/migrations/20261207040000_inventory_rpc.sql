-- Envanter RPC'leri: inv_move (sürükle-bırak, kuşanma/çıkarma), inv_sirala (çantayı sırala), inv_destroy (çöpe at).
-- Slot düzeni: 0..13 kuşanma (ekipman), 14..41 çanta. Hepsi karakter durumunu (char_stats) döndürür, istemci onu okur.
-- Kural eksikleri (sonraki iş): sure/SURE_ONAY, eşya türüne göre kuşanma yuvası, sınıf/ırk kısıtı.

create or replace function public.inv_move(p_char bigint, p_from integer, p_to integer)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  a public.inventory%rowtype;
  b public.inventory%rowtype;
  v_lvl integer;
  v_req integer;
  b_var boolean;
begin
  if p_from is null or p_to is null or p_from = p_to then
    raise exception 'Geçersiz yuva.';
  end if;
  if p_from < 0 or p_from > 41 or p_to < 0 or p_to > 41 then
    raise exception 'Geçersiz yuva.';
  end if;

  select * into a from public.inventory where char_id = p_char and slot = p_from for update;
  if not found then raise exception 'Taşınacak eşya yok.'; end if;
  select * into b from public.inventory where char_id = p_char and slot = p_to for update;
  b_var := found;

  -- kuşanma: eşya seviye gereksinimini karşılamalı
  if p_to <= 13 then
    select coalesce(level, 1) into v_lvl from public.characters where id = p_char;
    select coalesce(req_level, 0) into v_req from public.items where num = a.item_num;
    if coalesce(v_req, 0) > coalesce(v_lvl, 1) then
      raise exception 'kuşanılamaz: seviye yetersiz';
    end if;
  end if;

  if not b_var then
    -- hedef boş
    update public.inventory set slot = p_to where id = a.id;
  elsif b.item_num = a.item_num and p_to > 13 and p_from > 13 then
    -- aynı eşya çantada: yığınla
    update public.inventory set count = count + a.count where id = b.id;
    delete from public.inventory where id = a.id;
  else
    -- takas (benzersiz slot kısıtı için geçici yuva -1)
    update public.inventory set slot = -1 where id = a.id;
    update public.inventory set slot = p_from where id = b.id;
    update public.inventory set slot = p_to where id = a.id;
  end if;

  return public.char_stats(p_char);
end;
$$;

create or replace function public.inv_destroy(p_char bigint, p_slot integer)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_slot < 0 or p_slot > 41 then raise exception 'Geçersiz yuva.'; end if;
  delete from public.inventory where char_id = p_char and slot = p_slot;
  return public.char_stats(p_char);
end;
$$;

create or replace function public.inv_sirala(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  -- çanta (14..41) öğelerini item_num sırasına göre baştan dizer; önce negatif yuvaya alınır (benzersizlik)
  update public.inventory set slot = -id
  where char_id = p_char and slot between 14 and 41;

  update public.inventory i set slot = s.yeni
  from (
    select id, 13 + row_number() over (order by item_num, id) as yeni
    from public.inventory
    where char_id = p_char and slot < 0
  ) s
  where i.id = s.id;

  return public.char_stats(p_char);
end;
$$;

grant execute on function public.inv_move(bigint, integer, integer) to anon, authenticated;
grant execute on function public.inv_destroy(bigint, integer) to anon, authenticated;
grant execute on function public.inv_sirala(bigint) to anon, authenticated;
