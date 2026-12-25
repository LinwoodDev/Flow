---
title: Kendi sunucunuzda barındırma
---

![Gecelik derlemenin sürümü](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Kendi Flow web sunucunuzu kurmak çok kolaydır.

## Basit sunucu

Flutter’ı yükleyin ve şu komutla uygulamayı derleyin

```bash
cd app
flutter pub get
flutter build web
```

Tüm dosyalar `app/build/web` içindedir.

## Docker

Depoyu klonlayın ve `Dockerfile` hedefini `docker build -t linwood-flow` ile derleyin.
Sunucuyu `docker run -p 8080:8080 -d linwood-flow` komutuyla başlatın.
