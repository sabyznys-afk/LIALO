# LIALO — PR & Branch Integration Register (`release/v0.5.0-rc`)

**Baseline SHA:** `ef255ea094ab0b345efd5449eb02efbba21e6c28` (`origin/main`)  
**Audit Date:** 2026-12-27  
**Policy:** No closed or diverged PR/branch is ever blind-merged. Every entry has verified ancestry, exact head SHA, file/scope audit, and explicit disposition.

---

## 1. GitHub Pull Requests (`#1`–`#7`)

| PR | Head SHA | Ancestor of `main`? | Unique Commits vs `main` | Files in PR Diff | Author / Date | Disposition |
| :--- | :--- | :---: | :---: | :---: | :--- | :--- |
| **#1** | `27398d74e45e3b285e6f779d7f410228f6b1dfbe` | **Yes** | `0` | — | Arnyt0 / 2026-12-08 | **MERGED** (`docs(ai-studio): add Claude setup report, CLAUDE.md, and AI agent entrypoint`) |
| **#2** | `725b8e7f332899f204fa85a1d23cf3de0509e193` | **Yes** | `0` | — | sabyznys-afk / 2026-12-09 | **MERGED** (`fix(audit): texture cache null-poison + WAV shared-resource isolation`) |
| **#3** | `b525d468ddbfcf6cb4555e62a5a2fda042d69d70` | **No** | `9` | `10` (`+995/-25`) | sabyznys-afk / 2026-12-10 | **PARTIALLY SUPERSEDED — Audit CI diff in Phase 2** |
| **#4** | `d5fdbc7379413a84165be23dd6d8d807f5e4544f` | **No** | `3` | `91` (`+60`) | Arnyt0 / 2026-12-10 | **REJECT / ARCHIVE** (reference PNG pack already archived under tag `archive/art-lialo-illustration-pack`) |
| **#5** | `5b1be28897a0f412e1aa22eeea0669715aaff57a` | **Yes** | `0` | — | Arnyt0 / 2026-12-13 | **MERGED** (`perf: recover OpenGL 3.3 frame budgets, lazy boot & feature audit for Jan 2027 release`) |
| **#6** | `aa905eaf013a6ba3d20b37ce7923a56dad9426a9` | **No** | `1` | `72` (`+1384`) | Arnyt0 / 2026-12-13 | **SELECTIVE REVIEW ONLY — Deferred to Phase 4** (gated on authorship/license + Godot check) |
| **#7** | `996a0e95dcfbb40e6f04cd9165d7d0a328e72f4a` | **No** | `2` | `96` (`+7238/-4`) | Arnyt0 / 2026-12-14 | **LARGELY ALREADY ON `main` — Verify in Phase 4** (do not re-merge PR branch) |

---

## 2. Detailed Forensic Notes on Unmerged PRs (`#3`, `#4`, `#6`, `#7`)

