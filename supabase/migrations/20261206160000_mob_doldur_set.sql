-- mob_doldur_hepsi: küme tabanlı yeniden yazım. Her aktif spawn noktası için (count - mevcut) kadar yaratık ekler.
create or replace function public.mob_doldur_hepsi()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  eklenen integer;
begin
  with mevcut as (
    select spawner_id, count(*)::integer as n
    from public.mob_instances
    where spawner_id is not null
    group by spawner_id
  ),
  ihtiyac as (
    select s.id as spawner_id, s.zone, s.sid, s.x, s.z, s.radius,
           greatest(s.count - coalesce(m.n, 0), 0) as eksik, mo.max_hp
    from public.spawners s
    join public.monsters mo on mo.sid = s.sid
    left join mevcut m on m.spawner_id = s.id
    where s.enabled
  )
  insert into public.mob_instances (zone, sid, spawner_id, x, y, z, hp, max_hp)
  select i.zone, i.sid, i.spawner_id,
         i.x + (random() * 2 - 1) * i.radius, 0,
         i.z + (random() * 2 - 1) * i.radius,
         i.max_hp, i.max_hp
  from ihtiyac i
  cross join lateral generate_series(1, i.eksik) g;

  get diagnostics eklenen = row_count;
  return eklenen;
end;
$$;

grant execute on function public.mob_doldur_hepsi() to anon, authenticated, service_role;
