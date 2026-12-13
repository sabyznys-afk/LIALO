# LIALO Campaign Reimagining, Human Art Renaissance & UX Overhaul — Executive Plan

**Branch:** `feat/campaign-overhaul-renaissance` (branched from `fix/performance-release-jan-2027` @ `5b1be28`, importing PR #6 gallery cleanly from `art/human-artist-review-gallery` @ `aa905ea`)  
**Public Baseline:** `main` @ `600325c` (untouched; PR #5 & PR #6 left unmerged for owner review)  
**Target Release:** January 31, 2027 (`Godot 4.7.2-stable`, `GL Compatibility / OpenGL 3.3`, Windows x64, `1366×768` base viewport)  

---

## 1. Mission Objectives & Non-Negotiable Guardrails

1. **Two-Level Campaign Map Architecture (Priority 1):**
   - Replace direct entry into 3D mountain overview (`WORLD_3D`) as the player-facing campaign selector with an illustrated **Global 2D Historical Atlas** (`GlobalCampaignAtlas2D`) linking all 5 historical eras as one cohesive cartographic journey.
   - Upgrade each regional campaign map into a **Top-Down 2.5D Environmental Diorama** (`RegionalEnvDiorama25D` + `RegionalMap25D` for Eras I–III & V; expanded `PirateOceanMap3D` for Era IV).
   - Expand campaign structure from **20 main stops** (`5 × 4`) to **50 meaningful playable encounters** (`5 × 10`), integrating all 4 existing main bosses, existing side contracts, new tactical trials, elites, and faction/event pacts with lossless `SaveStore` projection.
2. **Human Art Renaissance (Zero Unauthorized AI Redraws):**
   - Preserve the 4 hand-drawn suits (`zalud`, `zelen`, `cerven`, `gula`) and private raw sketches (`assets_raw_human/`).
   - **Tabletop Relics (`TRELIC_*`) are FROZEN & APPROVED — zero redesign.**
   - Audit all **29** characters (`21` core + `8` `exp_*`) and expand `docs/art_review/` with clear statuses (`Approved`, `Ready for Owner Review`, `Needs Human Artist`, `Needs Revision`, `Rejected`, `Production Integrated`) and provenance.
3. **Gameplay UX Overhaul (`>= 50%` Text-to-Visual Replacement):**
   - Record quantitative baseline of battle instructional/explanatory text (`15` eligible text-bearing HUD channels out of `16` recurring combat HUD surfaces in `battle_table_3d.gd` + `tutorial_director.gd`).
   - Replace `>= 50%` (target `>= 60%`) of repetitive gameplay text banners/captions/instructions with a reusable woodcut **Visual Grammar** (`GameplayVisualGrammar`), preserving Reduced Motion and 10-locale hover tooltips / Inspector Drawer fallback.
4. **Motion Comic Clarity & Audio Identity:**
   - Panel-by-panel audit of all **27** comics (`80` panels) (`7` `HIGH`, `35` `MEDIUM` shadow-crushed panels; `3` duplicate BG groups, `2` duplicate MID groups) and non-destructive shader + review candidate polish.
   - Wire all **11** verified owner `bgm_*.mp3` compositions + `amb_tavern.wav` into an era-specific non-repeating `MusicDirector` pool system without altering the 5-bus `GameAudio` mixer.
5. **Mandatory Shared AI Toolchain (`D:\GameDevelopmentInfrastructure` -> LIALO):**
   - Publish reproducible, secret-free documentation and verification scripts under `docs/development/` and `tools/ai_toolchain/` and mandate them in `AGENTS.md` and `CLAUDE.md`.
6. **Performance & Regression Protection:**
   - Protect all OpenGL 3.3 gains achieved in PR #5 (`< 5s` cold boot, `< 1.5s` battle load, `< 450` world map draw calls, `< 900` battle draw calls, `< 20 ms` Power VFX, `<= 8` active lights per 3D viewport, 0 leaked orphans).

---

## 2. Verified Phase 0 Baseline Snapshots

| Domain | Verified Code / Disk Reality (`baseline_audit.json`) | Key Gap Addressed |
|---|---|---|
| **Campaign Scope** | `5` eras × `4` main stops (`ERA_STAGES` = 20) + `12` detached `SIDE_CONTRACTS` + `14` `TAVERN_EVENTS` + `ACT_VI_CONTRACT` | Fragmented menus; only 4 nodes on regional maps; target is cohesive **50** encounters |
| **Maps** | `WORLD_3D` uses `433 dc`; `RegionalMap25D` renders static 2D texture + cloud sprite (`133 dc`); `PirateOceanMap3D` uses live 3D ocean (`803 dc`) | `WORLD_3D` lacks a cohesive 2D historical atlas; 4 of 5 regions lack top-down 2.5D environmental identity |
| **Characters** | `29` rigs in `assets/characters/25d_multi/` (`768×1024`, 4 layers each); `18` Keep, `3` Minor Cleanup, `8` `exp_*` flagged AI/smooth | Need complete matrix, priority human paint-over/redraw briefs, and expanded gallery tracking |
| **Gameplay UX** | `15` eligible text-bearing HUD channels (`16` total recurring HUD surfaces, `1` numeric equation excluded) | Players read verbose banners/subtitles instead of immediate pictograms, chains & gestures |
| **Motion Comics** | `27` comics, `80` panels (`7` `HIGH`, `35` `MEDIUM` dark-crushed panels; `3` dup BG sets, `2` dup MID sets) | Excess walnut/ink crush hides facial features & silhouettes; need non-destructive lift + review candidates |
| **Audio** | `11` `bgm_*.mp3` + `amb_tavern.wav` cleanly mastered (`-14.9` to `-17.2 LUFS`); stage 0–2 uses only `era_*`/`battle_calm`/`battle_epic` | Single-track repetition within long eras; need non-repeating era/trial/elite/boss pools |
| **Shared Toolchain** | `D:\GameDevelopmentInfrastructure\` contains `Gemini/` (76 files), `Claude/` (145 files), `KnowledgeBase/` (15 files) | Lives outside `LIALO` repo; onboarding teammates lacks in-repo portable setup & secret-scan guard |

---

## 3. Phased Execution Schedule

| Phase | Scope | Primary Deliverables | Exit Gate |
|---|---|---|---|
| **Phase 0** | Full Production Audit | 8 reports in `reports/campaign_overhaul/` + `audit_campaign_overhaul_baseline.py` + `phase_0_audit.md` | Committed cleanly on `feat/campaign-overhaul-renaissance` |
| **Phase 1–2** | Global 2D Atlas + 2.5D Regional Maps | `CampaignEncounterAtlas` (50 encounters), `GlobalCampaignAtlas2D`, `RegionalEnvDiorama25D` (Antika prototype -> all 5 eras), `PirateOceanMap3D` 10-node upgrade, `SaveStore` migration v250 | Headless suite green + clean transitions |
| **Phase 3** | Gameplay UX Overhaul | `GameplayVisualGrammar` + `battle_table_3d.gd` integration replacing `>= 50%` instructional text | Quantitative Before/After >= 50% + Reduced Motion verified |
| **Phase 4 & 6** | Music Pools + Comic Clarity + Gallery | `MusicDirector`, shader shadow lift, `build_art_review_expansion.py`, expanded `docs/art_review/` | All 11 BGMs pooled, comic/char review sheets published |
| **Phase 7** | Mandatory Shared AI Toolchain | `docs/development/AI_TOOLCHAIN*.md`, `tools/ai_toolchain/`, `AGENTS.md` / `CLAUDE.md` policy | `verify_toolchain.py --secret-scan` 0 findings |
| **Phase 8** | Final QA & Visual Sign-Off | `verify_campaign_overhaul.gd` + 9 legacy suites + 1× OpenGL 3.3 capture pass (`8` PNGs) + Graphify update | All checks green, branch pushed to `origin` |
