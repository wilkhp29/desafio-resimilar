# Auditoria visual após ajustes

Data: 2026-10-20  
Escopo: superfícies do desafio Flutter; animações permanecem como estavam.

## Evidência

- `flutter test --update-goldens`: PASS (35 testes, incluindo screenshots, tab states e redução de movimento).
- `flutter analyze`: PASS (sem issues).
- `git diff --check`: PASS.
- Goldens usam `AppTheme.light` de produção em 375 px (phone), 768 px (tablet) e 1440 px (desktop), além de 393 × 1213 px para Características.
- Capturas Android atuais em `android-emulator-find-general-after.png` e `android-emulator-find-characteristics-after.png`: viewport 786 × 1704 px (393 × 852 dp), app de preview com fixture local/fictícia, sem chamada ao backend.
- `compare-characteristics-android.png` compara a mesma largura e estado: referência kit recortada ao viewport de 852 dp e captura do emulador ao lado. O recorte da referência é indicado; sua barra inferior aparece mais abaixo porque o artboard de design é 1213 dp de altura.
- `compare-decision-buttons-android.png` compara a zona dos botões de decisão nas referências e na captura atual; ambos os rótulos cabem em uma linha.
- Captura de build debug mostra a faixa DEBUG; é artefato do modo de execução, não parte do layout final de release.

## Ajustes comprovados

- Tema de captura deriva do tema completo de produção, evitando falsos desvios anteriores em cores, tipografia, campos e botões.
- Encontrar e Meu Perfil preservam a área de mídia quando a pessoa não tem fotos, usando placeholder tokenizado.
- Cabeçalho de Características usa `text-title-md` para caber em uma linha no viewport 393 dp, como na referência; rótulos de comparação usam token semibold.
- Em divergências, cartão conserva título e valores primeiro e aviso ao final; aviso usa ícone de alerta, fundo de atenção e texto forte do kit.
- Botões de decisão em Encontrar/Geral usam rótulo semibold em uma linha, foreground navy no botão outlined e alvos mínimos de 48 dp; o teste verifica linha e altura.
- Denunciar e bloquear remove cartão envolvente extra; bloqueio usa checkbox circular. Chips do perfil usam formato pílula.
- Moldura de estados não inclui cartão adicional. Placeholder de logotipo usa token tipográfico.
- Nenhuma curva ou duração de transição foi modificada.

## Critique e audit Impeccable (Android)

- Critique: a hierarquia do conteúdo estava demasiado grande no título de Características, a ordem do aviso quebrava a leitura do cartão e os rótulos dos botões quebravam linha/foreground. As capturas confirmam as correções; início do conteúdo, cartões, alerta e ações seguem mais de perto o kit.
- Audit: goldens cobrem 375/768/1440 px; testes verificam seleção, redução de movimento, semântica e alvos de toque; captura atual verifica safe areas Android sem teclado e sem corte horizontal visível. O conteúdo do app permanece rolável, como no kit longo.
- A CLI Impeccable deste runtime não reconhece comandos `critique` e `audit`; avaliação manual feita com guias nativos da skill, sem alegar execução automatizada.

## Limites restantes

- Conteúdo, quantidade de itens/categorias, fotos, motivos e estados vêm do servidor. Capturas de emulador usam fixture local e não validam payloads reais.
- A captura física é Android em debug; status/navigation bars e rasterização mudam por plataforma. Não há captura iOS atual nesta rodada.
- As telas de 768 e 1440 px são Flutter test-renderer goldens, não dispositivos físicos.
- A barra superior do desafio usa quatro abas, conforme a regra da variante, enquanto algumas imagens do produto completo mostram oito; essa diferença é intencional.
- Não declarar fidelidade perfect-pixel universal: há conteúdo dinâmico e diferença de sistema operacional/viewport.
