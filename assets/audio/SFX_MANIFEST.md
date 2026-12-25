# Manifesto de SFX — MisterKnight

Todos os SFX usam o **padrão round robin** implementado em `autoloads/audio_manager.gd`.
Cada tipo de som pode ter várias variantes (`_01.wav`, `_02.wav`, `_03.wav`…).
O `AudioManager` avança o índice a cada chamada, evitando o efeito "metralhadora".

Coloque os arquivos em: `assets/audio/sfx/`
Padrão de nome: `<tipo>_NN.wav` (ex.: `player_parry_01.wav`)

## SFX do jogador

| Tipo | Variantes | Uso |
|------|-----------|-----|
| `player_jump` | 3 | Pulo (coyote, jump buffer) |
| `player_dash` | 3 | Dash |
| `player_attack_swing` | 3 | Início do golpe de espada |
| `player_attack_hit` | 3 | Acerto do golpe no inimigo |
| `player_hurt` | 3 | Jogador toma dano |
| `player_parry` | 4 | Parry bem-sucedido (normal) |
| `player_parry_perfect` | 4 | Parry perfeito (últimos 50 ms) |
| `player_death` | 2 | Morte do jogador |

## SFX de inimigos

| Tipo | Variantes | Uso |
|------|-----------|-----|
| `enemy_telegraph` | 3 | Início do wind-up (telegraph) de ataque |
| `enemy_strike` | 3 | Golpe do inimigo conecta |
| `enemy_parried` | 3 | Inimigo foi parryado (stagger) |
| `enemy_death` | 3 | Morte do inimigo |

## SFX de UI

| Tipo | Variantes | Uso |
|------|-----------|-----|
| `ui_hover` | 1 | Hover em botões (já existe) |
| `ui_click` | 2 | Clique em botões |
| `ui_confirm` | 2 | Confirmação de seleção |
| `ui_back` | 1 | Voltar / fechar menu |

## Música

| Faixa | Uso |
|-------|-----|
| `music_menu` | Menu principal |
| `music_combat` | Combate / exploração (loop) |
| `music_boss` | Chefes (loop) |
| `music_eclipse` | Santuário do Eclipse / final |

## Notas

- Os arquivos `.import` devem ser commitados junto com os `.wav` (regra do repo, docs/04).
- Se um tipo não tiver variantes encontradas, o `AudioManager` emite um `push_warning` e não toca nada (jogo não quebra).
- Para forçar uma variante específica: `AudioManager.play_sfx("parry", force=2)`.
- Para aleatório (ignora round robin): `AudioManager.play_sfx_random("parry")`.
