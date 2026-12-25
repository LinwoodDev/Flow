---
title: Tự vận hành máy chủ
---

![Bản thử nghiệm hằng đêm](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Bạn có thể dễ dàng tự vận hành máy chủ web cho Flow.

## Máy chủ đơn giản

Cài Flutter và chạy lệnh sau để biên dịch ứng dụng.

```bash
cd app
flutter pub get
flutter build web
```

Tất cả các tệp nằm trong `app/build/web`.

## Docker

Sao chép kho mã nguồn rồi dựng `Dockerfile` bằng `docker build -t linwood-flow`.
Khởi động máy chủ bằng `docker run -p 8080:8080 -d linwood-flow`.
