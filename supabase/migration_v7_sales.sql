-- Migration v7 : salés (Kevin, 14/12/2026) — pâte à focaccia commune : plaque ≈ 2,8 kg, pizza 125 g, petite focaccia 200 g
begin;
insert into ingredients (name,unit) select 'Huile d''olive','g' where not exists (select 1 from ingredients where name='Huile d''olive');
insert into ingredients (name,unit,prep_note) select 'Pâte à focaccia','g','Farine + eau à 30 °C + levain + levure ; après 30 min sel et huile ; 3 rabats à 30 min ; frigo' where not exists (select 1 from ingredients where name='Pâte à focaccia');
delete from ingredient_parts where ingredient_id=(select id from ingredients where name='Pâte à focaccia');
insert into ingredient_parts select (select id from ingredients where name='Pâte à focaccia'), i.id, v.q/2505.0
 from (values ('Farine T65',1300),('Eau',1050),('Levure',10),('Huile d''olive',70),('Sel',25),('Levain miches',50)) v(n,q) join ingredients i on i.name=v.n;
-- Petite focaccia : nouveauté, créée inactive (prix à fixer avant de l'activer)
insert into products (name,category,pole_id,unit,price,sort,active)
 select 'Petite focaccia (200 g)', category, pole_id, 'pièce', 0, sort, false from products where name='Focaccia (au kg)'
 and not exists (select 1 from products where name='Petite focaccia (200 g)');
create temp table sal(p text, yld numeric, grams numeric) on commit drop;
insert into sal values ('Focaccia (au kg)',2.8,2505),('Pizza',1,125),('Petite focaccia (200 g)',1,200);
delete from recipe_items where product_id in (select id from products where name in (select p from sal));
insert into recipe_items (product_id,ingredient_id,qty)
 select pr.id,(select id from ingredients where name='Pâte à focaccia'),sal.grams from sal join products pr on pr.name=sal.p;
update products pr set batch_yield=sal.yld from sal where pr.name=sal.p;
commit;
