-- Dinlenme sırasında HP/MP yenilenmesi (emülatördeki regen ile aynı oranlar).
create or replace function public.regen(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c public.characters%rowtype;
begin
  update public.characters
  set hp = least(max_hp, hp + greatest(8, round(max_hp * 0.05))::integer),
      mp = least(max_mp, mp + greatest(8, round(max_mp * 0.06))::integer)
  where id = p_char and not dead
  returning * into c;

  if not found then return jsonb_build_object('ok', false); end if;
  return jsonb_build_object('ok', true, 'hp', c.hp, 'mp', c.mp, 'max_hp', c.max_hp, 'max_mp', c.max_mp);
end;
$$;

grant execute on function public.regen(bigint) to anon, authenticated;
