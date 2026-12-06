# LIALO — Four-Part Task Brief Template

Use this structure for medium-to-large features, bug investigations, art batches, and parallel integrations. For tiny single-line fixes, keep a 4-bullet micro-version rather than adding ceremony.

---

## Standard Template

```markdown
## THE JOB
<1–2 sentences describing the exact desired player-facing or engineering outcome.>

## THE WHY
<Why this matters for LIALO: player experience benefit, artistic cohesion, stability risk eliminated, or production bottleneck unblocked.>

## THE GUARDRAILS
- Must NOT break/modify: <protected gameplay rules, saves, builds, unrelated scenes, external contributor branches>
- Performance / compatibility constraints: <e.g., OpenGL 3.3, 1366x768 & 1920x1080, Reduced Motion, 10 locales>
- Technical boundaries: <e.g., no git push, keep logic modular outside battle_table_3d.gd where possible>

## DONE MEANS
1. <Observable behavioral/code outcome>
2. <Automated test check(s) & exact command / suite>
3. <Visual or interactive verification check (e.g., GPU screenshot or Scenario check)>
4. <Localization / save / regression parity check>
```

---

## Agent Inference Policy
- When a developer sends an informal request (e.g., *"fix the card hover overlap in Deck Builder at 768p"*), automatically infer the missing **Why**, **Guardrails** (`DeckBuilderPanel` public signals preserved, 10 locales clean, `1366×768` + `1920×1080` checked), and **Done Means** (`verify_v043`, `verify_i18n_ui`, GPU screenshot inspection).
- Ask clarifying questions **only** if an ambiguity materially alters product design, save compatibility, or destructive scope.

---

## Ready-to-Copy Examples

### Example 1 — Bug Fix / Phase 5b Polish
- **THE JOB:** Replace fixed `1.45s` tutorial consequence auto-advance with text-length reading durations and add centralized per-step input allowlist enforcement in `TutorialDirector` + `BattleTable3D`.
- **THE WHY:** Prevents premature dismissal of teaching feedback and stops accidental clicks from bypassing lesson objectives.
- **THE GUARDRAILS:** Do not rewrite the 4 lessons or Practice Duel; zero restrictions outside active tutorial lessons; localize all blocked-move messages across 10 locales.
- **DONE MEANS:** `verify_v0431_tutorial_recovery.gd` + `verify_i18n.py --require-all-10` pass (`0` failures), OpenGL screenshots verified at `1920×1080` and `1366×768`, `LIALO_TUTORIAL_POLISH_REPORT.md` written.

### Example 2 — New `v0.5.0` Art Batch
- **THE JOB:** Paint and integrate updated medieval card illustrations for `CERVEN` court cards (`D`, `H`, `K`, `E`).
- **THE WHY:** Aligns core Hearts cards with the approved `V050_VISUAL_GOLD_STANDARD.md` woodcut ink weights and hand-tinted palette.
- **THE GUARDRAILS:** `540×810` RGBA transparent borders, `2–3px` outer contours, zero AI pseudo-text or extra fingers, preserve suit/rank legibility at hand-scale.
- **DONE MEANS:** Contact sheet + in-game `BattleTable3D` OpenGL screenshot inspected via `read_file`, provenance logged, `verify_alpha_readiness.gd` passes.
