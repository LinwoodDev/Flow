---
title: "إنشاء نسختك الخاصة"
---

1. ثبّت Git وإصدار Flutter المحدد في `app/pubspec.yaml`.
2. استنسخ المستودع ثم انتقل إلى المجلد `app`.
3. استخدم Flutter لترجمة الشيفرة البرمجية للتطبيق.
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. ستجد الملفات الناتجة في `app/build/`.

## البناء دون اتصال بالإنترنت

تفصل أداة التحزيم المشتركة بين مرحلة تحضير الاعتماديات عبر الإنترنت ومرحلة البناء باستخدام الاعتماديات المحلية. نفّذ الأوامر التالية من المجلد الجذر للمستودع.

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

ثبّت الإصدار المحدد من Flutter SDK والأدوات الأصلية للمنصة المستهدفة.

| `--platform` | جهاز البناء | متطلبات إضافية | المخرجات ضمن `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux أو Windows أو macOS | Java وAndroid SDK مع قبول التراخيص | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake وNinja وClang ومكتبات التطوير الخاصة بـ GTK وlibsecret وlibjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | أدوات Visual Studio لبناء تطبيقات Flutter لسطح المكتب، بما فيها ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode وأدوات المشروع لإدارة اعتماديات منصات Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode وأدوات المشروع لإدارة اعتماديات منصات Apple | `ios/iphoneos/Runner.app` (دون توقيع) |
| `web` | Linux أو Windows أو macOS | مجموعة أدوات Flutter للويب | `web/`، بما فيه عامل الخدمة الذي أُنشئ للعمل دون اتصال |

إذا أغفلت `--platform`، فسيُستخدم نظام تشغيل جهاز البناء تلقائيًا. نوع البناء الافتراضي هو `production`. استخدم `--flavor nightly` للإصدارات الليلية. يتذكر أمر البناء نوع الإصدار والمعماريات والقيم الإضافية للخيار `--dart-define=KEY=VALUE` التي جرى تحضيرها.
يجب إعادة التحضير عند تغيير هذه القيم أو ملفات القفل أو إعدادات البناء.
يقبل أمر البناء الخيارين `--analyze-size` و`--code-size-directory` أيضًا.

يشمل بناء Android افتراضيًا معماريات ARMv7 وARM64 وx86_64. استخدم `--target-platform android-arm64` للحصول على نسخة أصغر حجمًا. يستخدم Linux وWindows افتراضيًا معمارية جهاز البناء. ويقبل Linux أيضًا تحديد هدف مطابق صراحةً مثل `--target-platform linux-arm64`. يُحضّر macOS أهدافًا لمعالجات Intel وApple Silicon، بينما تُبنى نسخة iOS لأجهزة ARM64 دون توقيع الشيفرة.

تُحفظ الاعتماديات في `.offline-build/<platform>`، بما فيها ذاكرة تخزين مؤقت خاصة لـ Pub وأخرى لـ Gradle على Android ونسخ من مكتبات SQLite الأصلية المنزّلة مع قيم التجزئة الخاصة بها. عند البناء من الصفر، تُستعاد ملفات SQLite المنزّلة وتُعاد ترجمة المخرجات البرمجية. استخدم `--cache-dir /path/to/cache` في كلا الأمرين لتغيير موقع ذاكرة التخزين المؤقت.

أبقِ ذاكرة التخزين المؤقت ونسخة المستودع المحلية و`tools/.dart_tool` واعتماديات الأداة على الجهاز نفسه بين الخطوات. تبقى مكونات Flutter وحزم SDK الأصلية وذاكرات التخزين المؤقت للأدوات في مواقع تثبيتها. تحتاج إصدارات Apple أيضًا إلى اعتماديات CocoaPods أو حزم Swift المحضّرة مسبقًا. استدعِ برنامج Dart النصي مباشرةً كما في المثال كي لا يحاول Dart حل اعتماديات الأداة تلقائيًا أثناء العمل دون اتصال.

يستخدم البناء دون اتصال الخيار `--offline --enforce-lockfile` في Pub ووضع عدم الاتصال في Gradle.
يفشل البناء إذا فُقدت المدخلات المحضّرة أو عُدّلت. لاكتشاف طلبات الشبكة غير المتوقعة من حزم SDK أو أدوات البناء الأصلية، عطّل الشبكة مع السماح باتصالات الاسترجاع المحلية. يطبّق التكامل المستمر ذلك على Android وLinux والويب. أما إصدارات Windows وApple فتحلّ الاعتماديات دون اتصال باستخدام ذاكرات التخزين المؤقت المحضّرة لأدواتها الأصلية.

يستخدم التكامل المستمر توقيت UTC والطابع الزمني لتثبيت Git في البناء بالأداة والتحزيم المباشر على حد سواء. تستخدم بيئات تشغيل Windows وLinux بمعمارية ARM64 وسم Git المحدد لـ Flutter عند غياب أرشيف SDK الأصلي، وتستخدم البيئات الأخرى أرشيف SDK المستقر. يستخدم تحزيم MSIX اعتماديات بناء Windows المحضّرة نفسها.
يُسمح بإكمال بناء الإصدار حتى عند إضافة تشغيل آخر إلى قائمة الانتظار.

## بناء قابل لإعادة الإنتاج

لإجراء مقارنات مستقلة، استخدم طابعًا زمنيًا ثابتًا للمصدر ومخرجات دون توقيع.

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

يقارن `verify` بين نسختين للإصدار بُنيتا من الصفر دون اتصال، وبين أرشيفيهما المحمولين.
تُحفظ التقارير في `.offline-build/<platform>/reproducibility/`، ويفشل التحقق عند وجود اختلافات. القيمة الافتراضية للخيار `SOURCE_DATE_EPOCH` (أو `--source-date-epoch`) هي الطابع الزمني لتثبيت Git. حدّد القيمة صراحةً لأرشيفات المصدر التي لا تحتوي على سجل Git.

تستخدم ملفات الإصدار بصيغتي ZIP وtar.gz عناصر مرتبة وطوابع زمنية ثابتة وتحافظ على الأذونات والروابط الرمزية. يدعم Android الخيار `--unsigned` دون مفتاح توقيع. ويمكن تعطيل التوقيع على macOS أيضًا. يلزم التحقق بشكل منفصل من التوقيع وبرامج التثبيت وحزم المتاجر وملفات SQLite الثنائية الواردة من المشروع الأصلي. يقتصر نجاح المقارنة على عمليتي البناء على ذلك الجهاز وبتلك النسخة المحلية من المستودع.

## تحميل تطبيق الويب دون اتصال

تُنشئ الأداة بعد كل بناء للويب عامل خدمة يديره التطبيق. يخزّن عامل الخدمة محرّكات العرض المحلية وموارد التطبيق مؤقتًا، بما فيها ملفات Wasm الخاصة بـ SQLite.
عند بناء تطبيق الويب يدويًا باستخدام Flutter، أنشئ عامل الخدمة قبل النشر.

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

لبناء الإصدار الليلي للويب، انسخ أولًا محتويات `app/web_nightly/` فوق `app/web/` ومرّر `--dart-define=flavor=nightly`. ينفّذ Docker وسير عمل نشر الويب هذه الخطوات تلقائيًا. يتاح التحميل دون اتصال بعد زيارة ناجحة عبر الإنترنت باستخدام HTTPS أو localhost في متصفح يدعم عوامل الخدمة.
