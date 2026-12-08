-- reset_ucret_bilgi: Kaishan reset ucret bilgisi (solo-sb.js ile ayni: seviye x 1000)
create or replace function public.reset_ucret_bilgi(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  lv int;
begin
  select coalesce(level, 1) into lv from characters where id = p_char;
  lv := coalesce(lv, 1);
  return jsonb_build_object('level', lv, 'restat', lv * 1000, 'reskill', lv * 1000);
end;
$$;

-- skill_reset: solo-sb.js ile ayni davranis; puanlari serbeste geri alir, ucret almaz
-- NOT: gold alani bu surumde donmuyor (characters tablosunda gold sutunu dogrulanmadi)
create or replace function public.skill_reset(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  ch record;
  sp jsonb;
  tot int;
begin
  select * into ch from characters where id = p_char for update;
  if not found then
    return jsonb_build_object('ok', false, 'mesaj', 'Character not found.');
  end if;

  sp := coalesce(ch.skill_points, '{"serbest":0,"5":0,"6":0,"7":0,"8":0}'::jsonb);
  tot := coalesce((sp->>'serbest')::int, 0)
       + coalesce((sp->>'5')::int, 0)
       + coalesce((sp->>'6')::int, 0)
       + coalesce((sp->>'7')::int, 0)
       + coalesce((sp->>'8')::int, 0);

  update characters
     set skill_points = jsonb_build_object('serbest', tot, '5', 0, '6', 0, '7', 0, '8', 0)
   where id = p_char;

  return jsonb_build_object('ok', true, 'mesaj', 'All skill points have been refunded.');
end;
$$;

grant execute on function public.reset_ucret_bilgi(bigint) to anon, authenticated;
grant execute on function public.skill_reset(bigint) to anon, authenticated;
