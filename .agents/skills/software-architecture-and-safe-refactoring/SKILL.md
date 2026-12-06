---
name: software-architecture-and-safe-refactoring
description: Evaluates modular boundaries, reviews GDScript/Python diffs by bug/regression severity, and safely extracts cohesive helpers from large LIALO coordinator scripts without breaking working behavior.
---

# Software Architecture, Code Review & Safe Refactoring

## When to Use
- Reviewing proposed PRs/diffs or incoming `future-update` commits for edge cases and regression risk.
- Extracting cohesive helpers/modules out of `battle_table_3d.gd` (`~21.4k` lines) or `downpour_root.gd` (`~9.2k` lines).

## When NOT to Use
- Speculative rewrites of working campaign, combat, or UI systems without an active bug, merge conflict, or extensibility bottleneck.

## LIALO Context & Key Files
- Modular examples already proven in LIALO: `scripts/battle/battle_rules_engine.gd`, `scripts/battle/encounter_integrity_resolver.gd`, `scripts/battle/era_environment_director.gd`, `scripts/campaign/campaign_stop_profiles.gd`
- High-risk monoliths: `scripts/battle_table_3d.gd`, `scripts/downpour_root.gd`, `scripts/lialo_catalog.gd`

## Workflow
1. **Audit Before Moving Code:** Trace all callers (`Select-String`), signals, and `tools/verify_*.gd` direct property/method hooks on the target symbols.
2. **Extract Seams Incrementally:** Move self-contained logic (data tables, pure calculators, HUD builders) into cohesive modules in `scripts/battle/`, `scripts/campaign/`, `scripts/core/`, or `scripts/ui/` while keeping thin compatibility wrappers on the coordinator.
3. **Eliminate Duplicate Conditionals:** Replace divergent `if/elif` special cases or copy-pasted animation/layout blocks with parameterized helpers.
4. **Code Review Rubric:** Classify findings cleanly as **P0 (Crash / Save Corruption / Blocker)**, **P1 (Wrong Rule / Leak / Edge Bug)**, or **P2 (Maintainability / Duplication / Perf)** with exact file+line evidence.
5. **Regression Proof:** Run the full affected `verify_*.gd` sweep before AND after refactoring.

## Decision Criteria & Quality Checklist
- [ ] Every signal and test-harness entry point stays intact.
- [ ] Extracted module has one clear responsibility and shallow nesting.
- [ ] Zero mixed unrelated cleanup inside functional diffs.

## Verification & Expected Output
- Run all impacted suites (`verify_engine_30.gd`, `verify_v041_*`, `verify_v043*`) and list exact severity-ranked review notes or extracted module contracts.
