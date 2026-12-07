# LIALO — Character Art Audit (v0.5.0 Art Renaissance)

**Status:** READY FOR REVIEW · **Branch:** `art/v0.5.0-art-renaissance`
**Evidence:** [`docs/art_renaissance/`](docs/art_renaissance/) (contact sheets and in-engine before/after), full-resolution captures in `screenshots/v050_art_renaissance/{before,after}/` (gitignored, regenerate with `tools/capture_v050_art_renaissance.gd`).

Evidence levels follow `AGENTS.md` §6: **Implemented**, **Visually Inspected** (GPU capture read by the agent), **Human Tested** (not yet).

---

## 1. What a "character" is in production

| Representation | Source | Used by | Verdict |
| :--- | :--- | :--- | :--- |
| 2.5D rig, 4 layers | `assets/characters/25d_multi/<id>/{L1_torso,L2_head,L3_prop,glow}.png` (768×1024 RGBA) | `battle_table_3d.gd::_spawn_25d_multi_puppet` for all 29 opponents and Theodoric; streamed by `core/resource_streamer.gd` | **Source of truth** |
| Legacy single-layer bust | `assets/characters/25d/<id>_body.png`, `<id>_glow.png` | No game code loads them (only old `tools/build_*` scripts) | Unused; keep until a cleanup pass archives them |
| Comic cut-outs | `assets/story/comics/*/p*_L1_mid.png` | `comic_cutscene_player.gd` | Cut from rig art: Caesar, Ramesses, Theodoric etc. match their rigs |
| Comic model sheets | `assets/story/sheets/sheet_*.png` (anne_bonny, caesar, capone, charles4, ramesses, theodoric…) | Reference only (`verify_story_comics` checks Theodoric's) | Consistent with rigs |
| MP seats | crest sprites (`mp_battle_table_3d.gd`) | Multiplayer | Players are crests, not characters; no identity conflict |

No character-select screen exists: the player is unseen; rivals are chosen by era/tier (`_resolve_opponent_character_25d_id`). Victory and defeat use the same rig, driven by the CharacterPresenter (not modified).

## 2. Method

1. Composited all 29 rigs (L1+L2+L3) into one contact sheet; measured luminance/saturation of every `L1_torso` (opaque pixels).
2. Captured every rig **on the real battle table** under OpenGL 3.3 (RTX 4060, GL 3.3.0) at 1366×768 and 1920×1080 with the Task 3 review camera, HUD hidden (`tools/capture_v050_art_renaissance.gd`, section `chars`).
3. Zoomed crops for defects (rings, faces, desk props).

## 3. Character-by-character findings

Legend — **Keep**: on-model, no change. **Fixed**: changed in this pass. **Debt**: needs new painted art (no generator available, see final report §7).

### Era I — Antika

| Rig | Silhouette / identity | Findings | Action |
| :--- | :--- | :--- | :--- |
| `antika_khaemwaset` | Nemes + scale pauldron + khopesh; reads instantly | Strong woodcut, clean taper | Keep |
| `antika_amenhotep` | Bald priest, ankh, scroll | Wide lower robe (551 px bottom span) hidden by the card fan in game | Keep (bottom taper noted, not visible in play) |
| `antika_hypatia` | Dark mantle, astrolabe + scroll | Same wide robe bottom (605 px); face excellent | Keep (as above) |
| `antika_ramesses` | Striped nemes, crook, scarab | Scarab glow is story-magical — allowed | Keep |

### Era II — Rím

| Rig | Findings | Action |
| :--- | :--- | :--- |
| `rim_flavius` | Grey-haired legate, scale cuirass; flagship quality | Keep |
| `rim_crixus` | Gladiator, sword, chest ember | Keep |
| `rim_cassius` | Lorica + helmet under arm. **Neon red ruby with a painted glow halo on the hand** (`L1_torso` + `glow.png`) | **Fixed**: garnet stone, halo pulled to skin tone, ring removed from glow map (2,449 + 5,505 px) |
| `rim_caesar` | Laurel, red paludamentum. **Same neon ring halo** | **Fixed** (6,574 + 7,068 px) |

### Era III — Stredovek

| Rig | Findings | Action |
| :--- | :--- | :--- |
| `stredovek_bohus` | Mail coif, axe, small amber orb | Keep |
| `stredovek_enrico` | Plague-mask doctor; unique silhouette | Keep |
| `stredovek_jindrich` | Beret + plume, fur, gold chain | Keep (style reference) |
| `stredovek_karel` | Crown, orb; wide cloak bottom (501 px) | Keep |

### Era IV — Objavy

| Rig | Findings | Action |
| :--- | :--- | :--- |
| `objavy_calico` | Bandana, pistols, lantern | Keep |
| `objavy_bartholomew` | Tricorn; compass glow slightly cyan | Keep (magical compass); Debt: retint to muted teal on next repaint |
| `objavy_norrington` | Bicorne, spyglass; flagship | Keep |
| `objavy_anne_bonny` | Red hair, cutlass, red gem pendant | Keep |

### Era V — Prohibícia

| Rig | Findings | Action |
| :--- | :--- | :--- |
| `prohibicia_nitti` | Fedora, cigarette | Keep |
| `prohibicia_guzik` | Bowler, glasses, ledger | Keep |
| `prohibicia_warden` | Peaked cap, keys | Keep |
| `prohibicia_capone` | White fedora, tommy gun, red rose | Keep |

### Act VI and expansion rigs

| Rig | Before | After | Notes |
| :--- | :--- | :--- | :--- |
| `theodoric` | Hooded figure with teal lantern | — | Keep (teal is his lantern identity; comic balloon now matches the rig's smoked-glass teal instead of neon cyan) |
| `exp_barnabas` | lum 0.301 / p90 0.668 / **sat 0.650** — glossy storybook colour | lum 0.212 / p90 0.484 / sat 0.438 | **Fixed** (harmonized) |
| `exp_barnacle_bob` | 0.269 / 0.644 / 0.442 | 0.213 / 0.523 / 0.373 | **Fixed** |
| `exp_ptolemos` | **0.482** / **0.874** / 0.414 — brightest rig in the game | 0.273 / 0.561 / 0.360 | **Fixed**; gamma capped at 1.6 to keep his skin tone |
| `exp_tommy_twohats` | 0.251 / 0.799 / 0.307 | 0.178 / 0.455 / 0.282 | **Fixed** |
| `exp_unnamed_scribe` | 0.258 / 0.667 / 0.254 | 0.206 / 0.517 / 0.314 | **Fixed**; Debt: scroll still carries scribble pseudo-text |
| `exp_vaelen` | 0.286 / 0.644 / 0.236 | 0.225 / 0.430 / 0.239 | **Fixed** |
| `exp_vexillus` | 0.414 / 0.873 / 0.395 | 0.230 / 0.577 / 0.349 | **Fixed** |
| `exp_zdislava` | 0.400 / **0.931** / 0.328 — pure-white wimple | 0.219 / 0.601 / 0.348 | **Fixed** (wimple now parchment) |

Remaining expansion-rig debt (needs repainting, not grading): all eight still have desk props drawn at the bottom of the canvas (coins and goblet, barrel, ink pot, chips and cards, abacus and book, gavel, book). In play the card fan covers most of them (verified in the in-engine captures), so this is **Debt P2**, not a visible defect at gameplay camera distance.

## 4. Harmonization method (`tools/v050_character_harmonize.py`)

One transform per character, fitted on `L1_torso` and applied identically to `L1`, `L2`, `L3`; alpha asserted unchanged:

1. Chroma scaled toward mean saturation 0.33 (never increased).
2. Midtone gamma solved for mean luminance 0.265 (capped 1.0–1.6), highlight knee at 0.50 compressing toward p90 0.62.
3. Parchment wash on lights (`#FFF0D1` multiply up to 55 %), walnut-ink mix in deep shadows.
4. Carved contour: Sobel-edge darkening up to 32 %.
5. Printed tooth: deterministic mottling ±5 % + fine grain ±2.5 %.
6. Lower 30 % of the canvas settles up to 28 % darker toward the table line.

Originals are recoverable from git at `7879cfa`. The tool is **not idempotent** — run it on original art only (`--comics-only` re-runs just the comic ring fixes). The fitted parameters per rig are printed by the tool (`--report path.json` writes them).

## 5. Consistency checks

| Check | Result |
| :--- | :--- |
| Head/torso/prop layers graded together | Yes — one parameter set per rig; seams invisible in composite and in engine |
| Rig vs comic cut-out (Caesar, Ramesses, Theodoric, Anne Bonny) | Same source art. The ring fix was applied to the rig **and** to the three comic Caesar cut-outs (`COMIC_BOSS2_PHASE2 p1`, `COMIC_ERA2_INTRO p2`, `COMIC_ERA2_WIN p2`), so the garnet signet matches everywhere |
| Alpha / silhouette unchanged | Asserted in tool; shadow-silhouette quad unchanged |
| Glow maps | Unchanged except two ring removals |
| Presentation code | Not touched (`CharacterPresenter`, `CombatPresentationDirector`, `character_rig_3d.gd`, `battle_table_3d.gd`) |

## 6. Next character work (needs a generator or an illustrator)

1. Repaint the eight expansion rigs from the waist down without desk props, keeping the harmonized heads (spec in the final report §7.1).
2. Clean the Unnamed Scribe's scroll to neutral hatching.
3. Optional reaction frames (anticipation/hit/victory) per boss, as the v0.4.3 roadmap proposed.
