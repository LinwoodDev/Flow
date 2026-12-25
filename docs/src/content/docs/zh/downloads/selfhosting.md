---
title: 自行托管
---

![每夜构建版](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

您可以轻松搭建自己的 Flow Web 服务器。

## 简易服务器

安装 Flutter，然后运行以下命令构建应用。

```bash
cd app
flutter pub get
flutter build web
```

所有文件都位于 `app/build/web` 中。

## Docker

克隆代码仓库，然后使用 `docker build -t linwood-flow` 构建 `Dockerfile`。
使用 `docker run -p 8080:8080 -d linwood-flow` 启动服务器。
