# Guia de Level Design — MisterKnight

Documento de trabalho para criação de salas com qualidade. Parte 1: métricas e
princípios. Parte 2: armadilhas específicas do projeto. Parte 3: o sistema
crafted (como funciona e como criar salas novas). Specs da fatia atual em
`01-fatia-duas-trilhas.md`; preview visual em `preview.html`.

---

## 1. Métricas do jogo (números medidos, não chutados)

Tudo validado no motor (gravidade 4800, `JUMP_VELOCITY -1430`, pulo de altura
variável ao soltar o botão):

| Métrica | Valor | Observação |
|---|---|---|
| Tela/sala | 1920×1080 | sala = 1 tela; câmera trava no centro |
| Tile base | 256 px | grade de referência do desenho |
| Piso | y = 1008 | `FLOOR_Y` |
| Jogador | ~72×90 px | corpo de colisão |
| Velocidade no chão | 900 px/s | dash: 1320 px/s por 0.15 s (~198 px de impulso) |
| Altura máx. de pulo | ~200 px | seguração completa; soltar corta o pulo pela metade |
| Tempo de ar (pulo completo) | ~0.57 s | ida e volta no mesmo nível |
| Alcançe horizontal máx. | ~500 px | correndo + pulo segurado |

**Regras de derivação (use ao posicionar plataformas):**

- Degrau vertical confortável: **≤ 160 px**. Máximo absoluto: **200 px** (nunca
  acima — vira parede).
- Vale horizontal confortável: **≤ 320 px**. Máximo: **460 px**. Com dash:
  até ~600 px (exige leitura clara do vale, senão vira punição injusta).
- Plataforma de pouso: **≥ 140 px** de largura (o corpo tem 72; abaixo disso o
  pouso vira sorteio).
- Coyote time (0.1 s) + jump buffer (0.1 s) dão folga — mas **não** projetem
  o level contando com elas.
- Moedas NÃO são posicionáveis no level: o jogo só coleta moedas de
  **inimigos mortos** (drop em arco) e **baús**. A recompensa de uma rota
  alternativa vira baú/inimigo extra + props que marcam o caminho (sinos,
  cristais, lâmpadas) — o trajeto continua sendo leitura, não texto.

## 2. Princípios aplicados (o que estudei e como virou decisão)

1. **Readability antes de tudo.** Perigo = vermelho/laranja com silhueta de
   espinhos + texto "PERIGO" (`RoomChallenge`); recompensa = dourado
   (`ffcd75`); cenário dessaturado. Nada de perigo camuflado.
2. **Linguagem de cor por zona (wayfinding sem UI).** Refúgio = areia quente
   `d9c18b`; Bosque = verde `9cc6a8`; Minas = azul-pálido `b0c0d0`. O jogador
   aprende "verde = mata adentro, azul = minas" e isso paga em TODAS as salas
   futuras. Estilos de plataforma reforçam: `root` (musgo/raiz), `crystal`
   (gelo/quartzo), `stone`/`warm` (pedra/lâmpada).
3. **Escolha informada, não acidental.** Sala de bifurcação (HUB-02) precisa
   mostrar as duas saídas de uma vez — landmark central + cores das rotas
   visíveis do spawn.
4. **Introduzir → Desenvolver → Torcer → Testar** (gramática do Mario World /
   Ninja Theory): HUB-01 ensina (ataque/parry/travessia em estações seguras),
   HUB-02 ensaia sem risco, B-06 desenvolve (travessia pura), M-14 torce
   (combate + lâmina + elite opcional).
5. **Pacing tensão → alívio.** Hub sem inimigo entre tutorial e combate;
   combate em ondas escalonadas (inimigos espaçados > raio de aggro, para não
   chegarem todos de uma vez).
6. **Risco ↔ recompensa correlacionados.** A recompensa (baú, inimigo que
   derruba moedas) fica sempre um pouco fora da rota segura — na plataforma
   que o elite guarda, no alto da escalada. Rota direta = pouco; rota
   difícil = mais. (Moedas não são colocadas no level: vêm de abates/baús.)
7. **Landmarks/âncoras.** Cada sala tem UM marco visível do spawn: fonte com
   lâmpada eterna (HUB-02), grande sino 1.4× (B-06), escada de cristais
   (M-14). Marco responde "onde estou / para que subo".
8. **Linha de visão em combate.** Na galeria (M-14) o jogador vê os grunts
   antes do contato; pilares de quartzo quebram visão e dão cobertura (arena
   com geometria, não um tubo vazio).
9. **Rota de fuga.** Zona de combate tem saída lateral/vertical que não
   atravessa o perigo obrigatório — em M-14 as saídas ficam à direita e o
   combate é opcional (quem quer loot assume o risco).
10. **Telas são "quadros".** Sala única = composição: fundo (parallax/tint),
    plano médio (geometria/jogo), primeiro plano (props com `z_index=-1` nunca
    bloqueiam leitura do jogo). Decoração nunca compete com perigo.

## 3. Armadilhas específicas deste projeto (achadas analisando o motor)

1. **Portas empilhadas têm banda de gatilho duplo.** Porta = `Area2D` 90×240;
   o corpo do jogador tem 90 px de altura. Duas portas vizinhas (220 px de
   distância) sobrepõem **20 px** de zona. O gatilho depende de onde estão os
   PÉS: zona `[cy-120, cy+120]` dispara quando os pés estão em
   `(cy-120, cy+210)`. Para cada porta existe uma **janela segura de pés**
   (própria menos as vizinhas). Regra prática:
   - NUNCA pouse plataforma com topo em banda de sobreposição junto da parede;
   - aproximação limpa do `HUB-02` (janelas já calculadas na spec):
     jardim (pés 918–1008 = chão), bosque (pés ~620–728), minas (pés ~400–508),
     escadaria (pés ~350+ pulando de plataforma segura).
   - O preview (`preview.html`, checkbox) desenha essas janelas em verde.
