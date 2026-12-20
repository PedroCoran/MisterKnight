# 03 — Arquitetura (Godot 4 + GDScript)

## Princípios

1. **Cena compõe cena.** Entidades (player, inimigo, projétil, VFX) são cenas reutilizáveis instanciadas pelas fases.
2. **Sinal para cima, chamada para baixo.** Inimigo emite `died`, `parried`, `staggered`; quem instanciou escuta. Evitar referências globais entre entidades.
3. **Dados fora do código.** Stats de inimigo/arma em `Resource` customizadas (`.tres`) ou dicionários — facilita balancear sem tocar em lógica.
4. **Estado explícito.** Player e inimigos usam máquina de estados (não um monte de `if is_attacking`).

## Estrutura de pastas

```
scenes/        # .tscn
  player/      # player.tscn, estados como filhos ou scripts separados
  enemies/     # uma cena por inimigo + scenes/effects compartilhados
  levels/      # graybox e fases finais (level_01.tscn...)
  ui/          # HUD, menus, pausa
  vfx/         # partículas, flashes, hitbox visuals
scripts/       # .gd compartilhado (classes, utils, state machines)
autoloads/     # singletons: game_manager, audio_manager, scene_loader
assets/        # sprites/, tilesets/, audio/, fonts/ (+ .import commitados)
```

Regra prática: **script nasce junto com a cena**; só vai para `scripts/` quando for usado por 2+ cenas.

## Convenções de nomenclatura

| Coisa | Convenção | Exemplo |
|---|---|---|
| Arquivos e pastas | `snake_case` | `enemy_grunt.tscn` |
| Nodes na cena | `snake_case` ou `PascalCase` (escolher um e manter; sugerido: nós = PascalCase como o editor gera) | `Player`, `HitboxComponent` |
| Scripts / classes GDScript | `PascalCase` na classe (`class_name`), arquivo snake_case | `class_name EnemyGrunt` |
| Sinais | `passado` ou `infinitivo` — sugerido: passado (`died`, `parried`) | `parried(attacker)` |
| Constantes | `UPPER_SNAKE_CASE` | `PARRY_WINDOW_MS` |
| Funções/variáveis | `snake_case` | `take_damage()` |

## Máquina de estados

Implementação leve e própria (sem addon):

- `scripts/state_machine.gd` — nó pai com `states: Dictionary` e `change_state(to)`.
- `scripts/state.gd` — classe base com `enter()`, `exit()`, `physics_update(delta)`.
- Player: `Idle`, `Run`, `Jump`, `Fall`, `Dash`, `Attack`, `Parry`, `Hurt`, `Dead`.
- Inimigo: `Idle`, `Patrol`, `Chase`, `Windup` (telegraph), `Strike`, `Staggered`, `Dead`.

## Hitboxes e dano

- Hitboxes/hurtboxes como **`Area2D`** filhas da entidade, desligadas por padrão (`monitoring = false`), ligadas só durante frames de ataque.
- Dano via assinatura única: `take_damage(amount: int, source: Node2D)` — todo inimigo e o player respeitam isso.
- Parry é checado **antes** do dano: se `attacker` está na janela de parry do defensor e o golpe é parreável → `parried` em vez de `take_damage`.

## Autoloads (a criar no M1)

| Singleton | Responsabilidade |
|---|---|
| `GameManager` | estado do jogo (cena atual, HP persistente, save futuro) |
| `AudioManager` | tocar SFX/música, pools de players |
| `SceneLoader` | transições com fade |

## Configurações de projeto já definidas

- Renderer: `gl_compatibility` (em `project.godot`).
- Viewport 1920×1080, stretch `canvas_items` / aspect `keep`.
- Filtro de textura padrão: **Nearest** (pixelart sem borrão).
- Physics: manter padrão (32 fps physics / 60 render é suficiente; game feel de ação refinada pode pedir `_physics_interpolation` se necessário).

## O que evitar

- Herança profunda de classes (3 níveis máx.); preferir composição de nodes (componentes `HitboxComponent`, `HealthComponent`).
- Lógica de UI dentro de inimigos.
- `get_node("/root/...")` atravessando a árvore — usar sinais ou grupos.
