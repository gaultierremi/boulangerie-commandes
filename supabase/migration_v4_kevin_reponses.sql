-- Migration v4 : réponses de Kevin (10/12/2026) — levain blanc/gris, farines exactes, formats 1 kg / 1,5 kg
begin;
-- Farines : noms exacts
update ingredients set name='Farine épeautre blanc' where name='Farine épeautre';
update ingredients set name='Farine de seigle intégral' where name='Farine de seigle';
update ingredients set name='Farine épeautre complet T100 (Commandeurs)' where name='Farine Complet (type à préciser)';
insert into ingredients (name,unit) select 'Farine Tradition sauvage (Bourgeois)','g' where not exists (select 1 from ingredients where name='Farine Tradition sauvage (Bourgeois)');
-- Mi (et Grizzzli) : T80
update recipe_items set ingredient_id=(select id from ingredients where name='Farine T80 (Bourgeois)')
 where ingredient_id=(select id from ingredients where name='Farine Mi (type à préciser)');
delete from ingredients where name='Farine Mi (type à préciser)';
-- Baguette : Tradition sauvage
update recipe_items set ingredient_id=(select id from ingredients where name='Farine Tradition sauvage (Bourgeois)')
 where product_id=(select id from products where name='Baguette') and ingredient_id=(select id from ingredients where name='Farine T80 (Bourgeois)');
-- Levains de production blanc / gris
update ingredients set name='Levain de production blanc' where name='Levain de production (blanc/gris à préciser)';
insert into ingredients (name,unit,prep_note) select 'Levain de production gris','g','J-1 au matin' where not exists (select 1 from ingredients where name='Levain de production gris');
delete from ingredient_parts where ingredient_id=(select id from ingredients where name='Levain de production gris');
insert into ingredient_parts select (select id from ingredients where name='Levain de production gris'),(select id from ingredients where name='Levain de base'),0.5;
insert into ingredient_parts select (select id from ingredients where name='Levain de production gris'),(select id from ingredients where name='Farine T100 rouge (Commandeurs)'),0.3;
insert into ingredient_parts select (select id from ingredients where name='Levain de production gris'),(select id from ingredients where name='Eau'),0.2;
update recipe_items set ingredient_id=(select id from ingredients where name='Levain de production gris')
 where ingredient_id=(select id from ingredients where name='Levain de production blanc')
   and product_id in (select id from products where name in ('Le Mi','Grizzzli','Le Paysan','Level Complete','La Fermière'));
-- Formats : pâton 700 g (pain 600 g), 1,2 kg (pain 1 kg), 1,7 kg (pain 1,5 kg) => même recette, rendement ajusté
create temp table fmt(variant text, base text, yld numeric) on commit drop;
insert into fmt values ('Juste Leblanc 1 kg','Juste Leblanc',3.5),('Le Mi 1 kg','Le Mi',3.5),('Le Paysan 1 kg','Le Paysan',3.5),
 ('Le Paysan 1,5 kg','Le Paysan',6*700/1700.0),('Prosta+ 1 kg','Prosta+',3.5),('Le Fermier 1 kg','Le Fermier',3.5);
delete from recipe_items where product_id in (select p.id from products p join fmt on p.name=fmt.variant);
delete from recipe_steps where product_id in (select p.id from products p join fmt on p.name=fmt.variant);
insert into recipe_items (product_id,ingredient_id,qty)
 select v.id, ri.ingredient_id, ri.qty from fmt join products v on v.name=fmt.variant join products b on b.name=fmt.base join recipe_items ri on ri.product_id=b.id;
insert into recipe_steps (product_id,step_no,label,days_before,pole_id)
 select v.id, s.step_no, s.label, s.days_before, s.pole_id from fmt join products v on v.name=fmt.variant join products b on b.name=fmt.base join recipe_steps s on s.product_id=b.id;
update products p set batch_yield=fmt.yld from fmt where p.name=fmt.variant;
commit;
