# Project Game2D — título de trabalho: *MisterKnight*

Jogo de ação 2D pixelart com foco em **combate com parry**, inspirado em Nine Sols, Dead Cells, Hollow Knight e Hollow Knight: Silksong.

> **Status:** projeto de estudo, em desenvolvimento inicial. **Não será lançado comercialmente** — o objetivo é aprender criando, feito em dupla. O repositório é público para registro e portfólio.

## Stack técnica

| Item | Escolha | Observação |
|---|---|---|
| Engine | [Godot](https://godotengine.org/) **4.8+** | renderer `gl_compatibility` (leve, ideal para 2D) |
| Linguagem | **GDScript** | nativa da Godot, rápida de iterar |
| Arte | pixelart 2D | resolução base **640×360**, tiles 32×32 |
| Versionamento | Git + GitHub | repositório oficial: `PedroCoran/Project_Game2d` |

## Como rodar

1. Instale o [Godot 4.8 stable](https://godotengine.org/download) (versão padrão, sem mono/C#).
2. Clone o repositório:
   ```bash
   git clone https://github.com/PedroCoran/Project_Game2d.git
   ```
3. Abra o Godot → **Import** → selecione o arquivo `project.godot`.
4. Aperte **F5** para rodar (a cena principal será definida no Marco 1 do roadmap).

## Estrutura do repositório

```
├── project.godot        # configuração do projeto Godot
├── icon.svg             # ícone do projeto
├── docs/                # documentação do projeto (comece por aqui)
│   ├── 01-visao-geral.md
│   ├── 02-gameplay.md
│   ├── 03-arquitetura.md
│   ├── 04-arte-e-audio.md
│   ├── 05-fluxo-de-trabalho.md
│   └── 06-roadmap.md
├── scenes/              # cenas (.tscn) por categoria
│   ├── player/
│   ├── enemies/
│   ├── levels/
│   ├── ui/
│   └── vfx/
├── scripts/             # GDScript compartilhado (.gd)
├── autoloads/           # singletons (GameManager, AudioManager...)
└── assets/              # sprites, tiles, áudio, fontes
    ├── sprites/
    ├── tilesets/
    ├── audio/
    └── fonts/
```

## Documentação

Toda a visão do projeto está em [`docs/`](docs/):

- [Visão geral](docs/01-visao-geral.md) — conceito, pilares e inspirações
- [Gameplay](docs/02-gameplay.md) — mecânicas centrais, parry e controles
- [Arquitetura](docs/03-arquitetura.md) — convenções de cenas, scripts e código
- [Arte e áudio](docs/04-arte-e-audio.md) — pipeline de pixelart e som
- [Fluxo de trabalho](docs/05-fluxo-de-trabalho.md) — git, branches e divisão da dupla
- [Roadmap](docs/06-roadmap.md) — marcos do protótipo ao vertical slice

## Equipe

- **[PedroCoran](https://github.com/PedroCoran)**
- **[AlessandroCoranFilho123](https://github.com/AlessandroCoranFilho123)**

## Licença

A definir. Por enquanto: projeto pessoal de estudo, sem intenção de lançamento.
