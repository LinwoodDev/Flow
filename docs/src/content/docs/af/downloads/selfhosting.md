---
title: Selfhuisvesting
---

![Ontwikkelingsweergawe](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Dit is baie maklik om jou eie Flow-webbediener te huisves.

## Eenvoudige bediener

Installeer Flutter en bou die toepassing met die volgende opdrag:

```bash
cd app
flutter pub get
flutter build web
```

Al die lêers is in `app/build/web`.

## Docker

Kloon die bewaarplek en bou `Dockerfile` met `docker build -t linwood-flow`.
Begin die bediener met `docker run -p 8080:8080 -d linwood-flow`.
