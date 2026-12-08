-- loot_roll: 1298 kurallari (OpenKO AIServer Npc.cpp ile ayni)
-- altin: taban paranin %70-100'u (rastgele), 32000 ust siniri
-- kutu: en fazla 6 esya (NPC_HAVE_ITEM_LIST)
-- sans hesabi, grup secimi, 60 saniye ve loot_carpan() degismez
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

  -- altin: taban paranin %70..%100'u (KO: myrand(70,100))
  v_gold := floor(coalesce(v_gold, 0) * (70 + floor(random() * 31)) / 100.0)::integer;
  if v_gold > 32000 then v_gold := 32000; end if;

  -- esyalar: en fazla 6 (KO: NPC_HAVE_ITEM_LIST)
  select coalesce(jsonb_agg(z.j order by z.id), '[]'::jsonb)
    into v_items
  from (
    select x.id, jsonb_build_object('num', x.num, 'name', i."name", 'count', 1) as j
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
    join public.items i on i.num = x.num
    order by x.id
    limit 6
  ) z;

  if jsonb_array_length(v_items) = 0 and coalesce(v_gold, 0) <= 0 then
    return null;
  end if;

  insert into public.loot_boxes (zone, x, z, items, gold, expires_at)
  values (p_zone, p_x, p_z, v_items, coalesce(v_gold, 0), now() + interval '60 seconds')
  returning id into v_box;
  return v_box;
end;
$$;
