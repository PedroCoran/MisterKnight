# Fatia "Duas Trilhas" — spec de level design (HUB-02, B-06, M-14)

> **HISTÓRICO (28/12/2026):** os dados dessas salas foram limpos a pedido
> (recomeço do zero com as salas criadas no editor `design/editor.html`).
> Este documento fica como referência de estilo, composição e as regras de
> portas/janelas — não reflete mais o estado do jogo. Moedas citadas aqui
> não são mais posicionáveis (só drop de inimigos e baús).

Recorte do mapa principal logo depois do tutorial (HUB-01). O fluxo do jogo
fica: **HUB-01** (tutorial: ataque, parry, travessia) → **HUB-02** (a escolha)
→ bifurcação real entre **B-06** (Bosque dos Sinos: travessia calma, dif. 1)
e **M-14** (Minas de Vidro: combate tenso, dif. 3). As trilhas têm "contratos"
diferentes — a escolha do jogador muda a experiência, não só o cenário.

Métricas e princípios: `00-guia-level-design.md`. Preview visual:
`preview.html` (checkbox desenha as janelas seguras das portas).

Convenção: `f` = posição dos pés do jogador (gatilho de porta = corpo de 90 px
sobrepõe a zona 90×240 da porta). Janela de gatilho de uma porta em `cy`:
`f ∈ (cy-120, cy+210)`. "Janela limpa" = janela própria menos as vizinhas da
mesma parede (evita gatilho duplo).

---

## HUB-02 — Pátio das Duas Trilhas (Refúgio, traversal, dif. 2, sem inimigos)

**Intenção:** sala de ESCOLHA. Duas trilhas (bosque/minas) + dois cantos
(jardim/checkpoint, escadaria) comunicados só por cor e matéria — zero texto.
Sopro pós-tutorial: travessia rítmica, sem ameaça.

**Composição (planta):**

| Elemento | Coordenadas | Papel |
|---|---|---|
| Marco central | fonte+lâmpada (700,1006) | âncora visual; visível do spawn (600,1008) |
| Trilha do bosque | raízes (500,880)→(380,780)→(320,680) | rota verde até a porta B-06 |
| Trilha das minas | cristais (620,780)→(500,660)→(380,560)→(300,460) | rota azul até a porta M-14 |
| Escadaria (HUB-05) | pedra zigue-zague (900,880)…(760,440) | rota de pedra até a porta do topo |
| Jardim (HUB-03) | chão + lâmpadas (150,1006)/(1780,1006) | caminho quente até a porta inferior |
| Sinos | (300,600), (470,760) | vida orgânica no quadrante do bosque |
| Cristais | (200,1004), (455,536), (695,756) | brilho frio no quadrante das minas |

**Decisões e fundamentos:**

1. ** bifurcação informada:** do spawn o jogador vê a fonte (centro), as
   raízes verdes (esquerda-baixa), os cristais azuis (esquerda-alta) e a
   escadaria (direita-centro). A escolha é visual, não por menu.
2. **Linguagem de cor:** verde=raízes/bosque, azul=cristal/minas,
   quente=lâmpadas/Refúgio. Isso é o wayfinding principal das salas futuras.
3. **Janelas das portas empilhadas** (3 à esquerda, 20 px de sobreposição):
   - jardim HUB-03 (limpa f 838–1058): acesso pelo CHÃO (f=1008) ✓
   - bosque B-06 (limpa f 618–728): plataforma (320,680), f=680 ✓
   - minas M-14 (limpa f 288–508): plataforma (300,460), f=460 ✓
   - escadaria HUB-05 (topo x695–785): plataforma final (760,440) — f=440 dá
     corpo 350–440 (seguro, zona termina em 300); pulo entra na porta ✓
4. **Métricas:** degraus 100–128 px (folgado); vãos ≤ 120 px; todas as
   plataformas ≥ 140 px.
