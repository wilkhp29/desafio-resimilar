# Resimilar — desafio Flutter

Aplicativo Android do desafio técnico Resimilar. A implementação cobre entrada por telefone/código, Encontrar e Meu Perfil, com dados e regras dirigidos pelo servidor.

## Requisitos

- Flutter **3.47 stable** (correção mais recente da série), Android SDK e Java compatíveis com a configuração Flutter/Gradle.
- Acesso ao servidor de avaliação e uma chave pessoal válida. Nunca grave a chave no código, no Git, em capturas de tela ou em logs.

## Executar

Na raiz do repositório, configure a chave no ambiente e execute:

```sh
export CANDIDATE_KEY='sua-chave-pessoal'
flutter pub get
flutter run \
  --dart-define=API_BASE_URL=https://216.238.107.65 \
  --dart-define=CANDIDATE_KEY="$CANDIDATE_KEY" \
  --dart-define=STORE_URL=https://play.google.com/store/apps/details?id=com.resimilar.app
```

Para compilar o APK release:

```sh
flutter build apk --release \
  --dart-define=API_BASE_URL=https://216.238.107.65 \
  --dart-define=CANDIDATE_KEY="$CANDIDATE_KEY" \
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

## Testes e verificações

Os testes cobrem validação de payloads por tipo de endpoint, redução do estado da conta, validação de respostas do perfil e persistência/consolidação da fila com uma chamada de lote. A versão do Flutter disponível neste ambiente pode diferir da versão exigida; use os resultados mais recentes registrados no histórico do projeto e valide a compilação final em Flutter 3.47 stable.

Neste ambiente macOS 13, o SDK Flutter 3.47.0 instalado não inicia porque requer macOS 14. O APK `resimilar-teste-santos.apk` foi gerado com Flutter 3.35.7 para teste local e ainda precisa ser recompilado em Flutter 3.47 stable antes da entrega oficial.

## Horas gastas

Horas cronometradas informadas pelo participante: **10 horas** no total.

| Etapa | Horas |
|---|---:|
| Análise do projeto e do brief | 2 h |
| Estruturação da arquitetura e planejamento | 2 h |
| Codificação das funcionalidades | 4 h |
| Testes, análise estática e ajustes | 2 h |
| **Total** | **10 h** |

## Ferramentas de IA

- OpenAI Codex: análise do brief e do contrato, planejamento, implementação, documentação e apoio à revisão do código.
- Skills ECC `sdd-layout-ecc`, `dart-flutter-patterns` e `flutter-dart-code-review`: fluxo orientado por especificação, arquitetura e práticas Flutter.
- Impeccable: contexto e critérios de design para orientar a implementação Android com os tokens e telas do kit.

O código e as decisões devem ser revisados e compreendidos pelo participante. Nenhuma IA substitui a validação no aparelho e no servidor de avaliação.

## Kit do desafio

`assets/design-tokens/` contém somente os três arquivos DTCG usados para gerar o tema. O kit completo (brief, OpenAPI, fixtures, regulamento e telas) permanece local e não é versionado. A chave e quaisquer outros segredos pessoais não fazem parte do repositório.
