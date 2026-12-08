create or replace function public.hesapla_max_mp(p_level integer, p_int integer, p_sta integer, p_class integer)
returns integer language sql stable as $$
  select greatest(1, round(
    60 + p_level * 5
    + case
        when coalesce(c.mp, 0) > 0 then p_int * p_level * c.mp * 500
        when coalesce(c.sp, 0) > 0 then p_sta * p_level * c.sp * 500
        else 0
      end
  )::integer)
  from (select 1) _ left join public.class_coefficient c on c.class_id = coalesce(p_class, 101)
$$;

drop function if exists public.hesapla_max_mp(integer, integer, integer);

create or replace function public.kar_max_hp_yenile()
returns trigger language plpgsql as $$
begin
  new.max_hp := public.hesapla_max_hp(new.level, new.sta, new.class);
  new.max_mp := public.hesapla_max_mp(new.level, new.intel, new.sta, new.class);
  new.hp := least(new.hp, new.max_hp);
  new.mp := least(new.mp, new.max_mp);
  return new;
end;
$$;

update public.characters
   set max_hp = public.hesapla_max_hp(level, sta, class),
       max_mp = public.hesapla_max_mp(level, intel, sta, class);
