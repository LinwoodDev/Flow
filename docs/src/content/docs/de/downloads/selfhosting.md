---
title: Flow selbst hosten
---

![Aktuelle Nightly-Version](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Du kannst Flow auf deinem eigenen Webserver bereitstellen.

## Einfacher Webserver

Installiere Flutter und kompiliere die App mit diesen Befehlen.

```bash
cd app
flutter pub get
flutter build web
```

Alle Dateien liegen im Verzeichnis `app/build/web`.

## Docker

Klone das Repository und erstelle mit `docker build -t linwood-flow` das Docker-Image aus dem `Dockerfile`.
Starte den Server mit `docker run -p 8080:8080 -d linwood-flow`.
