-- Eski yaratik orneklerinde HP, guncel sablon max_hp degerinden buyuk kalmis (ornek: Earth Worm 732/14).
-- Ornek max_hp'yi sablona esitler, mevcut HP'yi sablon sinirina kirpar.
update public.mob_instances mi
set max_hp = m.max_hp,
    hp = least(mi.hp, m.max_hp)
from public.monsters m
where m.sid = mi.sid
  and (mi.max_hp is distinct from m.max_hp or mi.hp > m.max_hp);
