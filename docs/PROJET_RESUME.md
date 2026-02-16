# Résumé du Projet ESME2526 - Application de Paris avec Authentification QR code

## 📋 Contexte du Projet

Application Flutter de gestion de paris avec authentification par QR code comme fonctionnalité principale. L’utilisateur se connecte en scannant le QR code de sa carte ou badge (objet connecté / support physique).

## 🎯 Objectifs Principaux

1. **Authentification par QR code** : Se connecter en scannant le QR code de sa carte ou badge
2. **Création de compte avec association carte** : Créer un compte et associer un QR (généré par l’app ou scanné sur une carte/badge)
3. **Gestion de paris** : Interface pour consulter, créer et supprimer des paris
4. **Diversité des paris** : 90% de paris non-sportifs (politique, divertissement, économique) et 10% de paris sportifs (JO d'hiver)

## 🏗️ Architecture Technique

### Stack Technologique
- **Framework** : Flutter (Dart)
- **Base de données locale** : Hive CE (NoSQL)
- **Stockage léger** : SharedPreferences
- **QR code** : scan (mobile_scanner / caméra), génération et affichage (qr_flutter)
- **Génération d'ID** : uuid

### Architecture en Couches

```
┌─────────────────────────────────────┐
│     PRESENTATION (UI)               │
│  - LoginPage                        │
│  - RegisterPage                     │
│  - UserPage                         │
│  - HomePage (liste des paris)      │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│     DOMAIN (Use Cases)              │
│  - NfcAuthUseCase                   │
│  - UserUseCase                      │
│  - CreateBetUseCase                 │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│     DATA (Repositories)            │
│  - NfcMappingRepository (Hive)    │
│  - UserRepository (SharedPrefs)   │
│  - BetRepositoryHive (Hive)        │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│     CARTE / QR (mapping)            │
│  - NfcService                       │
│  - NfcServiceInterface              │
└─────────────────────────────────────┘
```

## 🔐 Système d'Authentification par QR code

### Principe de Fonctionnement

**Utilisation d’un identifiant unique (QR code) sur carte ou badge**

L’utilisateur possède un support (carte, badge) sur lequel figure un QR code. Ce QR contient un identifiant unique :
- **Unique** : Chaque carte/badge a un identifiant différent (généré à l’inscription ou imprimé)
- **Scannable** : La caméra lit le QR pour récupérer l’identifiant
- **Mapping** : L’identifiant est associé à un compte utilisateur dans Hive

### Flux d'Authentification

#### 1. Création de Compte (`RegisterPage`)

- **Option A – QR généré** : L’utilisateur remplit son nom → l’app crée le compte et génère un QR unique → affichage du QR (ShowMyQrPage) pour sauvegarde/impression sur carte.
- **Option B – QR scanné** : L’utilisateur remplit son nom → scanne le QR d’une carte/badge → création du compte et association de ce QR au compte → Connexion automatique → UserPage.

**Fichiers impliqués :**
- `lib/screens/register_page.dart` : Interface utilisateur
- `lib/domain/card_auth_use_case.dart` : Logique métier (`registerNewUserWithGeneratedQr`, `registerNewUserWithCardId`)
- `lib/screens/qr_scanner_page.dart` : Scan du QR
- `lib/datas/nfc_mapping_repository.dart` : Stockage du mapping identifiant carte → User

#### 2. Connexion (`LoginPage`)

```
Utilisateur → Clique "Se connecter par QR code"
           → Ouvre le scanneur et vise le QR de sa carte/badge
           → Application lit l’identifiant du QR
           → Recherche dans le mapping (carte → User)
           → Si trouvé → Connexion réussie → UserPage
           → Si non trouvé → Redirection vers RegisterPage
```

**Fichiers impliqués :**
- `lib/screens/login_page.dart` : Interface utilisateur
- `lib/domain/card_auth_use_case.dart` : Logique métier (`authenticateWithCardId(scanned)`)
- `lib/screens/qr_scanner_page.dart` : Scan du QR
- `lib/datas/nfc_mapping_repository.dart` : Recherche dans le mapping

### Modèles de Données

#### NfcCardMapping (Hive)
```dart
class NfcCardMapping {
  final String cardUserId;      // Identifiant de la carte (contenu du QR)
  final String userAccountId;    // ID du compte utilisateur
  final DateTime createdAt;       // Date de création
  DateTime? lastUsedAt;          // Date de dernière utilisation
}
```

#### User (SharedPreferences)
```dart
class User {
  final String id;               // UUID v4
  final String name;
  final String imgProfilUrl;
  final Wallet wallet;
  final List<Bet> inProgressBets;
  final List<Bet> completedBets;
  final List<Bet> canceledBets;
  final List<Bet> wishlistedBets;
}
```

## 📊 Gestion des Paris

### Répartition des Paris (50 paris au total)

- **15 paris politiques** (30%)
  - Élections, référendums, réformes, nominations gouvernementales, etc.
  
- **15 paris divertissement** (30%)
  - Cinéma (Oscars, Cannes), musique (Grammy), télévision, jeux vidéo, festivals, etc.
  
- **15 paris économiques** (30%)
  - PIB, inflation, bourse (CAC 40), cryptomonnaie, entreprises, immobilier, etc.
  
- **5 paris JO d'hiver** (10%)
  - Ski alpin, patinage artistique, biathlon, snowboard, saut à ski

### Fonctionnalités des Paris

1. **Affichage** : Liste des paris avec icônes Material et couleurs dynamiques
2. **Création** : Bouton "+" sur la page d'accueil (uniquement sur HomePage)
3. **Suppression** : Bouton "Supprimer" sous chaque pari
4. **Visualisation** : Page de détail pour chaque pari

### Représentation Visuelle

Chaque pari affiche :
- **Icône Material** : Déterminée automatiquement selon le titre
  - Politique → `Icons.how_to_vote` (bleu foncé)
  - Divertissement → `Icons.movie` (violet)
  - Économie → `Icons.trending_up` (vert)
  - JO d'hiver → `Icons.ac_unit` (bleu clair)
- **Dégradé de couleur** : Basé sur la catégorie du pari
- **Informations** : Titre, description, cotes, dates

## 📁 Structure des Fichiers Principaux

### QR code / Carte
- `lib/screens/qr_scanner_page.dart` : Scan du QR code (caméra)
- `lib/screens/show_my_qr_page.dart` : Affichage et partage du QR utilisateur

### Domain (Use Cases)
- `lib/domain/card_auth_use_case.dart` : Authentification et création de compte par QR (scan ou généré)
- `lib/domain/user_use_case.dart` : Gestion des utilisateurs
- `lib/domain/create_bet_use_case.dart` : Création de paris

### Data (Repositories)
- `lib/datas/nfc_mapping_repository.dart` : Mapping identifiant carte (QR) → utilisateur (Hive)
- `lib/datas/user_repository.dart` : Gestion des utilisateurs (SharedPreferences)
- `lib/datas/bet_repository_hive.dart` : Gestion des paris (Hive)
- `lib/datas/user_repository_interface.dart` : Interface du repository utilisateur

### Models
- `lib/models/nfc_card_mapping.dart` : Modèle de mapping carte/QR (Hive typeId: 3)
- `lib/models/user.dart` : Modèle utilisateur
- `lib/models/bet.dart` : Modèle pari
- `lib/models/wallet.dart` : Modèle portefeuille

### Screens
- `lib/screens/login_page.dart` : Page de connexion par QR code (scan)
- `lib/screens/register_page.dart` : Page de création de compte avec QR généré ou scanné
- `lib/screens/user_page.dart` : Page principale avec onglets
- `lib/screens/home_page/` : Liste des paris
- `lib/screens/bet_page.dart` : Détail d'un pari

### Hive Configuration
- `lib/hive/hive_adapters.dart` : Configuration des adapters Hive
- `lib/hive/hive_adapters.g.dart` : Adapters générés (inclut NfcCardMappingAdapter)
- `lib/hive/hive_registrar.g.dart` : Enregistrement des adapters

## 🔧 Modifications Récentes

### 1. Authentification par QR code

- Connexion : scan du QR code de la carte/badge → récupération de l’identifiant → recherche dans le mapping (Hive) → chargement du compte.
- Inscription : soit QR généré par l’app (UUID), soit QR scanné sur une carte/badge ; mapping identifiant → User stocké dans Hive.

**Fichiers principaux :**
- `lib/domain/card_auth_use_case.dart` : `authenticateWithCardId`, `registerNewUserWithCardId`, `registerNewUserWithGeneratedQr`
- `lib/screens/login_page.dart`, `lib/screens/register_page.dart` : UI connexion / inscription
- `lib/screens/qr_scanner_page.dart`, `lib/screens/show_my_qr_page.dart` : scan et affichage du QR
- `lib/datas/nfc_mapping_repository.dart` : mapping carte (identifiant QR) → utilisateur

### 2. Diversification des Paris

**Avant :**
- 50 paris tous sportifs

**Après :**
- 45 paris non-sportifs (politique, divertissement, économique)
- 5 paris JO d'hiver

**Fichiers modifiés :**
- `lib/datas/bet_repository.dart` : Nouvelle liste de 50 paris
- `lib/screens/home_page/widgets/bet_widget.dart` : Fonctions d'icônes et couleurs mises à jour

### 3. Interface Utilisateur

**Modifications :**
- Bouton "+" uniquement sur HomePage (pas sur les autres onglets)
- Bouton "Supprimer" sous chaque pari (remplace la croix)
- Icônes Material dynamiques selon le titre du pari
- Dégradés de couleurs selon la catégorie

**Fichiers modifiés :**
- `lib/screens/user_page.dart` : FloatingActionButton conditionnel
- `lib/screens/home_page/widgets/bet_widget.dart` : Nouveau design avec bouton supprimer

## 🔄 Flux Utilisateur Complet

```
┌─────────────────┐
│   LoginPage     │
│  (QR code only) │
└────────┬────────┘
         │
         ├─ QR reconnu → ✅ Connexion → UserPage
         │
         └─ QR non reconnu → RegisterPage
                                    │
                                    ├─ Formulaire rempli
                                    ├─ QR généré ou scanné
                                    ├─ Création compte
                                    ├─ Création mapping
                                    └─ ✅ Connexion → UserPage
```

## 📱 Configuration

- **Caméra** : autorisation d’accès à la caméra pour le scan des QR codes (Android : `AndroidManifest.xml` ; iOS : `Info.plist` si nécessaire).
- Authentification par QR code uniquement (caméra requise).

## 🗄️ Stockage des Données

### Hive (Base de données NoSQL locale)
- **Box "nfcCardMappings"** : Associations identifiant carte (QR) → utilisateur
- **Box "bets"** : Liste des paris disponibles
- **Box "userBets"** : Paris des utilisateurs

### SharedPreferences (Stockage clé-valeur)
- **Données utilisateur** : ID, nom, image, portefeuille
- **Listes de paris** : IDs des paris en cours, complétés, annulés, favoris
- **Utilisateur actuel** : ID de l'utilisateur connecté

## ✅ État Actuel du Projet

### Fonctionnalités Implémentées

✅ Authentification par QR code (connexion en scannant le QR de sa carte/badge)  
✅ Création de compte avec QR généré ou QR scanné (association carte → compte)  
✅ Affichage et partage du QR utilisateur (profil)  
✅ Gestion multi-utilisateurs avec mapping identifiant carte → compte  
✅ Liste de 50 paris diversifiés (90% non-sportifs, 10% JO d'hiver)  
✅ Création de paris (bouton + sur HomePage uniquement)  
✅ Suppression de paris (bouton sous chaque pari)  
✅ Affichage visuel avec icônes Material et couleurs dynamiques  
✅ Interface utilisateur complète avec navigation  

### Fichiers Clés

**QR / Carte :**
- `lib/domain/card_auth_use_case.dart` : Logique d'authentification par QR
- `lib/datas/nfc_mapping_repository.dart` : Stockage des mappings carte → user
- `lib/screens/qr_scanner_page.dart` : Scan QR

**UI :**
- `lib/screens/login_page.dart` : Connexion par scan QR
- `lib/screens/register_page.dart` : Création de compte (QR généré ou scanné)
- `lib/screens/user_page.dart` : Page principale
- `lib/screens/home_page/` : Liste des paris

**Données :**
- `lib/models/nfc_card_mapping.dart` : Modèle de mapping
- `lib/datas/user_repository.dart` : Gestion utilisateurs
- `lib/datas/bet_repository.dart` : Liste des paris

## 🎯 Points Clés du Fonctionnement QR

1. **Identifiant unique** : Chaque carte/badge a un QR contenant un identifiant unique (généré ou imprimé)
2. **Scan** : L’application scanne le QR avec la caméra pour récupérer l’identifiant
3. **Mapping** : Association identifiant (carte) → Compte utilisateur stockée dans Hive
4. **Connexion** : Scan du QR reconnu → chargement du compte et accès à l’app
5. **Inscription** : QR généré (UUID) ou QR scanné, puis enregistrement du mapping

## 📝 Notes Techniques

- **TypeId Hive** : NfcCardMapping utilise typeId 3
- **UUID** : Génération d'IDs utilisateurs avec uuid v4
- **Multi-utilisateurs** : Support de plusieurs comptes avec préfixes par userId dans SharedPreferences
- **iOS / Android** : Autorisation caméra pour le scan QR

## 🚀 Prochaines Étapes Possibles

- Tests sur différents appareils (scan QR en conditions réelles)
- Amélioration de la gestion d’erreurs (QR illisible, pas de caméra)
- Ajout de fonctionnalités supplémentaires (déconnexion, changement de carte)
- Optimisation de l'interface utilisateur
