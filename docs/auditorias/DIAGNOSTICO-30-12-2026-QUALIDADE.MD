# Diagnóstico de qualidade — 30/12/2026

## Escopo

Primeira auditoria para orientar a evolução do MisterKnight em direção a um vertical slice polido, com foco em level design, assets, bugs e testes em tempo real.

## Evidências

- Godot `4.8.stable` foi localizado e o projeto `MisterKnight` abriu no gerenciador/editor.
- `godot --headless --path . --editor --quit` concluiu sem erro.
- `res://tests/smoke_test.tscn` concluiu sem erro visível.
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
