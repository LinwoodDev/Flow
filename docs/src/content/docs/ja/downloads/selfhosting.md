---
title: セルフホスティング
---

![ナイトリー版](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Flow のウェブサーバーは自分で簡単に運用できます。

## シンプルなサーバー

Flutter をインストールし、次のコマンドでアプリをビルドします。

```bash
cd app
flutter pub get
flutter build web
```

すべてのファイルは `app/build/web` にあります。

## Docker

リポジトリをクローンし、`docker build -t linwood-flow` を使って `Dockerfile` をビルドします。
`docker run -p 8080:8080 -d linwood-flow` でサーバーを起動します。
