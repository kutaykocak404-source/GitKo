-- Sandık konumu: mob öldüğünde sandık, istemcinin gördüğü mob konumuna (p_mx, p_mz) konur.
-- Önceden mob_instances'taki eski konum kullanılıyordu; mob hareket ettiyse sandık oyuncudan 8 m'den uzak
-- kalıyor ve altın/eşya alımı "Sandık çok uzakta." hatası veriyordu.
-- Geri kalan mob_attack davranışı (hasar, exp, seviye) 20261206220000_exp.sql ile aynıdır.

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
    -- sandık: istemcinin gördüğü mob konumu (yoksa sunucudaki son konum)
    m_box := public.loot_roll(m_sid, m_zone,
                              coalesce(nullif(p_mx, 0), m_x),
                              coalesce(nullif(p_mz, 0), m_z));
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
