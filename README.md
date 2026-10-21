# Resimilar — desafio Flutter

Aplicativo Android do desafio técnico Resimilar. A implementação cobre entrada por telefone/código, Encontrar e Meu Perfil, com dados e regras dirigidos pelo servidor.

## Requisitos

- Flutter **3.47.7 stable**, Android SDK e Java compatíveis com a configuração Flutter/Gradle.
- Acesso ao servidor de avaliação e uma chave pessoal válida. Nunca grave a chave no código, no Git, em capturas de tela ou em logs.

## Executar

Configure a chave pessoal uma única vez no arquivo local `.env` (já ignorado pelo Git):

```sh
printf 'CANDIDATE_KEY=%s\n' 'sua-chave-pessoal' > .env
```

Para compilar Android com Flutter 3.47.7 no container do projeto, use:

```sh
./tool/build_android.sh debug
./tool/build_android.sh release
```

O script lê `.env` automaticamente, seleciona a tag oficial Flutter 3.47.7 dentro do container e grava o APK release com o nome exigido pelo desafio em `build/release-artifact/resimilar-teste-santos.apk`. O modo `debug` é otimizado para o emulador Android `x86_64` e usa o nome `resimilar-teste-santos-debug.apk`; `release` inclui as arquiteturas padrão do Flutter. Para executar diretamente com Flutter instalado no host:

```sh
flutter pub get
flutter run \
  --dart-define=API_BASE_URL=https://216.238.107.65 \
  --dart-define-from-file=.env \
  --dart-define=STORE_URL=https://play.google.com/store/apps/details?id=com.resimilar.app
```

Para gerar release, use `./tool/build_android.sh release`. Se preferir compilar sem o script:

```sh
flutter build apk --release \
  --dart-define=API_BASE_URL=https://216.238.107.65 \
  --dart-define-from-file=.env \
  --dart-define=STORE_URL=https://play.google.com/store/apps/details?id=com.resimilar.app
cp build/app/outputs/flutter-apk/app-release.apk resimilar-teste-santos.apk
```

O destino da loja é somente um fallback configurável: o desafio não tem ficha pública. Use o destino de teste indicado pelo avaliador. A chave é incluída no binário quando passada como `--dart-define`; distribua o APK apenas pelos canais privados do desafio. Testes unitários e de repositório:

```sh
flutter test
flutter analyze
```

## Escopo entregue

- Entrada OTP com prazos, tentativas e cooldown informados pela API; sessão guardada no armazenamento seguro.
- As sete áreas da navegação inferior; apenas Encontrar e Meu Perfil são funcionais, conforme o brief.
- Encontrar orientado por `GET /me/state`, sugestão e decisão em etapas retomável pelo estado do servidor, denúncia/bloqueio, estados de espera e cache de fotos por identificador.
- Perfil geral em leitura, edição offline de características, fila SQLite persistente consolidada por item e envio em lote, catálogo dinâmico e publicação/lista de pendências.
- Tema e arquivo Dart de tokens gerados a partir dos tokens DTCG do kit. Fontes Figtree e Literata distribuídas sob SIL Open Font License; licenças incluídas em `assets/fonts/`.

## Premissas registradas

1. O nome do pacote Android é `com.resimilar.app` e a versão de API enviada é `1.0.0`, pois o brief não fixa um identificador de pacote.
2. Bloquear pede confirmação antes do envio. A tela de denúncia permite enviar a denúncia e, quando selecionado, bloquear em seguida; se a denúncia falhar, o bloqueio não é enviado.
3. A fila offline usa a última resposta local para o mesmo código de característica. Após uma resposta de lote, aplica as respostas aceitas do servidor e descarta as rejeitadas, mostrando um único aviso, conforme as regras. Em `423 evaluation_pending`, nada foi aplicado: a fila é mantida para uma nova tentativa depois que a avaliação terminar.
4. Sem conectividade, o último perfil sugerido pode ser apresentado do cache; uma decisão continua sujeita à confirmação do servidor e não é simulada localmente.
5. O servidor é a autoridade para sessão, configuração, estado, catálogo, resultados, contagens e compatibilidade; a aplicação não calcula métricas de compatibilidade.
6. As demais cinco áreas inferiores, login social, termos, verificação facial, recuperação por e-mail, vídeo, notificações/push e envio de fotos ficam fora do desafio, como especificado.
7. A faixa superior de Encontrar mantém os oito ícones da referência para fidelidade visual; somente Geral, Indicadores, Características e Denunciar e bloquear são destinos interativos, conforme o escopo funcional da variante.

## Testes e verificações

Os testes cobrem validação de payloads por tipo de endpoint, redução do estado da conta, validação de respostas do perfil e persistência/consolidação da fila com uma chamada de lote. A validação final foi executada com Flutter 3.47.7 / Dart 3.13.5 no container Linux: 49 testes passaram em cada uma das duas execuções, `flutter analyze` não encontrou issues e `dart format --set-exit-if-changed` não alterou os nove arquivos Dart verificados. O build release gerou o APK de aproximadamente 55 MB, instalado e aberto no emulador Android 13 / API 33.

O host macOS 13.7.1 não executa Flutter 3.47 diretamente; o container Linux foi usado para cumprir a versão exigida. As saídas de validação estão em `docs/visual-evidence/flutter-3.47-docker-validation-current.txt`, o relatório do APK final em `docs/visual-evidence/flutter-3.47.7-release-build-final.txt` e a captura do emulador em `docs/visual-evidence/android-emulator-final-release.png`.

## Horas gastas

O primeiro registro do projeto no histórico Git é de **19/10/2026 às 11:37 BRT** (`2be9ec5`). Até **21/10/2026 às 12:12 BRT**, passaram **48 h 35 min de calendário**. Esse intervalo inclui pausas e não representa horas efetivamente trabalhadas.

A estimativa de esforço ativo registrada para o projeto é **20 horas**, conforme informado pelo participante. O Git registra commits, mas não cronometra sessões; por isso, as 48 h 35 min são apenas o período transcorrido desde o primeiro commit, não uma medição de trabalho ativo.

| Etapa | Horas |
|---|---:|
| Análise do projeto e do brief | 2 h |
| Estruturação da arquitetura e planejamento | 2 h |
| Codificação das funcionalidades | 14 h |
| Testes, análise estática e ajustes | 2 h |
| **Total** | **20 h** |

## Ferramentas de IA

- OpenAI Codex: análise do brief e do contrato, planejamento, implementação, documentação e apoio à revisão do código.
- Skills ECC `sdd-layout-ecc`, `dart-flutter-patterns` e `flutter-dart-code-review`: fluxo orientado por especificação, arquitetura e práticas Flutter.
- Impeccable: contexto e critérios de design para orientar a implementação Android com os tokens e telas do kit.

O código e as decisões devem ser revisados e compreendidos pelo participante. Nenhuma IA substitui a validação no aparelho e no servidor de avaliação.

## Kit do desafio

`assets/design-tokens/` contém somente os três arquivos DTCG usados para gerar o tema. O kit completo (brief, OpenAPI, fixtures, regulamento e telas) permanece local e não é versionado. A chave e quaisquer outros segredos pessoais não fazem parte do repositório.
