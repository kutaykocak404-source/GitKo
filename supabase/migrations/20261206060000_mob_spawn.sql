-- Mob doldurma: her spawner için count kadar mob oluşturur (spawner yarıçapı içinde rastgele konum).
-- Ölen mob'ların yeniden doğması henüz yok; bu fonksiyon yalnızca eksik olanları ekler.

alter table public.mob_instances
  add column if not exists spawner_id integer references public.spawners(id) on delete cascade;

create index if not exists mob_instances_spawner_idx on public.mob_instances (spawner_id);

create or replace function public.mob_doldur_hepsi()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  sp record;
  m record;
  mevcut integer;
  eklenen integer := 0;
  j integer;
begin
  for sp in select * from public.spawners where enabled loop
    select count(*) into mevcut from public.mob_instances where spawner_id = sp.id;
    for j in 1..greatest(sp.count - mevcut, 0) loop
      select max_hp into m from public.monsters where sid = sp.sid;
      if not found then exit; end if;
      insert into public.mob_instances (zone, sid, spawner_id, x, y, z, hp, max_hp)
      values (
        sp.zone,
        sp.sid,
        sp.id,
        sp.x + (random() * 2 - 1) * sp.radius,
        0,
        sp.z + (random() * 2 - 1) * sp.radius,
        m.max_hp,
        m.max_hp
      );
      eklenen := eklenen + 1;
    end loop;
  end loop;
  return eklenen;
end;
$$;

grant execute on function public.mob_doldur_hepsi() to anon, authenticated, service_role;
