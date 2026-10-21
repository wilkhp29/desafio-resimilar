# Auditoria visual após ajustes

Data: 2026-10-21
Escopo: telas do desafio Flutter, incluindo abas superiores, conteúdo de Encontrar e Meu Perfil. A navegação inferior foi preservada.

## Critérios e resultado

- O menu superior deve formar um único trilho branco com a bolha selecionada elevada, ombros côncavos e transição horizontal animada.
- Encontrar deve manter oito ícones visuais e somente quatro destinos interativos; Meu Perfil mantém duas abas.
- Nenhum arquivo da navegação inferior (`home_screen.dart`) foi alterado nesta rodada.
- As telas do kit devem permanecer utilizáveis em 375, 768 e 1440 dp, sem overflow, com alvos de toque adequados, semântica de seleção e respeito à redução de movimento.

Resultado: testes automatizados e goldens cobrem os três breakpoints, quatro abas de Encontrar, os três estados pós-decisão e as telas de autenticação/atualização. Capturas reais do simulador iOS e do emulador Android são evidências históricas de Encontrar/Geral; elas não validam a alteração atual de Meu Perfil.

## Evidências

- Registro histórico: Flutter 3.47.0 / Dart 3.13.0 em Docker Linux, execução anterior com 44 testes. Para a revalidação atual, consulte `flutter-3.47-docker-validation-current.txt` abaixo; esse arquivo é a fonte da contagem vigente.
- Os goldens adicionais ficam em `test/goldens/find_step2_*`, `find_meet_reasons_*` e `find_pass_reasons_*`.
- Flutter 3.47.0 em Docker: `flutter analyze`: PASS (sem issues), `dart format --set-exit-if-changed` nos arquivos alterados: PASS. O lockfile resolveu sete dependências transitivas já permitidas pelas constraints existentes.
- `flutter build apk --release`: PASS no mesmo container, APK de 57.7 MB. Copiado para `resimilar-teste-santos.apk`. Saída integral de testes/análise e build está em `flutter-3.47-docker-validation.txt` e `flutter-3.47-docker-apk-build.txt`.
- Captura atual do simulador iOS: `ios-find-general-menu-after.png`, iPhone 15 Simulator, 1179 × 2556 px (393 × 852 pt), build 1.0.0 (5). Mostra Encontrar/Geral autenticado e o menu superior atualizado.
- Captura atual do emulador Android: `android-emulator-find-general-menu-current.png`, 1080 × 2400 px (aprox. 411 × 914 dp, density 420 dpi). Mostra Encontrar/Geral, oito ícones no menu superior e o menu inferior. A captura anterior `android-emulator-find-general-after.png` não representa o menu atualizado.
- Smoke test do APK release final Flutter 3.47.7: `android-emulator-final-release.png`, Android 13 / API 33, 1080 × 2220 px. `adb install -r` retornou `Success`; o pacote `com.resimilar.app` permaneceu ativo após abertura e o logcat não registrou fatal exception desse pacote.
- A referência `challenge_kit/telas/2.2.0.0#1.png` mede 786 × 2114 px (393 × 1057 dp a 2x). A captura Android tem viewport diferente e conteúdo dinâmico; ela confirma implementação no dispositivo, mas não é comparação pixel a pixel direta da tela completa.
- Goldens são renderizações reais do Flutter test renderer usando `AppTheme.light`; não são capturas de dispositivos físicos.

## Revisão Impeccable aplicada

- Contexto nativo Android carregado para o alvo de Find. As referências nativas foram lidas; detector web foi marcado N/A por ser Flutter nativo.
- Critique visual: a silhueta do menu usa um único painter para o trilho e a bolha elevada; ícone ativo e rótulo compartilham posição lógica, e a mudança de aba anima a forma. As capturas iOS e Android atuais confirmam a composição nos dois runtimes.
- Audit de código: os destinos mantêm rótulos e estado selecionado na semântica; alvos interativos têm 48 dp; slots decorativos ficam fora da árvore semântica e não recebem toque. Há teste para animação, redução de movimento e mapeamento dos oito slots aos quatro destinos.
- A revisão por imagem foi feita nos simuladores iOS e Android e nos goldens Flutter. Não foram exercitados TalkBack/VoiceOver. Android e iOS são simuladores, não aparelhos físicos.

