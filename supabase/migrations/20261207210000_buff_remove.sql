-- buff_remove: istemci etki çubuğundan bir buff'ı kaldırdığında (tıklama / süre bitişi) characters.buffs'tan siler.
-- Anahtar: 'skill_<magic_num>' (etkiler.js 'buff:' önekini kaldırıp gönderir).

create or replace function public.buff_remove(p_char bigint, p_key text)
returns jsonb language plpgsql security definer set search_path = public as $$
begin
  update public.characters
     set buffs = coalesce(buffs, '{}'::jsonb) - p_key
   where id = p_char;
  if not found then return jsonb_build_object('ok', false, 'reason', 'karakter yok'); end if;
  return jsonb_build_object('ok', true);
end;
$$;

grant execute on function public.buff_remove(bigint, text) to anon, authenticated;
