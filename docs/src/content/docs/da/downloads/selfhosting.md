---
title: Egen server
---

![Seneste Nightly-version](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Du kan nemt køre Flow på din egen webserver.

## Enkel webserver

Installér Flutter, og kompilér appen med følgende kommandoer.

```bash
cd app
flutter pub get
flutter build web
```

Alle filerne ligger i mappen `app/build/web`.

## Docker

Klon kodelageret, og byg et Docker-image ud fra `Dockerfile` med `docker build -t linwood-flow`.
Start serveren med `docker run -p 8080:8080 -d linwood-flow`.
