-- mob_hasar_olcek: artik hicbir fonksiyon kullanmiyor (mob_strike OpenKO hesabina gecti).
-- Tum overload'lar silinir. mob_dot_tik ISTEMCIDE cagriliyor (combat.js), dokunulmaz.
do $$
declare r record;
begin
  for r in
    select p.oid::regprocedure as sig
    from pg_proc p
    where p.proname = 'mob_hasar_olcek'
      and p.pronamespace = 'public'::regnamespace
  loop
    execute 'drop function ' || r.sig;
  end loop;
end $$;
