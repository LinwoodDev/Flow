---
title: Oma palvelin
---

![Yöversio](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Voit helposti ylläpitää omaa Flow-verkkopalvelinta.

## Yksinkertainen palvelin

Asenna Flutter ja käännä sovellus seuraavalla komennolla.

```bash
cd app
flutter pub get
flutter build web
```

Kaikki tiedostot ovat hakemistossa `app/build/web`.

## Docker

Kloonaa lähdekoodivarasto ja käännä `Dockerfile` komennolla `docker build -t linwood-flow`.
Käynnistä palvelin komennolla `docker run -p 8080:8080 -d linwood-flow`.
