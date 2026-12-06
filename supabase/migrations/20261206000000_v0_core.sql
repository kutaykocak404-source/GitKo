-- GitKo v0 çekirdek şema: sunucular, bölgeler, hesap profilleri, karakterler, item şablonları, envanter.
-- Kaynak: js/solo-sb.js (çevrimdışı emülatör) ve istemcinin Supabase çağrıları.

create extension if not exists pgcrypto with schema extensions;

create table public.servers (
  id integer primary key,
  name text not null,
  is_open boolean not null default true,
  sort integer not null default 0,
  channels integer not null default 1
);

create table public.zones (
  id text primary key,
  name text not null,
  start_x real,
  start_z real,
  is_active boolean not null default true
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  account text not null unique,
  created_at timestamptz not null default now()
);

create table public.characters (
  id bigint generated always as identity primary key,
  owner uuid not null references auth.users(id) on delete cascade,
  server_id integer not null references public.servers(id) default 1,
  slot integer not null default 0,
  name text not null unique,
  nation integer not null,
  race integer not null,
  class integer not null,
  face integer not null default 0,
  hair integer not null default 0,
  sac_renk text,
  level integer not null default 1,
  exp bigint not null default 0,
  points integer not null default 0,
  str integer not null default 60,
  sta integer not null default 60,
  dex integer not null default 60,
  intel integer not null default 50,
  cha integer not null default 50,
  hp integer not null default 250,
  max_hp integer not null default 250,
  mp integer not null default 180,
  max_mp integer not null default 180,
  gold bigint not null default 100000,
  cash integer not null default 5000,
  tl integer not null default 0,
  ulus_puani integer not null default 0,
  ay_np integer not null default 0,
  zone text not null default 'moradon' references public.zones(id),
  x real not null default 306,
  y real not null default 0,
  z real not null default 352,
  yaw real not null default 0,
  dead boolean not null default false,
  buffs jsonb not null default '{}'::jsonb,
  skill_points jsonb not null default '{"serbest":0,"5":0,"6":0,"7":0,"8":0}'::jsonb,
  gm_damage integer not null default 0,
  gm_olumsuz boolean not null default false,
  created_at timestamptz not null default now(),
  unique (owner, server_id, slot)
);

create table public.gms (
  char_id bigint primary key references public.characters(id) on delete cascade
);

create table public.items (
  num integer primary key,
  "name" text not null default '',
  "kind" integer not null default 0,
  "slot" integer not null default 0,
  "race" integer not null default 0,
  "class" integer not null default 0,
  "damage" integer not null default 0,
  "delay" integer not null default 100,
  "range" integer not null default 10,
  "weight" integer not null default 0,
  "duration" integer not null default 0,
  "buy_price" integer not null default 0,
  "sell_price" integer not null default 0,
  "ac" integer not null default 0,
  "countable" integer not null default 0,
  "effect1" integer not null default 0,
  "effect2" integer not null default 0,
  "req_level" integer not null default 0,
  "req_level_max" integer not null default 99,
  "req_rank" integer not null default 0,
  "req_title" integer not null default 0,
  "req_str" integer not null default 0,
  "req_sta" integer not null default 0,
  "req_dex" integer not null default 0,
  "req_intel" integer not null default 0,
  "req_cha" integer not null default 0,
  "selling_group" integer not null default 0,
  "item_type" integer not null default 0,
  "hitrate" integer not null default 0,
  "evasionrate" integer not null default 0,
  "dagger_ac" integer not null default 0,
  "sword_ac" integer not null default 0,
  "mace_ac" integer not null default 0,
  "axe_ac" integer not null default 0,
  "spear_ac" integer not null default 0,
  "bow_ac" integer not null default 0,
  "fire_damage" integer not null default 0,
  "ice_damage" integer not null default 0,
  "lightning_damage" integer not null default 0,
  "poison_damage" integer not null default 0,
  "hp_drain" integer not null default 0,
  "mp_damage" integer not null default 0,
  "mp_drain" integer not null default 0,
  "mirror_damage" integer not null default 0,
  "droprate" integer not null default 0,
  "str_b" integer not null default 0,
  "sta_b" integer not null default 0,
  "dex_b" integer not null default 0,
  "intel_b" integer not null default 0,
  "cha_b" integer not null default 0,
  "max_hp_b" integer not null default 0,
  "max_mp_b" integer not null default 0,
  "fire_r" integer not null default 0,
  "cold_r" integer not null default 0,
  "lightning_r" integer not null default 0,
  "magic_r" integer not null default 0,
  "poison_r" integer not null default 0,
  "curse_r" integer not null default 0,
  "org_num" integer not null default 0,
  "kaynak_num" integer not null default 0,
  "icon_key" text not null default '',
  "model_res" integer not null default 0,
  "efekt" jsonb,
  "custom" boolean not null default false,
  "silindi" boolean not null default false,
  "category" jsonb
);

