---
name: outcome-first-task-planning
description: Converts broad or informal LIALO feature requests and milestones into actionable Job/Why/Guardrails/Done Means plans with sequenced dependencies, risks, and verification gates.
---

# Outcome-First Task Planning

## When to Use
- Receiving large directives (e.g., `v0.5.0` phases, multi-system features, release preparation).
- Turning open-ended goals into concrete implementation steps before editing code or assets.

## When NOT to Use
- Single-line bug fixes or purely mechanical commands already governed by a narrower runbook.

## LIALO Context & Key Files
- Brief template: [`TASK_BRIEF_TEMPLATE.md`](../../../docs/ai-studio/TASK_BRIEF_TEMPLATE.md)
- Roadmap & prior plans: [`TO-DO-LIST.md`](../../../TO-DO-LIST.md), [`DECISION_LOG.md`](../../../docs/ai-studio/DECISION_LOG.md)

## Workflow
1. **Frame the Four Parts:** Draft concise **THE JOB**, **THE WHY**, **THE GUARDRAILS**, and **DONE MEANS** criteria (`3–7` measurable checks).
2. **Inspect Dependencies:** Check [`PROJECT_CONTEXT.md`](../../../docs/ai-studio/PROJECT_CONTEXT.md) and touched source files to spot shared bottlenecks (`battle_table_3d.gd`, `downpour_root.gd`, `lialo_catalog.gd`, `assets/i18n/`).
3. **Establish Hard Gates:** For art waves, require canonical references + Gold Standard vertical slice approval before bulk production; for code, isolate modular work before wiring coordinator hooks.
4. **Phase Large Work:** If scope risks quality or regression overload, propose sub-milestones (e.g., `v0.5.0-alpha`, `v0.5.0-beta`, final `v0.5.0`).
5. **Define Exact Verification:** Specify headless `verify_*.gd` commands, OpenGL screenshot resolutions (`1920×1080` & `1366×768`), or release smoke checks upfront.

## Decision Criteria & Quality Checklist
- [ ] Goal expressed as player/studio outcomes, not vague checklists.
- [ ] Protected systems, save isolation (`LIALO_TEST_PROFILE_DIR`), and Git rules included in Guardrails.
- [ ] Every milestone ends with an objective verification step rather than "visually looks good".

## Verification & Expected Output
- Produce a sequenced plan mapping deliverables, dependencies, parallel tracks, risks, and exact `DONE MEANS` commands before execution starts.
