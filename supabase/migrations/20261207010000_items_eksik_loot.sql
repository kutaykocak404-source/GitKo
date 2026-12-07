-- Worm droplarında geçen ama items tablosunda olmayan iki eşya (kaynak: assets/esya/diger.tsv, kilic.tsv).
-- 810418000 = Apples of Moradon (diger.tsv), 971730164 = Novice Shortsword of Hepa (+4) (kilic.tsv).
-- Zaten varsa dokunmaz.

insert into public.items (num, "name", "kind", org_num, icon_key) values
  (810418000, 'Apples of Moradon', 95, 810418000, '8_1041_80_0'),
  (971730164, 'Novice Shortsword of Hepa (+4)', 11, 971730000, '1_1011_00_0')
on conflict (num) do nothing;
