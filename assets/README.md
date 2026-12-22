# assets/

Todo asset do jogo mora aqui, organizado por tipo:

```
assets/
├── sprites/
│   ├── player/        # cavaleiro: frames 256x256, strips e SpriteFrames
│   ├── npcs/          # comerciante (com/sem barraca) etc.
│   ├── items/         # poção de cura etc.
│   ├── ui/            # HUD (barra de HP), grabber do slider
│   ├── backgrounds/   # fundos (menu inicial, ruínas com lua)
│   ├── environment/
│   │   └── ruins/     # atlas gótico + peças recortadas (pieces_manifest.json)
│   └── temp/          # entrada temporária: sprites novos caem aqui antes de processar
├── tilesets/          # tiles de 256x256 (chão/plataforma)
├── audio/             # .ogg (música) e .wav (SFX)
└── fonts/             # fontes pixel (.ttf) + arquivos de licença
```

Regras (detalhes em `docs/04-arte-e-audio.md`):

- **Nome de arquivo em inglês + `snake_case`**, ex.: `assets/sprites/player/idle.png`, `assets/sprites/npcs/merchant_with_stall.png`.
- **Commitar os `.import`** gerados pelo Godot junto com cada asset (a pasta `.godot/` é ignorada).
- Sprites com fundo transparente; um arquivo por sheet com nome descritivo.
- Assets de terceiros só com crédito em `assets/CREDITS.md`.
