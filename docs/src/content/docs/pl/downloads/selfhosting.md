---
title: Własny serwer
---

![Numer wersji nocnej](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Uruchomienie własnego serwera WWW dla Flow jest proste.

## Prosty serwer

Zainstaluj Flutter i skompiluj aplikację następującym poleceniem

```bash
cd app
flutter pub get
flutter build web
```

Wszystkie pliki są w `app/build/web`.

## Docker

Sklonuj repozytorium i skompiluj `Dockerfile` za pomocą `docker build -t linwood-flow`.
Uruchom serwer poleceniem `docker run -p 8080:8080 -d linwood-flow`.
