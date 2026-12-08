-- 70 üzerindeki tüm karakterleri 70'e çeker. Tecrübe sıfırlanır,
-- kazanılmış stat ve skill puanları korunur.
update public.characters
   set level = 70,
       exp = 0
 where level > 70;
