# LIALO — Phase 5: Player Experience, Art Direction & World Quality Planning Report

- **Date:** 2026-12-22
- **Mode:** **PLANNING-ONLY** *(zero gameplay code, scenes, shaders, textures, models, audio, or project settings modified; zero assets generated or purchased; zero commits/pushes/merges)*
- **Repository:** `sabyznys-afk/LIALO` (`D:\downpour-godot`)
- **Primary Branch:** `feat/ch1-bw-motion-comics`
- **Inspected Local HEAD:** `e2009df` *(8 commits ahead of `origin/feat/ch1-bw-motion-comics` at `53dc5e45fe0bdbc483ad70f78e5b51ac27013453`)*
- **Latest Exported Demo Build:** `D:\downpour-godot\dist\qa\phase4_2\a8dae19\LIALO_Demo.exe` (`803,479,616` B / `766.26 MB`, SHA-256 `474C7A6ECB3745D48378FB3AB694FE0C3A4E20418412EE1D1B3940B084DDEBE6`, `dirty=false`, `0.5.0-demo-phase4.2`, Godot `4.7.2.stable`, `GL_COMPATIBILITY`)
- **Canonical To-Do Backlog:** [`docs/development/PHASE5_PLAYER_EXPERIENCE_TODO.md`](../development/PHASE5_PLAYER_EXPERIENCE_TODO.md) (`32` structured tasks: `P5-01`–`P5-32`) and root [`TO-DO-LIST.md`](../../TO-DO-LIST.md)

---

## 1. Executive Summary

Hands-on review of the latest Phase 4.2 build (`a8dae19` / `e2009df`) proves that LIALO now has a **verified, playable systemic and build-provenance foundation** — CW `+Y` solid Tiber bridge deck, 25/25 explicit opponent GLB mappings, official 4 card suit emblems routed through `SuitIdentityRegistry`, canonical lore, zero comic sword SFX, and fixed Phase 2 multi-card AI.

However, **visual cohesion, UI modernity, map polish, loading responsiveness, wildlife orientation, and audio pipeline unity still prevent the demo from feeling like a finished studio showcase**. Direct source-code, asset-import, and screenshot inspection uncovered **14 concrete, reproducible defects** behind the player's feedback (including a backwards-flight `sign(spd)` math bug on 50% of Prehistoric birds, a `0.78s` vs `1.90s` Lobby card alpha pop-in, `mipmaps/generate=false` across Prehistoric & Roman ground/rock textures, missing `"default_zoom"` causing Roman pin hitbox mismatch, detached procedural cyan lightning overlays in comic P4/P5, dual competing BGM engines, and synchronous 1-frame world/battle builds freezing loading spinners).

This roadmap converts every verified finding into **32 prioritized, dependency-mapped tasks** (`P0`: 9 | `P1`: 14 | `P2`: 6 | `P3`: 3), separating **28 Current Demo** improvements from **4 Final Release** initiatives (strictly deferring unique per-era battle arena interiors so the external demo battle environment stays untouched).

---

## 2. Current Project State

### 2.1 Git & Export Baseline
| Field | Inspected Value |
|---|---|
| Local Branch | `feat/ch1-bw-motion-comics` |
| Local HEAD | `e2009df` (`docs(phase4.2): build provenance recovery report, clean manifest (a8dae19) & extracted-EXE OpenGL screenshots`) |
| Remote Branch | `origin/feat/ch1-bw-motion-comics` @ `53dc5e4` (local is 8 commits ahead) |
| Dirty Working Tree | Zero tracked code/asset edits; only pre-existing `graphify-out/*` index updates from Phase 4.2 |
| Verified QA Build | `dist/qa/phase4_2/a8dae19/LIALO_Demo.exe` (`dirty=false`, `GL_COMPATIBILITY`) |
| Stale Archives Still on Disk | `dist/demo/LIALO_Demo.exe`, `dist/demo/LIALO_Demo.zip`, `dist/demo/LIALO_Demo_Windows_x64.zip` *(referenced by `Windows\Recent\LIALO_Demo_Windows_x64.lnk` — pre-Phase-4!)* |

### 2.2 Inspected Existing Documentation
- [`docs/story/LIALO_LORE_CANON.md`](../story/LIALO_LORE_CANON.md) — present, authoritative canon lock (Phase 4).
- [`docs/reports/PHASE4_1_FINAL_ACCEPTANCE_REPORT.md`](PHASE4_1_FINAL_ACCEPTANCE_REPORT.md) — present (`a34593c`).
- [`docs/reports/PHASE4_2_BUILD_AND_RUNTIME_RECOVERY_REPORT.md`](PHASE4_2_BUILD_AND_RUNTIME_RECOVERY_REPORT.md) — present (`a8dae19` / `e2009df`).
- [`docs/reports/GAME_ENJOYABILITY_AUDIT.md`](GAME_ENJOYABILITY_AUDIT.md) — present (Phase 1 baseline `6.6/10` + Phase 2 `7.6/10` update + Phase 3 addendum).
- [`docs/reports/GAMEPLAY_IMPROVEMENT_IMPLEMENTATION_REPORT.md`](GAMEPLAY_IMPROVEMENT_IMPLEMENTATION_REPORT.md) — present (`270`-match deterministic before/after simulations).
- [`ART_DIRECTION_MASTER.md`](../../ART_DIRECTION_MASTER.md), [`docs/ai-studio/PROJECT_CONTEXT.md`](../ai-studio/PROJECT_CONTEXT.md), [`docs/ai-studio/NEVER_GET_TO_BACKLOG.md`](../ai-studio/NEVER_GET_TO_BACKLOG.md), and root [`TO-DO-LIST.md`](../../TO-DO-LIST.md).

### 2.3 What Already Works & Must NOT Be Redesigned
1. **3D Global World Globe visuals** (`scripts/ui/global_world_globe_3d.gd`, `globe_space_environment.gd`) — explicitly approved by owner; functional unlock/error-handling fixes only (`P5-01`).
2. **3D Battle Table geometry & standard playing-card presentation** (`scripts/battle_table_3d.gd`, `assets/cards/`) — keep untouched for the demo; HUD refinements only (`P5-18`, `P5-19`). Battle arena interiors are strictly deferred to Final Release (`P5-30`).
3. **Official 4 transparent card suit emblems** (`assets/ui/suits/official/{cerven,zelen,zalud,gula}.png`, `SuitIdentityRegistry`) and **Lobby `LIALO` branding** (`assets/lobby/title_lialo.png`).
4. **Phase 2 gameplay/AI improvements** — multi-card AI combos, smart Queen majority-suit selection, fixed `"master"` difficulty (zero silent mercy), `P2_BONE_TALLY`, `SPEC_ERA_KRAKEN` fix, and opt-in `GameplayAnalytics`.
5. **Phase 4.2 verified fixes** — CW `+Y` solid Roman Tiber bridge deck, 25/25 explicit opponent GLB mappings (`prv_*`, `opp_antika.glb`, `rim_centurion.glb`, `rim_caesar.glb`), canonical lore, ElevenLabs 8-panel EN+CS prep package (`docs/audio/elevenlabs_opening_comic/`), and verified zero comic sword SFX (`bgm_comic_global_opening.mp3`).

---

## 3. Player Feedback Summary

