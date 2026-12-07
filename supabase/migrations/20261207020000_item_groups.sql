-- KO grup kodları: monster_drops.item_num < 100000 ise bu bir eşya grubu kodudur (K_MONSTER_ITEM iItemNN).
-- Grup kodu düştüğünde gruptan rastgele bir eşya seçilir (KO davranışı varsayımı).
-- item_groups tablosu KO'nun ITEM_GROUP verisinden doldurulacak: (group_code, item_num) satırları.

create table if not exists public.item_groups (
  group_code integer not null,
  item_num integer not null,
  primary key (group_code, item_num)
);

alter table public.item_groups enable row level security;
drop policy if exists "item_groups_read" on public.item_groups;
create policy "item_groups_read" on public.item_groups for select using (true);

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

  select coalesce(jsonb_agg(jsonb_build_object('num', x.num, 'name', i."name", 'count', 1) order by x.id), '[]'::jsonb)
    into v_items
  from (
    select d.id,
           case when d.item_num < 100000
                then (select ig.item_num from public.item_groups ig
                      where ig.group_code = d.item_num order by random() limit 1)
                else d.item_num
           end as num
    from public.monster_drops d
    where d.sid = any (array[p_sid, v_di])
      and d.item_num > 0
      and random() * 10000 < d.chance * public.loot_carpan()
  ) x
  join public.items i on i.num = x.num;

  if jsonb_array_length(v_items) = 0 and coalesce(v_gold, 0) <= 0 then
    return null;
  end if;

  insert into public.loot_boxes (zone, x, z, items, gold, expires_at)
  values (p_zone, p_x, p_z, v_items, coalesce(v_gold, 0), now() + interval '60 seconds')
  returning id into v_box;
  return v_box;
end;
$$;
