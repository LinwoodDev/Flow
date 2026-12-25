---
title: Власний сервер
---

![Версія нічної збірки](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Запустити власний вебсервер Flow дуже просто.

## Простий сервер

Установіть Flutter і зберіть застосунок такою командою

```bash
cd app
flutter pub get
flutter build web
```

Усі файли містяться в `app/build/web`.

## Docker

Клонуйте репозиторій і зберіть `Dockerfile` за допомогою `docker build -t linwood-flow`.
Запустіть сервер командою `docker run -p 8080:8080 -d linwood-flow`.
