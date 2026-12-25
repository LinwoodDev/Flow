---
title: Egen server
---

![Versjonsnummer for nattlig bygg](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Det er enkelt å sette opp din egen nettserver for Flow.

## Enkel server

Installer Flutter og bygg appen med følgende kommando

```bash
cd app
flutter pub get
flutter build web
```

Alle filene ligger i `app/build/web`.

## Docker

Klon kodelageret og bygg `Dockerfile` med `docker build -t linwood-flow`.
Start serveren med `docker run -p 8080:8080 -d linwood-flow`.
