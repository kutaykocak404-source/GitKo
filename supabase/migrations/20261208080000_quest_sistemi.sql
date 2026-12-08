-- Sunucu yetkili gÃ¶rev sistemi: 10. seviye sÄ±nÄ±f & yetenek aÃ§ma gÃ¶revi.
-- KonfigÃ¼rasyon assets/questconfig.json'dan yÃ¼klenir (migration elle de yÃ¼klenebilir).
-- Durum makinesi: IN_PROGRESS â†’ READY_TO_COMPLETE â†’ COMPLETED.

-- 1) Tablolar

create table if not exists public.quest_defs (
  id text primary key,
  config jsonb not null,
  updated_at timestamptz not null default now()
);
alter table public.quest_defs enable row level security;
drop policy if exists "quest_defs_read" on public.quest_defs;
drop policy if exists "quest_defs_read" on public.quest_defs; create policy "quest_defs_read" on public.quest_defs for select using (true);

create table if not exists public.char_quests (
  char_id bigint not null references public.characters(id) on delete cascade,
  quest_id text not null references public.quest_defs(id) on delete cascade,
  status text not null default 'IN_PROGRESS',   -- IN_PROGRESS, READY_TO_COMPLETE, COMPLETED
  counters jsonb not null default '{}'::jsonb,  -- {"worm": 3, "earth_worm": 5, ...}
  started_at timestamptz not null default now(),
  completed_at timestamptz,
  primary key (char_id, quest_id)
);
alter table public.char_quests enable row level security;
drop policy if exists "char_quests_read" on public.char_quests; create policy "char_quests_read" on public.char_quests for select using (true);

create table if not exists public.char_skill_trees (
  char_id bigint not null references public.characters(id) on delete cascade,
  class_id integer not null,
  tree_name text not null,
  unlocked_at timestamptz not null default now(),
  primary key (char_id, class_id, tree_name)
);
alter table public.char_skill_trees enable row level security;
drop policy if exists "char_skill_trees_read" on public.char_skill_trees; create policy "char_skill_trees_read" on public.char_skill_trees for select using (true);

-- 2) GÃ¶rev tanÄ±mÄ±nÄ± yÃ¼kle (assets/questconfig.json iÃ§eriÄŸi)

insert into public.quest_defs (id, config) values ('class_unlock_10', '{
  "id": "class_unlock_10",
  "name": "Awakening Trial",
  "description": "Prove your worth by hunting the creatures around Moradon.",
  "requiredLevel": 10,
  "repeatable": false,
  "prerequisites": [],
  "giverNpc": "sinif_master_moradon",
  "targets": [
    {"key": "worm",           "name": "Worm",           "match": {"name_ilike": "Worm"},           "count": 5},
    {"key": "earth_worm",     "name": "Earth Worm",     "match": {"name_ilike": "Earth Worm"},     "count": 5},
    {"key": "blood_worm",     "name": "Blood Worm",     "match": {"name_ilike": "Blood Worm"},     "count": 5},
    {"key": "bandicoot",      "name": "Bandicoot",      "match": {"name_ilike": "Bandicoot"},      "count": 5},
    {"key": "wild_bandicoot", "name": "Wild Bandicoot", "match": {"name_ilike": "Wild Bandicoot"}, "count": 5},
    {"key": "bulcan",         "name": "Bulcan",         "match": {"name_ilike": "Bulcan"},         "count": 5}
  ],
  "rewards": {
    "gold": 75000,
    "weapon": null,
    "weaponPlaceholder": "PLACEHOLDER_QUEST_WEAPON_ROGUE",
    "skillTrees": {
      "102": ["Assasination", "Archery", "Defense"],
      "107": ["Assasination", "Archery", "Defense"],
      "108": ["Assasination", "Archery", "Defense"]
    }
  }
}'::jsonb)
on conflict (id) do update set config = excluded.config, updated_at = now();

-- 3) Moradon'a NPC yerleÅŸtir (spawn koordinatÄ± 306, 352)

insert into public.npc_placements (id, zone, npc_id, model, name, x, z, dir, size, "byType", "sellingGroup", etiket, etiket_renk)
values (99901, 'moradon', 99901, 'quest_npc', 'Class Master', 310, 356, 180, 100, 0, 0, '[Quest]', '#ffd27f')
on conflict (id) do update set zone = excluded.zone, x = excluded.x, z = excluded.z, name = excluded.name, etiket = excluded.etiket;

-- 4) RPC'ler

