-- KO dual-wield: slot 6 = sağ el, slot 8 = sol el (dagger ikilisi).
-- Kind 11 = dagger (jamadar). Diğer silah kindleri KO standardı.

create or replace function public.esya_silah_kind(p_char bigint)
returns integer language sql stable as $$
  select i.kind
  from public.inventory inv
  join public.items i on i.num = inv.item_num
  where inv.char_id = p_char and inv.slot in (6, 8) and coalesce(i.damage, 0) > 0
  order by i.damage desc limit 1
$$;

create or replace function public.esya_silah_damage(p_char bigint)
returns integer language sql stable as $$
  select coalesce(sum(coalesce(i.damage, 0))::integer, 0)
  from public.inventory inv
  join public.items i on i.num = inv.item_num
  where inv.char_id = p_char
    and inv.slot in (6, 8)
    and coalesce(i.damage, 0) > 0
$$;

-- Kind eşlemesi: KO'nun bu kurulumunda 11 = dagger
create or replace function public.weapon_coef(p_class integer, p_kind integer)
returns real language sql stable as $$
  select case coalesce(p_kind, 11)
    when 1  then c.short_sword
    when 11 then c.jamadar         -- dagger (Shard, Stiletto vb.)
    when 21 then c.sword
    when 31 then c.axe
    when 41 then c.club
    when 51 then c.spear
    when 61 then c.pole
    when 71 then c.staff
    when 81 then c.bow
    else c.jamadar                 -- belirsizse varsayılan dagger
  end
  from public.class_coefficient c
  where c.class_id = coalesce(p_class, 101)
$$;
