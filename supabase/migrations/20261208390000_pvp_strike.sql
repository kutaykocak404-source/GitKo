-- PvP vuruşu: oko_pvp_hasar ile hesaplanan hasarı hedefin HP'sine uygular.
-- Kurallar: aynı bölge, bölge PvP'ye açık olmalı, iki taraf da canlı olmalı.
create or replace function public.pvp_strike(p_att bigint, p_tgt bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  a record;
  t record;
  pvp_zonlar text[] := array['freezone_a', 'freezone_b', 'freezone_c'];
  hesap jsonb;
  dmg integer;
  yeni_hp integer;
begin
  if p_att = p_tgt then
    return jsonb_build_object('ok', false, 'mesaj', 'Kendine saldıramazsın.');
  end if;

  select id, zone, hp, dead into a from public.characters where id = p_att;
  if not found then
    return jsonb_build_object('ok', false, 'mesaj', 'Saldıran karakter bulunamadı.');
  end if;

  select id, zone, hp, dead into t from public.characters where id = p_tgt;
  if not found then
    return jsonb_build_object('ok', false, 'mesaj', 'Hedef karakter bulunamadı.');
  end if;

  if a.zone is distinct from t.zone or not (a.zone = any(pvp_zonlar)) then
    return jsonb_build_object('ok', false, 'mesaj', 'Bu bölgede PvP yok.');
  end if;

  if coalesce(a.dead, false) or coalesce(a.hp, 0) <= 0 then
    return jsonb_build_object('ok', false, 'mesaj', 'Ölüyken saldıramazsın.');
  end if;

  if coalesce(t.dead, false) or coalesce(t.hp, 0) <= 0 then
    return jsonb_build_object('ok', false, 'mesaj', 'Hedef zaten ölü.');
  end if;

  hesap := public.oko_pvp_hasar(p_att, p_tgt);
  if not coalesce((hesap->>'ok')::boolean, false) then
    return jsonb_build_object('ok', false, 'mesaj', coalesce(hesap->>'reason', 'Hasar hesaplanamadı.'));
  end if;

  if not coalesce((hesap->>'hit')::boolean, false) then
    return jsonb_build_object('ok', true, 'hit', false, 'damage', 0,
                              'kademe', hesap->>'kademe', 'hp', t.hp, 'dead', false);
  end if;

  dmg := coalesce((hesap->>'damage')::integer, 0);

  update public.characters
     set hp = greatest(0, hp - dmg),
         dead = (greatest(0, hp - dmg) <= 0)
   where id = p_tgt
  returning hp into yeni_hp;

  return jsonb_build_object('ok', true, 'hit', true, 'damage', dmg,
                            'kademe', hesap->>'kademe', 'hp', yeni_hp, 'dead', yeni_hp <= 0);
end;
$$;
