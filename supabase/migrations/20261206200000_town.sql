-- town: karakteri bulunduğu bölgenin kendi ulusunun doğma noktasına ışınlar (bölge değişmez).
create or replace function public.town(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c public.characters%rowtype;
  z public.zones%rowtype;
  nx real;
  nz real;
begin
  select * into c from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;

  select * into z from public.zones where id = c.zone;
  if not found then
    select * into z from public.zones where id = 'moradon';
  end if;

  if c.nation = 2 then
    nx := coalesce(z.elmo_x, z.start_x);
    nz := coalesce(z.elmo_z, z.start_z);
  else
    nx := coalesce(z.karus_x, z.start_x);
    nz := coalesce(z.karus_z, z.start_z);
  end if;

  update public.characters set x = nx, z = nz, zone = z.id where id = p_char;

  return jsonb_build_object('ok', true, 'x', nx, 'z', nz, 'zone', z.id, 'bolge_degisti', false);
end;
$$;

grant execute on function public.town(bigint) to anon, authenticated;
