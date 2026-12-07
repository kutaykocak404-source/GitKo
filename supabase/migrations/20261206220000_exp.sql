-- Tecrübe: mob ölünce monsters.exp değeri (× carpan) karaktere yazılır, seviye atlanırsa level_up eşiğine göre
-- seviye ve stat puanı (points) artar. exp kolonu seviye içindeki tecrübedir (KO mantığı): seviye atlayınca eşik düşülür.
-- Test için çarpan 3.0; KO oranı 1.0. Değiştirmek için tek yer.

create or replace function public.exp_carpan()
returns real
language sql
immutable
as $$ select 3.0::real $$;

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
begin
  select level, exp, points into c from public.characters where id = p_char for update;
  if not found then return null; end if;

  c.exp := c.exp + greatest(0, p_miktar);
  loop
    select exp into v_esik from public.level_up where level = c.level;
    exit when v_esik is null or v_esik <= 0 or c.exp < v_esik or c.level >= 83;
    c.exp := c.exp - v_esik;
    c.level := c.level + 1;
    c.points := c.points + 3;   -- seviye başına 3 stat puanı
    v_seviye_atladi := true;
  end loop;

  update public.characters set level = c.level, exp = c.exp, points = c.points where id = p_char;
  return jsonb_build_object('exp', c.exp, 'level', c.level, 'points', c.points, 'levelup', v_seviye_atladi);
end;
$$;

grant execute on function public.exp_ekle(bigint, integer) to anon, authenticated;

-- mob_attack: öldürmede ganimet kutusu + tecrübe. Yanıtta 'gained', 'exp', 'level', 'levelup' alanları.
create or replace function public.mob_attack(p_char bigint, p_mob bigint, p_x real, p_z real, p_mx real, p_mz real)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c_str integer;
  dmg integer;
  mb_hp integer;
  m_sid integer;
  m_zone text;
  m_x real;
  m_z real;
  m_exp integer;
  m_box bigint;
  m_gain integer;
  ek jsonb;
begin
  select str into c_str from public.characters where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;

  select mi.sid, mi.zone, mi.x, mi.z, coalesce(m.exp, 0) into m_sid, m_zone, m_x, m_z, m_exp
  from public.mob_instances mi left join public.monsters m on m.sid = mi.sid
  where mi.id = p_mob;
  if not found then
    return jsonb_build_object('ok', false, 'reason', 'hedef yok');
  end if;

  dmg := greatest(1, floor(c_str * 0.6 + random() * 10))::integer;
  update public.mob_instances set hp = hp - dmg where id = p_mob returning hp into mb_hp;

  if mb_hp <= 0 then
    m_box := public.loot_roll(m_sid, m_zone, m_x, m_z);
    m_gain := floor(m_exp * public.exp_carpan())::integer;
    delete from public.mob_instances where id = p_mob;
    ek := public.exp_ekle(p_char, m_gain);
    return jsonb_build_object(
      'ok', true, 'hit', true, 'damage', dmg, 'killed', true,
      'mob_hp', 0, 'yansit', dmg, 'dead', true, 'back', 0, 'box', m_box,
      'gained', m_gain, 'exp', ek->'exp', 'level', ek->'level', 'levelup', ek->'levelup', 'points', ek->'points'
    );
  end if;

  return jsonb_build_object(
    'ok', true, 'hit', true, 'damage', dmg, 'killed', false,
    'mob_hp', mb_hp, 'yansit', dmg, 'dead', false, 'back', 0
  );
end;
$$;

grant execute on function public.mob_attack(bigint, bigint, real, real, real, real) to anon, authenticated;
