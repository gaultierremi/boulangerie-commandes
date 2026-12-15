-- Quiche : pas de lait, uniquement crème (appliqué le 15/12)
delete from recipe_items where product_id=(select id from products where name='Quiche (400 g)') and ingredient_id=(select id from ingredients where name='Lait entier');
