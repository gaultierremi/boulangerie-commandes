-- =====================================================================
--  INSTALLATION COMPLÈTE — tout sélectionner, copier, coller dans
--  Supabase > SQL Editor > New query, puis cliquer sur Run.
--  (= schema.sql + seed.sql ; les produits et clients d'exemple se
--   modifient ou se suppriment ensuite dans l'espace admin)
-- =====================================================================

-- =====================================================================
--  Boulangerie — commandes en ligne
--  À coller UNE FOIS dans Supabase > SQL Editor > New query > Run.
--  Peut être relancé sans danger : il ne supprime aucune donnée.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------- Tables ----------------------------------------------------

create table if not exists settings (
  id          int primary key default 1 check (id = 1),
  shop_name   text not null default 'Au Four et au Jardin',
  cutoff      time not null default '14:00',          -- heure limite, la veille du retrait
  closed_days int[] not null default '{}',             -- 0 = dimanche … 6 = samedi
  tz          text not null default 'Europe/Brussels',
  pickup_info text not null default ''                 -- ex. « Retrait dès 6h30 »
);
insert into settings (id) values (1) on conflict do nothing;

create table if not exists ingredients (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  unit       text not null default 'g' check (unit in ('g', 'ml', 'pièce')),
  created_at timestamptz not null default now()
);

create table if not exists products (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  category   text not null default 'Pains',
  price      numeric(8,2) not null default 0 check (price >= 0),
  active     boolean not null default true,
  sort       int not null default 0,
  created_at timestamptz not null default now()
);

-- Recette pour UNE pièce
create table if not exists recipe_items (
  product_id    uuid not null references products(id) on delete cascade,
  ingredient_id uuid not null references ingredients(id) on delete restrict,
  qty           numeric(10,3) not null check (qty >= 0),
  primary key (product_id, ingredient_id)
);

create table if not exists clients (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  kind       text not null default 'pro' check (kind in ('pro', 'part')),
  code       text not null,
  active     boolean not null default true,
  phone      text not null default '',
  email      text not null default '',
  created_at timestamptz not null default now()
);
create unique index if not exists clients_code_uq on clients (upper(code));

create table if not exists orders (
  id          uuid primary key default gen_random_uuid(),
  client_id   uuid not null references clients(id) on delete cascade,
  pickup_date date not null,
  note        text not null default '',
  updated_at  timestamptz not null default now(),
  updated_by  text not null default 'client',
  unique (client_id, pickup_date)
);
create index if not exists orders_date_idx on orders (pickup_date);

create table if not exists order_items (
  order_id   uuid not null references orders(id) on delete cascade,
  product_id uuid not null references products(id) on delete restrict,
  qty        int not null check (qty > 0),
  primary key (order_id, product_id)
);

-- Clôture manuelle d'un jour (en plus de la clôture automatique à l'heure limite)
create table if not exists closures (
  pickup_date date primary key,
  closed_at   timestamptz not null default now()
);

create table if not exists admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

-- ---------- Fonctions utilitaires -------------------------------------

create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from admins where user_id = auth.uid());
$$;

create or replace function local_today() returns date
language sql stable security definer set search_path = public as $$
  select (now() at time zone (select tz from settings where id = 1))::date;
$$;

-- Heure limite pour un jour de retrait : la veille à l'heure réglée, heure belge
create or replace function deadline_for(d date) returns timestamptz
language sql stable security definer set search_path = public as $$
  select ((d - 1) + s.cutoff) at time zone s.tz from settings s where s.id = 1;
$$;

create or replace function is_closed_day(d date) returns boolean
language sql stable security definer set search_path = public as $$
  select extract(dow from d)::int = any (closed_days) from settings where id = 1;
$$;

create or replace function is_locked(d date) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from closures where pickup_date = d) or now() >= deadline_for(d);
$$;

create or replace function next_open_date() returns date
language plpgsql stable security definer set search_path = public as $$
declare t date := local_today();
begin
  for i in 1..30 loop
    if not is_closed_day(t + i) and not is_locked(t + i) then return t + i; end if;
  end loop;
  return null;
end $$;

create or replace function day_info(d date) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'date', d,
    'deadline', deadline_for(d),
    'locked', is_locked(d),
    'manual', exists (select 1 from closures where pickup_date = d),
    'closed_day', is_closed_day(d));
$$;

create or replace function order_json(p_client uuid, d date) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'date', o.pickup_date, 'note', o.note, 'updated_at', o.updated_at,
    'items', coalesce((select jsonb_object_agg(product_id, qty) from order_items where order_id = o.id), '{}'::jsonb))
  from orders o where o.client_id = p_client and o.pickup_date = d;
$$;

