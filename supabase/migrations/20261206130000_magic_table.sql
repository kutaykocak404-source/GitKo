-- Yetenek tablosu (KO MAGIC verisi). Veri scripts/seed-magic.mjs ile yüklenir.
create table if not exists public.magic (
  magic_num     integer primary key,
  en_name       text not null default '',
  kr_name       text not null default '',
  description   text not null default '',
  before_action integer not null default 0,
  target_action integer not null default 0,
  self_effect   integer not null default 0,
  flying_effect integer not null default 0,
  target_effect integer not null default 0,
  moral         integer not null default 0,
  skill_level   integer not null default 0,
  skill         integer not null default 0,
  msp           integer not null default 0,
  hp            integer not null default 0,
  s_sp          integer not null default 0,
  item_group    integer not null default 0,
  use_item      integer not null default 0,
  cast_time     integer not null default 0,
  re_cast_time  integer not null default 0,
  success_rate  integer not null default 0,
  type1         integer not null default 0,
  type2         integer not null default 0,
  range         integer not null default 0,
  etc           integer not null default 0,
  use_standing  integer not null default 0
);

alter table public.magic enable row level security;
drop policy if exists magic_okuma on public.magic;
create policy magic_okuma on public.magic for select to anon, authenticated using (true);
grant select on public.magic to anon, authenticated;
