# Subagent Orchestration for Larger LIALO Tasks

Before starting any multi-step, multi-domain, or large-scale LIALO engineering or audit task:

1. **Evaluate Parallel Efficiency First:** Consider whether splitting the work across parallel subagents will save wall-clock time and main-context tokens compared to sequential execution.
   - If the task is small, single-file, or tightly coupled: work directly without spawning subagents.
   - If the task spans independent screens, modules, or read-only audit scopes: spawn as many focused subagents as needed with **strictly non-overlapping file ownership** (never let two write subagents edit the same file).
2. **Watchdog & Verification Discipline:**
   - Pair every `invoke_subagent` with a 5-minute `schedule` watchdog timer.
   - Require every write subagent to run relevant headless verification on its modified scope before reporting back, and re-verify integration + OpenGL visuals on the main thread afterward.