-- GÃ¶revin oyuncu iÃ§in durumunu dÃ¶ner (baÅŸlanmamÄ±ÅŸsa AVAILABLE/LOCKED hesaplanÄ±r)
create or replace function public.quest_durum(p_char bigint, p_quest text)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare
  qd jsonb;
  c_level integer; c_class integer;
  q public.char_quests%rowtype;
  required_level integer;
  hazir boolean := true;
  targets jsonb;
  t jsonb;
  k text; cnt integer; need integer;
begin
  select config into qd from public.quest_defs where id = p_quest;
  if qd is null then return jsonb_build_object('ok', false, 'reason', 'quest tanÄ±mÄ± yok'); end if;

  select level, class into c_level, c_class from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;
  required_level := coalesce((qd->>'requiredLevel')::integer, 0);

  select * into q from public.char_quests where char_id = p_char and quest_id = p_quest;

  if not found then
    return jsonb_build_object(
      'ok', true, 'id', p_quest, 'status', case when c_level >= required_level then 'AVAILABLE' else 'LOCKED' end,
      'requiredLevel', required_level, 'myLevel', c_level, 'targets', qd->'targets', 'counters', '{}'::jsonb,
      'config', qd);
  end if;

  if q.status = 'IN_PROGRESS' then
    targets := qd->'targets';
    for t in select * from jsonb_array_elements(targets) loop
      k := t->>'key'; need := (t->>'count')::integer;
      cnt := coalesce((q.counters->>k)::integer, 0);
      if cnt < need then hazir := false; end if;
    end loop;
  end if;

  return jsonb_build_object(
    'ok', true, 'id', p_quest,
    'status', case when q.status = 'IN_PROGRESS' and hazir then 'READY_TO_COMPLETE' else q.status end,
    'requiredLevel', required_level, 'myLevel', c_level,
    'targets', qd->'targets', 'counters', q.counters, 'config', qd);
end;
$$;

