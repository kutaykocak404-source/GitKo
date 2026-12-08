-- KO slot numaralandırması: 6=ana silah, 7=kalkan/yay. Daha önce 1,2 yanlıştı.

create or replace function public.esya_silah_kind(p_char bigint)
returns integer language sql stable as $$
  select i.kind
  from public.inventory inv
  join public.items i on i.num = inv.item_num
  where inv.char_id = p_char and inv.slot in (6, 7)
  order by inv.slot limit 1
$$;

create or replace function public.esya_silah_damage(p_char bigint)
returns integer language sql stable as $$
  select coalesce(sum(coalesce(i.damage, 0))::integer, 0)
  from public.inventory inv
  join public.items i on i.num = inv.item_num
  where inv.char_id = p_char
    and inv.slot in (6, 7)
    and coalesce(i.damage, 0) > 0
$$;

create or replace function public.hesapla_ac(p_char bigint)
returns integer language sql stable as $$
  select greatest(0, round(
    c.sta * cc.ac * 10 + c.level
    + coalesce((select sum(coalesce((i.ac)::integer, 0))
                from public.inventory inv join public.items i on i.num = inv.item_num
                where inv.char_id = p_char and inv.slot between 0 and 13), 0)
  )::integer)
  from public.characters c
  left join public.class_coefficient cc on cc.class_id = c.class
  where c.id = p_char
$$;
