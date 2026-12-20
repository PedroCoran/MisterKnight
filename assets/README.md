# assets/

Todo asset do jogo mora aqui, organizado por tipo:

```
assets/
├── sprites/    # PNGs de personagem, inimigos, UI, VFX (snake_case)
├── tilesets/   # tiles e tilesets
├── audio/      # .ogg (música) e .wav (SFX)
└── fonts/      # fontes pixel (.ttf/.otf) ou font files do Godot
```

Regras (detalhes em `docs/04-arte-e-audio.md`):

- **Commitar os `.import`** gerados pelo Godot junto com cada asset (a pasta `.godot/` é ignorada).
- Nome de arquivo em `snake_case`, ex.: `assets/sprites/enemies/enemy_grunt_sheet.png`.
- Assets de terceiros só com crédito em `assets/CREDITS.md`.
