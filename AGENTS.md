# LIALO — Project Brain (`AGENTS.md`)

Permanent studio operating instructions for **LIALO** (*Fujira Studios*) inside Antigravity.  
Runtime command timeouts, watchdog schedules, Godot headless rules, and default Git conventions live in [`GEMINI.md`](GEMINI.md) and [`.agents/hooks.json`](.agents/hooks.json) and are not repeated here.

---

## 1. Project Identity

- **Title & Studio:** **LIALO** (`LIALO — Fujira Studios`), a Historical *Prší* Roguelike & Deckbuilder (`project.godot`).
- **Engine & Render Target:** **Godot `4.7.2.stable`**, `GL Compatibility` (`OpenGL 3.3`), `1366×768` base viewport (`canvas_items`, `expand`), targeting Windows x64 Desktop (`export_presets.cfg`).
- **Baseline State:** Verified `v0.4.3.1` Tutorial Recovery (`fix/v0.4.3.1-tutorial-recovery`) atop `v0.4.3` Player Experience (`main`); parallel friend work lives on `future-update` awaiting selective `v0.5.0` integration.
- **Visual Direction:** **Central European Woodcut Renaissance** — carved ink linework (`#120D08`, `2–3px` contours, `1px` cross-hatching), muted hand-tinted washes, aged rag parchment (`#F0E4CB`), dark walnut UI frames (`#17110C`), antique gold accents (`#D6A84C` / `#FFE076`), candlelit `2700K–3200K` ambience (`ART_DIRECTION_MASTER.md`).
- **Core Architecture & Scale:** Singleplayer 5-era Campaign + Act VI epilogue, 4 Multiplayer modes (FFA, 2v2 Tavern Pact, King of the Table, Co-op Seal Raid), Deck Forge & Practice Duel, 4-lesson interactive Tutorial Academy, Chronicle Codex, 10-language localization, 5-bus `GameAudio`, and lazy `ResourceStreamer`.

---

## 2. Instruction Hierarchy & Progressive Disclosure

1. **Always Active:** `AGENTS.md` (this file) + `GEMINI.md` + `.agents/hooks.json`.
2. **Contextual Rules (`.agents/rules/*.md`):** Activated automatically by file glob or domain decision; enforce invariants without bloating every turn.
3. **Specialist Skills (`.agents/skills/<name>/SKILL.md`):** On-demand procedures and checklists; load only the skill(s) required for the current task. Start multi-domain work with `game-task-orchestrator`.
4. **Studio Knowledge (`docs/ai-studio/*`):**
   - Snapshot & entrypoints: [`docs/ai-studio/PROJECT_CONTEXT.md`](docs/ai-studio/PROJECT_CONTEXT.md)
   - Lasting choices: [`docs/ai-studio/DECISION_LOG.md`](docs/ai-studio/DECISION_LOG.md)
   - Standard task brief: [`docs/ai-studio/TASK_BRIEF_TEMPLATE.md`](docs/ai-studio/TASK_BRIEF_TEMPLATE.md)
   - Learning from mistakes: [`docs/ai-studio/FEEDBACK_AND_CORRECTION_GUIDE.md`](docs/ai-studio/FEEDBACK_AND_CORRECTION_GUIDE.md)
   - Executive reporting: [`docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md`](docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md)
   - Deferred items: [`docs/ai-studio/NEVER_GET_TO_BACKLOG.md`](docs/ai-studio/NEVER_GET_TO_BACKLOG.md)
   - Contributor workflow: [`docs/ai-studio/TEAM_COLLABORATION_PROTOCOL.md`](docs/ai-studio/TEAM_COLLABORATION_PROTOCOL.md)

---

## 3. Core Engineering & Creative Principles

