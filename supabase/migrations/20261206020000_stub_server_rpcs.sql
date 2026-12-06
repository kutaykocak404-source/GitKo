-- İstemcinin çağırdığı ama henüz gerçek mantığı olmayan sunucu fonksiyonları ve tablolar.
-- Emülatörün (js/solo-sb.js) döndürdüğü varsayılan değerlerle stub'lanmıştır. Gerçek mantık sonra eklenecek.

-- Bakım modu: kapalı
create or replace function public.bakim_durum() returns boolean
language sql stable set search_path = public as $$ select false $$;

-- Bakım girişi: GM değil
create or replace function public.bakim_giris() returns jsonb
language sql stable set search_path = public as $$ select '{"gm": false}'::jsonb $$;

-- Sunucu doluluğu: tek sunucu, düşük doluluk
create or replace function public.server_doluluk()
returns table (id integer, doluluk integer)
language sql stable set search_path = public as $$
  select s.id, 2 from public.servers s
$$;

-- Kral (kral_durum / kral_sunucu): henüz seçim yok
create or replace function public.kral_durum() returns jsonb
language sql stable set search_path = public as $$ select '{"k1": "KralWarrior", "k2": "SirArthur"}'::jsonb $$;

create or replace function public.kral_sunucu(p_server integer) returns jsonb
language sql stable set search_path = public as $$ select '{"k1": "KralWarrior", "k2": "SirArthur"}'::jsonb $$;

-- Oturum yönetimi: tek oturum kontrolü henüz yok, her istek kabul edilir
create or replace function public.session_durum() returns jsonb
language sql stable set search_path = public as $$ select '{"ok": true}'::jsonb $$;

create or replace function public.session_claim(p_char bigint, p_token text, p_kanal text, p_zorla boolean)
returns jsonb language sql stable set search_path = public as $$ select '{"ok": true}'::jsonb $$;

create or replace function public.session_ping2(p_token text) returns jsonb
language sql stable set search_path = public as $$ select '{"ok": true}'::jsonb $$;

create or replace function public.session_release(p_token text) returns void
language plpgsql set search_path = public as $$ begin end; $$;

create or replace function public.baglanti_ping() returns jsonb
language sql stable set search_path = public as $$ select '{"ok": true}'::jsonb $$;

create or replace function public.koruma_baslat(p_char bigint) returns void
language plpgsql set search_path = public as $$ begin end; $$;

create or replace function public.mg_bildir(p_char bigint, p_tur text, p_detay text) returns void
language plpgsql set search_path = public as $$ begin end; $$;

create or replace function public.mg_istemci() returns jsonb
language sql stable set search_path = public as $$ select '{}'::jsonb $$;

create or replace function public.ceza_durum() returns jsonb
language sql stable set search_path = public as $$ select null::jsonb $$;

-- Giriş duyuruları
create table public.giris_duyuru (
  id integer primary key,
  baslik text,
  metin text,
  sira integer not null default 0
);
alter table public.giris_duyuru enable row level security;
create policy "giris_duyuru_read" on public.giris_duyuru for select using (true);
insert into public.giris_duyuru (id, baslik, metin, sira)
values (1, 'GitKo', 'Yerel test sunucusuna hoş geldin.', 1)
on conflict (id) do nothing;

-- Kostüm bonusları: şimdilik boş
create table public.kostum_bonus (
  id integer primary key
);
alter table public.kostum_bonus enable row level security;
create policy "kostum_bonus_read" on public.kostum_bonus for select using (true);

grant execute on function
  public.bakim_durum(),
  public.bakim_giris(),
  public.server_doluluk(),
  public.kral_durum(),
  public.kral_sunucu(integer),
  public.session_durum(),
  public.session_claim(bigint, text, text, boolean),
  public.session_ping2(text),
  public.session_release(text),
  public.baglanti_ping(),
  public.koruma_baslat(bigint),
  public.mg_bildir(bigint, text, text),
  public.mg_istemci(),
  public.ceza_durum()
to anon, authenticated;
