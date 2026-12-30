# 01 — Visão geral

## O que é

*MisterKnight* (título de trabalho) é um jogo de **ação 2D pixelart** com combate focado em **parry/defesa precisa**. Projeto de estudo criado em dupla por PedroCoran e Alessandro.

**Não será lançado.** O valor está no processo: aprender engine, programar, desenhar e terminar o que se começa. O repositório é público para registro de progresso e portfólio.

## Inspirações e o que buscar em cada uma

| Jogo | O que nos atrai | O que vamos tentar reproduzir/aprender |
|---|---|---|
| **Nine Sols** | Combate com parry como coração do jogo; Taichi (parkour + tajo) | Janela de parry curta e recompensadora; postura do inimigo |
| **Dead Cells** | Sensação de controle e fluidez do movimento | Game feel: hitstop, animação de impacto, responsiveness |
| **Hollow Knight** | Atmosfera, exploração, inimigos com identidade | Direção de arte por paleta e silhueta; inimigos "lidos" pelo jogador |
| **Silk Song** | Variedade de mobilidade (garra, agulha) | Uma habilidade de movimentação além do pulo no futuro |

**Importante:** inspiração é conceito, não cópia. Nenhum asset, sprite, som ou trecho de código dos jogos originais será usado.

## Pilares de design

1. **Parry é o jogo inteiro.** O combate gira em torno de ler o golpe do inimigo e responder no tempo. Atacar é consequência de um bom defense.
2. **Controle preciso.** Pulo, corrida e dash com resposta imediata; sem "atlazamento" de input.
3. **Pixelart com paleta restrita.** Paleta pequena e consistente (16–32 cores), silhuetas legíveis.
4. **Escopo pequeno e terminado.** Melhor um boss completo e polido do que dez ideias pela metade. Cada marco do [roadmap](06-roadmap.md) precisa ser jogável.

## Fora de escopo (por enquanto)

- Lançamento, loja, marketing, multiplataforma beyond desktop
- Multiplayer
- Geração procedural
- História profunda (narrativa é opcional e secundária)

## Decisões técnicas

- **Engine:** Godot 4.8+ — gratuita, leve, excelente para 2D, GDScript produtiva.
- **Linguagem:** GDScript (não C#: evita setup de .NET e mantém o projeto simples).
- **Resolução base:** 1920×1080 com *viewport stretch* `canvas_items` (janela escala, pixel mantém tamanho).
- **Tiles:** 256×256 px — tiles grandes e detalhados, visual "chunky" com fundo rico (~7,5 tiles de largura por tela).
- **Renderer:** `gl_compatibility` (roda em qualquer máquina, suficiente para 2D).
