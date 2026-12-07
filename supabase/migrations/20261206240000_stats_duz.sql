-- İstemci statları üst düzeyde (str, sta, dex, intel, cha) bekliyor; ability içinde de kalsın.
create or replace function public.stat_bilgi(p_char bigint)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'ok', true,
    'level', c.level, 'exp', c.exp, 'points', c.points, 'gold', c.gold,
    'hp', c.hp, 'max_hp', c.max_hp, 'mp', c.mp, 'max_mp', c.max_mp,
    'str', c.str, 'sta', c.sta, 'dex', c.dex, 'intel', c.intel, 'cha', c.cha,
    'ability', jsonb_build_object('str', c.str, 'sta', c.sta, 'dex', c.dex, 'intel', c.intel, 'cha', c.cha)
  )
  from public.characters c where c.id = p_char
$$;
