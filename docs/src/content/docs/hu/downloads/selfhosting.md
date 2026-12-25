---
title: Saját kiszolgáló
---

![Az éjszakai kiadás verziója](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Egyszerűen üzemeltethet saját Flow-webkiszolgálót.

## Egyszerű kiszolgáló

Telepítse a Fluttert, majd fordítsa le az alkalmazást a következő paranccsal

```bash
cd app
flutter pub get
flutter build web
```

Az összes fájl a(z) `app/build/web` mappában található.

## Docker

Klónozza a tárolót, és fordítsa le a(z) `Dockerfile` célt a(z) `docker build -t linwood-flow` paranccsal.
Indítsa el a kiszolgálót a(z) `docker run -p 8080:8080 -d linwood-flow` paranccsal.
