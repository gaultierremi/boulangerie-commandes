-- v22 : Grosse miche nature, 120 g de pâte à miches (Céline 15/12). Prix à recevoir : créée masquée.
begin;
insert into products (name,category,pole_id,unit,price,sort,active,batch_yield)
select 'Grosse miche nature',m.category,m.pole_id,m.unit,0,m.sort,false,1 from products m where m.name='Miche nature' and not exists (select 1 from products where name='Grosse miche nature');
delete from recipe_items where product_id=(select id from products where name='Grosse miche nature');
insert into recipe_items (product_id,ingredient_id,qty) select (select id from products where name='Grosse miche nature'),(select id from ingredients where name='Pâte à miches'),120;
commit;
select string_agg(p.name||' | '||p.category||' | prix '||p.price||' | actif '||p.active||' | '||i.name||' '||r.qty,' ### ') from products p join recipe_items r on r.product_id=p.id join ingredients i on i.id=r.ingredient_id where p.name='Grosse miche nature';
