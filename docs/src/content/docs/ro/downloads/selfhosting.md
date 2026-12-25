---
title: Găzduire pe server propriu
---

![Numărul versiunii nocturne](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Este ușor să rulezi propriul server web Flow.

## Server simplu

Instalează Flutter și compilează aplicația cu următoarea comandă

```bash
cd app
flutter pub get
flutter build web
```

Toate fișierele sunt în `app/build/web`.

## Docker

Clonează depozitul și compilează `Dockerfile` folosind `docker build -t linwood-flow`.
Pornește serverul cu `docker run -p 8080:8080 -d linwood-flow`.
