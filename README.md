# ESME2526 – Application de paris et jeux casino

Projet Flutter : application de paris avec authentification par QR code, gestion de paris (politique, divertissement, économique, sportif) et jeux casino (Blackjack, Machine à sous).

## Prérequis

- Flutter SDK (SDK ^3.9.2)
- Appareil avec caméra pour le scan des QR codes

## Installation et lancement

```bash
# Dépendances
flutter pub get

# Génération du code (Hive, etc.)
flutter pub run build_runner build

# Lancer l'application
flutter run
```

## Structure du projet

- **`lib/`** – Code source (écrans, domain, data, models, services, QR)
- **`docs/`** – Documentation détaillée (voir ci‑dessous)

## Documentation

La documentation est dans le dossier **`docs/`** :

| Fichier | Description |
|--------|-------------|
| [docs/PROJET_RESUME.md](docs/PROJET_RESUME.md) | Résumé du projet, architecture, paris, QR, structure des fichiers |
| [docs/QR_AUTHENTICATION.md](docs/QR_AUTHENTICATION.md) | Authentification par QR code (connexion par scan, carte/badge) |
| [docs/README.md](docs/README.md) | Index de la documentation |

## Fonctionnalités principales

- **Authentification par QR code** : connexion en scannant le QR code de sa carte/badge ; création de compte puis association d’un QR
- **Paris** : liste, création, suppression ; 50 paris (90 % non‑sportifs, 10 % JO d’hiver)
- **Jeux** : Blackjack (avec roue multiplicateur), Machine à sous (jetons, parties gratuites)
- **Profil** : portefeuille de jetons, mes paris, affichage de son QR code, etc.

## Dépôt

- Dépôt Git : [https://github.com/jipspaul/esme2526](https://github.com/jipspaul/esme2526)
