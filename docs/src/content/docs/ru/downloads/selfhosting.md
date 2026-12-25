---
title: Собственный сервер
---

![Версия ночной сборки](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Запустить собственный веб-сервер Flow очень просто.

## Простой сервер

Установите Flutter и соберите приложение следующей командой

```bash
cd app
flutter pub get
flutter build web
```

Все файлы находятся в `app/build/web`.

## Docker

Клонируйте репозиторий и соберите `Dockerfile` с помощью `docker build -t linwood-flow`.
Запустите сервер командой `docker run -p 8080:8080 -d linwood-flow`.
