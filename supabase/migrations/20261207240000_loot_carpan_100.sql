-- Loot %100: carpan 10000 -> chance * carpan her zaman >= 10000, yani listelenen her eşya düşer.
-- Geri almak için bu fonksiyonu 3.0 veya 1.0 ile yeniden tanımla.
create or replace function public.loot_carpan()
returns real
language sql
immutable
as $$ select 10000.0::real $$;