-- GÃ¶revi al (AVAILABLE â†’ IN_PROGRESS)
create or replace function public.quest_al(p_char bigint, p_quest text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  qd jsonb;
  c_level integer;
  required_level integer;
  repeatable boolean;
  existing public.char_quests%rowtype;
begin
  select config into qd from public.quest_defs where id = p_quest;
  if qd is null then return jsonb_build_object('ok', false, 'reason', 'quest tanÄ±mÄ± yok'); end if;

  select level into c_level from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;
  required_level := coalesce((qd->>'requiredLevel')::integer, 0);
  repeatable := coalesce((qd->>'repeatable')::boolean, false);

  if c_level < required_level then
    return jsonb_build_object('ok', false, 'reason', format('Seviyeniz yetersiz (gerekli %s)', required_level));
  end if;

  select * into existing from public.char_quests where char_id = p_char and quest_id = p_quest;
  if found then
    if existing.status = 'COMPLETED' and not repeatable then
      return jsonb_build_object('ok', false, 'reason', 'Bu gÃ¶rev daha Ã¶nce tamamlandÄ±.');
    end if;
    if existing.status in ('IN_PROGRESS', 'READY_TO_COMPLETE') then
      return jsonb_build_object('ok', true, 'already', true);
    end if;
    update public.char_quests set status = 'IN_PROGRESS', counters = '{}'::jsonb, started_at = now(), completed_at = null
      where char_id = p_char and quest_id = p_quest;
  else
    insert into public.char_quests (char_id, quest_id, status, counters) values (p_char, p_quest, 'IN_PROGRESS', '{}'::jsonb);
  end if;

  return jsonb_build_object('ok', true, 'started', true);
end;
$$;

-- Ä°Ã§ yardÄ±mcÄ±: Ã¶ldÃ¼rÃ¼len mob iÃ§in gÃ¶rev sayacÄ±nÄ± artÄ±r. mob_attack/skill_use'tan Ã§aÄŸrÄ±lÄ±r.
create or replace function public.quest_mob_kaydet(p_char bigint, p_sid integer)
returns void language plpgsql security definer set search_path = public as $$
declare
  m_name text;
  q record;
  t jsonb;
  k text; need integer; mpat text; cnt integer;
begin
  select m.name into m_name from public.monsters m where m.sid = p_sid;
  if not found then return; end if;

  for q in
    select cq.quest_id, cq.counters, qd.config
    from public.char_quests cq
    join public.quest_defs qd on qd.id = cq.quest_id
    where cq.char_id = p_char and cq.status = 'IN_PROGRESS'
  loop
    for t in select * from jsonb_array_elements(q.config->'targets') loop
      k := t->>'key'; need := (t->>'count')::integer;
      mpat := t->'match'->>'name_ilike';
      if mpat is null or m_name is null then continue; end if;
      if not (m_name ilike '%' || mpat || '%') then continue; end if;
      cnt := coalesce((q.counters->>k)::integer, 0);
      if cnt >= need then continue; end if;
      update public.char_quests
         set counters = counters || jsonb_build_object(k, cnt + 1)
       where char_id = p_char and quest_id = q.quest_id;
    end loop;
  end loop;
end;
$$;

-- GÃ¶revi tamamla (atomik): tÃ¼m sayaÃ§larÄ± doÄŸrula, Ã¶dÃ¼lleri ver, yetenek dallarÄ±nÄ± aÃ§.
create or replace function public.quest_tamamla(p_char bigint, p_quest text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  qd jsonb;
  q public.char_quests%rowtype;
  c_class integer;
  t jsonb; k text; need integer; cnt integer;
  gold_odul bigint;
  weapon_num bigint;
  trees jsonb; tree text;
  acilan_agac text[] := array[]::text[];
begin
  select config into qd from public.quest_defs where id = p_quest for share;
  if qd is null then return jsonb_build_object('ok', false, 'reason', 'quest tanÄ±mÄ± yok'); end if;

  select * into q from public.char_quests where char_id = p_char and quest_id = p_quest for update;
  if not found then return jsonb_build_object('ok', false, 'reason', 'GÃ¶rev baÅŸlatÄ±lmamÄ±ÅŸ.'); end if;
  if q.status = 'COMPLETED' then return jsonb_build_object('ok', false, 'reason', 'GÃ¶rev zaten tamamlandÄ±.'); end if;

  -- sayaÃ§ doÄŸrulama
  for t in select * from jsonb_array_elements(qd->'targets') loop
    k := t->>'key'; need := (t->>'count')::integer;
    cnt := coalesce((q.counters->>k)::integer, 0);
    if cnt < need then
      return jsonb_build_object('ok', false, 'reason', format('%s: %s/%s', t->>'name', cnt, need));
    end if;
  end loop;

  -- altÄ±n
  gold_odul := coalesce((qd->'rewards'->>'gold')::bigint, 0);
  if gold_odul > 0 then
    update public.characters set gold = gold + gold_odul where id = p_char;
  end if;

  -- yetenek dallarÄ± (class'a gÃ¶re)
  select class into c_class from public.characters where id = p_char;
  trees := qd->'rewards'->'skillTrees'->(c_class::text);
  if trees is not null then
    for tree in select jsonb_array_elements_text(trees) loop
      insert into public.char_skill_trees (char_id, class_id, tree_name) values (p_char, c_class, tree)
        on conflict do nothing;
      acilan_agac := array_append(acilan_agac, tree);
    end loop;
  end if;

  -- silah (varsa). item_num integer bekleniyor; tanÄ±msÄ±z/placeholder ise atlanÄ±r.
  weapon_num := nullif(qd->'rewards'->>'weapon', '')::bigint;
  if weapon_num is not null and exists (select 1 from public.items where num = weapon_num) then
    declare v_slot integer;
    begin
      select s into v_slot from generate_series(14, 41) s
        where not exists (select 1 from public.inventory where char_id = p_char and slot = s)
        order by s limit 1;
      if v_slot is not null then
        insert into public.inventory (char_id, slot, item_num, count) values (p_char, v_slot, weapon_num, 1);
      end if;
    end;
  end if;

  update public.char_quests set status = 'COMPLETED', completed_at = now()
    where char_id = p_char and quest_id = p_quest;

  return jsonb_build_object(
    'ok', true, 'gold', gold_odul, 'class', c_class,
    'unlockedTrees', to_jsonb(acilan_agac), 'weapon', weapon_num);
end;
$$;

grant execute on function public.quest_durum(bigint, text) to anon, authenticated;
grant execute on function public.quest_al(bigint, text) to anon, authenticated;
grant execute on function public.quest_tamamla(bigint, text) to anon, authenticated;
grant execute on function public.quest_mob_kaydet(bigint, integer) to anon, authenticated;

-- 5) mob_attack ve skill_use'un Ã¶lÃ¼m dalÄ±na quest_mob_kaydet Ã§aÄŸrÄ±sÄ±
-- (mob delete'ten Ã–NCE sid'i yakalÄ±yoruz â€” zaten m_sid lokalde var)

create or replace function public.mob_attack(p_char bigint, p_mob bigint, p_x real, p_z real, p_mx real, p_mz real)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  c_str integer; c_dex integer; c_class integer;
  dmg integer; mb_hp integer;
  m_sid integer; m_zone text; m_x real; m_z real; m_exp integer;
  m_box bigint; m_gain integer; ek jsonb;
  isabet numeric; wkoef real; wdmg integer;
  b_str integer := 0; b_dex integer := 0; b_att integer := 0;
  ch_hitrate real;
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

  select hitrate into ch_hitrate from public.class_coefficient where class_id = coalesce(c_class, 101);
  isabet := least(95, greatest(50, 50 + (c_dex + b_dex) * coalesce(ch_hitrate, 0.01) * 100));
  if random() * 100 >= isabet then
    return jsonb_build_object('ok', true, 'hit', false, 'damage', 0, 'killed', false,
      'mob_hp', null, 'yansit', 0, 'dead', false, 'back', 0);
  end if;

  wkoef := coalesce(public.weapon_coef(c_class, public.esya_silah_kind(p_char)), 0.0001);
  wdmg := public.esya_silah_damage(p_char);
  dmg := greatest(1, floor((wdmg + (c_str + b_str + (c_dex + b_dex) * 0.5) * wkoef * 10000 + random() * 10) * (100 + b_att) / 100.0))::integer;

  update public.mob_instances set hp = hp - dmg where id = p_mob returning hp into mb_hp;

  if mb_hp <= 0 then
    m_box := public.loot_roll(m_sid, m_zone, m_x, m_z);
    m_gain := floor(m_exp * public.exp_carpan())::integer;
    delete from public.mob_instances where id = p_mob;
    perform public.quest_mob_kaydet(p_char, m_sid);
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
  isabet numeric; wkoef real; ch_hitrate real; wdmg integer;
begin
  select str, dex, intel, mp, dead, class into c_str, c_dex, c_int, c_mp, c_dead, c_class
  from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;
  if c_dead then return jsonb_build_object('ok', false, 'reason', 'Ã¶lÃ¼'); end if;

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
    if mb.duration <= 0 then return jsonb_build_object('ok', false, 'reason', 'buff sÃ¼resi yok'); end if;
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

  if mg.type1 <> 1 then return jsonb_build_object('ok', false, 'reason', 'bu yetenek henÃ¼z desteklenmiyor'); end if;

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

  select hitrate into ch_hitrate from public.class_coefficient where class_id = coalesce(c_class, 101);
  isabet := least(99, greatest(30, mt.hit_rate * (1 + (c_dex + b_dex) * coalesce(ch_hitrate, 0.01))));
  if random() * 100 >= isabet then
    return jsonb_build_object('ok', true, 'hit', false, 'damage', 0, 'killed', false,
      'mob_hp', null, 'yansit', 0, 'dead', false, 'back', 0, 'mp', c_mp, 'bekleme', cd_sn);
  end if;

  wkoef := coalesce(public.weapon_coef(c_class, public.esya_silah_kind(p_char)), 0.0001);
  wdmg := public.esya_silah_damage(p_char);
  base := wdmg + ((c_str + b_str) + (c_int + b_int) * 0.5 + (c_dex + b_dex) * 0.5) * wkoef * 10000 + random() * 10;
  dmg := greatest(1, floor(base * (mt.hit / 100.0) * (mt.add_damage / 100.0) * (mt.add_dmg_perc_to_npc / 100.0) * (100 + b_att) / 100.0)::integer);

  update public.mob_instances set hp = hp - dmg where id = mob_id returning hp into mb_hp;
  if mb_hp <= 0 then
    m_box := public.loot_roll(m_sid, m_zone, coalesce(nullif(p_mx, 0), m_x), coalesce(nullif(p_mz, 0), m_z));
    m_gain := floor(m_exp * public.exp_carpan())::integer;
    delete from public.mob_instances where id = mob_id;
    perform public.quest_mob_kaydet(p_char, m_sid);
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

-- 6) Karakter listesi iÃ§in skill tree Ã¶zeti
create or replace function public.skill_tree_listem(p_char bigint)
returns jsonb language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('tree', tree_name, 'unlockedAt', unlocked_at)), '[]'::jsonb)
  from public.char_skill_trees where char_id = p_char
$$;

grant execute on function public.skill_tree_listem(bigint) to anon, authenticated;


