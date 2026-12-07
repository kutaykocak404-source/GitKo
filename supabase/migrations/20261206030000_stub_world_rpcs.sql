-- Dünya ekranının açılışta çağırdığı, henüz gerçek mantığı olmayan tablolar ve fonksiyonlar.
-- Boş tablolar ve varsayılan cevaplar: konsol hataları temizlenir, mob ve skill mantığı sonraki adımda gelir.

-- ---------- tablolar (boş) ----------
create table public.arazi_parca (
  id integer generated always as identity primary key,
  zone text not null references public.zones(id),
  cx integer, cz integer, h real, b integer, w integer
);

create table public.oyun_saati (
  id integer primary key,
  zaman timestamptz
);

create table public.mob_instances (
  id bigint generated always as identity primary key,
  zone text not null references public.zones(id),
  sid integer references public.monsters(sid),
  x real, y real, z real,
  hp integer, max_hp integer
);

create table public.muhafizlar (
  id integer generated always as identity primary key,
  zone text not null references public.zones(id)
);

create table public.reklam_alanlari (
  id integer generated always as identity primary key,
  zone text not null references public.zones(id)
);

create table public.takas (
  id integer generated always as identity primary key,
  a integer, b integer, durum text
);

create table public.npc_ozel (
  id integer primary key,
  tip text, selam text, aktif boolean not null default true
);

create table public.loot_boxes (
  id bigint generated always as identity primary key,
  zone text not null references public.zones(id),
  expires_at timestamptz
);

create table public.dunya_objeleri (
  id integer generated always as identity primary key,
  zone text not null references public.zones(id),
  aktif boolean not null default true
);

create table public.merchant_stalls (
  id bigint generated always as identity primary key,
  zone text not null references public.zones(id)
);

create table public.towers (
  id integer generated always as identity primary key,
  zone text not null references public.zones(id)
);

create table public.ayar_standart (
  id integer primary key,
  ayar jsonb not null default '{}'::jsonb
);

-- Okuma politikası: bu tablolar şimdilik herkese açık ve boş.
do $$
declare t text;
begin
  foreach t in array array['arazi_parca','oyun_saati','mob_instances','muhafizlar','reklam_alanlari',
                           'takas','npc_ozel','loot_boxes','dunya_objeleri','merchant_stalls','towers','ayar_standart']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy %I on public.%I for select using (true)', t || '_read', t);
  end loop;
end $$;

-- ---------- fonksiyonlar (stub) ----------
create or replace function public.rutbe_sembol() returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.pet_bilgi() returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.klan_bilgi() returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.mail_listem() returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.gorev_listem() returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.basarim_liste() returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.arkadas_liste() returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.parti_ara_etiket() returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.parti_ara_sil(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.parti_ayril(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.parti_bilgi(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.pazar_oto_kapat() returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.kral_aura_yenile() returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.genie_tik(p_calisiyor boolean) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.klan_ilk5(p_ulus text) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.heykel_liste(p_server integer) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.oto_duyuru_liste(p_server integer) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.etkinlik_liste(p_server integer) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.destek_cevaplar(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.muhafiz_tik(p_char bigint, p_x real, p_z real) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.skill_info(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.char_stats(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select '{}'::jsonb $$;
create or replace function public.skill_use(p_char bigint, p_skill text, p_mob text, p_x real, p_z real, p_mx real, p_mz real)
returns jsonb language sql stable set search_path = public as $$ select '{"ok": false, "mesaj": "Skill sistemi henüz hazır değil."}'::jsonb $$;

grant execute on function
  public.rutbe_sembol(), public.pet_bilgi(), public.klan_bilgi(), public.mail_listem(), public.gorev_listem(),
  public.basarim_liste(), public.arkadas_liste(), public.parti_ara_etiket(), public.parti_ara_sil(bigint),
  public.parti_ayril(bigint), public.parti_bilgi(bigint), public.pazar_oto_kapat(), public.kral_aura_yenile(),
  public.genie_tik(boolean), public.klan_ilk5(text), public.heykel_liste(integer), public.oto_duyuru_liste(integer),
  public.etkinlik_liste(integer), public.destek_cevaplar(bigint), public.muhafiz_tik(bigint, real, real),
  public.skill_info(bigint), public.char_stats(bigint),
  public.skill_use(bigint, text, text, real, real, real, real)
to anon, authenticated;
