# 07 — Design do mapa do mundo (MisterKnight)

## Visão geral

O mapa é **gigantesco, interligado e feito à mão**: 12 zonas, 82 salas e 96 conexões.
Cada sala tem um layout único, tipo de encontro, dificuldade e descrição de design.
Não há geração procedural: cada sala foi posicionada propositalmente no mapa.

Fonte de verdade: `data/world_map.json` (gerado por `tools/generate_world_map.py`).

## Zonas (12)

| # | Zona | Cor | Tema | Dificuldade |
|---|------|-----|------|-------------|
| 1 | Refúgio | `#d9c18b` | Início, lanterna, vigias | 0–2 |
| 2 | Bosque dos Sinos | `#9cc6a8` | Floresta, sinos de vento, tutorial | 1–6 |
| 3 | Minas de Vidro | `#b0c0d0` | Cristais, lâminas penduradas | 2–7 |
| 4 | Forja Soterrada | `#d5ad79` | Fornos, engrenagens, metal derramado | 3–7 |
| 5 | Cidadela Afogada | `#91c3dc` | Ruínas submersas, comportas, maré | 3–7 |
| 6 | Arquivo das Máscaras | `#c0a9df` | Biblioteca de sombras, máscaras | 3–8 |
| 7 | Observatório Partido | `#b7b8ec` | Estrelas, pêndulos, planetário | 4–8 |
| 8 | Santuário do Eclipse | `#d99c91` | Final, véu rasgado | 5–10 |
| 9 | Catedral dos Espelhos | `#e8a8d4` | Reflexão, simetria, ilusões | 4–8 |
| 10 | Jardim das Espiras | `#a8d4a8` | Jardim vertical, flores de pedra | 1–8 |
| 11 | Necrópole dos Relógios | `#d4c8a8` | Engrenagens, tempo parado | 4–9 |
| 12 | Abismo dos Sussurros | `#6e6e8e` | Vazio, sussurros, abismo | 5–9 |

## Tipos de sala

| Tipo | O que tem | Layout |
|------|-----------|--------|
| `checkpoint` | Altar que cura + salva | `checkpoint` |
| `room` | Combate / exploração / plataforma | varia por `kind` |
| `puzzle` | Mecânica de ambiente (comportas, espelhos, relógios) | `puzzle` |
| `secret` | Sala escondida, recompensa opcional | `secret` |
| `boss` | Arena de chefe | `boss` |
| `gate` | Portão final (trancado até derrotar todos os chefes) | `gate` |

## Layouts de fase (feito à mão)

Cada layout define a geometria da sala (chão + plataformas):

- **checkpoint**: chão largo + duas plataformas elevadas ao redor do altar.
- **platforming**: escadaria de plataformas subindo para a direita.
- **traversal**: plataformas suspensas longas (travessia aérea).
- **traversal_risk**: plataformas pequenas e distantes (risco de queda).
- **combat**: duas plataformas baixas para manobras de combate.
- **combat_env**: plataformas em níveis diferentes com perigo ambiental.
- **water**: plataformas sobre a água (nível mais alto).
- **stealth**: plataformas baixas cobertas por decoração alta (escondites).
- **puzzle**: plataformas dispostas em sequência/simetria.
- **secret**: plataforma central com segredo no topo.
- **boss**: arena larga com duas plataformas laterais baixas.
- **gate**: plataforma ao redor do portal central.

## Conexões (rotas)

Cada aresta tem um `kind`:

- `open`: livre para passar.
- `locked`: trancada. Só abre após derrotar o chefe da zona anterior (ver `WorldState.is_connection_locked`).
- `secret`: rota escondida para sala secreta.
- `secondary`: rota alternativa entre zonas.

## Chefes (11)

Cada chefe está em uma sala `boss` e controla o desbloqueio da próxima zona:

| Chefe | Sala | Zona | Desbloqueia |
|-------|------|------|-------------|
| guardian_bell | F-B1 | Bosque dos Sinos | Minas de Vidro |
| quartz_executioner | M-B1 | Minas de Vidro | Forja Soterrada |
| master_crucible | A-B1 | Forja Soterrada | Cidadela Afogada |
| tide_lady | C-03 | Cidadela Afogada | Arquivo das Máscaras |
| mask_judge | R-B1 | Arquivo das Máscaras | Observatório Partido |
| regent_eclipse | O-B1 | Observatório Partido | Santuário do Eclipse |
| mirror_ego | K-B1 | Catedral dos Espelhos | Jardim das Espiras |
| spire_guardian | J-B1 | Jardim das Espiras | Necrópole dos Relógios |
| eternal_clockmaker | N-B1 | Necrópole dos Relógios | Abismo dos Sussurros |
| void_whisper | V-B1 | Abismo dos Sussurros | (área extra) |
| veil_final | E-02 | Santuário do Eclipse | Confronto final |

O portão final (`E-01`) só abre quando **todos os chefes principais** (exceto o final) são derrotados: `WorldState.all_main_bosses_defeated()`.

## Tela de mapa in-game

A tecla **E** (ou Interagir) abre o mapa durante o gameplay. O mapa mostra:

- Todas as 82 salas com cores por zona.
- Salas visitadas (brilhantes) vs não visitadas (escuras).
- Sala atual destacada em amarelo.
- Chefes marcados com ⚔, checkpoints com ⚑.
- Rotas abertas (azul), trancadas (vermelho), secretas (verde), secundárias (roxo).
- Tooltip com nome, zona e descrição de cada sala.
- Clique numa sala visitada para centralizar a câmera do mapa.

## Round robin de áudio

Todo SFX de combate usa **round robin** (`AudioManager.play_sfx(tipo)`). Cada tipo tem várias variantes (`_01.wav`, `_02.wav`…). O índice avança a cada chamada, evitando repetição idêntica em sequência (golpes rápidos, passos, parries). Veja `assets/audio/SFX_MANIFEST.md`.

## Como o mapa é construído

1. `tools/generate_world_map.py` gera `data/world_map.json` (seed fixa `0x4D4B4E47` → mapa sempre igual).
2. `WorldState` carrega o JSON, guarda salas, conexões, zonas, chefes derrotados e checkpoints.
3. `scenes/world/room.tscn` + `room.gd` constrói cada sala a partir dos dados: fundo por zona, geometria por layout, decoração por zona, portas pelas conexões, encontros por tipo.
4. `scenes/ui/world_map.tscn` + `world_map.gd` render o mapa interativo.

## Expansão futura

Para adicionar uma zona: edite `tools/generate_world_map.py`, adicione as salas e arestas, rode o script para regenerar `data/world_map.json`. O `WorldState` e as cenas de sala já suportam novos campos automaticamente.
