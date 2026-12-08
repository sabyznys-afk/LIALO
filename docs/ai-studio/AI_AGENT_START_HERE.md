# LIALO — AI Agent Start Here

Entry point for Claude and Antigravity. **Status snapshot taken 2026-12-08.** `V050_PRODUCTION_TRACKER.md` is the source of truth; if it disagrees with this page, the tracker wins and this page needs updating.

## 1. What LIALO is
A historical *Prší* roguelike deckbuilder by Fujira Studios: 5-era campaign plus Act VI, 4 multiplayer modes, deck builder, tutorial academy, codex, 10 languages. Godot 4.7.2, GL Compatibility, Windows. Style: Central European Woodcut Renaissance.

## 2. Architecture
| Area | Files |
| :--- | :--- |
| Entry, screens | `scenes/main.tscn`, `scripts/downpour_root.gd`; autoloads `GameEvents`, `GameAudio` |
| Combat rules | `scripts/scoring_engine.gd`, `scripts/battle/battle_rules_engine.gd`, `scripts/core/encounter_rules_engine.gd` |
| Battle tables | `scripts/battle_table_3d.gd` (SP), `scripts/mp/mp_battle_table_3d.gd` (MP) |
| Presentation | `scripts/presentation/` |
| Rigs and motion | `scripts/battle/character_rig_3d.gd`, `character_motion_profiles.gd`, `scripts/ui/ui_motion.gd` |
| Multiplayer | `scripts/mp/mp_authority.gd`, `mp_network.gd`, `mp_transport.gd` |
| Persistence, text | `scripts/core/save_store.gd`, `lialo_i18n.gd`, `assets/i18n/` |
| Story and comics | `scripts/campaign/`, `scripts/ui/comic_cutscene_player.gd`, `assets/story/comics/` |

## 3–5. Folders and branches
| Folder | Branch | Work |
| :--- | :--- | :--- |
| `D:\downpour-godot` | `release/v0.5.0-visual-renaissance` (current release branch) | Game development |
| `D:\downpour-godot-art` | `art/v0.5.0-art-renaissance` (git worktree of the same repo) | Art production |
| `D:\LialoAI` | not in git | ComfyUI server |

## 6–9. Phase 5 and the rest of v0.5.0
Phase 5 (animation, idle personality, card combat feel) is **READY FOR REVIEW**, not verified.

| Task | Scope | Status | Report |
| :--- | :--- | :--- | :--- |
| 1 | Reduced Motion parity | Implemented, READY FOR REVIEW | `V050_PHASE5_TASK1_IMPLEMENTATION_REPORT.md` |
| 2 | `CombatPresentationDirector`, semantic events | Implemented, READY FOR REVIEW | `V050_PHASE5_TASK2_IMPLEMENTATION_REPORT.md` |
| 3 | Character state ownership | Implemented, READY FOR REVIEW | `LIALO_PHASE5_TASK3_CHARACTER_STATE_REPORT.md` |
| 4 | Card feedback through shared semantic timing | **NOT STARTED** | spec: `LIALO_PHASE5_IMPLEMENTATION_BLUEPRINT.md` §4 |
| 5 | Integration and visual QA | **NOT STARTED** | spec: same file §5 |

**No task is accepted as complete and none is actively in progress in the tracker.** Tasks 4–5 start after review of 1–3.

Remaining acceptance: human playtest; review of rival framing and pose readability (Task 3 report §7.1); release verification. Known: 7 `verify_master_overhaul` failures predate Task 3.

Active elsewhere: **Art Renaissance** is READY FOR REVIEW on the art branch, and a local-generation comic pilot (`COMIC_ERA1_INTRO`) had files changing there on 2026-12-08.

Phase 0 is VERIFIED. Phases 1, 4 and 7–10 are NOT STARTED. Phases 2, 3 and 6 are NOT STARTED in the main folder's tracker but IN PROGRESS in the art branch's tracker; the two copies have not been reconciled.

## 10. Technical decisions
- Presentation never owns rules, damage, turns or network authority.
- One `CombatPresentationDirector` per battle scene: events carry `event_id` and `scene_generation`; duplicates and stale generations are rejected; priority 1–5.
- Host-authoritative multiplayer with `match_generation` on state and VFX events.
- Save schema 3; tests isolated with `LIALO_TEST_PROFILE_DIR`.
- All text through `LialoI18n`; 10 locales.
- More: `docs/ai-studio/DECISION_LOG.md`.

## 11. Skills
Source of truth: `.agents/skills/` (26 skills) and `.agents/rules/` (9). Claude uses `.claude/skills/`: 10 workflows and 20 adapters (installed from `lialo-claude-skills.zip`; if the folder is missing, they are not installed yet). Routing table: `.agents/skills/game-task-orchestrator/references/skill-routing-matrix.md`.

## 12. Testing
PowerShell, from the repository root:

```powershell
$env:LIALO_TEST_PROFILE_DIR = "$env:TEMP\lialo_test_profile"
$godot = "C:\Users\arnos\Godot\Godot.exe"
$p = Start-Process $godot -ArgumentList '--headless','--path','.','-s','res://tools/verify_ci_headless.gd' -PassThru -NoNewWindow -RedirectStandardOutput "$env:TEMP\lialo_out.txt" -RedirectStandardError "$env:TEMP\lialo_err.txt"
if (-not $p.WaitForExit(120000)) { $p.Kill(); "TIMEOUT" } else { "exit $($p.ExitCode)" }
Get-Content "$env:TEMP\lialo_out.txt","$env:TEMP\lialo_err.txt"
python tools/verify_i18n.py --require-all-10
python tools/validate_ai_studio.py
```

Swap the script name for other suites: `.agents/skills/qa-and-playtesting/references/verification-suites.md`.

## 13. Git collaboration
- One agent per file. Say which files your task owns before editing.
- Fetch before committing; no force-push; never discard others' changes; stage named files only.
- Never merge art into release automatically.
- Push at the end of a phase (owner's rule, 2026-12-08): when a phase is finished, its checks pass with no errors and there are no open questions, commit and push the current branch. If a check fails or could not run, or a question is open, do not push: report it and ask.
- `.claude/`, `CLAUDE.md` and this page exist as identical copies in both folders; keep them identical so the branches merge cleanly.

## 14. Art generation
Free local route (the owner declined paid cloud credit). In the art folder:

1. Start `D:\LialoAI\start_server.bat` and keep it open.
2. `python tools/art_generation/lialo_local.py status`
3. `python tools/art_generation/lialo_local.py generate --kind portrait --character rim_caesar --name <name>`
4. Output goes to `assets/_generated/` with a JSON sidecar and manifest line, marked UNREVIEWED.
5. A person approves before anything replaces production art.

Details: `LIALO_AI_ART_PIPELINE_SETUP.md` §0 (its later sections describe the unused cloud route). Check free disk space first.
