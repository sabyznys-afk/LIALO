# LIALO — Claude Code project instructions

LIALO (Fujira Studios) is a historical *Prší* roguelike deckbuilder in Godot 4.7.2 (GL Compatibility, 1366×768 base), Windows x64.
Shared project brain, also used by Antigravity:

@AGENTS.md

## Start every session

1. Confirm folder and branch (`git status`, `git branch --show-current`).
2. Read `docs/ai-studio/AI_AGENT_START_HERE.md`, then `V050_PRODUCTION_TRACKER.md`. The tracker owns status; reports and older snapshots can be stale. `/lialo-context` does this.
3. Treat uncommitted and untracked files as someone else's work in progress. Antigravity may be running at the same time.

## Repository & Branch Model

- **Active release branch:** `main` (`Visual Renaissance v0.5.0`, unified release + CI).
- **Deferred backlog branch:** `future-update` (`FR-004`–`FR-006`, post-`v0.5.0`).
- **Assets & art:** Tracked in `assets/` on `main`; local AI tooling / models outside the repo are not part of git.

If the request is about producing or repainting art, work in the art folder with `/lialo-art-production` or `/lialo-comic-production`. If it is about game behaviour, work in the main folder. If you are in the wrong one, say so and ask the user to open the other folder. Never merge the art branch into the release branch unless asked.

## Git safety

Push at the end of a phase: when a phase is finished, its checks pass with no errors and there are no open questions, commit and push the current branch. If a check fails or could not run, or a question is open, do not push: report it and ask.

- Mid-phase, commit or push only when the user asks. Push only the current branch. Fetch first. Stage named files only, never `git add -A`.
- Never force-push, reset, clean, stash or discard changes you did not make. Never commit to `main` for v0.5.0 work.
- Do not commit `*.import` churn, `.godot/`, `_tmp_*`, logs or `.env`.
- Before editing `scripts/battle_table_3d.gd`, `scripts/downpour_root.gd`, `scripts/lialo_catalog.gd` or `assets/i18n/**`, check that no one else is working on it, and tell the user which files your task owns.
- Details: `/lialo-git-safe`.

## Architecture in brief

- Entry: `scenes/main.tscn` → `scripts/downpour_root.gd`. Autoloads: `GameEvents`, `GameAudio`.
- Rules: `scripts/scoring_engine.gd`, `scripts/battle/battle_rules_engine.gd`, `scripts/core/encounter_rules_engine.gd`.
- Tables: `scripts/battle_table_3d.gd` (singleplayer), `scripts/mp/mp_battle_table_3d.gd` (multiplayer).
- Presentation only, never rules: `scripts/presentation/{combat_presentation_director,character_presenter,character_presentation_state}.gd`.
- Multiplayer: the host (`scripts/mp/mp_authority.gd`) validates everything; clients send intents.
- Saves: `scripts/core/save_store.gd`, schema 3. Text: `scripts/core/lialo_i18n.gd`, 10 locales.
- Rigs: `scripts/battle/character_rig_3d.gd`, art in `assets/characters/25d_multi/`.
- Full map: `.agents/skills/godot-gdscript-engineering/references/lialo-codebase-map.md` (predates `scripts/presentation/`).
- `graphify-out/graph.json` is a code graph; use the `graphify` CLI if installed, otherwise search normally.

## Rules to read before touching an area

Antigravity's rules are not auto-loaded here. Read the matching file in `.agents/rules/` first.

| Touching | Rule |
| :--- | :--- |
| `.gd`, `.tscn`, `.tres`, shaders | `godot-gdscript-standards.md` |
| Combat, campaign, saves, tests, exports | `gameplay-and-save-safety.md` |
| `scripts/mp/` | `multiplayer-safety.md` |
| Player-facing text, `assets/i18n/` | `localization.md` |
| Any visual asset | `art-direction-and-quality.md` |
| Branches, commits, merges | `git-collaboration.md` |
| Running tests, reporting results | `testing-and-evidence.md` |
| Reports and docs | `documentation-and-output.md` |
| Architecture questions | `graphify.md` |

Art direction: `ART_DIRECTION_MASTER.md`. In the art folder, `LIALO_ART_DIRECTION_MASTER.md` extends it and wins on conflict.

## Skills

Workflows: `/lialo-context`, `/godot-engineering`, `/lialo-phase-review`, `/lialo-qa`, `/multiplayer-audit`, `/character-rig-audit`, `/lialo-art-production`, `/lialo-comic-production`, `/lialo-git-safe`, `/lialo-release-review`.

Specialists (UX, narrative, localization, performance, animation, design review and others) are thin adapters in `.claude/skills/` that load the matching `.agents/skills/<name>/SKILL.md`. Edit the `.agents` file, not the adapter.

## Testing

- **Every** Godot run, including captures and EXE launches, sets `LIALO_TEST_PROFILE_DIR` to a scratch folder. Never touch real saves in `%APPDATA%`.
- Godot: `Godot_v4.7.2-stable_win64_console.exe` on `PATH` (confirm `--version` reports `4.7.2`).
- Never `await RenderingServer.frame_post_draw` under `--headless`; it hangs. Visual checks use `--rendering-driver opengl3`.
- Commands and suite selection: `/lialo-qa`.
- Label every claim: Tested, Visually Inspected, Interactively Tested, Human Tested, or Unverified. Report with the 5 headers in `docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md`.

## Never

- Overwrite or delete `build/windows/v0.4.*`, real saves, models in `C:\LialoAI\models`, or files in `assets/_generated/`.
- Read out, print or commit `.env`.
- Use or modify `D:\mr-mak-workspace` or any Mr. Mak service (the tracker's "Mr. Mak" section is history only).

## Mandatory Shared AI Toolchain

- Follow `docs/development/AI_TOOLCHAIN_REQUIRED.md` and `docs/development/AI_TOOLCHAIN.md`.
- Run `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` before committing.
