# AQUATEC — Turbidity App 💧

Application mobile Flutter de **surveillance en temps réel de la qualité de l'eau des piscines**, développée dans le cadre d'un stage chez **AQUATEC** (entreprise spécialisée dans la conception et la fabrication d'équipements de traitement de l'eau pour piscines) et d'un projet de fin d'études (PFA) sur les systèmes embarqués et objets connectés.

Le système mesure la **turbidité de l'eau** via un capteur SEN0189 connecté à un ESP32/ESP8266, transmet les données en Wi-Fi vers Firebase, et les affiche en temps réel dans l'application mobile — avec historique, graphiques, alertes et notifications.

---

## 📱 Fonctionnalités

- **Sélection du dispositif** (`login_screen.dart`) — liste les capteurs ESP connectés en temps réel (Realtime Database), avec statut en ligne/hors ligne et adresse IP.
- **Suivi en direct** (`turbidity_screen.dart`) — jauge animée (`gauge_widget.dart`) affichant la turbidité actuelle en NTU, avec code couleur selon la zone (sûre / alerte / critique) et rafraîchissement automatique toutes les 10 secondes.
- **Historique & rapports** (`reports_screen.dart`) — graphique d'évolution de la turbidité (`fl_chart`), statistiques (min/moy/max), comptage des alertes, basés sur l'historique archivé dans Cloud Firestore.
- **Alertes automatiques** (`turbidity_alert_service.dart`) — service d'écoute en arrière-plan qui détecte les dépassements de seuil et crée des notifications dans Firebase.
- **Notifications** (`notification_screen.dart`, `notification_detail_screen.dart`) — liste des alertes avec détail (turbidité, tension, statut, IP, signal Wi-Fi) et suppression.
- **Accueil multi-paramètres** (`home_screen.dart`) — menu extensible vers d'autres mesures (pH, chlore, anti-calcaire...), au-delà de la turbidité déjà implémentée.
- **Paramètres** (`settings_screen.dart`) — unité de mesure (NTU), notifications, mode sombre, déconnexion.

---

## 🏗️ Architecture

```
ESP32 / ESP8266 + capteur SEN0189
          │  (Wi-Fi)
          ▼
Firebase Realtime Database  ──► mesures live + alertes
          │
          │ (archivage périodique)
          ▼
Cloud Firestore  ──► historique pour les rapports/graphiques
          │
          ▼
   Application Flutter (Android / iOS / Web)
```

### Structure des données Firebase

**Realtime Database**

```
devices/
  esp_piscine_1/
    turbidity: 2843.02
    voltage: 3.3
    status: "Eau très trouble"
    device_name: "..."
    ip_address: "..."
    time: "..."

notifications/
  -Nxxxxxxx/
    device_id: "esp_piscine_1"
    turbidity: ...
    voltage: ...
    status: ...
    datetime_iso: "..."
```

**Cloud Firestore**

```
devices/{deviceId}/history/{autoId}
    turbidity: number
    voltage: number
    status: string
    timestamp: Timestamp (serverTimestamp)
```


## 🛠️ Stack technique

| Côté | Technologies |
|---|---|
| Firmware | ESP32 / ESP8266, capteur SEN0189/TSM1, Arduino/ESP-IDF (C/C++) |
| Backend | Firebase Realtime Database, Cloud Firestore |
| Mobile | Flutter, Dart |
| Visualisation | `fl_chart` |
| Autres packages | `firebase_database`, `cloud_firestore`, `intl` |

---

## 📂 Structure du projet

```
lib/
├── main.dart
├── firebase_options.dart
├── models/
│   └── notification_data.dart
├── screens/
│   ├── splash_screen.dart
│   ├── login_screen.dart          # sélection du dispositif
│   ├── home_screen.dart
│   ├── turbidity_screen.dart      # suivi en direct
│   ├── reports_screen.dart        # historique & graphiques
│   ├── notification_screen.dart
│   ├── notification_detail_screen.dart
│   └── settings_screen.dart
├── services/
│   └── turbidity_alert_service.dart
├── theme/
│   └── app_theme.dart
└── widgets/
    ├── bottom_nav_bar.dart
    ├── bottom_nav_bars.dart       # variante avec notifications
    ├── gauge_widget.dart
    └── notification_item.dart
```

---

## 🚀 Installation

### Prérequis
- Flutter SDK installé
- Un projet Firebase avec **Realtime Database** et **Cloud Firestore** activés
- Firebase CLI + FlutterFire CLI

### Étapes

```bash
# 1. Cloner le repo
git clone https://github.com/sabrinellough/turbidity_app.git
cd turbidity_app

# 2. Installer les dépendances
flutter pub get

# 3. Configurer Firebase pour le projet
flutterfire configure
```


### Règles Firebase recommandées

Dans les règles du **Realtime Database**, ajoute un index sur `/notifications` pour permettre la requête `orderByChild('device_id')` :

```json
{
  "rules": {
    "notifications": {
      ".indexOn": "device_id"
    }
  }
}
```

### Lancer l'application

```bash
flutter run
```

---

## 🧪 Simulation & tests matériels

Le firmware ESP a été validé sur plusieurs environnements :
- **ESP-IDF** (VS Code) avec l'API `adc_oneshot` + `adc_cali_curve_fitting`
- **Proteus ISIS** (simulation électronique)
- **Wokwi** (simulateur en ligne, avec un chip personnalisé pour le capteur de turbidité)

---

## 📌 Limitations connues / améliorations futures

- Les paramètres pH, anti-calcaire, chlore et chlore choc sont présents dans l'interface (`home_screen.dart`) mais pas encore implémentés côté capteur/données.
- Les préférences dans `settings_screen.dart` (unité, notifications, mode sombre) ne sont pas encore persistées.
- Prévoir l'écriture d'un champ minimal sur `devices/{id}` côté Firestore (ex. `name`) pour permettre à terme une requête directe `collection('devices')` si besoin.

---

## 👩‍💻 Auteur

**Sabrine** — Étudiante en cycle ingénieur, spécialité Systèmes Embarqués et Objets Connectés, Institut Supérieur d'Informatique d'Ariana (ISI).
Projet réalisé dans le cadre d'un stage chez **AQUATEC**.