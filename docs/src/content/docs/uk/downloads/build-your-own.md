---
title: "Самостійне збирання"
---

1. Установіть Git і версію Flutter, зазначену в `app/pubspec.yaml`.
2. Клонуйте репозиторій і перейдіть до каталогу `app`.
3. Скомпілюйте застосунок за допомогою Flutter такою командою
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Скомпільовані файли містяться в `app/build/`.

## Збирання без інтернету

Спільна утиліта пакування розділяє підготовку залежностей через інтернет і збирання з локальними залежностями. Виконайте ці команди з кореня репозиторію

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Установіть зафіксовану версію Flutter SDK та інструменти цільової платформи

| `--platform` | Система збирання | Додаткові вимоги | Результат у `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows або macOS | Java й Android SDK із прийнятими ліцензіями | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang і бібліотеки розробки GTK, libsecret та libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Інструменти Visual Studio для збирання настільних застосунків Flutter, зокрема ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode та інструменти керування залежностями Apple, які використовує проєкт | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode та інструменти керування залежностями Apple, які використовує проєкт | `ios/iphoneos/Runner.app` (без підпису) |
| `web` | Linux, Windows або macOS | Інструменти Flutter для вебзбірок | `web/`, зокрема створений service worker для автономної роботи |

Якщо `--platform` не вказано, використовується ОС комп’ютера, на якому виконується збирання. Типовий варіант — `production`. Для нічних збірок використовуйте `--flavor nightly`. Команда збирання запам’ятовує підготовлений варіант, архітектури й додаткові значення `--dart-define=KEY=VALUE`.
Після їх зміни або редагування файлів фіксації версій чи параметрів збирання повторіть підготовку.
Команда збирання також приймає `--analyze-size` і `--code-size-directory`.

Типово збірка для Android охоплює ARMv7, ARM64 і x86_64. Щоб зменшити розмір збірки, використовуйте `--target-platform android-arm64`. Linux і Windows типово використовують архітектуру поточного комп’ютера. У Linux можна явно вказати відповідну ціль, наприклад `--target-platform linux-arm64`. Для macOS готуються варіанти для Intel і Apple Silicon, а для iOS — збірки для пристроїв ARM64 без підписування коду.

Залежності зберігаються в `.offline-build/<platform>`, зокрема окремий кеш Pub, кеш Gradle для Android і копії завантажених нативних бібліотек SQLite з хешами. Після чистого збирання завантажені файли SQLite відновлюються, а скомпільовані файли створюються заново. Укажіть `--cache-dir /path/to/cache` в обох командах, щоб змінити розташування кешу.

Між етапами залиште кеш, робочу копію, `tools/.dart_tool` та залежності утиліти на одному комп’ютері. Компоненти Flutter і SDK платформ та кеші інструментів залишаються в місцях установлення. Для збірок Apple також потрібні підготовлені залежності CocoaPods або пакетів Swift. Викликайте скрипт Dart безпосередньо, як показано в прикладі, щоб Dart не намагався автоматично визначати залежності утиліти на автономному етапі.

Для автономного збирання використовуються `--offline --enforce-lockfile` у Pub та автономний режим Gradle.
Якщо підготовлені дані змінено або їх немає, збирання завершиться помилкою. Щоб виявити неочікувані мережеві запити SDK чи інструментів збирання платформи, вимкніть мережу, залишивши доступ до петльового інтерфейсу. У CI це робиться для Android, Linux і вебверсії. Збірки Windows і Apple визначають залежності автономно за допомогою підготовлених кешів інструментів.

Для збирання утилітою та прямого пакування CI використовує UTC і позначку часу коміту Git. Середовища ARM64 для Windows і Linux використовують зафіксований тег Flutter у Git, якщо архів SDK для платформи недоступний. Решта використовують архів стабільного SDK. Для пакування MSIX використовуються ті самі підготовлені залежності збірки Windows.
Коли новий запуск потрапляє в чергу, поточне збирання випуску завершується у звичайному режимі.

## Відтворювані збірки

Для незалежного порівняння використовуйте фіксовану позначку часу вихідного коду й непідписані артефакти

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` порівнює дві чисті автономні збірки випуску та їхні портативні архіви.
Звіти записуються в `.offline-build/<platform>/reproducibility/`. За наявності відмінностей перевірка завершується помилкою. Типово `SOURCE_DATE_EPOCH` (або `--source-date-epoch`) використовує позначку часу коміту Git. Для архівів вихідного коду без історії Git задайте її явно.

В архівах ZIP і tar.gz випусків записи впорядковано, позначки часу зафіксовано, права доступу й символічні посилання збережено. Android підтримує `--unsigned` без ключа підпису. У macOS підписування також можна вимкнути. Підписування, інсталятори, пакети для магазинів і двійкові файли від розробників SQLite потрібно перевіряти окремо. Успішне порівняння стосується двох збірок на цьому комп’ютері з цією робочою копією.

## Завантаження вебверсії без інтернету

Після кожного збирання вебверсії утиліта створює service worker під керуванням застосунку. Він кешує локальні рушії відтворення й ресурси застосунку, зокрема файли Wasm для SQLite.
У разі ручного збирання вебверсії у Flutter створіть його перед розгортанням

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Для нічних вебзбірок спочатку скопіюйте `app/web_nightly/` поверх `app/web/` і передайте `--dart-define=flavor=nightly`. Docker і процес розгортання вебверсії роблять це автоматично. Завантаження без інтернету доступне після успішного відвідування сайту в браузері з підтримкою service worker через HTTPS або localhost.
