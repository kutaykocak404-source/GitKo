-- Yaratık yeniden doğma: her dakika mob_doldur_hepsi çağrılır (spawner'daki eksik yaratıklar yeniden oluşur).
-- pg_cron yoksa migration hata vermez; yalnızca bir uyarı yazar.
do $$
begin
  create extension if not exists pg_cron with schema extensions;
exception when others then
  raise notice 'pg_cron kurulamadı: %', sqlerrm;
end $$;

do $$
begin
  perform cron.unschedule('mob-doldur');
exception when others then null;
end $$;

do $$
begin
  perform cron.schedule('mob-doldur', '* * * * *', 'select public.mob_doldur_hepsi()');
exception when others then
  raise notice 'mob-doldur zamanlanamadı: %', sqlerrm;
end $$;
