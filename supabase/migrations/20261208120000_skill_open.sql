-- skill_info: meslek artik sabit false degil; temel sinif (1,2,3,4,13) disindaysa meslek secilmis sayilir
create or replace function public.skill_info(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  ch record;
  sp jsonb;
  sub int;
  toplam int;
begin
  select * into ch from characters where id = p_char;
  if not found then
    return null;
  end if;

  sp := coalesce(ch.skill_points, '{"serbest":0,"5":0,"6":0,"7":0,"8":0}'::jsonb);
  sub := ch.class % 100;
  toplam := coalesce((sp->>'serbest')::int, 0)
          + coalesce((sp->>'5')::int, 0)
          + coalesce((sp->>'6')::int, 0)
          + coalesce((sp->>'7')::int, 0)
          + coalesce((sp->>'8')::int, 0);

  return jsonb_build_object(
    'sinif', ch.class,
    'meslek', sub not in (1, 2, 3, 4, 13),
    'toplam', toplam
  ) || sp;
end;
$$;

-- skill_open: Kaishan "Unlock my skills" - 10. seviye + temel siniftan uzmanlik sinifina gecis
create or replace function public.skill_open(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  ch record;
  sub int;
  newclass int;
  sp jsonb;
  expected int;
  cur int;
begin
  select * into ch from characters where id = p_char for update;
  if not found then
    return jsonb_build_object('ok', false, 'mesaj', 'Character not found.');
  end if;

  if coalesce(ch.level, 1) < 10 then
    return jsonb_build_object('ok', false,
      'mesaj', 'You must be at least level 10 to unlock your job specialty.');
  end if;

  sub := ch.class % 100;
  newclass := case sub
    when 1 then 5  when 2 then 7  when 3 then 9  when 4 then 11
    when 13 then 14
    when 5 then 6  when 7 then 8  when 9 then 10 when 11 then 12
    when 14 then 15
    else null end;

  if newclass is null
     or not ((sub < 5 or sub = 13) or coalesce(ch.level, 1) >= 60) then
    return jsonb_build_object('ok', true, 'class', ch.class,
      'mesaj', 'Your skills are already unlocked.');
  end if;

  sp := coalesce(ch.skill_points, '{"serbest":0,"5":0,"6":0,"7":0,"8":0}'::jsonb);
  expected := greatest(0, (coalesce(ch.level, 1) - 9) * 2);
  cur := coalesce((sp->>'serbest')::int, 0)
       + coalesce((sp->>'5')::int, 0)
       + coalesce((sp->>'6')::int, 0)
       + coalesce((sp->>'7')::int, 0)
       + coalesce((sp->>'8')::int, 0);
  if expected > cur then
    sp := jsonb_set(sp, '{serbest}',
      to_jsonb(coalesce((sp->>'serbest')::int, 0) + expected - cur));
  end if;

  update characters set class = newclass, skill_points = sp where id = p_char;

  return jsonb_build_object('ok', true, 'class', newclass,
    'mesaj', 'Congratulations! Your class and skill trees have been unlocked.');
end;
$$;

grant execute on function public.skill_open(bigint) to anon, authenticated;
grant execute on function public.skill_info(bigint) to anon, authenticated;
