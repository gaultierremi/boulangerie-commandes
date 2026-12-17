-- v37 : formats demandés par Kevin (note du 17/12/2026)
--   • Le Paysan carré  = copie de Le Paysan (même recette, étapes, prix et prix clients), comme les autres carrés
--   • White Rabbit 1,5 kg et Le Mi 1,5 kg = recette du pain rond, pâton 1,75 kg (règle 700 g cru -> 600 g cuit)
--   • Le Mi 1 kg existe déjà
-- PRIX 1,5 kg : à remplacer ci-dessous (HTVA = TVAC / 1,06) avant d'exécuter.
create or replace function _copy_product(src text, dst text, w numeric, new_price numeric, copy_client_prices boolean) returns void language plpgsql as $$
declare s products; nid uuid := gen_random_uuid(); tot numeric;
begin
  select * into s from products where name = src;
  if s.id is null then raise exception 'produit % introuvable', src; end if;
  if exists (select 1 from products where name = dst) then raise notice '% existe déjà', dst; return; end if;
  select sum(ri.qty) filter (where i.unit in ('g','ml')) into tot from recipe_items ri join ingredients i on i.id = ri.ingredient_id where ri.product_id = s.id;
  insert into products select (jsonb_populate_record(null::products, to_jsonb(s) || jsonb_build_object(
      'id', nid, 'name', dst, 'price', coalesce(new_price, s.price),
      'batch_yield', case when w is null then s.batch_yield else round(tot / w, 3) end))).*;
  insert into recipe_items (product_id, ingredient_id, qty, step) select nid, ingredient_id, qty, step from recipe_items where product_id = s.id;
  insert into recipe_steps (product_id, step_no, days_before, label) select nid, step_no, days_before, label from recipe_steps where product_id = s.id;
  if copy_client_prices then
    insert into client_prices (client_id, product_id, price) select client_id, nid, price from client_prices where product_id = s.id;
  end if;
end $$;

select _copy_product('Le Paysan', 'Le Paysan carré', null, null, true);
select _copy_product('White Rabbit', 'White Rabbit 1,5 kg', 1750, /*PRIX_HTVA_WR15*/ null, false);
select _copy_product('Le Mi', 'Le Mi 1,5 kg', 1750, /*PRIX_HTVA_MI15*/ null, false);
drop function _copy_product(text, text, numeric, numeric, boolean);
