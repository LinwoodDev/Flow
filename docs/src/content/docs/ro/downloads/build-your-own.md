---
title: "Compilează aplicația"
---

1. Instalează Git și versiunea de Flutter indicată în `app/pubspec.yaml`.
2. Clonează depozitul și mergi în directorul `app`.
3. Folosește Flutter pentru a compila aplicația:
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Fișierele compilate se află în `app/build/`.

## Compilare offline

Utilitarul comun de creare a pachetelor separă pregătirea online a dependențelor de compilarea cu dependențe locale. Rulează aceste comenzi din directorul rădăcină al depozitului:

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Instalează versiunea stabilită a SDK-ului Flutter și instrumentele native pentru platforma țintă:

| `--platform` | Sistem de compilare | Cerințe suplimentare | Rezultat în `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows sau macOS | Java și SDK-ul Android cu licențele acceptate | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang și bibliotecile de dezvoltare pentru GTK, libsecret și libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Instrumentele de compilare din Visual Studio pentru aplicațiile desktop Flutter, inclusiv ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode și instrumentele proiectului pentru gestionarea dependențelor pe platformele Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode și instrumentele proiectului pentru gestionarea dependențelor pe platformele Apple | `ios/iphoneos/Runner.app` (fără semnătură) |
| `web` | Linux, Windows sau macOS | Instrumentele Flutter pentru web | `web/`, inclusiv scriptul service worker generat pentru utilizarea offline |

Dacă omiți `--platform`, se folosește sistemul de operare al calculatorului pe care compilezi. Varianta implicită este `production`. Pentru versiunile de dezvoltare, folosește `--flavor nightly`. Comanda de compilare reține varianta, arhitecturile și valorile suplimentare pentru `--dart-define=KEY=VALUE` definite la pregătire.
Dacă modifici aceste opțiuni, fișierele de blocare a versiunilor sau configurația de compilare, repetă pregătirea.
Comanda de compilare acceptă și `--analyze-size` și `--code-size-directory`.

În mod implicit, versiunea pentru Android include ARMv7, ARM64 și x86_64. Folosește `--target-platform android-arm64` pentru a genera o versiune mai mică. Pe Linux și Windows se folosește implicit arhitectura calculatorului pe care compilezi. Pe Linux poți indica explicit și o țintă compatibilă, cum ar fi `--target-platform linux-arm64`. Pentru macOS se pregătesc atât varianta Intel, cât și Apple Silicon. Pentru iOS, aplicația se compilează pentru dispozitive ARM64, fără semnarea codului.

Dependențele se stochează în `.offline-build/<platform>`, inclusiv memoria cache privată pentru Pub, memoria cache Gradle pentru Android și copiile bibliotecilor native SQLite descărcate, împreună cu valorile lor hash. După o compilare de la zero, fișierele SQLite descărcate sunt restaurate, iar fișierele compilate sunt generate din nou. Folosește `--cache-dir /path/to/cache` la ambele comenzi pentru a schimba locația memoriei cache.

Între etape, păstrează memoria cache, copia de lucru, `tools/.dart_tool` și dependențele utilitarului pe același calculator. Componentele Flutter și ale SDK-urilor native, precum și memoriile cache ale instrumentelor rămân în locurile în care au fost instalate. Compilarea pentru platformele Apple necesită și dependențele pregătite anterior pentru CocoaPods sau pachetele Swift. Rulează direct scriptul Dart, așa cum se arată mai jos, pentru ca Dart să nu rezolve automat dependențele utilitarului în etapa offline.

Compilarea offline folosește `--offline --enforce-lockfile` din Pub și modul offline din Gradle.
Dacă lipsesc elemente pregătite sau dacă acestea au fost modificate, compilarea eșuează. Pentru a detecta cererile de rețea neașteptate de la SDK-uri sau de la instrumentele native de compilare, dezactivează rețeaua, dar lasă activă interfața loopback. Integrarea continuă aplică această măsură pentru Android, Linux și web. Pentru Windows și platformele Apple, dependențele se rezolvă offline folosind memoriile cache pregătite ale instrumentelor native.

Integrarea continuă folosește UTC și marca temporală a commitului Git atât pentru compilarea cu utilitarul, cât și pentru crearea directă a pachetelor. Dacă nu este disponibilă o arhivă nativă a SDK-ului, agenții ARM64 pentru Windows și Linux folosesc eticheta Git stabilită pentru Flutter. Ceilalți agenți folosesc arhiva versiunii stabile a SDK-ului. Crearea pachetelor MSIX folosește aceleași dependențe pregătite pentru compilarea pe Windows.
Compilările pentru publicare se pot încheia chiar dacă o altă rulare a fost pusă în coada de așteptare.

## Compilări reproductibile

Pentru comparații independente, folosește o marcă temporală fixă pentru codul sursă și artefacte nesemnate:

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` compară două versiuni pentru publicare compilate offline de la zero și arhivele lor portabile.
Rapoartele se salvează în `.offline-build/<platform>/reproducibility/`. Dacă există diferențe, verificarea eșuează. Valoarea implicită pentru `SOURCE_DATE_EPOCH` (sau `--source-date-epoch`) este marca temporală a commitului Git. Specifică explicit această valoare pentru arhivele de cod sursă fără istoric Git.

Arhivele ZIP și tar.gz publicate au intrări sortate și mărci temporale fixe și păstrează permisiunile și legăturile simbolice. Android acceptă `--unsigned` fără cheie de semnare. Și pe macOS poți dezactiva semnarea. Semnarea, programele de instalare, pachetele pentru magazine și fișierele binare originale SQLite trebuie validate separat. O comparație reușită vizează cele două compilări efectuate pe acel calculator și cu acea copie de lucru.

## Încărcarea offline a aplicației web

După fiecare compilare pentru web, utilitarul generează un script service worker gestionat de aplicație. Acesta stochează în memoria cache motoarele locale de randare și resursele aplicației, inclusiv fișierele Wasm pentru SQLite.
Dacă compilezi manual aplicația web cu Flutter, generează scriptul înainte de publicare:

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Pentru versiunile web de dezvoltare, copiază mai întâi `app/web_nightly/` peste `app/web/` și transmite `--dart-define=flavor=nightly` ca argument. Docker și fluxul de publicare web fac acest lucru automat. Încărcarea offline devine disponibilă după ce accesezi cu succes aplicația online într-un browser care acceptă scripturi service worker prin HTTPS sau pe localhost.
