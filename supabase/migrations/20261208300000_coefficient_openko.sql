-- class_coefficient: OpenKO COEFFICIENT tablosu (1298) ile degistirildi
-- Kolon eslemesi: short_sword=ShortSword, sword=Sword, axe=Axe, club=Club, spear=Spear,
--                 pole=Pole, staff=Staff, bow=Bow, hp=Hp, mp=Mp, sp=Sp, ac=Ac, hitrate=Hitrate, evasionrate=Evasionrate
-- jamadar: OpenKO'da karsiligi yok, dokunulmaz ama artik weapon_coef tarafindan kullanilmaz.

update public.class_coefficient cc
   set short_sword = v.ss, sword = v.sw, axe = v.ax, club = v.cl, spear = v.sp_, pole = v.pl,
       staff = v.st, bow = v.bw, hp = v.hp, mp = v.mp, sp = v.sp2, ac = v.ac,
       hitrate = v.hr, evasionrate = v.er
  from (values
  (101,0.0001,0.00013,0.00013,0.00013,0.00013,0.00013,0.0001,0.0001,0.0015,0,0.0015,1,0.01,0.01),
  (102,0.00015,0.0001,0.0001,0.0001,0.0001,0.0001,0.0001,0.00015,0.0005,0,0.0015,1,0.01,0.01),
  (103,7e-05,0,0,0,0,0,0.0001,0,0.0004,0.0015,0,1,0.01,0.01),
  (104,0,0,0,5e-05,0,0,0.0001,0,0.001,0.0015,0,1,0.01,0.01),
  (105,0.0002,0.00025,0.00025,0.00025,0.00025,0.00025,0.0001,0.0001,0.003,0,0.003,1,0.025,0.018),
  (106,0.0002,0.00032,0.00032,0.00032,0.00032,0.00032,0.0001,0.0001,0.003,0,0.003,1,0.05,0.018),
  (107,0.00025,0.0001,0.0001,0.0001,0.0001,0.0001,0.0001,0.00035,0.0015,0,0.003,1,0.03,0.025),
  (108,0.00032,0.0001,0.0001,0.0001,0.0001,0.0001,0.0001,0.00038,0.0015,0,0.003,1,0.06,0.025),
  (109,0.00015,0,0,0,0,0,0.00015,0,0.0008,0.0015,0,1,0.015,0.015),
  (110,0.00015,0,0,0,0,0,0.00015,0,0.001,0.0018,0,1,0.015,0.015),
  (111,0,0,0,0.0002,0,0.0001,0.0001,0,0.0012,0.0015,0,1,0.015,0.015),
  (112,0,0.00025,0,0.00025,0,0.0001,0.0001,0,0.0015,0.0015,0,1,0.015,0.015),
  (201,0.0001,0.00013,0.00013,0.00013,0.00013,0.00013,0.0001,0.0001,0.0015,0,0.0015,1,0.01,0.01),
  (202,0.00015,0.0001,0.0001,0.0001,0.0001,0.0001,0.0001,0.00015,0.0005,0,0.0015,1,0.01,0.01),
  (203,7e-05,0,0,0,0,0,0.0001,0,0.0004,0.0015,0,1,0.01,0.01),
  (204,0,0,0,5e-05,0,0,0.0001,0,0.001,0.0015,0,1,0.01,0.01),
  (205,0.0002,0.00025,0.00025,0.00025,0.00025,0.00025,0.0001,0.0001,0.003,0,0.003,1,0.025,0.018),
  (206,0.0002,0.00032,0.00032,0.00032,0.00032,0.00032,0.0001,0.0001,0.003,0,0.003,1,0.05,0.018),
  (207,0.00025,0.0001,0.0001,0.0001,0.0001,0.0001,0.0001,0.00035,0.0015,0,0.003,1,0.03,0.025),
  (208,0.00032,0.0001,0.0001,0.0001,0.0001,0.0001,0.0001,0.00038,0.0015,0,0.003,1,0.06,0.025),
  (209,0.00015,0,0,0,0,0,0.00015,0,0.0008,0.0015,0,1,0.015,0.015),
  (210,0.00015,0,0,0,0,0,0.00015,0,0.001,0.0018,0,1,0.015,0.015),
  (211,0,0,0,0.0002,0,0.0001,0.0001,0,0.0012,0.0015,0,1,0.015,0.015),
  (212,0,0.00025,0,0.00025,0,0.0001,0.0001,0,0.0015,0.0015,0,1,0.015,0.015)
  ) as v(cls, ss, sw, ax, cl, sp_, pl, st, bw, hp, mp, sp2, ac, hr, er)
 where cc.class_id = v.cls;

-- Silah turu -> katsayi. Hancer (11) artik OpenKO ShortSword katsayisini kullanir.
create or replace function public.weapon_coef(p_class integer, p_kind integer)
returns real
language sql
stable
as $$
  select case coalesce(p_kind, 11)
    when 1  then c.short_sword
    when 11 then c.short_sword     -- hancer: OpenKO WEAPON_DAGGER -> ShortSword
    when 21 then c.sword
    when 31 then c.axe
    when 41 then c.club
    when 51 then c.spear
    when 61 then c.pole
    when 71 then c.staff
    when 81 then c.bow
    else c.short_sword
  end
  from public.class_coefficient c
  where c.class_id = coalesce(p_class, 101)
$$;