## Outras telas revistas

- Encontrar: espera, Geral, Indicadores, Características e Denunciar e bloquear têm goldens existentes em telefone/tablet/desktop; pós-decisão agora inclui passo 2 e os motivos para “conhecer” e “dispensar”.
- Meu Perfil: Geral e Características são cobertos em goldens; o menu superior compartilhado também preserva duas abas.
- Autenticação por telefone, código e atualização obrigatória têm cobertura responsiva nos testes existentes.
- A tela de perfil usa dados fictícios do fixture. Fotos, itens de catálogo, categorias, motivos e datas continuam dependendo dos dados reais do servidor.

## Limites conhecidos

- 768 e 1440 dp são breakpoints do Flutter test renderer; falta inspeção visual em aparelhos/tablets físicos.
- O host executa macOS 13.7.1. Flutter 3.47 foi validado em container Linux; iOS não pode ser compilado no container e a captura do iPhone continua sendo a build de Simulator 1.0.0 (5). As capturas de aparelho são evidência visual, enquanto os goldens Flutter 3.47 são o baseline automatizado atual.
- Dados dinâmicos e diferenças entre sistemas operacionais impedem declarar equivalência universal pixel a pixel.

## Revalidação com ambiente limpo — 2026-10-21

- A rodada foi executada a partir do commit/tag stable oficial `3.47.7` (`abaf9c523780a608bd46686fd5e53740a07077f8`), Flutter 3.47.7, Dart 3.13.5 e engine `deb287481e3ce9468f3434937ced4240a70539ca` (engine hash `d8a2d6c768c334d53e16277f837970ffa1e2de81`). O SDK foi conferido com `flutter --version` depois de remover o `flutter.version.json` herdado da imagem-base.
- O cache Pub da rodada foi criado vazio. A sequência executada foi `flutter clean`, `flutter precache --linux`, `flutter pub get --enforce-lockfile`, `flutter test --update-goldens`, `flutter test --no-pub`, `flutter analyze --no-pub`, `dart format --set-exit-if-changed` nos nove arquivos Dart alterados e `flutter clean` ao final. As duas execuções de teste passaram com 49 testes; análise sem issues; formatter reportou nove arquivos e nenhuma alteração.
- O primeiro `flutter --version` leu metadados de versão em cache herdados da imagem-base e mostrou 3.47.0, apesar do checkout estar no commit oficial 3.47.7. O arquivo gerado foi removido; a versão foi então recalculada pela tag stable local e confirmou Flutter 3.47.7. O log preserva os dois resultados para deixar essa correção auditável.
- Meu Perfil exibe oito posições de ícone na barra superior; somente “Geral” e “Características” são destinos ativos. Goldens atuais foram regenerados para 375×812, 768×1024 e 1440×900 dp. Revisei visualmente os 45 PNGs de golden: telas gerais têm cobertura nos três tamanhos; alguns estados internos de Perfil/Encontrar só têm baseline de telefone, sem equivalentes tablet/desktop.
- `docs/visual-evidence/osv-scan-pubspec-2026-10-21.txt` registra OSV-Scanner no `pubspec.lock`: 78 pacotes encontrados, nenhum problema conhecido retornado. A checagem cobre vulnerabilidades catalogadas no momento da consulta, não garante ausência absoluta.
- `docs/visual-evidence/flutter-3.47-docker-validation-current.txt` contém as saídas da rodada. `flutter clean` removeu `build/`, `.dart_tool/` e arquivos gerados; a checagem final confirmou essas pastas ausentes. `git diff --check` também passou.
- As comparações são reproduzíveis com o mesmo SDK, engine, lockfile, tema, escala de texto e viewport. Não é possível garantir pixels idênticos entre SDKs, renderizadores ou dispositivos diferentes.
