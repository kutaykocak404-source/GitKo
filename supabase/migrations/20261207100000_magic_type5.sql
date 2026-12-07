-- Yetenek tablosu (KO MAGIC_TYPE5). Veri SSMS dışa aktarımından (bac435c7-magic5.csv, 54 satır).
-- Sunucu bu tabloyu henüz kullanmıyor; veri ileride kullanılacak.
create table if not exists public.magic_type5 (
  inum integer primary key,
  type integer not null default 0,
  exprecover integer not null default 0,
  needstone integer not null default 0
);

alter table public.magic_type5 enable row level security;
drop policy if exists magic_type5_okuma on public.magic_type5;
create policy magic_type5_okuma on public.magic_type5 for select to anon, authenticated using (true);
grant select on public.magic_type5 to anon, authenticated;

insert into public.magic_type5 (inum, type, exprecover, needstone) values
  (107736, 2, 0, 0),
  (107748, 1, 0, 0),
  (108736, 2, 0, 0),
  (108748, 1, 0, 0),
  (111525, 2, 0, 0),
  (111535, 1, 0, 0),
  (111733, 3, 60, 4),
  (111742, 3, 70, 10),
  (111754, 3, 80, 30),
  (112525, 2, 0, 0),
  (112535, 1, 0, 0),
  (112671, 2, 0, 0),
  (112733, 3, 60, 4),
  (112742, 3, 70, 10),
  (112754, 3, 80, 30),
  (112805, 1, 0, 0),
  (207736, 2, 0, 0),
  (207748, 1, 0, 0),
  (208736, 2, 0, 0),
  (208748, 1, 0, 0),
  (211525, 2, 0, 0),
  (211535, 1, 0, 0),
  (211733, 3, 60, 4),
  (211742, 3, 70, 10),
  (211754, 3, 80, 30),
  (212525, 2, 0, 0),
  (212535, 1, 0, 0),
  (212671, 2, 0, 0),
  (212733, 3, 60, 4),
  (212742, 3, 70, 10),
  (212754, 3, 80, 30),
  (212805, 1, 0, 0),
  (300133, 5, 0, 0),
  (300244, 5, 0, 0),
  (300445, 5, 0, 0),
  (480001, 4, 60, 0),
  (480002, 4, 50, 0),
  (480003, 4, 60, 0),
  (480004, 4, 100, 0),
  (480005, 4, 50, 0),
  (480006, 4, 60, 0),
  (480007, 4, 70, 0),
  (480008, 4, 80, 0),
  (480009, 4, 90, 0),
  (480010, 4, 80, 0),
  (480011, 4, 100, 0),
  (480012, 4, 100, 0),
  (480013, 6, 100, 1),
  (490409, 5, 0, 0),
  (480014, 6, 100, 1),
  (480015, 4, 80, 0),
  (488031, 4, 80, 0),
  (480017, 4, 60, 0),
  (560101, 2, 0, 0)
on conflict (inum) do update set
  type = excluded.type,
  exprecover = excluded.exprecover,
  needstone = excluded.needstone;
