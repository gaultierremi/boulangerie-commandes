# Au Four et au Jardin — commandes en ligne

Site de commandes pour les clients professionnels (puis particuliers) d'une boulangerie.

- **Clients** (`index.html`) : connexion par code (ou lien personnel), quantités par article pour le prochain jour de retrait, modifiable jusqu'à l'heure limite (la veille), puis verrouillé automatiquement.
- **Boulangerie** (`admin.html`) : production du jour (quantités par article, détail par client, clients qui n'ont pas commandé), **total des matières premières** calculé depuis les recettes, clôture manuelle, saisie d'une commande pour un client, gestion des produits / recettes / ingrédients / clients / réglages.

Pas de paiement en ligne : retrait et paiement au magasin.

## Architecture

| Partie | Outil | Coût |
|---|---|---|
| Pages web | GitHub Pages (fichiers statiques de ce dépôt) | gratuit |
| Base de données, connexion admin | Supabase (Postgres, région UE) | gratuit (offre Free) |

La sécurité est dans la base (`supabase/schema.sql`) :
- les clients n'ont **aucun accès direct aux tables** ; ils passent par deux fonctions (`client_session`, `client_save_order`) qui vérifient le code, l'heure limite (heure belge) et les produits ;
- l'admin se connecte par e-mail + mot de passe ; seules les personnes listées dans `admins` voient et modifient les données (RLS).

## Mise en route (une seule fois)

1. **Supabase** → créer un projet (région Frankfurt ou Paris).
2. **SQL Editor** → New query → coller `supabase/installation.sql` (schéma + exemples) → Run.
   Ou séparément : `supabase/schema.sql` puis, facultatif, `supabase/seed.sql`.
3. **Authentication → Users → Add user** : e-mail + mot de passe de la boulangère, cocher *Auto Confirm User*.
4. **Authentication → Sign In / Providers** : désactiver *Allow new users to sign up*.
5. **Project Settings → API** : copier l'URL et la clé `anon public` dans `assets/config.js`.
   ⚠️ Jamais la clé `service_role`.
6. **GitHub → Settings → Pages** : Source *Deploy from a branch*, branche `main`, dossier `/ (root)`.
7. Ouvrir `https://<compte>.github.io/boulangerie-commandes/admin.html` et se connecter :
   **le premier compte qui se connecte devient administrateur**, ensuite plus personne.

## Utilisation au quotidien

- Ajouter un client : onglet *Clients* → « Ajouter » → changer le nom → « Copier le lien » et l'envoyer au client.
- Ajouter un produit : onglet *Produits & recettes* → recette **pour une pièce** (g, ml ou pièce).
- Heure limite et jours de fermeture : onglet *Réglages*.

## Développement

Pas de build : HTML + JS + CSS. `assets/vendor/supabase.js` = supabase-js 2.119.2 (UMD), copié pour ne dépendre d'aucun CDN.

## Pistes suivantes

- Commande type récurrente par client (pré-remplie chaque jour)
- E-mail récapitulatif à la clôture
- Ouverture aux particuliers (création de compte, créneau de retrait)
- Site vitrine + nom de domaine
