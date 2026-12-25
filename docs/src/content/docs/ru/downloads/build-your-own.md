---
title: "Самостоятельная сборка"
---

1. Установите Git и версию Flutter, указанную в `app/pubspec.yaml`.
2. Клонируйте репозиторий и перейдите в каталог `app`.
3. Скомпилируйте приложение с помощью Flutter следующей командой
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Скомпилированные файлы находятся в `app/build/`.

## Сборка без интернета

Общая утилита упаковки разделяет подготовку зависимостей через интернет и сборку с локальными зависимостями. Выполните эти команды из корня репозитория

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Установите закреплённую версию Flutter SDK и инструменты целевой платформы

| `--platform` | Система сборки | Дополнительные требования | Результат в `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows или macOS | Java и Android SDK с принятыми лицензиями | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang и библиотеки разработки GTK, libsecret и libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Инструменты Visual Studio для сборки настольных приложений Flutter, включая ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode и используемые в проекте инструменты управления зависимостями для Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode и используемые в проекте инструменты управления зависимостями для Apple | `ios/iphoneos/Runner.app` (без подписи) |
| `web` | Linux, Windows или macOS | Инструменты Flutter для веб-сборки | `web/`, включая созданный service worker для автономной работы |

Если `--platform` не указан, используется ОС машины сборки. Вариант по умолчанию — `production`. Для ночных сборок используйте `--flavor nightly`. Команда сборки запоминает подготовленный вариант, архитектуры и дополнительные значения `--dart-define=KEY=VALUE`.
После их изменения или правки файлов фиксации версий и параметров сборки повторите подготовку.
Команда сборки также принимает `--analyze-size` и `--code-size-directory`.

По умолчанию сборка для Android включает ARMv7, ARM64 и x86_64. Чтобы уменьшить размер сборки, используйте `--target-platform android-arm64`. Linux и Windows по умолчанию используют архитектуру машины сборки. В Linux можно явно указать совпадающую цель, например `--target-platform linux-arm64`. Для macOS готовятся варианты для Intel и Apple Silicon, а для iOS — сборки для устройств ARM64 без подписи кода.

Зависимости сохраняются в `.offline-build/<platform>`, включая отдельный кеш Pub, кеш Gradle для Android и копии загруженных нативных библиотек SQLite с хешами. После чистой сборки загруженные файлы SQLite восстанавливаются, а скомпилированные файлы создаются заново. Укажите `--cache-dir /path/to/cache` в обеих командах, чтобы изменить расположение кеша.

Между этапами оставьте кеш, рабочую копию, `tools/.dart_tool` и зависимости утилиты на одной машине. Компоненты Flutter и SDK платформ, а также кеши инструментов остаются в местах установки. Для сборок Apple также нужны подготовленные зависимости CocoaPods или пакетов Swift. Вызывайте скрипт Dart напрямую, как показано в примере, чтобы Dart не пытался автоматически разрешать зависимости утилиты на автономном этапе.

Для автономной сборки используются `--offline --enforce-lockfile` в Pub и автономный режим Gradle.
Если подготовленные данные изменены или отсутствуют, сборка завершится ошибкой. Чтобы обнаружить неожиданные сетевые запросы SDK или инструментов сборки платформы, отключите сеть, оставив доступ к петлевому интерфейсу. В CI это делается для Android, Linux и веб-версии. Сборки Windows и Apple разрешают зависимости автономно, используя подготовленные кеши инструментов.

Для сборки утилитой и прямой упаковки CI использует UTC и метку времени коммита Git. Среды ARM64 для Windows и Linux используют закреплённый тег Flutter в Git, если архив SDK для платформы недоступен. Остальные используют архив стабильного SDK. Для упаковки MSIX используются те же подготовленные зависимости сборки Windows.
При постановке нового запуска в очередь текущая сборка выпуска завершается штатно.

## Воспроизводимые сборки

Для независимого сравнения используйте фиксированную метку времени исходников и неподписанные артефакты

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` сравнивает две чистые автономные сборки выпуска и их переносимые архивы.
Отчёты записываются в `.offline-build/<platform>/reproducibility/`. При обнаружении различий проверка завершается ошибкой. По умолчанию `SOURCE_DATE_EPOCH` (или `--source-date-epoch`) использует метку времени коммита Git. Для архивов исходников без истории Git задайте её явно.

В архивах ZIP и tar.gz выпусков записи отсортированы, метки времени фиксированы, права доступа и символические ссылки сохранены. Android поддерживает `--unsigned` без ключа подписи. В macOS подпись также можно отключить. Подпись, установщики, пакеты для магазинов и двоичные файлы от разработчиков SQLite требуют отдельной проверки. Успешное сравнение относится к двум сборкам на данной машине с этой рабочей копией.

## Загрузка веб-версии без интернета

После каждой веб-сборки утилита создаёт service worker под управлением приложения. Он кеширует локальные движки отрисовки и ресурсы приложения, включая файлы Wasm для SQLite.
При ручной сборке веб-версии во Flutter создайте его перед развёртыванием

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Для ночных веб-сборок сначала скопируйте `app/web_nightly/` поверх `app/web/` и передайте `--dart-define=flavor=nightly`. Docker и процесс развёртывания веб-версии делают это автоматически. Загрузка без интернета доступна после успешного посещения сайта в браузере с поддержкой service worker через HTTPS или localhost.
