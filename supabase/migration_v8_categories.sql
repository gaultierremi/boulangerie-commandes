-- Migration v8 : 4 familles de commande (Kevin, 14/12/2026) : Pains, Sucrés, Biscuits, Salés (+ Farines à part)
begin;
update products set category='Sucrés' where category in ('Viennoiseries','Pâtisseries') or name='Pain au cacao';
update products set category='Salés' where category='Miches' or name in ('Focaccia (au kg)','Petite focaccia (200 g)','Pizza');
commit;
