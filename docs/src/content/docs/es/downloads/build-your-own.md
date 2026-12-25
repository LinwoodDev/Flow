---
title: "Compila tu propia versión"
---

1. Instala Git y la versión de Flutter indicada en `app/pubspec.yaml`.
2. Clona el repositorio y ve al directorio `app`.
3. Usa Flutter para compilar la aplicación:
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Los archivos compilados están en `app/build/`.

## Compilación sin conexión

La herramienta común de empaquetado separa la preparación de las dependencias en línea de la compilación con dependencias locales. Ejecuta estos comandos desde la raíz del repositorio:

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Instala la versión fijada del SDK de Flutter y las herramientas nativas de la plataforma de destino:

| `--platform` | Sistema de compilación | Requisitos adicionales | Resultado en `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows o macOS | Java y el SDK de Android con las licencias aceptadas | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang y las bibliotecas de desarrollo de GTK, libsecret y libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Herramientas de compilación de Visual Studio para aplicaciones de escritorio de Flutter, incluida ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode y las herramientas del proyecto para gestionar las dependencias de Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode y las herramientas del proyecto para gestionar las dependencias de Apple | `ios/iphoneos/Runner.app` (sin firmar) |
| `web` | Linux, Windows o macOS | Herramientas de Flutter para la web | `web/`, incluido el service worker generado para el uso sin conexión |

Si omites `--platform`, se usa el sistema operativo del equipo de compilación. La variante predeterminada es `production`. Usa `--flavor nightly` para las versiones de desarrollo. El comando de compilación recuerda la variante, las arquitecturas y los valores adicionales de `--dart-define=KEY=VALUE` usados en la preparación.
Si cambias esas opciones, los archivos de bloqueo o la configuración de compilación, repite la preparación.
El comando de compilación también admite `--analyze-size` y `--code-size-directory`.

La compilación para Android incluye ARMv7, ARM64 y x86_64 de forma predeterminada. Usa `--target-platform android-arm64` para generar una versión más pequeña. Linux y Windows usan de forma predeterminada la arquitectura del equipo de compilación. En Linux también puedes indicar un destino compatible, como `--target-platform linux-arm64`. Para macOS se preparan las arquitecturas Intel y Apple Silicon. Para iOS se compila sin firma de código para dispositivos ARM64.

Las dependencias se guardan en `.offline-build/<platform>`, incluidas una caché privada de Pub, la caché de Gradle de Android y copias de las bibliotecas nativas de SQLite descargadas con sus respectivos hashes. Tras una compilación limpia, se restauran las descargas de SQLite y se vuelven a generar los archivos compilados. Usa `--cache-dir /path/to/cache` en ambos comandos para cambiar la ubicación de la caché.

Entre los dos pasos, mantén la caché, la copia de trabajo, `tools/.dart_tool` y las dependencias de la herramienta en el mismo equipo. Los componentes de Flutter y de los SDK nativos y las cachés de las herramientas permanecen en sus ubicaciones de instalación. Las compilaciones para plataformas de Apple también necesitan las dependencias de CocoaPods o de paquetes de Swift preparadas previamente. Ejecuta directamente el script de Dart como se indica para evitar que Dart resuelva automáticamente las dependencias de la herramienta durante el paso sin conexión.

Las compilaciones sin conexión usan `--offline --enforce-lockfile` de Pub y el modo sin conexión de Gradle.
Si falta algún archivo preparado o se ha modificado, la compilación falla. Para detectar solicitudes de red inesperadas de los SDK o de las herramientas de compilación nativas, desactiva la red y mantén activa la interfaz de bucle local. La integración continua aplica esta medida a Android, Linux y la web. Las compilaciones para Windows y Apple resuelven las dependencias sin conexión con las cachés preparadas de las herramientas nativas.

La integración continua usa UTC y la marca de tiempo del commit de Git tanto al compilar con la herramienta como al empaquetar directamente. Si no hay un archivo del SDK nativo, los ejecutores ARM64 de Windows y Linux usan la etiqueta de Git fijada para Flutter. Los demás usan el archivo del SDK estable. El empaquetado MSIX reutiliza las dependencias preparadas para compilar en Windows.
Las compilaciones de publicación pueden terminar aunque haya otra ejecución en cola.

## Compilaciones reproducibles

Para realizar comparaciones independientes, usa una marca de tiempo fija para el código fuente y artefactos sin firmar:

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` compara dos compilaciones de publicación limpias y sin conexión y sus archivos portátiles.
Los informes se guardan en `.offline-build/<platform>/reproducibility/`. Si hay diferencias, la comprobación falla. El valor predeterminado de `SOURCE_DATE_EPOCH` (o `--source-date-epoch`) es la marca de tiempo del commit de Git. Indícalo expresamente si el archivo de código fuente no contiene el historial de Git.

Los archivos ZIP y tar.gz publicados tienen entradas ordenadas y marcas de tiempo fijas y conservan los permisos y enlaces simbólicos. Android admite `--unsigned` sin clave de firma. En macOS también se puede desactivar la firma. La firma, los instaladores, los paquetes de las tiendas y los binarios originales de SQLite requieren validación por separado. Una comparación correcta solo abarca esas dos compilaciones en ese equipo y esa copia de trabajo.

## Carga de la versión web sin conexión

Después de cada compilación web, la herramienta genera un service worker gestionado por la aplicación. Este almacena en caché los motores de renderizado locales y los recursos de la aplicación, incluidos los archivos Wasm de SQLite.
Si compilas manualmente para la web con Flutter, genéralo antes del despliegue:

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Para las versiones web de desarrollo, primero copia `app/web_nightly/` sobre `app/web/` y pasa `--dart-define=flavor=nightly` como argumento. Docker y el flujo de despliegue web lo hacen automáticamente. La carga sin conexión está disponible tras una primera visita en línea satisfactoria en un navegador que admita service workers por HTTPS o en localhost.
