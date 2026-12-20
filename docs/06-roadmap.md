# 06 — Roadmap

Marcos menores primeiro. Cada marco termina **jogável** (ou documentadamente não-jogável, se for puramente técnico). Números de data não existem aqui — o ritmo é o de vocês.

## M0 — Fundação ✅ (este commit)

- [x] Estrutura do repo, docs, `project.godot` configurado
- [x] Stack definida: Godot 4.8 + GDScript, 1920×1080, tiles 256×256 (decisão revisada: era 640×360 / tiles 32×32)

## M1 — Protótipo cinza (o marco mais importante)

Objetivo: correr, pular, dashar e **parrar** num graybox. Sem arte final, sem música.

- [x] Autoloads: `GameManager`, `AudioManager`, `SceneLoader`
- [x] Cena `player.tscn` com state machine (Idle/Run/Jump/Fall/Dash)
- [ ] Hitbox/hurtbox + `take_damage()` únicos e reutilizáveis (hurtbox do player e hitbox de contato do dummy prontas; falta a hitbox de ataque do player)
- [x] Input Map configurado (controles em `02-gameplay.md`)
- [x] Inimigo dummy: parado, toma dano, morre (IA/ataque no M2)
- [ ] **Parry funcional**: janela, stagger, punição
- [x] Fase graybox `level_00.tscn` com plataforma e dummy

**Critério de aceite:** dá para passar da fase 0 sem morrer usando parry pelo menos uma vez.

## M2 — Game feel

Objetivo: o protótipo cinza fica *bom* de jogar.

- [ ] Hitstop + flash + shake sutil em acerto/parry
- [ ] Combo de 3 ataques com reposicionamento
- [ ] Coyote time + jump buffer finos
- [ ] SFX placeholders (jsfxr) para tudo que interage
- [ ] Inimigo `Grunt` com telegraph e investida
- [ ] Inimigo `Sentinela` com golpe unblockable marcado em vermelho

**Critério de aceite:** jogar o M2 sem ler doc e sentir vontade de "só mais uma partida".

## M3 — Boss

- [ ] Boss com combo de 4–6 golpes, mixes rápido/carregado
- [ ] Quebra de postura + execução no boss
- [ ] HUD completa: HP do jogador (feito) + barra de postura do boss
- [ ] Música de combate (placeholder ou final)

## M4 — Vertical slice (área 1 completa)

- [ ] Arte final da área 1 (tiles + personagem + 2 inimigos + boss redesenhados)
- [x] UI: menu inicial, seleção de saves, configurações, pausa e game over
- [ ] Área 1 com entrada/saída, checkpoint e lore opcional
- [ ] Build exportável Windows (.exe) para testar fora do editor

## Futuro (sem compromisso)

- Habilidade de mobilidade extra (garra/gancho — inspiração Silk Song)
- Mapa interligado estilo metroidvania
- Mais biomas, mais bosses, mais habilidades
- Publicar build de demonstração (licença do projeto já é MIT)
