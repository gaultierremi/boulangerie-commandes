-- v38 : réglage par produit « pâte / préparation faite la veille de la cuisson »
-- null = règle par défaut (catégorie Pains = la veille, le reste = le jour même)
alter table products add column if not exists prep_day_before boolean;
update products set prep_day_before = (category = 'Pains') where prep_day_before is null;
