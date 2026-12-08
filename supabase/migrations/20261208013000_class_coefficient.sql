-- KO K_CLASS_COEFFICIENT ve COEFFICIENT_DAMAGE tablolarını yükler,
-- characters'a class ekler, max_hp/max_mp/hitrate hesabını class'a bağlar.

-- 1) Katsayı tabloları
create table if not exists public.class_coefficient (
  class_id     integer primary key,
  short_sword  real not null default 0,
  jamadar      real not null default 0,
  sword        real not null default 0,
  axe          real not null default 0,
  club         real not null default 0,
  spear        real not null default 0,
  pole         real not null default 0,
  staff        real not null default 0,
  bow          real not null default 0,
  hp           real not null default 0,
  mp           real not null default 0,
  sp           real not null default 0,
  ac           real not null default 1,
  hitrate      real not null default 0.01,
  evasionrate  real not null default 0.01
);
alter table public.class_coefficient enable row level security;
create policy "class_coef_read" on public.class_coefficient for select using (true);

truncate public.class_coefficient;
insert into public.class_coefficient values
  (101, 0.0001,  0.0001,  0.00013, 0.00013, 0.00013, 0.00013, 0.00013, 0.0001, 0.0001,  0.0015, 0,      0.0015, 1, 0.01,  0.01),
  (102, 0.00015, 0.00015, 0.0001,  0.0001,  0.0001,  0.0001,  0.0001,  0.0001, 0.00015, 0.0005, 0,      0.0015, 1, 0.01,  0.01),
  (103, 0.00007, 0.00007, 0,       0,       0,       0,       0,       0.0001, 0,       0.0004, 0.0015, 0,      1, 0.01,  0.01),
  (104, 0,       0,       0,       0,       0.00005, 0,       0,       0.0001, 0,       0.001,  0.0015, 0,      1, 0.01,  0.01),
  (105, 0.0002,  0.0002,  0.00025, 0.00025, 0.00025, 0.00025, 0.00025, 0.0001, 0.0001,  0.003,  0,      0.003,  1, 0.025, 0.018),
  (106, 0.0002,  0.0002,  0.00032, 0.00032, 0.00032, 0.00032, 0.00032, 0.0001, 0.0001,  0.003,  0,      0.003,  1, 0.05,  0.018),
  (107, 0.00025, 0.00025, 0.0001,  0.0001,  0.0001,  0.0001,  0.0001,  0.0001, 0.00035, 0.0015, 0,      0.003,  1, 0.03,  0.025),
  (108, 0.00032, 0.00032, 0.0001,  0.0001,  0.0001,  0.0001,  0.0001,  0.0001, 0.00038, 0.0015, 0,      0.003,  1, 0.06,  0.025),
  (109, 0.00015, 0.00015, 0,       0,       0,       0,       0,       0.00015, 0,      0.0008, 0.0015, 0,      1, 0.015, 0.015),
  (110, 0.00015, 0.0001,  0,       0,       0,       0,       0,       0.00015, 0,      0.001,  0.0018, 0,      1, 0.015, 0.015),
  (111, 0,       0,       0,       0,       0.0002,  0,       0.0001,  0.0001, 0,       0.0012, 0.0015, 0,      1, 0.015, 0.015),
  (112, 0,       0,       0.00025, 0,       0.00025, 0,       0.0001,  0.0001, 0,       0.0015, 0.0015, 0,      1, 0.015, 0.015),
  (113, 0.0001,  0.0001,  0.00013, 0.00013, 0.00013, 0.00013, 0.00013, 0.0001, 0.0001,  0.0015, 0,      0.0015, 1, 0.01,  0.01),
  (114, 0.0002,  0.0002,  0.00025, 0.00025, 0.00025, 0.00025, 0.00025, 0.0001, 0.0001,  0.003,  0,      0.003,  1, 0.025, 0.018),
  (115, 0.0002,  0.0002,  0.00032, 0.00032, 0.00032, 0.00032, 0.00032, 0.0001, 0.0001,  0.003,  0,      0.003,  1, 0.05,  0.018),
  (201, 0.0001,  0.0001,  0.00013, 0.00013, 0.00013, 0.00013, 0.00013, 0.0001, 0.0001,  0.0015, 0,      0.0015, 1, 0.01,  0.01),
  (202, 0.00015, 0.00015, 0.0001,  0.0001,  0.0001,  0.0001,  0.0001,  0.0001, 0.00015, 0.0005, 0,      0.0015, 1, 0.01,  0.01),
  (203, 0.00007, 0.00007, 0,       0,       0,       0,       0,       0.0001, 0,       0.0004, 0.0015, 0,      1, 0.01,  0.01),
  (204, 0,       0,       0,       0,       0.00005, 0,       0,       0.0001, 0,       0.001,  0.0015, 0,      1, 0.01,  0.01),
  (205, 0.0002,  0.0002,  0.00025, 0.00025, 0.00025, 0.00025, 0.00025, 0.0001, 0.0001,  0.003,  0,      0.003,  1, 0.025, 0.018),
  (206, 0.0002,  0.0002,  0.00032, 0.00032, 0.00032, 0.00032, 0.00032, 0.0001, 0.0001,  0.003,  0,      0.003,  1, 0.05,  0.018),
  (207, 0.00025, 0.00025, 0.0001,  0.0001,  0.0001,  0.0001,  0.0001,  0.0001, 0.00035, 0.0015, 0,      0.003,  1, 0.03,  0.025),
  (208, 0.00032, 0.00032, 0.0001,  0.0001,  0.0001,  0.0001,  0.0001,  0.0001, 0.00038, 0.0015, 0,      0.003,  1, 0.06,  0.025),
  (209, 0.00015, 0.00015, 0,       0,       0,       0,       0,       0.00015, 0,      0.0008, 0.0015, 0,      1, 0.015, 0.015),
  (210, 0.00015, 0.00015, 0,       0,       0,       0,       0,       0.00015, 0,      0.001,  0.0018, 0,      1, 0.015, 0.015),
  (211, 0,       0,       0,       0,       0.0002,  0,       0.0001,  0.0001, 0,       0.0012, 0.0015, 0,      1, 0.015, 0.015),
  (212, 0,       0,       0.00025, 0,       0.00025, 0,       0.0001,  0.0001, 0,       0.0015, 0.0015, 0,      1, 0.015, 0.015),
  (213, 0.0001,  0.0001,  0.00013, 0.00013, 0.00013, 0.00013, 0.00013, 0.0001, 0.0001,  0.0015, 0,      0.0015, 1, 0.01,  0.01),
  (214, 0.0002,  0.0002,  0.00025, 0.00025, 0.00025, 0.00025, 0.00025, 0.0001, 0.0001,  0.003,  0,      0.003,  1, 0.025, 0.018),
  (215, 0.0002,  0.0002,  0.00032, 0.00032, 0.00032, 0.00032, 0.00032, 0.0001, 0.0001,  0.003,  0,      0.003,  1, 0.05,  0.018);

