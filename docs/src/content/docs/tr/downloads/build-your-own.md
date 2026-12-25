---
title: "Kendiniz derleyin"
---

1. Git’i ve `app/pubspec.yaml` içinde belirtilen Flutter sürümünü yükleyin.
2. Depoyu klonlayıp `app` dizinine geçin.
3. Uygulamayı Flutter ile şu komutu kullanarak derleyin
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Derlenen dosyalar `app/build/` içindedir.

## Çevrimdışı derlemeler

Ortak paketleme aracı, bağımlılıkları çevrimiçi hazırlama ve yerel bağımlılıklarla derleme adımlarını ayırır. Bu komutları depo kök dizininde çalıştırın

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Sabitlenen Flutter SDK sürümünü ve hedef platformun araçlarını yükleyin

| `--platform` | Derleme sistemi | Ek gereksinimler | `app/build/` altındaki çıktı |
| --- | --- | --- | --- |
| `android` | Linux, Windows veya macOS | Java ve lisansları kabul edilmiş Android SDK | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang ve GTK, libsecret, libjsoncpp geliştirme kitaplıkları | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | ATL dahil Visual Studio’nun Flutter masaüstü derleme araçları | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode ve projenin Apple bağımlılık araçları | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode ve projenin Apple bağımlılık araçları | `ios/iphoneos/Runner.app` (imzasız) |
| `web` | Linux, Windows veya macOS | Flutter web araçları | `web/` ve çevrimdışı kullanım için üretilen service worker |

`--platform` belirtilmezse derleme makinesinin işletim sistemi kullanılır. Varsayılan varyant `production` olur. Gecelik derlemelerde `--flavor nightly` kullanın. Derleme komutu hazırlanan varyantı, mimarileri ve ek `--dart-define=KEY=VALUE` değerlerini hatırlar.
Bunları, bağımlılık kilit dosyalarını veya derleme yapılandırmasını değiştirirseniz hazırlığı yineleyin.
Derleme komutu `--analyze-size` ve `--code-size-directory` seçeneklerini de kabul eder.

Android varsayılan olarak ARMv7, ARM64 ve x86_64 içerir. Daha küçük bir derleme için `--target-platform android-arm64` kullanın. Linux ve Windows varsayılan olarak derleme makinesinin mimarisini kullanır. Linux’ta `--target-platform linux-arm64` gibi uyumlu bir hedefi açıkça belirtebilirsiniz. macOS için Intel ve Apple Silicon hedefleri hazırlanır. iOS için ARM64 cihazlara yönelik imzasız derleme yapılır.

Bağımlılıklar `.offline-build/<platform>` içinde saklanır. Buna özel Pub önbelleği, Android için Gradle önbelleği ve indirilen platforma özgü SQLite kitaplıklarının özet değerleriyle saklanan kopyaları dahildir. Temiz derleme sonrasında indirilen SQLite dosyaları geri yüklenir, derlenmiş çıktılar yeniden oluşturulur. Önbelleğin konumunu değiştirmek için iki komutta da `--cache-dir /path/to/cache` kullanın.

Adımlar arasında önbelleği, çalışma kopyasını, `tools/.dart_tool` öğesini ve yardımcı aracın bağımlılıklarını aynı makinede tutun. Flutter ve platform SDK bileşenleri ile araç önbellekleri kurulu oldukları konumlarda kalır. Apple derlemeleri için hazırlanan CocoaPods veya Swift paketi bağımlılıkları da gerekir. Dart’ın çevrimdışı adımda yardımcı araç bağımlılıklarını otomatik çözmemesi için betiği gösterildiği gibi doğrudan çalıştırın.

Çevrimdışı derlemeler Pub’ın `--offline --enforce-lockfile` seçeneğini ve Gradle’ın çevrimdışı modunu kullanır.
Hazırlanan girdiler eksik veya değiştirilmişse derleme başarısız olur. SDK’lardan veya platformun derleme araçlarından gelen beklenmedik ağ isteklerini saptamak için yerel geri döngüye izin verip ağ erişimini kapatın. CI bunu Android, Linux ve web için yapar. Windows ve Apple derlemeleri bağımlılıkları hazırlanan araç önbelleklerinden çevrimdışı çözer.

CI, hem yardımcı araçla derlemede hem doğrudan paketlemede UTC ve Git değişikliğinin zaman damgasını kullanır. Platforma özgü SDK arşivi yoksa Windows ve Linux ARM64 çalıştırıcıları sabitlenen Flutter Git etiketini kullanır. Diğerleri kararlı SDK arşivini kullanır. MSIX paketlemesi Windows derlemesi için hazırlanan bağımlılıkları kullanır.
Yeni bir iş sıraya alındığında sürüm derlemelerinin tamamlanmasına izin verilir.

## Yeniden üretilebilir derlemeler

Bağımsız karşılaştırmalar için sabit bir kaynak zaman damgası ve imzasız çıktılar kullanın

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify`, iki temiz çevrimdışı sürüm derlemesini ve taşınabilir arşivlerini karşılaştırır.
Raporlar `.offline-build/<platform>/reproducibility/` konumuna yazılır. Fark varsa işlem başarısız olur. `SOURCE_DATE_EPOCH` (veya `--source-date-epoch`) varsayılan olarak Git değişikliğinin zaman damgasını kullanır. Git geçmişi olmayan kaynak arşivlerinde bunu açıkça ayarlayın.

Sürüm ZIP ve tar.gz arşivleri sıralı girdiler ve sabit zaman damgaları kullanır, izinleri ve sembolik bağlantıları korur. Android, imzalama anahtarı olmadan `--unsigned` seçeneğini destekler. macOS’ta da imzalama kapatılabilir. İmzalama, yükleyiciler, mağaza paketleri ve SQLite projesinin dağıttığı ikili dosyalar ayrıca doğrulanmalıdır. Başarılı bir karşılaştırma yalnızca o makinedeki ve çalışma kopyasındaki iki derleme için geçerlidir.

## Web uygulamasını çevrimdışı yükleme

Yardımcı araç her web derlemesinden sonra uygulamanın yönettiği bir service worker oluşturur. Bu betik yerel görüntüleme motorlarını ve SQLite Wasm dosyaları dahil uygulama kaynaklarını önbelleğe alır.
Flutter ile elle web derlemesi yapıyorsanız dağıtımdan önce betiği oluşturun

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Gecelik web derlemelerinde önce `app/web_nightly/` dosyasını `app/web/` üzerine kopyalayın ve `--dart-define=flavor=nightly` seçeneğini iletin. Docker ve web dağıtımı iş akışı bunu otomatik yapar. HTTPS veya localhost üzerinden service worker destekleyen bir tarayıcıyla başarılı bir çevrimiçi ziyaretin ardından çevrimdışı yükleme kullanılabilir.
