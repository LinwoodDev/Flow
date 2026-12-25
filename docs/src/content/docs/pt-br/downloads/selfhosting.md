---
title: Hospedagem própria
---

![Versão de desenvolvimento](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

É muito fácil hospedar seu próprio servidor web do Flow.

## Servidor simples

Instale o Flutter e compile o aplicativo com o seguinte comando:

```bash
cd app
flutter pub get
flutter build web
```

Todos os arquivos estão em `app/build/web`.

## Docker

Clone o repositório e compile `Dockerfile` com `docker build -t linwood-flow`.
Inicie o servidor com `docker run -p 8080:8080 -d linwood-flow`.
