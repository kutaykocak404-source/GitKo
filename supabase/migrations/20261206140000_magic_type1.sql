-- Yetenek hasar tipi tablosu (KO MAGIC_TYPE1). Veri scripts/seed-magic.mjs --table=magic_type1 ile yüklenir.
create table if not exists public.magic_type1 (
  i_num              integer primary key,
  type               integer not null default 0,
  hit_rate           integer not null default 0,
  hit                integer not null default 0,
  add_damage         integer not null default 0,
  combo_type         integer not null default 0,
  combo_count        integer not null default 0,
  combo_damage       integer not null default 0,
  range              integer not null default 0,
  delay              integer not null default 0,
  add_dmg_perc_to_user integer not null default 0,
  add_dmg_perc_to_npc  integer not null default 0
);

alter table public.magic_type1 enable row level security;
drop policy if exists magic_type1_okuma on public.magic_type1;
create policy magic_type1_okuma on public.magic_type1 for select to anon, authenticated using (true);
grant select on public.magic_type1 to anon, authenticated;
