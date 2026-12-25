---
title: Zelf hosten
---

![Ontwikkelversie](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Je kunt eenvoudig je eigen Flow-webserver hosten.

## Eenvoudige server

Installeer Flutter en compileer de app met de volgende opdracht:

```bash
cd app
flutter pub get
flutter build web
```

Alle bestanden staan in `app/build/web`.

## Docker

Kloon de repository en compileer `Dockerfile` met `docker build -t linwood-flow`.
Start de server met `docker run -p 8080:8080 -d linwood-flow`.
