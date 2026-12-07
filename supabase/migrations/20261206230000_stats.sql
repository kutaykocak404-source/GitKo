-- Statlar: puanla stat artırma (add_stat), sıfırlama (stat_reset) ve karakter bilgisi (char_stats).
-- İstemci şekli: { level, exp, points, gold, hp, max_hp, mp, max_mp, ability: { str, sta, dex, intel, cha } }

create or replace function public.stat_bilgi(p_char bigint)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'ok', true,
    'level', c.level, 'exp', c.exp, 'points', c.points, 'gold', c.gold,
    'hp', c.hp, 'max_hp', c.max_hp, 'mp', c.mp, 'max_mp', c.max_mp,
    'ability', jsonb_build_object('str', c.str, 'sta', c.sta, 'dex', c.dex, 'intel', c.intel, 'cha', c.cha)
  )
  from public.characters c where c.id = p_char
$$;

create or replace function public.char_stats(p_char bigint)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.stat_bilgi(p_char), '{}'::jsonb)
$$;

grant execute on function public.char_stats(bigint) to anon, authenticated;

create or replace function public.add_stat(p_char bigint, p_stat text, p_n integer default 1)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  n integer := greatest(1, coalesce(p_n, 1));
  c_points integer;
begin
  if p_stat not in ('str', 'sta', 'dex', 'intel', 'cha') then
    return jsonb_build_object('ok', false, 'mesaj', 'Geçersiz stat.');
  end if;
  select points into c_points from public.characters where id = p_char for update;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Karakter bulunamadı.'); end if;
  if c_points < n then return jsonb_build_object('ok', false, 'mesaj', 'Yeterli stat puanı yok.'); end if;

  execute format('update public.characters set %I = %I + $1, points = points - $1 where id = $2', p_stat, p_stat)
    using n, p_char;
  return public.stat_bilgi(p_char);
end;
$$;

grant execute on function public.add_stat(bigint, text, integer) to anon, authenticated;

-- Tüm harcanmış puanları geri verir ve statları başlangıç değerine (60/60/60/50/50) döndürür.
create or replace function public.stat_reset(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  geri integer;
begin
  select (str - 60) + (sta - 60) + (dex - 60) + (intel - 50) + (cha - 50) into geri
  from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'mesaj', 'Karakter bulunamadı.'); end if;

  update public.characters
     set points = points + greatest(0, geri), str = 60, sta = 60, dex = 60, intel = 50, cha = 50
   where id = p_char;
  return public.stat_bilgi(p_char) || jsonb_build_object('mesaj', 'Statlar sıfırlandı.');
end;
$$;

grant execute on function public.stat_reset(bigint) to anon, authenticated;
