-- skill_reset: 1298 ucreti alinir (reset_ucret_bilgi.reskill)
-- yetersiz altin varsa islem yapilmaz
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
  cost bigint;
begin
  select * into ch from characters where id = p_char for update;
  if not found then
    return jsonb_build_object('ok', false, 'mesaj', 'Character not found.');
  end if;

  cost := (public.reset_ucret_bilgi(p_char) ->> 'reskill')::bigint;

  if coalesce(ch.gold, 0) < cost then
    return jsonb_build_object('ok', false, 'mesaj', 'Not enough gold for skill reset.');
  end if;

  sp := coalesce(ch.skill_points, '{"serbest":0,"5":0,"6":0,"7":0,"8":0}'::jsonb);
  tot := coalesce((sp->>'serbest')::int, 0)
       + coalesce((sp->>'5')::int, 0)
       + coalesce((sp->>'6')::int, 0)
       + coalesce((sp->>'7')::int, 0)
       + coalesce((sp->>'8')::int, 0);

  update characters
     set skill_points = jsonb_build_object('serbest', tot, '5', 0, '6', 0, '7', 0, '8', 0),
         gold = gold - cost
   where id = p_char;

  return jsonb_build_object('ok', true, 'mesaj', 'All skill points have been refunded.', 'ucret', cost);
end;
$$;