-- PvP için saldıran ailesine göre hasar çarpanı (satır=kurban class, sütun=saldıran ailesi)
create table if not exists public.class_coefficient_damage (
  class_id   integer primary key,
  name       text,
  vs_rogue   real not null default 1,
  vs_warrior real not null default 1,
  vs_priest  real not null default 1,
  vs_mage    real not null default 1,
  vs_kurian  real not null default 1
);
alter table public.class_coefficient_damage enable row level security;
create policy "class_coef_dmg_read" on public.class_coefficient_damage for select using (true);

truncate public.class_coefficient_damage;
insert into public.class_coefficient_damage values
  (101, 'Warrior',       1.4, 1.4, 1.0, 1.4, 2.0),
  (102, 'Rogue',         1.5, 1.0, 1.0, 1.2, 2.0),
  (103, 'Mage',          0.5, 0.65, 0.5, 0.62, 0.65),
  (104, 'Priest',        2.0, 2.0, 1.1, 2.0, 2.5),
  (105, 'WarriorNovice', 1.4, 1.4, 1.0, 1.4, 1.4),
  (106, 'WarriorMaster', 1.4, 1.4, 1.0, 1.4, 1.4),
  (107, 'RogueNovice',   1.5, 1.0, 1.0, 1.2, 2.0),
  (108, 'RogueMaster',   1.5, 1.0, 1.0, 1.2, 2.0),
  (109, 'MageNovice',    0.5, 0.65, 0.5, 0.65, 0.65),
  (110, 'MageMaster',    0.5, 0.65, 0.5, 0.65, 0.65),
  (111, 'PriestNovice',  2.0, 2.0, 1.1, 2.0, 2.5),
  (112, 'PriestMaster',  2.0, 2.0, 1.1, 2.0, 2.5),
  (113, 'Kurian',        1.3, 1.5, 1.7, 0.7, 2.0),
  (114, 'KurianNovice',  1.3, 1.5, 1.7, 0.7, 2.0),
  (115, 'KurianMaster',  1.3, 1.5, 1.7, 0.7, 2.0),
  (201, 'Warrior',       1.4, 1.4, 1.0, 1.4, 2.0),
  (202, 'Rogue',         1.5, 1.0, 1.0, 1.2, 2.0),
  (203, 'Mage',          0.5, 0.65, 0.5, 0.62, 0.65),
  (204, 'Priest',        2.0, 2.0, 1.1, 2.0, 2.5),
  (205, 'WarriorNovice', 1.4, 1.4, 1.0, 1.4, 1.4),
  (206, 'WarriorMaster', 1.4, 1.4, 1.0, 1.4, 1.4),
  (207, 'RogueNovice',   1.5, 1.0, 1.0, 1.2, 2.0),
  (208, 'RogueMaster',   1.5, 0.9, 1.0, 1.2, 2.0),
  (209, 'MageNovice',    0.5, 0.65, 0.5, 0.65, 0.65),
  (210, 'MageMaster',    0.5, 0.65, 0.5, 0.65, 0.65),
  (211, 'PriestNovice',  2.0, 2.0, 1.1, 2.0, 2.5),
  (212, 'PriestMaster',  2.0, 2.0, 1.1, 2.0, 2.5),
  (213, 'Kurian',        1.3, 1.5, 1.7, 0.7, 2.0),
  (214, 'KurianNovice',  1.3, 1.5, 1.7, 0.7, 2.0),
  (215, 'KurianMaster',  1.3, 1.5, 1.7, 0.7, 2.0);

