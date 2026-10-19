# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Stack

Flutter 3.47 stable para Android; escolha definida pelo brief do desafio.

## Users

Participante do desafio Resimilar usando uma das contas de teste no Android; avaliadores executam o APK compilado a partir do repositório privado.

## Product Purpose

Implementar a fatia do Resimilar definida pelo desafio: entrada, Encontrar e Meu Perfil. Sucesso é cumprir o contrato e as regras da variante, apresentar as telas de referência com comportamento correto e permitir avaliação reproduzível.

## Positioning

O produto apresenta uma sugestão por vez e uma conexão por vez; a decisão sobre uma sugestão é definitiva.

## Operating Context

O app depende do servidor de teste, que pode atrasar, falhar, encerrar sessões, expirar URLs de imagem e mudar o catálogo. Características precisam continuar editáveis sem conexão quando o catálogo estiver salvo. A avaliação usa Android real e observa tráfego da API.

## Capabilities and Constraints

- Implementar somente as áreas indicadas pelo brief; as cinco demais entradas inferiores mostram estado de área fora do desafio.
- Regras da Variante prevalecem sobre diferenças nas telas.
- Configurações, estados, dados e valores calculados vêm do servidor; compatibilidade, similaridade e divergências não são calculadas no aparelho.
- Decisão em três gravações separadas e irreversível, com retomada orientada pelo estado do servidor.
- Edição offline persistente, consolidação por item e envio em um lote.
- Repositório privado, histórico completo e tag final `entrega`; não publicar o kit.
- A chave do participante não pode ser incluída em código, logs ou histórico versionado.
- Escala de texto limitada pelo valor de configuração do servidor, sem cortes.

## Brand Commitments

As telas, componentes e tokens fornecidos no kit são a referência visual vinculante. As regras funcionais prevalecem quando uma tela divergir delas. Não inventar marca ou ativos ausentes.

## Evidence on Hand

- `challenge_kit/docs/Brief_Desafio_Flutter.md`
- `challenge_kit/docs/Regras_da_Variante_Flutter.md`
- `challenge_kit/contrato/openapi.yaml`
- `challenge_kit/fixtures/`
- `challenge_kit/tokens/`
- `challenge_kit/telas/`

## Product Principles

- O servidor é a fonte da verdade para estados e dados.
- Decisões definitivas nunca devem reaparecer como reversíveis.
- Edição offline deve preservar as alterações até o servidor responder.
- Cada requisito crítico deve ser explicável e coberto por teste.

## Accessibility & Inclusion

Respeitar a escala de texto configurada, evitar cortes e manter legíveis controles inertes durante bloqueio de edição.
