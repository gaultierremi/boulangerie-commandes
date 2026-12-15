-- v25 : délai des préparations (jours avant le retrait) pour les sortir sur la bonne feuille
alter table ingredients add column if not exists lead_days int not null default 0;
update ingredients set lead_days=2 where name='Levain de base';
update ingredients set lead_days=1 where name in ('Levain de production blanc','Levain de production gris','Levain baguette');
select string_agg(name||' J-'||lead_days,', ') from ingredients where lead_days>0;
