select (select count(*) from public.monster_drops_backup_20261207) as drop_yedek,
       (select count(*) from public.monster_drops) as drop_yeni,
       (select count(*) from public.item_groups) as grup_satiri;