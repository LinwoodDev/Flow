---
title: Hosting autonomo
---

![Versione di sviluppo](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Ospitare il tuo server web di Flow è molto semplice.

## Server di base

Installa Flutter e compila l’app con il comando seguente:

```bash
cd app
flutter pub get
flutter build web
```

Tutti i file si trovano in `app/build/web`.

## Docker

Clona il repository e compila `Dockerfile` con `docker build -t linwood-flow`.
Avvia il server con `docker run -p 8080:8080 -d linwood-flow`.
