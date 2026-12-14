-- Migration v10 : précisions des vocaux de Céline (15/12/2026)
begin;
update products set name='Bun''s (pain rond burger, sésame en décoration)' where name='Bun''s';
update ingredients set name='Haché porc et bœuf' where name='Viande hachée';
commit;
