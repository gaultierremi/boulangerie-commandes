-- v29 : vitrines des magasins (production pour la vente en magasin, clients sans commande)
alter table clients add column if not exists kind text not null default 'pro';
insert into clients (name,code,kind) select v.n, upper(substr(md5(random()::text),1,10)), 'vitrine' from (values ('Vitrine — magasin Liège'),('Vitrine — magasin Stavelot')) v(n) where not exists (select 1 from clients where name=v.n);
select string_agg(name||' ('||kind||')',', ') from clients where kind<>'pro';