2. **Portas invisíveis** (placas removidas a pedido): navegação = mapa (tecla
   E) + linguagem de cor + arquitetura. Arquitetura precisa "convidar" para a
   porta certa (arco de raízes verde → porta do bosque; brilho de cristal →
   porta das minas).
3. **Plataforma colada na parede = transição acidental.** Mantenha qualquer
   plataforma ≥ 150 px das colunas de porta (x 25–115 esquerda, 1805–1895
   direita) e da coluna da porta do topo (x 695–785).
4. **`difficulty >= 2` no caminho arquetípico troca o inimigo por Sentinela**
   (`_build_enemy_encounter`). Salas crafted controlam o próprio cast
   explicitamente — decisão consciente por sala (ex.: M-14 usa Sentinela como
   elite opcional, documentado na spec).
5. **Props flutuando** quebram a leitura. `RoomProp` usa a base como apoio:
   crystal/lamp/fountain nascem no topo da plataforma/piso; bell usa o ponto
   como suspensão (com cabo de 26 px sugerindo a raiz/teto).
6. **Save/progressão**: moedas contam via `Coin`; props/hazards não persistem
   (ok para tutorial/galeria; baús sim persistem — não misturar).

## 4. Sistema crafted (como funciona)

- **Editor visual**: `design/editor.html` (abra no navegador; arquivo único,
  sem servidor). Paleta de ferramentas (plataforma/parede/lâmina/**parede
  quebradiça**/baú/spawn/inimigos/props — moedas NÃO existem mais como
  elemento), grade com snap 16px, **alças de redimensionamento** no elemento
  selecionado (cantos em plataformas/quebráveis; laterais em lâminas),
  **portas calculadas do mapa real** (82 salas embutidas — zonas exatas de
  colisão + rótulos), janelas seguras de aproximação (bandas verdes), avisos
  de sobreposição porta↔elemento, legenda sempre visível, undo/redo
  (Ctrl+Z/Y), autosave por sala no localStorage (chave v2 — state limpo),
  import/export. Fluxo: desenhar → **Exportar → Copiar JSON → colar no
  chat** (ou baixar .json) → a IA integra em `crafted_rooms.json`.
- **Dados**: `data/crafted_rooms.json` — chave = id da sala do mapa
  (vazio em 28/12: recomeço do zero; salas são criadas no editor).
  - `platforms: [x, y, w, h?, estilo?]` — estilos: `stone` (padrão), `warm`,
    `root`, `crystal`, `wall` (tint na textura de ruína + trim da zona).
  - `breakables: [x, y, w, h, golpes?]` — `BreakableWall`: parede sólida que
    desmorona com golpes do jogador (convenção `take_damage`; hurtbox na
    layer 32 que o `AttackHitbox` do player detecta; golpes padrão 3).
  - `enemies: [id, x, y]` — carrega `scenes/enemies/<id>.tscn` (fallback
    Dummy se não existir). y = pés (1008 no chão).
  - `hazards: [x, y, w?]` — `RoomChallenge` (lâmina vermelha, 0.5 de dano,
    cooldown 0.8 s, parry anula).
  - `props: [tipo, x, y, escala?]` — `bell` | `crystal` | `lamp` | `fountain`.
  - `chests: [x, y, moedas?]` — `Chest` com persistência de "já aberto"
    (via `GameManager.chest_id`); padrão 6 moedas.
  - `spawn: [x, y]` — ponto de spawn do jogador (padrão: SPAWN_POINTS).
  - `objective: texto` — substitui o objetivo do painel (layout arquetípico).
- **Loader**: `WorldState.crafted_rooms` / `WorldState.crafted_room(id)`
  (arquivo ausente/inválido ≠ erro — cai no arquetipo).
- **Integração no `room.gd`**: `_build_geometry` (piso+plataformas craftadas),
  `_build_challenges` (hazards), `_build_encounters` (inimigos+moedas+baús+
  props; altar se checkpoint), `_build_objective_panel` (objetivo) e
  `_spawn_point_for` (spawn). Portas, decoração de zona, estalactites (agora
  com tint da zona), iluminação e câmera seguem automáticos.
- **Teste**: `tests/smoke_test.gd::_test_crafted_rooms` é **data-driven**
  (valida qualquer sala craftada: estáticos, props, hazards, baús, inimigos,
  painel de objetivo); `_test_crafted_extras` valida baús/spawn/parede e
  ainda se a parede quebradiça **desmorona com golpes reais do jogador**
  (sala sintética TEST-99). Sala nova crafted ⇒ o teste a cobre sozinho.

## 5. Checklist por sala nova

- [ ] Todos os saltos dentro das métricas da seção 1 (degrau ≤160, vão ≤320)?
- [ ] Janelas seguras de cada porta respeitassem (sem gatilho duplo/acidental)?
- [ ] Plataforma/nada a <150 px das colunas de porta?
- [ ] Landmark visível do spawn?
- [ ] Linguagem de cor coerente com a zona (props + tint de plataforma)?
- [ ] Recompensa (baú/inimigo com drop) fora da rota segura?
- [ ] Parede quebradiça não bloqueia rota obrigatória sem saída?
- [ ] Inimigos visíveis antes do contato; aggro escalonado?
- [ ] Rota de fuga da zona de combate?
- [ ] Props apoiados em superfície (nada flutuando)?
- [ ] `objective` explica a sala em 1 frase?
- [ ] Preview HTML atualizado + smoke test passando?