-- 2) characters.class (default 101 = Warrior)
alter table public.characters add column if not exists class integer not null default 101;

-- 3) max_hp = base + level*10 + sta*level*hp_coef*500
--    max_mp = base + level*5  + int*level*mp_coef*500
create or replace function public.hesapla_max_hp(p_level integer, p_sta integer, p_class integer)
returns integer language sql stable as $$
  select greatest(1, round(60 + p_level * 10 + p_sta * p_level * coalesce(c.hp, 0.0015) * 500)::integer)
  from (select 1) _ left join public.class_coefficient c on c.class_id = coalesce(p_class, 101)
$$;

create or replace function public.hesapla_max_mp(p_level integer, p_int integer, p_class integer)
returns integer language sql stable as $$
  select greatest(1, round(60 + p_level * 5 + p_int * p_level * coalesce(c.mp, 0) * 500)::integer)
  from (select 1) _ left join public.class_coefficient c on c.class_id = coalesce(p_class, 101)
$$;

-- eski 2-arg hesapla_max_hp'yi class=101 ile karşıla (dış çağrı varsa kırılmasın)
create or replace function public.hesapla_max_hp(p_level integer, p_sta integer)
returns integer language sql immutable as $$
  select greatest(1, round(60 + p_level * 10 + p_sta * p_level * 0.0015 * 500)::integer)
$$;

-- 4) Trigger: level/sta/int/class değişince hp+mp yenile
create or replace function public.kar_max_hp_yenile()
returns trigger language plpgsql as $$
begin
  new.max_hp := public.hesapla_max_hp(new.level, new.sta, new.class);
  new.max_mp := public.hesapla_max_mp(new.level, new.intel, new.class);
  new.hp := least(new.hp, new.max_hp);
  new.mp := least(new.mp, new.max_mp);
  return new;
end;
$$;

drop trigger if exists kar_max_hp_trg on public.characters;
create trigger kar_max_hp_trg
before insert or update of level, sta, intel, class on public.characters
for each row execute function public.kar_max_hp_yenile();

