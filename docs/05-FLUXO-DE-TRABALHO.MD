# 05 — Fluxo de trabalho

## Divisão sugerida (ajustar conforme vocês quiserem)

| Área | Responsável | Observação |
|---|---|---|
| Código (GDScript) | a combinar | par, whoever estiver mais afim |
| Sprites/arte | a combinar | paleta definida em `04-arte-e-audio.md` |
| Revisão cruzada | os dois | ninguém commita feature grande sem o outro ter visto |

Regra de ouro: **main sempre jogável**. Se quebrou, conserta antes de qualquer outra coisa.

## Git

- **Branch principal:** `main` (protegida por hábito: sem force-push, sem reescrever histórico).
- **Features:** branches curtas `feat/nome-curto` (ex.: `feat/parry-window`, `feat/enemy-grunt`). Duram dias, não semanas.
- **Commits:** pequenos e message no formato:

```
tipo: resumo curto

tipo: feat | fix | docs | art | audio | chore | refactor
```

Exemplos:
```
feat: janela de parry de 150ms com buffering de input
art: sprite sheet do grunt (idle + wind-up)
fix: coyote time punindo dash no ar
docs: roadmap do marco 2
```

- **Issues no GitHub:** usar para backlog e bugs (marcos do roadmap já estão em `06-roadmap.md`; abrir issue ao transformar marco em tarefa).
- **Pull request** mesmo em dupla: abre, o outro revisa (mesmo que só rode o jogo), mergeia. Aprendizado + histórico limpo.

## Setup do ambiente

1. Godot 4.8+ instalado ([download](https://godotengine.org/download)).
2. `git clone` + abrir `project.godot`.
3. Nada mais: sem plugins obrigatórios no MVP.

## Rodar e testar

- Cena principal: `scenes/ui/boot_splash.tscn` (splash → menu principal). F5 roda o jogo inteiro.
- Teste automatizado (headless): `godot --headless --path . res://tests/smoke_test.tscn` (código de saída 0 = tudo passou).
- Smoke test de cena: `godot --headless --path . res://scenes/levels/level_00.tscn --quit-after 180` (sem erros no stderr = cena carrega e processa).

## Rotina de trabalho sugerida

- Sessão curta e frequente > maratone de fim de semana.
- Fim de sessão: commitar o que funciona, mesmo incompleto (branch `wip/` se não quiser mexer na main).
- Testar no jogo toda hora: F5 é o botão de verdade.
- Anything que não estiver no repo (anotações no papel, referências de arte) vira issue ou entra em `docs/` — o repo é a fonte única.
