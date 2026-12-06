# LIALO AI Studio — System Architecture

Overview of how **LIALO** organizes persistent memory, scoped rules, modular skills, and verification helpers inside Antigravity (`2.38.0.0`).

---

## 1. Layered Customization Architecture

```mermaid
flowchart TD
    B["Task Brief (Job / Why / Guardrails / Done Means)"] --> O["Game Task Orchestrator (.agents/skills/game-task-orchestrator)"]
    P["Always-On Brain: AGENTS.md + GEMINI.md + .agents/hooks.json"] --> O
    O --> R["Scoped Rules (.agents/rules/*.md via glob / model_decision)"]
    O --> S["Specialist Skills (.agents/skills/<name>/SKILL.md)"]
    S --> D["Project Memory (docs/ai-studio/*, LORE_BIBLE.md, ART_DIRECTION_MASTER.md)"]
    S --> T["Validation & Game Suites (tools/validate_ai_studio.py, tools/verify_*.gd)"]
    T --> E["Review Output (OUTPUT_AND_REVIEW_STANDARD.md) + Feedback Loop"]
```

### Layer Breakdown

| Layer | Location | Activation Model | Budget / Size Rule | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **Root Brain** | `AGENTS.md`, `GEMINI.md` | Always in context | No YAML frontmatter; `< 24 KB` each | Core identity, hierarchy, watchdogs, invariants |
| **Lifecycle Hooks** | `.agents/hooks.json` | Tool-call lifecycle (`PreToolUse`, `PostToolUse`) | Deterministic Python script | Enforces command & subagent anti-hang watchdogs |
| **Workspace Rules** | `.agents/rules/*.md` (8 files) | `glob` (`*.gd`, `scripts/mp/*.gd`, `assets/i18n/**/*.json`) or `model_decision` | Valid YAML frontmatter; `< 24 KB`; `0` extra `always_on` bloat | Hard domain guardrails loaded only when relevant |
| **Specialist Skills** | `.agents/skills/<name>/SKILL.md` (26 skills + 4 references) | Progressive disclosure (only `name` + `description` upfront; body read on demand) | `< 24 KB` & `< 800` lines each | Concrete LIALO workflows, checklists, and commands |
| **Project Memory & Templates** | `docs/ai-studio/*.md` | Read/updated explicitly by skills | Markdown docs | Architecture, live context snapshot, ADRs, backlog, team protocol, teammate setup |
| **Deterministic Tooling** | `tools/setup_ai_studio.py`, `tools/validate_ai_studio.py`, `tools/ai_studio_inspect.py` | CLI invocation (`python tools/...`) | Stdlib-only Python | Portable manifest installation, customization lint, and game suite/asset/diff inspection |

---

## 2. Discovery & Loading Semantics in Antigravity

- **Direct Repository Workspace (`<repo_root>`):** Opening the cloned LIALO repository directly as your Antigravity workspace discovers `AGENTS.md`, `GEMINI.md`, `.agents/hooks.json`, flat files in `.agents/rules/*.md`, and one-level-deep skill folders in `.agents/skills/*/SKILL.md` automatically.
- **Parent or Multi-Project Workspace (`<workspace_root>`):** Antigravity walks **up** from the workspace folder to `.git` root, not down into child repositories. When opening a parent or multi-project workspace folder, run `python tools/setup_ai_studio.py` (or pass `--workspace <workspace_root>`) to generate local `<workspace_root>/.agents/skills.json` and `<workspace_root>/.agents/rules.json` manifests outside Git (see [`SETUP_FOR_TEAMMATES.md`](SETUP_FOR_TEAMMATES.md)).
- **Why Progressive Disclosure Is Enforced:** With 26 focused skills (~110 lines each), upfront context consumes only short YAML names/descriptions rather than loading 3,000+ lines of specialist manuals on every prompt.

---

## 3. Maintenance & Growth Rules

1. Run `python tools/validate_ai_studio.py` after editing any Rule, Skill, or `docs/ai-studio/` document.
2. When a recurring mistake occurs, apply [`FEEDBACK_AND_CORRECTION_GUIDE.md`](FEEDBACK_AND_CORRECTION_GUIDE.md): fix the root gap in a targeted Skill, Rule, ADR, or `tools/verify_*.gd` check — never dump temporary task notes into `AGENTS.md`.
3. Keep bulky tables and file catalogs inside skill `references/` subdirectories rather than inflating `SKILL.md`.
