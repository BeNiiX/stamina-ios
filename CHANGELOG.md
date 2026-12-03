# Changelog

## 1.2.0 — 2026-12-02

Environnement du build : les builds de test (Xcode, simulateur, TestFlight, recette) sortent des chiffres.

- `extras.environment` envoyé avec l'install : `production`, `testflight`, `debug` (build Xcode ou ad hoc)
  ou `simulator`. Le dashboard ne compte que la production ; les installs de test restent visibles dans
  Installs pour vérifier une intégration.
- `environment` est aussi envoyé au premier niveau de chaque lot d'événements (`/v1/sdk/events`) et de
  chaque `identify` (identité client, identité en attente, synchro IDFA) : un appareil installé avec une
  version antérieure est classé dès son premier envoi.
- Nouveau paramètre `environment:` de `Stamina.configure(apiKey:…)` et de `StaminaConfig`, pour brancher
  la variable d'environnement de l'app (`"staging"`, `"qa"`…).
- Nouvelle clé `StaminaEnvironment` de l'Info.plist, alimentable par un réglage xcconfig par configuration
  (`STAMINA_ENVIRONMENT`), sans toucher au code.
- Priorité : paramètre explicite, puis Info.plist, puis détection automatique. Valeurs normalisées
  (espaces, minuscules, alias `prod` → `production`, `dev` / `development` → `debug`). Une valeur absente,
  vide ou une variable non résolue (`$(…)`) est ignorée en silence (configuration qui ne règle rien) ;
  une valeur hors format `[a-z0-9_-]{1,32}` est ignorée avec un avertissement `[STAMINA]`.
- Garde-fou : un build détecté `debug` ou `simulator` ne peut pas se déclarer `production`
  (avertissement, puis niveau suivant).
- La valeur est recalculée à chaque `configure()`, jamais persistée ; `deviceInfo()` renvoie la valeur résolue.
- Compatible avec le code existant : les deux nouveaux paramètres sont facultatifs.

## 1.1.1 — 2026-10-19

- Manifeste de confidentialité : `NSPrivacyTracking = false`, identifiant d'appareil et données
  publicitaires déclarés « non utilisés pour le pistage ». La 1.1.0 déclarait le pistage avec une liste
  `NSPrivacyTrackingDomains` vide, combinaison refusée à l'envoi par App Store Connect (ITMS-91064).
  Une app qui demande l'ATT déclare le pistage dans son propre manifeste.

## 1.1.0 — 2026-10-18

- `Stamina.appAccountToken()` : jeton à passer à `product.purchase(options:)` pour les apps StoreKit 2
  sans RevenueCat. Le revenu arrive par les App Store Server Notifications V2, rattaché à l'install.
- Interne, sans changement de comportement : file d'événements gardée en mémoire (plus de décodage JSON
  à chaque événement), identify factorisé, champs d'appareil partagés entre l'install et `deviceInfo()`
  (qui renvoie désormais le bon `sdk_platform` pour Flutter / React Native).

## 1.0.0 — 2026-09-21

Première version publique.

- Install attribué : jeton AdServices (Apple Search Ads), IDFV, UA WebView, modèle exact, IDFA si ATT autorisé.
- IDFA rattaché automatiquement à l'install après le consentement ATT, quel que soit le code qui affiche le prompt.
- Sessions automatiques (30 min), file d'événements persistée (500, lots de 100, backoff), install envoyé une fois avec retry.
- Kill-switch sur clé rejetée (401/403 JSON), repli d'adresse.
- Pont RevenueCat sans dépendance (`StaminaPurchasesBridge`).
- Manifeste de confidentialité inclus.
- Conforme à la spécification commune des SDK STAMINA (9 scénarios de conformité).
