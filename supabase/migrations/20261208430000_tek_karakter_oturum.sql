-- Aynı hesapta aynı anda yalnızca bir karakter oyunda olabilir.
-- last_seen, pos_guncelle çağrılarıyla (saniyede bir) güncellenir: kalp atışı görevi görür.

alter table public.characters add column if not exists last_seen timestamptz;

-- pos_guncelle: konumla birlikte last_seen'i de yeniler
create or replace function public.pos_guncelle(p_char bigint, p_x real, p_z real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c record;
  v_adim real;
begin
  select x, z, dead into c from public.characters where id = p_char for update;
  if not found then return jsonb_build_object('ok', false, 'reason', 'Karakter bulunamadı.'); end if;
  if coalesce(c.dead, false) then return jsonb_build_object('ok', false, 'reason', 'Ölüyken hareket kaydedilmez.'); end if;

  if c.x is not null and c.z is not null then
    v_adim := sqrt(power(c.x - p_x, 2) + power(c.z - p_z, 2));
    if v_adim > 20 then return jsonb_build_object('ok', false, 'reason', 'Konum sıçradı.'); end if;
  end if;

  update public.characters set x = p_x, z = p_z, last_seen = now() where id = p_char;
  return jsonb_build_object('ok', true);
end;
$$;

-- Oyuna girişte: aynı hesabın başka bir karakteri son 10 saniyede aktifse reddet
create or replace function public.oyun_giris(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c record;
begin
  select owner into c from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'Karakter bulunamadı.'); end if;
  if auth.uid() is not null and c.owner <> auth.uid() then
    return jsonb_build_object('ok', false, 'reason', 'Bu karakter sana ait değil.');
  end if;

  if exists (
    select 1 from public.characters
     where owner = c.owner and id <> p_char
       and last_seen is not null and last_seen > now() - interval '10 seconds'
  ) then
    return jsonb_build_object('ok', false, 'reason', 'Bu hesapta başka bir karakter zaten oyunda.');
  end if;

  update public.characters set last_seen = now() where id = p_char;
  return jsonb_build_object('ok', true);
end;
$$;

-- Çıkışta: kaydı temizle ki hemen yeniden girilebilsin
create or replace function public.oyun_cikis(p_char bigint)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.characters set last_seen = null where id = p_char;
end;
$$;
