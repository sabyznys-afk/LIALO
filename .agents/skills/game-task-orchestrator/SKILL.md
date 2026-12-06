---
name: game-task-orchestrator
description: Routes incoming LIALO development tasks, classifies affected game domains, selects minimal specialist skills and verification suites, and coordinates parallel work without redundant context loading.
---

# Game Task Orchestrator

## When to Use
- Any multi-domain task (e.g., `v0.5.0` visual overhaul, Phase 5b tutorial polish, campaign + UI + audio work, or parallel branch integration).
- When unsure which skills, reference docs, or `tools/verify_*.gd` suites apply.
- When handling user feedback/corrections using [`FEEDBACK_AND_CORRECTION_GUIDE.md`](../../../docs/ai-studio/FEEDBACK_AND_CORRECTION_GUIDE.md).

## When NOT to Use
- Trivial single-file typo fixes or narrow read-only questions where the target skill or file is already obvious.

## LIALO Context & Key Files
- Routing lookup table: [`references/skill-routing-matrix.md`](./references/skill-routing-matrix.md)
- Repository context & backlog: [`PROJECT_CONTEXT.md`](../../../docs/ai-studio/PROJECT_CONTEXT.md), [`NEVER_GET_TO_BACKLOG.md`](../../../docs/ai-studio/NEVER_GET_TO_BACKLOG.md)
- Inspector CLI: `python tools/ai_studio_inspect.py changes`

## Workflow
1. **Parse Brief:** Extract **Job**, **Why**, **Guardrails**, and **Done Means** (use `outcome-first-task-planning` if broad or ambiguous).
2. **Identify Touchpoints:** Run `python tools/ai_studio_inspect.py changes` or inspect affected files cleanly to map changed domains (`battle`, `campaign`, `ui`, `art`, `audio`, `mp`, `i18n`).
3. **Select Minimal Skill Set:** Load 1–3 matching skills from [`references/skill-routing-matrix.md`](./references/skill-routing-matrix.md). Do not load unrelated skills.
4. **Sequence Dependencies & Parallelism:** Separate independent art/audio/modular-script tasks from shared coordinator hooks (`battle_table_3d.gd`, `downpour_root.gd`, `assets/i18n/`). Never let two parallel agents edit the same file simultaneously.
5. **Run Feedback Loop When Corrected:** If a prior attempt missed the mark, execute the 5-step correction loop before patching symptoms.
6. **Gate Completion:** Verify all mapped automated/visual checks pass after the final edit and format output per [`OUTPUT_AND_REVIEW_STANDARD.md`](../../../docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md).

## Decision Criteria & Quality Checklist
- [ ] Only directly relevant skills loaded (no shotgun reading).
- [ ] Shared coordinator/i18n files serialized cleanly after leaf module work.
- [ ] Explicitly separated `Implemented`, `Tested`, `Visually Inspected`, `Human Tested`, and `Unverified`.

## Verification & Expected Output
- Execute `python tools/ai_studio_inspect.py tests` and run every suite matched in `references/skill-routing-matrix.md` under `LIALO_TEST_PROFILE_DIR`.
- Deliver the 5-section review response (`STATUS`, `WHAT NEEDS MY ATTENTION`, `WHAT CHANGED`, `VERIFICATION`, `REMAINING ISSUES`).
