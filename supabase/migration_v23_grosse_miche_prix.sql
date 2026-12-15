-- v23 (appliqué le 15/12) : Grosse miche nature = prix Café Jasette (0,94 HTVA), qui prend ses miches nature à 120 g
begin;
update products set price=0.94, active=true where name='Grosse miche nature';
insert into client_prices (client_id,product_id,price) select c.id,(select id from products where name='Grosse miche nature'),0.94 from clients c where c.name='Café Jasette' on conflict (client_id,product_id) do update set price=excluded.price;
delete from client_prices where client_id=(select id from clients where name='Café Jasette') and product_id=(select id from products where name='Miche nature');
commit;
