---
title: אירוח עצמי
---

![גרסה לילית](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

קל להפעיל שרת אינטרנט עצמאי של Flow.

## שרת פשוט

יש להתקין את Flutter ולבנות את היישום בעזרת הפקודה הבאה.

```bash
cd app
flutter pub get
flutter build web
```

כל הקבצים נמצאים ב־`app/build/web`.

## Docker

יש לשכפל את המאגר ולבנות את `Dockerfile` באמצעות `docker build -t linwood-flow`.
יש להפעיל את השרת באמצעות `docker run -p 8080:8080 -d linwood-flow`.