create table public.inventory (
  id bigint generated always as identity primary key,
  char_id bigint not null references public.characters(id) on delete cascade,
  slot integer not null,
  item_num integer not null references public.items(num),
  count integer not null default 1,
  durability integer not null default 1000,
  sure_sn bigint,
  bitis timestamptz,
  kiralik boolean not null default false,
  kilit_hash text,
  unique (char_id, slot)
);

-- Hesap girişi: kullanıcı adı veya e-posta + şifre. Doğruysa e-postayı döner.
create or replace function public.giris_eposta(p_id text, p_sifre text)
returns text
language sql
security definer
set search_path = public, auth, extensions
as $$
  select u.email::text
  from auth.users u
  left join public.profiles p on p.id = u.id
  where (lower(p.account) = lower(p_id) or lower(u.email) = lower(p_id))
    and u.encrypted_password = extensions.crypt(p_sifre, u.encrypted_password)
  limit 1;
$$;

-- Karakter oluşturma (solo-sb.js create_character ile aynı varsayılanlar).
-- Başlangıç eşyaları henüz eklenmedi.
create or replace function public.create_character(
  p_name text, p_race integer, p_class integer, p_server integer, p_slot integer,
  p_face integer default 0, p_hair integer default 0,
  p_str integer default 60, p_sta integer default 60, p_dex integer default 60,
  p_int integer default 50, p_cha integer default 50
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text := btrim(coalesce(p_name, ''));
  v_nation integer := case when p_race <= 6 then 1 else 2 end;
  v_id bigint;
begin
  if auth.uid() is null then raise exception 'Giriş yapılmadı'; end if;
  if v_name = '' then raise exception 'Karakter adı gerekli'; end if;

  insert into public.characters
    (owner, server_id, slot, name, nation, race, class, face, hair,
     str, sta, dex, intel, cha)
  values
    (auth.uid(), p_server, p_slot, v_name, v_nation, coalesce(p_race, 12), coalesce(p_class, 1), p_face, p_hair,
     p_str, p_sta, p_dex, p_int, p_cha)
  returning id into v_id;

  return v_id;
end;
$$;

-- Erişim kuralları: statik veriler herkese okunur, karakter ve envanter sadece sahibine.
alter table public.servers enable row level security;
alter table public.zones enable row level security;
alter table public.items enable row level security;
alter table public.profiles enable row level security;
alter table public.characters enable row level security;
alter table public.gms enable row level security;
alter table public.inventory enable row level security;

create policy "servers_read" on public.servers for select using (true);
create policy "zones_read" on public.zones for select using (true);
create policy "items_read" on public.items for select using (true);

create policy "profiles_own" on public.profiles for select using (auth.uid() = id);

create policy "characters_own_select" on public.characters for select using (auth.uid() = owner);
create policy "characters_own_insert" on public.characters for insert with check (auth.uid() = owner);
create policy "characters_own_update" on public.characters for update using (auth.uid() = owner);
create policy "characters_own_delete" on public.characters for delete using (auth.uid() = owner);

create policy "gms_read_own" on public.gms for select using (
  exists (select 1 from public.characters c where c.id = char_id and c.owner = auth.uid())
);

create policy "inventory_own_select" on public.inventory for select using (
  exists (select 1 from public.characters c where c.id = char_id and c.owner = auth.uid())
);
create policy "inventory_own_write" on public.inventory for all using (
  exists (select 1 from public.characters c where c.id = char_id and c.owner = auth.uid())
) with check (
  exists (select 1 from public.characters c where c.id = char_id and c.owner = auth.uid())
);

grant execute on function public.giris_eposta(text, text) to anon, authenticated;
grant execute on function public.create_character(text, integer, integer, integer, integer, integer, integer, integer, integer, integer, integer, integer) to authenticated;

insert into public.servers (id, name, is_open, sort, channels) values (1, 'Ares (Yerel)', true, 1, 1);
insert into public.zones (id, name, start_x, start_z) values ('moradon', 'Moradon', 306, 352);
