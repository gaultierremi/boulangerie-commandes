-- v26 (appliqué le 15/12) : étapes des pains d'après la feuille de Kevin
-- recipe_items.step : 1 = autolyse (farines + eau), 2 = levain + eau de bassinage + sel, 3 = graines/ajouts
-- Eau de bassinage = part de l'eau ajoutée à l'étape 2 (Juste 633/7533, Mi 600/7800, Grizzzli 700/9100, Paysan 800/13075,
-- Especial Xavi 240/3940, White 500/6500, Prosta+ 500/6500, Level 500/6700, Fermier 730/9830, Tic & Tac 340/4240, Fermière 375/4725)
alter table recipe_items add column if not exists step smallint;
