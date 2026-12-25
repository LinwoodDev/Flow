---
title: "Compila la tua versione"
---

1. Installa Git e la versione di Flutter indicata in `app/pubspec.yaml`.
2. Clona il repository e passa alla directory `app`.
3. Usa Flutter per compilare l’applicazione:
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. I file compilati si trovano in `app/build/`.

## Compilazione offline

Lo strumento comune di creazione dei pacchetti separa la preparazione online delle dipendenze dalla compilazione con dipendenze locali. Esegui questi comandi dalla radice del repository:

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Installa la versione specificata dell’SDK di Flutter e gli strumenti nativi per la piattaforma di destinazione:

| `--platform` | Sistema di compilazione | Requisiti aggiuntivi | Risultato in `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows o macOS | Java e SDK Android con licenze accettate | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang e librerie di sviluppo di GTK, libsecret e libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Strumenti di compilazione di Visual Studio per le app desktop Flutter, inclusa ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode e strumenti del progetto per gestire le dipendenze delle piattaforme Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode e strumenti del progetto per gestire le dipendenze delle piattaforme Apple | `ios/iphoneos/Runner.app` (senza firma) |
| `web` | Linux, Windows o macOS | Strumenti di Flutter per il web | `web/`, incluso il service worker generato per l’uso offline |

Se ometti `--platform`, viene usato il sistema operativo del computer di compilazione. La variante predefinita è `production`. Usa `--flavor nightly` per le versioni di sviluppo. Il comando di compilazione memorizza la variante, le architetture e i valori aggiuntivi di `--dart-define=KEY=VALUE` impostati durante la preparazione.
Se modifichi queste opzioni, i file di blocco o la configurazione di compilazione, ripeti la preparazione.
Il comando di compilazione accetta anche `--analyze-size` e `--code-size-directory`.

Per impostazione predefinita, la compilazione per Android include ARMv7, ARM64 e x86_64. Usa `--target-platform android-arm64` per generare una versione più piccola. Linux e Windows usano per impostazione predefinita l’architettura del computer di compilazione. Su Linux puoi anche indicare una destinazione compatibile, ad esempio `--target-platform linux-arm64`. Per macOS vengono preparate le destinazioni Intel e Apple Silicon. Per iOS la compilazione è destinata ai dispositivi ARM64 e il codice non viene firmato.

Le dipendenze vengono salvate in `.offline-build/<platform>`, comprese una cache privata di Pub, la cache Gradle di Android e copie delle librerie native SQLite scaricate con i relativi hash. Dopo una compilazione pulita, i file scaricati di SQLite vengono ripristinati e i file compilati vengono rigenerati. Usa `--cache-dir /path/to/cache` in entrambi i comandi per cambiare la posizione della cache.

Tra un passaggio e l’altro, mantieni sullo stesso computer la cache, la copia di lavoro, `tools/.dart_tool` e le dipendenze dello strumento. I componenti di Flutter e degli SDK nativi e le cache degli strumenti restano nelle rispettive posizioni di installazione. Le compilazioni per le piattaforme Apple richiedono anche le dipendenze di CocoaPods o dei pacchetti Swift già preparate. Esegui direttamente lo script Dart come indicato per evitare che Dart risolva automaticamente le dipendenze dello strumento durante la fase offline.

Le compilazioni offline usano `--offline --enforce-lockfile` di Pub e la modalità offline di Gradle.
Se un elemento preparato manca o è stato modificato, la compilazione non riesce. Per rilevare richieste di rete inattese degli SDK o degli strumenti di compilazione nativi, disattiva la rete lasciando attiva l’interfaccia di loopback. L’integrazione continua applica questa misura ad Android, Linux e al web. Le compilazioni per Windows e Apple risolvono le dipendenze offline usando le cache preparate degli strumenti nativi.

L’integrazione continua usa UTC e la data e l’ora del commit Git sia per le compilazioni con lo strumento sia per la creazione diretta dei pacchetti. Se non è disponibile un archivio dell’SDK nativo, i runner ARM64 di Windows e Linux usano il tag Git specificato per Flutter. Gli altri runner usano l’archivio dell’SDK stabile. La creazione dei pacchetti MSIX riutilizza le dipendenze preparate per la compilazione su Windows.
Le compilazioni di rilascio possono terminare anche se un’altra esecuzione è in coda.

## Compilazioni riproducibili

Per confronti indipendenti, usa una data e un’ora fisse per il codice sorgente e artefatti non firmati:

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` confronta due compilazioni di rilascio pulite e offline e i relativi archivi portabili.
I rapporti vengono scritti in `.offline-build/<platform>/reproducibility/`. In caso di differenze la verifica non riesce. Il valore predefinito di `SOURCE_DATE_EPOCH` (o `--source-date-epoch`) è la data e l’ora del commit Git. Impostalo esplicitamente per gli archivi dei sorgenti privi di cronologia Git.

Gli archivi ZIP e tar.gz di rilascio contengono voci ordinate, usano date e ore fisse e mantengono le autorizzazioni e i collegamenti simbolici. Android supporta `--unsigned` senza chiave di firma. Anche su macOS si può disattivare la firma. La firma, i programmi di installazione, i pacchetti degli store e i binari originali di SQLite richiedono verifiche separate. Un confronto riuscito riguarda le due compilazioni eseguite su quel computer e con quella copia di lavoro.

## Caricamento offline dell’app web

Dopo ogni compilazione web, lo strumento genera un service worker gestito dall’app. Il service worker memorizza nella cache i motori di rendering locali e le risorse dell’app, inclusi i file Wasm di SQLite.
Se compili manualmente per il web con Flutter, generalo prima della distribuzione:

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Per le versioni web di sviluppo, copia prima `app/web_nightly/` su `app/web/` e passa `--dart-define=flavor=nightly` come argomento. Docker e il flusso di distribuzione web eseguono queste operazioni automaticamente. Il caricamento offline è disponibile dopo aver aperto correttamente l’app online in un browser che supporta i service worker su HTTPS o localhost.
