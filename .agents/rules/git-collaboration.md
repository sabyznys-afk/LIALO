---
trigger: model_decision
description: "Apply before creating branches, worktrees, merges, cherry-picks, commits, tags, or integrating friend contributions."
---

# Git & Parallel Collaboration Rules

1. **Protect Parallel Work:** Never overwrite `future-update` or any external contributor branch. Integrate teammate features selectively via a dedicated integration branch (`integration/v050-friend-updates`) after inspecting full diffs (`git log`, `git show --stat`).
2. **Branch Hygiene & Explicit Guardrails:** Work on dedicated feature/release branches when directed, never force-push or rewrite shared history, and honor explicit task guardrails when a task forbids commits or pushes (e.g., setup-only or dry-run requests).
3. **Conflict Policy:** Preserve unrelated/orthogonal remote features while preferring locally curated art, UI, and gameplay-fix versions on direct file conflicts (`USER_GLOBAL` conflict preference).
4. **Zero Stray Artifacts in Commits:** Never commit temporary capture scripts (`_tmp_*`), `.godot/imported/` churn unrelated to assets touched, `scratch/` logs, or `alpha_reports/`.
5. **Post-Merge Gate:** Run affected `tools/verify_*.gd` suites and `tools/verify_i18n.py --require-all-10` immediately after every semantic merge or cherry-pick.
