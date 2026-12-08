-- exp_ekle: seviye basina stat puani 59'a kadar +3, 60 ve uzeri +5
-- skill puani her yeni seviyede +2 (2. seviyeden itibaren, sinir yok)
create or replace function public.exp_ekle(p_char bigint, p_miktar integer)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c record;
  v_esik integer;
  v_seviye_atladi boolean := false;
  sp jsonb;
begin
  select level, exp, points, skill_points into c from public.characters where id = p_char for update;
  if not found then return null; end if;

  c.exp := c.exp + greatest(0, p_miktar);
  loop
    select exp into v_esik from public.level_up where level = c.level;
    exit when v_esik is null or v_esik <= 0 or c.exp < v_esik or c.level >= 83;
    c.exp := c.exp - v_esik;
    c.level := c.level + 1;

    -- stat puani: 59'a kadar +3, 60 ve uzeri +5
    c.points := c.points + (case when c.level >= 60 then 5 else 3 end);

    -- skill puani: her yeni seviyede +2 (2. seviyeden itibaren)
    sp := coalesce(c.skill_points, '{"serbest":0,"5":0,"6":0,"7":0,"8":0}'::jsonb);
    c.skill_points := jsonb_set(sp, '{serbest}',
      to_jsonb(coalesce((sp->>'serbest')::int, 0) + 2));

    v_seviye_atladi := true;
  end loop;

  update public.characters
     set level = c.level, exp = c.exp, points = c.points, skill_points = c.skill_points
   where id = p_char;

  return jsonb_build_object('exp', c.exp, 'level', c.level, 'points', c.points, 'levelup', v_seviye_atladi);
end;
$$;

grant execute on function public.exp_ekle(bigint, integer) to anon, authenticated;
