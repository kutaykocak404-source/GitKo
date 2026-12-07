-- İstemci items?category=eq.<değer> ile filtreliyor; kolon jsonb olduğu için 400 veriyordu. Metne çeviriyoruz.
alter table public.items alter column category type text using category::text;
