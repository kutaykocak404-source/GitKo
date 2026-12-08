-- skill_point_add: serbest puandan secilen sekmeye 1 puan tasir, guncel skill_info dondurur
create or replace function public.skill_point_add(p_char bigint, p_tab int)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  ch record;
  sp jsonb;
  serbest int;
  tab_cur int;
begin
  select * into ch from characters where id = p_char for update;
  if not found then
    raise exception 'Character not found.';
  end if;

  if p_tab not in (5, 6, 7, 8) then
    raise exception 'Invalid tab.';
  end if;

  sp := coalesce(ch.skill_points, '{"serbest":0,"5":0,"6":0,"7":0,"8":0}'::jsonb);
  serbest := coalesce((sp->>'serbest')::int, 0);
  if serbest <= 0 then
    raise exception 'Not enough skill points.';
  end if;

  tab_cur := coalesce((sp->>p_tab::text)::int, 0);
  sp := jsonb_set(sp, '{serbest}', to_jsonb(serbest - 1));
  sp := jsonb_set(sp, array[p_tab::text], to_jsonb(tab_cur + 1));

  update characters set skill_points = sp where id = p_char;

  return public.skill_info(p_char);
end;
$$;

-- skill_reset: tum dagitilmis skill puanlarini serbest puana geri alir
-- NOT: mesaj metni ve donus alanlari tahmini; solo-sb.js'nin sonraki satirlariyla dogrulanacak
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

  return jsonb_build_object('ok', true, 'mesaj', 'Your skill points have been reset.');
end;
$$;

grant execute on function public.skill_point_add(bigint, int) to anon, authenticated;
grant execute on function public.skill_reset(bigint) to anon, authenticated;
