---
target: Find screen — top menu and challenge visual review
status: provisional-evidence-limits
platform: Flutter native (iOS/Android)
updated: 2026-10-21
---
# Find — revisão visual e técnica nativa

## Escopo e critérios

O pedido é desenhar o menu superior como um trilho branco integrado com bolha elevada e ombros côncavos animados, conservar oito posições visuais e quatro destinos interativos em Encontrar, manter o menu inferior sem mudanças e revisar as demais telas do desafio.

## Critique visual

As capturas atuais do iPhone 15 Simulator (`docs/visual-evidence/ios-find-general-menu-after.png`) e do emulador Android (`docs/visual-evidence/android-emulator-find-general-menu-current.png`) mostram o menu superior integrado em Encontrar/Geral. A posição da bolha acompanha a aba selecionada, o rótulo fica no trilho inferior e os oito ícones estão preservados. Ambas foram inspecionadas visualmente. A captura Android é 1080 × 2400 px (~411 × 914 dp); a referência-base é 393 × 1057 dp. Os goldens do Flutter em 375/768/1440 dp mostram os outros estados e as telas pós-decisão.

**Pontos fortes**

- A forma única relaciona visualmente ícone selecionado e rótulo sem tocar na navegação inferior.
- Quatro destinos expostos a toque e leitores de tela; slots decorativos excluídos da semântica.
- As capturas iOS/Android e os goldens Flutter 3.47 responsivos mostram alinhamento, espaçamento e conteúdo sem overflow visível nos cenários cobertos.

**Riscos/limites**

- A captura Android atual valida o runtime em um emulador. Não há captura física em aparelho; a captura tem viewport diferente da referência, portanto não demonstra correspondência pixel a pixel da tela inteira.
- A comparação responsiva em tablet/desktop é golden, não aparelho físico.
- VoiceOver/TalkBack não foram exercitados manualmente.
- Os ícones visuais sem rótulo ainda dependem do rótulo da aba selecionada para orientação, conforme a fidelidade aprovada pelo usuário.

## Audit nativo

| Dimensão | Avaliação | Evidência/limite |
|---|---|---|
| Acessibilidade | Boa nos testes | Rótulos, selected, quatro ações e 48 dp verificados; leitores de tela físicos pendentes. |
| Movimento | Verificado | Animação de 220 ms e caminho de redução de movimento têm teste. |
| Adaptividade | Parcialmente verificada | Goldens em 375/768/1440 e captura Android em ~411 × 914 dp; rolagem e layouts responsivos; dispositivos grandes físicos pendentes. |
| Tema | Verificado no fixture | Tema de produção e tokens; conteúdo real depende do servidor. |
| Conformidade nativa | Parcial | Insets aparecem nas capturas iOS/Android; avaliação de leitor de tela e gestos do sistema falta. |

## Cobertura de telas registrada

Goldens responsivos: Encontrar/Geral, Indicadores, Características, Denunciar e bloquear; espera; decisão step2; motivos de conhecer/dispensar; Meu Perfil; autenticação por telefone/código e atualização. O menu superior aparece em Encontrar e Meu Perfil; a barra inferior permaneceu no código sem alterações nesta rodada.

Detector web/overlay marcado N/A por alvo Flutter nativo. `flutter analyze`, os 44 testes e o APK release passaram em Flutter 3.47.0/Dart 3.13.0 no container Linux; o build iOS no simulador ainda usa a build prévia 1.0.0 (5), pois o container Linux não compila para iOS.
