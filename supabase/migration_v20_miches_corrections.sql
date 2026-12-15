-- Corrections Céline 15/12 : tomate-comté 125+125 g/kg ; jalapeños-cheddar 100+100 g/kg ; pâtons 90 g garniture comprise
begin;
update ingredient_parts set qty=0.125 where ingredient_id=(select id from ingredients where name='Pâte miche tomate-comté') and part_id in (select id from ingredients where name in ('Emmental ou comté','Tomates séchées'));
update ingredient_parts set qty=0.1 where ingredient_id=(select id from ingredients where name='Pâte miche jalapeños-cheddar') and part_id in (select id from ingredients where name in ('Cheddar','Jalapeños'));
update recipe_items set qty=72 where product_id=(select id from products where name='Miche tomate-comté');
update recipe_items set qty=75 where product_id=(select id from products where name='Miche jalapeños-cheddar');
commit;
select string_agg(x,' ### ') from (select i.name||': '||(select string_agg(pi.name||' '||round(ip.qty*1000,1),', ' order by pi.name) from ingredient_parts ip join ingredients pi on pi.id=ip.part_id where ip.ingredient_id=i.id) x from ingredients i where i.name in ('Pâte miche tomate-comté','Pâte miche jalapeños-cheddar')
union all select p.name||' => '||r.qty from products p join recipe_items r on r.product_id=p.id where p.name in ('Miche tomate-comté','Miche jalapeños-cheddar')) z;
