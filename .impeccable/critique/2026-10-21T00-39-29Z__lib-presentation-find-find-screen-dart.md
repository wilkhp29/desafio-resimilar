---
target: Find screen pixel-perfect refinement
total_score: 30
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 0
target_identity: "file:/Users/williamsantos/workroot/desafio-resimilar/lib/presentation/find/find_screen.dart"
target_fingerprint: "sha256:49acaee33616bb43f28c8c17750e7dad5a041f49635c75410afca40eec859f28"
target_path: /Users/williamsantos/workroot/desafio-resimilar/lib/presentation/find/find_screen.dart
timestamp: 2026-10-21T00-39-29Z
slug: lib-presentation-find-find-screen-dart
---
# Find — avaliação visual e de usabilidade

## Veredito de especificidade

A tela é reconhecível como a experiência Resimilar: o mock orienta a distribuição do menu, o perfil, os indicadores e as decisões; a paleta e a tipografia vêm dos tokens do projeto. A composição está próxima da referência observada em 786×2114, com a legenda da bio terminando a primeira linha em “virou”. A checagem de detector e overlay de navegador não se aplica por se tratar de Flutter nativo.

## Heurísticas de Nielsen

| # | Heurística | Nota | Observação |
|---|---|---:|---|
| 1 | Visibilidade do estado | 3/4 | Aba selecionada, paginação de fotos e status da avaliação são visíveis. |
| 2 | Correspondência com o mundo real | 4/4 | Rótulos e dados usam linguagem simples em português e correspondem à tarefa de avaliar um perfil. |
| 3 | Controle e liberdade | 3/4 | Navegação é direta; as decisões de perfil são definitivas pelo contrato do produto. |
| 4 | Consistência e padrões | 4/4 | Ícones, cores, superfícies e estados mantêm uma linguagem visual coerente com o mock. |
| 5 | Prevenção de erros | 3/4 | As duas decisões têm rótulos claros; uma delas é irreversível segundo o contrato do app. |
| 6 | Reconhecimento em vez de memorização | 3/4 | O destino atual aparece com rótulo, mas as demais entradas de navegação usam ícones sem texto visível. |
| 7 | Flexibilidade e eficiência | 2/4 | A experiência trabalha com um perfil por vez e não oferece atalhos de teclado. |
| 8 | Estética e minimalismo | 4/4 | Perfil, indicadores e ações têm uma hierarquia visual clara. |
| 9 | Recuperação de erros | 2/4 | O fluxo oferece recarga em estados de erro; a tela depende de respostas do servidor para dados e ações. |
| 10 | Ajuda e documentação | 2/4 | A interface explica parte do fluxo por sua composição, sem ajuda contextual na própria tela. |
| **Total** | | **30/40 — Bom** | |

## Impressão geral

A composição sustenta a decisão sobre o perfil sem competir com o conteúdo. A correspondência do menu e da moldura é forte. O ajuste de responsividade mantém os dois rótulos dentro dos botões em telas estreitas e deixa a legenda com a mesma quebra de linha do mock na viewport de referência.

## O que funciona

- A geometria do menu superior, cabeçalho, área de imagem, legenda, indicadores e ações acompanha o mock.
- Os quatro destinos ativos do menu superior e os itens do menu inferior têm semântica; áreas de toque medem 48 dp.
- A cor branca sobre o botão rosa tem contraste calculado de 5,05:1, acima do mínimo AA para texto normal.

## Questões prioritárias

1. **[P2] Navegação iconográfica exige reconhecimento prévio.** Os oito ícones do topo e sete do menu inferior não exibem legenda permanente; isso aumenta o esforço de quem está usando o app pela primeira vez. O estado ativo do topo tem texto e os controles interativos têm rótulos para leitores de tela. Manter a composição conforme o mock aprovado; qualquer mudança visual de navegação exige nova decisão de produto.
2. **[P2] Cobertura de acessibilidade nativa incompleta.** Os alvos e rótulos semânticos foram revisados no código e os estados de escala foram exercitados no emulador; TalkBack e iOS em aparelho físico não foram testados. A validação restante depende de dispositivos/leitores de tela disponíveis.
3. **[P3] Navegação Android com identidade customizada.** A faixa inferior rosa é uma escolha visual explícita do mock, embora não siga a aparência padrão de uma NavigationBar Material. Preservar por contrato; verificar em aparelho Android se recortes, gestos e barras de sistema continuam naturais.

## Alertas por persona

- **Jordan, primeira visita:** os ícones sem rótulo visual podem ser difíceis de descobrir; o destino atual tem rótulo e os itens de tela leitores de tela recebem labels.
- **Sam, acessibilidade:** controles têm semântica e alvos de 48 dp; TalkBack não foi exercitado. A escala 1,3× foi testada em emulador e faz o nome quebrar em duas linhas, levando o conteúdo abaixo da dobra com rolagem.
- **Casey, uso móvel:** ações permanecem junto ao rodapé do cartão e a bio cabe sem corte no telefone estreito; conteúdo secundário segue acessível pela rolagem.

## Carga cognitiva

Moderada. A sequência do cartão organiza perfil, indicadores e decisão. Há oito posições visuais no menu Find e sete no menu inferior, embora quatro do menu superior sejam intencionalmente inertes; essa quantidade pode exigir reconhecimento prévio, mas corresponde ao requisito aprovado.

## Jornada emocional

O cartão apresenta contexto e compatibilidade antes da decisão, reduzindo a necessidade de navegar para outra tela. A escolha final permanece visível e a disposição dos dois resultados deixa claro que são caminhos diferentes.

## Observações menores e limitações

- Capturas Android reais verificadas em 375×812, 768×1024 e 1440×900; a tela de referência foi capturada em 786×2114 no emulador.
- A escala de fonte 1,3× foi conferida em telefone no emulador. O nome quebra em duas linhas e o conteúdo subsequente fica acessível por rolagem.
- As barras de status, navegação e dock do Android nas telas largas são elementos do emulador/sistema, não do mock iOS.
- Detector de navegador e overlay: não aplicável em superfície Flutter nativa. Auditoria de hardware iOS e TalkBack: não executada.

## Perguntas para a próxima iteração

A referência atual e os critérios aprovados não deixam decisão pendente. Se uma próxima revisão de produto ampliar o escopo, avaliar se os itens decorativos do menu superior devem receber destinos reais ou continuar apenas representacionais.
