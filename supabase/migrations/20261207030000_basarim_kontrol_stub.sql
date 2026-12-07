-- Başarım kontrolü henüz uygulanmadı: istemci her 2 dk'da basarim_kontrol çağırıyor, fonksiyon yoksa 404 hatası düşüyordu.
-- Şimdilik boş dizi döner (yeni tamamlanan başarım yok). Gerçek kontrol ayrı bir migration'da yazılacak.

create or replace function public.basarim_kontrol(p_char bigint)
returns jsonb
language sql
stable
set search_path = public
as $$ select '[]'::jsonb $$;

grant execute on function public.basarim_kontrol(bigint) to anon, authenticated;