| Feedback Area | Owner Observation | Mapped Task(s) |
|---|---|---|
| **Opening Comic** | P1, P6, P8 strong (check P7); P2, P3 (bad building), P4 don't match; P5 sky animates fragments; electric FX look pasted on top | `P5-03`, `P5-04`, `P5-05` |
| **UI Colors & Typography** | Too much brown & yellow across `Continue to Campaign`, panels, encounters, buttons, loading screen; preserve Globe & Battle Table | `P5-07`, `P5-08`, `P5-10`, `P5-11` |
| **Prehistoric Map & UX** | Add typewriter `Prehistoric Ukraine` hover title; fix frozen loading indicator; map too flat; grainy close-up grass; soft rocks; grey bridge blocks; too many birds flying slowly/backwards; evaluate clouds | `P5-06`, `P5-12`, `P5-13`, `P5-14`, `P5-15`, `P5-16`, `P5-17` |
| **Battle HUD** | Remove `LOG` button (no empty slot); move `Veto Hand` into `?` help; animate `?` better; inspire HP icon with official red heart suit emblem | `P5-18`, `P5-19` |
| **Future Battle Arenas** | Unique themed battle environments (tent, pyramid, Roman chamber) — **NOT in current demo** | `P5-30` *(Final Release)* |
| **Gameplay Enjoyment** | Make matches genuinely fun to replay Voluntarily ("one more match") | `P5-24`, `P5-25`, `P5-26`, `P5-28` |
| **Rome Map** | Floating progression buttons; improve buildings & materials; fix fragmented rectangular roads; replace blocky Minecraft-like sheep | `P5-02`, `P5-21`, `P5-22` |
| **Egypt Access & Audit** | Still cannot open Egypt; verify full real click route + audit Egypt visuals | `P5-01`, `P5-23` |
| **Lobby & Tutorial** | Cards pop in ~0.5s after lobby appears; keep `TUTORIAL` button for demo, feature-gate for final release | `P5-20`, `P5-31` |
| **Audio** | Occasional wrong playback; audit & wire unused assets cleanly without buying audio | `P5-09`, `P5-27` |
| **Architecture & Perf** | Review monoliths & plan `Low/Medium/High/Ultra` OpenGL 3.3 hardware scalability | `P5-29`, `P5-32` |

---

## 4. Verified Current Defects (Code- & Screenshot-Proven)

| # | Defect | Exact Evidence (`file:line` / Screenshot) | Root Cause | Task |
|---:|---|---|---|---|
| 1 | Comic panel style split | `docs/reports/phase4_2_screenshots/1600x900/comic_overview_p1_p8.png` | P2 (daylight scholar), P3 (Victorian snow tower), P4 (flat-lit interior) clash with ink-black chiaroscuro P1/P6/P7/P8 | `P5-03` |
| 2 | Pasted-on cyan electric VFX | `scripts/ui/comic_cutscene_player.gd:927–1047` | `_draw_cinema_fx()` renders smooth cyan `draw_circle`/`draw_polyline` arcs at legacy UVs (`0.440, 0.435`, `0.505, 0.220`) | `P5-04` |
| 3 | P5 fragmented sky animation | `assets/story/comics/COMIC_GLOBAL_OPENING/p5_L1_mid.png` (`76 B`), `p5_L2_fx.png` (`76 B`), `p5_emissive.png` (`397 KB`) | Blank mid/FX layers leave only static emissive patch flickering over flat `p5_L0_bg.png` | `P5-05` |
| 4 | Brown/yellow UI saturation | `scripts/ui/lialo_theme.gd:17–41`; hardcoded duplicates in `campaign_hud_common.gd:27–30`, `regional_map_25d.gd:509–524`, `comic_cutscene_player.gd:358`, `globe_travel_transition.gd:399` | Global walnut/gold token baseline + duplicated per-script color literals | `P5-07`, `P5-10`, `P5-11` |
| 5 | Frozen loading spinner | `globe_travel_transition.gd:225–236`; `downpour_root.gd:2413–2464`; `scene_loading_coordinator.gd:244–268` | Single-frame synchronous `set_era()` inside `cloud_peak_reached` + 4 coarse synchronous battle activation steps | `P5-06` |
| 6 | Birds flying backwards & crowded | `scripts/world/campaign_ambient_wildlife.gd:28–29, 66–68, 139` | Odd-indexed birds get `spd = -speed`, but `dx = -sin(ang)*rx`, `dz = cos(ang)*rz` omits `signf(spd)` → 50% fly tail-first | `P5-16` |
| 7 | Grainy grass, flat steppe, soft cliffs, grey bridge blocks | `pravek_ua_steppe_grass.png.import` (`mip=false`), `campaign_terrain_3d.gdshader:4–9`, `regional_env_diorama_25d.gd:1037–1066, 1436`, `pravek_bridge.png` | Missing mipmaps, no anisotropy, mismatched `rome_tuscan_grass_normal.png`, clamped pads `[0.28, 1.35]`, `SphereMesh` waterfall cliffs, flat untextured bridge blocks | `P5-13`, `P5-14`, `P5-15` |
| 8 | Floating Roman pins | `regional_env_diorama_25d.gd:846–857, 1008`; `regional_map_25d.gd:530–618`; `rome_campaign_world_builder.gd:656–669` | Missing `"default_zoom"` in `get_camera_state()`, 1-frame parent/SubViewport projection lag, pre-pad `sample_height`, stations detached from buildings | `P5-02` |
| 9 | Segmented Roman roads, tree clipping, cube sheep, `512` `mip=false` textures | `rome_campaign_world_builder.gd:527–563, 817–828`; `campaign_ambient_wildlife.gd:38–40, 218–290`; `assets/textures/regional_env/rome_*.png.import` | Non-mitered disconnected quads, foliage ignores `road_polylines`, 6-`BoxMesh` sheep sliding on `+X`, all 6 Roman texture pairs `512×512` `mip=false` | `P5-21`, `P5-22` |
| 10 | Egypt access friction & visual gaps | `global_world_globe_3d.gd:1475, 2013`; `globe_travel_transition.gd:269–274`; `egypt_map.png`; `antika_desert_sand.png.import` (`mip=false`) | Stale `dist/demo/*`, silent landmass clicks, inconsistent unlock helper, silent load abort, harsh canyon cliffs, segmented dark road + pebble spam | `P5-01`, `P5-23` |
| 11 | Lobby card pop-in | `scripts/downpour_root.gd:5616–5676` | `lobby_intro_active` flips `false` at `0.78s`, jumping past `(lobby_intro_time - 1.90)/0.85` fade (`0.0 → ~0.66` in 1 frame) | `P5-20` |
| 12 | Battle HUD clutter & legacy heart | `combat_log_drawer.gd:25–47`; `battle_table_3d.gd:10298–10342, 10926`; `heartbeat_hp_display.gd:16–20`; `mixed_suit_hand.png` | `LOG` pill still visible; `Veto Hand` standalone at bottom-left; legacy `heart_2d_player.png` instead of `cerven.png` | `P5-18`, `P5-19` |
| 13 | Audio pipeline conflicts & unused stems | `downpour_root.gd:1088–1165`; `music_director.gd:30–85`; `campaign_story_data.gd:282`; `power_card_vfx_showcase.gd:1830–1832` | Dual BGM players, `pitch_scale = 0.93` detune, missing `"pravek_ua"` pool, broken `"ambient_steppe"`, 40 unused `shift`/`tail` stems, 36 duplicate hash groups | `P5-09`, `P5-27` |
| 14 | Monolith size & incomplete GPU tiers | `battle_table_3d.gd` (`21,365 L`), `downpour_root.gd` (`9,872 L`), `graphics_quality.gd` (`3` tiers only), `regional_env_diorama_25d.gd:270` | Hardcoded `MSAA_DISABLED`, no `ultra` preset, no foliage/wildlife/draw-distance/anisotropy scaling | `P5-29`, `P5-32` |

---

## 5. Comic Art Direction Proposal

