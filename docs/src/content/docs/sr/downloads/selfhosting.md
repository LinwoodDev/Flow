---
title: Sopstveni server
---

![Verzija noćnog izdanja](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Lako možete pokrenuti sopstveni Flow veb server.

## Jednostavan server

Instalirajte Flutter i napravite aplikaciju sledećom komandom

```bash
cd app
flutter pub get
flutter build web
```

Sve datoteke su u `app/build/web`.

## Docker

Klonirajte repozitorijum i napravite `Dockerfile` pomoću `docker build -t linwood-flow`.
Pokrenite server komandom `docker run -p 8080:8080 -d linwood-flow`.