-- Enregistre (ou efface si vide) la commande d'un client pour un jour
create or replace function save_order_internal(p_client uuid, p_date date, p_items jsonb, p_note text, p_by text)
returns void language plpgsql security definer set search_path = public as $$
declare oid uuid; total int;
begin
  p_items := coalesce(p_items, '{}'::jsonb);
  if jsonb_typeof(p_items) <> 'object' then raise exception 'QUANTITE_INVALIDE'; end if;
  if exists (select 1 from jsonb_each_text(p_items) e where not (e.value ~ '^\d{1,5}$')) then
    raise exception 'QUANTITE_INVALIDE';
  end if;
  if exists (select 1 from jsonb_each_text(p_items) e
             left join products p on p.id::text = e.key and (p.active or p_by = 'admin')
             where e.value::int > 0 and p.id is null) then
    raise exception 'PRODUIT_INVALIDE';
  end if;
  select coalesce(sum(e.value::int), 0) into total from jsonb_each_text(p_items) e;
  if total = 0 then
    delete from orders where client_id = p_client and pickup_date = p_date;
    return;
  end if;
  insert into orders (client_id, pickup_date, note, updated_at, updated_by)
  values (p_client, p_date, left(coalesce(p_note, ''), 500), now(), p_by)
  on conflict (client_id, pickup_date)
  do update set note = excluded.note, updated_at = now(), updated_by = excluded.updated_by
  returning id into oid;
  delete from order_items where order_id = oid;
  insert into order_items (order_id, product_id, qty)
  select oid, e.key::uuid, e.value::int from jsonb_each_text(p_items) e where e.value::int > 0;
end $$;

-- ---------- API côté client (connexion par code) ----------------------

create or replace function client_session(p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare c clients; d date; prev date;
begin
  select * into c from clients where upper(code) = upper(trim(p_code)) and active;
  if not found then
    perform pg_sleep(0.6);              -- freine les essais de codes au hasard
    raise exception 'CODE_INVALIDE';
  end if;
  d := next_open_date();
  select max(pickup_date) into prev from orders where client_id = c.id and pickup_date < d;
  return jsonb_build_object(
    'client',   jsonb_build_object('id', c.id, 'name', c.name),
    'shop',     (select jsonb_build_object('name', shop_name, 'pickup_info', pickup_info) from settings where id = 1),
    'products', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'name', name, 'category', category, 'price', price)
                                  order by category, sort, name)
                          from products where active), '[]'::jsonb),
    'day',      day_info(d),
    'order',    order_json(c.id, d),
    'last',     case when prev is null then null else order_json(c.id, prev) end);
end $$;

create or replace function client_save_order(p_code text, p_date date, p_items jsonb, p_note text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare c clients;
begin
  select * into c from clients where upper(code) = upper(trim(p_code)) and active;
  if not found then raise exception 'CODE_INVALIDE'; end if;
  if p_date is null or p_date <= local_today() or is_closed_day(p_date) or is_locked(p_date) then
    raise exception 'COMMANDES_CLOTUREES';
  end if;
  perform save_order_internal(c.id, p_date, p_items, p_note, 'client');
  return client_session(p_code);
end $$;

-- ---------- API côté admin --------------------------------------------

create or replace function admin_save_order(p_client uuid, p_date date, p_items jsonb, p_note text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'ACCES_REFUSE'; end if;
  perform save_order_internal(p_client, p_date, p_items, p_note, 'admin');
end $$;

-- Le tout premier compte connecté devient admin (ensuite plus personne)
create or replace function claim_admin() returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not exists (select 1 from admins) then
    insert into admins (user_id) values (auth.uid());
  end if;
  return is_admin();
end $$;

-- ---------- Sécurité ---------------------------------------------------

do $$
declare t text;
begin
  foreach t in array array['settings','ingredients','products','recipe_items','clients','orders','order_items','closures','admins'] loop
    execute format('alter table %I enable row level security', t);
    execute format('drop policy if exists admin_all on %I', t);
    execute format('create policy admin_all on %I for all to authenticated using (is_admin()) with check (is_admin())', t);
  end loop;
end $$;

revoke all on all tables in schema public from anon;
revoke all on all tables in schema public from authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;  -- filtré par RLS : admins seulement

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function client_session(text)                         to anon, authenticated;
grant execute on function client_save_order(text, date, jsonb, text)   to anon, authenticated;
grant execute on function is_admin()                                   to authenticated;
grant execute on function claim_admin()                               to authenticated;
grant execute on function admin_save_order(uuid, date, jsonb, text)    to authenticated;
grant execute on function day_info(date)                               to authenticated;
grant execute on function next_open_date()                             to authenticated;
grant execute on function local_today()                                to authenticated;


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
