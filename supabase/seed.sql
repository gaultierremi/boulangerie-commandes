-- =====================================================================
--  Données d'EXEMPLE (facultatif) — pour la démonstration.
--  Tout se modifie ou se supprime ensuite depuis l'espace admin.
--  À lancer APRÈS schema.sql, une seule fois.
-- =====================================================================

update settings set shop_name = 'Au Four et au Jardin', cutoff = '14:00', closed_days = '{}',
  pickup_info = 'Retrait au magasin — Saint-Léonard, Liège' where id = 1;

with ing(name, unit) as (values
  ('Farine blanche T65','g'),('Farine grise T80','g'),('Eau','ml'),('Sel','g'),('Levure','g'),
  ('Beurre de tourage','g'),('Lait','ml'),('Sucre','g'),('Œufs','pièce'),('Barres de chocolat','pièce'))
insert into ingredients (name, unit) select name, unit from ing
where not exists (select 1 from ingredients);

with p(name, category, price, sort) as (values
  ('Pain blanc','Pains',2.60,1),('Pain gris','Pains',2.80,2),('Baguette','Pains',1.40,3),
  ('Croissant','Viennoiseries',1.20,1),('Pain au chocolat','Viennoiseries',1.40,2))
insert into products (name, category, price, sort) select * from p
where not exists (select 1 from products);

with r(product, ingredient, qty) as (values
  ('Pain blanc','Farine blanche T65',500),('Pain blanc','Eau',330),('Pain blanc','Sel',10),('Pain blanc','Levure',8),
  ('Pain gris','Farine grise T80',500),('Pain gris','Eau',340),('Pain gris','Sel',10),('Pain gris','Levure',8),
  ('Baguette','Farine blanche T65',250),('Baguette','Eau',170),('Baguette','Sel',5),('Baguette','Levure',4),
  ('Croissant','Farine blanche T65',50),('Croissant','Beurre de tourage',28),('Croissant','Lait',15),('Croissant','Sucre',6),
  ('Croissant','Levure',2),('Croissant','Sel',1),('Croissant','Œufs',0.1),
  ('Pain au chocolat','Farine blanche T65',50),('Pain au chocolat','Beurre de tourage',28),('Pain au chocolat','Lait',15),
  ('Pain au chocolat','Sucre',6),('Pain au chocolat','Levure',2),('Pain au chocolat','Sel',1),('Pain au chocolat','Barres de chocolat',2))
insert into recipe_items (product_id, ingredient_id, qty)
select p.id, i.id, r.qty from r join products p on p.name = r.product join ingredients i on i.name = r.ingredient
on conflict do nothing;

insert into clients (name, kind, code) values
  ('Hôtel du Parc (exemple)','pro','PARC2026'),
  ('Café Le Coin (exemple)','pro','COIN2026')
on conflict do nothing;
