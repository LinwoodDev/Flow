---
title: "Zelf compileren"
---

1. Installeer Git en de versie van Flutter die in `app/pubspec.yaml` staat.
2. Kloon de repository en ga naar de map `app`.
3. Gebruik Flutter om de app te compileren:
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. De gecompileerde bestanden staan in `app/build/`.

## Offline bouwen

Het gedeelde hulpprogramma voor het maken van pakketten scheidt de online voorbereiding van afhankelijkheden van het bouwen met lokale afhankelijkheden. Voer deze opdrachten uit vanuit de hoofdmap van de repository:

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Installeer de vastgelegde versie van de Flutter-SDK en de native hulpmiddelen voor je doelplatform:

| `--platform` | Bouwsysteem | Aanvullende vereisten | Uitvoer in `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows of macOS | Java en de Android-SDK met geaccepteerde licenties | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang en de ontwikkelbibliotheken voor GTK, libsecret en libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Bouwprogramma’s van Visual Studio voor Flutter-desktopapps, inclusief ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode en de hulpmiddelen van het project voor het beheren van Apple-afhankelijkheden | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode en de hulpmiddelen van het project voor het beheren van Apple-afhankelijkheden | `ios/iphoneos/Runner.app` (niet ondertekend) |
| `web` | Linux, Windows of macOS | Webtools van Flutter | `web/`, inclusief de gegenereerde serviceworker voor offlinegebruik |

Als je `--platform` weglaat, wordt het besturingssysteem van de bouwmachine gebruikt. De standaardvariant is `production`. Gebruik `--flavor nightly` voor ontwikkelversies. De bouwopdracht onthoudt de variant, architecturen en aanvullende waarden voor `--dart-define=KEY=VALUE` uit de voorbereiding.
Herhaal de voorbereiding als je deze opties, de lockbestanden of de bouwconfiguratie wijzigt.
De bouwopdracht accepteert ook `--analyze-size` en `--code-size-directory`.

Voor Android worden standaard ARMv7, ARM64 en x86_64 meegenomen. Gebruik `--target-platform android-arm64` voor een kleinere build. Linux en Windows gebruiken standaard de architectuur van de bouwmachine. Op Linux kun je ook expliciet een passende doelarchitectuur opgeven, bijvoorbeeld `--target-platform linux-arm64`. Voor macOS worden Intel en Apple Silicon voorbereid. Voor iOS wordt de app voor ARM64-apparaten gebouwd zonder codeondertekening.

De afhankelijkheden worden opgeslagen in `.offline-build/<platform>`, inclusief een eigen Pub-cache, de Gradle-cache voor Android en kopieën van de gedownloade native SQLite-bibliotheken met hun hashes. Na een schone build worden de SQLite-downloads hersteld en de gecompileerde bestanden opnieuw opgebouwd. Gebruik `--cache-dir /path/to/cache` bij beide opdrachten om de locatie van de cache te wijzigen.

Houd de cache, de werkkopie, `tools/.dart_tool` en de afhankelijkheden van het hulpprogramma tussen de stappen op dezelfde computer. De onderdelen van Flutter en de native SDK’s en de caches van de hulpprogramma’s blijven op hun installatielocatie staan. Voor Apple-platforms zijn ook de voorbereide afhankelijkheden van CocoaPods of Swift-pakketten nodig. Voer het Dart-script rechtstreeks uit zoals aangegeven, zodat Dart de afhankelijkheden van het hulpprogramma tijdens de offlinestap niet automatisch probeert op te lossen.

Offlinebuilds gebruiken `--offline --enforce-lockfile` van Pub en de offlinemodus van Gradle.
De build mislukt als voorbereide invoer ontbreekt of is gewijzigd. Schakel het netwerk uit maar laat de loopbackinterface actief om onverwachte netwerkverzoeken van SDK’s of native bouwprogramma’s op te sporen. De CI-omgeving doet dit voor Android, Linux en het web. Voor Windows en Apple worden de afhankelijkheden offline bepaald met behulp van de voorbereide caches van de native hulpmiddelen.

De CI-omgeving gebruikt UTC en het tijdstempel van de Git-commit voor builds met het hulpprogramma en voor het rechtstreeks maken van pakketten. Als er geen native SDK-archief beschikbaar is, gebruiken de ARM64-runners voor Windows en Linux de vastgelegde Git-tag van Flutter. De overige runners gebruiken het stabiele SDK-archief. Voor het maken van MSIX-pakketten worden dezelfde voorbereide Windows-afhankelijkheden gebruikt.
Releasebuilds mogen worden afgerond als er een nieuwe uitvoering in de wachtrij staat.

## Reproduceerbare builds

Gebruik voor onafhankelijke vergelijkingen een vast tijdstempel voor de broncode en niet-ondertekende bestanden:

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` vergelijkt twee schone, offline uitgevoerde releasebuilds en de bijbehorende draagbare archieven.
De rapporten worden opgeslagen in `.offline-build/<platform>/reproducibility/`. Bij verschillen mislukt de controle. Standaard gebruikt `SOURCE_DATE_EPOCH` (of `--source-date-epoch`) het tijdstempel van de Git-commit. Geef dit expliciet op voor broncodearchieven zonder Git-geschiedenis.

De ZIP- en tar.gz-archieven van de release bevatten gesorteerde bestanden met vaste tijdstempels en behouden machtigingen en symbolische koppelingen. Android ondersteunt `--unsigned` zonder ondertekeningssleutel. Ook op macOS kun je ondertekening uitschakelen. Controleer de ondertekening, installatieprogramma’s, winkelpakketten en originele binaire SQLite-bestanden afzonderlijk. Een geslaagde vergelijking geldt alleen voor de twee builds op die computer met die werkkopie.

## De webapp offline laden

Na elke webbuild genereert het hulpprogramma een serviceworker die door de app wordt beheerd. Deze slaat lokale renderers en appbestanden op in de cache, inclusief de Wasm-bestanden van SQLite.
Als je de webapp handmatig met Flutter bouwt, genereer je de serviceworker vóór de implementatie:

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Kopieer voor ontwikkelversies van de webapp eerst `app/web_nightly/` over `app/web/` en geef `--dart-define=flavor=nightly` mee. Docker en de workflow voor de webimplementatie doen dit automatisch. Je kunt de app offline laden na een geslaagd online bezoek in een browser die serviceworkers via HTTPS of localhost ondersteunt.
