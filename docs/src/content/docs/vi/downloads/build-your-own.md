---
title: "Tự biên dịch"
---

1. Cài Git và phiên bản Flutter được chỉ định trong `app/pubspec.yaml`.
2. Sao chép kho mã nguồn rồi chuyển đến thư mục `app`.
3. Dùng Flutter để biên dịch ứng dụng.
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Các tệp đã biên dịch nằm trong `app/build/`.

## Biên dịch ngoại tuyến

Công cụ đóng gói dùng chung tách bước chuẩn bị các thành phần phụ thuộc qua mạng khỏi bước biên dịch bằng các thành phần có sẵn trên máy. Chạy các lệnh sau từ thư mục gốc của kho mã nguồn.

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Cài đúng phiên bản Flutter SDK đã chỉ định và các công cụ gốc cho nền tảng đích.

| `--platform` | Máy biên dịch | Yêu cầu bổ sung | Đầu ra trong `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows hoặc macOS | Java và Android SDK đã được chấp nhận giấy phép | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang và các thư viện phát triển GTK, libsecret và libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Bộ công cụ biên dịch Flutter cho máy tính của Visual Studio, bao gồm ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode và công cụ quản lý thành phần phụ thuộc của dự án cho nền tảng Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode và công cụ quản lý thành phần phụ thuộc của dự án cho nền tảng Apple | `ios/iphoneos/Runner.app` (chưa ký) |
| `web` | Linux, Windows hoặc macOS | Bộ công cụ web của Flutter | `web/`, bao gồm service worker đã tạo để dùng ngoại tuyến |

Nếu bỏ qua `--platform`, hệ thống sẽ dùng hệ điều hành của máy biên dịch. Biến thể mặc định là `production`. Dùng `--flavor nightly` cho bản thử nghiệm hằng đêm. Lệnh biên dịch ghi nhớ biến thể, các kiến trúc và các giá trị `--dart-define=KEY=VALUE` bổ sung đã chuẩn bị.
Bạn cần chạy lại bước chuẩn bị nếu thay đổi các giá trị này, tệp khóa hoặc cấu hình biên dịch.
Lệnh biên dịch cũng chấp nhận `--analyze-size` và `--code-size-directory`.

Theo mặc định, bản Android bao gồm ARMv7, ARM64 và x86_64. Dùng `--target-platform android-arm64` để giảm kích thước bản dựng. Linux và Windows mặc định dùng kiến trúc của máy biên dịch. Trên Linux, bạn cũng có thể chỉ định đích tương ứng, chẳng hạn như `--target-platform linux-arm64`. macOS chuẩn bị cho cả Intel và Apple Silicon, còn iOS biên dịch cho thiết bị ARM64 mà không ký mã.

Các thành phần phụ thuộc được lưu trong `.offline-build/<platform>`, bao gồm bộ nhớ đệm Pub riêng, bộ nhớ đệm Gradle của Android và bản sao kèm mã băm của các thư viện SQLite gốc đã tải xuống. Sau khi dọn dẹp, các tệp SQLite đã tải sẽ được khôi phục và các tệp đầu ra sẽ được biên dịch lại. Để đổi vị trí bộ nhớ đệm, dùng `--cache-dir /path/to/cache` trong cả hai lệnh.

Giữa các bước, hãy giữ bộ nhớ đệm, bản sao mã nguồn, `tools/.dart_tool` và các thành phần phụ thuộc của công cụ trên cùng một máy. Các thành phần Flutter và SDK gốc cùng bộ nhớ đệm của công cụ vẫn nằm ở vị trí cài đặt. Bản dựng cho Apple cũng cần các gói phụ thuộc CocoaPods hoặc Swift đã chuẩn bị. Gọi trực tiếp tập lệnh Dart như trong ví dụ để Dart không tự động phân giải các thành phần phụ thuộc của công cụ trong bước ngoại tuyến.

Quá trình biên dịch ngoại tuyến dùng `--offline --enforce-lockfile` của Pub và chế độ ngoại tuyến của Gradle.
Quá trình sẽ thất bại nếu dữ liệu đầu vào đã chuẩn bị bị thiếu hoặc bị sửa đổi. Để phát hiện yêu cầu mạng ngoài dự kiến từ SDK hoặc công cụ biên dịch gốc, hãy tắt kết nối mạng nhưng vẫn cho phép kết nối vòng lặp nội bộ. CI áp dụng cách này cho Android, Linux và web. Bản dựng Windows và Apple phân giải các thành phần phụ thuộc ngoại tuyến bằng bộ nhớ đệm đã chuẩn bị của công cụ gốc.

CI dùng giờ UTC và dấu thời gian của bản ghi Git cho cả bước dựng bằng công cụ và bước đóng gói trực tiếp. Máy chạy CI trên Windows và Linux ARM64 dùng thẻ Git Flutter đã chỉ định khi không có tệp lưu trữ SDK gốc. Các máy khác dùng tệp lưu trữ SDK ổn định. Quá trình đóng gói MSIX dùng lại các thành phần phụ thuộc đã chuẩn bị cho bản dựng Windows.
Bản phát hành đang được biên dịch sẽ hoàn tất ngay cả khi có lượt chạy mới trong hàng đợi.

## Bản dựng có thể tái tạo

Để so sánh độc lập, hãy dùng dấu thời gian cố định cho mã nguồn và các tệp đầu ra chưa ký.

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` so sánh hai bản phát hành được biên dịch ngoại tuyến từ đầu và các tệp nén dùng ngay tương ứng.
Báo cáo được ghi vào `.offline-build/<platform>/reproducibility/`. Nếu có khác biệt, quá trình xác minh sẽ thất bại. `SOURCE_DATE_EPOCH` (hoặc `--source-date-epoch`) mặc định dùng dấu thời gian của bản ghi Git. Hãy đặt giá trị này trực tiếp nếu tệp mã nguồn không có lịch sử Git.

Các tệp ZIP và tar.gz phát hành có các mục được sắp xếp, dùng dấu thời gian cố định và giữ nguyên quyền truy cập cùng liên kết tượng trưng. Android hỗ trợ `--unsigned` mà không cần khóa ký. Bạn cũng có thể tắt tính năng ký trên macOS. Cần xác minh riêng chữ ký, trình cài đặt, gói dành cho cửa hàng và tệp nhị phân SQLite từ dự án gốc. Kết quả so sánh thành công chỉ áp dụng cho hai bản dựng trên máy đó với cùng bản sao mã nguồn.

## Tải ứng dụng web khi ngoại tuyến

Sau mỗi lần biên dịch bản web, công cụ tạo một service worker do ứng dụng quản lý. Service worker lưu vào bộ nhớ đệm các bộ kết xuất cục bộ và tài nguyên ứng dụng, bao gồm tệp Wasm của SQLite.
Nếu biên dịch web thủ công bằng Flutter, hãy tạo service worker trước khi triển khai.

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Với bản web thử nghiệm hằng đêm, trước tiên hãy chép đè `app/web_nightly/` lên `app/web/` và truyền `--dart-define=flavor=nightly`. Docker và quy trình triển khai web tự động thực hiện việc này. Sau một lần truy cập trực tuyến thành công qua HTTPS hoặc localhost bằng trình duyệt hỗ trợ service worker, bạn có thể tải ứng dụng khi ngoại tuyến.
