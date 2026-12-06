-- Dünya verisi: bölgeler, mob şablonları, NPC yerleşimleri, spawner, mağaza, düşüm tabloları.
-- Kaynak: assets/solo/db.json. Veriyi scripts/seed-world.mjs yükler.

alter table public.zones
  add column if not exists "karus_x" integer,
  add column if not exists "karus_z" integer,
  add column if not exists "elmo_x" integer,
  add column if not exists "elmo_z" integer,
  add column if not exists "available" boolean,
  add column if not exists "sort" integer,
  add column if not exists "aliases" jsonb;

alter table public.zones alter column is_active set default true;

create table public.level_up (
  "level" integer primary key,
  "exp" integer
);

alter table public.level_up enable row level security;
create policy "level_up_read" on public.level_up for select using (true);

create table public.race_bases (
  "race" integer primary key,
  "str" integer,
  "sta" integer,
  "dex" integer,
  "intel" integer,
  "cha" integer,
  "free" integer
);

alter table public.race_bases enable row level security;
create policy "race_bases_read" on public.race_bases for select using (true);

create table public.monsters (
  "sid" integer primary key,
  "name" text,
  "pid" integer,
  "model" text,
  "size" integer,
  "weapon1" integer,
  "weapon2" integer,
  "act_type" integer,
  "family" integer,
  "boss" boolean,
  "level" integer,
  "exp" integer,
  "loyalty" integer,
  "max_hp" integer,
  "mp" integer,
  "atk" integer,
  "ac" integer,
  "hit_rate" integer,
  "evade_rate" integer,
  "damage" integer,
  "attack_delay" integer,
  "speed1" integer,
  "speed2" integer,
  "standtime" integer,
  "magic1" integer,
  "magic2" integer,
  "magic3" integer,
  "fire_r" integer,
  "cold_r" integer,
  "lightning_r" integer,
  "magic_r" integer,
  "disease_r" integer,
  "poison_r" integer,
  "attack_range" integer,
  "search_range" integer,
  "tracing_range" integer,
  "money" integer,
  "drop_index" integer,
  "direct_attack" integer,
  "magic_attack" integer
);

alter table public.monsters enable row level security;
create policy "monsters_read" on public.monsters for select using (true);

create table public.npc_placements (
  "id" integer primary key,
  "zone" text,
  "npc_id" integer,
  "model" text,
  "name" text,
  "x" real,
  "z" real,
  "dir" integer,
  "size" integer,
  "byType" integer,
  "sellingGroup" integer,
  "etiket" text,
  "etiket_renk" text
);

alter table public.npc_placements enable row level security;
create policy "npc_placements_read" on public.npc_placements for select using (true);

create table public.spawners (
  "id" integer primary key,
  "zone" text,
  "sid" integer,
  "x" real,
  "z" real,
  "radius" integer,
  "count" integer,
  "regen_sec" integer,
  "enabled" boolean
);

alter table public.spawners enable row level security;
create policy "spawners_read" on public.spawners for select using (true);

create table public.monster_drops (
  id integer primary key,
  "sid" integer,
  "item_num" integer,
  "chance" integer
);

alter table public.monster_drops enable row level security;
create policy "monster_drops_read" on public.monster_drops for select using (true);

create table public.npc_shop (
  id integer primary key,
  "npc_id" integer,
  "item_num" integer,
  "price" integer,
  "sira" integer
);

alter table public.npc_shop enable row level security;
create policy "npc_shop_read" on public.npc_shop for select using (true);

create table public.kapi_nokta (
  "id" integer primary key,
  "zone" text,
  "grup" integer,
  "x" real,
  "y" real,
  "z" real
);

alter table public.kapi_nokta enable row level security;
create policy "kapi_nokta_read" on public.kapi_nokta for select using (true);

create table public.kapi_warp (
  "id" integer primary key,
  "zone" text,
  "ad" text,
  "hedef_zone" text,
  "x" integer,
  "z" integer,
  "ucret" integer,
  "seviye_min" integer,
  "seviye_max" integer,
  "grup" integer
);

alter table public.kapi_warp enable row level security;
create policy "kapi_warp_read" on public.kapi_warp for select using (true);

alter table public.zones enable row level security;
drop policy if exists "zones_read" on public.zones;
create policy "zones_read" on public.zones for select using (true);
