# Auditoria visual inicial

Data: 2026-10-20  
Escopo: superfícies implementadas do desafio Flutter; transições permanecem fora de escopo.

## Base comparada

- Referências: PNGs 2x de `challenge_kit/telas/` e instruções em `challenge_kit/telas/LEIA-ME.md`.
- App: goldens em `test/goldens/` e captura Android existente `android-emulator-characteristics.png`.
- A primeira comparação lado a lado normalizou as referências para a largura de 375 px dos goldens de telefone. Ela serviu para localizar composição, mas não prova equivalência pixel a pixel: alguns goldens usam um tema de teste incompleto e a captura Android tem viewport de tablet.
- Critério para a rodada final: renderizar estados equivalentes em dimensões coincidentes com a referência correspondente e nos tamanhos 375, 768 e 1440; validar também em emulador Android.

## Diferenças e critérios de aceite

| Área | Diferença observada | Critério verificável | Dependência ou dúvida |
|---|---|---|---|
| Tema do teste | A captura de widgets não deriva do `ThemeData` completo de produção; parte dos goldens não é evidência fiel do app instalado | Os screenshots de regressão usam exatamente o tema de produção e os mesmos tokens/fontes | N/A |
| Entrada | Composição/forma dos campos na comparação varia com o tema usado pelo harness | Prefixo e telefone na mesma linha; data em linha própria; campos preenchidos, contornados, com raio e rótulos conforme o kit | Copy do fluxo de desafio prevalece sobre o mock |
| Código | A cópia, valor e prazo do código diferem do PNG, como exigem as regras | Seis caixas iguais e alinhadas; botões, temporizador e retorno ao telefone não cortam nem deslocam o conteúdo em vazio/parcial/completo | O servidor define comprimento, validade e reenvio |
| Encontrar / Geral | Quando `photos` está vazio, o app omite a área que o mock reserva ao carrossel; o restante não pode ser comparado sem estado de mídia equivalente | Nome e selo; carrossel/placeholder apenas conforme dados disponíveis; profissão, indicadores, bio e distância na ordem de referência | URLs, legendas e dados são do servidor; não criar conteúdo substituto |
| Encontrar / Geral — ações | Captura Android posterior revelou que os rótulos das duas ações quebravam em 2 linhas no viewport 393 dp | “Não é para mim” e “Quero Te Conhecer” ficam em uma linha em 393 dp; cada alvo tem pelo menos 48 dp de altura; botão outlined usa conteúdo navy | Adicionado ao critério após a primeira captura física mostrar a quebra, antes da correção |
| Encontrar / Indicadores | Hierarquia geral existe, mas não há golden em dimensão coincidente com o PNG | Cabeçalho, tabela de três colunas, divisores, cartões e nota preservam alinhamento/ordem do mock; `null` permanece “—” | Categorias e valores variam pelo servidor |
| Encontrar / Características | O catálogo/estado do golden tem três itens e respostas diferentes dos exemplos do mock | Cada item tem título, selo condicional, linhas de valor e aceite; só divergência usa destaque; labels não quebram indevidamente; escala configurada não corta | Número, conteúdo e estados dos itens vêm do catálogo/servidor |
| Encontrar / Denunciar | A forma do formulário aparece com densidade diferente no golden; o mock é um estado com motivo escolhido e bloqueio marcado | Ordem do formulário e estados de rádio, bloqueio e ações correspondem à referência; campos e ações respeitam alvos de 48 dp, rolagem e IME | Motivos e limites vêm do catálogo/config |
| Meu Perfil / Geral | O fixture não contém fotos; screenshot atual não permite comparar a área de mídia do mock | Dados em modo somente leitura; status, fotos quando fornecidas, profissão, bio, publicar e sair na ordem do kit | Não há imagem fornecida para substituir foto ausente |
| Meu Perfil / Características | O golden tem um item sem respostas enquanto o mock mostra lista maior e respondida | Estado de seleção fiel aos dados; cards, chips e controles alinhados; expansão sem overflow | Catálogo/respostas são dinâmicos |
| Espera, decisão e atualização | Nem todos os estados estão cobertos por comparação visual própria | Cada estado previsto pelo brief usa peças/tokens do kit e cabe no viewport com safe areas | Datas, contagens e estados são dinâmicos; composições sem PNG devem ser tratadas como aproximações coerentes |
| Sistema visual | Há valores de apresentação literais fora de tokens e capturas finais ainda não foram feitas em dispositivos/tamanhos iguais às referências | Cores, tipos, espaços e raios usam tokens; desvio final máximo de 1 dp em bordas/alinhamentos e 2 dp em caixas, após normalizar escala e viewport | Diferença de conteúdo/dados não é erro visual |

## Critique e audit Impeccable (Android)

- Critique: identidade e moldura do kit estão presentes; a maior oportunidade é comparar com um harness que reproduza o tema real e usar estados equivalentes de mídia/seleção. Campos, ausência de mídia e densidade dos cartões são as áreas com maior impacto visual.
- Audit inicial: arquitetura usa tokens e reduz movimento; a evidência atual não fecha a comparação de temas, estados ou viewport. A rodada final deve verificar TalkBack/semântica, alvo mínimo 48 dp, escala configurada, safe areas, IME e ausência de overflow.
- O binário Impeccable deste runtime não reconhece os comandos `critique` e `audit`; a avaliação foi feita manualmente pelas referências nativas da skill. Não há resultado de detector CLI a alegar.