5. **Risco↔recompensa:** 13 moedas — chão do jardim (2, fácil), rotas altas
   (raízes 3, cristais 4, escadaria 4). Quanto mais alto/longe, mais moedas.
6. **Sem inimigos:** pacing (alívio após o tutorial) + a sala é sobre
   leitura, não sobre combate.

**Objetivo no painel:** "Escolha a trilha: raízes verdes sobem para o bosque;
cristais azuis, para as minas." (+ descrição do mapa: "Dois caminhos se abrem…")

---

## B-06 — Trilha das Raízes (Bosque dos Sinos, platforming, dif. 1, sem inimigos)

**Intenção:** primeira sala do bosque = identidade vertical/orgânica +
confiança no salto. Dificuldade 1: degraus generosos, ritmo constante.

**Composição (planta):** subida em zigue-zague direita→esquerda:

| Passo | Plataforma | Degrau/Vão |
|---|---|---|
| entrada (porta HUB-02 @848) | chão | — |
| 1 | raiz (1600,880,180) | 128 |
| 2 | raiz (1380,780,170) | 100 / vão 45 |
| 3a | raiz (1690,700,150) → **porta B-07** | 80 / vão 150 |
| 3b | raiz (1140,700,170) | 80 / vão 70 |
| 4 | raiz (900,620,170) | 80 / vão ~70 |
| 5 | raiz (660,560,160) | 60 |
| 6 | raiz (480,470,160) | 90 |
| 7 topo | raiz (560,380,160) → **porta B-12 (topo)** | 90 |

**Decisões e fundamentos:**

1. **Sinos = identidade + marcos:** sino grande (1.4×) em (680,270) no topo —
   a escalada inteira é guiada por ele; sinos menores (1000,600), (1450,760),
   (400,520) pontuam o caminho e "denunciam" a zona (Bosque dos Sinos).
2. **Arcos de moedas como gramática de trajetória:** 9 moedas, cada arco
   ~50–70 px acima do destino do salto (ex.: (1600,820) sobre a raiz 1).
3. **Saída alternativa (B-07):** prancha (1690,700) com arco próprio de moedas
   ((1720,780)→(1800,700)) — o jogador escolhe sair alto sem escalar tudo.
   Janela limpa da porta B-07: f 618–728; a prancha dá f=700 ✓.
4. **Porta do topo (B-12):** pulo máximo de (560,380): ápice dos pés ~180 →
   corpo 90–180 atravessa a zona (60–300) na coluna x695–785 ✓. Moeda
   (620,320) sinaliza o pulo.
5. **Retorno (HUB-02) limpo:** janela f 838–1058 = só o chão dispara;
   nenhuma plataforma junto da parede direita nessa altura.
6. **Zero inimigos/zero hazards:** contrato da trilha do bosque nesta altura
   = travessia pura. O perigo do bosque chega depois (B-07+).

---

## M-14 — Galeria de Quartzo (Minas de Vidro, combat, dif. 3, grunts + sentinela)

**Intenção:** primeiro COMBATE real das minas. Galeria horizontal com linha de
visão do spawn até o fundo; combateOPCIONAL mas telegrafado e recompensador.

**Composição (planta):**

- **Piso (arena opcional):** grunt (900) → lâmina PERIGO (1150, 180 de largura)
  → grunt (1350) → pilares de quartzo como cobertura (700 e 1250).
- **Esquerda (loot de elite):** plataforma (350,880)→(250,740) com 3 moedas,
  guardada pelo **sentinela (480)** — a elite sem parry.
- **Direita (escada de cristais = saídas):** pranchas
  (1660,880)→(1700,700)→(1560,580)→(1700,460)→(1580,340)→(1700,260),
  com cristais decorativos e moedas-guia ((1660,820), (1700,640), (1660,400)).

**Decisões e fundamentos:**

