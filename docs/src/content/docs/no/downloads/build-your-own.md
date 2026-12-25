---
title: "Bygg selv"
---

1. Installer Git og Flutter-versjonen angitt i `app/pubspec.yaml`.
2. Klon kodelageret og gå til mappen `app`.
3. Kompiler appen med Flutter ved hjelp av følgende kommando
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. De kompilerte filene ligger i `app/build/`.

## Bygg uten nett

Det felles pakkeverktøyet skiller forberedelse av avhengigheter på nett fra bygging med lokale avhengigheter. Kjør disse kommandoene fra roten av kodelageret

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Installer den fastsatte Flutter SDK-versjonen og de plattformspesifikke verktøyene for målet

| `--platform` | Byggemaskin | Tilleggskrav | Resultat under `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows eller macOS | Java og Android SDK med godkjente lisenser | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang og utviklingsbibliotekene for GTK, libsecret og libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Byggeverktøyene i Visual Studio for Flutter på datamaskiner, inkludert ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode og prosjektets verktøy for Apple-avhengigheter | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode og prosjektets verktøy for Apple-avhengigheter | `ios/iphoneos/Runner.app` (usignert) |
| `web` | Linux, Windows eller macOS | Flutters verktøy for nettbygg | `web/`, inkludert den genererte service workeren for bruk uten nett |

Hvis `--platform` utelates, brukes operativsystemet på byggemaskinen. Standardvarianten er `production`. Bruk `--flavor nightly` til nattlige bygg. Byggekommandoen husker den forberedte varianten, arkitekturene og ekstra verdier for `--dart-define=KEY=VALUE`.
Endrer du disse, låsefilene eller byggeoppsettet, må du gjenta forberedelsene.
Byggekommandoen godtar også `--analyze-size` og `--code-size-directory`.

Android inkluderer ARMv7, ARM64 og x86_64 som standard. Velg et mindre bygg med `--target-platform android-arm64`. Linux og Windows bruker maskinens arkitektur som standard. På Linux kan du også angi et samsvarende mål, for eksempel `--target-platform linux-arm64`. macOS klargjør mål for både Intel og Apple Silicon. iOS bygger for ARM64-enheter uten kodesignering.

Avhengighetene lagres i `.offline-build/<platform>`, inkludert en privat Pub-buffer, Gradle-bufferen for Android og kopier med hashverdier av nedlastede plattformspesifikke SQLite-biblioteker. Etter rene bygg gjenopprettes nedlastede SQLite-filer, mens kompilerte filer bygges på nytt. Bruk `--cache-dir /path/to/cache` i begge kommandoene for å endre plasseringen av bufferen.

Behold bufferen, arbeidskopien, `tools/.dart_tool` og avhengighetene til hjelpeverktøyet på samme maskin mellom trinnene. Komponentene i Flutter og plattformenes SDK-er og verktøyenes buffere blir på sine opprinnelige steder. Apple-bygg trenger også klargjorte avhengigheter fra CocoaPods eller Swift-pakker. Kjør Dart-skriptet direkte som vist, slik at Dart ikke automatisk løser avhengighetene til verktøyet under trinnet uten nett.

Bygg uten nett bruker `--offline --enforce-lockfile` i Pub og frakoblet modus i Gradle.
Byggingen mislykkes hvis klargjorte inndata er endret eller mangler. Slå av nettverkstilgangen, men tillat lokal sløyfe, for å oppdage uventede nettverkskall fra SDK-er eller plattformverktøy. CI gjør dette for Android, Linux og nett. Windows- og Apple-bygg løser avhengighetene uten nett med de klargjorte verktøybufferne.

CI bruker UTC og tidsstempelet fra Git-commiten både for bygg med hjelpeverktøyet og direkte pakking. ARM64-jobber på Windows og Linux bruker den fastsatte Git-taggen for Flutter når det mangler et SDK-arkiv for plattformen. Andre jobber bruker det stabile SDK-arkivet. MSIX-pakking bruker de samme klargjorte avhengighetene som Windows-bygget.
Pågående utgivelsesbygg får fullføre når en ny kjøring settes i kø.

## Reproduserbare bygg

Bruk et fast tidsstempel for kildekoden og usignerte filer for uavhengige sammenligninger

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` sammenligner to rene utgivelsesbygg uten nett og de portable arkivene deres.
Rapporter lagres i `.offline-build/<platform>/reproducibility/`. Forskjeller fører til feil. `SOURCE_DATE_EPOCH` (eller `--source-date-epoch`) bruker som standard tidsstempelet fra Git-commiten. Angi det eksplisitt for kildearkiver uten Git-historikk.

ZIP- og tar.gz-filer for utgivelser har sorterte oppføringer og faste tidsstempler og bevarer rettigheter og symbolske lenker. Android støtter `--unsigned` uten signeringsnøkkel. På macOS kan signering også slås av. Signering, installasjonsprogrammer, butikkpakker og binærfiler fra SQLite må valideres separat. En vellykket sammenligning gjelder de to byggene på den aktuelle maskinen med den aktuelle arbeidskopien.

## Last inn nettappen uten nett

Etter hvert nettbygg genererer hjelpeverktøyet en service worker som appen styrer. Den mellomlagrer lokale gjengivelsesmotorer og appressurser, inkludert Wasm-filene for SQLite.
Ved manuell bygging med Flutter må du generere den før publisering

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

For nattlige nettbygg kopierer du først `app/web_nightly/` over `app/web/` og oppgir `--dart-define=flavor=nightly`. Docker og arbeidsflyten for nettpublisering gjør dette automatisk. Appen kan lastes inn uten nett etter ett vellykket besøk på nett i en nettleser som støtter service workers via HTTPS eller localhost.
