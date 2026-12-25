---
title: Allotjament propi
---

![Versió de desenvolupament](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

És molt fàcil allotjar el teu propi servidor web del Flow.

## Servidor senzill

Instal·la el Flutter i compila l’aplicació amb l’ordre següent:

```bash
cd app
flutter pub get
flutter build web
```

Tots els fitxers són a `app/build/web`.

## Docker

Clona el repositori i compila `Dockerfile` amb `docker build -t linwood-flow`.
Inicia el servidor amb `docker run -p 8080:8080 -d linwood-flow`.
