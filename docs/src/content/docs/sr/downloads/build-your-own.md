---
title: "Samostalno prevođenje izvornog koda"
---

1. Instalirajte Git i verziju Fluttera navedenu u `app/pubspec.yaml`.
2. Klonirajte repozitorijum i pređite u direktorijum `app`.
3. Kompajlirajte aplikaciju pomoću Fluttera sledećom komandom
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Kompajlirane datoteke su u `app/build/`.

## Kompajliranje bez interneta

Zajednički alat za pakovanje razdvaja pripremu zavisnosti preko interneta od kompajliranja sa lokalnim zavisnostima. Pokrenite ove komande iz korena repozitorijuma

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Instalirajte zadatu verziju Flutter SDK-a i izvorne alate za ciljnu platformu

| `--platform` | Sistem za kompajliranje | Dodatni preduslovi | Rezultat u `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows ili macOS | Java i Android SDK sa prihvaćenim licencama | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang i razvojne biblioteke GTK, libsecret i libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Alati Visual Studija za kompajliranje Flutter aplikacija za računare, uključujući ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode i projektni alati za upravljanje zavisnostima na Apple platformama | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode i projektni alati za upravljanje zavisnostima na Apple platformama | `ios/iphoneos/Runner.app` (bez potpisa) |
| `web` | Linux, Windows ili macOS | Flutter alati za veb | `web/`, uključujući generisanu skriptu service worker za rad bez interneta |

Ako se `--platform` izostavi, koristi se operativni sistem računara za kompajliranje. Podrazumevana varijanta je `production`. Za noćna izdanja koristite `--flavor nightly`. Komanda za kompajliranje pamti pripremljenu varijantu, arhitekture i dodatne vrednosti `--dart-define=KEY=VALUE`.
Ako promenite te podatke, datoteke sa zaključanim verzijama ili podešavanja kompajliranja, ponovite pripremu.
Komanda za kompajliranje prihvata i `--analyze-size` i `--code-size-directory`.

Android podrazumevano uključuje ARMv7, ARM64 i x86_64. Za manji paket koristite `--target-platform android-arm64`. Linux i Windows podrazumevano koriste arhitekturu računara za kompajliranje. Na Linuxu možete izričito navesti odgovarajući cilj, na primer `--target-platform linux-arm64`. Za macOS se pripremaju varijante za Intel i Apple Silicon, a za iOS verzija za ARM64 uređaje bez potpisivanja koda.

Zavisnosti se čuvaju u `.offline-build/<platform>`, uključujući zaseban Pub keš, Gradle keš za Android i kopije preuzetih izvornih SQLite biblioteka sa heš vrednostima. Posle čistog kompajliranja vraćaju se preuzete SQLite datoteke, a izlazne datoteke se ponovo kompajliraju. Koristite `--cache-dir /path/to/cache` u obe komande da biste promenili lokaciju keša.

Između koraka zadržite keš, radnu kopiju, `tools/.dart_tool` i zavisnosti pomoćnog alata na istom računaru. Komponente Fluttera i izvornih SDK-ova i keševi alata ostaju na mestima instalacije. Za Apple platforme potrebne su i pripremljene zavisnosti iz CocoaPods ili Swift paketa. Pokrenite Dart skriptu direktno kao u primeru da Dart ne bi automatski razrešavao zavisnosti alata u koraku bez interneta.

Kompajliranje bez interneta koristi `--offline --enforce-lockfile` u alatu Pub i režim rada bez mreže u alatu Gradle.
Kompajliranje neće uspeti ako pripremljeni ulazni podaci nedostaju ili su izmenjeni. Da biste otkrili neočekivane mrežne zahteve SDK-ova ili izvornih alata, isključite mrežu i dozvolite lokalnu povratnu spregu. CI to radi za Android, Linux i veb. Za Windows i Apple zavisnosti se razrešavaju bez mreže iz pripremljenih keševa izvornih alata.

CI koristi UTC i vremensku oznaku Git izmene i za kompajliranje pomoćnim alatom i za direktno pakovanje. ARM64 okruženja na Windowsu i Linuxu koriste zadatu Git oznaku Fluttera kada nema izvorne SDK arhive. Ostala koriste arhivu stabilnog SDK-a. MSIX pakovanje koristi iste pripremljene zavisnosti kao verzija za Windows.
Kompajliranje izdanja se završava i kada se u red čekanja doda novi posao.

## Ponovljiva kompajliranja

Za nezavisna poređenja koristite fiksnu vremensku oznaku izvornog koda i nepotpisane rezultate

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` poredi dve čiste verzije izdanja kompajlirane bez interneta i njihove prenosive arhive.
Izveštaji se upisuju u `.offline-build/<platform>/reproducibility/`. Razlike izazivaju grešku. `SOURCE_DATE_EPOCH` (ili `--source-date-epoch`) podrazumevano koristi vremensku oznaku Git izmene. Za arhive izvornog koda bez Git istorije zadajte je izričito.

ZIP i tar.gz arhive izdanja imaju sortirane stavke i fiksne vremenske oznake i čuvaju dozvole i simboličke veze. Android podržava `--unsigned` bez ključa za potpisivanje. I na macOS-u se potpisivanje može isključiti. Potpisivanje, instalacioni programi, paketi za prodavnice i binarne datoteke iz projekta SQLite zahtevaju zasebnu proveru. Uspešno poređenje važi za te dve verzije na datom računaru i u datoj radnoj kopiji.

## Učitavanje veb aplikacije bez interneta

Posle svakog kompajliranja za veb pomoćni alat generiše skriptu service worker kojom upravlja aplikacija. Ona kešira lokalne module za iscrtavanje i resurse aplikacije, uključujući Wasm datoteke za SQLite.
Pri ručnom kompajliranju za veb u Flutteru generišite je pre objavljivanja

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Za noćne veb verzije prvo kopirajte `app/web_nightly/` preko `app/web/` i prosledite `--dart-define=flavor=nightly`. Docker i postupak objavljivanja veb aplikacije to rade automatski. Učitavanje bez interneta dostupno je nakon uspešne posete preko mreže u pregledaču koji podržava service worker preko HTTPS-a ili adrese localhost.
