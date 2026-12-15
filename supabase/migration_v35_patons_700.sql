-- v35 : pâtons crus pesés à 700 g (graines comprises) pour un pain de 600 g cuit.
-- 1 kg cuit -> 1 166,67 g cru ; 1,5 kg cuit -> 1 750 g cru (même règle 700 -> 600).
-- Especial Xavi : pâton de 500 g garniture du mois comprise (garniture de référence : 600 g pour 3 600 g de pâte).
-- Baguette, pain au cacao et Paris 13e inchangés.
with t as (
  select p.id, p.name,
    sum(ri.qty) filter (where i.unit in ('g','ml')) tot,
    sum(ri.qty) filter (where i.unit in ('g','ml') and coalesce(ri.step,0) <> 3) base,
    case when p.name ilike 'especial xavi%' then 500
         when p.name ~ '1,5 kg' then 1750
         when p.name ~ '1 kg' then 7000.0/6
         else 700 end w
  from products p join recipe_items ri on ri.product_id = p.id join ingredients i on i.id = ri.ingredient_id
  where p.category = 'Pains' and p.active
    and p.name !~* '^(baguette|pain au cacao|paris 13e)'
  group by p.id),
n as (select id, name, w, base, tot,
        round(case when name ilike 'especial xavi%' then (tot + tot/6.0) / w else tot / w end, 3) y from t)
update products p set batch_yield = n.y from n where p.id = n.id;

-- consignes « prélever … g » recalculées
with t as (
  select p.id, p.batch_yield y,
    sum(ri.qty) filter (where i.unit in ('g','ml') and coalesce(ri.step,0) <> 3) base,
    sum(ri.qty) filter (where i.unit in ('g','ml') and ri.step = 3) gr
  from products p join recipe_items ri on ri.product_id = p.id join ingredients i on i.id = ri.ingredient_id
  where p.category = 'Pains' and p.active group by p.id)
update recipe_steps s set label =
  split_part(s.label, ':', 1) || ' : prélever ' || round(t.base / t.y) || ' g par pain et ajouter ' ||
  case when coalesce(t.gr,0) > 0 then round(t.gr / t.y) || ' g de graines' else 'les graines du mois' end ||
  ' (pâton ' || case when s.label ilike '%graines du mois%' then '± 500 g' else round((t.base + coalesce(t.gr,0)) / t.y) || ' g' end || ')'
from t where s.product_id = t.id and s.label ilike '%prélever%';
