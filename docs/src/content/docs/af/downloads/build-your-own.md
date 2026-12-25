---
title: "Bou jou eie weergawe"
---

1. Installeer Git en die weergawe van Flutter wat in `app/pubspec.yaml` aangedui word.
2. Kloon die bewaarplek en gaan na die gids `app`.
3. Gebruik Flutter om die toepassing te kompileer:
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Die gekompileerde lêers is in `app/build/`.

## Vanlyn bou

Die gedeelde verpakkingshulpmiddel skei die aanlyn voorbereiding van afhanklikhede van die bouproses met plaaslike afhanklikhede. Voer hierdie opdragte uit die wortelgids van die bewaarplek uit:

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Installeer die vasgestelde weergawe van die Flutter-SDK en die inheemse gereedskap vir jou teikenplatform:

| `--platform` | Boustelsel | Bykomende vereistes | Uitvoer in `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows of macOS | Java en die Android-SDK met aanvaarde lisensies | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang en die ontwikkelingsbiblioteke vir GTK, libsecret en libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Visual Studio se bougereedskap vir Flutter-werkskermtoepassings, insluitend ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode en die projek se gereedskap vir die bestuur van Apple-afhanklikhede | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode en die projek se gereedskap vir die bestuur van Apple-afhanklikhede | `ios/iphoneos/Runner.app` (ongeteken) |
| `web` | Linux, Windows of macOS | Flutter se webgereedskap | `web/`, insluitend die dienswerker wat vir vanlyn gebruik gegenereer is |

As jy `--platform` weglaat, word die bedryfstelsel van die bourekenaar gebruik. Die verstekvariant is `production`. Gebruik `--flavor nightly` vir ontwikkelingsweergawes. Die bouopdrag onthou die variant, argitekture en bykomende waardes van `--dart-define=KEY=VALUE` wat voorberei is.
Herhaal die voorbereiding as jy hierdie opsies, die sluitlêers of die bouopstelling verander.
Die bouopdrag aanvaar ook `--analyze-size` en `--code-size-directory`.

Android sluit by verstek ARMv7, ARM64 en x86_64 in. Gebruik `--target-platform android-arm64` vir ’n kleiner weergawe. Linux en Windows gebruik by verstek die bourekenaar se argitektuur. Op Linux kan jy ook ’n ooreenstemmende teiken soos `--target-platform linux-arm64` uitdruklik aandui. Vir macOS word Intel en Apple Silicon voorberei. Vir iOS word die toepassing vir ARM64-toestelle gebou sonder om die kode te onderteken.

Afhanklikhede word in `.offline-build/<platform>` gestoor, insluitend ’n eie Pub-kas, Android se Gradle-kas en afskrifte van die afgelaaide inheemse SQLite-biblioteke met hul hutswaardes. Na ’n skoon bouproses word die SQLite-aflaaie herstel en die gekompileerde lêers opnuut geskep. Gebruik `--cache-dir /path/to/cache` by albei opdragte om die ligging van die kas te verander.

Hou die kas, werkskopie, `tools/.dart_tool` en die hulpmiddel se afhanklikhede tussen die stappe op dieselfde rekenaar. Die komponente van Flutter en die inheemse SDK’s en die gereedskap se kasgeheue bly op hul oorspronklike installasieplekke. Vir Apple-platforms is die voorbereide afhanklikhede van CocoaPods of Swift-pakkette ook nodig. Voer die Dart-skrip direk uit soos aangedui sodat Dart nie die hulpmiddel se afhanklikhede outomaties tydens die vanlyn stap probeer oplos nie.

Vanlyn bouprosesse gebruik Pub se `--offline --enforce-lockfile` en Gradle se vanlyn modus.
Die bouproses misluk as enige voorbereide insette ontbreek of gewysig is. Om onverwagte netwerkversoeke van SDK’s of inheemse bougereedskap op te spoor, skakel die netwerk af maar hou die teruglus aktief. Deurlopende integrasie doen dit vir Android, Linux en die web. Vir Windows en Apple word afhanklikhede vanlyn opgelos met die voorbereide kasgeheue van die inheemse gereedskap.

Deurlopende integrasie gebruik UTC en die Git-wysiging se tydstempel vir bouprosesse met die hulpmiddel en vir direkte verpakking. As daar geen inheemse SDK-argief beskikbaar is nie, gebruik ARM64-bouagente vir Windows en Linux die vasgestelde Git-etiket vir Flutter. Ander bouagente gebruik die stabiele SDK-argief. MSIX-verpakking gebruik dieselfde voorbereide afhanklikhede as die Windows-bouproses.
Bouprosesse vir vrystellings mag voltooi word wanneer ’n ander proses in die tou staan.

## Herhaalbare bouprosesse

Gebruik ’n vaste tydstempel vir die bronkode en ongetekende lêers vir onafhanklike vergelykings:

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` vergelyk twee skoon vanlyn bouprosesse vir vrystellings en hul draagbare argiewe.
Verslae word na `.offline-build/<platform>/reproducibility/` geskryf. Enige verskille laat die kontrole misluk. Die verstekwaarde van `SOURCE_DATE_EPOCH` (of `--source-date-epoch`) is die Git-wysiging se tydstempel. Stel die waarde uitdruklik vir bronkodeargiewe sonder Git-geskiedenis.

Die ZIP- en tar.gz-argiewe van vrystellings het gesorteerde inskrywings en vaste tydstempels en behou toestemmings en simboliese skakels. Android ondersteun `--unsigned` sonder ’n ondertekeningsleutel. Op macOS kan jy ondertekening ook afskakel. Ondertekening, installeerders, winkelpakkette en oorspronklike binêre SQLite-lêers moet afsonderlik nagegaan word. ’n Suksesvolle vergelyking geld vir die twee bouprosesse op daardie rekenaar met daardie werkskopie.

## Laai die webtoepassing vanlyn

Ná elke webbouproses genereer die hulpmiddel ’n dienswerker wat deur die toepassing bestuur word. Dit stoor plaaslike weergawe-enjins en toepassingshulpbronne in die kas, insluitend SQLite se Wasm-lêers.
As jy die webtoepassing met die hand met Flutter bou, genereer die dienswerker voor ontplooiing:

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Vir ontwikkelingsweergawes van die webtoepassing moet jy eers `app/web_nightly/` oor `app/web/` kopieer en `--dart-define=flavor=nightly` as argument deurgee. Docker en die werkvloei vir webontplooiing doen dit outomaties. Ná ’n suksesvolle aanlyn besoek kan jy die toepassing vanlyn laai in ’n blaaier wat dienswerkers oor HTTPS of localhost ondersteun.
