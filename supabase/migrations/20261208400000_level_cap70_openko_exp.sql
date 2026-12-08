-- Maksimum seviye 70. Tecrübe tablosu OpenKO 1298 değerleri (1..70).
-- 70 ve üzeri seviyeler tabloda kalır ama kullanılmaz.

delete from public.level_up where level between 1 and 70;
insert into public.level_up (level, exp) values
  (1, 50),
  (2, 100),
  (3, 190),
  (4, 342),
  (5, 581),
  (6, 929),
  (7, 1393),
  (8, 1950),
  (9, 2535),
  (10, 5070),
  (11, 6084),
  (12, 7300),
  (13, 8760),
  (14, 10512),
  (15, 12614),
  (16, 15136),
  (17, 18163),
  (18, 21795),
  (19, 26154),
  (20, 52308),
  (21, 60154),
  (22, 69177),
  (23, 79553),
  (24, 91485),
  (25, 105207),
  (26, 120988),
  (27, 139136),
  (28, 160006),
  (29, 184006),
  (30, 368012),
  (31, 404813),
  (32, 445294),
  (33, 489823),
  (34, 538805),
  (35, 808207),
  (36, 889027),
  (37, 977929),
  (38, 1075721),
  (39, 1183293),
  (40, 2366586),
  (41, 2603244),
  (42, 2863568),
  (43, 3149924),
  (44, 3464916),
  (45, 5197374),
  (46, 5717111),
  (47, 6288822),
  (48, 6917704),
  (49, 7609474),
  (50, 15218948),
  (51, 16740842),
  (52, 18414926),
  (53, 20256418),
  (54, 22282059),
  (55, 33423088),
  (56, 36765396),
  (57, 40441935),
  (58, 44486128),
  (59, 48934740),
  (60, 73402110),
  (61, 132123798),
  (62, 135336177),
  (63, 139869794),
  (64, 135856773),
  (65, 133442450),
  (66, 132786695),
  (67, 134065364),
  (68, 137471900),
  (69, 133219090),
  (70, 211540999);

create or replace function public.exp_ekle(p_char bigint, p_miktar integer)
returns jsonb
language plpgsql
security definer
set search_path = public
as $function$
declare
  c record;
  v_esik integer;
  v_seviye_atladi boolean := false;
  sp jsonb;
  toplam integer;
  v_max_seviye constant integer := 70;
begin
  select level, exp, points, skill_points into c from public.characters where id = p_char for update;
  if not found then return null; end if;

  -- son seviyedeyse tecrübe kazanımı durur
  if c.level >= v_max_seviye then
    return jsonb_build_object('exp', c.exp, 'level', c.level, 'points', c.points, 'levelup', false);
  end if;

  c.exp := c.exp + greatest(0, p_miktar);
  loop
    select exp into v_esik from public.level_up where level = c.level;
    exit when v_esik is null or v_esik <= 0 or c.exp < v_esik or c.level >= v_max_seviye;
    c.exp := c.exp - v_esik;
    c.level := c.level + 1;

    -- stat puani: 59'a kadar +3, 60 ve uzeri +5
    c.points := c.points + (case when c.level >= 60 then 5 else 3 end);

    -- skill puani (1298): 10. seviyeden itibaren, toplam 2*(seviye-9) ile sinirli
    if c.level >= 10 then
      sp := coalesce(c.skill_points, '{"serbest":0,"5":0,"6":0,"7":0,"8":0}'::jsonb);
      toplam := coalesce((sp->>'serbest')::int, 0)
              + coalesce((sp->>'5')::int, 0)
              + coalesce((sp->>'6')::int, 0)
              + coalesce((sp->>'7')::int, 0)
              + coalesce((sp->>'8')::int, 0);
      if toplam < 2 * (c.level - 9) then
        c.skill_points := jsonb_set(sp, '{serbest}',
          to_jsonb(coalesce((sp->>'serbest')::int, 0) + 2));
      end if;
    end if;

    v_seviye_atladi := true;
  end loop;

  -- son seviyeye ulaşıldıysa kalan tecrübe sıfırlanır
  if c.level >= v_max_seviye then c.exp := 0; end if;

  update public.characters
     set level = c.level, exp = c.exp, points = c.points, skill_points = c.skill_points
   where id = p_char;

  return jsonb_build_object('exp', c.exp, 'level', c.level, 'points', c.points, 'levelup', v_seviye_atladi);
end;
$function$;
