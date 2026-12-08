-- Sabit hedefli ışınlanma (warp_git) ve kapı ışınlanması (kapi_git).
-- İstemci: js/kapi.js. Dönüş: ok, mesaj, zone, x, z, ad, ucret, gold.

create or replace function public.warp_git(p_char bigint, p_hedef text, p_x real, p_z real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c_gold bigint;
  zone_id text; tx real; tz real; ad text; ucret integer;
begin
  select gold into c_gold from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Karakter bulunamadı.'); end if;

  case p_hedef
    when 'moradon' then zone_id := 'moradon';    tx := 306;  tz := 352;  ad := 'Moradon';         ucret := 3000;
    when 'folk'    then zone_id := 'moradon';    tx := 100;  tz := 120;  ad := 'Folk Village';    ucret := 3000;
    when 'elmo'    then zone_id := 'elmo2004';   tx := 1595; tz := 412;  ad := 'El Morad Castle'; ucret := 10000;
    when 'luferson' then zone_id := 'karus2004'; tx := 441;  tz := 1625; ad := 'Luferson Castle'; ucret := 10000;
    when 'ardream' then zone_id := 'freezone';   tx := 512;  tz := 512;  ad := 'Ardream';         ucret := 10000;
    when 'ronark'  then zone_id := 'freezone_b'; tx := 1024; tz := 1024; ad := 'Colony Zone';     ucret := 10000;
    when 'eslant'  then zone_id := 'eslantzone'; tx := 527;  tz := 543;  ad := 'Eslant';          ucret := 10000;
    when 'delos'   then zone_id := 'war_a';      tx := 505;  tz := 837;  ad := 'Delos';           ucret := 10000;
    else return jsonb_build_object('ok', false, 'mesaj', 'Bilinmeyen hedef.');
  end case;

  if not exists (select 1 from public.zones where id = zone_id) then
    return jsonb_build_object('ok', false, 'mesaj', 'Bölge tanımlı değil: ' || zone_id);
  end if;
  if c_gold < ucret then return jsonb_build_object('ok', false, 'mesaj', 'Not enough Noah.'); end if;

  update public.characters
     set gold = gold - ucret, zone = zone_id, x = tx, z = tz
   where id = p_char
   returning gold into c_gold;

  return jsonb_build_object('ok', true, 'zone', zone_id, 'x', tx, 'z', tz, 'ad', ad, 'ucret', ucret, 'gold', c_gold);
end;
$$;

create or replace function public.kapi_git(p_char bigint, p_warp integer, p_x real, p_z real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  w record;
  c_gold bigint;
begin
  select * into w from public.kapi_warp where id = p_warp;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Kapı bulunamadı.'); end if;

  select gold into c_gold from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Karakter bulunamadı.'); end if;
  if c_gold < coalesce(w.ucret, 0) then return jsonb_build_object('ok', false, 'mesaj', 'Not enough Noah.'); end if;

  update public.characters
     set gold = gold - coalesce(w.ucret, 0), zone = w.hedef_zone, x = w.x, z = w.z
   where id = p_char
   returning gold into c_gold;

  return jsonb_build_object('ok', true, 'zone', w.hedef_zone, 'x', w.x, 'z', w.z, 'ad', w.ad, 'ucret', w.ucret, 'gold', c_gold);
end;
$$;

grant execute on function public.warp_git(bigint, text, real, real) to anon, authenticated;
grant execute on function public.kapi_git(bigint, integer, real, real) to anon, authenticated;