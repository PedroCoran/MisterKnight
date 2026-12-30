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
- Inimigo: `Idle`, `Patrol`, `Chase`, `Windup` (telegraph), `Strike`, `Staggered`, `Dead` (o dummy usa as fases `IDLE/WINDUP/STRIKE/RECOVER/STAGGERED`).

## Hitboxes e dano

- Hitboxes/hurtboxes como **`Area2D`** filhas da entidade, desligadas por padrão (`monitoring = false`), ligadas só durante frames de ataque.
- Camadas de física usadas: **layer 4 = hurtbox do player**, **layer 5 = hitbox de inimigo**, **layer 6 = hurtbox de inimigo**, **layer 7 = hitbox de ataque do player** (corpo/mundo continuam na layer 1).
- Dano via assinatura única: `take_damage(amount: float, source: Node)` — valores fracionários (0.5) são o padrão da vida do jogador (3 HP).
- Parry é checado **antes** do dano: se `attacker` está na janela de parry do defensor e o golpe é parreável → `parried` em vez de `take_damage`.

## Autoloads

| Singleton | Responsabilidade |
|---|---|
| `GameManager` | estado do jogo, saves (3 slots), configurações, progresso da sessão |
| `AudioManager` | tocar SFX, pool de players e buses `Music`/`SFX` |
| `SceneLoader` | transições com fade entre cenas (funciona pausado) |

## Saves e configurações

- Saves em `user://saves/slot_1.json` … `slot_3.json` (JSON legível, versão 1):
  `{ "version": 1, "slot": 1, "level": "res://...", "saved_at": <unix>, "playtime": <segundos> }`
- `GameManager` API: `start_new_game(slot)`, `play_slot(slot)`, `continue_game()`, `save_progress()`, `end_session()`, `delete_slot(slot)`, `slot_summary(slot)`.
- Tempo jogado acumula em `playtime` a cada save; `end_session()` fecha a sessão ao voltar ao menu.
- Configurações em `user://settings.cfg` (ConfigFile): `audio/master|music|sfx` (0–100) e `video/fullscreen|vsync`.
- Binds remapeados em `user://input.cfg` (ConfigFile): eventos por ação; "Restaurar padrões" recarrega do `project.godot`.
- A tela de configurações é dividida em categorias: **Gráficos** (tela cheia, VSync), **Áudio** (volumes) e **Controles** (lista gerada do InputMap).
- Buses `Music` e `SFX` são criados em runtime (`AudioManager.ensure_buses()`), o layout padrão só tem `Master`.
- Música: `AudioManager.play_music()` suporta `fade_in` (entrada suave) e `stop_music()` suporta `fade_out` (saída suave). Há um `MUSIC_COOLDOWN` entre trocas de música para não ficar repetitivo (ignorado com `force=true`).

## Fluxo de telas

```
boot_splash (cena principal)  →  main_menu
main_menu  →  save_select (modo "new" | "load")  →  level_00 (HUD + pause_menu)
main_menu  →  settings_menu
level_00   →  game over (HUD) / pausa (Esc)  →  configurações (overlay), reinício ou main_menu
```

- `GameManager.save_select_mode` decide o modo da tela de saves ("new" ou "load").
- Tema dos menus/HUD: `scripts/ui_theme.gd` (`UiTheme.build()`) — paleta de `docs/04` e fontes de `assets/fonts`.
- Som dos botões: `scripts/ui_sound.gd` (`UiSound.attach(root)` em cada tela) — `litupsubway-ui-close-sfx-513359.mp3` no hover e `ui_click.wav` (round robin) ao clicar, via `AudioManager`.
- Nome da área (zona): `scenes/world/room.gd` exibe o nome centralizado no topo (`_show_area_name`) com animação de entrada e saída por 1.5 s ao entrar numa sala; não reaplica se for a mesma área.
- Fundo dos menus: `scripts/menu_background.gd` (procedural, sem asset externo).

## Testes

- `godot --headless --path . res://tests/smoke_test.tscn` — valida vida/dano do jogador e ida-e-volta de save (sai com código 0 = OK).

## Mapa do mundo

- Fonte de verdade: `data/world_map.json` (extraído do documento de level design `misterknight_mapa_mundo.html`): 8 regiões, 39 salas e 43 conexões, com tipo, posição no mapa e descrições.
- `WorldState` (autoload `autoloads/world_state.gd`) carrega o mapa, guarda a sala atual e as visitadas, e faz `travel(id)` (atualiza o save e troca para a sala).
- `scenes/world/room.tscn` + `room.gd`: sala genérica montada por dados (chão, plataformas, portas conforme as conexões, decoração com as peças do atlas, checkpoint que cura e dummy de chefe). O save guarda a sala atual no campo `room`.
- Ainda não implementado do documento: puzzles, habilidades, NPCs, chefes com mecânicas próprias e a tela de mapa in-game.

## Multiplayer (LAN, 2 jogadores)- `Network` (autoload `autoloads/network_manager.gd`): o host cria a sala ENet (porta 7777, 2 jogadores) e o outro entra por IP. Nicknames ficam em `players` (peer_id → nick), sincronizados pelo host, e o apelido persiste em `settings.cfg`.
- Fluxo: `main_menu` → "Multijogador" → `multiplayer_menu` (apelido, IP, criar/entrar/iniciar). O host inicia a partida e todos trocam para `level_00`.
- Na fase, o host spawna um `Player` por peer via `MultiplayerSpawner` (autoridade = dono do player) e o nome escolhido aparece acima da cabeça (`NameLabel`).
- Cada player é simulado só pelo dono; `MultiplayerSynchronizer` sincroniza posição/anim. O dummy é simulado no host e sincronizado; o dano no player é decidido no host e aplicado no dono por RPC.
- Teste de integração: `tests/net_check.tscn` rodando 2 processos (`-- host` e `-- client`).

## Configurações de projeto já definidas

- Renderer: `gl_compatibility` (em `project.godot`).
- Viewport 1920×1080, stretch `canvas_items` / aspect `keep`.
- Filtro de textura padrão: **Nearest** (pixelart sem borrão).
- Physics: gravidade 3600 px/s² escalada para 1920×1080 (32 fps physics / 60 render é suficiente; game feel refinado pode pedir `_physics_interpolation`).

## O que evitar

- Herança profunda de classes (3 níveis máx.); preferir composição de nodes (componentes `HitboxComponent`, `HealthComponent`).
- Lógica de UI dentro de inimigos.
- `get_node("/root/...")` atravessando a árvore — usar sinais ou grupos.