### 5.1 Master Reference Standard
- **Primary Visual References (Preserve Unmodified):**
  - `assets/story/comics/COMIC_GLOBAL_OPENING/p1_L0_bg.png` — Deep-black cosmic void, crisp high-contrast stippled Earth, luminous ink rim.
  - `assets/story/comics/COMIC_GLOBAL_OPENING/p6_L0_bg.png` (+ `anim_layers/p6_comets_meta.json`) — Stark chiaroscuro woodcut planet curvature, directional ink streaks, integrated comet sprites.
  - `assets/story/comics/COMIC_GLOBAL_OPENING/p8_L0_bg.png` — Cinematic silhouetted hero overlooking expansive engraved prehistoric valley, rich blacks, atmospheric horizon light.
- **Core Style Rules (All 8 Panels):** Pure neutral grayscale (`max_chroma = 0`), deep `#050505`–`#121212` blacks occupying **40–60%** of frame weight, crisp `#EAEAEA`–`#FFFFFF` highlights, unified `2–3px` outer ink linework and fine cross-hatching, **zero** sepia/parchment tint, **zero** book borders/margins, cinematic widescreen `16:9` composition.

### 5.2 Complete 8-Panel Specification Matrix
| Panel | Status | Narrative Beat (`LIALO_LORE_CANON.md`) | Visual & Lighting Direction | Layers / FX Plan |
|---:|---|---|---|---|
| **P1** | **KEEP (Ref)** | Normal Earth — no apocalypse | Ink-black starfield, crisp luminous Earth globe | Static + subtle star breath |
| **P2** | **REDESIGN** | *"What if we could mess with time?"* | Shift from daylight scholar to moody chiaroscuro nocturnal study: dramatic single-candle/window rim light, deep ink shadows (`>=45%`), astronomer sketching a mechanical chronometer dial blueprint (matching P1/P8 lineweight, zero cozy daylight room) | `L0_bg` + subtle ink-flicker candle emissive |
| **P3** | **REDESIGN** | Observatory-temple on mountain ridge | **Replace Victorian snow tower.** Stark monolithic stone observatory-temple carved into a jagged black nocturnal mountain ridge: heavy arched stone dome, slit aperture, sweeping terraced stone stairs, sharp ink moonlight against pitch-black sky (dramatic architectural silhouette matching P8!) | `L0_bg` + subtle drifting monochrome cloud wisp behind ridge |
| **P4** | **REDESIGN** | Operator flips switches & pulls lever on tall ~2.8m console | Dark dramatic interior chamber lit sharply by the console's own dial/bulbs and narrow skylight beam (eliminates bright flat-lit masonry). Substantial riveted iron-and-brass **~2.8m upright chronometer cabinet**: single large clock dial, chunky switches, 2 glass indicator bulbs, side flywheel, heavy pull-lever, human operator silhouette | `L0_bg` + **hand-inked B&W stepped FX sequence** locked to console dial/lever (`P5-04`) |
| **P5** | **KEEP COMP / FIX SKY & FX** | Dial snaps hard — glitch fires backwards | Keep acceptable framing/animation **only if** console matches redesigned P4 (otherwise minimal relight/composite swap onto P4's chamber base so P4→P5 match seamlessly). **Replace cyan overlays & fragmented emissive sky** with full-sky layered atmospheric animation | **Full-sky `L0_bg` + moving engraved cloud/arc `L1_mid` + masked foreground dome/console/operator `L2_fg`** + hand-inked B&W surge frames (`P5-04`, `P5-05`) |
| **P6** | **KEEP (Ref)** | Temporal glitches scatter into history | Existing strong deep-black Earth horizon & diagonal streaks | Keep working extracted `artwork_comets` sprites |
| **P7** | **AUDIT & KEEP** | Glitch strikes prehistoric steppe wanderer | Check black-level & framing parity alongside P1/P6/P8 in contact sheet; preserve `p7_L1_mid.png` (`2.39 MB`) cloud cave framing unless minor levels match needed | Preserve existing multi-layer parallax |
| **P8** | **KEEP (Ref)** | Prehistoric Ukraine — 5 rivals, let's play | Dramatic hero silhouette over wide Mammoth Steppe valley | Restyle `Continue to Campaign` button to Obsidian Slate (`P5-10`) |

### 5.3 Hand-Inked Electrical FX Workflow (`P5-04`) & Panel 5 Sky (`P5-05`)
- **Ban:** Smooth cyan `draw_circle()` glows, smooth `draw_polyline()` bezier arcs, blue neon particles, and detached additive overlays.
- **Target Workflow:** 4–6 transparent RGBA hand-inked B&W frames per panel (`1920×1080` or native panel size) featuring crisp jagged white bolts edged with `#080808` ink strokes and tiny stippled spark flecks, played at stepped **`8–12 fps`** comic cadence so energy feels drawn onto the cel itself.
- **Mandatory QA Gate:** Before integrating any panel into Godot, assemble a single **4×2 8-panel contact sheet** (reference: `docs/reports/phase4_2_screenshots/1600x900/comic_overview_p1_p8.png`) and obtain explicit owner approval.

---

## 6. UI Palette and Typography Proposal (`Obsidian Slate & Suit-Heraldry`)

> **Preservation Rule:** Do **not** redesign the 3D Globe sphere/oceans/clouds or the 3D Battle Table wood/cloth/standard card faces. Apply this palette strictly to UI chrome, panels, buttons, encounter cards, loading screens, HUD badges, and `Continue to Campaign`.

### 6.1 Color Tokens (`scripts/ui/lialo_theme.gd`)
| Token | Role | Hex | RGBA (`0.0–1.0`) | Usage Guidance |
|---|---|---:|---|---|
| `BG_VOID` | Full-screen scrim / modal backdrop | `#0A0C0F` | `(0.039, 0.047, 0.059, 0.88)` | Replaces brown `BG_BACKDROP` |
| `BG_SLATE` | Primary panel & card surface | `#14181E` | `(0.078, 0.094, 0.118, 0.96)` | Replaces `BG_WALNUT` |
| `BG_SLATE_DEEP` | Inset slots, tracks, recessed pills | `#0D1014` | `(0.051, 0.063, 0.078, 0.96)` | Replaces `BG_WALNUT_DEEP` |
| `BG_SLATE_ELEV` | Hover surface / elevated tooltip | `#1E242D` | `(0.118, 0.141, 0.176, 0.98)` | Crisp elevation step |
| `BORDER_PEWTER` | Default subtle structural hairline | `#3B4350` | `(0.231, 0.263, 0.314, 0.90)` | Replaces bronze/yellow spam |
| `BORDER_SILVER` | Hover / focus / active chrome | `#8E99A8` | `(0.557, 0.600, 0.659, 0.94)` | Cool refined sheen |
| `TEXT_IVORY` | Primary readable text | `#F2EFE9` | `(0.949, 0.937, 0.914, 1.00)` | High contrast on `BG_SLATE` |
| `TEXT_SLATE_MUTED` | Captions, secondary labels | `#A3ACBA` | `(0.639, 0.675, 0.729, 1.00)` | WCAG AA >= 4.5:1 |
| `SUIT_HEART` | Primary combat / HP / urgent CTA | `#C93B3B` | `(0.788, 0.231, 0.231, 1.00)` | Derived from `cerven.png` |
| `SUIT_LEAF` | Unlocked / success / optional pact | `#3D9969` | `(0.239, 0.600, 0.412, 1.00)` | Derived from `zelen.png` |
| `SUIT_ACORN` | Subtle earth / craft / deck tag | `#8F6A4A` | `(0.561, 0.416, 0.290, 1.00)` | Derived from `zalud.png` |
| `SUIT_BELL` | Sparing primary highlight / brass trim | `#C9A44C` | `(0.788, 0.643, 0.298, 1.00)` | **Max `< 10%` of UI area!** |

### 6.2 Interface State Matrix
| State | Surface | Border (`width`) | Text | Feedback |
|---|---|---|---|---|
| **Primary CTA (`Enter Duel`, `Continue to Campaign`)** | `#F2EFE9` (or deep crimson `#A82D2D` for duel) | `SUIT_BELL` / `#FFFFFF` (`1.5px`) | `#0D1014` (on ivory) / `#F2EFE9` (on crimson) | Crisp 1.03× hover lift + sheen |
| **Standard Button (`normal`)** | `BG_SLATE_ELEV` (`#1E242D`) | `BORDER_PEWTER` (`1px`) | `TEXT_IVORY` | Grounded flat-matte depth |
| **Hover** | `#28303C` | `BORDER_SILVER` (`1.5px`) | `#FFFFFF` | `UiMotion` 120 ms ease-out |
| **Pressed** | `BG_SLATE_DEEP` (`#0D1014`) | `SUIT_BELL` (`1.5px`) | `TEXT_IVORY` | `0.98×` tactile press |
| **Disabled / Locked** | `#101318` (70% alpha) | `#262C35` (`1px`) | `#5F6877` | Lock icon, zero hover glow |
| **Keyboard Focus** | Current surface | `SUIT_BELL` outer ring (`2px`) | Current | Crisp accessibility indicator |
| **Dev Mode Badge** | `#161B22` (85% alpha) | `SUIT_LEAF` or muted slate (`1px`) | `#7FD1A3` / `#A3ACBA` | Subtle, never distracting |

### 6.3 Typography Hierarchy (10-Locale Fallback Safe)
| Role | Font Asset | Size (`1366×768` / `1600×900`) | Tracking / Line Height | Color |
|---|---|---:|---|---|
| **Display / Hero Title** | `LialoCampaignTitle.ttf` | `28–34 px` | `+1.5 px` / `1.1` | `TEXT_IVORY` |
| **Section / Panel Heading** | `LialoDisplay.ttf` | `18–22 px` | `+0.8 px` / `1.15` | `TEXT_IVORY` |
| **Primary CTA / Button** | `LialoDisplay.ttf` | `13–15 px` | `+0.6 px` / `1.0` | Role-matched |
| **Body / Encounter Desc** | `LialoBody.ttf` | `13–14 px` | `0 px` / `1.35` | `TEXT_SLATE_MUTED` / `TEXT_IVORY` |
| **Badge / Pill / Meta** | `LialoDisplay.ttf` | `11–12 px` | `+0.8 px` / `1.0` | Accent-matched |

Standardize padding (`16px` outer modal, `12px` card interior, `10×14px` buttons) and corner radii (`10px` panels, `6px` buttons, `999px` status pills). Keep `LialoTheme.refresh_font_fallbacks()` active for `cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`.

### 6.4 Battle HUD Refinements (`P5-18`, `P5-19`)
- **Remove `LOG` button (`combat_log_drawer.gd`):** Delete/hide `MiniRelicChargePill` & `log_toggle_btn` cleanly; leave zero empty container in upper-right.
- **Relocate `Veto Hand [V]` into `?` Help Drawer:** Remove bottom-left `VetoStandalonePanel`; move `Veto Hand [V]` (plus `Veto Game` pending owner preference in §19) into the existing `?` Actions & Help drawer, preserving How to Play / Controls / Settings and `[V]` hotkey.
- **Refine `?` Help Button (`CardGuideBtn`):** Obsidian Slate circular emblem, crisp ivory `?`, subtle hover scale (`1.0 → 1.07`) and rim fade, subtle pressed dip (`0.95`).
- **Official Red Heart HP Indicator:** Drive player vitality crest from `SuitIdentityRegistry.get_emblem_tex("CERVEN", true)` (`assets/ui/suits/official/cerven.png`) with crisp contrast ring, damage/heal pulse, and Shield readout. Zero HP calculation changes.

---

## 7. Prehistoric Ukraine World Improvements (`P5-12`–`P5-17`)

1. **Typewriter Hover Title (`P5-12`):** Hovering station `0` (`PRV_01_STEPPE_THRESHOLD`) reveals `Prehistoric Ukraine` (localized) via `Label.visible_characters` (`~30 ms/char`, zero layout jitter, zero flicker, guarded against per-frame restart, clean reset on mouse-exit, instant under Reduced Motion).
2. **Multi-Zone Elevation (`P5-13`):** Replace flat `±0.23` steppe floor with distinct West → East elevation zones: broad Desna valley floor (`~0.0–0.4 m`) → sculpted riverbank bluffs (`~0.8–1.2 m`) → rolling steppe hills (`~0.9–1.8 m`) → elevated rocky highland overlook (`~2.0–3.2 m` at `PRV_03`) → descending woodland terraces (`~1.2–2.0 m` at `PRV_04`/`05`) → northern ridge peaks (`~6.0–8.5 m`). Flatten station pads tightly around each biome's natural height instead of clamping to `[0.28, 1.35]`.
3. **Grass Close-Up Quality (`P5-14`):** Enable `mipmaps/generate=true` on `pravek_ua_steppe_grass.png`, `pravek_ua_forest_soil.png`, and `pravek_steppe_rock_{albedo,normal}.png`. Switch `campaign_terrain_3d.gdshader` to `filter_linear_mipmap_anisotropic`, add distance-based macro/micro detail blending (suppressing high-frequency grain at close range while preserving organic tufts), tone down `tex_l * 1.28`, and replace mismatched `rome_tuscan_grass_normal.png` with a dedicated steppe grass normal.
4. **Rock Sharpness & Waterfall Cliffs (`P5-14`):** Replace `SphereMesh` waterfall cliffs (`regional_env_diorama_25d.gd:1436`) with sculpted angular rock GLBs (`rock_cluster_c.glb` / `rock_spire_d.glb` / `crag`) and sharpen normal/roughness response.
5. **Prehistoric Bridge Abutments (`P5-15`):** Replace the two flat untextured grey rectangular blocks at both ends of `prv_river_timber_bridge.glb` (visible in `pravek_bridge.png`) with irregular stacked dry-stone buttresses, timber cribwork, and textured earth shoulders using mipmapped `pravek_steppe_rock_*`.
6. **Birds Fix & Tuning (`P5-16`):** Fix the `signf(spd)` tangent bug in `campaign_ambient_wildlife.gd:66–67` so all birds fly strictly forward (`forward.dot(vel) >= 0.99`). Cut count `8 → 3–4` (`2` hawks + `1–2` woodland birds), boost speed moderately (`0.14/0.20 → 0.28/0.34`), add gentle banking, and enforce `>= 2.5` unit terrain/tree clearance.
7. **Selective Campaign Clouds Proposal (`P5-17`):**
   - **Where clouds ADD value:** Soft perimeter horizon cloud banks & subtle northern ridge wisps on Prehistoric Ukraine; distant desert horizon haze on Egypt; western sea mist & Apennine rim clouds on Rome.
   - **Where clouds CREATE clutter (avoid!):** Center frame above active roads, timber/stone bridges, clickable pin medallions, tight encounter close-ups, and all Battle Table scenes.

---

## 8. Rome Map Improvements (`P5-02`, `P5-21`, `P5-22`)

### 8.1 Floating Progression Buttons (`P5-02`)
Fix all four layers: (1) add `"default_zoom": _default_zoom()` to `RegionalEnvDiorama25D.get_camera_state()`; (2) synchronize 2D pin projection immediately after `sync_camera_now(delta)` in the same frame; (3) sample finalized flattened terrain heights (`sample_height(x, z, pts)`) for plinths and pins; (4) align Roman station anchors with the actual landmark entrances/plazas. Target max drift `<= 1.0 px` across all pan/zoom sweeps.

### 8.2 Continuous Mitered Spline Road Network (`P5-21`)
Replace per-segment disconnected quads in `_build_via_appia_roads()` (`rome_campaign_world_builder.gd:527–563`) with a single continuous triangle-strip ribbon computed from smoothed shared tangents, continuous arc-length UVs, beveled CW `+Y` curbs, and rounded T-junction spurs to Pantheon Rotunda & Thermae Baths. Add road-corridor clearance (`dist >= half_w + 1.35`) in `_populate_mediterranean_foliage()` so zero cypresses/grass clip into paving.

### 8.3 Stylized Animated Sheep (`P5-22`)
Replace the 6-`BoxMesh` cube sheep (`campaign_ambient_wildlife.gd:218–290`) with a stylized rounded low-poly `rim_sheep.glb` (natural body/fleece contour, snout, ears, tapered legs, soft wool texture, pivoted head/legs) driven by an idle/walk/graze cycle aligned strictly along facing direction (eliminating sideways `+X` sliding).

### 8.4 Roman Landmark Readability
Preserve the compact 10-landmark composition (9 land buildings + Tiber bridge — **zero** extra random buildings, **zero** Roman comic cutscenes). Audit silhouettes, proportions, grounded plinth skirts, and road-facing orientations for Harbor Port, Insulae Market, Tuscan Villa, Colosseum Arena, Aqueduct Span, Castrum Fort, Capitoline Temple, Pantheon Rotunda, and Thermae Baths.

### 8.5 Asset-by-Asset Roman Material Audit
| Texture Set (`assets/textures/...`) | Current Res | Current Mipmaps | Issue | Planned Action |
|---|---:|---|---|---|
| `regional_env/rome_brick_opus_{albedo,normal}.png` | `512×512` | **`false`** | Soft close-up + shimmer | Upgrade to `1024×1024`, `mip=true`, aniso |
| `regional_env/rome_marble_fluted_{albedo,normal}.png` | `512×512` | **`false`** | Blurred fluting, shimmer | Upgrade to `1024×1024`, `mip=true`, aniso |
| `regional_env/rome_terracotta_roof_{albedo,normal}.png` | `512×512` | **`false`** | Soft roof tiles, alias | Upgrade to `1024×1024`, `mip=true`, aniso |
| `regional_env/rome_travertine_{albedo,normal}.png` | `512×512` | **`false`** | Hero bridge & Via Appia look flat | Upgrade to `1024×1024`, `mip=true`, aniso |
| `regional_env/rome_tuscan_grass_{albedo,normal}.png` | `512×512` | **`false`** | Grainy/flat rolling hills | Upgrade to `1024×1024`, `mip=true`, macro/micro blend |
| `terrain/rome_apennine_rock_{albedo,normal}.png` | `512×512` | **`false`** | Soft distant ridges | Upgrade to `1024×1024`, `mip=true`, sharper normal |
| `campaigns/rim/environment/ground/rim_mediterranean_earth.png` | `1024×1024` | **`false`** | Aliasing/grain at oblique zoom | Enable `mip=true` + verify seamless wrap |

*(Note: All 5 `egypt_stage1` textures are already `1024×1024` with `mip=true` — bringing Rome & Prehistory up to parity resolves the sharp visual quality gap between eras.)*

---

## 9. Egypt Access and Map Audit (`P5-01`, `P5-23`)

### 9.1 End-to-End Access Route Analysis
Full real player chain:  
`Fresh Save → --dev-unlock-campaigns Launch → Globe → Click Egypt Pin → Travel Transition → Egypt Map → Enter Encounter → Return → Rome`

Verified friction points:
- Stale `dist/demo/*` archives and Recent `.lnk` shortcut launch pre-Phase-4 code without Egypt dev access.
- Launching without `--dev-unlock-campaigns` intentionally keeps Egypt locked — provide an unmistakable dev-launcher note/helper.
- Clicking directly on Egypt's landmass (`global_world_globe_3d.gd:2013`) does nothing silently.
- `zoom_scroll_step()` (`L1475`) calls `LialoCatalog.is_era_unlocked()` instead of `_is_era_unlocked_for_globe()`.
- `GlobeTravelTransition._abort_failed()` bounces back without an explanatory message if a batch times out.

**Acceptance test requirement:** Execute this exact click chain inside the **extracted exported `LIALO_Demo.exe`** on a clean isolated save (`LIALO_TEST_PROFILE_DIR`), verifying both locked normal mode and instant zero-save-mutation dev access.

### 9.2 Initial Visual Audit (`egypt_map.png` & `egypt_campaign_world_builder.gd`)
| Aspect | Observed State | Planned Action (`P5-23`) |
|---|---|---|
| Perimeter Cliffs | Oversized sheer brown canyon walls crowding top/left border | Soften silhouette, push slightly back, blend into desert ridges |
| Desert Roads | Segmented dark-grey strip lined with repetitive tiny rock dots | Replace with continuous sandy mitered caravan track blending into ochre soil |
| Mid-Desert Composition | Sparse vast expanse (`GEO_SCALE = 2.85`, `264×168` playable) | Tighter dune/wadi storytelling framing sightlines from Abu Simbel → oasis → Giza |
| Ground Texture | `antika_desert_sand.png` (`1024×1024`, **`mip=false`**) | Enable `mip=true` + anisotropic sampling |
| Architectural Textures | 4 `regional_env/egypt_*` pairs are `512×512` (whereas `egypt_stage1/` has `1024×1024` equivalents!) | Reuse existing `1024×1024` `egypt_stage1/` maps before authoring anything new |
| Wildlife | Nile herons (`campaign_ambient_wildlife.gd:293`) use `BoxMesh` cubes | Flag for stylized heron GLB or refined silhouette pass |
| Pins & Loading | Verify `<= 1.0 px` drift & smooth incremental build (`P5-06`) | Test across all 10 stops after `P5-01` |

---

## 10. Battle Environment Future Architecture (*Final Release ONLY — `P5-30`*)

> [!IMPORTANT]
> **STRICT DEMO GUARDRAIL:** Do **NOT** modify the battle table environment in the current external demo build. This architecture is scheduled solely for the **Final Release**.

### 10.1 Modular Data-Driven Architecture (`BattleArenaEnvironment`)
Instead of duplicating `BattleTable3D`, mount swappable arena shell scenes beneath the preserved table/camera/card rig via `EraEnvironmentDirector` + `TavernSceneBuilder`:
```
BattleTable3D (preserved rules, table, cards, HUD, camera rig)
 └── ArenaEnvironmentMount (Node3D)
      └── BattleArenaRegistry.resolve(era_id, encounter_id, char_id)
           ├── Arena_Pravek_HideTent.tscn        (+ Boss override: Elder Bone-Carver Hearth)
           ├── Arena_Egypt_PyramidChamber.tscn   (+ Boss override: Ramesses Sanctum)
           ├── Arena_Rome_CivicChamber.tscn      (+ Boss override: Caesar Curia Alba)
           └── Shared modular props (brazier, wall banner, dust-shaft quad, ambient audio)
```

### 10.2 Planned Era Themes
- **Prehistoric Ukraine:** Mammoth-rib and sewn-hide shelter tent, flickering campfire key light, stone hearth, bone talismans, soft ash motes.
- **Ancient Egypt:** Monumental sandstone pyramid chamber, clean woodcut wall carvings (zero AI pseudo-text), oil braziers, lapis/gold cornice strips, slanted dust-beam shaft.
- **Imperial Rome:** Fluted travertine/marble military atrium or Curia chamber, crimson vexillum banners, bronze tripod braziers, framed arched colonnade backdrop.
- **Performance Budget:** `<= 1` shadow-casting key light + baked/emissive accents, `< 120` draw calls for arena shell, streamed lazily via `WorldResourceManager` (`TIER_3_ENCOUNTER`) and scaled by `P5-29` presets.

---

## 11. Gameplay Enjoyment Proposals (`P5-24`, `P5-25`, `P5-26`, `P5-28`)

Grounded in [`GAME_ENJOYABILITY_AUDIT.md`](GAME_ENJOYABILITY_AUDIT.md) and [`GAMEPLAY_IMPROVEMENT_IMPLEMENTATION_REPORT.md`](GAMEPLAY_IMPROVEMENT_IMPLEMENTATION_REPORT.md) (`270`-match `sim_after.json`):

| Priority | Proposal | Why Enjoyable | Problem Solved | Existing System Used | Cost | Balance Risk | Success Metric |
|---:|---|---|---|---|---|---|---|
| **1** | **One-click `"Pair ×N"` trackpad combo pill** (`P5-24`) | Lets casual/trackpad players discover juicy combos immediately | Right-click pairing goes unnoticed | `find_combo_partners()`, `battle_table_3d.gd` | Low | Zero | Higher human combo usage in playtest |
| **2** | **Forced-turn relief (`+1` hand card test or `Bank & Draw`)** (`P5-24`) | Turns autopilot turns into real risk/reward choices | `forced_player_turn_pct` is `59.9–67.8%` | `battle_rules_engine.gd`, `simulate_gameplay_balance.gd` | Med | Medium (sim-gated!) | `forced_player_turn_pct < 48%`, monotonic win rates |
| **3** | **Tighten `RIM_10_ROMA_BOSS` turn count** (`P5-24`) | Intense climax instead of attrition slog | Caesar averages `27.0` turns | `campaign_encounter_atlas.gd`, `scoring_engine.gd` | Low | Low (sim-gated!) | `avg_turns` drops `27 → 14–19` |
| **4** | **Escalating `2×–4×` Combo-Slam VFX/audio & Power effect chip** (`P5-25`) | Creates screenshot-worthy dopamine spikes on big plays | Singles & combos feel too similar | `CameraRecoilSpring`, `fx_lib.gd`, `power_card_vfx_showcase.gd` | Med | Zero | Qualitative playtest excitement + clear effect recall |
| **5** | **Contextual rival barks & rig gestures** (`P5-26`) | Makes opponents feel alive & reactive instead of mannequins | Passive mid-match feel | `EncounterRulesEngine`, `character_motion_profiles.gd` | Med | Zero | Higher opponent memorability score |
| **6** | **Post-boss optional Challenge Mutators** (`P5-28`, *Final Release / Stretch*) | Gives real reason to revisit cleared stops with new builds | Low post-boss replay hook | `EncounterRulesEngine` (17 existing rules!) | Med | Low (opt-in) | Voluntary second-match replay rate |

*Explicitly avoided:* Unrelated mini-games, grindy currencies, RNG loot-boxes, or opaque scoring multipliers that ruin *Prší* clarity.

---

## 12. Audio Inventory and Repair Plan (`P5-09`, `P5-27`)

### 12.1 Verified Asset Inventory (`assets/audio/`)
- **Total Files:** **`149`** (`12` BGM tracks, `137` SFX files)
- **BGM Tracks (12 / 12 referenced in code):**
  `bgm_lobby_znelka`, `bgm_campaign_map`, `bgm_battle_calm`, `bgm_battle_epic`, `bgm_boss_final`, `bgm_defeat_gallows`, `bgm_comic_global_opening`, `bgm_era1_egypt`, `bgm_era2_rome`, `bgm_era3_bohemia`, `bgm_era4_pirates`, `bgm_era5_chicago`.
  *(Gap: no bespoke `pravek_ua`, shop, victory chalice, or Act VI stem yet — mapped cleanly to existing verified tracks until composer phase; zero paid audio in this phase.)*
- **SFX Files (`137` total):**
  - `81` BGM + SFX directly matched by literal name in code (`12` BGM + `69` literal SFX).
  - `68` unmatched by static literal grep = `17` Power Cards × `4` stages (`cast`, `shift`, `impact`, `tail`), because `storm`, `vampire`, and `phoenix` appear literally while `power_card_vfx_showcase.gd:1830–1832` dynamically loads `cast` + `impact` for all 20 Power Cards (`40` `cast`/`impact` actually used; **`40` `shift`/`tail` stems currently unused!**).
- **Duplicate Audio Groups:** **`36` SHA-256 identical groups** (e.g., `era_kraken_* == storm_*`, `era_golem_* == midas_*`, `era_tommy_* == chronos_*`, `era_aquila_* == crown_*`).

### 12.2 Root Causes of Playback Bugs (`P5-09`)
1. Dual competing BGM engines (`GameAudio._bgm_decks` vs `DownpourRoot.bgm_player` / `battle_bgm_players` / `power_bgm_player`) issuing hard `stop_bgm()` cuts.
2. Hardcoded `bgm_player.pitch_scale = 0.93` on region maps (`downpour_root.gd:1139`).
3. Missing `"pravek_ua"` entry in `MusicDirector.ERA_POOL_CONFIG`.
4. Broken `"ambient_steppe"` cue name in `campaign_story_data.gd:282`.
5. Redundant volume math between `AudioServer` buses and `DownpourRoot._calc_vol_db()`.

### 12.3 Repair & Listening Validation Plan
- Unify BGM playback strictly onto `GameAudio` dual-deck crossfader + remove `0.93` detune + fix `pravek_ua`/`ambient_steppe` cues (`P5-09`).
- Wire `shift`/`tail` Power Card stems cleanly with cooldowns & build an alias table for the 36 duplicate hash groups (`P5-27`).
- Validate via exported `LIALO_Demo.exe` with `LIALO_AUDIO_DIAG=1` + human speaker listening pass across: Lobby → Comic (all 8 panels + Replay + Skip) → Globe → Prehistory → Battle (single, combo, Power Card, Veto, Victory/Defeat) → Egypt → Rome.

---

## 13. Lobby and Loading Transition Plan (`P5-06`, `P5-08`, `P5-20`, `P5-31`)

1. **Lobby Card Pop-In Fix (`P5-20`):** Align `lobby_intro_active` (`0.78s`) with choreographer fade ramp (`1.90s` in `downpour_root.gd:5675`) so cards arrive smoothly in sync with the lobby veil (`0.0s → 0.8s`), with zero `0.0 → 0.66` frame snap and zero input lock.
2. **Temporary Tutorial Button Gate (`P5-31`, *Final Release*):** Keep `TUTORIAL` visible in dev/demo builds; gate via explicit feature flag so final release can hide it cleanly while centering `PEDDLER'S SHOP` and preserving the full 4-lesson Tutorial Academy.
3. **Non-Blocking Transition Lifecycle (`P5-06`):** Stage `RegionalEnvDiorama25D.set_era()` and `_launch_battle_async()` into fine per-frame steps (`< 33 ms` target on RTX 4060) driven by `SceneLoadingCoordinator` so spinners never freeze.
4. **Enter Duel Loading Screen Redesign (`P5-08`):** Distinct from both the main menu and the startup Fujira Studios intro video — Obsidian Slate backdrop, `LIALO` logo, subtle animated 4 official suit emblems (`SuitIdentityRegistry`), honest progress bar, shared cleanly with `GlobeTravelTransition`.

---

## 14. Code Modularization and Performance Plan (`P5-29`, `P5-32`)

### 14.1 Top Monolithic Scripts (Actual Line Counts)
| Script | Lines | Key Extraction Seams (*Final Release — `P5-32`*) |
|---|---:|---|
| `scripts/battle_table_3d.gd` | `21,365` | `BattleAiTurnController`, `BattleHudBuilder`, `BattleTutorialBridge` |
| `scripts/downpour_root.gd` | `9,872` | `LobbyCardShowcase`, `AudioRoutingController`, `ModalOrchestrator` |
| `scripts/battle/power_card_vfx_showcase.gd` | `3,930` | Shared audio/timeline helper (`P5-27`) |
| `scripts/mp/mp_battle_table_3d.gd` | `3,522` | Share HUD/suit helpers with SP table |
| `scripts/ui/regional_map_25d.gd` / `pirate_ocean_map_3d.gd` | `857` / `1,298` | Shared pin projection & typewriter helper |

*Rule:* Extract **only** cohesive responsibilities after demo stability — never split blindly by line count. Also eliminate the pre-existing `WARNING: 55 ObjectDB instances were leaked at exit` warning during `P5-32`.

### 14.2 4-Tier Hardware Scalability Matrix (`P5-29` — Extending `GraphicsQuality`)
*Godot `4.7.2` + `OpenGL 3.3 GL Compatibility` preserved on every tier; 2D UI & cards ALWAYS render at native resolution (`scaling_3d_scale` affects 3D only).*

| Parameter | `Low` (Integrated / Legacy) | `Medium` (`GTX 1060` Baseline) | `High` (`RTX 3060–4060`) | `Ultra` (High-End Desktop) |
|---|---:|---:|---:|---:|
| `render_scale` (3D only) | `0.75` | `0.90` | `1.00` | `1.00` |
| `shadow_quality` | `0` (Off) | `1` (Soft Ortho) | `2` (Parallel 2-Split) | `2` (High-Res 2-Split) |
| `msaa_3d` (Diorama / Globe) | `DISABLED` | `DISABLED` | `MSAA_2X` | `MSAA_4X` |
| `anisotropy_level` | `1×` (off) | `4×` | `8×` | `16×` |
| `foliage_density_mult` | `0.45` | `0.75` | `1.00` | `1.25` |
| `wildlife_count_mult` | `0.50` | `0.75` | `1.00` | `1.00` |
| `cloud_layers` | `false` | `true` (minimal) | `true` | `true` (full wisps) |
| `particle_budget_mult` | `0.40` | `0.75` | `1.00` | `1.25` |
| `draw_dist_mult` | `0.70` | `0.90` | `1.00` | `1.20` |
| `high_fx` / `screen_vfx` | `false` / `false` | `true` / `true` | `true` / `true` | `true` / `true` |
| `fps_cap` / `vsync` | `60` / `true` | `60` / `true` | `0` / `true` | `0` / `true` |

**Profiling Protocol (No Guessed FPS Promises):** Measure `avg_fps`, `p95_frame_ms`, `draw_calls`, `primitives`, `vram_mb`, and `startup_ms` via opt-in `--perf-bench` across:
1. **Modern GPU:** Local `NVIDIA GeForce RTX 4060` (measurable locally).
2. **Mid-Range GPU:** `GTX 1060 / 1660` class *(requires external test PC)*.
3. **Integrated / Low-End GPU:** `Intel UHD / Iris / AMD Vega` *(requires external test PC)*.

---

## 15. Dependency Graph

```mermaid
flowchart TD
    P501["P5-01 Egypt Dev Access (P0)"] --> P523["P5-23 Egypt Map Audit & Fixes (P1)"]
    P502["P5-02 Roman Floating Pins (P0)"] --> P521["P5-21 Continuous Roman Roads (P1)"]
    P521 --> P522["P5-22 Roman Kits, Materials & Sheep (P1)"]

    P503["P5-03 Comic P2/P3/P4 Redesign (P0)"] --> P504["P5-04 Hand-Inked B&W Comic FX (P0)"]
    P503 --> P505["P5-05 P5 Full-Sky Animation (P0)"]

    P506["P5-06 Non-Blocking Loading (P0)"] --> P508["P5-08 Enter Duel Loading Redesign (P0)"]
    P507["P5-07 Obsidian Slate UI System (P0)"] --> P508
    P507 --> P510["P5-10 Global UI Rollout (P1)"]
    P507 --> P518["P5-18 Battle HUD LOG/Veto/? (P1)"]
    P507 --> P519["P5-19 Official Red Heart HP (P1)"]
    P510 --> P511["P5-11 Encounter Panel Redesign (P1)"]
    P510 --> P512["P5-12 Typewriter Hover Title (P1)"]
    P510 --> P531["P5-31 Gate Lobby Tutorial (P3)"]

    P513["P5-13 Prehistoric Elevation (P1)"] --> P514["P5-14 Grass Mipmaps & Rocks (P1)"]
    P513 --> P516["P5-16 Birds Direction & Count (P1)"]
    P513 --> P517["P5-17 Selective Campaign Clouds (P1)"]
    P515["P5-15 Prehistoric Bridge Abutments (P1)"]

    P509["P5-09 Unify Audio Pipelines (P0)"] --> P527["P5-27 Wire Power Stems & Aliases (P2)"]
    P524["P5-24 Match Tactical Agency (P2)"] --> P525["P5-25 Combo Fireworks & Clarity (P2)"]
    P527 --> P525
    P524 --> P526["P5-26 Opponent Personality (P2)"]
    P524 --> P528["P5-28 Replay Mutators (P2/Stretch)"]

    P506 --> P529["P5-29 4-Tier GPU Scalability (P2)"]
    P514 --> P529
    P529 --> P530["P5-30 Battle Arena Shells (P3)"]
    P506 --> P532["P5-32 Monolith Refactor & Leaks (P3)"]
    P509 --> P532
    P520["P5-20 Lobby Card Pop-In Fix (P1)"]
```

---

## 16. Prioritized To-Do Summary

| ID | Pri | Task | Cmplx | Dependencies | Release Target |
|---|---:|---|---|---|---|
| `P5-01` | P0 | End-to-end Egypt dev access & error toast | Med | — | Current Demo |
| `P5-02` | P0 | Fix floating Roman pins & hitbox alignment | High | — | Current Demo |
| `P5-03` | P0 | Comic P2/P3/P4 redesign + 8-panel contact sheet | High | — | Current Demo |
| `P5-04` | P0 | Hand-inked B&W frame-by-frame comic FX | Med | `P5-03` | Current Demo |
| `P5-05` | P0 | Panel 5 full-sky animation + P7 parity check | Med | `P5-03` | Current Demo |
| `P5-06` | P0 | Eliminate loading spinner main-thread freezes | High | — | Current Demo |
| `P5-07` | P0 | Obsidian Slate UI palette & typography tokens | Med | — | Current Demo |
| `P5-08` | P0 | Enter Duel & reusable loading screen redesign | Med | `P5-06`, `P5-07` | Current Demo |
| `P5-09` | P0 | Unify audio pipelines & fix cue/pitch bugs | High | — | Current Demo |
| `P5-10` | P1 | Roll out Obsidian Slate UI across HUD/comic/globe chrome | High | `P5-07` | Current Demo |
| `P5-11` | P1 | Redesign encounter selection & intro panels | Med | `P5-07`, `P5-10` | Current Demo |
| `P5-12` | P1 | Smooth typewriter `Prehistoric Ukraine` hover title | Low | `P5-10` | Current Demo |
| `P5-13` | P1 | Sculpt multi-zone Prehistoric terrain elevation | Med | — | Current Demo |
| `P5-14` | P1 | Fix grass close-up grain (mipmaps) & waterfall cliffs | Med | `P5-13` | Current Demo |
| `P5-15` | P1 | Rebuild Prehistoric bridge abutments (no grey blocks) | Med | — | Current Demo |
| `P5-16` | P1 | Fix backwards birds (`sign(spd)`), count & clearance | Low | `P5-13` | Current Demo |
| `P5-17` | P1 | Selective OpenGL 3.3 campaign map clouds | Med | `P5-13` | Current Demo |
| `P5-18` | P1 | Remove `LOG`, move `Veto Hand` to `?`, polish `?` btn | Med | `P5-07` | Current Demo |
| `P5-19` | P1 | Official red heart suit emblem HP indicator | Low | `P5-07` | Current Demo |
| `P5-20` | P1 | Fix Lobby card `0.78s` pop-in & staggered entrance | Low | — | Current Demo |
| `P5-21` | P1 | Continuous mitered Roman spline roads + clearance | High | `P5-02` | Current Demo |
| `P5-22` | P1 | Roman landmarks, `1024` mipmaps & animated sheep | High | `P5-21` | Current Demo |
| `P5-23` | P1 | Ancient Egypt map visual, road & material audit/fixes | High | `P5-01` | Current Demo |
| `P5-24` | P2 | Tactical agency, trackpad combo pill & `RIM_10` tune | Med | — | Current Demo |
| `P5-25` | P2 | Escalating 2×–4× combo fireworks & Power chip | Med | `P5-24`, `P5-27` | Current Demo |
| `P5-26` | P2 | Contextual rival barks & rig reaction gestures | Med | `P5-24` | Current Demo |
| `P5-27` | P2 | Wire unused Power `shift`/`tail` stems & alias map | Med | `P5-09` | Current Demo |
| `P5-28` | P2 | Post-boss optional challenge mutators & nudges | Med | `P5-24` | Final Release *(Stretch)* |
| `P5-29` | P2 | 4-tier GPU scalability + OpenGL 3.3 profiling | High | `P5-06`, `P5-14` | Current Demo |
| `P5-30` | P3 | Modular multi-environment battle arena shells | High | `P5-29` | **Final Release** |
| `P5-31` | P3 | Feature-gate temporary Lobby `TUTORIAL` button | Low | `P5-10` | **Final Release** |
| `P5-32` | P3 | Safe monolith refactor + `ObjectDB` leak cleanup | High | `P5-06`, `P5-09` | **Final Release** |

---

## 17. Recommended Implementation Sequence

Every wave ends with a fresh isolated QA export (`dist/qa/phase5_w<N>/<short_hash>/`), OpenGL 3.3 extracted-EXE verification, and visual screenshot inspection before advancing:

- **Wave 1 — Core Stability & Foundations (Parallelizable):** `P5-01` (Egypt access), `P5-02` (Roman pins), `P5-06` (non-blocking loading), `P5-07` (Obsidian Slate palette tokens), `P5-09` (audio pipeline unification), `P5-20` (Lobby card pop-in). *Quick wins + unblocks every downstream wave.*
- **Wave 2 — Opening Comic & UI Rollout:** `P5-03` (contact sheet sign-off gate!) → `P5-04` + `P5-05` (inked FX & P5 sky); in parallel: `P5-08` (loading screen redesign), `P5-10` + `P5-11` + `P5-12` (HUD, encounter panel, typewriter), `P5-18` + `P5-19` (Battle HUD cleanup & heart HP).
- **Wave 3 — World Quality Overhaul:** `P5-13` → `P5-14` + `P5-16` + `P5-17` + `P5-15` (Prehistoric terrain, grass, waterfall, birds, clouds, bridge); `P5-21` → `P5-22` (Roman roads, materials, animated sheep); `P5-23` (Egypt map audit & fixes).
- **Wave 4 — Gameplay Juice, Audio Depth & Scalability:** `P5-24` → `P5-25` + `P5-26` (agency, combo feedback, barks); `P5-27` (Power Card `shift`/`tail` stems + alias table); `P5-29` (4-tier GPU presets + RTX 4060 profiling). **→ Export External Demo Candidate & Run Human Playtest (`5–10` testers).**
- **Wave 5 — Final Release (Post-Demo Sign-Off Only):** `P5-28` (replay mutators), `P5-30` (unique battle arena interiors), `P5-31` (gate Lobby `TUTORIAL`), `P5-32` (monolith modularization + `ObjectDB` leak cleanup).

---

## 18. Risks and Possible Regressions

| Risk | Severity | Mitigation |
|---|---|---|
| Re-introducing invisible road/bridge backfaces during spline/bridge rebuilds | High | Run automated CW `+Y` normal check (`verify_phase4_2_acceptance.gd`) + close-up OpenGL 3.3 screenshots |
| Comic P2–P4 regeneration drifting away from P1/P6/P8 or introducing pseudo-text | High | Mandatory 8-panel contact-sheet review gate **before** Godot integration |
| Replacing walnut/gold breaks contrast or overflows CJK/Cyrillic strings across 10 locales | Med | Keep `refresh_font_fallbacks()` intact; run `verify_i18n.py --require-all-10` + contrast check |
| Increasing terrain textures `512→1024` + mipmaps increases VRAM/load time on low-end GPUs | Med | Use compressed VRAM formats (`compress/mode=2` + `mip=true`), stream lazily via `WorldResourceManager`, benchmark `Low`/`Medium` presets |
| Staged loading (`P5-06`) leaving half-built 3D scene visible or breaking rollback on Escape | High | Keep full opaque cloud/loading curtain until final step completes; verify cancel/rollback test |
| Gameplay tweaks (`+1` card / `RIM_10` tuning) accidentally inverting difficulty win rates | Med | Gate every balance edit on 270-match `tools/simulate_gameplay_balance.gd` verification |
| Moving `Veto Hand` breaks tutorial step highlight (`battle_table_3d.gd:22041`) | Med | Update tutorial bridge target + re-run tutorial verification suite |
| Save mutation during dev-unlock Egypt QA tests | High | Isolate every automated/QA run with `LIALO_TEST_PROFILE_DIR` and assert byte-identical `era_cleared`/`visited_eras` |

---

## 19. Items Requiring Further Player Approval

Before executing implementation Wave 1–4, please confirm:

1. **Obsidian Slate & Suit-Heraldry Palette (`P5-07`):** Approve the proposed deep-charcoal + ivory + muted suit-accent direction (brass `< 10%`), or specify adjustments (e.g., warmer vs cooler charcoal).
2. **8-Panel Opening Comic Contact Sheet (`P5-03`):** Explicit visual sign-off required on redesigned P2, P3 (monolithic stone observatory-temple), and P4/P5 before integration. *(Also note: generating new comic panels will involve choosing tool/budget.)*
3. **Panel 5 Sky Animation Style (`P5-05`):** Confirm preference between subtle lunar/cloud drift + radial energy sweep vs storm-heavy inked cloud surge.
4. **`Veto Game` Control Placement (`P5-18`):** Confirm whether `Veto Game` moves inside the `?` Help drawer right beside `Veto Hand [V]`, or remains accessible via `[ESC]` pause/return menu only.
5. **Egypt Live Inspection (`P5-01` / `P5-23`):** Verify on your own machine using `dist\qa\phase4_2\a8dae19\extracted_verify\LIALO_Demo.exe --dev-unlock-campaigns` whether Egypt opens cleanly so any remaining machine-specific launcher issue is captured immediately.
6. **Replay Mutators Timing (`P5-28`):** Confirm keeping optional Challenge Mutators in **Final Release** (optional stretch) rather than expanding the current external demo scope.
