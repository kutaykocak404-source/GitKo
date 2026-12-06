-- İstemci RPC çağrılarına p_char (karakter kimliği) ekliyor; önceki stub'lar bu imzayla eşleşmiyordu.
-- Aynı fonksiyonları p_char ile yeniden tanımlıyoruz. Gerçek mantık sonraki adımda.

create or replace function public.klan_bilgi(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.pet_bilgi(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.mail_listem(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.gorev_listem(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.basarim_liste(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.arkadas_liste(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.parti_ara_etiket(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select '[]'::jsonb $$;
create or replace function public.pazar_oto_kapat(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.kral_aura_yenile(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.genie_tik(p_char bigint, p_calisiyor boolean) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;
create or replace function public.town(p_char bigint) returns jsonb language sql stable set search_path = public as $$ select null::jsonb $$;

grant execute on function
  public.klan_bilgi(bigint), public.pet_bilgi(bigint), public.mail_listem(bigint), public.gorev_listem(bigint),
  public.basarim_liste(bigint), public.arkadas_liste(bigint), public.parti_ara_etiket(bigint),
  public.pazar_oto_kapat(bigint), public.kral_aura_yenile(bigint), public.genie_tik(bigint, boolean),
  public.town(bigint)
to anon, authenticated;
