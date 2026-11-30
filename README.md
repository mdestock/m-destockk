# HALO — Studio OS

Tableau de bord de gestion de studio : clients, planning, prestations, facturation, paramètres.

## Deux modes

- **Local** (par défaut, `config.js` vide) : les données sont enregistrées dans le navigateur.
- **En ligne avec Supabase** (`config.js` rempli) : base de données partagée, page publique « Devenir client »
  pour les inscriptions, et espace studio protégé par connexion. Les nouvelles inscriptions apparaissent en direct.

## Brancher Supabase

1. Créez un projet sur supabase.com (le plan gratuit suffit).
2. SQL Editor → collez le contenu de `supabase.sql` → Run.
3. Authentication → Users → **Add user** : créez votre compte admin (e-mail + mot de passe).
   Puis dans le SQL Editor : `insert into public.admins (email) values ('votre@email.fr');`
4. Authentication → Sign In / Providers → désactivez **Allow new users to sign up** (seul votre compte doit pouvoir se connecter).
5. Project Settings → API : copiez *Project URL* et la clé *anon public* dans `config.js`.

Les clients s'inscrivent sur la page d'accueil du site. Vous vous connectez via « Espace studio · se connecter »
(ou directement avec l'adresse du site suivie de `#studio`).
