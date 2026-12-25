---
title: "Bygg en egen version"
---

1. Installera Git och den version av Flutter som anges i `app/pubspec.yaml`.
2. Klona kodarkivet och gå till katalogen `app`.
3. Använd Flutter för att kompilera appen:
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. De kompilerade filerna finns i `app/build/`.

## Bygga offline

Det gemensamma paketeringsverktyget skiljer förberedelserna av beroenden online från byggprocessen med lokala beroenden. Kör följande kommandon från kodarkivets rot:

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Installera den angivna versionen av Flutter SDK och de plattformsspecifika verktygen för målplattformen:

| `--platform` | Byggdator | Ytterligare krav | Resultat i `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows eller macOS | Java och Android SDK med godkända licenser | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang och utvecklingsbibliotek för GTK, libsecret och libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Visual Studios byggverktyg för Flutter-appar för datorer, inklusive ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode och projektets verktyg för hantering av beroenden för Apple-plattformar | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode och projektets verktyg för hantering av beroenden för Apple-plattformar | `ios/iphoneos/Runner.app` (osignerad) |
| `web` | Linux, Windows eller macOS | Flutters verktyg för webben | `web/`, inklusive den service worker som genereras för offlineanvändning |

Om du utelämnar `--platform` används byggdatorns operativsystem. Standardvarianten är `production`. Använd `--flavor nightly` för utvecklingsversioner. Byggkommandot sparar den variant, de arkitekturer och de extra värden för `--dart-define=KEY=VALUE` som du förberett.
Upprepa förberedelserna om du ändrar dessa alternativ, låsfilerna eller byggkonfigurationen.
Byggkommandot godtar även `--analyze-size` och `--code-size-directory`.

För Android ingår ARMv7, ARM64 och x86_64 som standard. Använd `--target-platform android-arm64` för att skapa en mindre version. Linux och Windows använder byggdatorns arkitektur som standard. I Linux kan du även uttryckligen ange ett matchande mål, till exempel `--target-platform linux-arm64`. För macOS förbereds både Intel och Apple Silicon. För iOS byggs appen för ARM64-enheter utan kodsignering.

Beroendena sparas i `.offline-build/<platform>`, inklusive en separat Pub-cache, Gradle-cachen för Android och kopior av de hämtade plattformsspecifika SQLite-biblioteken med tillhörande hashvärden. Efter ett bygge från grunden återställs de hämtade SQLite-filerna och de kompilerade filerna skapas på nytt. Använd `--cache-dir /path/to/cache` i båda kommandona för att ändra var cachen sparas.

Behåll cachen, arbetskopian, `tools/.dart_tool` och verktygets beroenden på samma dator mellan stegen. Komponenterna i Flutter och de plattformsspecifika utvecklingspaketen samt verktygens cacheminnen ligger kvar där de installerades. För Apple-plattformar behövs även de förberedda beroendena för CocoaPods eller Swift-paketen. Kör Dart-skriptet direkt enligt exemplet så att Dart inte automatiskt försöker lösa verktygets beroenden under offlinesteget.

Offlinebyggen använder `--offline --enforce-lockfile` i Pub och Gradles offlineläge.
Bygget misslyckas om någon förberedd indata saknas eller har ändrats. Stäng av nätverket men tillåt lokal loopback-trafik för att upptäcka oväntade nätverksanrop från utvecklingspaket eller plattformsspecifika byggverktyg. CI-miljön gör detta för Android, Linux och webben. För Windows och Apple löses beroenden offline med hjälp av de plattformsspecifika verktygens förberedda cacheminnen.

CI-miljön använder UTC och tidsstämpeln för Git-incheckningen både vid byggen med hjälpverktyget och vid direkt paketering. Om det saknas ett plattformsspecifikt SDK-arkiv använder ARM64-byggagenter för Windows och Linux den angivna Git-taggen för Flutter. Övriga agenter använder arkivet för den stabila SDK-versionen. MSIX-paketeringen återanvänder de beroenden som förberetts för Windows-bygget.
Byggen för publicering får slutföras även när en annan körning står i kö.

## Reproducerbara byggen

Använd en fast tidsstämpel för källkoden och osignerade artefakter för oberoende jämförelser:

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` jämför två publiceringsversioner som byggts från grunden offline och deras portabla arkiv.
Rapporterna sparas i `.offline-build/<platform>/reproducibility/`. Om det finns skillnader misslyckas kontrollen. Som standard används tidsstämpeln för Git-incheckningen för `SOURCE_DATE_EPOCH` (eller `--source-date-epoch`). Ange värdet uttryckligen för källkodsarkiv utan Git-historik.

De publicerade ZIP- och tar.gz-arkiven har sorterade poster och fasta tidsstämplar och bevarar behörigheter och symboliska länkar. Android stöder `--unsigned` utan signeringsnyckel. Även i macOS går det att stänga av signering. Signering, installationsprogram, butikspaket och de ursprungliga binärfilerna för SQLite måste kontrolleras separat. En lyckad jämförelse gäller de två byggena på den aktuella datorn med den aktuella arbetskopian.

## Läsa in webbappen offline

Efter varje webbbygge genererar verktyget en service worker som hanteras av appen. Den cachar lokala renderingsmotorer och appresurser, inklusive Wasm-filerna för SQLite.
Om du bygger webbappen manuellt med Flutter ska du generera den före driftsättning:

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

För webbappens utvecklingsversioner ska du först kopiera `app/web_nightly/` över `app/web/` och ange `--dart-define=flavor=nightly` som argument. Docker och arbetsflödet för webbdriftsättning gör detta automatiskt. När du har öppnat appen online i en webbläsare som stöder service workers via HTTPS eller localhost kan du läsa in den offline.
