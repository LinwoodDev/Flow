---
title: 직접 호스팅하기
---

![나이틀리 버전](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Flow 웹 서버를 직접 운영하는 방법은 간단합니다.

## 간단한 서버

Flutter를 설치하고 다음 명령으로 앱을 빌드하세요.

```bash
cd app
flutter pub get
flutter build web
```

모든 파일은 `app/build/web` 경로에 있습니다.

## Docker

저장소를 복제하고 `docker build -t linwood-flow` 명령으로 `Dockerfile` 파일을 빌드하세요.
`docker run -p 8080:8080 -d linwood-flow` 명령으로 서버를 시작하세요.
