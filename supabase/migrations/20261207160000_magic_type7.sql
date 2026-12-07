-- magic_type7: CSV (9ecb5249-magic7.csv) ile magic.json'daki 20 satır birebir uyuşuyor; CSV'deki 6 ek satır eklendi.
-- Sütunlar magic.json anahtar sırasına göre adlandırıldı (nindex, strname, strnote, ...).

create table if not exists public.magic_type7 (
  inum integer primary key,
  name text,
  description text,
  validgroup integer,
  natoinchange integer,
  monster_num integer,
  target_change integer,
  state_change integer,
  radius integer,
  hit_rate integer,
  duration integer,
  damage integer,
  vision integer,
  need_item integer
);
alter table public.magic_type7 enable row level security;
drop policy if exists "magic_type7 read" on public.magic_type7;
create policy "magic_type7 read" on public.magic_type7 for select to anon, authenticated using (true);

insert into public.magic_type7 (inum, name, description, validgroup, natoinchange, monster_num, target_change, state_change, radius, hit_rate, duration, damage, vision, need_item) values
  (105630, 'Binding', 'Trick monster into attacking itself', 0, 0, 0, 1, 0, 0, 100, 9, 10, 100, 0),
  (105645, 'provoke', 'Provoke monsters in a certain area to concentrate their attacks on you.', 0, 0, 0, 1, 0, 30, 100, 12, 10, 100, 0),
  (106630, 'Binding', 'Trick monster into attacking itself', 0, 0, 0, 1, 0, 0, 100, 9, 10, 100, 0),
  (106645, 'provoke', 'Provoke monsters in a certain area to concentrate their attacks on you.', 0, 0, 0, 1, 0, 30, 100, 12, 10, 100, 0),
  (111730, 'Sleep Wing', 'Puts a monster to sleep for 20 seconds', 0, 0, 0, 2, 0, 0, 100, 20, 0, 100, 0),
  (111751, 'sleep Carpet', 'Puts all the monsters in an area to sleep for 20 seconds', 0, 0, 0, 2, 0, 30, 100, 20, 0, 100, 0),
  (112730, 'Sleep Wing', 'Puts a monster to sleep for 20 seconds', 0, 0, 0, 2, 0, 0, 100, 20, 0, 100, 0),
  (112751, 'sleep Carpet', 'Puts all the monsters in an area to sleep for 20 seconds', 0, 0, 0, 2, 0, 30, 100, 20, 0, 100, 0),
  (114630, 'Binding', 'Trick monster into attacking itself', 0, 0, 0, 1, 0, 0, 100, 9, 10, 100, 0),
  (114645, 'provoke', 'Provoke monsters in a certain area to concentrate their attacks on you.', 0, 0, 0, 1, 0, 30, 100, 12, 10, 100, 0),
  (115630, 'Binding', 'Trick monster into attacking itself', 0, 0, 0, 1, 0, 0, 100, 9, 10, 100, 0),
  (115645, 'provoke', 'Provoke monsters in a certain area to concentrate their attacks on you.', 0, 0, 0, 1, 0, 30, 100, 12, 10, 100, 0),
  (205630, 'Binding', 'Trick monster into attacking itself', 0, 0, 0, 1, 0, 0, 100, 9, 10, 100, 0),
  (205645, 'provoke', 'Provoke monsters in a certain area to concentrate their attacks on you.', 0, 0, 0, 1, 0, 30, 100, 12, 10, 100, 0),
  (206630, 'Binding', 'Trick monster into attacking itself', 0, 0, 0, 1, 0, 0, 100, 9, 10, 100, 0),
  (206645, 'provoke', 'Provoke monsters in a certain area to concentrate their attacks on you.', 0, 0, 0, 1, 0, 30, 100, 12, 10, 100, 0),
  (211730, 'Sleep Wing', 'Puts a monster to sleep for 20 seconds', 0, 0, 0, 2, 0, 0, 100, 20, 0, 100, 0),
  (211751, 'sleep Carpet', 'Puts all the monsters in an area to sleep for 20 seconds', 0, 0, 0, 2, 0, 30, 100, 20, 0, 100, 0),
  (212730, 'Sleep Wing', 'Puts a monster to sleep for 20 seconds', 0, 0, 0, 2, 0, 0, 100, 20, 0, 100, 0),
  (212751, 'sleep Carpet', 'Puts all the monsters in an area to sleep for 20 seconds', 0, 0, 0, 2, 0, 30, 100, 20, 0, 100, 0),
  (214630, 'Binding', 'Trick monster into attacking itself', 0, 0, 0, 1, 0, 0, 100, 9, 10, 100, 0),
  (214645, 'provoke', 'Provoke monsters in a certain area to concentrate their attacks on you.', 0, 0, 0, 1, 0, 30, 100, 12, 10, 100, 0),
  (215630, 'Binding', 'Trick monster into attacking itself', 0, 0, 0, 1, 0, 0, 100, 9, 10, 100, 0),
  (215645, 'provoke', 'Provoke monsters in a certain area to concentrate their attacks on you.', 0, 0, 0, 1, 0, 30, 100, 12, 10, 100, 0),
  (301000, 'Ce ÁöÁ¤ °r°Y', 'Designated Pet Attack', 0, 0, 0, 1, 0, 0, 100, 20, 0, 100, 0),
  (490213, 'Abyss Lullaby', 'Puts monster to sleep for 20 seconds', 0, 0, 0, 2, 0, 0, 100, 20, 0, 100, 0)
on conflict (inum) do update set name = excluded.name, description = excluded.description, validgroup = excluded.validgroup, natoinchange = excluded.natoinchange, monster_num = excluded.monster_num, target_change = excluded.target_change, state_change = excluded.state_change, radius = excluded.radius, hit_rate = excluded.hit_rate, duration = excluded.duration, damage = excluded.damage, vision = excluded.vision, need_item = excluded.need_item;
