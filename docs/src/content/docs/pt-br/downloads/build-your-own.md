---
title: "Compile a sua própria versão"
---

1. Instale o Git e a versão do Flutter indicada em `app/pubspec.yaml`.
2. Clone o repositório e acesse a pasta `app`.
3. Use o Flutter para compilar o aplicativo:
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Os arquivos compilados encontram-se em `app/build/`.

## Compilações offline

O utilitário de criação de pacotes separa a preparação das dependências online da compilação com dependências locais. Execute estes comandos na raiz do repositório:

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Instale a versão especificada do SDK do Flutter e as ferramentas nativas para a plataforma de destino:

| `--platform` | Sistema de compilação | Requisitos adicionais | Resultados em `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows ou macOS | Java e SDK do Android com as licenças aceitas | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang e bibliotecas de desenvolvimento de GTK, libsecret e libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Ferramentas de compilação do Visual Studio para aplicativos Flutter de desktop, incluindo a ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode e ferramentas de gerenciamento de dependências do projeto para plataformas Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode e ferramentas de gerenciamento de dependências do projeto para plataformas Apple | `ios/iphoneos/Runner.app` (sem assinatura) |
| `web` | Linux, Windows ou macOS | Ferramentas do Flutter para a Web | `web/`, incluindo o service worker gerado para utilização offline |

Se você omitir `--platform`, será usado o sistema operacional da máquina de compilação. A variante padrão é `production`. Use `--flavor nightly` para as versões de desenvolvimento. O comando de compilação salva a variante, as arquiteturas e os valores adicionais de `--dart-define=KEY=VALUE` definidos na preparação.
Se alterar estas opções, os arquivos de bloqueio ou a configuração da compilação, repita a preparação.
O comando de compilação também aceita `--analyze-size` e `--code-size-directory`.

Por padrão, a compilação para Android inclui ARMv7, ARM64 e x86_64. Use `--target-platform android-arm64` para gerar uma versão menor. No Linux e no Windows, a arquitetura padrão é a da máquina de compilação. No Linux, você também pode indicar explicitamente um destino compatível, como `--target-platform linux-arm64`. No macOS, são preparados os destinos Intel e Apple Silicon. Para iOS, a compilação destina-se a dispositivos ARM64 e não inclui assinatura de código.

As dependências ficam em `.offline-build/<platform>`, incluindo um cache privado do Pub, o cache do Gradle para Android e cópias das bibliotecas nativas do SQLite baixadas com os respectivos hashes. Após uma compilação limpa, os arquivos baixados do SQLite são restaurados e os resultados da compilação são gerados novamente. Use `--cache-dir /path/to/cache` nos dois comandos para alterar o local do cache.

Entre as etapas, mantenha o cache, a cópia de trabalho, `tools/.dart_tool` e as dependências do utilitário na mesma máquina. Os componentes do Flutter e dos SDK nativos e os caches das ferramentas permanecem nos locais de instalação. As compilações para plataformas Apple também precisam das dependências previamente preparadas do CocoaPods ou dos pacotes Swift. Execute diretamente o script Dart como indicado para impedir que o Dart resolva automaticamente as dependências do utilitário na etapa offline.

A compilação offline utiliza `--offline --enforce-lockfile` do Pub e o modo offline do Gradle.
Se algum dos elementos preparados estiver em falta ou tiver sido alterado, a compilação falha. Para detectar pedidos de rede inesperados dos SDK ou das ferramentas de compilação nativas, desative a rede, mantendo a interface de loopback ativa. A integração contínua aplica essa medida ao Android, ao Linux e à Web. As compilações para Windows e plataformas Apple resolvem as dependências offline com os caches preparados das ferramentas nativas.

A integração contínua utiliza UTC e a data e hora do commit do Git tanto nas compilações com o utilitário como na criação direta de pacotes. Se não houver um arquivo do SDK nativo, os executores ARM64 do Windows e do Linux usam a etiqueta Git especificada para o Flutter. Os restantes usam o arquivo do SDK estável. A criação de pacotes MSIX reutiliza as dependências preparadas para a compilação do Windows.
As compilações de lançamento podem terminar mesmo quando há outra execução na fila.

## Compilações reproduzíveis

Para comparações independentes, utilize uma data e hora fixas para o código-fonte e artefatos sem assinatura:

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` compara duas compilações de lançamento limpas e offline e os respectivos arquivos portáteis.
Os relatórios são salvos em `.offline-build/<platform>/reproducibility/`. Se houver diferenças, a verificação falha. Por padrão, `SOURCE_DATE_EPOCH` (ou `--source-date-epoch`) usa a data e hora do commit do Git. Defina este valor explicitamente para arquivos de código-fonte sem histórico do Git.

Os arquivos ZIP e tar.gz de lançamento usam entradas ordenadas e datas e horas fixas e preservam as permissões e links simbólicos. O Android aceita `--unsigned` sem chave de assinatura. No macOS também é possível desativar a assinatura. A assinatura, os instaladores, os pacotes das lojas e os binários originais do SQLite requerem validação separada. Uma comparação bem-sucedida abrange apenas as duas compilações nessa máquina e nessa cópia de trabalho.

## Carregamento offline do aplicativo web

Após cada compilação web, o utilitário gera um service worker gerenciado pelo aplicativo. Ele armazena em cache os mecanismos de renderização locais e os recursos do aplicativo, incluindo os arquivos Wasm do SQLite.
Se você compilar manualmente para a web com o Flutter, gere o service worker antes da publicação:

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Nas versões web de desenvolvimento, primeiro copie `app/web_nightly/` sobre `app/web/` e passe `--dart-define=flavor=nightly` como argumento. O Docker e o fluxo de publicação Web fazem isto automaticamente. O carregamento offline fica disponível depois de um acesso online bem-sucedido em um navegador compatível com service workers via HTTPS ou em localhost.
