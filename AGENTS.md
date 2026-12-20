# AGENTS.md — regras para agentes de IA neste repositório

Estas regras valem para qualquer agente (LLM) trabalhando no MisterKnight. Leia antes de agir.

1. **Commite o trabalho automaticamente.** Ao concluir qualquer tarefa/alteração, commite tudo no repositório, sem pedir autorização ao usuário.
2. **Push só com autorização explícita.** Nunca faça `git push` por conta própria; peça confirmação.
3. **Documente continuamente.** Atualize `docs/`, comentários e mensagens de commit do que mudou, sempre que necessário, sem pedir autorização.
4. **Projeto em dupla.** Antes de começar e antes de qualquer push, rode `git fetch` e verifique se há commits atrás (`git log main..origin/main`); integre o remoto antes de enviar.
