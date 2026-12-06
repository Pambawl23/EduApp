# EduApp

Application Flutter reliée à une API PHP et une base MySQL locale. Firebase n'est
pas utilisé.

## Préparer MySQL

1. Démarrez votre serveur MySQL local.
2. Créez les tables et la base :

   ```sh
   mysql -u root -p < backend/schema.sql
   ```

3. Créez un utilisateur MySQL dédié dans le client MySQL :

   ```sql
   CREATE USER 'eduapp'@'127.0.0.1' IDENTIFIED BY 'choisir-un-mot-de-passe-local';
   GRANT ALL PRIVILEGES ON eduapp.* TO 'eduapp'@'127.0.0.1';
   ```

   Ne réutilisez pas le mot de passe de l'exemple et ne le commitez pas.

## Démarrer l'API PHP

Dans le terminal qui lancera le serveur :

```sh
export DB_DSN='mysql:host=127.0.0.1;port=3306;dbname=eduapp;charset=utf8mb4'
export DB_USER='eduapp'
export DB_PASSWORD='votre-mot-de-passe-local'
php -S 0.0.0.0:8000 -t backend/public backend/public/index.php
```

Le serveur doit rester ouvert pendant l'utilisation de l'application.

## Créer le compte administrateur

Dans un autre terminal, configurez les mêmes variables `DB_DSN`, `DB_USER` et
`DB_PASSWORD`, puis lancez :

```sh
php backend/bin/create-admin.php admin@example.com Admin EduApp
```

Le script demande le mot de passe sans l'ajouter au dépôt. L'inscription depuis
l'application crée uniquement des comptes apprenants ; le rôle administrateur
ne peut être accordé que depuis ce script.

Pour réinitialiser le mot de passe d'un compte administrateur existant, lancez
dans ce même terminal :

```sh
php backend/bin/reset-admin-password.php admin@example.com
```

Le script demande le nouveau mot de passe sans l'afficher ni l'enregistrer dans
le dépôt.

## Lancer Flutter

L'URL par défaut `http://10.0.2.2:8000/api/` convient à l'émulateur Android.
Pour l'iOS Simulator ou une autre adresse, remplacez-la au lancement :

```sh
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/
```

Sur un appareil physique, utilisez l'adresse IP locale de l'ordinateur qui
héberge PHP. L'HTTP en clair est autorisé uniquement dans le manifeste Android
de débogage ; configurez HTTPS avant toute distribution de production.

## Fonctionnalités API

- Inscription, connexion et déconnexion par jeton Bearer.
- Création et consultation des formations.
- Création et consultation des cours, modification et suppression réservées
  aux administrateurs.
- Création et consultation des examens avec leurs questions.
- Les mots de passe sont hachés et seuls les hachages des jetons sont stockés
  dans MySQL.

## Vérifications

```sh
flutter test
flutter analyze
```

Les tests Flutter utilisent un faux client HTTP. Les opérations réelles
nécessitent le serveur MySQL et l'API démarrés selon les étapes ci-dessus.
