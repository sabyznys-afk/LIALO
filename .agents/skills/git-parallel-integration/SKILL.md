---
name: git-parallel-integration
description: Manages LIALO Git branches, isolated worktrees, diff inspection, and selective integration of parallel friend updates (future-update into integration/v050-friend-updates) without losing work from either contributor.
---

# Git Parallel Development & Integration

## When to Use
- Integrating features from `future-update` or parallel developer/subagent branches into `integration/v050-friend-updates` or release branches.
- Resolving merge conflicts cleanly while safeguarding uncommitted local work.

## When NOT to Use
- Tasks explicitly forbidding Git commits/pushes (respect task guardrails first).

## LIALO Context & Key Files
- Collaboration spec: [`TEAM_COLLABORATION_PROTOCOL.md`](../../../docs/ai-studio/TEAM_COLLABORATION_PROTOCOL.md)
- Known branches: `main` (`v0.4.3`), `fix/v0.4.3.1-tutorial-recovery` (`v0.4.3.1`), `future-update` (friend MP Draft, Passives, Steam 1v1, Ranked), planned `integration/v050-friend-updates` & `release/v0.5.0-visual-renaissance`.

## Workflow
1. **Inspect Read-Only First:** Run `git status`, `git branch -a`, `git log --oneline main..future-update`, and `git show <hash> --stat` to audit scope, changed files, and authors.
2. **Isolate in Dedicated Integration Branch/Worktree:** Cherry-pick or merge selectively onto `integration/v050-friend-updates` — never blind-merge whole diverged branches onto release branches.
3. **Resolve Conflicts Semantically (Local-First on Overlap):** Keep orthogonal/new remote gameplay features intact while preferring locally curated art, tutorial (`v0.4.3.1`), and UI systems on direct overlap; track `FRIEND_INTEGRATION_PLAN.md` status (`INCLUDE_IN_V050` / `MERGE_BUT_DEFER` / `KEEP_OUTSIDE_V050` / `PENDING_EXTERNAL_DELIVERY`).
4. **Clean Up Before Commit:** Stage only intended task files (discard accidental `.godot/imported/` churn, `_tmp_*`, or logs), run `Godot --headless --import` if new `class_name` scripts arrived, and execute full regression tests.

## Decision Criteria & Quality Checklist
- [ ] Source commit hash and original author documented accurately.
- [ ] Zero regression failures post-merge (`verify_*.gd` + `verify_i18n.py --require-all-10`).

## Verification & Expected Output
- Report exact merged/deferred commit SHAs, conflict resolutions made, and observed post-merge test counts.
