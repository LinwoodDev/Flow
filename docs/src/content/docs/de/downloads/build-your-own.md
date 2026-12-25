---
title: "Flow selbst kompilieren"
---

1. Installiere Git und die in `app/pubspec.yaml` angegebene Flutter-Version.
2. Klone das Repository und wechsle in das Verzeichnis `app`.
3. Kompiliere die App mit Flutter.
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Die kompilierten Dateien findest du in `app/build/`.

## Offline-Builds

Das gemeinsame Build-Skript lädt die Abhängigkeiten zunächst online herunter. Anschließend erstellt es den Build mit den lokalen Abhängigkeiten. Führe diese Befehle im Stammverzeichnis des Repositorys aus.

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Installiere die festgelegte Version des Flutter-SDK und die nativen Werkzeuge für deine Zielplattform.

| `--platform` | Build-System | Weitere Voraussetzungen | Ausgabe unter `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows oder macOS | Java und Android-SDK mit akzeptierten Lizenzen | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang sowie die Entwicklungsbibliotheken für GTK, libsecret und libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Flutter-Build-Tools für Desktopanwendungen in Visual Studio einschließlich ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode und die im Projekt verwendeten Werkzeuge für Apple-Abhängigkeiten | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode und die im Projekt verwendeten Werkzeuge für Apple-Abhängigkeiten | `ios/iphoneos/Runner.app` (nicht signiert) |
| `web` | Linux, Windows oder macOS | Flutter-Toolchain für das Web | `web/` einschließlich des generierten Service Workers für den Offlinebetrieb |

Ohne Angabe von `--platform` wird das Betriebssystem des Build-Rechners verwendet. Die Standardvariante ist `production`. Verwende für Nightly-Builds `--flavor nightly`. Der Build-Befehl merkt sich die vorbereitete Variante, die Architekturen und zusätzliche Werte für `--dart-define=KEY=VALUE`.
Wenn du diese Angaben, die Lockdateien oder die Build-Konfiguration änderst, musst du die Vorbereitung wiederholen.
Der Build-Befehl akzeptiert auch `--analyze-size` und `--code-size-directory`.

Der Android-Build enthält standardmäßig ARMv7, ARM64 und x86_64. Mit `--target-platform android-arm64` erhältst du einen kleineren Build. Linux und Windows verwenden standardmäßig die Architektur des Build-Rechners. Unter Linux kannst du auch ein passendes Ziel wie `--target-platform linux-arm64` explizit angeben. Unter macOS werden Intel und Apple Silicon vorbereitet. Für iOS entsteht ein unsignierter Build für ARM64-Geräte.

Die Abhängigkeiten liegen in `.offline-build/<platform>`. Dazu gehören ein eigener Pub-Cache, der Gradle-Cache für Android und Kopien der heruntergeladenen nativen SQLite-Bibliotheken mit ihren Hashwerten. Bei einem sauberen Neubau werden die SQLite-Downloads wiederhergestellt und die Ausgabedateien neu kompiliert. Verwende `--cache-dir /path/to/cache` bei beiden Befehlen, um den Speicherort des Caches zu ändern.

Belasse den Cache, die ausgecheckten Quellen, `tools/.dart_tool` und die Abhängigkeiten des Skripts zwischen den Schritten auf demselben Rechner. Flutter, die nativen SDK-Komponenten und die Caches der Werkzeuge bleiben an ihren Installationsorten. Für Apple-Builds brauchst du außerdem die vorbereiteten Abhängigkeiten aus CocoaPods oder Swift-Paketen. Rufe das Dart-Skript wie gezeigt direkt auf, damit Dart die Abhängigkeiten des Skripts im Offlineschritt nicht automatisch neu auflöst.

Offline-Builds verwenden `--offline --enforce-lockfile` für Pub und den Offlinemodus von Gradle.
Fehlen vorbereitete Dateien oder wurden sie verändert, schlägt der Build fehl. Deaktiviere das Netzwerk und lasse Loopback-Verbindungen zu, um unerwartete Netzwerkanfragen von SDKs oder nativen Build-Werkzeugen zu erkennen. Die CI macht das für Android, Linux und das Web. Windows- und Apple-Builds lösen Abhängigkeiten offline über die vorbereiteten Caches der nativen Werkzeuge auf.

Für Builds mit dem Skript und für das direkte Erstellen von Paketen verwendet die CI UTC und den Zeitstempel des Git-Commits. Wenn kein natives SDK-Archiv verfügbar ist, verwenden Windows- und Linux-Runner für ARM64 das festgelegte Flutter-Git-Tag. Die übrigen Runner verwenden das stabile SDK-Archiv. Die MSIX-Pakete verwenden dieselben vorbereiteten Windows-Build-Abhängigkeiten.
Release-Builds laufen auch dann zu Ende, wenn bereits ein weiterer Durchlauf wartet.

## Reproduzierbare Builds

Verwende für unabhängige Vergleiche einen festen Zeitstempel für die Quellen und unsignierte Artefakte.

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` vergleicht zwei von Grund auf neu erstellte Offline-Release-Builds und ihre portablen Archive.
Die Berichte werden in `.offline-build/<platform>/reproducibility/` gespeichert. Bei Unterschieden schlägt die Prüfung fehl. `SOURCE_DATE_EPOCH` bzw. `--source-date-epoch` verwendet standardmäßig den Zeitstempel des Git-Commits. Gib ihn für Quellarchive ohne Git-Verlauf ausdrücklich an.

ZIP- und tar.gz-Archive für Releases enthalten sortierte Einträge mit festen Zeitstempeln. Berechtigungen und symbolische Links bleiben erhalten. Android unterstützt `--unsigned` ohne Signaturschlüssel. Auch unter macOS lässt sich das Signieren deaktivieren. Signaturen, Installationsprogramme, Store-Pakete und die vom SQLite-Projekt bereitgestellten Binärdateien müssen separat geprüft werden. Ein erfolgreicher Vergleich gilt für die beiden Builds auf diesem Rechner mit diesem Stand der ausgecheckten Quellen.

## Web-App offline laden

Nach jedem Web-Build erzeugt das Skript einen von der App verwalteten Service Worker. Er speichert lokale Renderer und App-Ressourcen einschließlich der Wasm-Dateien von SQLite im Cache.
Wenn du den Flutter-Web-Build von Hand erstellst, erzeuge den Service Worker vor der Bereitstellung.

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Kopiere für Nightly-Web-Builds zuerst den Inhalt von `app/web_nightly/` nach `app/web/` und übergib `--dart-define=flavor=nightly`. Docker und der Workflow zur Bereitstellung der Web-App erledigen das automatisch. Sobald du die App einmal erfolgreich online geöffnet hast, kannst du sie auch offline laden. Der Browser muss Service Worker über HTTPS oder localhost unterstützen.
