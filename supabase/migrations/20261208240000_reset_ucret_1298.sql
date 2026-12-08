-- reset_ucret_bilgi: 1298 formulu (OpenKO User.cpp ClassChange, CLASS_RESET_COST_REQ)
-- stat: floor((lv*2)^3.4) 100'e yuvarlanir; lv<30 -> x0.4; 60..90 -> x1.5
-- beceri: stat ucretinin x1.5'i
create or replace function public.reset_ucret_bilgi(p_char bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_lv integer;
  v_base bigint;
  v_restat bigint;
  v_reskill bigint;
begin
  select c.level into v_lv from public.characters c where c.id = p_char;
  if v_lv is null then
    raise exception 'karakter bulunamadi';
  end if;

  -- C: money = pow(lv*2, 3.4); money = (money/100)*100 (tamsayi bolme)
  v_base := ((floor(power(v_lv * 2, 3.4))::bigint) / 100) * 100;

  if v_lv < 30 then
    v_restat := floor(v_base * 0.4)::bigint;
  elsif v_lv >= 60 and v_lv <= 90 then
    v_restat := floor(v_base * 1.5)::bigint;
  else
    v_restat := v_base;
  end if;

  -- beceri: stat ucretinin 1.5 kati
  v_reskill := floor(v_restat * 1.5)::bigint;

  return jsonb_build_object(
    'level', v_lv,
    'restat', v_restat,
    'reskill', v_reskill
  );
end;
$$;
