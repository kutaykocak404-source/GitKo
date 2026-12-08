-- Hesap oturumu: yeni giriş eski oturumu düşürür (takeover).
-- Eski istemci hesap_nabiz çağrısında "başka yerde açıldı" alıp oturumdan atılır.
-- Hesabın tüm karakterlerindeki eski oyun kayıtları (last_seen) temizlenir.
create or replace function public.hesap_oturum_ac(p_token text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then return jsonb_build_object('ok', false, 'reason', 'Giriş yapmalısın.'); end if;
  if p_token is null or length(p_token) < 16 then return jsonb_build_object('ok', false, 'reason', 'Geçersiz oturum.'); end if;

  insert into public.hesap_oturum (owner, token, last_seen) values (uid, p_token, now())
  on conflict (owner) do update set token = excluded.token, last_seen = now();

  update public.characters set last_seen = null where owner = uid;
  return jsonb_build_object('ok', true);
end;
$$;
