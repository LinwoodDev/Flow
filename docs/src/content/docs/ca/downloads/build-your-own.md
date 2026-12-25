---
title: "Compila la teva pròpia versió"
---

1. Instal·la el Git i la versió del Flutter indicada a `app/pubspec.yaml`.
2. Clona el repositori i ves al directori `app`.
3. Fes servir el Flutter per compilar l’aplicació:
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Els fitxers compilats són a `app/build/`.

## Compilació sense connexió

L’eina comuna d’empaquetament separa la preparació de les dependències en línia de la compilació amb dependències locals. Executa aquestes ordres des de l’arrel del repositori:

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Instal·la la versió fixada de l’SDK del Flutter i les eines natives de la plataforma de destinació:

| `--platform` | Sistema de compilació | Requisits addicionals | Resultat a `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows o macOS | Java i l’SDK de l’Android amb les llicències acceptades | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang i les biblioteques de desenvolupament de GTK, libsecret i libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Eines de compilació del Visual Studio per a aplicacions d’escriptori del Flutter, inclosa l’ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode i les eines del projecte per gestionar les dependències d’Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode i les eines del projecte per gestionar les dependències d’Apple | `ios/iphoneos/Runner.app` (sense signar) |
| `web` | Linux, Windows o macOS | Eines web del Flutter | `web/`, inclòs el service worker generat per treballar sense connexió |

Si omets `--platform`, es fa servir el sistema operatiu de l’equip de compilació. La variant per defecte és `production`. Fes servir `--flavor nightly` per a les versions de desenvolupament. L’ordre de compilació recorda la variant, les arquitectures i els valors addicionals de `--dart-define=KEY=VALUE` que s’han preparat.
Si canvies aquestes opcions, els fitxers de bloqueig o la configuració de compilació, repeteix la preparació.
L’ordre de compilació també admet `--analyze-size` i `--code-size-directory`.

Per defecte, la compilació per a Android inclou ARMv7, ARM64 i x86_64. Fes servir `--target-platform android-arm64` per generar una versió més petita. Al Linux i al Windows es fa servir per defecte l’arquitectura de l’equip de compilació. Al Linux també pots indicar una destinació compatible, com ara `--target-platform linux-arm64`. Per al macOS es preparen les arquitectures Intel i Apple Silicon. Per a l’iOS es compila per a dispositius ARM64 sense signar el codi.

Les dependències es desen a `.offline-build/<platform>`, incloses una memòria cau privada del Pub, la memòria cau del Gradle de l’Android i còpies de les biblioteques natives de l’SQLite baixades amb els seus resums criptogràfics. Després d’una compilació neta, es restauren els fitxers baixats de l’SQLite i es tornen a generar els fitxers compilats. Fes servir `--cache-dir /path/to/cache` en totes dues ordres per canviar la ubicació de la memòria cau.

Entre els dos passos, mantén la memòria cau, la còpia de treball, `tools/.dart_tool` i les dependències de l’eina al mateix equip. Els components del Flutter i dels SDK natius i les memòries cau de les eines romanen a les ubicacions d’instal·lació. Les compilacions per a plataformes d’Apple també necessiten les dependències del CocoaPods o dels paquets del Swift preparades prèviament. Executa directament l’script del Dart tal com s’indica per evitar que el Dart resolgui automàticament les dependències de l’eina durant el pas sense connexió.

Les compilacions sense connexió fan servir `--offline --enforce-lockfile` del Pub i el mode sense connexió del Gradle.
Si falta algun element preparat o s’ha modificat, la compilació falla. Per detectar peticions de xarxa inesperades dels SDK o de les eines natives de compilació, desactiva la xarxa i mantén activa la interfície de bucle local. La integració contínua ho fa per a l’Android, el Linux i el web. Les compilacions per al Windows i les plataformes d’Apple resolen les dependències sense connexió amb les memòries cau preparades de les eines natives.

La integració contínua fa servir l’UTC i la marca de temps de la confirmació del Git tant per compilar amb l’eina com per empaquetar directament. Si no hi ha cap arxiu de l’SDK natiu, els executors ARM64 del Windows i del Linux fan servir l’etiqueta del Git fixada per al Flutter. Els altres utilitzen l’arxiu de l’SDK estable. L’empaquetament MSIX reutilitza les dependències preparades per compilar al Windows.
Les compilacions de publicació poden acabar encara que hi hagi una altra execució a la cua.

## Compilacions reproduïbles

Per fer comparacions independents, utilitza una marca de temps fixa per al codi font i artefactes sense signar:

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` compara dues compilacions de publicació netes i sense connexió i els arxius portàtils corresponents.
Els informes es desen a `.offline-build/<platform>/reproducibility/`. Si hi ha diferències, la comprovació falla. El valor per defecte de `SOURCE_DATE_EPOCH` (o `--source-date-epoch`) és la marca de temps de la confirmació del Git. Indica’l explícitament per als arxius de codi font sense historial del Git.

Els arxius ZIP i tar.gz publicats tenen entrades ordenades i marques de temps fixes i conserven els permisos i els enllaços simbòlics. L’Android admet `--unsigned` sense clau de signatura. Al macOS també es pot desactivar la signatura. La signatura, els instal·ladors, els paquets de les botigues i els binaris originals de l’SQLite s’han de validar per separat. Una comparació correcta només cobreix aquestes dues compilacions en aquest equip i aquesta còpia de treball.

## Càrrega del web sense connexió

Després de cada compilació web, l’eina genera un service worker gestionat per l’aplicació. Aquest desa a la memòria cau els motors de renderització locals i els recursos de l’aplicació, inclosos els fitxers Wasm de l’SQLite.
Si compiles manualment per al web amb el Flutter, genera’l abans del desplegament:

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Per a les versions web de desenvolupament, primer copia `app/web_nightly/` sobre `app/web/` i passa `--dart-define=flavor=nightly` com a argument. El Docker i el flux de desplegament web ho fan automàticament. La càrrega sense connexió queda disponible després d’una visita en línia satisfactòria amb un navegador que admeti service workers per HTTPS o a localhost.
