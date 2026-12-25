---
title: "Compile a sua própria versão"
---

1. Instale o Git e a versão do Flutter indicada em `app/pubspec.yaml`.
2. Clone o repositório e aceda à pasta `app`.
3. Utilize o Flutter para compilar a aplicação:
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Os ficheiros compilados encontram-se em `app/build/`.

## Compilação sem ligação à Internet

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
| `android` | Linux, Windows ou macOS | Java e SDK do Android com as licenças aceites | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang e bibliotecas de desenvolvimento de GTK, libsecret e libjsoncpp | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Ferramentas de compilação do Visual Studio para aplicações Flutter de ambiente de trabalho, incluindo a ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode e ferramentas de gestão de dependências do projeto para plataformas Apple | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode e ferramentas de gestão de dependências do projeto para plataformas Apple | `ios/iphoneos/Runner.app` (sem assinatura) |
| `web` | Linux, Windows ou macOS | Ferramentas do Flutter para a Web | `web/`, incluindo o service worker gerado para utilização offline |

Se omitir `--platform`, é utilizado o sistema operativo da máquina de compilação. A variante predefinida é `production`. Utilize `--flavor nightly` para as versões de desenvolvimento. O comando de compilação guarda a variante, as arquiteturas e os valores adicionais de `--dart-define=KEY=VALUE` definidos na preparação.
Se alterar estas opções, os ficheiros de bloqueio ou a configuração da compilação, repita a preparação.
O comando de compilação também aceita `--analyze-size` e `--code-size-directory`.

Por predefinição, a compilação para Android inclui ARMv7, ARM64 e x86_64. Utilize `--target-platform android-arm64` para gerar uma versão mais pequena. No Linux e no Windows, é usada por predefinição a arquitetura da máquina de compilação. No Linux, também pode indicar explicitamente um destino compatível, como `--target-platform linux-arm64`. No macOS, são preparados os destinos Intel e Apple Silicon. Para iOS, a compilação destina-se a dispositivos ARM64 e não inclui assinatura de código.

As dependências são guardadas em `.offline-build/<platform>`, incluindo uma cache privada do Pub, a cache do Gradle para Android e cópias das bibliotecas nativas do SQLite transferidas com os respetivos hashes. Após uma compilação de raiz, os ficheiros transferidos do SQLite são restaurados e os resultados da compilação são gerados novamente. Utilize `--cache-dir /path/to/cache` em ambos os comandos para alterar a localização da cache.

Entre as etapas, mantenha a cache, a cópia de trabalho, `tools/.dart_tool` e as dependências do utilitário na mesma máquina. Os componentes do Flutter e dos SDK nativos e as caches das ferramentas permanecem nos locais de instalação. As compilações para plataformas Apple também precisam das dependências previamente preparadas do CocoaPods ou dos pacotes Swift. Execute diretamente o script Dart como indicado para impedir que o Dart resolva automaticamente as dependências do utilitário na etapa offline.

A compilação offline utiliza `--offline --enforce-lockfile` do Pub e o modo offline do Gradle.
Se algum dos elementos preparados estiver em falta ou tiver sido alterado, a compilação falha. Para detetar pedidos de rede inesperados dos SDK ou das ferramentas de compilação nativas, desative a rede, mantendo a interface de loopback ativa. A integração contínua aplica esta medida ao Android, ao Linux e à Web. As compilações para Windows e plataformas Apple resolvem as dependências offline com as caches preparadas das ferramentas nativas.

A integração contínua utiliza UTC e a data e hora do commit do Git tanto nas compilações com o utilitário como na criação direta de pacotes. Se não houver um arquivo do SDK nativo, os executores ARM64 do Windows e do Linux usam a etiqueta Git especificada para o Flutter. Os restantes usam o arquivo do SDK estável. A criação de pacotes MSIX reutiliza as dependências preparadas para a compilação do Windows.
As compilações de lançamento podem terminar mesmo que haja outra execução em fila de espera.

## Compilações reproduzíveis

Para comparações independentes, utilize uma data e hora fixas para o código-fonte e artefactos sem assinatura:

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` compara duas compilações de lançamento feitas de raiz e offline e os respetivos arquivos portáteis.
Os relatórios são guardados em `.offline-build/<platform>/reproducibility/`. Se houver diferenças, a verificação falha. Por predefinição, `SOURCE_DATE_EPOCH` (ou `--source-date-epoch`) usa a data e hora do commit do Git. Defina este valor explicitamente para arquivos de código-fonte sem histórico do Git.

Os arquivos ZIP e tar.gz de lançamento usam entradas ordenadas e datas e horas fixas e preservam as permissões e ligações simbólicas. O Android aceita `--unsigned` sem chave de assinatura. No macOS também é possível desativar a assinatura. A assinatura, os instaladores, os pacotes das lojas e os binários originais do SQLite requerem validação separada. Uma comparação bem-sucedida abrange apenas as duas compilações nessa máquina e nessa cópia de trabalho.

## Carregamento offline da aplicação Web

Após cada compilação Web, o utilitário gera um service worker gerido pela aplicação. Este guarda em cache os motores de renderização locais e os recursos da aplicação, incluindo os ficheiros Wasm do SQLite.
Se compilar manualmente para a Web com o Flutter, gere-o antes da publicação:

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Nas versões Web de desenvolvimento, comece por copiar `app/web_nightly/` sobre `app/web/` e passe `--dart-define=flavor=nightly` como argumento. O Docker e o fluxo de publicação Web fazem isto automaticamente. O carregamento offline fica disponível após uma visita online bem-sucedida num navegador que suporte service workers por HTTPS ou em localhost.
