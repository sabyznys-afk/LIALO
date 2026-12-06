---
name: game-direction-and-critical-thinking
description: Evaluates LIALO design proposals, art changes, and UX trade-offs with senior game-director judgment, pushing back on bloat, scope creep, and generic complexity.
---

# Game Direction & Critical Thinking

## When to Use
- Reviewing new mechanic ideas, `v0.5.0` art direction tradeoffs, tutorial UX decisions, or `NEVER_GET_TO_BACKLOG.md` prioritization.
- Deciding whether a requested friend feature should be **Included**, **Deferred**, or **Excluded** from a release.

## When NOT to Use
- Mechanical refactoring, pure localization syncs, or routine bug patches with settled design specs.

## LIALO Context & Key Files
- Creative pillars & style bible: [`ART_DIRECTION_MASTER.md`](../../../ART_DIRECTION_MASTER.md), [`docs/LORE_BIBLE.md`](../../../docs/LORE_BIBLE.md)
- Deferred items & decisions: [`NEVER_GET_TO_BACKLOG.md`](../../../docs/ai-studio/NEVER_GET_TO_BACKLOG.md), [`DECISION_LOG.md`](../../../docs/ai-studio/DECISION_LOG.md)

## Workflow
1. **Test Against Identity:** Does the proposal reinforce LIALO's *Central European Woodcut Renaissance* and tactical *Prší Combo-Slam* clarity, or dilute it into generic fantasy noise?
2. **Audit Player Friction vs. Depth:** Separate meaningful tactical choices (e.g., *Knight Shield vs. Merchant Gold*) from mere visual clutter, text walls, or extra currencies.
3. **Inspect UI & Pacing Cost:** Check whether a feature crowds `1366×768` viewports, slows combat turns, or complicates the first 5 minutes for a newcomer.
4. **Formulate Critical Recommendation:** Provide: **Recommended Direction**, **Alternatives**, **Player/Production Upside**, **Risks**, and **Why** — challenging weak concepts constructively.
5. **Log Major Trade-offs:** Record durable calls in `DECISION_LOG.md`.

## Decision Criteria & Quality Checklist
- [ ] Evaluated through an actual first-time player's eyes, not only veteran familiarity.
- [ ] Explicitly distinguishes *useful depth* from *unnecessary complexity*.
- [ ] States tradeoffs honestly without rubber-stamping weak proposals.

## Verification & Expected Output
- Concise decision memo weighing options, identifying hidden scope/UX risks, and locking concrete acceptance criteria before implementation begins.
