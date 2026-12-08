# Claude + Antigravity Setup Report (2026-12-08)

## 1. STATUS
**Partially completed.** `CLAUDE.md` and the shared docs are in place in both folders. **The 30 Claude skills are not installed yet:** the remote file tools refuse to write into `.claude`, so they are delivered as `lialo-claude-skills.zip` for you to extract. Nothing was committed or pushed. The Godot, Python and ComfyUI checks on the PC could not be run (see §4).

## 2. WHAT NEEDS MY ATTENTION
0. **Install the skills:** extract `lialo-claude-skills.zip` into `D:\downpour-godot` and again into `D:\downpour-godot-art`, so each has `.claude\skills\`.
1. **Push rule (resolved 2026-12-08).** The auto-push-to-`main` section in `GEMINI.md` was replaced in both folders: when a phase is finished, its checks pass with no errors and there are no open questions, commit and push the current branch. If a check fails or could not run, or a question is open, do not push: report it and ask. Never `main` for v0.5.0 work.
2. **Free disk space.** The Claude desktop shell on this PC needs up to 17 GB free. The art setup notes recorded C: 2.8 GB and D: 9.9 GB free (not re-measured).
3. **Rotate the fal.ai key.** The art setup notes say it was pasted into a chat. The `.env` file was not opened.
4. **The two production trackers disagree** on Phases 2, 3, 6 and the Phase 5 task table. The main folder's tracker also has uncommitted edits. Reconcile before merging art.
5. **Another agent may be working in the art folder:** `tools/art_generation/comic_pilot.py` is untracked and pilot files changed shortly before this setup. Antigravity was running.

## 3. WHAT CHANGED
New files only. Written, identical in `D:\downpour-godot` and `D:\downpour-godot-art`:
- `CLAUDE.md` (imports `AGENTS.md`)
- `docs/ai-studio/AI_AGENT_START_HERE.md`
- `docs/ai-studio/CLAUDE_ANTIGRAVITY_SETUP_REPORT.md` (this file)

In the zip, not yet written to your folders: `.claude/skills/<name>/SKILL.md`, 30 files:
  - Workflows (10): `lialo-context`, `godot-engineering`, `lialo-phase-review`, `lialo-qa`, `multiplayer-audit`, `character-rig-audit`, `lialo-art-production`, `lialo-comic-production`, `lialo-git-safe`, `lialo-release-review`
  - Adapters (20): `animation-and-game-feel`, `art-direction-and-anti-ai-authenticity`, `audio-music-and-sound-design`, `build-release-delivery`, `campaign-and-level-design`, `card-and-deckbuilder-design`, `debugging-root-cause-analysis`, `decision-log-and-project-memory`, `environment-art-and-worldbuilding`, `game-direction-and-critical-thinking`, `game-task-orchestrator`, `gameplay-system-design`, `godot-scene-and-ui-engineering`, `localization-and-accessibility`, `narrative-lore-and-dialogue`, `outcome-first-task-planning`, `performance-memory-and-profiling`, `software-architecture-and-safe-refactoring`, `tooling-and-development-automation`, `ux-tutorial-and-onboarding`

The other 6 `.agents` skills are loaded by the matching workflow skill. The only existing file modified is `GEMINI.md` (its Git section).

## 4. VERIFICATION
| Check | Result | Level |
| :--- | :--- | :--- |
| `CLAUDE.md` and `AGENTS.md` load | Both listed under Memory Files by `/context` | Tested, Claude Code 2.1.339 on a cloud copy |
| Project skills discovered | 30 of 30 on the cloud copy; **not installed on your PC** | Same |
| Skill invocation | The 10 workflows and 1 adapter expanded their instructions. No model run (not logged in), so behaviour is untested | Tested (loading only) |
| AI Studio validator | See §5 | Tested on a cloud copy |
| Discovery in your desktop app | Not run | Unverified |
| Antigravity rules and skills | 9 rules and 26 skills present; no file under `.agents/` or `AGENTS.md` changed; only the Git section of `GEMINI.md` was replaced. Discovery inside Antigravity not run | Files inspected |
| Worktrees and branches | Release `7879cfa`, art `033f8fc`; both match their `origin` refs as last recorded locally. Art worktree links to the main repository | Git metadata inspected; no `git status` or fetch on the PC |
| Verification suites | Not run | Unverified |

## 5. Environment audit
| Tool | Found | Working? |
| :--- | :--- | :--- |
| Godot | `C:\Users\arnos\Godot\Godot.exe` | Version not checked |
| Git | Git Bash installed; commits on 2026-12-08 | Not run |
| Python | 3.13 and 3.14 installed | Not run; `rembg`, `pillow` not checked |
| Blender | 5.3 installed | Not run |
| Krita | Installed | Not run; AI Diffusion server setting not checked |
| ComfyUI | `D:\LialoAI`, v0.47.0, RTX 4060 (from `server.log`) | `127.0.0.1:8188` did not answer on 2026-12-08, so generation is **not confirmed** |
| Models | `C:\LialoAI\models`: DreamShaperXL_Lightning (6.9 GB), CLIP-Vision ViT-H (2.5 GB), IP-Adapter SDXL (0.7 GB) | Present, not loaded |
| Antigravity | Installed, running | CLI (`agy`) not checked |
| MCP | This cloud session saw one local server, `unityMCP` (unrelated to LIALO) | Claude Code and Antigravity MCP configs not inspected |
| graphify | `graphify-out/graph.json` present | CLI not checked |

No new MCP servers or plugins are recommended.

AI Studio validator (`tools/validate_ai_studio.py`, run before and after on a partial cloud copy): same 17 errors both times, all links to files that exist in your folder but were not copied. The setup added no errors; 9 rules and 26 skills counted. A run on the full folder is still worth doing.

## 6. Knowledge map
| Question | Source |
| :--- | :--- |
| Status | `V050_PRODUCTION_TRACKER.md` |
| Orientation | `docs/ai-studio/AI_AGENT_START_HERE.md` |
| Invariants | `AGENTS.md`, `.agents/rules/` |
| Procedures | `.agents/skills/` |
| Phase 5 | Blueprint, animation architecture, Task 1–3 reports |
| Art | `LIALO_ART_DIRECTION_MASTER.md`, art audit and comic reports, pipeline setup §0 (art folder) |
| Lore, localization | `docs/LORE_BIBLE.md`, `docs/I18N_GLOSSARY.md` |

Audit depth: instructions, rules, tracker, status reports and key architecture files were read or searched; large coordinator scripts and most assets were not read.

## 7. REMAINING ISSUES (stale or contradictory, left unchanged)
- `PROJECT_CONTEXT.md` quotes 61/61 for the motion suite (tracker: 164) and points rigs at `assets/characters/25d/` (live: `25d_multi/`). The rig skill has the same path; the Claude skill corrects it.
- `git-parallel-integration` and `TEAM_COLLABORATION_PROTOCOL.md` describe pre-v0.5.0 branches.
- `.agents/rules/art-direction-and-quality.md` does not mention `LIALO_ART_DIRECTION_MASTER.md`.
- `lialo_local.py` names `C:\LialoAI\start_server.bat`; the script is at `D:\LialoAI\start_server.bat`.
- `LIALO_AI_ART_PIPELINE_GUIDE.md` and setup §1–6 still describe the paid cloud route.

## Remaining configuration steps
0. Extract the zip into both folders (§2).
1. Open each folder in the Claude desktop app's Code tab, type `/context`, and confirm `CLAUDE.md` and the project skills appear. Approve the import prompt if shown.
2. Run `/lialo-qa` once to confirm the Godot version and the test commands.
3. Start ComfyUI and run `python tools/art_generation/lialo_local.py status`.
4. Decide on item 1 in §2.
5. Commit these files when ready (identical copies in both branches merge without conflict if kept identical).
