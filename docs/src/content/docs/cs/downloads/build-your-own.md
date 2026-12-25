---
title: "Vlastní sestavení"
---

1. Nainstalujte Git a verzi Flutteru uvedenou v `app/pubspec.yaml`.
2. Naklonujte repozitář a přejděte do adresáře `app`.
3. Zkompilujte aplikaci pomocí Flutteru následujícím příkazem
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Zkompilované soubory jsou v `app/build/`.

## Sestavení offline

Společný balicí nástroj odděluje online přípravu závislostí od sestavení s místními závislostmi. V kořenovém adresáři repozitáře spusťte tyto příkazy

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Nainstalujte pevně určenou verzi Flutter SDK a nativní nástroje cílové platformy

| `--platform` | Hostitelský systém | Další požadavky | Výstup v `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows nebo macOS | Java a Android SDK s přijatými licencemi | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang a vývojové knihovny GTK, libsecret a libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Nástroje Visual Studia pro sestavení desktopových aplikací Flutter včetně ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode a projektové nástroje pro správu závislostí na platformách Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode a projektové nástroje pro správu závislostí na platformách Apple | `ios/iphoneos/Runner.app` (bez podpisu) |
| `web` | Linux, Windows nebo macOS | Webové nástroje Flutteru | `web/` včetně vygenerovaného service workeru pro práci offline |

Pokud `--platform` vynecháte, použije se hostitelský operační systém. Výchozí varianta je `production`. Pro noční sestavení použijte `--flavor nightly`. Příkaz sestavení si pamatuje připravenou variantu, architektury a další hodnoty `--dart-define=KEY=VALUE`.
Po změně těchto údajů, souborů se zafixovanými verzemi závislostí nebo konfigurace sestavení přípravu zopakujte.
Příkaz sestavení přijímá i `--analyze-size` a `--code-size-directory`.

Sestavení pro Android standardně zahrnuje ARMv7, ARM64 a x86_64. Menší sestavení zvolíte pomocí `--target-platform android-arm64`. Linux a Windows standardně používají architekturu hostitele. V Linuxu lze odpovídající cíl zadat i výslovně, například `--target-platform linux-arm64`. Pro macOS se připravují cíle Intel i Apple Silicon. Pro iOS se sestavuje verze pro zařízení ARM64 bez podepisování kódu.

Závislosti se ukládají do `.offline-build/<platform>` včetně samostatné mezipaměti Pub, mezipaměti Gradle pro Android a kopií stažených nativních knihoven SQLite s kontrolními součty. Po čistém sestavení se stažené soubory SQLite obnoví a zkompilované výstupy se sestaví znovu. Umístění mezipaměti změníte pomocí `--cache-dir /path/to/cache` v obou příkazech.

Mezi kroky zachovejte mezipaměť, pracovní kopii, `tools/.dart_tool` a závislosti nástroje na stejném počítači. Součásti Flutteru a nativních SDK i mezipaměti nástrojů zůstávají na původních místech. Sestavení pro Apple potřebují také připravené závislosti CocoaPods nebo balíčků Swift. Spusťte skript Dart přímo podle ukázky, aby Dart v offline kroku automaticky neřešil závislosti nástroje.

Offline sestavení využívá `--offline --enforce-lockfile` v Pub a offline režim Gradle.
Pokud připravené vstupy chybí nebo se změnily, sestavení selže. Chcete-li odhalit nečekané síťové požadavky SDK nebo nativních nástrojů, vypněte síť a ponechte povolenou místní smyčku. CI tak postupuje u Androidu, Linuxu a webu. Sestavení pro Windows a Apple řeší závislosti offline z připravených mezipamětí nativních nástrojů.

CI používá UTC a časové razítko commitu v Gitu při sestavení pomocným nástrojem i při přímém balení. Pokud chybí nativní archiv SDK, používají úlohy ARM64 ve Windows a Linuxu pevně určenou značku Flutteru v Gitu. Ostatní používají archiv stabilního SDK. Balení MSIX využívá stejné připravené závislosti jako sestavení pro Windows.
Zařazení dalšího běhu do fronty nepřeruší probíhající sestavení vydání.

## Reprodukovatelná sestavení

Pro nezávislé porovnání použijte pevné časové razítko zdrojů a nepodepsané výstupy

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` porovná dvě čistá offline sestavení vydání a jejich přenosné archivy.
Výsledky se zapisují do `.offline-build/<platform>/reproducibility/`. Rozdíly způsobí selhání kontroly. `SOURCE_DATE_EPOCH` (nebo `--source-date-epoch`) standardně používá časové razítko commitu v Gitu. U zdrojových archivů bez historie Gitu jej nastavte výslovně.

Archivy vydání ZIP a tar.gz mají seřazené položky a pevná časová razítka a zachovávají oprávnění i symbolické odkazy. Android podporuje `--unsigned` bez podpisového klíče. Podepisování lze vypnout i na macOS. Podpisy, instalační programy, balíčky pro obchody a binární soubory přímo od SQLite vyžadují samostatné ověření. Úspěšné porovnání platí pro obě sestavení na daném počítači a v dané pracovní kopii.

## Načtení webové aplikace offline

Po každém webovém sestavení vytvoří nástroj service worker spravovaný aplikací. Do mezipaměti ukládá místní vykreslovací moduly a prostředky aplikace včetně souborů Wasm pro SQLite.
Při ručním sestavení webu ve Flutteru jej vygenerujte před nasazením

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

U nočních webových sestavení nejdřív zkopírujte `app/web_nightly/` přes `app/web/` a předejte `--dart-define=flavor=nightly`. Docker a postup nasazení webu to dělají automaticky. Načtení offline je možné po úspěšné návštěvě online v prohlížeči podporujícím service workery přes HTTPS nebo localhost.
