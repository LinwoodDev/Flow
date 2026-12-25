---
title: Vlastní hosting
---

![Verze nočního sestavení](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Provozovat vlastní webový server Flow je snadné.

## Jednoduchý server

Nainstalujte Flutter a sestavte aplikaci následujícím příkazem

```bash
cd app
flutter pub get
flutter build web
```

Všechny soubory jsou v `app/build/web`.

## Docker

Naklonujte repozitář a sestavte `Dockerfile` pomocí `docker build -t linwood-flow`.
Spusťte server příkazem `docker run -p 8080:8080 -d linwood-flow`.
