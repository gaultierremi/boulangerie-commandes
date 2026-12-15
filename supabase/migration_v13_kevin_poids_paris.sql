-- Migration v13 : poids cuits (financier 85 g, babka 400 g, palet breton 25 g) + Paris 13e
begin;
insert into ingredients (name,unit) select 'Farine de petit épeautre','g' where not exists (select 1 from ingredients where name='Farine de petit épeautre');
update products set name='Financiers (au kg, ± 85 g/pièce)' where name='Financiers (au kg)';
update products set name='Palets bretons (au kg, ± 25 g/pièce)' where name='Palets bretons (au kg)';
update products set name='Babka (au kg, ± 400 g/pièce)' where name='Babka (au kg)';
-- Babka au kg = 2,5 babkas de 400 g cuit : même recette que la babka pièce x 2,5
delete from recipe_items where product_id=(select id from products where name='Babka (au kg, ± 400 g/pièce)');
insert into recipe_items (product_id,ingredient_id,qty) select (select id from products where name='Babka (au kg, ± 400 g/pièce)'), r.ingredient_id, round(r.qty*2.5,2) from recipe_items r where r.product_id=(select id from products where name='Babka' and unit='pièce');
update products set batch_yield=1 where name='Babka (au kg, ± 400 g/pièce)';
-- Paris 13e : 1 kg petit épeautre, 300 levain miches, 10 levure, 750 eau, 25 sel = 2,085 kg de pâte
delete from recipe_items where product_id=(select id from products where name='Paris 13e (au kg)');
insert into recipe_items (product_id,ingredient_id,qty) select (select id from products where name='Paris 13e (au kg)'),(select id from ingredients where name=n),q from (values ('Farine de petit épeautre',1000),('Levain miches',300),('Levure',10),('Eau',750),('Sel',25)) v(n,q);
update products set batch_yield=2.085 where name='Paris 13e (au kg)';
commit;
