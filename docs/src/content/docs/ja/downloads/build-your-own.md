---
title: "自分でビルドする"
---

1. Git と、`app/pubspec.yaml` で指定されたバージョンの Flutter をインストールします。
2. リポジトリをクローンし、`app` ディレクトリに移動します。
3. Flutter でアプリをコンパイルします。
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. コンパイルされたファイルは `app/build/` にあります。

## オフラインビルド

共通のパッケージ作成ツールは、オンラインで依存関係を準備する工程と、ローカルの依存関係を使ってビルドする工程を分けています。 リポジトリのルートで次のコマンドを実行します。

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

指定バージョンの Flutter SDK と、対象プラットフォームのネイティブツールをインストールします。

| `--platform` | ビルド環境 | 追加要件 | `app/build/` 以下の出力先 |
| --- | --- | --- | --- |
| `android` | Linux、Windows、または macOS | Java とライセンスに同意済みの Android SDK | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake、Ninja、Clang、および GTK、libsecret、libjsoncpp の開発用ライブラリ | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | ATL を含む Visual Studio の Flutter デスクトップ向けビルドツール | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode と、プロジェクトで使用する Apple 向けの依存関係管理ツール | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode と、プロジェクトで使用する Apple 向けの依存関係管理ツール | `ios/iphoneos/Runner.app`（未署名） |
| `web` | Linux、Windows、または macOS | Flutter のウェブ向けツールチェーン | `web/`（生成されたオフライン用サービスワーカーを含む） |

`--platform` を省略するとホスト OS が使われます。 既定のフレーバーは `production` です。ナイトリー版には `--flavor nightly` を使います。 ビルドコマンドは準備時のフレーバー、アーキテクチャ、追加の `--dart-define=KEY=VALUE` の値を記憶します。
これらの値、ロックファイル、ビルド設定を変更した場合は、再度準備が必要です。
ビルドコマンドでは `--analyze-size` と `--code-size-directory` も指定できます。

Android では既定で ARMv7、ARM64、x86_64 を含めます。 サイズを小さくするには `--target-platform android-arm64` を指定します。 Linux と Windows は既定でホストのアーキテクチャを使用します。Linux では `--target-platform linux-arm64` のようにホストと一致するターゲットを明示することもできます。 macOS では Intel と Apple シリコンの両方を準備し、iOS では ARM64 端末向けにコード署名なしでビルドします。

依存ファイルは `.offline-build/<platform>` に保存されます。専用の Pub キャッシュ、Android の Gradle キャッシュ、ダウンロードしたネイティブ SQLite ライブラリのハッシュ付きコピーが含まれます。 クリーンビルド時はダウンロード済みの SQLite ファイルを復元し、コンパイル結果を再生成します。 キャッシュの場所を変更するには、両方のコマンドに `--cache-dir /path/to/cache` を指定します。

各工程を通じてキャッシュ、チェックアウトしたソース、`tools/.dart_tool`、ツールの依存ファイルを同じマシンに保持してください。 Flutter およびネイティブ SDK のコンポーネントとツールのキャッシュは、元のインストール場所に残ります。 Apple 向けビルドには、準備済みの CocoaPods または Swift パッケージの依存ファイルも必要です。 オフライン工程で Dart がツールの依存関係を自動解決しないように、例のとおり Dart スクリプトを直接実行してください。

オフラインビルドでは Pub の `--offline --enforce-lockfile` と Gradle のオフラインモードを使います。
準備済みの入力ファイルが不足していたり変更されていたりすると、ビルドは失敗します。 SDK やネイティブビルドツールによる予期しない通信を検出するには、ループバックを許可したままネットワークを無効にします。 CI では Android、Linux、ウェブにこの方法を使います。Windows と Apple 向けでは、準備済みのネイティブツールのキャッシュを使い、オフラインで依存関係を解決します。

CI ではツール経由のビルドと直接のパッケージ作成の両方で UTC と Git コミットのタイムスタンプを使用します。 Windows と Linux の ARM64 ランナーは、ネイティブ SDK アーカイブがない場合に指定された Flutter の Git タグを使います。その他のランナーは安定版 SDK アーカイブを使います。 MSIX パッケージの作成には、準備済みの Windows ビルド用の依存ファイルを再利用します。
次の実行がキューに入っても、進行中のリリースビルドは最後まで実行されます。

## 再現可能なビルド

独立した比較には、固定のソースタイムスタンプと未署名の成果物を使います。

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` はクリーンな状態からオフラインで作成した 2 回のリリースビルドと、そのポータブル版アーカイブを比較します。
レポートは `.offline-build/<platform>/reproducibility/` に出力され、差異があると検証は失敗します。 `SOURCE_DATE_EPOCH`（または `--source-date-epoch`）の既定値は Git コミットのタイムスタンプです。 Git の履歴がないソースアーカイブでは明示的に指定してください。

リリース用 ZIP と tar.gz では項目を並べ替え、タイムスタンプを固定し、アクセス権とシンボリックリンクを保持します。 Android では署名鍵なしで `--unsigned` を使えます。macOS でも署名を無効にできます。 署名、インストーラー、ストア用パッケージ、上流で配布される SQLite バイナリは個別に検証する必要があります。 比較結果が保証するのは、そのマシンとチェックアウト済みソースで作成した 2 回のビルドのみです。

## ウェブ版のオフライン読み込み

ビルドツールはウェブ版のビルドごとにアプリが管理するサービスワーカーを生成します。 サービスワーカーはローカルのレンダラーと、SQLite の Wasm ファイルを含むアプリのアセットをキャッシュします。
Flutter でウェブ版を手動ビルドする場合は、デプロイ前に生成してください。

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

ウェブのナイトリー版は、先に `app/web_nightly/` を `app/web/` に上書きコピーしてから `--dart-define=flavor=nightly` を指定してビルドします。 Docker とウェブのデプロイワークフローでは自動で処理されます。 サービスワーカー対応ブラウザーで HTTPS または localhost 経由のオンラインアクセスに一度成功すると、オフラインで読み込めるようになります。
