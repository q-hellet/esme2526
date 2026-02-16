# Documentation – Authentification par QR code

## Vue d’ensemble

L’application utilise l’**authentification par QR code** : l’utilisateur se connecte en scannant le QR code de sa carte ou de son badge. Un QR code unique peut être généré à l’inscription et affiché dans le profil.

## Flux d’authentification

### 1. Connexion (LoginPage)

- L’utilisateur ouvre l’app et arrive sur la page de connexion.
- Il clique sur « Se connecter par QR code » (ou équivalent).
- Le scanneur QR s’ouvre ; il vise le QR code de sa carte ou badge.
- L’application lit l’identifiant contenu dans le QR, le compare au mapping (carte → compte) stocké en base.
- Si le QR est reconnu → connexion et accès à l’app (UserPage).
- Si le QR n’est pas reconnu → message « Carte non enregistrée » et proposition d’aller vers l’inscription (RegisterPage).

### 2. Inscription (RegisterPage)

Deux possibilités :

- **QR généré** : l’utilisateur remplit son nom, valide → un compte est créé et un **QR unique** (UUID) est généré. Il est redirigé vers une page qui affiche ce QR (ShowMyQrPage) pour le sauvegarder ou l’imprimer sur une carte/badge.
- **QR scanné** : l’utilisateur remplit son nom puis scanne le QR code d’une carte/badge déjà en sa possession → le compte est créé et ce QR est associé à son compte.

### 3. Affichage du QR (profil)

- Depuis le profil, l’utilisateur peut ouvrir « Mon QR code » (ShowMyQrPage) pour afficher le QR associé à son compte.
- Ce QR peut être exporté en PDF ou partagé (selon les options implémentées).

## Fichiers principaux

| Fichier | Rôle |
|--------|------|
| `lib/screens/login_page.dart` | Page de connexion ; lance le scan QR puis appelle le use case d’auth. |
| `lib/screens/register_page.dart` | Inscription ; formulaire + choix « QR généré » ou « QR scanné ». |
| `lib/screens/qr_scanner_page.dart` | Scan du QR code (caméra). |
| `lib/screens/show_my_qr_page.dart` | Affichage du QR de l’utilisateur (et export PDF / partage). |
| `lib/domain/card_auth_use_case.dart` | Logique métier : `authenticateWithCardId(scanned)`, `registerNewUserWithCardId`, `registerNewUserWithGeneratedQr`, `getCardIdForUser`. |
| `lib/datas/nfc_mapping_repository.dart` | Stockage du mapping identifiant carte (QR) → compte utilisateur (Hive). |

## Format du QR code

- Le contenu scanné est un **identifiant unique** (chaîne de caractères), par exemple un UUID pour les QR générés par l’app, ou un identifiant imprimé sur une carte/badge.
- Cet identifiant est stocké dans la base (mapping « carte → user ») et sert uniquement à retrouver le compte pour la connexion.

## Prérequis

- Appareil avec **caméra** et **autorisation d’accès** pour le scan.
- Pour la génération et l’affichage du QR : dépendances Flutter utilisées (`qr_flutter`, etc.) déjà présentes dans le projet.
