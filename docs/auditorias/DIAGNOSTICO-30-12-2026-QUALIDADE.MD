# Diagnóstico de qualidade — 30/12/2026

## Escopo

Primeira auditoria para orientar a evolução do MisterKnight em direção a um vertical slice polido, com foco em level design, assets, bugs e testes em tempo real.

## Evidências

- Godot `4.8.stable` foi localizado e o projeto `MisterKnight` abriu no gerenciador/editor.
- `godot --headless --path . --editor --quit` concluiu sem erro.
- `res://tests/smoke_test.tscn` concluiu sem erro visível; o teste usa um diretório de saves temporário e não toca nos slots do jogador.
- A base documentada já inclui parry, hitstop, shake, combo, coyote time, jump buffer, Grunt, Sentinela, boss, HUD, saves e mapa persistente.
- Existem mudanças locais não criadas nesta auditoria em `scenes/player/player.gd`, `scenes/world/room.gd` e `project.godot`. Elas foram preservadas.

## Observação de automação

O Godot parece usar execução embutida no editor. A automação visual não encontrou uma janela de runtime estável e, em uma captura posterior, a janela observada não era o jogo. Por segurança, nenhuma interação adicional foi enviada àquela janela. A próxima sessão deve escolher explicitamente o viewport/janela do runtime antes de usar input; headless continua sendo a regressão automatizada confiável.

## Prioridades

1. Baseline reprodutível do fluxo principal.
2. Revisão das alterações locais e bugs de estado/input.
3. Vertical slice curto da área 1 com onboarding, combate e recompensa.
4. Só depois expandir assets, salas e conteúdo de mapa.

## Próximo aceite

Abrir → menu → novo jogo → fase 0 → movimento → parry → derrota do inimigo → retorno ao menu, sem erro e com feedback visual/auditivo legível.

## Baseline automatizado adicionado

- `tests/integration_flow.tscn` valida splash → menu → Novo Jogo → seleção de slot → sala jogável.
- `tools/run_quality_baseline.ps1` executa editor headless, smoke test e fluxo de integração, salvando logs em uma pasta temporária.
- A integração não escreve em `user://`; a persistência continua coberta isoladamente pelo smoke test, também isolado por override de diretório.

## Resultado do baseline — 30/12/2026

- Editor headless: passou.
- Smoke test: passou (`SMOKE TEST: OK`).
- Integração de cenas: passou (`INTEGRATION FLOW: OK`).
- Logs: `C:\Users\Alessandro\AppData\Local\Temp\misterknight-quality-20261230-161327`.
- O shutdown de áudio foi corrigido no `AudioManager`; o smoke verbose agora encerra sem instâncias `ObjectDB` nem recursos em uso.
- O runner de integração mantém seu harness fora da cena atual e aguarda `SceneLoader.transition_finished`, evitando falso positivo e expondo transições descartadas por `_busy`.
- O smoke de combate agora diferencia parry perfeito e normal, validando stagger do inimigo e recovery do jogador.
- Foi corrigido o bug visual em que o player crescia ao atacar: os frames `650x900` da animação de ataque agora são normalizados para a escala dos frames `256x256`, com regressão cobrindo entrada e saída do ataque.
