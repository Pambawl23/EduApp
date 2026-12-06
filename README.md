# EduApp

Application Flutter reliée à une API PHP et une base MySQL locale.

## Préparer MySQL

1. Démarrez votre serveur MySQL local.
2. Créez les tables et la base :
3. Créez un utilisateur MySQL dédié dans le client MySQL :

## Démarrer l'API PHP

Dans le terminal qui lancera le serveur :


Le serveur doit rester ouvert pendant l'utilisation de l'application.

## Lancer Flutter

L'URL par défaut `http://10.0.2.2:8000/api/` convient à l'émulateur Android.
Pour l'iOS Simulator ou une autre adresse, remplacez-la au lancement :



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
