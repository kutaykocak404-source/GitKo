create or replace function public.hesapla_ap(p_char bigint)
returns integer language sql stable as $$
  select greatest(1, round(
    (c.str + c.dex * 0.5) * coalesce(public.weapon_coef(c.class, public.esya_silah_kind(p_char)), 0.0001) * 10000
    + c.level * 2
  )::integer)
  from public.characters c where c.id = p_char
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

create or replace function public.stat_bilgi(p_char bigint)
returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'ok', true,
    'level', c.level, 'exp', c.exp, 'points', c.points, 'gold', c.gold,
    'hp', c.hp, 'max_hp', c.max_hp, 'mp', c.mp, 'max_mp', c.max_mp,
    'str', c.str, 'sta', c.sta, 'dex', c.dex, 'intel', c.intel, 'cha', c.cha,
    'class', c.class,
    'ability', jsonb_build_object(
      'str', c.str, 'sta', c.sta, 'dex', c.dex, 'intel', c.intel, 'cha', c.cha,
      'ap', public.hesapla_ap(p_char),
      'ac', public.hesapla_ac(p_char),
      'weight', 0, 'max_weight', (c.str + 50) * 30,
      'fire_r', 0, 'cold_r', 0, 'lightning_r', 0, 'magic_r', 0, 'curse_r', 0, 'poison_r', 0
    )
  )
  from public.characters c where c.id = p_char
$$;

grant execute on function public.hesapla_ap(bigint) to anon, authenticated;
grant execute on function public.hesapla_ac(bigint) to anon, authenticated;
grant execute on function public.stat_bilgi(bigint) to anon, authenticated;