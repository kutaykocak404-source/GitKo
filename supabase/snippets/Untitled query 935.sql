drop policy if exists "char_quests_own" on public.char_quests;
drop policy if exists "char_skill_trees_own" on public.char_skill_trees;

create policy "char_quests_read" on public.char_quests for select using (true);
create policy "char_skill_trees_read" on public.char_skill_trees for select using (true);