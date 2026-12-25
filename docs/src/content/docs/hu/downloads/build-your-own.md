---
title: "Saját fordítás készítése"
---

1. Telepítse a Gitet és a Flutter `app/pubspec.yaml` fájlban megadott verzióját.
2. Klónozza a tárolót, majd lépjen a `app` könyvtárba.
3. Fordítsa le az alkalmazást a Flutter segítségével.
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. A lefordított fájlokat a `app/build/` könyvtárban találja.

## Fordítás internetkapcsolat nélkül

A közös csomagolóeszköz külön lépésben készíti elő a függőségeket az interneten keresztül, majd a helyben tárolt függőségekkel végzi a fordítást. Futtassa az alábbi parancsokat a tároló gyökérkönyvtárából.

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Telepítse a Flutter SDK rögzített verzióját és a célplatform natív eszközeit.

| `--platform` | A fordítást végző rendszer | További követelmények | Kimenet a `app/build/` könyvtárban |
| --- | --- | --- | --- |
| `android` | Linux, Windows vagy macOS | Java és Android SDK elfogadott licencfeltételekkel | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang, valamint a GTK, a libsecret és a libjsoncpp fejlesztői könyvtárai | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | A Visual Studio asztali Flutter-alkalmazások fordításához szükséges eszközei, beleértve az ATL-t is | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode és a projekt Apple-platformokhoz használt függőségkezelő eszközei | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode és a projekt Apple-platformokhoz használt függőségkezelő eszközei | `ios/iphoneos/Runner.app` (aláírás nélkül) |
| `web` | Linux, Windows vagy macOS | A Flutter webes eszközkészlete | `web/`, beleértve az offline használathoz létrehozott service workert is |

Ha nem adja meg a `--platform` kapcsolót, a fordítást végző gép operációs rendszere lesz az alapértelmezett. A változat alapértelmezett értéke `production`. Az éjszakai kiadásokhoz használja a `--flavor nightly` kapcsolót. A fordítási parancs megjegyzi az előkészített változatot, az architektúrákat és a `--dart-define=KEY=VALUE` kapcsolóval megadott további értékeket.
Ha ezeket, a függőségeket rögzítő fájlokat vagy a fordítási beállításokat módosítja, ismételje meg az előkészítést.
A fordítási parancs a `--analyze-size` és a `--code-size-directory` kapcsolót is elfogadja.

Az Android-verzió alapértelmezés szerint az ARMv7, az ARM64 és az x86_64 architektúrát is támogatja. Kisebb csomaghoz használja a `--target-platform android-arm64` kapcsolót. Linuxon és Windowson a fordítást végző gép architektúrája az alapértelmezett. Linuxon a megfelelő célt külön is megadhatja, például így: `--target-platform linux-arm64`. A macOS előkészíti az Intel és az Apple Silicon célplatformot is. Az iOS-verzió ARM64-es eszközökre készül, kódaláírás nélkül.

A függőségek a `.offline-build/<platform>` könyvtárba kerülnek. Itt található a külön Pub-gyorsítótár, az Android Gradle-gyorsítótára és a letöltött natív SQLite-könyvtárak ellenőrzőösszeggel ellátott másolata is. Tiszta fordításkor a rendszer visszaállítja a letöltött SQLite-fájlokat, a kimeneti fájlokat pedig újrafordítja. A gyorsítótár helyének módosításához mindkét parancsnál használja a `--cache-dir /path/to/cache` kapcsolót.

A két lépés között tartsa ugyanazon a gépen a gyorsítótárat, a munkapéldányt, a `tools/.dart_tool` könyvtárat és a segédeszköz függőségeit. A Flutter és a natív SDK-k összetevői, valamint az eszközök gyorsítótárai a telepítés helyén maradnak. Az Apple-platformokhoz az előkészített CocoaPods- vagy Swift-csomagfüggőségekre is szükség van. A példában látható módon közvetlenül indítsa el a Dart-szkriptet, hogy a Dart az offline lépésben ne próbálja automatikusan feloldani a segédeszköz függőségeit.

Az offline fordítás a Pub `--offline --enforce-lockfile` beállítását és a Gradle offline módját használja.
A fordítás sikertelen, ha valamelyik előkészített bemeneti fájl hiányzik vagy megváltozott. Az SDK-k vagy natív fordítóeszközök váratlan hálózati kéréseinek észleléséhez tiltsa le a hálózati kapcsolatokat, de engedélyezze a helyi visszacsatolást. A CI ezt teszi Androidon, Linuxon és a webes verziónál. A Windows- és Apple-verziók a natív eszközök előkészített gyorsítótáraiból, hálózati kapcsolat nélkül oldják fel a függőségeket.

A CI a segédeszközzel végzett fordításnál és a közvetlen csomagolásnál is UTC-időt és a Git-commit időbélyegét használja. Ha nincs natív SDK-archívum, a Windows és a Linux ARM64-es futtatókörnyezetei a Flutter rögzített Git-címkéjét használják. A többi környezet a stabil SDK archívumát használja. Az MSIX-csomagolás a Windows-verzióhoz már előkészített függőségeket használja.
A kiadás fordítása akkor is befejeződhet, ha közben új futtatás kerül a várólistára.

## Reprodukálható fordítás

A független összehasonlításhoz használjon rögzített forrás-időbélyeget és aláírás nélküli kimeneti fájlokat.

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

A `verify` parancs két tiszta, offline kiadási fordítás eredményét és azok hordozható archívumait hasonlítja össze.
A jelentések a `.offline-build/<platform>/reproducibility/` könyvtárba kerülnek. Eltérés esetén az ellenőrzés sikertelen. A `SOURCE_DATE_EPOCH` (vagy a `--source-date-epoch`) alapértelmezett értéke a Git-commit időbélyege. Git-előzmények nélküli forrásarchívumok esetén adja meg külön ezt az értéket.

A kiadás ZIP- és tar.gz-fájljaiban a bejegyzések rendezettek, az időbélyegek rögzítettek, a jogosultságok és a szimbolikus hivatkozások pedig megmaradnak. Androidon a `--unsigned` kapcsoló aláírókulcs nélkül is használható. Az aláírás macOS-en is kikapcsolható. Az aláírást, a telepítőket, az alkalmazásbolti csomagokat és az SQLite projektből származó bináris fájlokat külön kell ellenőrizni. A sikeres összehasonlítás csak az adott gépen, ugyanabból a munkapéldányból készült két fordításra vonatkozik.

## A webes alkalmazás offline betöltése

A segédeszköz minden webes fordítás után létrehoz egy, az alkalmazás által felügyelt service workert. Ez gyorsítótárazza a helyi megjelenítőket és az alkalmazás erőforrásait, köztük az SQLite Wasm-fájljait.
Ha kézzel fordítja a Flutter webes verzióját, még a közzététel előtt hozza létre a service workert.

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Az éjszakai webes verzióhoz először másolja a `app/web_nightly/` tartalmát a `app/web/` helyére, majd adja meg a `--dart-define=flavor=nightly` kapcsolót. A Docker és a webes közzétételi munkafolyamat ezt automatikusan elvégzi. Ha egy service workereket támogató böngészővel egyszer sikeresen megnyitotta az oldalt HTTPS-en vagy a localhost címen, utána internetkapcsolat nélkül is betöltheti.
