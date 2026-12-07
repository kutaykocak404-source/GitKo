-- revive: yanıta max_hp ve max_mp eklenir (istemci can göstergesini bunlarla hesaplıyor).
create or replace function public.revive(p_char bigint)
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
  if not found then return jsonb_build_object('ok', false); end if;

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

  update public.characters
  set dead = false, hp = max_hp, mp = max_mp, x = nx, z = nz, zone = z.id
  where id = p_char
  returning * into c;

  return jsonb_build_object('ok', true, 'hp', c.hp, 'mp', c.mp, 'max_hp', c.max_hp, 'max_mp', c.max_mp,
                            'x', c.x, 'z', c.z, 'zone', c.zone);
end;
$$;

grant execute on function public.revive(bigint) to anon, authenticated;