- Think before editing: read affected symbols cleanly rather than guessing or skimming giant files whole.
- Follow the two-phase Prompt-First Workflow (`.agents/rules/prompt-first-workflow.md`): turn raw/voice/screenshot requests into a verified plan + copy-pasteable execution prompt first, and edit only after the user pastes or confirms it.
- Evaluate parallel subagent orchestration (`.agents/rules/subagent-orchestration.md`) before larger or multi-domain tasks: use non-overlapping subagents when it saves time and tokens.
- Prefer the smallest reliable fix or additive seam over rewrites of monolithic scripts (`battle_table_3d.gd`, `downpour_root.gd`).
- Prioritize actual player feel, combat readability, and visual cohesion over raw feature count.
- Enforce Anti-AI visual authenticity: zero AI pseudo-text, anatomical defects, desk-wing horizon artifacts, or plastic neon gradients (`ART_DIRECTION_MASTER.md`).
- Never hardcode user-facing copy; route all strings through `LialoI18n` (`_tr(...)` / `tr_text(...)` / `tr_field(...)`) and verify across all 10 locales.

---

## 4. Decision Ownership

- **User / Creative Director owns:** Product direction, target player experience, creative & aesthetic taste, scope/sub-release cuts, and hard project boundaries.
- **Agent owns:** Technical research, architecture proposals, milestone sequencing, file selection, coding choices within guardrails, test/benchmark design, and doc/ADR maintenance.
- Work autonomously on routine engineering and planning; ask only when an ambiguity changes product direction, risks irreversible loss, or hits an external blocker.

---

## 5. Non-Negotiable Preservation Invariants

Inspect source files directly rather than trusting historical summaries; always preserve:
- **Combat & Encounters:** Core *Prší* Combo-Slam rules (`ScoringEngine`, `BattleRulesEngine`), all **17** `EncounterRulesEngine` modifiers, `EncounterIntegrityResolver` objectives.
- **Campaign & Lore:** 5 historical eras, 20 differentiated stops (`CampaignStopProfiles`), 12 side contracts, 14 tavern events (`CampaignExpansionData`), 5 Factions, `CharacterRelationshipSystem`, Act VI & 3 narrative endings (`docs/LORE_BIBLE.md`).
- **Characters & Cards:** 29 `2.5D` character rigs (`21` core + `8` bespoke `768×1024` 4-layer busts), `20` Power Cards (`15` core + `5` era), `53` card faces, Relic/Coat-of-Arms systems (`lialo_catalog.gd`).
- **Multiplayer & Onboarding:** Authoritative host validation (`MpAuthority`), `LIALO://` transport (`MpTransport`), 4 interactive Tutorial lessons + clean Practice Duel (`TutorialDirector`).
- **Persistence, Localization, Audio & Releases:** `SaveStore` (`SAVE_SCHEMA_VERSION = 3`) isolated via `LIALO_TEST_PROFILE_DIR` during tests; 10 locales (`cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`); 5-bus `GameAudio`; all prior `build/windows/v0.4.*` EXEs untouched.

---

## 6. Evidence-Based Execution & Review Format

- Distinguish strictly in every report between: **Implemented**, **Tested** (automated headless), **Visually Inspected** (GPU screenshots read via tool), **Interactively Tested** (live simulated UI/SceneTree events), **Human Tested** (foreground real user playtest), and **Unverified**.
- Never claim remote WAN multiplayer works from localhost tests alone, or that a tutorial works just because static checks pass.
- Format substantial completion replies using the 5 headers in [`docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md`](docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md): **1. STATUS**, **2. WHAT NEEDS MY ATTENTION**, **3. WHAT CHANGED**, **4. VERIFICATION**, **5. REMAINING ISSUES**.

---

## 7. Mandatory Shared AI Toolchain

- All contributors and agents MUST adhere to [`docs/development/AI_TOOLCHAIN_REQUIRED.md`](docs/development/AI_TOOLCHAIN_REQUIRED.md) and [`docs/development/AI_TOOLCHAIN.md`](docs/development/AI_TOOLCHAIN.md) (portable baseline; optional external studio infrastructure never blocks fresh-machine builds).
- Verify environment and credential hygiene before commits via `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`.
