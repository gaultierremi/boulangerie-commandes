-- Fusion : tournesol + oignon + poivre rose = une seule miche (appliqué le 15/12)
begin;
update products set name='Miche tournesol-oignon-poivre rose' where name='Miche graines de tournesol';
update products set active=false where name in ('Miche oignon','Miche poivre rose');
delete from products p where p.name in ('Miche oignon','Miche poivre rose') and not exists (select 1 from order_items oi where oi.product_id=p.id);
commit;
