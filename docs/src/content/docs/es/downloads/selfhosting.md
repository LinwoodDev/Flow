---
title: Alojamiento propio
---

![Versión de desarrollo](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Es muy fácil alojar tu propio servidor web de Flow.

## Servidor básico

Instala Flutter y compila la aplicación con el siguiente comando:

```bash
cd app
flutter pub get
flutter build web
```

Todos los archivos se encuentran en `app/build/web`.

## Docker

Clona el repositorio y compila `Dockerfile` con `docker build -t linwood-flow`.
Inicia el servidor con `docker run -p 8080:8080 -d linwood-flow`.
