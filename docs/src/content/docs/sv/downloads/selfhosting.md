---
title: Egen server
---

![Utvecklingsversion](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Det är enkelt att köra en egen webbserver för Flow.

## Enkel server

Installera Flutter och bygg appen med följande kommando:

```bash
cd app
flutter pub get
flutter build web
```

Alla filer finns i `app/build/web`.

## Docker

Klona kodarkivet och bygg `Dockerfile` med `docker build -t linwood-flow`.
Starta servern med `docker run -p 8080:8080 -d linwood-flow`.
