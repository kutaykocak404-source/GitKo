-- Ganimet: düşen eşyalar hem yaratığın sid'i hem de drop_index (KO sItem = drop grubu) ile aranır.
-- KO verisinde bazı yaratıklarda drop grubu sid'den farklıdır (ör. Small bulcan sid 205, drop_index 200).
-- Aynı satır iki kez seçilmez: md.sid = any(array[sid, drop_index]) tek satır filtresidir.

create or replace function public.loot_roll(p_sid integer, p_zone text, p_x real, p_z real)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_di integer;
  v_items jsonb;
  v_gold integer;
  v_box bigint;
begin
  select coalesce(m.drop_index, p_sid), coalesce(m.money, 0)
    into v_di, v_gold
  from public.monsters m where m.sid = p_sid;

  if v_di is null then v_di := p_sid; end if;

  select coalesce(jsonb_agg(jsonb_build_object('num', md.item_num, 'name', i."name", 'count', 1) order by md.id), '[]'::jsonb)
    into v_items
  from public.monster_drops md
  join public.items i on i.num = md.item_num
  where md.sid = any (array[p_sid, v_di])
    and md.item_num > 0
    and random() * 10000 < md.chance * public.loot_carpan();

  if jsonb_array_length(v_items) = 0 and coalesce(v_gold, 0) <= 0 then
    return null;
  end if;

  insert into public.loot_boxes (zone, x, z, items, gold, expires_at)
  values (p_zone, p_x, p_z, v_items, coalesce(v_gold, 0), now() + interval '60 seconds')
  returning id into v_box;
  return v_box;
end;
$$;
