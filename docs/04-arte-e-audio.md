# 04 — Arte e áudio

## Direção de arte

- **Estilo:** pixelart 2D, câmera lateral, paleta escura com pontos de contraste quente (influência Nine Sols/HK).
- **Resolução base:** 1920×1080 (definida no `project.godot`). Sprites de personagem: 96×144 a 144×192 px. Tiles: 256×256 px — cada tile é como um quadradinho de fundo detalhado; detalhe mora DENTRO do tile, não na quantidade de tiles.
- **Paleta:** restrita, 16–32 cores por cena. Sugestão inicial de base (ajustar testando):

| Cor | Uso |
|---|---|
| `#1a1c2c` | fundo/contornos |
| `#333c57` | sombra média |
| `#566c86` | intermediário |
| `#94b0c2` | luz/frio |
| `#f4f4f4` | brilho máximo |
| `#ffcd75` | destaque quente (parry, lâmina, UI) |
| `#b13e53` | dano/inimigos perigosos |
| `#38b764` | vida/sucesso |

- **Silhueta primeiro:** todo inimigo precisa ser reconhecível só pela silhueta preta.
- **Telegraph tem cor:** golpes parreáveis = amarelo/branco; unblockable = vermelho. Regra fixa do jogo.

## Ferramentas

| Tarefa | Ferramenta | Nota |
|---|---|---|
| Sprites/tiles | **LibreSprite** (fork livre do Aseprite) ou Aseprite se alguém tiver | já instalado na máquina |
| Mapa de tiles | tilemap do próprio Godot | `TileMapLayer` |
| Animação | frame a frame no editor de sprites + `AnimatedSprite2D`/`AnimationPlayer` | simples e suficiente |
| Áudio SFX | **sfxr / jsfxr** (grátis, web) ou Chipol | efeitos retro |
| Música | **Furnace/Deflemask** (chiptune) ou faixas CC0 do OpenGameArt/Kenney | placeholder no MVP |

## Pipeline de asset (regra do repo)

1. Nome do arquivo em `snake_case` dentro da pasta certa: `assets/sprites/player/player_idle.png`.
2. **Sempre commitar os `.import`** junto com o asset (o Godot regenera a pasta `.godot/`, que é ignorada — sem os `.import`, outro clone quebra).
3. Sprites com fundo transparente; não achatar camadas antes de exportar PNG.
4. Um arquivo por sprite sheet com nome descritivo (`enemy_grunt_sheet.png`), recortada no Godot via `AtlasTexture`/region.
5. Testar em jogo (F5) antes de commitar — pixel art "no papel" mente.

## Áudio no jogo

- Todo golpe/parry tem som; parry tem som **mais alto e mais agudo** que acerto normal (feedback auditivo imediato).
- `AudioManager` (autoload) centraliza SFX com pool de `AudioStreamPlayer` para não cortar som antigo.
- Música: 1 track de menu + 1 track de combate no MVP; loop sem emenda.

## Fontes

- `assets/fonts/silkscreen_bold.ttf` — **títulos marcantes** (Silkscreen Bold).
- `assets/fonts/pixelify_sans.ttf` — **diálogos/opções** (Pixelify Sans).
- Ambas com cobertura A-Z, a-z, 0-9 e acentos, licença SIL OFL 1.1 (arquivos de licença em `assets/fonts/`, créditos em `assets/CREDITS.md`).
- No código: `UiTheme.TITLE_FONT` / `UiTheme.BODY_FONT`; labels de título usam `theme_type_variation = "TitleLabel"`.

## Assets atuais de UI

- `assets/sprites/player/` — animações do cavaleiro em frames 256×256 (`idle`, `idle_sheath`, `walk`, `run`, `jump`, `fall`, `land`, `dash`, `hurt`, `dead`, `attack`, `parry`, `parry_hit`), strips horizontais e `player_frames.tres` (SpriteFrames usado no `player.tscn`). Âncora fixa (pés em y=232): sem tremida entre frames. `idle`/`attack` vêm de `knight_idle_attack_sheet.png`, `walk`/`run` de `knight_walk_run_sheet.png` (sem espada), `jump`/`fall`/`land` de `knight_jump_sheet.png`, `parry`/`parry_hit` de `knight_parry_sheet.png` (faísca no contato) e a 5ª pose de `idle_sheath` de `knight_idle_pose.png`; `dash`/`hurt`/`dead` reaproveitam poses dessas sheets.
- `assets/sprites/backgrounds/` — `gothic_ruins_full_moon.png` (fundo do mapa com parallax sutil, `scripts/parallax_background.gd`) e `main_menu_background.png` (fundo da tela inicial).
- `assets/sprites/npcs/` — `merchant_with_stall.png`, `merchant_without_stall.png` (comerciante, uso futuro).
- `assets/sprites/items/` — `healing_potion.png` (poção de cura, uso futuro).
- `assets/tilesets/` — `platform.png` (tile de 256×256 usado como chão na fase 0).

- `assets/sprites/ui/hp_bar_full.png`, `hp_bar_empty.png`, `hp_bar_regen.png` — barra de HP (922×126, desenhada a 50% no HUD). O HUD monta a barra por recorte: vazio atrás, cheio clipado pela vida e dourado de regeneração no trecho em recuperação (`scenes/ui/hud.gd`).
- Fundo dos menus é **procedural** (`scripts/menu_background.gd`): céu, lua, castelo em silhueta, névoa e brasas na paleta do projeto — sem asset externo.

## Assets gratuitos permitidos (placeholder)

- [Kenney](https://kenney.nl/assets), [OpenGameArt](https://opengameart.org), [Ansimuz](https://ansimuz.com/) — usar só como placeholder até a arte da dupla existir. Se algo de fora entrar de forma definitiva, creditar em `assets/CREDITS.md`.
