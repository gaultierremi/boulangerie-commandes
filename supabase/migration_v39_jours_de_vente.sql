-- v39 : jours de vente par produit (1 = lundi … 7 = dimanche) ; NULL = tous les jours
alter table products add column if not exists sale_days smallint[];

-- liste publique des produits limités à certains jours (lue par la page de commande)
create or replace function public.product_days()
returns table(id uuid, sale_days smallint[])
language sql stable security definer set search_path = public as $$
  select id, sale_days from products where sale_days is not null and cardinality(sale_days) between 1 and 6
$$;
grant execute on function public.product_days() to anon, authenticated;

-- garde-fou serveur : un client ne peut pas commander un produit un jour où il n'est pas vendu (l'admin, si)
create or replace function public.check_sale_day()
returns trigger language plpgsql security definer set search_path = public as $$
declare sd smallint[]; nm text; d date;
begin
  select sale_days, name into sd, nm from products where id = new.product_id;
  if sd is null or cardinality(sd) = 0 or is_admin() then return new; end if;
  select pickup_date into d from orders where id = new.order_id;
  if d is not null and not (extract(isodow from d)::smallint = any(sd)) then
    raise exception 'Le produit « % » n''est pas disponible ce jour-là', nm;
  end if;
  return new;
end $$;
drop trigger if exists trg_sale_day on order_items;
create trigger trg_sale_day before insert or update on order_items
  for each row execute function public.check_sale_day();
