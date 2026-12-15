-- v36 : clients ponctuels (créés depuis « Nouvelle commande », hors liste des clients réguliers)
alter table clients add column if not exists one_shot boolean not null default false;
-- remise à zéro après les tests du 18/12/2026 (exécutée une fois)
-- delete from order_items where order_id in (select id from orders where pickup_date = '2026-12-18');
-- delete from orders where pickup_date = '2026-12-18';
