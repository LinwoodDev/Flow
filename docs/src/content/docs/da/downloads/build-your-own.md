---
title: "Kompilér selv Flow"
---

1. Installér Git og den version af Flutter, der er angivet i `app/pubspec.yaml`.
2. Klon kodelageret, og gå til mappen `app`.
3. Brug Flutter til at kompilere appen.
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Du finder de kompilerede filer i `app/build/`.

## Kompilering offline

Det fælles pakkeværktøj forbereder først afhængighederne online. Derefter kan du kompilere med lokale afhængigheder. Kør disse kommandoer fra kodelagerets rodmappe.

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Installér den fastlagte version af Flutter SDK og de platformspecifikke værktøjer til dit mål.

| `--platform` | Byggesystem | Yderligere krav | Resultat i `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows eller macOS | Java og Android SDK med accepterede licenser | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang samt udviklingsbiblioteker til GTK, libsecret og libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Visual Studios byggeværktøjer til Flutter på computere, inklusive ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode og projektets værktøjer til Apple-afhængigheder | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode og projektets værktøjer til Apple-afhængigheder | `ios/iphoneos/Runner.app` (usigneret) |
| `web` | Linux, Windows eller macOS | Flutters webværktøjer | `web/` inklusive den genererede service worker til offlinebrug |

Hvis du udelader `--platform`, bruges værtsmaskinens operativsystem. Standardvarianten er `production`. Brug `--flavor nightly` til Nightly-versioner. Byggekommandoen husker den forberedte variant, arkitekturerne og yderligere værdier for `--dart-define=KEY=VALUE`.
Hvis du ændrer dem, låsefilerne eller byggekonfigurationen, skal du gentage forberedelsen.
Byggekommandoen accepterer også `--analyze-size` og `--code-size-directory`.

Android indeholder som standard ARMv7, ARM64 og x86_64. Brug `--target-platform android-arm64` til at lave en mindre pakke. Linux og Windows bruger som standard værtsmaskinens arkitektur. På Linux kan du også angive et tilsvarende mål som `--target-platform linux-arm64`. macOS forbereder både Intel og Apple Silicon, mens iOS kompileres til ARM64-enheder uden kodesignering.

Afhængigheder gemmes i `.offline-build/<platform>`, herunder en privat Pub-cache, Gradle-cachen til Android og kopier med hashværdier af de hentede platformspecifikke SQLite-biblioteker. Ved ren kompilering gendannes de hentede SQLite-filer, og uddata kompileres på ny. Brug `--cache-dir /path/to/cache` i begge kommandoer for at ændre cachens placering.

Behold cachen, kildekoden, `tools/.dart_tool` og hjælpeværktøjets afhængigheder på samme maskine mellem trinnene. Flutter, de platformspecifikke SDK-komponenter og værktøjernes cacher forbliver på deres oprindelige placeringer. Apple-platforme kræver også de forberedte afhængigheder fra CocoaPods eller Swift-pakker. Kør Dart-scriptet direkte som vist, så Dart ikke automatisk forsøger at finde hjælpeværktøjets afhængigheder under offlinetrinnet.

Ved offlinekompilering bruges `--offline --enforce-lockfile` i Pub og Gradles offlinetilstand.
Kompileringen mislykkes, hvis forberedte filer mangler eller er ændret. Slå netværket fra, men tillad loopback for at opdage uventede netværksanmodninger fra SDK’er eller platformspecifikke byggeværktøjer. CI gør dette for Android, Linux og web. Windows og Apple finder afhængigheder offline i de forberedte værktøjscacher.

CI bruger UTC og tidsstemplet fra Git-committet både til kompilering med hjælpeværktøjet og til direkte pakning. På Windows og Linux med ARM64 bruger CI det fastlagte Flutter-tag fra Git, hvis der ikke findes et SDK-arkiv til platformen. Andre miljøer bruger det stabile SDK-arkiv. MSIX-pakning bruger de samme forberedte Windows-afhængigheder.
Igangværende udgivelsesbuilds får lov at afslutte, selvom en ny kørsel sættes i kø.

## Reproducerbar kompilering

Brug et fast tidsstempel på kildekoden og usignerede filer til uafhængige sammenligninger.

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` sammenligner to rene udgivelsesbuilds lavet offline og deres portable arkiver.
Rapporter gemmes i `.offline-build/<platform>/reproducibility/`. Forskelle får kontrollen til at mislykkes. `SOURCE_DATE_EPOCH` eller `--source-date-epoch` bruger som standard tidsstemplet fra Git-committet. Angiv tidsstemplet manuelt for kildearkiver uden Git-historik.

Udgivelsernes ZIP- og tar.gz-arkiver bruger sorterede poster og faste tidsstempler og bevarer rettigheder og symbolske links. Android understøtter `--unsigned` uden signeringsnøgle. Du kan også deaktivere signering på macOS. Signering, installationsprogrammer, butikspakker og binære filer fra SQLite-projektet skal kontrolleres særskilt. En vellykket sammenligning gælder de to kompileringer på den pågældende maskine med samme udgave af kildekoden.

## Indlæs webappen offline

Efter hver webkompilering genererer hjælpeværktøjet en service worker, som appen styrer. Den gemmer lokale gengivelsesmotorer og appens ressourcer i cachen, herunder SQLite-filer i Wasm-format.
Hvis du kompilerer webappen manuelt med Flutter, skal du generere den før udgivelsen.

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

For Nightly-webversioner skal du først kopiere indholdet af `app/web_nightly/` til `app/web/` og angive `--dart-define=flavor=nightly`. Docker og arbejdsgangen til webudgivelse gør dette automatisk. Appen kan indlæses offline efter det første vellykkede onlinebesøg i en browser, som understøtter service workers via HTTPS eller localhost.
