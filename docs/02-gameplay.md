# 02 — Gameplay

## Core loop

```
Explorar arena/área → encontrar inimigo → ler telegraph → PARRY/desviar
→ punir (janela de stagger) → loot/progresso → próximo desafio
```

O jogador nunca deve estar "esperando animation acabar"; ele está lendo o inimigo e respondendo.

## Mecânica central: parry

Definição inicial (a ser calibrada no protótipo — números abaixo são ponto de partida, não verdade):

| Parâmetro | Valor inicial | Nota |
|---|---|---|
| Janela de parry | ~150 ms (≈9 frames a 60 fps) | curta; precisa de telegraph claro no inimigo |
| Janela de input | ~100 ms antes do impacto | buffering de input para não punir imprecisão |
| Sucesso do parry | inimigo entra em **stagger** (postura quebrada) | jogador ganha janela livre para atacar/punir |
| Falha do parry | dano normal + knockback leve | sem "hitstop punitivo" exagerado |
| Parry perfeito (últimos ~50 ms) | stagger maior + dano de postura extra | recompensa timing preciso |

Regras de design do parry:

- Todo golpe de inimigo tem **telegraph visual** claro (flash, wind-up, som) — sem exceção.
- Golpes **inalcançáveis por parry** (unblockable) existem, mas são marcados de forma inequívoca (vermelho/brilho) e dão dano reduzido — nunca death instantâneo.
- O próprio jogador **não** tem parry ilimitado: parry tem recuperação curta; spammar não funciona.

### Implementado no protótipo

- **Parry:** janela de 150 ms no início da guarda, recovery total de 400 ms (spam não funciona); parry perfeito = últimos 50 ms. A animação tem 2 partes: guarda (`parry`) e contato (`parry_hit`, com faísca na espada + recoil), tocada no bloqueio.
- **Sucesso do parry:** anula o dano e deixa o atacante em **stagger** (dano recebido dobrado; perfeito dura 1,5×).
- **Ataque do jogador:** animação de 0,35 s; hitbox ativa de 0,08 s a 0,2 s; 1 de dano (2 no stagger).
- **Dummy (inimigo de treino):** telegraph de 450 ms (pisca), golpe de 0,5 HP, strike de 180 ms, recovery + cooldown.
- **Vida:** 3 HP, i-frames de 0,7 s, regeneração lenta (ver "Vida e dano").

## Movimento

- Corrida, pulo (com coyote time ~100 ms e jump buffer ~100 ms), **dash** com i-frames curtos.
- Pulo em 3 fases: impulso (`jump`), queda (`fall`) e pouso (`land`, 0,12 s) antes de voltar ao idle.
- **Sem pulo duplo:** depois de pular, um novo pulo no ar é bloqueado (o coyote time só vale ao sair de uma borda, nunca depois de já ter pulado).
- Gravidade pesada (3800 px/s² no `project.godot`) para pulo curto e queda rápida.
- Sem wall jump / garra / dupla no MVP — candidatos a habilidade futura (inspiração Silk Song).

## Vida e dano (HP do jogador)

- **Barra = 3 HP.** Cada golpe/contato de inimigo tira **0.5 HP** (6 acertos matam).
- Depois de levar dano: **i-frames de 0,7 s** (pisca), knockback curto e stun de 0,25 s.
- **Regeneração:** após 4 s sem levar dano, a vida perdida volta a 0,25 HP/s. Enquanto há vida faltando, a barra pinta o trecho em recuperação com o sprite dourado (`hp_bar_regen`); o trecho perdido normal usa o vazio.
- Morte → tela de game over com "Tentar de novo" (reinicia a fase) ou "Menu principal".
- O dummy de treino machuca por contato (1 acerto por segundo). A barra e o HUD vivem em `scenes/ui/hud.tscn`.

## Combate do jogador

- **Ataque leve:** combo de até 3 golpes, cada um reposiciona levemente o jogador (sensation de peso).
- **Punição de stagger:** atacar inimigo staggered causa dano multiplicado.
- Ao fim do ataque, o idle toca uma vez a sequência de guardar a espada (`idle_sheath`); o idle normal mantém a espada equipada. Andando/correndo as animações são `walk`/`run` (sem espada), alternadas pela velocidade.
- **Cura:** sem cura mágica no MVP; se houver, estilo "saco de cura" com uso limitado (inspiração HK) — decisão em aberto.

## Inimigos (MVP)

1. **Grunt:** 1–2 golpes com telegraph, anda e investe. Ensina a ler timing.
2. **Sentinela:** golpe carregado (unblockable) + golpe rápido parreável. Ensina a distinguir.
3. **Boss (M2/M3):** combo de 4–6 golpes com mixes de rápido/carregado; parry completo quebra postura e abre execução.

## Controles

| Ação | Teclado/Mouse | Gamepad |
|---|---|---|
| Mover | A / D ou ← / → | analógico esquerdo |
| Pular | Space | A (cross) |
| Atacar | Mouse esquerdo | X (square) |
| Defender (parry) | Mouse direito | B (circle) |
| Dash | Shift | RB |
| Interagir | E | Y (triangle) |
| Pausa | Esc | Start |

> Todos os controles acima podem ser remapeados em **Configurações → Controles** (qualquer tecla do teclado ou botão do mouse). Os binds ficam em `user://input.cfg`; "Restaurar padrões" volta ao padrão do `project.godot`.

## Métricas de "está bom?"

- Protótipo em cinza (graybox) é **divertido só de andar e pular** antes de ter arte.
- Parry bem-sucedido deve dar feedback imediato: hitstop (~60–100 ms), flash, som seco, shake sutil.
- Jogador deve conseguir derrotar o Grunt sem saber ler este documento.
