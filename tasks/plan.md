# Plano de qualidade — MisterKnight

## Visão geral

Levar o MisterKnight de um protótipo funcional para um vertical slice polido, com prioridade na sensação de controle, legibilidade do combate, fluxo de exploração, apresentação audiovisual e confiabilidade. A referência é a qualidade de leitura e acabamento de um metroidvania de alto nível, sem copiar identidade visual, personagens ou assets de Hollow Knight.

## Diagnóstico inicial

- O projeto abre no Godot 4.8 e passa pela validação headless do editor.
- `res://tests/smoke_test.tscn` executa sem erro visível.
- O repositório já possui uma base relevante de parry, hitstop, shake, combo, inimigos, mapa persistente, menus e assets próprios.
- Há alterações locais pré-existentes em `scenes/player/player.gd`, `scenes/world/room.gd` e `project.godot`; elas devem ser preservadas até serem revisadas em conjunto.
- O teste visual via automação do desktop não identificou uma janela de jogo confiável; o runtime pode estar embutido no editor. A validação visual deve ser feita no viewport embutido ou por uma janela dedicada do jogo, sem enviar comandos para a janela do Codex.

## Decisões de qualidade

- Trabalhar em cortes verticais pequenos e jogáveis; cada corte termina com teste automatizado e teste manual.
- Priorizar primeiro os 30 segundos iniciais e a sala de combate da área 1 antes de expandir o mapa.
- Usar dados e cenas reutilizáveis para salas, inimigos, telegraphs, checkpoints e props.
- Tratar legibilidade como requisito: silhueta, contraste, telegraph, hitstop, som e câmera devem comunicar a mesma ação.
- Não adicionar assets externos sem licença e créditos registrados.

## Tarefas

### Fase 1 — Baseline confiável

- [x] Tarefa 1: estabelecer uma matriz de execução e logs para editor, headless, smoke test e build Windows.
- [ ] Tarefa 2: revisar as alterações locais existentes e eliminar regressões de inicialização, transição de cena e input.
- [x] Tarefa 3: criar um teste de integração do fluxo splash → menu → novo jogo → fase 0, incluindo uma captura/checagem de estado.

### Checkpoint 1

- [x] O projeto abre sem erro no Godot.
- [x] Smoke test passa.
- [x] O fluxo principal é reproduzível em runtime headless; falta o playtest visual dedicado.
- [x] Nenhuma alteração local pré-existente foi sobrescrita sem decisão explícita.

### Fase 2 — Controle e combate premium

- [ ] Tarefa 4: medir e calibrar movimento, pulo, coyote time, jump buffer, dash e transições de animação.
- [ ] Tarefa 5: tornar parry e unblockable visualmente inequívocos, incluindo prioridade de VFX, som, hitstop e feedback de postura.
- [ ] Tarefa 6: revisar hitboxes/hurtboxes, invulnerabilidade, knockback, combo e comportamento em bordas/cantos.

### Checkpoint 2

- [ ] O jogador entende um golpe parreável sem ler documentação.
- [ ] Falha, parry normal e parry perfeito têm respostas distintas.
- [ ] Não há dano duplicado, ataque atravessando alvo ou travamento de estado nos cenários principais.

### Fase 3 — Vertical slice da área 1

- [ ] Tarefa 7: construir uma rota curta de onboarding com leitura espacial, checkpoint, arena, recompensa e saída.
- [ ] Tarefa 8: substituir graybox crítico por composição visual coerente: foreground, midground, background, iluminação, props e sinais de navegação.
- [ ] Tarefa 9: finalizar o pacote mínimo de assets da área 1: jogador, inimigo comum, inimigo de elite, boss, tiles e efeitos essenciais.

### Checkpoint 3

- [ ] A primeira sala ensina movimento sem texto excessivo.
- [ ] A arena mostra claramente entrada, risco, espaço de esquiva e recompensa.
- [ ] O jogador consegue completar a rota sem depender de comportamento acidental.

### Fase 4 — Polimento e entrega

- [ ] Tarefa 10: adicionar telemetria de debug opcional para FPS, estado do jogador, hitboxes e transições.
- [ ] Tarefa 11: rodar testes de regressão, playtest guiado e teste de exportação Windows.
- [ ] Tarefa 12: atualizar documentação, créditos, roadmap e changelog de cada corte.

## Riscos e mitigação

| Risco | Impacto | Mitigação |
|---|---|---|
| Escopo amplo demais | Alto | Trabalhar em uma sala vertical por vez, com checkpoint de aceite |
| Alterações locais conflitantes | Alto | Preservar arquivos modificados e revisar diff antes de editar |
| Runtime embutido não observável pela automação | Médio | Usar headless para regressão e configurar uma janela de jogo dedicada para inspeção visual |
| Assets sem consistência de escala/paleta | Médio | Definir guia de área 1 e validar cada asset dentro do jogo |
| Polimento mascarando bugs de estado | Alto | Corrigir fluxo/input antes de expandir VFX e assets |

## Próximo corte proposto

Começar pela Tarefa 1 e pela revisão das alterações locais, depois implementar uma melhoria vertical de onboarding/combate na fase 0. O aceite do corte será: abrir o jogo, entrar na fase, mover/pular/dashar, parrar um ataque, derrotar o inimigo e retornar ao menu sem erro.