### PR #3 — `b525d46` (Session 4/5 Static Audit & CI Pipeline)
- **Merge base with `main`:** `725b8e7f332899f204fa85a1d23cf3de0509e193`
- **9 unique commits:** `29f5beb`, `5385f12`, `4be848c`, `31a1acb`, `f434f30`, `e8fec1f`, `7bf2f51`, `0852891`, `b525d46`.
- **Actual overlap with `main` (`ef255ea`):**
  - `.github/workflows/lialo-validation.yml` — **EXISTS on `main`** (diff vs PR #3: `9` lines changed).
  - `tools/run_all_verifiers_headless.gd` — **EXISTS on `main`** (diff vs PR #3: `46` lines changed).
  - `tools/verify_audio_wav_isolation.gd` — **EXISTS on `main`** (diff vs PR #3: `77` lines changed).
  - `Reports/LIALO_CI_ARCHITECTURE.md`, `LIALO_CI_IMPLEMENTATION_REPORT.md`, `LIALO_FINDINGS_REGISTER.md`, `LIALO_LOCAL_VERIFICATION_CHECKLIST.md`, `LIALO_REMOTE_STATIC_AUDIT_SESSION_4.md`, `LIALO_TEST_INFRASTRUCTURE_MAP.md` — **NOT on `main`**.
- **Disposition:** Do NOT merge PR #3 blindly. In **Phase 2**, inspect the 3-file diff to confirm `main` didn't lose any assertion or CI safeguard from PR #3, and verify whether `lialo-validation.yml` passes on `release/v0.5.0-rc`.

### PR #4 — `d5fdbc7` (`art/lialo-illustration-pack`)
- **Merge base with `main`:** `a09c6cb7b0a75d3df8253eac80b0670fbd324d1e`
- **Content:** `91` files populating `assets/lialo_illustration_pack/*` with duplicate copies of existing game PNGs as artist reference folders + `ARTIST_README.md`.
- **Presence on `main`:** `assets/lialo_illustration_pack/ARTIST_README.md` does **not** exist on `main`.
- **Archive tag:** `archive/art-lialo-illustration-pack` (`d5fdbc7`).
- **Disposition:** **REJECT for release branch.** Duplicating 90 reference PNGs inside `assets/` bloats repository and PCK exports without adding runtime functionality.

### PR #6 — `aa905ea` (`art/human-artist-review-gallery`)
- **Merge base with `main`:** `600325cdca41e9484b2468cbc1a523a08df82a98`
- **Content:** `72` files adding `docs/art_review/` Markdown galleries (`README.md`, `GALLERY_GUIDE.md`, `suits/*.md`, `characters/*.md`, `maps/*.md`, `relics/index.md`), `4` hand-drawn suit symbol candidate sets (`zalud`, `zelen`, `cerven`, `gula` with raw SHA-256 checksums referencing private gitignored `assets_raw_human/`), `metadata/asset_manifest.json`, and `tools/human_art_ingest.py`.
- **Presence on `main`:**
  - `docs/art_review/assets/suits/*.png` and `tools/human_art_ingest.py` **already exist on `main`**, modified from PR #6 (later gallery iteration added `*_candidate_32px.png` & `*_scale_card_check.png`).
  - `docs/art_review/README.md`, `GALLERY_GUIDE.md`, and `docs/art_review/suits/*.md` are **absent** from `main` (causing broken links in `README.md`).
- **License / Provenance Gate:** PR #6 README states *"review candidate only... Production files under `assets/` remain completely untouched until the Owner explicitly approves individual replacements."* No written third-party artist license/release document is committed in the repo.
- **Archive tag:** `archive/art-human-artist-review-gallery` (`aa905ea`).
- **Disposition:** **SELECTIVE REVIEW DEFERRED TO PHASE 4.** Do NOT merge PR #6. If any hand-drawn suit PNG is promoted into `assets/ui/suits/`, first record artist authorship/commercial-use sign-off in `ASSET_PROVENANCE_REGISTER.md` and inspect inside Godot renderer.

### PR #7 — `996a0e9` (`feat/character-renaissance-theodoric-capone`)
- **Merge base with `main`:** `186cbc0e64863b4c1d589cac89976da9a74051f3`
- **Content:** `96` files adding Option C 3D Woodcut Renaissance benchmarks for **Magister Theodoric** (`theodoric`) and **Al Capone** (`prohibicia_capone`), LOD0+LOD1 GLBs, textures, `*.blend` sources, `character_renaissance_rig.gd`, `character_renaissance_3d.gdshader`, showcase scene, audit JSONs, and review GIFs/MP4s.
- **Presence on `main`:**
  - **ALL runtime GLBs, textures, shader, and rig script ALREADY EXIST on `main` (`ef255ea`)!**
  - Specifically, `git diff 996a0e9..HEAD -- scripts/battle/character_renaissance_rig.gd` shows `main` is strictly **ahead** (`+16` lines adding `get_preload_paths()`).
  - Only `docs/character_renaissance/README.md`, turntable `*.gif`/`*.mp4`, and `05_ingame_battle_table/*.png` are absent from `main` (plus `main` has generated `.import` files for the textures/GLBs).
- **Disposition:** **DO NOT re-merge PR #7.** In **Phase 4**, QA the already-integrated Theodoric & Capone Option C rigs directly on `release/v0.5.0-rc` (LOD, scale, frame time, clipping across `1366×768` / `1920×1080` / `3440×1440`). Optionally port `docs/character_renaissance/README.md` only if wanted for archival review docs.

---

## 3. Active & Local Diverged Branches

| Branch / Ref | Head SHA | Ahead / Behind `main` | Diff vs Merge Base | Notes & Disposition |
| :--- | :--- | :---: | :--- | :--- |
| **`origin/feat/ch1-bw-motion-comics`** | `8f4978425c3fcd3265845670bf8eec735da02fd5` | **+86 / -0** | `2,234 files, +80,783 / -9,918` | **CRITICAL DECISION FOR OWNER:** Major parallel Steam Demo arc (Ch1 B&W comics, Prehistoric Ukraine `pravek_ua`, `Windows Demo` preset, Phase 4–8 fixes, Phase 5 Waves 1–4, `PROJECT_STATE_AUDIT.md`, `reports/` exclusion fix `45723f2`). Strictly fast-forwardable ahead of `main`, **NOT part of `release/v0.5.0-rc` baseline**. |
| `feat/ch1-bw-motion-comics` *(local `D:\downpour-godot`)* | `dcd476ae705a916f6dab79c4c36f6d1c45b8080f` | **+78 / -0** | `2,192 files, +74,285 / -9,255` | 8 commits behind `origin/feat/ch1-bw-motion-comics` (`77402a1`..`8f49784`). Main workspace has uncommitted changes; left completely untouched. |
| `future-update` *(local)* | `5c536671e04e94559d812bed2a4f49078fffc93d` | **+4 / -152** | `36 files, +2,763 / -25` | Friend MP Draft, Character Passives, Steam 1v1 Bridge, Ranked Ladder. **DEFERRED post-v0.5.0 demo** per plan & `AGENTS.md`. |
| `art/v0.5.0-art-renaissance` *(wt: `D:\downpour-godot-art`)* | `b316ca9be4831461670d4130e83f3abc794d5fac` | +1 / -131 | `25 files, +1,788` | Commit explicitly notes *"art gate FAILED, cast conversion on hold"*. **REJECT.** |
| `feat/premium-3d-planet-globe` *(wt: `D:\downpour-godot-wt-globe`)* | `7c6e35fadc6320efde8ff1a761751927be42c154` | +3 / -47 | `7 files, +196 / -91` | Globe top-down zoom & close-up tweaks + 200-credit plan. Tagged `archive/feat-premium-3d-planet-globe-2026-12-16`. **KEEP OUTSIDE `release/v0.5.0-rc`.** |
| `feat/globe-egypt-visual-expansion` *(local)* | `001200db8025589af881413ca401b466602a4afc` | +2 / -60 | `131 files, +6,815 / -358` | Pre-rendered video intro + GIS globe expansion. Tagged `archive/feat-globe-egypt-visual-expansion-2026-12-16`. **KEEP OUTSIDE `release/v0.5.0-rc`.** |
| `feat/campaign-visual-quality-overhaul` *(local)* | `1e05ccf6663f96df209d2d1ea177d8435837d53f` | 0 / -61 | — | Already merged into `main`. |
| `integration/world-globe-char-perf-overhaul` *(local)* | `311a04ceea11d56ca4e581120b24691214f72212` | 0 / -62 | — | Already merged into `main`. |

---

## 4. Existing Local Worktrees

| Path | HEAD | Branch |
| :--- | :--- | :--- |
| `D:\downpour-godot` | `dcd476a` | `feat/ch1-bw-motion-comics` *(dirty — untouched)* |
| `D:\downpour-godot-art` | `b316ca9` | `art/v0.5.0-art-renaissance` |
| `D:\downpour-godot-wt-globe` | `7c6e35f` | `feat/premium-3d-planet-globe` |
| `D:\downpour-godot-wt-main` | `63a16e9` | *(detached HEAD)* |
| `D:\downpour-godot-wt-release-v050-rc` | `ef255ea` | `release/v0.5.0-rc` *(Phase 0 clean baseline worktree)* |
