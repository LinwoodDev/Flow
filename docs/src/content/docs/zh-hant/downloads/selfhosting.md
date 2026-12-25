---
title: 自行架設
---

![每夜建置版](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

您可以輕鬆架設自己的 Flow 網頁伺服器。

## 簡易伺服器

安裝 Flutter，然後執行下列指令建置應用程式。

```bash
cd app
flutter pub get
flutter build web
```

所有檔案都位於 `app/build/web` 中。

## Docker

複製存放庫，然後使用 `docker build -t linwood-flow` 建置 `Dockerfile`。
使用 `docker run -p 8080:8080 -d linwood-flow` 啟動伺服器。
