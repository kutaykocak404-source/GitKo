-- Hesap bazlı oturum kilidi: giriş yapan (auth) hesap, karakter seçme dahil,
-- başka bir yerden girişe kapalıdır. Oturum, istemcinin ürettiği token ile tutulur;
-- istemci hesap_nabiz ile kalp atışı gönderir, 15 sn sessizlik oturumu boşa çıkarır.

create table if not exists public.hesap_oturum (
  owner uuid primary key,
  token text not null,
  last_seen timestamptz not null default now()
);

-- doğrudan tablo erişimi kapalı; sadece aşağıdaki fonksiyonlar kullanır
alter table public.hesap_oturum enable row level security;
revoke all on public.hesap_oturum from anon, authenticated;

create or replace function public.hesap_oturum_ac(p_token text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  r record;
begin
  if uid is null then return jsonb_build_object('ok', false, 'reason', 'Giriş yapmalısın.'); end if;
  if p_token is null or length(p_token) < 16 then return jsonb_build_object('ok', false, 'reason', 'Geçersiz oturum.'); end if;

  select token, last_seen into r from public.hesap_oturum where owner = uid for update;
  if found and r.token <> p_token and r.last_seen > now() - interval '15 seconds' then
    return jsonb_build_object('ok', false, 'reason', 'Bu hesap başka bir yerde açık.');
  end if;

  insert into public.hesap_oturum (owner, token, last_seen) values (uid, p_token, now())
  on conflict (owner) do update set token = excluded.token, last_seen = now();
  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.hesap_nabiz(p_token text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  r record;
begin
  if uid is null then return jsonb_build_object('ok', false, 'reason', 'Giriş yapmalısın.'); end if;
  select token into r from public.hesap_oturum where owner = uid for update;
  if not found or r.token <> p_token then
    return jsonb_build_object('ok', false, 'reason', 'Oturumun başka yerde açıldı.');
  end if;
  update public.hesap_oturum set last_seen = now() where owner = uid;
  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.hesap_oturum_kapat(p_token text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.hesap_oturum where owner = auth.uid() and token = p_token;
end;
$$;
