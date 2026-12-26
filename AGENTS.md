# AGENTS.md — regras para agentes de IA neste repositório

Estas regras valem para qualquer agente (LLM) trabalhando no MisterKnight. Leia antes de agir.

1. **Commite o trabalho automaticamente.** Ao concluir qualquer tarefa/alteração, commite tudo no repositório, sem pedir autorização ao usuário.
2. **Push permitido sem autorização explícita** (exceção à regra global). Ver a seção **Push** no fim deste arquivo.
3. **Documente continuamente.** Atualize `docs/`, comentários e mensagens de commit do que mudou, sempre que necessário, sem pedir autorização.
4. **Projeto em dupla.** Antes de começar e antes de qualquer push, rode `git fetch` e verifique se há commits atrás (`git log main..origin/main`); integre o remoto antes de enviar.

## Push (exceção à regra global)

Neste projeto, **pode dar `git push` sem autorização explícita** — o usuário autorizou em 26/12/2026.
Vale para o remote `origin` (github.com/PedroCoran/MisterKnight.git).

Continuam valendo, mesmo aqui:
- Nunca `git push --force` / force-push sem instrução explícita.
- Nunca `git rm`, `filter-repo` ou reescrita de histórico sem instrução explícita.
- Nunca commitar credenciais/segredos; arquivos `.gitignore`ados ficam de fora
  (ex.: `export_presets.cfg` e `.godot/` são gitignored neste repo).
- Ao usar `git add`, preferir paths específicos; antes de `git add -A`, checar `git status`
  para não commitar artefatos/lixo da máquina sem querer.
