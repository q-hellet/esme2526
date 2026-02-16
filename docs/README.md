# Documentation du projet ESME2526

Ce dossier contient la documentation du projet, à conserver dans le dépôt Git (à la racine ou dans `docs/`).

## Fichiers disponibles

| Fichier | Contenu |
|--------|--------|
| **PROJET_RESUME.md** | Résumé complet du projet : contexte, objectifs, architecture (QR, Hive, couches), gestion des paris, structure des fichiers, état des fonctionnalités. |
| **QR_AUTHENTICATION.md** | Détails sur l’authentification par QR code : connexion par scan, carte/badge, affichage du QR utilisateur. |

## Vue d’ensemble

- **Application** : Flutter (Dart)
- **Données** : Hive (local), SharedPreferences
- **Authentification** : par QR code (scan du QR sur carte/badge pour se connecter)
- **Fonctionnalités** : paris (création, suppression, catégories), jeux (Blackjack, Machine à sous), profil utilisateur

Pour plus de détails, ouvrir [PROJET_RESUME.md](PROJET_RESUME.md).
