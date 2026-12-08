-- stat_reset: 1298 ucreti alinir (reset_ucret_bilgi.restat)
-- yetersiz altin varsa islem yapilmaz
create or replace function public.stat_reset(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  geri integer;
  cost bigint;
  altin bigint;
begin
  select (str - 60) + (sta - 60) + (dex - 60) + (intel - 50) + (cha - 50), gold
    into geri, altin
  from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Karakter bulunamadı.'); end if;

  cost := (public.reset_ucret_bilgi(p_char) ->> 'restat')::bigint;

  if coalesce(altin, 0) < cost then
    return jsonb_build_object('ok', false, 'mesaj', 'Stat sıfırlama için yeterli altın yok.');
  end if;

  update public.characters
     set points = points + greatest(0, geri), str = 60, sta = 60, dex = 60, intel = 50, cha = 50,
         gold = gold - cost
   where id = p_char;
  return public.stat_bilgi(p_char) || jsonb_build_object('mesaj', 'Statlar sıfırlandı.', 'ucret', cost);
end;
$$;