-- Mevcut karakterleri yenile
update public.characters
   set max_hp = public.hesapla_max_hp(level, sta, class),
       max_mp = public.hesapla_max_mp(level, intel, class);

-- 5) Silah türü → coefficient kolon adı eşlemesi
-- KO items.kind değerleri: 1=ShortSword, 11=Sword, 21=Axe, 31=Club, 41=Spear,
-- 51=Pole, 61=Staff, 71=Bow, 81=Jamadar (diğer=sword varsayılır)
create or replace function public.weapon_coef(p_class integer, p_kind integer)
returns real language sql stable as $$
  select case coalesce(p_kind, 11)
    when 1  then c.short_sword
    when 11 then c.sword
    when 21 then c.axe
    when 31 then c.club
    when 41 then c.spear
    when 51 then c.pole
    when 61 then c.staff
    when 71 then c.bow
    when 81 then c.jamadar
    else c.sword
  end
  from public.class_coefficient c
  where c.class_id = coalesce(p_class, 101)
$$;

-- Karakterin kuşandığı ana silahın items.kind'ı (yoksa null)
create or replace function public.esya_silah_kind(p_char bigint)
returns integer language sql stable as $$
  select i.kind
  from public.inventory inv
  join public.items i on i.num = inv.item_num
  where inv.char_id = p_char and inv.slot in (1, 2)   -- KO: 1=sol el, 2=sağ el (yay/kalkan)
  order by inv.slot limit 1
$$;

-- 6) mob_attack: class hitrate'i ve silah+class katsayısı ile hasar
create or replace function public.mob_attack(p_char bigint, p_mob bigint, p_x real, p_z real, p_mx real, p_mz real)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  c_str integer; c_dex integer; c_class integer;
  dmg integer; mb_hp integer;
  m_sid integer; m_zone text; m_x real; m_z real; m_exp integer;
  m_box bigint; m_gain integer; ek jsonb;
  isabet numeric; wkoef real;
  b_str integer := 0; b_dex integer := 0; b_att integer := 0;
  ch_hitrate real; ch_ac real;
begin
  select coalesce(sum(coalesce((e.v->'stats'->>'str')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'dex')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'attack')::integer, 100) - 100), 0)
    into b_str, b_dex, b_att
  from jsonb_each((select buffs from public.characters where id = p_char)) as e(k, v)
  where (e.v->>'until')::bigint > floor(extract(epoch from now()))::bigint;

  select str, dex, class into c_str, c_dex, c_class from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;

  select mi.sid, mi.zone, mi.x, mi.z, coalesce(m.exp, 0) into m_sid, m_zone, m_x, m_z, m_exp
  from public.mob_instances mi left join public.monsters m on m.sid = mi.sid
  where mi.id = p_mob;
  if not found then return jsonb_build_object('ok', false, 'reason', 'hedef yok'); end if;

  -- class hitrate (örn. warrior 0.01, rogue master 0.06): 50 + dex * hitrate * 100
  select hitrate into ch_hitrate from public.class_coefficient where class_id = coalesce(c_class, 101);
  isabet := least(95, greatest(50, 50 + (c_dex + b_dex) * coalesce(ch_hitrate, 0.01) * 100));
  if random() * 100 >= isabet then
    return jsonb_build_object('ok', true, 'hit', false, 'damage', 0, 'killed', false,
      'mob_hp', null, 'yansit', 0, 'dead', false, 'back', 0);
  end if;

  -- hasar: stat * weapon_coef * 10000 + random(10)
  wkoef := coalesce(public.weapon_coef(c_class, public.esya_silah_kind(p_char)), 0.0001);
  dmg := greatest(1, floor(((c_str + b_str) * wkoef * 10000 + random() * 10) * (100 + b_att) / 100.0))::integer;

  update public.mob_instances set hp = hp - dmg where id = p_mob returning hp into mb_hp;

  if mb_hp <= 0 then
    m_box := public.loot_roll(m_sid, m_zone, m_x, m_z);
    m_gain := floor(m_exp * public.exp_carpan())::integer;
    delete from public.mob_instances where id = p_mob;
    ek := public.exp_ekle(p_char, m_gain);
    return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', true,
      'mob_hp', 0, 'yansit', dmg, 'dead', true, 'back', 0, 'box', m_box,
      'gained', m_gain, 'exp', ek->'exp', 'level', ek->'level', 'levelup', ek->'levelup', 'points', ek->'points');
  end if;

  return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', false,
    'mob_hp', mb_hp, 'yansit', dmg, 'dead', false, 'back', 0);
