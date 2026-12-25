---
title: "Samodzielna kompilacja"
---

1. Zainstaluj Git i wersję Fluttera wskazaną w `app/pubspec.yaml`.
2. Sklonuj repozytorium i przejdź do katalogu `app`.
3. Skompiluj aplikację we Flutterze następującym poleceniem
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Skompilowane pliki znajdują się w `app/build/`.

## Kompilacja offline

Wspólne narzędzie do pakowania oddziela przygotowanie zależności online od kompilacji z lokalnymi zależnościami. Wykonaj te polecenia w katalogu głównym repozytorium

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Zainstaluj ustaloną wersję Flutter SDK i natywne narzędzia platformy docelowej

| `--platform` | System kompilacji | Dodatkowe wymagania | Wynik w `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows lub macOS | Java i Android SDK z zaakceptowanymi licencjami | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang i biblioteki programistyczne GTK, libsecret oraz libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Narzędzia Visual Studio do kompilacji aplikacji komputerowych Fluttera, w tym ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode i narzędzia projektu do zarządzania zależnościami na platformach Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode i narzędzia projektu do zarządzania zależnościami na platformach Apple | `ios/iphoneos/Runner.app` (bez podpisu) |
| `web` | Linux, Windows lub macOS | Narzędzia Fluttera dla aplikacji internetowych | `web/` wraz z wygenerowanym skryptem service worker do pracy offline |

Jeśli pominiesz `--platform`, zostanie użyty system operacyjny komputera kompilującego. Domyślny wariant to `production`. W przypadku wersji nocnych użyj `--flavor nightly`. Polecenie kompilacji zapamiętuje przygotowany wariant, architektury oraz dodatkowe wartości `--dart-define=KEY=VALUE`.
Po ich zmianie lub edycji plików blokad zależności albo konfiguracji kompilacji powtórz przygotowania.
Polecenie kompilacji przyjmuje również `--analyze-size` i `--code-size-directory`.

Wersja na Androida domyślnie obejmuje ARMv7, ARM64 i x86_64. Aby zmniejszyć rozmiar pakietu, użyj `--target-platform android-arm64`. Linux i Windows domyślnie używają architektury komputera kompilującego. W Linuksie możesz też podać zgodny cel, np. `--target-platform linux-arm64`. W macOS przygotowywane są warianty dla Intel i Apple Silicon, a w iOS kompilacja dla urządzeń ARM64 bez podpisywania kodu.

Zależności są przechowywane w `.offline-build/<platform>`, w tym prywatna pamięć podręczna Pub, pamięć Gradle dla Androida i kopie pobranych natywnych bibliotek SQLite z sumami kontrolnymi. Po czystej kompilacji pobrane pliki SQLite są przywracane, a pliki wynikowe kompilowane ponownie. Aby zmienić położenie pamięci podręcznej, użyj `--cache-dir /path/to/cache` w obu poleceniach.

Pomiędzy etapami zachowaj pamięć podręczną, kopię roboczą, `tools/.dart_tool` i zależności narzędzia na tym samym komputerze. Składniki Fluttera i natywnych SDK oraz pamięci podręczne narzędzi pozostają w miejscach instalacji. Kompilacje dla Apple wymagają też przygotowanych zależności CocoaPods lub pakietów Swift. Uruchom skrypt Dart bezpośrednio jak w przykładzie, aby Dart nie rozwiązywał automatycznie zależności narzędzia podczas etapu offline.

Kompilacja offline używa `--offline --enforce-lockfile` w Pub oraz trybu offline Gradle.
Brak lub modyfikacja przygotowanych danych wejściowych powoduje błąd kompilacji. Aby wykryć nieoczekiwane żądania sieciowe SDK lub narzędzi natywnych, wyłącz sieć, zachowując dostęp do interfejsu pętli zwrotnej. CI robi to dla Androida, Linuksa i wersji internetowej. Kompilacje dla Windows i Apple rozwiązują zależności offline, korzystając z przygotowanych pamięci podręcznych narzędzi.

CI używa czasu UTC i znacznika czasu commitu Git zarówno podczas kompilacji narzędziem pomocniczym, jak i bezpośredniego pakowania. Gdy brakuje natywnego archiwum SDK, środowiska ARM64 w Windows i Linuksie używają ustalonego tagu Fluttera w Git. Pozostałe używają archiwum stabilnego SDK. Pakowanie MSIX używa tych samych przygotowanych zależności co kompilacja dla Windows.
Dodanie kolejnego uruchomienia do kolejki nie przerywa trwającej kompilacji wydania.

## Powtarzalne kompilacje

Do niezależnych porównań użyj stałego znacznika czasu źródeł i niepodpisanych artefaktów

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` porównuje dwie czyste kompilacje wydania wykonane offline oraz ich przenośne archiwa.
Raporty trafiają do `.offline-build/<platform>/reproducibility/`. Różnice powodują błąd. `SOURCE_DATE_EPOCH` (lub `--source-date-epoch`) domyślnie używa znacznika czasu commitu Git. Dla archiwów źródeł bez historii Git ustaw go jawnie.

Archiwa wydań ZIP i tar.gz mają posortowane wpisy i stałe znaczniki czasu oraz zachowują uprawnienia i dowiązania symboliczne. Android obsługuje `--unsigned` bez klucza podpisu. W macOS też można wyłączyć podpisywanie. Podpisywanie, instalatory, pakiety sklepowe i pliki binarne od twórców SQLite wymagają osobnej weryfikacji. Udane porównanie dotyczy obu kompilacji na danym komputerze i w danej kopii roboczej.

## Ładowanie aplikacji internetowej offline

Po każdej kompilacji internetowej narzędzie generuje skrypt service worker zarządzany przez aplikację. Skrypt zapisuje w pamięci podręcznej lokalne silniki renderowania i zasoby aplikacji, w tym pliki Wasm dla SQLite.
Jeśli kompilujesz wersję internetową ręcznie we Flutterze, wygeneruj skrypt przed wdrożeniem

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Dla wersji nocnych najpierw skopiuj `app/web_nightly/` w miejsce `app/web/` i przekaż `--dart-define=flavor=nightly`. Docker i procedura wdrażania wersji internetowej robią to automatycznie. Ładowanie offline staje się dostępne po udanej wizycie online w przeglądarce obsługującej skrypty service worker przez HTTPS lub localhost.
