---
title: الاستضافة الذاتية
---

![الإصدار الليلي](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

يمكنك بسهولة استضافة خادم ويب خاص بك لتشغيل Flow.

## خادم بسيط

ثبّت Flutter ثم استخدم الأمر التالي لبناء التطبيق.

```bash
cd app
flutter pub get
flutter build web
```

تجد كل الملفات في `app/build/web`.

## Docker

استنسخ المستودع ثم ابنِ `Dockerfile` باستخدام `docker build -t linwood-flow`.
شغّل الخادم باستخدام `docker run -p 8080:8080 -d linwood-flow`.