end;
$$;

grant execute on function public.mob_attack(bigint, bigint, real, real, real, real) to anon, authenticated;

-- 7) skill_use type1=1: aynı prensiple class + silah + intel katkısı
drop function if exists public.skill_use(bigint, text, text, real, real, real, real, bigint);
create or replace function public.skill_use(p_char bigint, p_skill text, p_mob text, p_x real, p_z real, p_mx real, p_mz real, p_target bigint default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  c_str integer; c_dex integer; c_int integer; c_mp integer; c_dead boolean; c_class integer;
  mg record; mt record; mb record;
  mob_id bigint := nullif(p_mob, '')::bigint;
  base numeric; dmg integer; mb_hp integer;
  m_sid integer; m_zone text; m_x real; m_z real; m_exp integer;
  m_box bigint; m_gain integer; ek jsonb;
  b_until bigint;
  cd_ready timestamptz; cd_sn numeric;
  t_char bigint; t_dead boolean;
  b_str integer := 0; b_dex integer := 0; b_int integer := 0; b_att integer := 0;
  isabet numeric; wkoef real; ch_hitrate real;
begin
  select str, dex, intel, mp, dead, class into c_str, c_dex, c_int, c_mp, c_dead, c_class
  from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;
  if c_dead then return jsonb_build_object('ok', false, 'reason', 'ölü'); end if;

  select * into mg from public.magic where magic_num = nullif(p_skill, '')::integer;
  if not found then return jsonb_build_object('ok', false, 'reason', 'bilinmeyen yetenek'); end if;

  select ready_at into cd_ready from public.skill_cooldowns where char_id = p_char and skill = mg.magic_num;
  if found and cd_ready > now() then
    return jsonb_build_object('ok', false, 'reason', 'Cool time', 'hazir', floor(extract(epoch from cd_ready)));
  end if;
  cd_sn := coalesce(mg.re_cast_time, 0) / 10.0;

  select coalesce(sum(coalesce((e.v->'stats'->>'str')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'dex')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'intel')::integer, 0)), 0),
         coalesce(sum(coalesce((e.v->'stats'->>'attack')::integer, 100) - 100), 0)
    into b_str, b_dex, b_int, b_att
  from jsonb_each((select buffs from public.characters where id = p_char)) as e(k, v)
  where (e.v->>'until')::bigint > floor(extract(epoch from now()))::bigint;

  if mg.type1 = 4 then
    select * into mb from public.magic_type4 where inum = mg.magic_num;
    if not found then return jsonb_build_object('ok', false, 'reason', 'buff verisi yok'); end if;
    if mb.duration <= 0 then return jsonb_build_object('ok', false, 'reason', 'buff süresi yok'); end if;
    t_char := coalesce(p_target, p_char);
    if t_char <> p_char then
      select dead into t_dead from public.characters where id = t_char;
      if not found or t_dead then return jsonb_build_object('ok', false, 'reason', 'hedef yok'); end if;
    end if;
    if mg.msp > 0 and c_mp < mg.msp then
      return jsonb_build_object('ok', false, 'reason', 'Not enough MP/SP.');
    end if;
    if mg.msp > 0 then
      update public.characters set mp = mp - mg.msp where id = p_char returning mp into c_mp;
    end if;
    if cd_sn > 0 then
      insert into public.skill_cooldowns (char_id, skill, ready_at)
      values (p_char, mg.magic_num, now() + make_interval(secs => cd_sn))
      on conflict (char_id, skill) do update set ready_at = excluded.ready_at;
    end if;
    b_until := floor(extract(epoch from now()) + mb.duration)::bigint;
    update public.characters
       set buffs = coalesce(buffs, '{}'::jsonb) || jsonb_build_object(
             'skill_' || mg.magic_num,
             jsonb_build_object('skill', mg.magic_num, 'ad', mg.en_name, 'until', b_until,
                                'stats', jsonb_build_object('attack', mb.attack, 'magic_attack', mb.magic_attack,
                                                            'max_hp', mb.max_hp, 'str', mb.str, 'sta', mb.sta,
                                                            'dex', mb.dex, 'intel', mb.intel, 'speed', mb.speed,
                                                            'attack_speed', mb.attack_speed)))
     where id = t_char;
    return jsonb_build_object('ok', true, 'buff', true, 'kendine', t_char = p_char, 'hedef', t_char, 'skill', mg.magic_num,
                              'until', b_until, 'mp', c_mp, 'hiz', mb.speed, 'sure', mb.duration, 'bekleme', cd_sn);
  end if;

  if mg.type1 <> 1 then return jsonb_build_object('ok', false, 'reason', 'bu yetenek henüz desteklenmiyor'); end if;

  select * into mt from public.magic_type1 where i_num = mg.magic_num;
  if not found then return jsonb_build_object('ok', false, 'reason', 'hasar verisi yok'); end if;
  if mob_id is null then return jsonb_build_object('ok', false, 'reason', 'hedef yok'); end if;
  select mi.sid, mi.zone, mi.x, mi.z, coalesce(m.exp, 0) into m_sid, m_zone, m_x, m_z, m_exp
  from public.mob_instances mi left join public.monsters m on m.sid = mi.sid
  where mi.id = mob_id;
  if not found then return jsonb_build_object('ok', false, 'reason', 'hedef yok'); end if;

  if mg.msp > 0 and c_mp < mg.msp then
    return jsonb_build_object('ok', false, 'reason', 'Not enough MP/SP.');
  end if;
  if mg.msp > 0 then
    update public.characters set mp = mp - mg.msp where id = p_char returning mp into c_mp;
  end if;
  if cd_sn > 0 then
    insert into public.skill_cooldowns (char_id, skill, ready_at)
    values (p_char, mg.magic_num, now() + make_interval(secs => cd_sn))
    on conflict (char_id, skill) do update set ready_at = excluded.ready_at;
  end if;

  -- isabet: skill hit_rate × class hitrate katkısı
  select hitrate into ch_hitrate from public.class_coefficient where class_id = coalesce(c_class, 101);
  isabet := least(99, greatest(30, mt.hit_rate * (1 + (c_dex + b_dex) * coalesce(ch_hitrate, 0.01))));
  if random() * 100 >= isabet then
    return jsonb_build_object('ok', true, 'hit', false, 'damage', 0, 'killed', false,
      'mob_hp', null, 'yansit', 0, 'dead', false, 'back', 0, 'mp', c_mp, 'bekleme', cd_sn);
  end if;

  -- taban hasar: str + intel katkısı × silah+class katsayısı
  wkoef := coalesce(public.weapon_coef(c_class, public.esya_silah_kind(p_char)), 0.0001);
  base := ((c_str + b_str) + (c_int + b_int) * 0.5) * wkoef * 10000 + random() * 10;
  dmg := greatest(1, floor(base * (mt.hit / 100.0) * (mt.add_damage / 100.0) * (mt.add_dmg_perc_to_npc / 100.0) * (100 + b_att) / 100.0)::integer);

  update public.mob_instances set hp = hp - dmg where id = mob_id returning hp into mb_hp;
  if mb_hp <= 0 then
    m_box := public.loot_roll(m_sid, m_zone, coalesce(nullif(p_mx, 0), m_x), coalesce(nullif(p_mz, 0), m_z));
    m_gain := floor(m_exp * public.exp_carpan())::integer;
    delete from public.mob_instances where id = mob_id;
    ek := public.exp_ekle(p_char, m_gain);
    return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', true,
      'mob_hp', 0, 'yansit', dmg, 'dead', true, 'back', 0, 'mp', c_mp, 'box', m_box, 'bekleme', cd_sn,
      'gained', m_gain, 'exp', ek->'exp', 'level', ek->'level', 'levelup', ek->'levelup', 'points', ek->'points');
  end if;

  return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg, 'killed', false,
    'mob_hp', mb_hp, 'yansit', dmg, 'dead', false, 'back', 0, 'mp', c_mp, 'bekleme', cd_sn);
end;
$$;

grant execute on function public.skill_use(bigint, text, text, real, real, real, real, bigint) to anon, authenticated;
