# Barra de ventanas de Omarchy

<!-- BEGIN AGENT-READY MANAGED -->
<!-- Managed by agent-ready-setup: content inside this block is replaced on every sync. Add project instructions outside it. -->
## Rules

Claude Code already loads these rules from `.claude/rules/`; do not read them again. Other agents read and follow each file listed below.

Rules, skills, agents, commands, and hooks published by agent-ready-setup are managed and pinned in `.agents/agent-ready.lock.json`: do not edit them. The next apply overwrites any local edit. To add or change behavior, create a new rule under `.agents/rules/` (listed below as a project rule) or a new skill.

- Read and follow `.agents/rules/browser-before-user-questions.md`.
- Read and follow `.agents/rules/findings-become-checks.md`.
- Read and follow `.agents/rules/language-consistency.md`.
- Read and follow `.agents/rules/speculative-complexity-approval.md`.
- Read and follow `.agents/rules/task-contract.md`.
- Read and follow `.agents/rules/ui-critique.md`.
- Read and follow `.agents/rules/user-actions-first.md`.
- Read and follow `.agents/rules/verify-changes.md`.

## Centralización recursiva de instrucciones

`AGENTS.md` es fuente canónica para instrucciones de agente. Regla aplica a cada `CLAUDE.md` del proyecto, tanto en raíz como en subdirectorios.

Para cada `CLAUDE.md`, usar únicamente `AGENTS.md` hermano ubicado en mismo directorio. Nunca sustituirlo por `AGENTS.md` de raíz, directorio padre u otro nivel.

Cuando usuario solicite agregar, modificar o eliminar contenido de cualquier `CLAUDE.md`:

1. Identificar directorio exacto de `CLAUDE.md` solicitado.
2. Resolver `AGENTS.md` hermano en ese directorio.
3. Aplicar cambio en `AGENTS.md`.
4. No editar directamente `CLAUDE.md`.
5. Evitar instrucciones duplicadas o contradictorias entre ambos archivos.

La referencia `@AGENTS.md` se resuelve relativa al directorio que contiene `CLAUDE.md`.
<!-- END AGENT-READY MANAGED -->
