---
title: "בנייה עצמאית"
---

1. יש להתקין את Git ואת גרסת Flutter המצוינת ב־`app/pubspec.yaml`.
2. יש לשכפל את המאגר ולעבור לתיקייה `app`.
3. יש להדר את היישום בעזרת Flutter.
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. הקבצים המהודרים נמצאים ב־`app/build/`.

## בנייה ללא חיבור לרשת

כלי האריזה המשותף מפריד בין הכנת התלויות באופן מקוון לבין הבנייה בעזרת תלויות מקומיות. יש להריץ את הפקודות הבאות מתיקיית השורש של המאגר.

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

יש להתקין את הגרסה שנקבעה ל־Flutter SDK ואת כלי הפיתוח הייעודיים לפלטפורמת היעד.

| `--platform` | מחשב הבנייה | דרישות נוספות | פלט תחת `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows או macOS | Java ו־Android SDK לאחר אישור הרישיונות | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang וספריות הפיתוח של GTK, libsecret ו־libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | כלי הבנייה של Visual Studio ליישומי Flutter שולחניים, כולל ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode וכלי ניהול התלויות של המיזם לפלטפורמות Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode וכלי ניהול התלויות של המיזם לפלטפורמות Apple | `ios/iphoneos/Runner.app` (ללא חתימה) |
| `web` | Linux, Windows או macOS | כלי הפיתוח של Flutter לדפדפן | `web/`, כולל ה־Service Worker שנוצר לעבודה ללא רשת |

אם משמיטים את `--platform`, ברירת המחדל היא מערכת ההפעלה של מחשב הבנייה. ברירת המחדל לסוג הבנייה היא `production`. לגרסאות ליליות יש להשתמש ב־`--flavor nightly`. פקודת הבנייה זוכרת את סוג הבנייה, הארכיטקטורות וערכי `--dart-define=KEY=VALUE` הנוספים שנקבעו בשלב ההכנה.
שינוי של אחד מאלה, של קובצי הנעילה או של תצורת הבנייה מחייב הכנה מחדש.
פקודת הבנייה מקבלת גם את `--analyze-size` ואת `--code-size-directory`.

כברירת מחדל, הבנייה ל־Android כוללת את ARMv7, ARM64 ו־x86_64. לבנייה קטנה יותר יש להשתמש ב־`--target-platform android-arm64`. ב־Linux וב־Windows ברירת המחדל היא ארכיטקטורת מחשב הבנייה. ב־Linux אפשר גם לציין במפורש יעד תואם כגון `--target-platform linux-arm64`. ב־macOS ההכנה כוללת יעדים למעבדי Intel ו־Apple Silicon. הבנייה ל־iOS מיועדת למכשירי ARM64 ללא חתימת קוד.

התלויות נשמרות ב־`.offline-build/<platform>`, כולל מטמון Pub פרטי, מטמון Gradle של Android ועותקים עם ערכי גיבוב של ספריות SQLite הייעודיות שהורדו. בבנייה נקייה משחזרים את קובצי SQLite שהורדו ומהדרים מחדש את קובצי הפלט. לשינוי מיקום המטמון יש לציין את `--cache-dir /path/to/cache` בשתי הפקודות.

בין השלבים יש להשאיר את המטמון, עותק העבודה, `tools/.dart_tool` ותלויות הכלי באותו מחשב. רכיבי Flutter וערכות הפיתוח הייעודיות ומטמוני הכלים נשארים במיקומי ההתקנה שלהם. בנייה לפלטפורמות Apple דורשת גם את התלויות שהוכנו באמצעות CocoaPods או חבילות Swift. יש להפעיל את תסריט Dart ישירות כמודגם כדי למנוע מ־Dart לפתור אוטומטית את תלויות הכלי בשלב הלא מקוון.

בנייה ללא רשת משתמשת ב־`--offline --enforce-lockfile` של Pub ובמצב הלא מקוון של Gradle.
אם קלט שהוכן חסר או השתנה, הבנייה תיכשל. לזיהוי בקשות רשת בלתי צפויות מערכות הפיתוח או מכלי הבנייה הייעודיים, יש להשבית את הרשת אך לאפשר תקשורת פנימית דרך loopback. מערכת ה־CI עושה זאת בבנייה ל־Android, ל־Linux ולדפדפן. ב־Windows ובפלטפורמות Apple התלויות נפתרות ללא רשת בעזרת מטמוני כלי הפיתוח שהוכנו מראש.

מערכת ה־CI משתמשת ב־UTC ובחותמת הזמן של השינוי ב־Git הן בבנייה בעזרת הכלי והן באריזה הישירה. סביבות ההרצה של Windows ו־Linux ב־ARM64 משתמשות בתג Git שנקבע ל־Flutter כשאין ארכיון SDK מתאים. שאר הסביבות משתמשות בארכיון ה־SDK היציב. אריזת MSIX משתמשת באותן תלויות שהוכנו לבנייה ב־Windows.
בניית גרסת הפצה נמשכת עד תום גם אם נוספה לתור הרצה אחרת.

## בנייה ניתנת לשחזור

להשוואות בלתי תלויות יש להשתמש בחותמת זמן קבועה למקור ובתוצרים ללא חתימה.

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

הפקודה `verify` משווה שתי בניות נקיות של גרסת הפצה ללא רשת ואת הארכיונים הניידים שלהן.
הדוחות נכתבים אל `.offline-build/<platform>/reproducibility/`. אם מתגלים הבדלים, הבדיקה נכשלת. ברירת המחדל של `SOURCE_DATE_EPOCH` (או `--source-date-epoch`) היא חותמת הזמן של השינוי ב־Git. בארכיוני קוד מקור ללא היסטוריית Git יש להגדיר אותה במפורש.

בקובצי ZIP ו־tar.gz להפצה הרשומות ממוינות וחותמות הזמן קבועות. ההרשאות והקישורים הסמליים נשמרים. ב־Android אפשר להשתמש ב־`--unsigned` ללא מפתח חתימה. גם ב־macOS אפשר להשבית חתימה. יש לאמת בנפרד את החתימה, תוכניות ההתקנה, החבילות לחנויות וקובצי SQLite הבינריים מהמיזם המקורי. השוואה מוצלחת תקפה רק לשתי הבניות באותו מחשב ומאותו עותק עבודה.

## טעינה בדפדפן בלי חיבור לרשת

אחרי כל בנייה לדפדפן הכלי יוצר Service Worker בניהול היישום. הוא שומר במטמון את מנועי התצוגה המקומיים ואת משאבי היישום, כולל קובצי Wasm של SQLite.
בבנייה ידנית של גרסת Flutter לדפדפן יש ליצור אותו לפני הפריסה.

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

בבנייה לילית לדפדפן יש להעתיק תחילה את `app/web_nightly/` על גבי `app/web/` ולהעביר את `--dart-define=flavor=nightly`. ב־Docker ובתהליך הפריסה לדפדפן הפעולות האלה מתבצעות אוטומטית. אחרי ביקור מקוון מוצלח דרך HTTPS או localhost בדפדפן שתומך ב־Service Workers, אפשר לטעון את היישום גם בלי חיבור לרשת.
