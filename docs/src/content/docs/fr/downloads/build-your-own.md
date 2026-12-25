---
title: "Compiler votre propre version"
---

1. Installez Git et la version de Flutter indiquée dans `app/pubspec.yaml`.
2. Clonez le dépôt et placez-vous dans le répertoire `app`.
3. Utilisez Flutter pour compiler l’application :
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Les fichiers compilés se trouvent dans `app/build/`.

## Compilation hors ligne

L’outil commun de création de paquets sépare la préparation en ligne des dépendances de la compilation avec des dépendances locales. Exécutez les commandes suivantes à la racine du dépôt :

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Installez la version imposée du SDK Flutter et les outils natifs de la plateforme cible :

| `--platform` | Système de compilation | Prérequis supplémentaires | Résultat dans `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows ou macOS | Java et SDK Android, licences acceptées | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang et bibliothèques de développement de GTK, libsecret et libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Outils de compilation Visual Studio pour les applications de bureau Flutter, y compris ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode et outils du projet pour la gestion des dépendances des plateformes Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode et outils du projet pour la gestion des dépendances des plateformes Apple | `ios/iphoneos/Runner.app` (sans signature) |
| `web` | Linux, Windows ou macOS | Chaîne d’outils web de Flutter | `web/`, y compris le service worker généré pour le mode hors ligne |

Si vous omettez `--platform`, le système d’exploitation de la machine de compilation est utilisé. La variante par défaut est `production`. Utilisez `--flavor nightly` pour les versions de développement. La commande de compilation mémorise la variante, les architectures et les valeurs supplémentaires de `--dart-define=KEY=VALUE` définies lors de la préparation.
Si vous modifiez ces paramètres, les fichiers de verrouillage ou la configuration de compilation, relancez la préparation.
La commande de compilation accepte également `--analyze-size` et `--code-size-directory`.

Pour Android, la compilation inclut par défaut ARMv7, ARM64 et x86_64. Utilisez `--target-platform android-arm64` pour générer une version plus légère. Linux et Windows utilisent par défaut l’architecture de la machine de compilation. Sous Linux, vous pouvez aussi indiquer explicitement une cible compatible, telle que `--target-platform linux-arm64`. Pour macOS, les cibles Intel et Apple Silicon sont préparées. Pour iOS, la compilation cible les appareils ARM64 sans signature du code.

Les dépendances sont stockées dans `.offline-build/<platform>`, y compris un cache privé de Pub, le cache Gradle d’Android et des copies des bibliothèques natives SQLite téléchargées avec leurs empreintes. Après une compilation à partir de zéro, les fichiers SQLite téléchargés sont restaurés et les fichiers compilés sont régénérés. Utilisez `--cache-dir /path/to/cache` dans les deux commandes pour modifier l’emplacement du cache.

Entre les étapes, conservez sur la même machine le cache, la copie de travail, `tools/.dart_tool` et les dépendances de l’outil. Les composants de Flutter et des SDK natifs ainsi que les caches des outils restent dans leurs dossiers d’installation. Les compilations pour les plateformes Apple nécessitent également les dépendances préparées de CocoaPods ou des paquets Swift. Exécutez directement le script Dart comme indiqué pour éviter que Dart ne résolve automatiquement les dépendances de l’outil pendant l’étape hors ligne.

Les compilations hors ligne utilisent `--offline --enforce-lockfile` de Pub et le mode hors ligne de Gradle.
Si un élément préparé manque ou a été modifié, la compilation échoue. Pour détecter les requêtes réseau inattendues des SDK ou des outils de compilation natifs, désactivez le réseau tout en gardant l’interface de bouclage active. L’intégration continue applique cette mesure à Android, Linux et au Web. Les compilations pour Windows et Apple résolvent les dépendances hors ligne à l’aide des caches préparés des outils natifs.

L’intégration continue utilise UTC et l’horodatage du commit Git pour les compilations avec l’outil et pour la création directe des paquets. Si aucune archive du SDK natif n’est disponible, les agents ARM64 de Windows et Linux utilisent le tag Git imposé pour Flutter. Les autres agents utilisent l’archive du SDK stable. La création de paquets MSIX réutilise les dépendances préparées pour la compilation Windows.
Les compilations destinées à la publication peuvent se terminer même si une autre exécution est en attente.

## Compilations reproductibles

Pour effectuer des comparaisons indépendantes, utilisez un horodatage fixe pour les sources et des artefacts non signés :

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` compare deux compilations de publication effectuées hors ligne à partir de zéro ainsi que leurs archives portables.
Les rapports sont enregistrés dans `.offline-build/<platform>/reproducibility/`. Toute différence entraîne l’échec du contrôle. Par défaut, `SOURCE_DATE_EPOCH` (ou `--source-date-epoch`) prend la valeur de l’horodatage du commit Git. Indiquez cette valeur explicitement pour les archives de sources sans historique Git.

Les archives ZIP et tar.gz publiées utilisent des entrées triées et des horodatages fixes et conservent les permissions et les liens symboliques. Android accepte `--unsigned` sans clé de signature. Sous macOS, il est également possible de désactiver la signature. La signature, les programmes d’installation, les paquets des boutiques et les binaires d’origine de SQLite nécessitent des contrôles distincts. Une comparaison réussie ne couvre que les deux compilations sur cette machine et avec cette copie de travail.

## Chargement hors ligne de l’application web

Après chaque compilation web, l’outil génère un service worker géré par l’application. Celui-ci met en cache les moteurs de rendu locaux et les ressources de l’application, y compris les fichiers Wasm de SQLite.
Si vous compilez manuellement pour le Web avec Flutter, générez-le avant le déploiement :

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Pour les versions web de développement, commencez par copier `app/web_nightly/` sur `app/web/` et passez `--dart-define=flavor=nightly` en argument. Docker et le processus de déploiement web le font automatiquement. Le chargement hors ligne est disponible après une première visite en ligne réussie dans un navigateur prenant en charge les service workers sur HTTPS ou localhost.
