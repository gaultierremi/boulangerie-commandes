-- Migration v14 : pâte de base des miches (Kevin, 15/12) : 8,46 kg
begin;
insert into ingredients (name,unit,prep_note) select 'Pâte à miches','g','Base des miches : 2 kg épeautre blanc (sac rose Commandeurs), 2 kg T65 Bourgeois (sac vert clair), 2800 eau, 100 sucre, 100 sel, 160 levure, 1200 levain miches → ± 8 kg' where not exists (select 1 from ingredients where name='Pâte à miches');
delete from ingredient_parts where ingredient_id=(select id from ingredients where name='Pâte à miches');
insert into ingredient_parts select (select id from ingredients where name='Pâte à miches'),(select id from ingredients where name='Farine épeautre blanc'),0.239234;
insert into ingredient_parts select (select id from ingredients where name='Pâte à miches'),(select id from ingredients where name='Farine T65'),0.239234;
insert into ingredient_parts select (select id from ingredients where name='Pâte à miches'),(select id from ingredients where name='Eau'),0.334928;
insert into ingredient_parts select (select id from ingredients where name='Pâte à miches'),(select id from ingredients where name='Sucre'),0.011962;
insert into ingredient_parts select (select id from ingredients where name='Pâte à miches'),(select id from ingredients where name='Sel'),0.011962;
insert into ingredient_parts select (select id from ingredients where name='Pâte à miches'),(select id from ingredients where name='Levure'),0.019139;
insert into ingredient_parts select (select id from ingredients where name='Pâte à miches'),(select id from ingredients where name='Levain miches'),0.143541;
commit;