1. **4 portas empilhadas na parede direita** (848 HUB-02 / 628 M-15 /
   408 M-19 secondary / 188 M-20) — o pior caso de gatilho duplo do mapa.
   Janelas limpas de pés e suas pranchas:
   | Porta | Janela limpa (f) | Prancha |
   |---|---|---|
   | HUB-02 @848 | 838–1058 | chão ou (1660,880), f=880 |
   | M-15 @628 | 618–728 | (1700,700), f=700 |
   | M-19 @408 | 398–508 | (1700,460), f=460 |
   | M-20 @188 | 68–288 | (1700,260), f=260 |
   As pranchas de "trânsito" (1560,580) e (1580,340) ficam afastadas da parede
   (x ≤ 1650) de propósito: em janelas sobrepostas, PULAR para a direita a
   partir delas poderia disparar duas portas; a escada só atravessa a coluna
   das portas a partir das pranchas limpas.
2. **Escada de ameaça (leitura esquerda→direita):** grunt → lâmina → grunt →
   sentinela. O jogador aprende na ordem: golpear, posicionar, gerenciar dois,
   e por fim "vermelho sem parry = desviar" (dash) — antes das salas futuras
   cheias de sentinela.
3. **Lâmina com isca:** moeda sobre a lâmina (1150,880) = "pule o perigo,
   leve a recompensa". Dano 0.5 + cooldown 0.8 s: punição justa, não mortal.
4. **Combate opcional, risco↔recompensa:** as 4 saídas ficam à direita (a
   escada nunca atravessa a arena); o loot do piso/esquerda cobra os 3
   inimigos + lâmina. Quem quer progredir segue; quem quer ouro luta.
5. **Cobertura e arena:** pilares de quartzo (700/1250, escala 1.5–1.7)
   quebram linha de visão e o grunt erra o caminho — combate com geometria.
6. **Identidade Minas de Vidro:** tudo cristalino (pranchas `crystal`, props
   de quartzo, paleta fria `b0c0d0`); descrição do mapa ("quartzo reflete o
   cavaleiro") vira atmosfera via props brilhantes.
7. **Nota de sistema:** `difficulty ≥ 2` no caminho arquetípico trocaria o
   inimigo por sentinela; a sala crafted define o cast explicitamente
   (2 grunts + 1 sentinela na elite opcional). Regra do usuário atendida
   (sentinela presente em sala dif. ≥ 2) sem estrangular a primeira luta.

**Objetivo no painel:** "O quartzo reflete o cavaleiro: os guardiões da
galeria são opcionais, mas a trilha das moedas cobra caro. A escada de
cristais à direita sobe até as saídas."

---

## Validação da fatia

- `tests/smoke_test.gd::_test_crafted_rooms`: monta HUB-02/B-06/M-14 e confere
  contagens (16/11/11 corpos estáticos; 13/9/9 moedas; 8/4/8 props; 3 inimigos
  + 1 hazard em M-14; painel de objetivo) — **passando**.
- Métricas: maior degrau da fatia = 180 px (M-14, 880→700; limite 200);
  maiores vãos = 150 px (limite 320 confortável). Todos os saltos factíveis.
- Portas: todas as abordagens usam janelas limpas (tabelas acima); preview
  HTML desenha as janelas para conferência visual.
- Pendente de conferência visual com o jogo aberto (o usuário): ler as salas
  no preview + jogar HUB-01 → HUB-02 → trilhas.

## Como criar a próxima sala crafted

1. Abra `design/editor.html`, escolha a sala no dropdown (as portas e zonas
   saem calculadas do mapa real, com janelas seguras e avisos de sobreposição).
2. Desenhe com a paleta (plataformas/parede/lâminas/moedas/baús/spawn/
   inimigos/props) — snap 16px, undo/redo, autosave local.
3. Exporte (Copiar JSON) e cole no chat — a IA integra em
   `data/crafted_rooms.json` e atualiza o smoke test (contagens).
4. Rode o smoke test headless; jogue a sala no jogo.
5. Registre a spec neste padrão (arquivo novo por fatia: `02-...md`).