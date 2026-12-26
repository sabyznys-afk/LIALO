# LIALO — Aktivní To-Do List (`v0.5.0` Visual Renaissance Release Candidate)

Aktivní větev `main` = `v0.5.0` Visual Renaissance (uzavření auditu + Fáze 1–4, 5, 6, 8, 9, 10 připraveno k lidskému playtestu a pushi; viz [`V050_PRODUCTION_TRACKER.md`](V050_PRODUCTION_TRACKER.md) a [`V050_FINAL_QA_REPORT.md`](V050_FINAL_QA_REPORT.md); `FR-004`–`FR-006` zůstávají na `future-update`).  
> **Zadání `v0.4.3.1` Tutorial Recovery:** [docs/MASTER_PLAN_V0431_TUTORIAL_RECOVERY.md](docs/MASTER_PLAN_V0431_TUTORIAL_RECOVERY.md)  
> **Kompletní `v0.4.3` report:** [LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md](LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md)  
> **Testovací návod pro nováčky:** [NEW_PLAYER_TESTING_GUIDE.md](NEW_PLAYER_TESTING_GUIDE.md)  
> **Audio & Art standardy:** [SOUNDTRACK_AUDIT.md](SOUNDTRACK_AUDIT.md) • [ART_DIRECTION_MASTER.md](ART_DIRECTION_MASTER.md)  
> **Archiv dokončených historických plánů:** [docs/archive/](docs/archive/)

---

## 🗺️ Next Milestone — Phase 8: Human Playtest Roadmap & Power-Card Flagship Overhaul *(BATCH 1, BATCH A, BATCH B & COMICS/WATERFALL DELIVERED IN DEMO `ca161e8` — PENDING HUMAN PLAYTEST)*

> **Phase 8 Comics & Waterfall Delivery (`ca161e8`, 2026-12-23):** **`P8-13`** (Desna northern gorge waterfall & SE canyon exit + `MeshBatchHelper` `no_batch` fix), **`P8-22`** (character-free woodcut comic redesign `P2–P5`, `p5_L1_mid`/`p5_L2_fg` removed, `P1/P6/P7/P8` SHA-256 locked), and **`P8-06`** (24-frame monochrome `P8` wind loop, zero snow) implemented at **`$0`**, **16/16** automated QA Gate suites **PASS**, clean-clone reproducibility **7/7 PASS**, **NEW `LIALO_Demo.exe`** (`866,404,624` B, SHA-256 `B5575F873E38BF7192E03BCBB7CC91CEA827D8692EBF433BFC3A1239D4E3C07E`, `STDERR_LINES=0`) exported & live-verified via `--qa-comics-waterfall-only` (`16/16` 1080p PNGs inspected). **Report:** [docs/reports/PHASE8_COMICS_AND_WATERFALL_REPORT.md](docs/reports/PHASE8_COMICS_AND_WATERFALL_REPORT.md).  
> **Phase 8 Batch B Delivery (`9f00249`, 2026-12-23):** All 5 Batch B improvements (`P8-26`, `P8-28`, `P8-29`, `P8-31`, `P8-32`) + **`TD-09`** (`d8e6f99`) implemented locally at **`$0`**. **Batch B Report:** [docs/reports/PHASE8_BATCH_B_REPORT.md](docs/reports/PHASE8_BATCH_B_REPORT.md).  
> **Release Docs:** [Readiness Report](docs/qa/PRE_PLAYTEST_READINESS_REPORT.md) • [External Playtest Package](docs/qa/EXTERNAL_PLAYTEST_PACKAGE.md) • [Anti-Regression & Tech Debt](docs/development/ANTI_REGRESSION_AND_TECH_DEBT.md) • [QA Gate JSON](reports/pre_playtest_qa/pre_playtest_summary.json)

> **Status:** **All 33 Phase 8 engineering tasks (`P8-01..P8-33`) implemented & automated/GPU verified on `feat/ch1-bw-motion-comics` (`d95620a` Wave A, `39ec7d4` Wave B, Wave C).** **Human live playtest (`P6-16`, `P7-11`, Phase 8 live feel) remains pending.** Final report: [docs/reports/PHASE8_FINAL_COMPLETION_REPORT.md](docs/reports/PHASE8_FINAL_COMPLETION_REPORT.md).
> **Complete 21-Task Specification (10 mandatory fields/task):** [docs/development/PHASE8_HUMAN_PLAYTEST_ROADMAP.md](docs/development/PHASE8_HUMAN_PLAYTEST_ROADMAP.md)  
> **Status Separation:** **Completed (Automated/GPU)** = Phase 5–7 + `P8-01`–`P8-33` (`[x]`, pending human playtest) • **Previously Planned / Deduplicated** = `P5-12` → `P8-18`, `P5-14` → `P8-11`, `P5-25` (Power Cards) → `P8-04`/`P8-07` • **Pending Human Playtest** = `P6-16`, `P7-11`, Phase 8 live feel.

### P0 — Critical Testing & Gameplay Blockers
- [x] `P8-01` — Unlock ALL Demo campaign locations (incl. Imperial Rome `rim`) without prior progression or save mutation while preserving release progression *(`867030e`; `verify_phase8_p0_batch1.gd` + `verify_phase6_stage_b.gd` PASS; pending human playtest)*
- [x] `P8-02` — Investigate & fix intermittent loading-screen rotation/shifting and campaign-entry visual glitches (`snake_loading_screen.gd`, `globe_travel_transition.gd`, `regional_map_25d.gd`, `global_world_globe_3d.gd`, `downpour_root.gd`) *(`0ade11a`; 24 transition cycles, 12 resize cycles, `ALIGN->DIVE gap=0.00000`, `_error_visible` opacity guard; pending human playtest)*
- [x] `P8-03` — Audit & fix all floating objects across Prehistoric Ukraine (`pravek_ua`) campaign map via GLB pivot normalization, pad-order fix, deep plinth skirts & corner-min terrain snapping *(`4193109`; `checked=737, exempt=41, floating_count=0`, 9 GPU captures inspected; pending human playtest)*
- [x] `P8-04` — **Flagship Dedicated Phase:** Power-Card presentation system overhaul architecture (scalable per-card cinematic pipeline, camera ownership, cancel-safe state machine)

### P1 — Major Gameplay Presentation
- [x] `P8-05` — Cinematic campaign-entry transition before the opening comic appears
- [x] `P8-06` — Replace falling snow in final opening comic frame (`p8`) with convincing monochrome breeze/wind animation *(`de042a5`; 24 seamless wind frames, `max_chroma=0`, `ratio=0.96`, Reduced Motion locks frame `0`; GPU & exported Demo `ca161e8` verified; pending human playtest)*
- [x] `P8-07` — **Flagship Feature** *(deps: `P8-04`)*: Bespoke per-card Power-Card cinematics (dynamic camera & zooms, opponent facial reactions, character animations, arena-wide effects such as stealing/receiving/freezing environment, smooth camera return, safe cancellation)
- [x] `P8-08` — Clearly distinct visual identities & silhouettes for Mage, Thief, and Knight card classes (3D table & `DeckBuilderPanel`)
- [x] `P8-09` — Articulated independent head/neck, arm & shoulder movement for opponents (replace repetitive whole-body vertical leaning on `prv_*.glb` / `rim_*.glb`)

### P2 — Prehistoric Map, Duel Arena & UI Improvements
- [x] `P8-10` — Reduce Prehistoric Ukraine camera max zoom-in allowance roughly in half or less (`campaign_camera_config.gd`) *(superseded/completed by `P8-24` `[x]` pending human playtest)*
- [x] `P8-11` — Boost Prehistoric Ukraine terrain-surface detail visibility ~3× at normal camera distance while keeping shader improvements *(extends/supersedes `P5-14` visibility)*
- [x] `P8-12` — Remove out-of-place building identified during Prehistoric Ukraine playtest
- [x] `P8-13` — Make Prehistoric Ukraine river enter & exit naturally via waterfall or off-screen continuation *(`0e5c076`, `9e3804d`; highland stream + curved waterfall + plunge foam + SE canyon exit `z_max=58.89m`, `no_batch` fix, bridge flush `0.030m/0.025m`, `floating_count=0`; `19/19` + GPU & exported Demo `ca161e8` verified; pending human playtest)*
- [x] `P8-14` — Visually differentiate Prehistoric stops 2 & 3 (`PRV_02_RIVER_CROSSING`, `PRV_03_IVORY_TRIAL`) textures & props from stop 1 (`PRV_01_STEPPE_THRESHOLD`)
- [x] `P8-15` — Fix levitating fourth Prehistoric location (`PRV_04_FOREST_EDGE`) grounding & terrain skirt *(deps: `P8-03` — pad levitation `diff=0.000` & deep skirt fixed in `4193109`, GPU low-angle inspected; kept open pending separate human confirmation)*
- [x] `P8-16` — Redesign Prehistoric duel arena battle table as primitive rough logs & tree trunks (preserving card layout, campfire & odor FX) *(superseded/completed by `P8-27` `[x]` pending human playtest)*
- [x] `P8-17` — Improve Prehistoric duel arena right-side parchment table/furnishing & tent entrance gates (preserving campfire & odor FX)
- [x] `P8-18` — Polished hover animation for `"Prehistory of Ukraine"` title consistent with Obsidian Slate UI *(deduplicated with `P5-12`)*

### P3 — World-Map Expansion *(Destination Specs Only — Full Campaign Content Deferred)*
- [x] `P8-19` — Add visible geographical destination: **Siberia, Russia** (`lat ≈ 62° N, lon ≈ 105° E`, non-playable pin)
- [x] `P8-20` — Add hidden lower-map destination: **Secret Arctic / Agartha** (secret unlock/visibility, polar warp-safe)
- [x] `P8-21` — Add orbital destination point: **Moon** (cratered monochrome/silver sphere outside globe rim, locked teaser)

### Post-Batch-1 Human Playtest Review (`P8-22`–`P8-33`)
> Full 10-field specifications, panel-by-panel comic proposal (`P8-22`), and Batch A/B/C execution breakdown: [docs/development/PHASE8_HUMAN_PLAYTEST_ROADMAP.md](docs/development/PHASE8_HUMAN_PLAYTEST_ROADMAP.md#d-post-batch-1-human-playtest-review-p8-22p8-33)

**Batch A — Immediate Visible Defects (IMPLEMENTED & VERIFIED — Pending Human Playtest)**
- [x] `P8-23` (`P0`) — Diagnose & optimize Prehistoric Ukraine loading delay *(`4dab8ae`; RTX 4060 cold `15,448.57 ms → 899.15 ms` (-94.2%), warm `2,512.61 ms → 0.01 ms` (`steps=0`), `WRM queued=35`; pending human playtest)*
- [x] `P8-24` (`P0`, deduplicates `P8-10`) — Further reduce Prehistoric Ukraine camera max zoom-in range *(`1930781`; `0.36..0.78` → `0.34..0.52`, `-57%` span; GPU min/default/max verified; pending human playtest)*
- [x] `P8-25` (`P1`) — Fix Prehistoric Ukraine bridge & road connection *(`5f42848`; west diff `0.030m`, east diff `0.025m`, `PRV_02_RIVER_CROSSING` flush on graded bank, `floating_count=0` (`739` checked); pending human playtest)*
- [x] `P8-27` (`P0`, deduplicates `P8-16`) — Root-cause fix + real 3D primitive rough-logs & tree-trunks Prehistoric duel table *(`6e040a9` + polish; `PrehistoricLogTableBuilder`, `BattleTableGLB`/`BrassRimBatch` hidden in `pravek_ua`, Egypt/Rome preserved; pending human playtest)*
- [x] `P8-30` (`P1`, deduplicates `P5-21`) — Rebuild Roman Via Appia roads as continuous mitered terrain-conforming splines + polygonal basalt cobblestone texture *(`abfbf1c`; `6,840` verts, `1024×1024` basalt *selce* + travertine curbs; pending human playtest)*

**Batch B — Environment & Character Quality (IMPLEMENTED, GPU & EXPORTED DEMO VERIFIED — Pending Human Playtest)**
- [x] `P8-26` (`P1`) — Add another distinct Prehistoric Ukraine building variation in repetitive cluster *(`6a78464`; `UniqueBldg_Curated_ShamanDomeLodge`, diversified `PRV_02`/`PRV_04` vignettes, `floating_count=0`, `$0`; GPU + exported Demo verified; pending human playtest)*
- [x] `P8-28` (`P1`) — Improve Ancient Egypt desert dunes *(`af47fb3`; asymmetric wind-carved ergs `span=3.14m`, flat Western Pyramid plinth `spread=0.411m`, wind-ripple/slip-face shading, `$0`; GPU + exported Demo verified; pending human playtest)*
- [x] `P8-29` (`P1`) — Redesign 3D Egyptian opponent (`opp_antika.glb`) to match Prehistoric style *(`c61f016`; local Blender 5.3 sculpted bust `23,353` verts, `1024×1024` matte woodcut PBR, limestone plinth, bronze belt `r=0.68`, linen wrap, `verify_phase7_living_opponents` `32/32`, `$0`; GPU + exported Demo verified `fallback=false`; pending human playtest)*
- [x] `P8-31` (`P1`) — Prioritize & fix Roman building/landmark visual issues *(`eae2d66`; Harbor deep seawall `min_y=-0.850`, Insulae dark windows + canvas awnings, Pantheon tall dome + portico facing road `3.26`, Villa shutters + muted terracotta, Aqueduct `min_y=-0.560` clear at `(17.2, 2.8)` `min_dist=8.03m`, `$0`; GPU + exported Demo verified; pending human playtest)*
- [x] `P8-32` (`P1`) — Sharpen distant northern Roman mountains *(`60d529f`; seamless `1024×1024` `rome_apennine_rock_{albedo,normal}.png`, zero orange mesas, broad craggy Apennine ridges `span=14.31m`, softened gorge cross-hatching, `$0`; GPU + exported Demo verified; pending human playtest)*

**Batch C — Major Creative & World Redesign**
- [x] `P8-22` (`Major Art Direction`) — Character-free environmental opening comic direction *(`f1d0ef6`; `P2–P5` redesigned as pure B&W woodcut landscapes, `p5_L1_mid`/`p5_L2_fg` removed, `P1/P6/P7/P8` SHA-256 preserved, `$0`; `121/121` + GPU & exported Demo `ca161e8` verified; pending human playtest)*
- [x] `P8-33` (`P1`) — Expand Roman campaign map playable footprint ~5× (`92×58` → `~206×130`, prototype & perf check before full rebuild)

---

## 🔥 Active Milestone — Phase 7: Living Opponents & Reactive Battle Experience *(PUBLISHED ON `feat/ch1-bw-motion-comics` — PENDING HUMAN PLAYTEST)*

> **Status:** Implemented, verified (`12/12` automated suites + `verify_i18n.py --require-all-10`, RTX 4060 `1920×1080` OpenGL 3.3 benchmark, `15` live animation-sequence screenshots visually inspected, both Windows Desktop & Demo EXEs exported & 12s smoke-tested) on 2026-12-22 atop `feat/ch1-bw-motion-comics` (`63b2778`, `1461ca0`, `4ee23ff`, plus merge-conflict audit restoration `31146e3` restoring Bohemia/Chicago/Rome 360° horizons & syncing `verify_campaign_overhaul.gd` `214/214 PASS`). Published to `origin/feat/ch1-bw-motion-comics` (NOT merged into `main`).  
> **Complete 14-Section Report:** [docs/reports/PHASE7_LIVING_OPPONENTS_AND_BATTLE_EXPERIENCE_REPORT.md](docs/reports/PHASE7_LIVING_OPPONENTS_AND_BATTLE_EXPERIENCE_REPORT.md)

### Stage 0 — Git Integration (`63b2778`)
- [x] `P7-01` — Create recoverable backup `backup/pre-phase7-4aa28b9` and locally merge `origin/main` (`e49324c`, `ef255ea`) into `feat/ch1-bw-motion-comics` (2 conflicts resolved preserving local Phase 5/6 work + non-conflicting remote additions; `graphify-out/` untouched; post-merge regressions `5/5 PASS`)

### Stages B–F — Animation Architecture, Choreography, Reactions & Arena Life (`1461ca0`)
- [x] `P7-02` — Audit real opponent GLB rigs (`0/10` primary GLBs have `Skeleton3D`/`AnimationPlayer`/morphs; `5` multi-part pivot rigs with `SculptedBrow_L/R`, `5` Krea rigid busts, `2` opt-in skeletal prototypes) & catch critical `_opp_char_id` → `_sp_opp_actor_id()` routing bug across 5 call sites
- [x] `P7-03` — Extend `CharacterPresentationState` (`DRAW=7`, `REACT=8`, `GESTURE=9`, context metadata, `request_with_context()`, `progress_01()`) & add `CharacterGazeAmbient` (7 gaze targets, deterministic individuality, no-consecutive-repeat ambient gesture scheduler)
- [x] `P7-04` — Upgrade `CharacterMotionProfiles` (`ARCHETYPE_GESTURE_WEIGHTS`, `ARCHETYPE_TRAITS`) & `CharacterPresenter` (optional skeletal `AnimationPlayer` bridge with safe fallback, `SculptedBrow_L/R` facial expressions, `EyeL/R` tracking, layered `multipivot` & `rigid_bust` animations, Reduced Motion parity)
- [x] `P7-05` — Extend `CombatPresentationDirector` (`opponent_thinking`, `change_suit`, `draw_penalty`, `special_card`, `king_action`, `ignis_action`, `ambient_cue_triggered` signal) & fix all player/victory/defeat actor-ID routing in `battle_table_3d.gd`
- [x] `P7-06` — Build `OpponentCardChoreographer` (physical multi-stage draw & 8-stage card play with source-slot hiding / zero duplicates, `_process()` hand-ownership guard, softened golden King trail light to prevent nose washout)
- [x] `P7-07` — Add restrained era-specific arena cloth/banner movement in `battle_arena_environment.gd` (Prehistoric hanging hides, Egypt lapis-gold sanctuary banners framed cleanly, Rome waving crimson vexillum banners; frozen under Reduced Motion)

### Stage G — Verification, Exports & Remaining Unverified Items
- [x] `P7-08` — Run `verify_phase7_living_opponents.gd` (`32/32 PASS`) + all 11 regression suites (`EXIT=0`) + `verify_i18n.py --require-all-10` + RTX 4060 `1920×1080` OpenGL 3.3 `High` benchmark (`5.33–8.37 ms` avg, `0` orphans, battle draw calls down across all 3 arenas)
- [x] `P7-09` — Capture & visually inspect 15 live OpenGL 3.3 animation sequence PNGs (`docs/reports/phase7_screenshots/p7_*.png`)
- [x] `P7-10` — Export & 12s OpenGL 3.3 smoke-test standalone `Windows Desktop` (`build/windows/v0.5.0/LIALO.exe`) and `Windows Demo` (`dist/demo/LIALO_Demo.exe`) with `STDERR_LINES=0`
- [ ] `P7-11` — Full human live playtest walkthrough of Phase 7 EXEs (physical draw/play feel, facial reactions, ambient timing, audio mix) *(awaiting user playtest; post-Phase 7 feedback captured in [`P8-01`–`P8-21`](docs/development/PHASE8_HUMAN_PLAYTEST_ROADMAP.md))*
- [x] `P7-12` — Mid-range/integrated GPU profiling & residual `ObjectDB` exit leak cleanup *(Wave 1C: `verify_phase7_living_opponents.gd` 0 ObjectDB leaks, `verify_world_globe_3d.gd` EXIT=0; residual `RefCounted` `ref=0` engine baselines documented)*

---

## 🔥 Active Milestone — Phase 6: Human Playtest Fixes, Animation, World Visual Quality & Player Experience Overhaul *(LOCAL — NOT PUSHED)*

> **Status:** Implemented, verified (`11/11` automated suites, RTX 4060 `1920×1080` OpenGL 3.3 benchmark, `25` live screenshots visually inspected, both Windows Desktop & Demo EXEs exported & 12s smoke-tested) on 2026-12-22 atop `feat/ch1-bw-motion-comics` (`0d9841f`, `38473f4`, `74754c0`). **NOT pushed to GitHub or merged.**  
> **Complete 12-Section Report:** [docs/reports/PHASE6_HUMAN_PLAYTEST_AND_VISUAL_OVERHAUL_REPORT.md](docs/reports/PHASE6_HUMAN_PLAYTEST_AND_VISUAL_OVERHAUL_REPORT.md)

### Stage B — Critical Fixes (`0d9841f`)
- [x] `P6-01` — Fix Enter Duel loading screen freeze, double-alpha darkening, error opacity & black flash (`snake_loading_screen.gd`, `scene_loading_coordinator.gd`, `battle_table_3d.gd`, `downpour_root.gd`, `regional_map_25d.gd`)
- [x] `P6-02` — Unlock Ancient Egypt (`antika`) directly in Demo build with zero save mutation (`lialo_catalog.gd`, `campaign_route_network.gd`)
- [x] `P6-03` — Shared strategic camera zoom caps & terrain clearance floors across campaigns (`campaign_camera_config.gd`, `regional_env_diorama_25d.gd`, `pirate_ocean_map_3d.gd`)
- [x] `P6-04` — Opening comic `p5` woodcut overhaul & 52 seamless pure-B&W full-frame loop PNGs (`p4`, `p5`, `p8` falling snow) integrated into `comic_cutscene_player.gd`
- [x] `P6-05` — Fix stale Phase 5 `verify_loading_and_performance_matrix.gd` route count check (`20/20 PASS`) and reduce ObjectDB leaks (`9 → 1` in matrix, `9 → 7` in full profiler)

### Stage C — World Visual Overhaul (`38473f4`)
- [x] `P6-06` — Prehistoric Ukraine explicit sunny weather preset (fixes accidental rain fallback), directional sunlight, `144×96` domain-warped terrain relief (`span=14.21`), shadow-acne fix & 14 sunlit drifting clouds
- [x] `P6-07` — Prehistoric bridge irregular boulder abutments replacing flat grey blocks + collinear road-to-bridge alignment (`PrehistoricBridgeRocks`)
- [x] `P6-08` — Prehistoric bird flight speed boost, strict terrain clearance (`+3.6`), banking roll, pitch & flap-glide cadence (`campaign_ambient_wildlife.gd`)
- [x] `P6-09` — Imperial Rome irregular fBm/ridged Apennine mountains (`span=19.00`), rock PBR shader, high-res `64×84` (`32,256` verts) Mediterranean sea shader & 22 outer-rim sunlit drifting clouds

### Stage D & E — Battle Arenas, Tables, Animations & UX Polish (`74754c0`)
- [x] `P6-10` — Era-specific battle tables (`table_cloth.gdshader` `era_style=1/2/3`, sRGB-corrected luminance & rim materials for Prehistoric hide, Egypt lapis-gold, Rome burgundy-travertine) + hide medieval floor/rug under era arenas
- [x] `P6-11` — Rigid-bust opponent animation unlock (`character_presenter.gd` `if _relative or rigid_bust:`), idle sway/glance/breathing, attack lunge, hit recoil on Seven `+2/+4`, reaching right hand & golden King-card (`K`) throw arc
- [x] `P6-12` — Prehistoric campfire fiery sparks, rising smoke plume (`PravekCampSmoke`) & warm ground glow pool + translucent green odor wisps (`style_kind="odor_wisp"`) scaled by `GraphicsQuality`
- [x] `P6-13` — Gameplay feel & audio polish: invalid-play horizontal card shake, duplicate `card_draw` SFX removal, `COUNTER KING!` badge surfacing & PBR hit-flash rim pulse

### Stage F — Verification, Exports & Remaining Unverified Items
- [x] `P6-14` — Run all 11 automated verification suites (`EXIT=0`), `verify_i18n.py --require-all-10`, and RTX 4060 `1920×1080` OpenGL 3.3 `High` benchmark (`5.52–7.17 ms` avg, `0` orphans)
- [x] `P6-15` — Export & 12s OpenGL 3.3 smoke-test standalone `Windows Desktop` (`build/windows/v0.5.0/LIALO.exe`) and `Windows Demo` (`dist/demo/LIALO_Demo.exe`) with `STDERR_LINES=0`
- [ ] `P6-16` — Human live playtest walkthrough of updated Phase 6 EXEs (loading feel, Egypt demo unlock, combat timing, audio mix) *(awaiting user playtest; follow-up items tracked in [`P8-01`–`P8-21`](docs/development/PHASE8_HUMAN_PLAYTEST_ROADMAP.md))*
- [ ] `P6-17` — Mid-range (`GTX 1060/1660`) & integrated (`Intel UHD / Vega`) GPU profiling *(hardware unavailable)*
- [x] `P6-18` — Remaining minor exit `ObjectDB` leak warnings (`1` matrix / `7` profiler / `16` Egypt-Rome) & Prehistoric/Rome secondary HUD/card-edge polish (`P5-10`, `P5-11`, `P5-21`) *(done in Waves 1–4)*

---

## 🧭 Active Roadmap — Phase 5: Player Experience, Art Direction & World Quality *(PLANNING-ONLY)*

> **Status:** Planned on 2026-12-22 atop verified local baseline `e2009df` / exported Phase 4.2 QA build `a8dae19` (`feat/ch1-bw-motion-comics`, NOT pushed/merged). **Zero tasks implemented yet.**  
> **Full 32-Task Backlog (12 fields/task):** [docs/development/PHASE5_PLAYER_EXPERIENCE_TODO.md](docs/development/PHASE5_PLAYER_EXPERIENCE_TODO.md)  
> **Complete 19-Section Planning Report:** [docs/reports/PHASE5_PLAYER_EXPERIENCE_PLANNING_REPORT.md](docs/reports/PHASE5_PLAYER_EXPERIENCE_PLANNING_REPORT.md)  
> **Preserve Unchanged:** 3D Globe visual look, 3D Battle Table geometry, standard card faces, official 4 suit emblems (`SuitIdentityRegistry`), Lobby `LIALO` logo, Phase 2 AI/difficulty fixes, and Phase 4.2 CW `+Y` Tiber bridge deck / 25/25 opponent GLBs / canonical lore / comic BGM.

### P0 — Critical Correctness & Player-Facing Bugs *(9 tasks — Current Demo)*
- [x] `P5-01` — End-to-end Egypt dev access restoration & fresh-save exported-EXE verification (`Medium`)
- [x] `P5-02` — Fix floating/drifting Roman progression buttons & align hitboxes to 3D anchors (`High`)
- [x] `P5-03` — Opening comic art direction unification (`p2, p3, p4` → match `p1, p6, p8` + 8-panel contact sheet) (`High`)
- [x] `P5-04` — Replace procedural cyan comic FX (`lens_sparks`/`dome_arc_pulse`) with hand-inked B&W frame-by-frame FX (`Medium`, deps: `P5-03`)
- [x] `P5-05` — Panel 5 full-sky illustrated animation overhaul & Panel 7 parity check (`Medium`, deps: `P5-03`)
- [x] `P5-06` — Eliminate main-thread loading spinner freezes (Globe→Region & Map→Battle) (`High`)
- [x] `P5-07` — New global UI palette (`Obsidian Slate & Suit-Heraldry`) & typography system in `LialoTheme` (`Medium`)
- [x] `P5-08` — Redesign Enter Duel & reusable loading screen around LIALO logo & official suit emblems (`Medium`, deps: `P5-06`, `P5-07`)
- [x] `P5-09` — Repair audio playback bugs & unify competing BGM/ambience pipelines (`High`)

### P1 — High-Impact Presentation Improvements *(14 tasks — Current Demo)*
- [x] `P5-10` — Roll out Obsidian Slate UI palette across Campaign HUD, `Continue to Campaign`, pills & badges (`High`, deps: `P5-07`)
- [x] `P5-11` — Redesign encounter selection & contextual intro panels (`Mammoth Steppe` & all stops) (`Medium`, deps: `P5-07`, `P5-10`)
- [x] `P5-12` — Smooth non-flickering typewriter hover title (`Prehistoric Ukraine`) on first station (`Low`, deps: `P5-10`) *(completed via [`P8-18`](docs/development/PHASE8_HUMAN_PLAYTEST_ROADMAP.md#p8-18--polished-hover-animation-for-prehistory-of-ukraine-title-deduplicated-with-p5-12))*
- [x] `P5-13` — Sculpt multi-zone 3D terrain elevation across 5× Prehistoric Ukraine map (`Medium`) *(upgraded & verified in Phase 6 `38473f4`: `144×96` domain-warped relief, `span=14.21`)*
- [x] `P5-14` — Fix Prehistoric grass graininess (mipmaps, anisotropy, macro/micro shader) & sharpen rocks/waterfall cliffs (`Medium`, deps: `P5-13`) *(completed via [`P8-11`](docs/development/PHASE8_HUMAN_PLAYTEST_ROADMAP.md#p8-11--boost-prehistoric-ukraine-terrain-surface-detail-visibility-3-stronger))*
- [x] `P5-15` — Rebuild Prehistoric bridge abutments to replace flat grey blocks (`prv_river_timber_bridge.glb`) (`Medium`) *(completed & verified in Phase 6 `38473f4`: irregular boulders + wooden ramp sills + aligned road)*
- [x] `P5-16` — Fix Prehistoric backwards-flying birds (`sign(spd)` bug), reduce count (`8→3–4`), tune speed & clearance (`Low`, deps: `P5-13`)
- [x] `P5-17` — Add selective OpenGL 3.3-safe atmospheric clouds to campaign maps (`Medium`, deps: `P5-13`) *(completed & verified in Phase 6 `38473f4`: 14 Prehistoric + 22 Rome outer-rim sunlit clouds)*
- [x] `P5-18` — Battle HUD cleanup: remove `LOG` button/container, move `Veto Hand [V]` into `?` help drawer & polish `?` button (`Medium`, deps: `P5-07`)
- [x] `P5-19` — Replace legacy player HP crest with official red heart suit emblem health indicator (`Low`, deps: `P5-07`)
- [x] `P5-20` — Fix Lobby card `0.78s` pop-in bug & coordinate staggered card arrival entrance (`Low`)
- [x] `P5-21` — Replace segmented rectangular Roman roads with continuous mitered spline mesh & road foliage clearance (`High`, deps: `P5-02`) *(road geometry/texture completed by `P8-30` `[x]` pending human playtest)*
- [x] `P5-22` — Upgrade Roman landmark silhouettes, materials (`512→1024` + mipmaps) & replace blocky sheep with animated 3D sheep (`High`, deps: `P5-21`)
- [x] `P5-23` — Ancient Egypt map visual, road, material & runtime interaction audit & fixes (`High`, deps: `P5-01`)

### P2 — Gameplay Enjoyment, Audio Integration & Scalability *(6 tasks)*
- [x] `P5-24` — Increase tactical agency: trackpad combo pairing, forced-turn relief & `RIM_10` turn tuning (`Medium` — Demo)
- [x] `P5-25` — Upgrade card impact & 2×–4× combo fireworks feedback + Power Card clarity (`Medium`, deps: `P5-24`, `P5-27` — Demo) *(combined with Phase 8 [`P8-04` / `P8-07`](docs/development/PHASE8_HUMAN_PLAYTEST_ROADMAP.md#p8-04--flagship-power-card-presentation-system-overhaul-dedicated-phase-architecture))*
- [x] `P5-26` — Expand opponent personality & reactive barks/rig gestures without text clutter (`Medium`, deps: `P5-24` — Demo)
- [x] `P5-27` — Wire unused Power Card `shift`/`tail` stems & prepare 36-group duplicate alias map (`Medium`, deps: `P5-09` — Demo)
- [x] `P5-28` — Post-boss replay appeal hooks: optional challenge mutators & archetype nudges (`Medium`, deps: `P5-24` — *Final Release / Optional Demo Stretch*)
- [x] `P5-29` — 4-tier hardware scalability (`Low`/`Medium`/`High`/`Ultra`) + RTX 4060 OpenGL 3.3 profiling (`High`, deps: `P5-06`, `P5-14` — Demo; mid/low GPUs unverified)

### P3 — Future Release Features & Architectural Modernization *(3 tasks — Final Release ONLY)*
- [x] `P5-30` — Modular multi-environment battle arena architecture (Prehistoric tent, Egypt pyramid/temple sanctum, Imperial Rome Praetorium atrium) (`High`, deps: `P5-29` — *Implemented per Phase 5 directive*)
- [x] `P5-31` — Feature-gate temporary Lobby `TUTORIAL` button for Final Release (`Low`, deps: `P5-10` — *Final Release*)
- [x] `P5-32` — Safe monolith modularization (`battle_table_3d.gd` 21.4k & `downpour_root.gd` 9.9k) + `ObjectDB` leak cleanup (`High`, deps: `P5-06`, `P5-09` — *Final Release*) *(3 additive helpers extracted: `regional_pin_projection_helper.gd`, `lobby_card_showcase.gd`, `battle_tutorial_bridge.gd`)*

---

## 🔥 Priorita #1 — `v0.4.3.1`: Tutorial Recovery & Complete Learning Experience Redesign

> **Cílová větev:** `fix/v0.4.3.1-tutorial-recovery` *(zachovat `v0.4.3` release & historické reporty)*  
> **Design princip:** **SHOW → LET THE PLAYER TRY → GIVE SHORT FEEDBACK → CONTINUE PLAYING** *(učení hraním místo textových oken)*

- [x] **1. Diagnostika & oprava blokátoru vstupu v tutoriálu *(P0)*:** Zreprodukovat a opravit příčinu, proč hráč v `v0.4.3` po vstupu do tutoriálu nemůže provádět herní akce (`scripts/tutorial/tutorial_director.gd`, `scripts/ui/tutorial_academy_modal.gd`, `scripts/battle_table_3d.gd`, `scripts/downpour_root.gd`, `scripts/ui/deck_builder_panel.gd`, modaly/input/turn state/move validation).
- [x] **2. Zrušení textových oken & zavedení nové filozofie:** Odstranit velká textová okna, opakované modaly a dlouhé odstavce; hráč musí téměř všechen čas aktivně hrát s krátkým kontextovým pokynem a okamžitou odezvou.
- [x] **3. Redesign všech 4 progresivních lekcí:**
  - *Lesson 1 – Learn to Play:* shoda barvy, shoda hodnoty, lízání při blokaci, dokončení ruky + zjednodušený HUD.
  - *Lesson 2 – Special Cards:* postupně při setkání představit Sedmu (+2), Divokou Dámu (změna barvy), rozdíl Knight vs. Merchant a Power Karty.
  - *Lesson 3 – Combos and Slams:* příprava karet (`staging`), více-karetní kombinace, Combo-Slam, skórování a zásah srdcí s krátkou jasnou zpětnou vazbou.
  - *Lesson 4 – Build Your First Deck:* přímo v reálném Deck Builderu (dostupné karty → inspekce → presety → přehled složení → úprava 1–2 karet → validita → reálný **Practice Duel** s právě sestaveným balíčkem).
- [x] **4. Minimální kontextové UI & adaptivní nápověda:** Kompaktní panel ve stylu LIALO (tmavý ořech, teplý pergamen, tlumená zlatá, `UiMotion`), zvýraznění jediné relevantní akce, adaptivní nápověda podle chyb (1. chyba nudge → 2. chyba jasnější zvýraznění → volitelná ukázka) + skip/replay pro pokročilé.
- [x] **5. Přirozené představení mechanik v kampani:** První Relikvie, Frakce, Kampaně Modifikátor, Side Contract, Boss i Combo vysvětlit kontextově při prvním reálném výskytu bez zbytečných modalů.
- [x] **6. Lokalizace, verifikace & live playtest:** Lokalizovat nový obsah do všech **10 jazyků** (`cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`), napsat `verify_v0431_tutorial_recovery.gd`, otestovat na čistém profilu v reálném Windows buildu.
- [x] **7. Finální výstupy `v0.4.3.1`:** Napsat `LIALO_TUTORIAL_RECOVERY_REPORT.md` a `LIALO_TUTORIAL_PLAYTEST_GUIDE.md` a po plném ověření všech lekcí exportovat nový Windows release.

<details>
<summary>📄 Celé zadání promptu LIALO v0.4.3.1 (verbatim)</summary>

```markdown
# LIALO v0.4.3.1 – TUTORIAL RECOVERY & COMPLETE LEARNING EXPERIENCE REDESIGN

## ROLE

You are a senior AAA gameplay designer, UX specialist, tutorial designer, Godot engineer, and professional game director.

You are working on LIALO, an existing Godot 4.7.2 game.

You have received direct feedback from an actual player who tested the latest v0.4.3 build.

The current tutorial is NOT acceptable.

There are two critical problems:

### PROBLEM 1: THE TUTORIAL DOES NOT LET THE PLAYER PLAY

The game asks the player to start or play the tutorial, but once entering it, the player cannot properly perform the expected gameplay actions.

The tutorial appears to be blocking or failing to enable the actual gameplay interaction.

This is a critical functional defect.

### PROBLEM 2: THE TUTORIAL HAS BECOME A COLLECTION OF TEXT WINDOWS

Instead of making the game easier to understand, the current tutorial introduces too many explanations, text panels, instructional windows, and information-heavy interactions.

The player does not feel like they are learning by playing.

The experience feels unnecessarily complicated.

This completely contradicts the original purpose of onboarding.

**Your mission is to investigate the broken interaction system and redesign the tutorial experience from the ground up.**

Do not just patch a few text windows.

Do not simply add more explanations.

Make the tutorial genuinely playable, intuitive, minimal, and enjoyable.

---

# 1. FIRST PRIORITY: REPRODUCE AND FIX THE GAMEPLAY BLOCKER

Before redesigning anything, diagnose why the tutorial does not allow the player to play.

Inspect:

- scripts/tutorial/tutorial_director.gd
- scripts/ui/tutorial_academy_modal.gd
- scripts/battle_table_3d.gd
- scripts/downpour_root.gd
- scripts/ui/deck_builder_panel.gd
- Existing tutorial state persistence.
- Scene transitions.
- Input handling.
- Any overlays that can intercept input.
- Tutorial-specific encounter configuration.

Investigate the complete path:

1. Player opens the main lobby.
2. Player selects Tutorial.
3. Tutorial Academy appears.
4. Player selects Lesson 1.
5. The tutorial encounter launches.
6. Player receives their hand.
7. Player attempts to play a card.
8. The game processes the action.
9. The lesson recognizes the action.
10. The next step becomes available.

Determine exactly where the interaction breaks.

Investigate potential causes such as:

- Input being disabled.
- Incorrect tutorial state.
- A modal remaining active.
- Input events being intercepted.
- Incorrect player turn state.
- Invalid lesson hand configuration.
- Move validation rejecting legitimate actions.
- Incorrect state synchronization.
- The lesson waiting for an event that never arrives.
- A tutorial overlay blocking the battle interface.
- Incorrect hand or card-selection state.

Do not assume which issue is responsible.

Reproduce it and identify its root cause.

### CRITICAL ACCEPTANCE CRITERIA

The player must be able to:

- Enter each tutorial lesson.
- See their actual playable hand.
- Select cards.
- Play valid cards.
- Use special actions when introduced.
- Draw cards when appropriate.
- Execute combos.
- See opponents respond.
- Complete the encounter.
- Exit or pause without breaking the game.

There must be no situation where the game asks the player to perform an action but prevents that action from happening.

Test every lesson from beginning to completion.

---

# 2. COMPLETELY CHANGE THE TUTORIAL PHILOSOPHY

The previous implementation over-explains the game.

We need the opposite.

### NEW DESIGN PRINCIPLE:

**SHOW → LET THE PLAYER TRY → GIVE SHORT FEEDBACK → CONTINUE PLAYING.**

The tutorial should be an actual game with small contextual teaching elements.

It should not feel like reading documentation.

### What the tutorial should NOT contain

Avoid:

- Large text-heavy instructional windows.
- Long paragraphs explaining rules.
- Repeated modal dialogs.
- Full-screen explanations during battles.
- Multiple popups competing for attention.
- Excessive congratulatory messages.
- Repeated explanations of already learned mechanics.
- Complicated tutorial navigation.

Do not turn every new mechanic into another dialog box.

### What it SHOULD contain

Use:

- One short contextual instruction.
- Highlighted cards.
- Animated arrows.
- A subtle glow around the relevant area.
- Small visual hints.
- Actual player-controlled actions.
- Short feedback after an action.
- Natural transitions into the next gameplay situation.

The player should spend almost all tutorial time actually playing.

---

# 3. REDESIGN THE FOUR LESSONS

Keep the existing four-lesson structure where useful, but make each lesson significantly simpler.

Each lesson should teach one major concept at a time.

## LESSON 1 – LEARN TO PLAY

Goal: Understand the basic Prší gameplay loop.

The player enters an actual simplified duel.

Teach through gameplay:

1. Match a suit.
2. Match a rank.
3. Draw a card when unable to play.
4. Understand how to finish a hand.

Presentation:

Show a short instruction near the relevant card.

Example:

"Match the suit or rank to play a card."

Highlight one valid example in the player's hand.

Then let the player act.

After playing the card, briefly show what happened.

Do not open a large explanation window.

Use a simplified HUD so the player sees only what is necessary.

## LESSON 2 – SPECIAL CARDS

Goal: Learn how special cards change the game.

Introduce:
- Seven and its draw penalty.
- Wild Queen and suit switching.
- Knight and Merchant card differences.
- Power Cards.

Do not introduce all four concepts simultaneously.

Present each mechanic when the player encounters it.

Example:

When the Seven becomes available:

"7: The next player draws two cards."

Highlight the Seven.

Let the player play it.

Show the actual opponent reaction.

Continue naturally.

Use the same principle for the other mechanics.

## LESSON 3 – COMBOS AND SLAMS

Goal: Learn how multiple cards can create stronger plays.

Introduce:
- Card staging.
- Multiple-card combinations.
- Combo-Slam.
- Scoring and damage.

Give the player a hand designed for an obvious combination.

Show a subtle hint:

"Try selecting two cards with the same rank."

Highlight the available combination.

Let the player discover and perform the action.

Show a satisfying animation and clear scoring feedback.

Explain the result in one short sentence.

## LESSON 4 – BUILD YOUR FIRST DECK

Goal: Build a functional beginner deck.

This lesson must happen primarily inside the real Deck Builder.

Do not explain the entire Deck Builder using a separate instructional modal.

Instead:

1. Highlight Available Cards.
2. Let the player inspect a card.
3. Highlight the Beginner Presets.
4. Let the player select a preset.
5. Explain the deck composition with a short visual summary.
6. Let the player modify one or two choices.
7. Show whether the deck is valid.
8. Let the player launch Practice Duel.
9. Actually use their constructed deck in the duel.

Make sure changes made in the Deck Builder are reflected in the real practice battle.

---

# 4. BUILD A MINIMAL CONTEXTUAL TUTORIAL INTERFACE

Create a clean teaching system.

I want the tutorial to feel integrated into the game, not like a separate application.

### Visual design

Use the established LIALO visual identity:

- Dark walnut.
- Warm parchment.
- Muted gold.
- Subtle woodcut ornaments.
- Existing typography.
- Consistent UiMotion transitions.

Create a small contextual instruction panel.

It should:

- Occupy minimal screen space.
- Never obscure important cards.
- Never overlap important HUD elements.
- Use a short title and one brief instruction.
- Disappear when no longer needed.
- Allow the player to request a hint.

A contextual instruction should normally contain no more than one or two short sentences.

The player should be able to read it almost instantly.

### Visual hints

Use:
- Card outlines.
- Gentle pulsing highlights.
- Directional arrows.
- Small action indicators.
- Subtle highlights on important buttons.

Avoid:
- Constant screen-wide glowing effects.
- Excessive animated arrows.
- Too many simultaneous highlights.

Only highlight the most relevant action.

### Teaching feedback

After a correct action, provide short feedback.

Example:

"Good! You matched the suit."

Then immediately continue gameplay.

Do not open a large congratulations panel.

---

# 5. MAKE THE TUTORIAL ADAPT TO THE PLAYER

The tutorial should distinguish between:

- A player who understands a mechanic immediately.
- A player who makes several mistakes.
- A player who wants additional help.
- A player who wants to learn faster.

Implement adaptive hints where practical.

For example:

First incorrect action:
- Small visual nudge.

Second incorrect action:
- Shorter and clearer explanation.
- Highlight the correct action.

Repeated confusion:
- Optional demonstration.

Do not punish mistakes.

Never permanently block a player because they did not perform the exact tutorial-scripted action.

Allow exploration when it is safe.

### Advanced players

Allow experienced players to:

- Skip individual lessons.
- Skip all tutorials.
- Enter the campaign directly.
- Replay lessons later.

Do not force returning players through onboarding again.

---

# 6. MAKE THE GAME INTRODUCE MECHANICS NATURALLY

Not every mechanic belongs in the initial tutorial.

Some features should be introduced when they first become relevant during the campaign.

Examples:

- First Relic: short visual explanation.
- First Faction interaction: brief reputation indicator.
- First Campaign Modifier: explain the specific rule.
- First Character Contract: explain the optional objective.
- First Boss: show its special behavior.
- First Combo opportunity: demonstrate additional tactical possibilities.

These should be contextual explanations attached to real gameplay.

Do not create a new modal for every mechanic.

Keep the HUD uncluttered.

---

# 7. REVIEW THE COMPLETE FIRST-TIME EXPERIENCE

After fixing the tutorial, start the game using a completely fresh disposable save profile.

Test the entire initial experience:

1. Launch the game.
2. Enter the tavern.
3. Find the tutorial.
4. Start Lesson 1.
5. Actually play Lesson 1.
6. Complete Lesson 2.
7. Complete Lesson 3.
8. Build a deck in Lesson 4.
9. Start Practice Duel.
10. Enter the first campaign encounter.

Check whether the player understands what is happening without external assistance.

Pay particular attention to the difference between:

- Understanding an instruction.
- Successfully performing an action.
- Understanding why the action was useful.

These are not the same thing.

---

# 8. TECHNICAL REQUIREMENTS

The existing core game must remain intact.

Preserve:
- All core Prší mechanics.
- Campaign progression.
- Alternate objectives.
- Existing multiplayer.
- Save compatibility.
- Deck Builder data.
- Audio architecture.
- Localization.
- Existing animation system.

Do not rewrite the entire battle engine to fix tutorial input.

Use the smallest clean architectural changes that solve the problem.

Maintain compatibility with existing tutorial mastery saves where possible.

Ensure that a partially completed lesson can be safely resumed or restarted.

All new tutorial content must be localized in the ten supported languages:

cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN.

---

# 9. TESTING REQUIREMENTS

This update cannot be verified solely by checking whether tutorial scripts compile.

Create a new test suite:

`verify_v0431_tutorial_recovery.gd`

Test:

- Tutorial Academy launch.
- Every lesson launch.
- Player input enabled during correct states.
- Card selection.
- Valid card play.
- Invalid action feedback.
- Correct lesson progression.
- Opponent response.
- Completion persistence.
- Pause and resume.
- Hint behavior.
- Skip behavior.
- Practice Duel.
- Deck Builder loadout synchronization.
- Clean save profile behavior.

### MANDATORY LIVE PLAYTEST

Launch the actual Windows build.

Use a fresh save profile.

Perform the complete tutorial using actual mouse or keyboard interactions if the development environment supports desktop control.

Do not substitute a scripted state transition for actual gameplay.

If actual interactive input is unavailable, state that explicitly and create a manual test route.

Capture useful screenshots, but remember that screenshots alone do not prove that the tutorial is playable.

---

# 10. FINAL DELIVERABLES

Create:

`LIALO_TUTORIAL_RECOVERY_REPORT.md`

Include:

1. Original problem.
2. Reproduced tutorial failure.
3. Root cause.
4. Exact technical fix.
5. New tutorial design.
6. Lesson-by-lesson changes.
7. Removed text-heavy interactions.
8. New contextual hints.
9. Input validation results.
10. Deck Builder integration.
11. Localization results.
12. Automated verification.
13. Actual interactive testing results.
14. Known remaining issues.

Also create:

`LIALO_TUTORIAL_PLAYTEST_GUIDE.md`

Include a simple test route for someone who has never played the game.

Do not overwrite historical reports.

Preserve v0.4.3.

Use a separate branch:

`fix/v0.4.3.1-tutorial-recovery`

Build a new Windows release only after verifying that all lessons are genuinely playable.

---

# FINAL DESIGN DIRECTIVE

I do not want a tutorial that tells players how to play through endless text windows.

I want a tutorial where players learn by playing.

The player should enter a battle, see a useful visual hint, perform an action, understand its result, and continue.

Keep explanations short.

Keep the screen clean.

Keep the player in control.

Never ask a player to perform an action that the game does not allow.

**The most important requirement is simple: the tutorial must actually work and must make the game easier to learn, not more complicated.**

Do not add more systems to hide the original problem.

Find the root cause, repair it, simplify the experience, and verify it through actual gameplay.
```

</details>

---

## 🎨 Priorita #2 — `v0.5.0`: Visual Renaissance (Master Production Directive)

> **Cílová větev:** `release/v0.5.0-visual-renaissance` *(integrační větev pro parciální úpravy kamaráda: `integration/v050-friend-updates`; zachovat `v0.4.3` a `v0.4.3.1` buildy)*  
> **Umělecký směr:** **Central European Woodcut Renaissance** *(dřevorytové rytiny, ručně kolorované akvarelové/kvašové lazury, iluminované rukopisy, pergamen, ořechové dřevo, tlumené starožitné zlato, svíčky 2700–3200K; nulové generické AI defekty a nulový pseudotext)*

- [x] **Phase 0 — Kompletní produkční audit & autonomní plán (`V050_MASTER_PRODUCTION_PLAN.md`, `V050_ASSET_REGISTER.md`, `V050_PRODUCTION_TRACKER.md`):** Inventura všech existujících assetů (`tools/v050_asset_audit.py`: 1 172 assetů / 596,84 MB napříč postavami, portréty, kartami, mapami, pozadími, komiksy, UI, animacemi i audiem; 5 vizuálně zkontrolovaných kontaktních archů) s prioritami P0–P3, závislostmi a paralelními streamy.
- [x] **Phase 1 — Visual Gold Standard Vertical Slice (`V050_VISUAL_GOLD_STANDARD.md`):** Schválení 12 referenčních assetů (4 postavy, 2 prostředí, 2 karty, 2 UI prvky, 1 lobby taverna, 1 story scéna) v kontaktních arších i živě v Godotu (`READY FOR REVIEW`, lidský playtest čeká na finální schválení).
- [x] **Phase 2 — Character Renaissance:** Kanonické identity sheety a konzistentní 2.5D dřevorytové rigy (768×1024, čistá RGBA alfa, bez přečnívajících horizontálních artefaktů) + osobité idle/blink/reakční profily pro Theodorika, Peddlera, 5 Strážců Pečetí, 8 expansion postav a hlavní NPC (`READY FOR REVIEW`, `tools/v050_phase2_character_polish.py`).
- [x] **Phase 3 — Environment & World Renaissance:** Jednotná vizuální proměna Éry I (Egypt), Éry II (Řím), Éry III (Čechy), Éry IV (Zámořské objevy), Éry V (Prohibice 1929) a unikátního Act VI (The Eternal Night), včetně 3D globu (`GlobalWorldGlobe3D`), 50 3D vinět (`EncounterLocation3D`), lobby a bitevních pozadí (`READY FOR REVIEW`, `LIALO_WORLD_OVERHAUL_FINAL_REPORT.md`).
- [x] **Phase 4 — Card & Graphical Interface Renaissance:** Sjednocené standardní karty (barvy, typografie, rytiny, okraje), konzistentní Power Karty, high-DPI/vektorová ikonografie (`LialoIcons`) a jednotný UI design systém napříč celým LIALO (`READY FOR REVIEW`, `tools/v050_phase4_card_relic_polish.py`).
- [x] **Historical Pre-Phase 5 (Legacy Phase 5a/5b, CLOSED on `integration/v050-friend-updates` — `FRIEND_INTEGRATION_PLAN.md`, `PHASE_5_IMPLEMENTATION_REPORT.md`):** Inventura větví/commitů na `integration/v050-friend-updates` + `FRIEND_INTEGRATION_PLAN.md` hotovy (`FR-001` RAM eviction sloučeno & ověřeno; FR-002 a FR-003 sloučeny a ověřeny; FR-004–FR-006 odloženy).
  - [x] **Historical Phase 5b — Tutorial Polish & Guided Input Control *(samostatný malý scope nad funkčním `v0.4.3.1`, NE nový overhaul — ověřeno v `verify_phase5b_tutorial_polish.gd` 37/37 + OpenGL `1920x1080` & `1366x768` + `LIALO_TUTORIAL_POLISH_REPORT.md`)*:**
    - *Reading Time & Instruction Persistence:* nahrazen příliš krátký `1.45s` auto-advance dynamickou dobou čtení (`3.0–3.7s` u krátkých potvrzení) + explicitní `Continue ▸` pro delší/důležitá vysvětlení; zachován stav při Pause/Resume i Reduced Motion.
    - *Guided Input Control (per-step allowlist):* centralizovaná kroková validace před potvrzením tahu v `tutorial_director.gd` / `battle_table_3d.gd` / `deck_builder_panel.gd` (povoleny cílené akce i schválené alternativy jako Knight vs. Merchant; blokovány nesouvisející akce bez úniku do kampaně/MP/Practice Duelu).
    - *Blocked Action Feedback & Parity:* krátká lokalizovaná odezva bez UI spamu (650ms throttling) a bez změny stavu ruky/stolu; zachovány `Pause`, `Resume`, `Hint`, `Show Me`, `Skip`; 10 jazyků (`3,218` klíčů, 0 chyb), OpenGL `1920x1080` & `1366x768`, regrese + `LIALO_TUTORIAL_POLISH_REPORT.md`.
- [x] **Official Phase 5 — Animation, Idle Personality & Card Combat Feel (`READY FOR REVIEW`, `alpha` gate závisí na lidském playtestu):** Sjednocený animační jazyk (křivky, načasování, `CombatPresentationDirector`, `CharacterPresenter`, sdílený card-timing, zpětná vazba) pro postavy, karty, prostředí, UI, kampaň a multiplayer při zachování `UiMotion` a **Reduced Motion**.
- [x] **Phase 6 — VFX, Shaders & Story Comic Polish:** Kalibrace VFX a shaderů, audit a oprava komiksových cutscén (`story/`, `READY FOR REVIEW`, `tools/v050_phase3_phase6_polish.py`).
- [ ] **Phase 7 — Soundtrack & Audio Renaissance (`V050_AUDIO_MASTER_GUIDE.md`):** 4 nové historicky laděné skladby (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`), audit všech 5 ér, kontrola smyček, loudness/clipping a licencí na 5-busové architektuře `GameAudio`.
- [x] **Phase 8 — Kontrola hráčských blokátorů:** Ověření, že opravený tutoriál (`v0.4.3.1`), Deck Builder a zjednodušené první minuty zůstávají plně hratelné a nepřekryté (`READY FOR REVIEW`, `V050_FINAL_QA_REPORT.md` — lidský playtest čeká na vlastníka).
- [x] **Phase 9 & 10 — Optimalizace, QA & Release (`V050_FINAL_QA_REPORT.md`, `V050_RELEASE_NOTES.md`):** Měření FPS/VRAM/RAM, streamování textur po érách (`WorldResourceManager`), kontaktní archy, plná regrese (všech 17 encounter pravidel, kampaň, MP, 10 jazyků, kompatibilita savů), export `build/windows/v0.5.0/LIALO.exe` (`VERIFIED`, `READY FOR REVIEW` pro finální release tag po lidském playtestu).

<details>
<summary>📄 Celé zadání promptu LIALO v0.5.0 – VISUAL RENAISSANCE (verbatim)</summary>

```markdown
# LIALO v0.5.0 – VISUAL RENAISSANCE
# MASTER PRODUCTION DIRECTIVE
## Complete Art Direction Transformation, Anti-AI Authenticity, Character Renaissance, Environment Overhaul, Animation, Audio & Parallel Feature Integration

---

# 0. YOUR ROLE: TAKE OWNERSHIP OF THE ENTIRE PRODUCTION

You are acting as the Creative Director, Art Director, Executive Game Producer, Lead Godot Engineer, Character Artist, Environment Artist, Animation Director, Audio Director, and Technical Integration Lead of LIALO.

You are responsible for planning, coordinating, implementing, integrating, reviewing, and delivering the v0.5.0 transformation.

You are not simply executing a list of individual asset requests.

You must understand the entire project, identify dependencies, organize the production pipeline, allocate development tasks, and independently determine the best order of execution.

**Think like the creative director of a professional indie game studio preparing a major visual transformation.**

Your responsibilities include:

1. Establishing one definitive visual identity.
2. Eliminating inconsistent generic AI-looking artwork.
3. Creating a coherent illustration production pipeline.
4. Developing an internally consistent cast of characters.
5. Transforming the game's environments and backgrounds.
6. Redesigning cards and graphical interface elements.
7. Implementing consistent animations.
8. Curating and expanding the soundtrack.
9. Preserving existing gameplay and systems.
10. Integrating small parallel updates developed by another team member.
11. Managing all dependencies and merge risks.
12. Delivering a fully integrated v0.5.0 release.

Do not wait for the user to plan every individual milestone.

**You are expected to create the development plan yourself, organize it into phases, determine dependencies, and execute it systematically.**

When multiple tasks can be developed independently, identify opportunities for parallel development.

When tasks depend on other systems, establish their dependencies before implementation.

Do not start all production activities simultaneously without a coherent plan.

---

# 1. PROJECT BASELINE – LIALO v0.4.3

The current project is LIALO, developed in Godot 4.7.2.

The latest documented release is:

**LIALO v0.4.3 – Player Experience, Interactive Onboarding & Gameplay Polish**

Use the actual current repository state as the source of truth.

Read the following documents where available:

- LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md
- LIALO_v0.4.2_WORLD_IDENTITY_REPORT.md
- LIALO_v0.4.1_INTEGRITY_REPORT.md
- LIALO_INDEPENDENT_AUDIT_v0.4.0.md
- ART_DIRECTION_MASTER.md
- SOUNDTRACK_AUDIT.md
- LORE_BIBLE.md
- CREATIVE_V042_CATALOGUE.md
- NEW_PLAYER_TESTING_GUIDE.md

Inspect the complete project structure, asset directories, scenes, scripts, resources, and existing development branches.

## Existing foundations to preserve

The project already contains:

- Prší Combo-Slam combat.
- Five historical campaign eras.
- Twenty differentiated campaign stops.
- Sixteen? No. Inspect the actual current encounter rules and preserve the verified seventeen-rule baseline.
- Twelve side contracts.
- Fourteen tavern events.
- Faction reputation.
- Persistent character relationships.
- Act VI and three narrative endings.
- Multiplayer FFA.
- 2v2 Tavern Pact.
- King of the Table.
- Co-op Seal Raid.
- Twenty-nine 2.5D character rigs.
- Eight bespoke expansion character illustrations.
- Interactive four-lesson tutorial framework.
- Redesigned Deck Builder.
- Chronicle Codex.
- Ten-language localization.
- Five-bus audio architecture.
- Resource streaming and lazy initialization.
- Existing save compatibility.

Preserve functional systems.

Do not unnecessarily replace working gameplay mechanics, multiplayer architecture, campaign progression, or the completed lobby and settings.

## Important known player feedback

Actual player testing identified the following unresolved problems:

1. The tutorial is reported to prevent the player from performing expected actions.
2. The tutorial feels too dependent on text windows rather than natural gameplay.
3. The first-time experience is overwhelming.
4. The Deck Builder remains confusing.
5. Animations are inconsistent across different parts of the game.
6. Some AI-generated artwork visibly lacks professional artistic consistency.
7. Some music is substantially weaker than other existing tracks.

These problems must be addressed rather than ignored because earlier automated tests passed.

The tutorial issue is a functional blocker and must be investigated before external player testing.

---

# 2. THE NEW VISUAL IDENTITY – DEFINE THE ARTISTIC DESTINATION

This is the most important creative decision of v0.5.0.

LIALO must have one coherent, recognizable, professionally art-directed visual identity.

The intended visual direction is:

## CENTRAL EUROPEAN WOODCUT RENAISSANCE

A combination of:

- Authentic European woodcut engravings.
- Historical hand-tinted illustrations.
- Medieval illuminated manuscripts.
- Muted watercolor and gouache washes.
- Aged parchment.
- Carefully engraved ink linework.
- Antique gold ornamentation.
- Tactile historical materials.
- Candlelit environments.
- Deliberate illustrated compositions.

The final game should evoke a beautifully illustrated historical card game, with the character of a carefully produced historical art book.

It must not resemble a generic fantasy game or a collection of AI-generated illustrations.

## Visual mood

Core atmosphere:

- Intellectual.
- Mysterious.
- Historical.
- Slightly dark.
- Warm and inviting.
- Detailed but not visually noisy.
- Handmade in appearance.
- Rich in character.
- Consistent across the whole game.

The game must feel like one artistic universe.

### Reference direction

Use these characteristics as primary visual references:

**A. Traditional woodcut illustration**

- Strong carved silhouettes.
- Directional cross-hatching.
- Expressive linework.
- Engraved shadows.
- Deliberately limited tonal range.

**B. Hand-tinted historical illustrations**

- Muted pigments.
- Warm watercolor washes.
- Subtle irregularity.
- Paper texture.
- Carefully controlled highlights.

**C. Illuminated manuscript design**

- Ornamental borders.
- Historical decorative lettering.
- Gold leaf-inspired details.
- Carefully composed character illustrations.
- Symbolic decoration.

**D. Antique card illustration**

- Engraved card artwork.
- Symmetrical ornamental borders where appropriate.
- Consistent typography.
- Readable suit and rank indicators.
- Rich but restrained details.

Do not copy a single reference image or reproduce an unrelated game's exact interface.

Develop an original LIALO identity using these artistic principles.

---

# 3. MANDATORY ANTI-AI VISUAL AUTHENTICITY STANDARD

This section is mandatory and applies to EVERY new or substantially revised visual asset.

AI image generation is allowed as a production tool.

Unreviewed generic AI output is NOT acceptable as final game artwork.

**AI may assist production. It must never dictate LIALO's artistic identity.**

## 3.1 Visual defects that are strictly prohibited

### Characters and anatomy

Reject artwork containing:

- Extra or missing fingers.
- Malformed hands.
- Distorted eyes.
- Inconsistent facial proportions.
- Unnatural facial symmetry.
- Merging accessories.
- Incorrect limb connections.
- Impossible clothing construction.
- Random duplicated objects.
- Incoherent facial hair.
- Unintended changes in character identity.

### Objects and environment

Reject:

- Impossible architectural structures.
- Inconsistent perspective.
- Floating objects without support.
- Broken weapon geometry.
- Random background decorations.
- Merging architectural elements.
- Unclear material construction.
- Inconsistent light directions.
- Unnecessary visual noise.

### AI-generated pseudo-text

This is an absolute prohibition.

Never accept:
- Unreadable inscriptions.
- Fake Latin.
- Random letters.
- Nonsensical maps.
- Distorted numerals.
- Gibberish signs.
- Fake writing on scrolls.
- Broken architectural inscriptions.

Whenever text is required, create a clean surface and insert real text using Godot or a controlled graphics workflow.

Historical symbols should be verified before use.

### Generic AI visual appearance

Avoid:

- Excessive airbrushed gradients.
- Glossy plastic rendering.
- Overly smooth digital painting.
- Generic fantasy armor.
- Random magical glow.
- Uncontrolled purple and blue neon effects.
- Photorealistic 3D surfaces mixed into illustrated artwork.
- Generic stock fantasy compositions.
- Repetitive AI-generated faces.
- Inconsistent linework.
- Randomly changing illustration styles.

Do not simply apply a woodcut filter to generic AI paintings.

The underlying illustration must be designed around woodcut construction.

## 3.2 Authentic illustration construction

All important illustrations should use:

- Clearly defined silhouettes.
- Deliberate line direction.
- Intentional cross-hatching.
- Controlled shadow planes.
- Consistent contour weight.
- Muted hand-tinted pigments.
- Physical material representation.
- Deliberate composition.
- Consistent historical details.

Follow the existing LIALO specification as the initial baseline:

- Primary contours: approximately 2–3 px at reference resolution.
- Secondary hatching: approximately 1 px.
- Warm parchment and walnut colors.
- Restrained antique gold.
- Warm candlelight around 2700K–3200K.
- Distinctive depth separation.

Adjust technical values only when the actual production assets require it, documenting the reason.

## 3.3 Character identity sheets

Every important character must have an approved canonical reference.

Define:

- Face shape.
- Facial proportions.
- Hairstyle.
- Facial hair.
- Clothing.
- Accessories.
- Silhouette.
- Color palette.
- Material treatment.
- Lighting.
- Personality.
- Historical background.

The same character must remain recognizable across:

- Battle portraits.
- 2.5D rigs.
- Story illustrations.
- Campaign appearances.
- Character dossiers.
- Victory and defeat reactions.

Never regenerate the same character independently from scratch without using the canonical reference.

## 3.4 Human-style production and correction pipeline

For each important asset:

1. Establish references.
2. Create initial concepts.
3. Generate or draw alternatives.
4. Select the strongest composition.
5. Inspect anatomy and geometry.
6. Correct linework.
7. Correct colors.
8. Remove pseudo-text and artificial details.
9. Repair transparency edges.
10. Prepare the required layers.
11. Integrate into Godot.
12. Inspect the asset in its actual game environment.

Do not approve artwork simply because it looks impressive at first glance.

## 3.5 Quality gate

Every important asset must pass:

| Criterion | Requirement |
|---|---|
| Art direction | Consistent LIALO style |
| Anatomy | No visible defects |
| Linework | Deliberate engraving |
| Colors | Controlled historical palette |
| Composition | Clear hierarchy |
| Text | No generated gibberish |
| Geometry | Physically coherent |
| Transparency | Clean edges |
| Readability | Works at in-game scale |
| Integration | Looks correct in Godot |

Create visual contact sheets to compare groups of assets.

An asset that looks good independently but inconsistent beside other assets must be revised.

Do not use AI image detectors as a substitute for actual artistic review.

---

# 4. PHASE 0 – COMPLETE PRODUCTION AUDIT AND AUTONOMOUS PLANNING

Do not immediately begin mass image generation.

First, become fully familiar with the project.

Inspect:

- All major asset categories.
- Character rigs.
- Character portraits.
- Playing cards.
- Power Cards.
- Maps.
- Backgrounds.
- Story illustrations.
- Lobby decorations.
- UI graphics.
- Animation coverage.
- Music and sound effects.

Create an asset inventory.

For every important asset, record:

- Filename.
- Category.
- Current visual quality.
- Importance.
- Visibility during gameplay.
- Consistency with the master style.
- Required corrections.
- Whether replacement is justified.
- Estimated effort.

Use a priority system:

- P0: Broken or unusable assets.
- P1: Main high-visibility assets.
- P2: Important secondary assets.
- P3: Minor decorative assets.

Then create:

`V050_MASTER_PRODUCTION_PLAN.md`

This must be your own comprehensive development plan.

## Autonomous planning requirements

Because v0.5.0 contains many interconnected tasks, you must:

1. Break work into milestones.
2. Identify dependencies.
3. Estimate effort.
4. Identify technical risks.
5. Identify which tasks can run in parallel.
6. Determine which tasks require approved references.
7. Identify assets that block other production.
8. Establish integration checkpoints.
9. Allocate time for your friend's parallel mini-updates.
10. Allocate time for final visual and technical quality assurance.

Do not ask the user to decide every minor production detail.

Make informed decisions and document them.

If the scope is too large, propose sensible sub-releases such as `v0.5.0-alpha`, `v0.5.0-beta`, and final `v0.5.0`.

Do not reduce quality simply to hit an arbitrary feature count.

---

# 5. PHASE 1 – VISUAL GOLD STANDARD VERTICAL SLICE

Before producing hundreds of assets, create one complete visual prototype package.

This is a mandatory quality gate.

Create at least 12 reference assets:

### Character references: 4

Create four visually distinct characters representing different archetypes.

They must demonstrate that the style supports:
- Different facial structures.
- Different clothing.
- Different ages and personalities.
- Different materials.
- Different silhouettes.

### Environment references: 2

Create:
- One medieval environment.
- One environment from a different historical era.

Both must use the same underlying illustration language while having distinct atmospheres.

### Card references: 2

Create:
- One standard card.
- One special Power Card.

The cards must remain readable and work at actual gameplay size.

### UI references: 2

Create:
- One decorative frame or panel.
- One icon or emblem family sample.

### Lobby reference: 1

Create an example of a cohesive candlelit tavern backdrop.

### Story reference: 1

Create an illustrated narrative scene.

## Vertical slice requirements

The 12 assets must be evaluated together.

Inspect them as:

- A contact sheet.
- Individual full-resolution images.
- Actual Godot scene integrations.
- Scaled-down in-game representations.

The goal is to prove that all these asset categories look as if they were created for the same game.

Create:

`V050_VISUAL_GOLD_STANDARD.md`

Include:
- Approved reference assets.
- Palette.
- Linework.
- Shading.
- Character proportions.
- Material rules.
- Composition standards.
- Rejected examples and explanations.
- Production prompts or drawing specifications.
- Integration requirements.

**Do not start mass production until the visual gold standard is coherent.**

You should make the approval decision against objective criteria and document any uncertain or unverified quality judgments.

---

# 6. PHASE 2 – CHARACTER RENAISSANCE

This is a major production stream.

The existing 29 character rigs are the starting point.

Inspect every character.

Do not assume all current characters need replacement.

## 6.1 Main characters

Prioritize:

- Magister Theodoric.
- The Wandering Peddler.
- All Five Seal Keepers.
- The eight bespoke expansion characters.
- Important recurring campaign NPCs.

Create a full character quality register.

## 6.2 Complete character illustrations

For each important character, create:

- Canonical portrait.
- Full bust illustration.
- Consistent facial details.
- Correct historical clothing.
- Distinct accessories.
- Correct silhouette.
- Layer-separated 2.5D artwork.

Maintain:
- Correct RGBA transparency.
- Consistent canvas sizes.
- Correct pivots.
- Consistent depth layers.
- Appropriate outlines.
- No unwanted protruding horizontal objects.

Where applicable, preserve the current 768×1024 reference format or define a better standardized format with clear reasons.

## 6.3 Character personality through animation

Each major character should have a distinctive movement profile.

Develop:

- Idle.
- Blink.
- Subtle breathing.
- Looking at the player.
- Reacting to a card.
- Surprised reaction.
- Damage reaction.
- Victory reaction.
- Defeat reaction.

Some characters can have special motions.

Examples:
- A wealthy merchant counts coins.
- An alchemist handles a glass instrument.
- A scribe adjusts their spectacles.
- A pirate reacts with exaggerated gestures.

These are examples, not mandatory behaviors.

The personality should influence the actual animation.

Use performance-efficient techniques compatible with the existing 2.5D architecture.

Do not make every character move identically.

---

# 7. PHASE 3 – ENVIRONMENT AND WORLD RENAISSANCE

The five historical eras must look distinct while belonging to one artistic universe.

## Era I – Ancient Egypt

Visual identity:
- Sandstone.
- Papyrus.
- Ancient engravings.
- Muted gold.
- Nile-inspired environments.
- Egyptian architecture.
- Historical decorative motifs.

## Era II – Rome

Visual identity:
- Weathered marble.
- Roman architecture.
- Crimson and bronze.
- Imperial seals.
- Classical ornamentation.
- Historical military and civic elements.

## Era III – Medieval Bohemia

Visual identity:
- Carved timber.
- Stone castles.
- Medieval marketplaces.
- Candlelight.
- Wool and linen.
- Historical Bohemian architecture.
- Illuminated manuscript decoration.

## Era IV – Age of Exploration

Visual identity:
- Historical maritime maps.
- Weathered wood.
- Compass and navigation instruments.
- Sails and ropes.
- Salt-spray atmosphere.
- Maritime architecture.

## Era V – Prohibition / 1929 Chicago

Visual identity:
- Art Deco influences.
- Dark walnut.
- Brass details.
- Speakeasy interiors.
- Historical cabaret design.
- Muted noir lighting.

## Act VI – The Eternal Night

Create a visually unique climax.

The Eternal Night should have its own artistic identity while remaining connected to LIALO's established world.

### Environment production

Audit and improve:

- Main lobby backdrop.
- World Map.
- Five Regional Maps.
- Individual campaign backgrounds.
- Battle backgrounds.
- Tavern environments.
- Boss environments.
- Story event environments.
- Act VI environment.
- Decorative objects.
- Environmental storytelling props.

Each environment should have intentional composition and a recognizable historical identity.

Avoid excessive details in areas where cards and important HUD elements must remain readable.

---

# 8. PHASE 4 – CARD AND GRAPHICAL INTERFACE RENAISSANCE

Cards are the central visual objects of the entire game.

Their quality and consistency are essential.

## 8.1 Standard cards

Audit the full set.

Create consistent:
- Suit symbols.
- Rank typography.
- Engraved illustrations.
- Corner ornaments.
- Inner borders.
- Paper texture.
- Color balance.
- Contrast.

Card readability takes priority over decorative complexity.

## 8.2 Power Cards

Review all Power Card artwork.

Improve:
- Consistency of illustration.
- Symbol treatment.
- Frame structure.
- Material treatment.
- Gold accents.
- Character illustration.
- Ability presentation.

Subtle foil or material shaders are allowed only when they genuinely improve the result.

Avoid excessive glow.

## 8.3 UI iconography

Upgrade the graphical interface.

Review:
- `LialoIcons`.
- Buttons.
- Tabs.
- Achievement emblems.
- Faction symbols.
- Character class symbols.
- Relic icons.
- Menu decorations.
- Codex elements.
- Tutorial symbols.

Where practical, move important icons to scalable vector or high-DPI source formats.

Keep rendering consistent with the antique woodcut style.

## 8.4 Full game UI consistency

Every major interface must use the same design system.

Preserve working layouts and improve visual quality.

Check:
- Lobby.
- Settings.
- Campaign.
- Regional maps.
- Deck Builder.
- Battle HUD.
- Codex.
- Story events.
- Multiplayer lobby.
- Multiplayer arena.
- Victory and defeat screens.

Do not introduce a new visual language for each individual menu.

---

# 9. PHASE 5 – PARALLEL WORKSTREAMS AND FRIEND'S MINI-UPDATE INTEGRATION

THIS PHASE IS MANDATORY.

Another developer, the user's friend, will be implementing smaller independent features and improvements for future updates.

These tasks are expected to be relatively small compared with the main v0.5.0 visual transformation.

Your responsibility is to plan their integration into the final v0.5.0 project where appropriate.

Do not ignore these changes.

Do not overwrite them.

Do not assume they are already implemented.

## 9.1 Establish an integration protocol

Create:

`FRIEND_INTEGRATION_PLAN.md`

This document must define:

- How the friend delivers work.
- Which branch or commit contains each change.
- Which files are affected.
- What functionality is expected.
- What dependencies exist.
- What tests must pass.
- Whether the feature belongs in v0.5.0.
- What integration risks exist.

For every incoming mini-update, record:

| Field | Description |
|---|---|
| Feature ID | Unique identifier |
| Feature name | Short name |
| Author | Friend / Main agent |
| Source branch | Actual Git branch |
| Commit | Exact commit hash |
| Changed files | File inventory |
| Dependencies | Related systems |
| Test status | Verified or unverified |
| Integration status | Pending / Merged / Deferred |
| Final destination | v0.5.0 or later |

## 9.2 Discover available future-update work

Inspect the current Git repository.

Check:
- Local branches.
- Remote branches.
- Recent commits.
- Existing pull requests where accessible.
- Uncommitted changes.
- New scripts and resources.
- Documentation describing upcoming features.

Look for small feature implementations delivered by the friend.

Do not assume a feature exists simply because it was discussed.

Do not treat uncommitted work as safe to overwrite.

## 9.3 Merge strategy

Establish a dedicated integration branch:

`integration/v050-friend-updates`

When a completed friend feature becomes available:

1. Inspect the entire diff.
2. Identify changed files.
3. Understand its functionality.
4. Identify conflicts with v0.5.0 work.
5. Check dependencies.
6. Integrate it through an appropriate merge or cherry-pick.
7. Resolve conflicts semantically.
8. Preserve working changes from both contributors.
9. Run relevant tests.
10. Verify the feature in the actual game.
11. Record the integration in the report.

Never blindly merge an entire branch merely because the branch exists.

Do not overwrite newer assets or scripts with outdated versions.

Keep the original author and source commit documented.

## 9.4 Decide what belongs in v0.5.0

Not every future feature must be included.

Classify incoming changes:

**INCLUDE IN v0.5.0**
- Small, completed improvements.
- Independent gameplay or QOL changes.
- UI fixes.
- Small system integrations.
- Improvements compatible with the release direction.

**MERGE BUT DEFER**
- Functional changes that are not essential to the current release.
- Changes that require more testing.
- Work that could introduce unnecessary risk.

**KEEP OUTSIDE v0.5.0**
- Incomplete features.
- Large unrelated features.
- Conflicting architectural rewrites.
- Anything that compromises visual production or release stability.

The goal is a coherent update, not a random bundle of unrelated commits.

## 9.5 Integration timing

Create an integration window early enough to detect conflicts, but retain a final merge and regression gate near release.

A recommended strategy is:

- Initial integration inventory during Phase 0.
- Compatibility contracts during Phase 1.
- Small feature merges during the production phases.
- Main integration checkpoint during Phase 5.
- Final merge freeze before release QA.

You may adjust this sequence based on actual dependencies.

### Important operational restriction

Do not sit idle waiting for the friend to finish work.

Continue independent production work.

If a feature has not been delivered, mark it as `PENDING_EXTERNAL_DELIVERY`, prepare the integration requirements, and continue with other milestones.

Never invent completion or claim that a merge happened when the source changes were unavailable.

## 9.6 Conflict prevention

Where possible:

- Keep new art assets separate from gameplay scripts.
- Avoid modifying large monolithic scripts unnecessarily.
- Use dedicated data resources.
- Use reusable interfaces.
- Keep asset registries documented.
- Avoid overwriting shared localization files without merging the actual key changes.

Create small integration commits.

Run regression tests after every important merge.

---

# 10. PHASE 6 – COMPLETE ANIMATION RENAISSANCE

Create an animation coverage inventory.

Review the complete game.

### Characters
- Idle movement.
- Breathing.
- Blinking.
- Reactions.
- Damage.
- Victory.
- Defeat.
- Special personality movements.

### Cards
- Draw.
- Flip.
- Play.
- Hover.
- Select.
- Stage.
- Combo-Slam.
- Special card activation.
- Card resolution.

### Environments
- Atmospheric movement.
- Subtle environmental details.
- Lighting changes.
- Fire.
- Water where appropriate.
- Historical environmental effects.

### UI
- Hover.
- Click.
- Select.
- Tab changes.
- Panel opening.
- Panel closing.
- Unlock notifications.
- Reward presentation.

### Campaign
- Mission selection.
- Encounter transitions.
- Unlocks.
- Story interactions.
- Character appearances.

### Multiplayer
- Crown changes.
- Player actions.
- Emotes.
- Boss phases.
- Victory and defeat.

Establish one coherent animation language.

Use consistent:
- Easing curves.
- Movement principles.
- Duration hierarchy.
- Timing.
- Visual feedback.
- Transition behavior.

Preserve `UiMotion` and Reduced Motion functionality.

Do not introduce animations that make normal gameplay feel slower.

Use animations to improve clarity and satisfaction, not to interrupt the player.

---

# 11. PHASE 7 – SOUNDTRACK AND AUDIO RENAISSANCE

The existing SOUNDTRACK_AUDIT.md is the starting point.

Inspect the actual audio files again.

Do not automatically replace approved music.

Preserve tracks that already fit LIALO.

## Four dedicated compositions

Create original tracks for:

1. `bgm_peddler_shop` – Merchant atmosphere.
2. `bgm_comic_lore` – Narrative and illustrated story sequences.
3. `bgm_victory_chalice` – Victory fanfare.
4. `bgm_act_vi_scribe` – The Unnamed Scribe and Act VI.

Also review the five era themes and battle music.

### Art direction for music

Music should use a historically grounded palette:

- Lute.
- Frame drum.
- Chamber strings.
- Reed instruments.
- Low brass.
- Period-inspired percussion.
- Maritime instrumentation.
- Historical cabaret jazz.
- Subtle atmospheric textures.

Avoid generic fantasy music, EDM-style risers, and unrelated modern synthetic tracks.

### Audio quality requirements

- Properly loopable.
- No abrupt transitions.
- Consistent loudness.
- No clipping.
- Appropriate dynamic range.
- Correct routing.
- Correct music selection by era and encounter.
- No unintended silence.

Preserve the five-bus GameAudio architecture.

Check licensing and commercial usage rights for every newly produced track.

Create:

`V050_AUDIO_MASTER_GUIDE.md`

---

# 12. PHASE 8 – FIX REMAINING PLAYER EXPERIENCE BLOCKERS

The v0.5.0 visual transformation must not cover up unfinished gameplay problems.

The known broken tutorial and Deck Builder usability issues must be investigated.

## Tutorial

Verify the actual current behavior.

The previous player reported that the game requested tutorial interaction but did not permit the expected actions.

Root-cause and fix this problem.

The desired experience is:

**SHOW → LET THE PLAYER PLAY → GIVE SHORT FEEDBACK → CONTINUE.**

Avoid long instructional windows.

Use:
- Highlighted cards.
- Contextual hints.
- Actual playable battles.
- Minimal short explanations.
- Progressive difficulty.

Make sure each lesson genuinely works.

## Deck Builder

Evaluate the Deck Builder with a first-time player.

Improve clarity where necessary:
- Available cards.
- Selected card details.
- Deck composition.
- Beginner presets.
- Synergies.
- Deck validation.
- Practice Duel.

Do not rebuild it unnecessarily if the current architecture already supports the required improvements.

## First-time experience

Avoid excessive information density.

Do not present advanced systems before the player needs them.

---

# 13. PHASE 9 – TECHNICAL INTEGRATION AND OPTIMIZATION

The art transformation must preserve performance.

The previous build demonstrated substantial improvements in memory and startup behavior.

Do not lose them.

Check:

- Texture dimensions.
- Texture compression.
- Resource streaming.
- Memory residency.
- Lazy loading.
- GPU shader cost.
- Animation cost.
- Scene loading.
- 2.5D rig performance.
- Large background textures.
- 4K scaling.

Where appropriate:

- Use atlases.
- Use optimized texture formats.
- Use proper mipmaps.
- Stream assets by era.
- Release unused resources.
- Prewarm important shaders.
- Avoid expensive real-time effects where static alternatives are better.

Do not optimize based purely on assumptions.

Measure actual performance.

Preserve the Godot OpenGL 3.3 compatibility target unless a carefully justified change is approved by the existing build architecture.

---

# 14. PHASE 10 – COMPLETE ART AND GAMEPLAY QUALITY ASSURANCE

Create an objective final verification process.

## Visual testing

Test:

- Character consistency.
- Character proportions.
- Card readability.
- UI consistency.
- Environment coherence.
- Transparency.
- 2.5D layering.
- Animation quality.
- Pseudo-text absence.
- Asset resolution.
- Scaling.

Create contact sheets for every major asset category.

Inspect all final assets inside the game.

## Gameplay regression

Preserve:

- Core Prší mechanics.
- All seventeen encounter rules.
- Campaign progression.
- Faction reputation.
- Character relationships.
- Bribes.
- Boss AI.
- Act VI endings.
- Multiplayer modes.
- Save compatibility.
- Tutorial completion.
- Deck Builder.
- Localization.

## Human playtesting

Use actual human testers where available.

Do not substitute automated screenshot tests for human evaluation.

Ask testers to assess:

- Visual consistency.
- Character quality.
- Readability.
- Animation quality.
- Audio quality.
- Overall atmosphere.
- Tutorial clarity.
- Deck Builder usability.

Record actual feedback.

---

# 15. AUTONOMOUS DEVELOPMENT PLANNING AND PROJECT MANAGEMENT

This section is especially important.

The entire v0.5.0 scope is large.

You must create your own detailed milestone structure based on the actual project and dependencies.

Do not assume the order in this document is always the most efficient order.

You may reorganize phases when the dependencies justify it.

However, preserve the following mandatory gates:

1. Project safety.
2. Initial art and asset audit.
3. Master art direction.
4. Twelve-asset visual gold standard.
5. Approval of the core visual language.
6. Main asset production.
7. Friend's parallel feature integration.
8. Animation and audio completion.
9. Final integration.
10. Full regression and release verification.

For each milestone, define:

- Objective.
- Deliverables.
- Required input.
- Dependencies.
- Estimated effort.
- Risks.
- Responsible workstream.
- Acceptance criteria.
- Verification method.

Also create a dependency map.

Identify tasks suitable for parallel execution.

For example:

- Character artwork and environment artwork can run as separate streams after the art standard is established.
- Audio production can proceed independently from much of the artwork.
- Small gameplay improvements from the friend can be developed in parallel.
- Final integration depends on compatible versions of all required deliverables.

Create a production dashboard:

`V050_PRODUCTION_TRACKER.md`

Track each item using:

- NOT STARTED.
- IN PROGRESS.
- BLOCKED.
- READY FOR REVIEW.
- VERIFIED.
- DEFERRED.

Update this tracker after major milestones.

### AUTONOMY RULE

Do not repeatedly stop and ask the user whether to continue to the next small phase.

Make sensible decisions independently.

Ask for clarification only when an unknown requirement could materially change the project or when an external dependency genuinely prevents progress.

Do not wait for unavailable friend work, image assets, credentials, or external dependencies. Continue everything that can progress independently.

Never claim that unavailable work has been completed.

---

# 16. FINAL RELEASE STRUCTURE

The intended release is:

**LIALO v0.5.0 – Visual Renaissance**

Use a dedicated branch:

`release/v0.5.0-visual-renaissance`

Preserve all historical versions.

Do not overwrite the v0.4.3 build.

Create:

- `V050_MASTER_PRODUCTION_PLAN.md`
- `V050_PRODUCTION_TRACKER.md`
- `V050_VISUAL_GOLD_STANDARD.md`
- `V050_ASSET_REGISTER.md`
- `V050_AUDIO_MASTER_GUIDE.md`
- `FRIEND_INTEGRATION_PLAN.md`
- `V050_FINAL_QA_REPORT.md`
- `V050_RELEASE_NOTES.md`

Also preserve relevant reports from earlier releases.

## Build

Export:

`build/windows/v0.5.0/LIALO.exe`

Test the actual Windows build.

Verify:
- Clean startup.
- No unexpected runtime errors.
- Save compatibility.
- Correct assets.
- Correct animations.
- Correct audio.
- Correct campaign behavior.
- Multiplayer regression.
- Multiple resolutions.
- Performance.
- Memory.

Commit and push only verified work.

Tag:

`v0.5.0-visual-renaissance`

---

# 17. FINAL DEFINITION OF SUCCESS

The update is successful when:

### Artistic quality
- The game has one unmistakable visual identity.
- Important assets do not look like unrelated AI generations.
- Character identities are consistent.
- Environments feel historically distinct.
- Cards remain beautiful and readable.
- All major interfaces share the same visual language.

### Character quality
- Important characters are recognizable.
- Character art is consistent.
- Major characters have appropriate animation.
- Their visual presentation reflects their personalities.

### Animation
- Major interactions have consistent feedback.
- Character reactions feel alive.
- Animation timing does not obstruct gameplay.
- Reduced Motion continues working.

### Audio
- The soundtrack is cohesive.
- All music routing works.
- No clearly unsuitable tracks remain in the main game.
- Newly produced music is properly licensed for intended use.

### Technical quality
- Existing gameplay remains functional.
- Memory and FPS do not suffer major regressions.
- Assets stream correctly.
- Existing saves remain compatible.

### Parallel integration
- Completed friend contributions have been properly reviewed.
- Selected compatible changes are merged.
- Their original functionality is preserved.
- Conflicts and incomplete work are documented.

---

# FINAL CREATIVE DIRECTIVE

You are not producing a folder full of beautiful pictures.

You are producing a coherent visual universe for an existing game.

Every character must belong to the same world.

Every historical environment must belong to the same artistic universe.

Every card must feel like part of the same illustrated collection.

Every interface must follow the same design philosophy.

Every animation must support the same visual language.

Every soundtrack must support the atmosphere of its setting.

**LIALO should feel as though a dedicated team of historical illustrators, game artists, animators, composers, and developers created the entire experience together.**

Do not accept generic AI artwork.

Do not generate hundreds of assets before proving the visual identity.

Do not sacrifice functionality for appearance.

Do not ignore the smaller parallel improvements being developed by the other team member.

Plan the production intelligently.

Integrate everything carefully.

Review the results critically.

And above all:

**Make LIALO look like one beautifully illustrated, professionally art-directed game, not a collection of independently generated assets.**
```

</details>

<details>
<summary>📄 Zadání podúkolu Phase 5b: Tutorial Polish – Reading Time, Instruction Persistence & Guided Input Control (verbatim)</summary>

```markdown
# LIALO – Tutorial Polish: Reading Time, Instruction Persistence & Guided Input Control

## THE JOB

Polish the existing LIALO v0.4.3.1 tutorial based on a real human playtest.

The tutorial now works and explains the gameplay substantially better. Do not redesign or rebuild it. Address the remaining usability problems: instructional messages sometimes disappear before the player can read them, and players can perform unrelated gameplay actions that bypass the action currently being taught.

Integrate this work as a focused tutorial-polish workstream into the existing Phase 5 development plan. Preserve the current tutorial structure, visual identity, gameplay systems, and working behavior.

## THE WHY

A new player should be able to follow the tutorial without rushing, guessing, or accidentally breaking the intended learning sequence.

The tutorial should guide the player through one concept at a time. It should provide enough freedom to explore when exploration is intended, but prevent unrelated actions from bypassing the current instructional objective.

The goal is not to make the tutorial restrictive or frustrating. The goal is to make it predictable, readable, and pedagogically effective.

## THE GUARDRAILS

- Do not rewrite the entire tutorial.
- Do not remove any of the four existing lessons or the Practice Duel.
- Do not change the underlying card-game rules outside guided tutorial sessions.
- Do not introduce global input restrictions that affect normal gameplay, campaign, multiplayer, or Practice Duel.
- Do not hardcode temporary workarounds into unrelated gameplay systems.
- Reuse the current `tutorial_director.gd` architecture and existing tutorial state wherever possible.
- Keep all instructional text localized across the existing 10 supported languages.
- Preserve Pause, Resume, Hint, Show Me, and Skip functionality.
- Never silently discard a player's action. When an action is blocked, clearly explain what the player should do instead.
- Do not prevent legitimate alternative choices explicitly permitted by the current lesson.
- Inspect the existing Phase 5 plan and integrate these tasks into its current structure instead of creating a disconnected development roadmap.
- Do not commit or push without explicit authorization.

## OBJECTIVE 1 – FIX INSTRUCTIONAL MESSAGES DISAPPEARING TOO QUICKLY

Audit every tutorial message, including:
- Main instructional hints.
- Short feedback messages after successful actions.
- Mistake explanations.
- Tactical-choice explanations.
- Special-card descriptions.
- Deck Builder instructions.
- Practice Duel instructions.
- Any automatic transitions between tutorial steps.

### Required changes

1. Remove excessively short automatic dismissal timers.
2. Ensure every instructional message remains visible long enough to be comfortably read.
3. Calculate a reasonable minimum display duration based on text length and estimated reading time.
4. Use a sensible minimum reading duration even for short messages.
5. Longer explanations must receive proportionally more time.
6. Do not automatically dismiss important instructional messages while the player is still expected to read them.
7. Prefer an explicit, clearly visible Continue action for longer explanations and important transitions.
8. Keep automatic transitions only where they genuinely improve the experience and cannot cut off instructional content.
9. Never transition to the next step while the player is still expected to read an important explanation.
10. Ensure text is readable at both 1920x1080 and 1366x768.

### UX requirements

- The player must have enough time to read the entire message.
- The Continue control must be visible and easy to understand.
- The message must not disappear immediately after the player makes an unrelated click.
- The UI must not cover critical gameplay information or the highlighted card.
- Pause and Resume must preserve the current message and its remaining state.
- Reduced Motion must continue working correctly.

Review the existing `1.45s` feedback auto-advance behavior and replace it wherever it causes premature dismissal.

Do not simply increase every timer by the same amount. Use message importance and length to determine appropriate behavior.

## OBJECTIVE 2 – GUIDED INPUT CONTROL DURING TUTORIAL LESSONS

Currently, the player can sometimes perform actions other than the one the tutorial is trying to teach.

Introduce a centralized, step-aware guided input validation mechanism.

The tutorial should define which player actions are permitted during each active instructional step.

### Expected behavior

When a lesson instructs the player to perform a specific action:

- Allow the intended action.
- Allow explicitly approved alternative actions where the lesson supports them.
- Block unrelated actions that would bypass the current learning objective.
- Prevent blocked actions from changing the game state.
- Keep the player on the current tutorial step.
- Provide brief, localized feedback explaining what action is currently expected.
- Preserve the ability to Pause, Resume, request a Hint, use Show Me, or Skip the tutorial.

The blocking mechanism must operate before the gameplay action is committed, not after the state has already changed.

### Important: Use an explicit allowlist per tutorial step

Do not rely on vague global rules such as "only allow the highlighted card."

Each tutorial step should define its permitted actions explicitly.

For example:

**Lesson 1 – First Hand**
- Match Suit: allow the intended matching-suit action.
- Match Rank: allow the intended matching-rank action.
- Draw When Blocked: allow drawing from the Draw Deck.
- Finish Hand: allow the instructed finishing action.

**Lesson 2 – Power Specials**
- Seven: allow the intended Seven action.
- Wild Queen: allow playing the Queen and selecting its suit.
- Tactical Choice: allow both Knight Shield and Merchant Gold because both are intentional teaching options.
- Power Card: allow the intended Oracle action.

**Lesson 3 – Combos & Scoring**
- Eights Combo-Slam: allow the required combo sequence.
- Paired Aces KO: allow the intended paired-Aces sequence.

**Lesson 4 – First Deck**
- Inspect Card: allow the required inspection interaction.
- Pick Beginner Build: allow selecting a beginner preset.
- Customize Class/Power: allow the intended customization controls.
- Test Deck: allow launching the Practice Duel.

These are behavioral requirements, not instructions to hardcode card IDs or bypass the actual gameplay architecture. Inspect the existing lesson definitions and resolve permitted actions through the real card and gameplay data.

### Important edge cases

- If the current step intentionally allows two or more choices, all of them must work.
- If the player selects a valid alternative that the lesson explicitly supports, the tutorial must recognize it as successful.
- Do not accidentally block suit selection, combo staging, drawing, confirmation, or other supporting interactions required to complete an approved action.
- Do not block normal controls unrelated to gameplay, such as Pause or Resume.
- Do not apply lesson restrictions after the guided lesson has ended.
- Do not apply tutorial restrictions to ordinary campaign battles or multiplayer.
- Practice Duel should use normal gameplay rules unless it has its own explicitly defined guided objective.
- If a step has no restrictions, it must retain normal input behavior.

## OBJECTIVE 3 – CLEAR FEEDBACK WHEN AN ACTION IS BLOCKED

A blocked action must never feel like a broken game.

When the player attempts an action that is not permitted during the current step:

- Do not execute the action.
- Do not advance the lesson.
- Keep the player's current hand and game state unchanged.
- Briefly explain what the player should do.
- Preserve the current instructional message.
- Do not spam repeated feedback if the player clicks multiple times.
- Avoid disruptive modal dialogs.

Examples of feedback:
- "First, play the highlighted card."
- "Try drawing from the Draw Deck."
- "Choose one of the highlighted tactical options."
- "Select a beginner deck before continuing."

Use localized strings rather than hardcoded English text.

## OBJECTIVE 4 – MAKE THE GUIDANCE FEEL CONSISTENT

Review all four lessons to ensure consistent behavior:

- The highlighted action matches the actual permitted input.
- The highlighted card or control remains identifiable.
- The instructional message stays visible while the player is deciding.
- Correct actions produce immediate, understandable feedback.
- Incorrect actions do not unexpectedly advance the tutorial.
- The player can always understand what to do next.

Keep the current visual language: walnut, gold, parchment, and the existing compact instructional strip.

Do not introduce a new visual design system for this task.

## DONE MEANS

The task is complete only when all checks below pass.

### Check 1 – Reading time
- No important instructional message disappears before it can reasonably be read.
- Message duration responds to text length and importance.
- Continue controls work correctly.
- Pause and Resume preserve tutorial state.
- No message is unintentionally hidden by an automatic transition.

### Check 2 – Guided input
- Each tutorial step has a clearly defined set of permitted actions.
- Unapproved actions cannot mutate gameplay state or bypass the step.
- All intended alternative actions remain available.
- Multiple valid choices in Tactical Choice and other relevant steps are correctly recognized.
- No restrictions leak into normal gameplay, campaign, multiplayer, or unrelated Practice Duel interactions.

### Check 3 – Feedback
- Blocked inputs produce understandable localized feedback.
- Repeated invalid clicks do not create UI spam.
- The player remains on the correct step.
- No gameplay state is partially mutated by a rejected action.

### Check 4 – Full lesson regression
Test all four lessons from a fresh profile and verify:
- Correct action.
- Incorrect action.
- Alternative valid action where applicable.
- Multiple rapid clicks.
- Pause and Resume.
- Hint.
- Show Me.
- Skip.
- Lesson completion.

### Check 5 – Visual verification
Capture and inspect live OpenGL 3.3 screenshots at:
- 1920x1080.
- 1366x768.

Inspect instructional text, card highlighting, controls, feedback, and layout clipping.

### Check 6 – Regression safety
Run:
- `verify_v0431_tutorial_recovery.gd`
- `verify_v043_player_experience.gd`
- Relevant gameplay and input regression suites.
- Localization parity checks.
- Any newly created tutorial-specific verification tests.

All relevant tests must pass without regressions.

## DELIVERABLES

Update the existing Phase 5 plan with this tutorial-polish workstream.

Produce:
- Updated tutorial implementation.
- Updated automated tests.
- Updated localization strings across all supported languages.
- Screenshots at both target resolutions.
- `LIALO_TUTORIAL_POLISH_REPORT.md`.

The report must include:
1. Root causes identified.
2. Files changed.
3. Reading-time and dismissal behavior before and after.
4. Step-by-step permitted-action definitions.
5. Tests executed and actual results.
6. Any remaining limitations.
7. Confirmation that normal gameplay remains unaffected.

## FINAL PRINCIPLE

Do not make the tutorial more complicated.

Make it calmer, clearer, and more reliable.

The player should never feel rushed while reading, and should never accidentally escape the lesson by performing an unrelated action.

Preserve what already works. Improve only what the real playtest has demonstrated needs improvement.
```

</details>

---

## ✅ Hotovo v `main` — `v0.4.3` Player Experience, Interactive Onboarding & Polish

- [x] **v0.4.0 Chronicles Expansion:** 25 lore fragmentů, 5 frakcí, 20 profilů postav, 10 vedlejších kontraktů (včetně Act VI bosse), 10 tavern eventů, MP módy (2v2, King of the Table, Co-op Raid), 28 achievementů, 10 jazyků.
- [x] **v0.4.1 Integrity Overhaul:** Opravy alternativních cílů, daní a úplatků, frakční perky, toasty, rozpis skóre, 3 konce Act VI, chování bossů, 3 fáze Raid bosse a optimalizace FPS.
- [x] **v0.4.2 World Identity:** 20 rozlišených zastávek kampaně, 17 pravidel střetnutí, 12 vedlejších kontraktů, 14 tavern eventů, paměť NPC, 8 bespoke 4vrstvých 2.5D portrétů, osvětlení/rekvizity ér a `ResourceStreamer`.
- [x] **v0.4.3 Interaktivní onboarding (`TutorialDirector` + `TutorialAcademyModal`):** 4 samostatné progresivní lekce (`TUT_1_FIRST_HAND`, `TUT_2_POWER_SPECIALS`, `TUT_3_COMBOS_SCORING`, `TUT_4_FIRST_DECK`) + cvičný souboj `PRACTICE_DUEL` s aktivní validací tahů, nápovědou, pauzou a progresivním odhalováním HUD.
- [x] **v0.4.3 Redesign Deck Builderu (`DeckBuilderPanel`):** Přehledné 3-sloupcové rozhraní (Dostupné karty + vyhledávání/filtry, Průvodce vybranou kartou bez žargonu, Aktuální balíček & Strategie bez falešného skóre síly), 3 začátečnické šablony a tlačítko **Vyzkoušet deck v cvičném duelu**.
- [x] **v0.4.3 Animace, Audio & Art čistka:** Jednotný `UiMotion` + přepínač **Reduced Motion**, audit 147 audio souborů + oprava `BUG-006` (obnovení hudby Ér 1–5) + odstranění slabých Nov-24 Suno stop, `ART_DIRECTION_MASTER.md` + vyčištění 7 prioritních vizuálních defektů, 3 087 klíčů v 10 jazycích (`verify_i18n.py` 0 chyb) a export `build/windows/v0.4.3/LIALO.exe`.

---

## 📦 Přesunuto do budoucího updatu — větev `future-update` / `v0.5.0`

Všechny kamarádovy dřívější změny z původního `origin/main` (`5c53667` / `ee40882`) zůstávají čistě uchované na samostatné větvi **`future-update`** pro další vývojovou vlnu, aby byl `main` čistě náš ověřený `v0.4.3` build:

- [ ] **Integrace větve `future-update` (`ee40882` / `5c53667`):** Sloučit a doladit MP Triple/Mega Draft (`MpDraftEngine`, `MpDraftModal`), 4 pasivní schopnosti postav, Ranked žebříček & sdílené Floriny, `MpSteamBridge` + ostré napojení GodotSteam GDExtension / Steam AppID.
- [ ] **Skutečný externí playtest (`NEW_PLAYER_TESTING_GUIDE.md`):** Projít hru s čistým profilem reálnými novými hráči (zapsat nálezy podle 10 otázek v průvodci).
- [ ] **v0.5.0 Plný grafický & hudební overhaul (`release/v0.5.0-visual-renaissance`):**
  - [x] **Phase 0 — Complete Production Audit & Asset Register (`VERIFIED`):** `tools/v050_asset_audit.py`, `V050_ASSET_REGISTER.md`, `V050_MASTER_PRODUCTION_PLAN.md`, `V050_PRODUCTION_TRACKER.md`.
  - [x] **Phases 1–4 — Art Vertical Slice & Asset Production (`READY FOR REVIEW`):** 12-asset Gold Standard Vertical Slice (`Phase 1`), 29 `2.5D` Rigs polish (`Phase 2`), 5 Eras + Act VI environments + 3D Globe & 50 vignettes (`Phase 3`), `SPEC_*` + `H/K` karty & woodcut relikvie/shop ikony (`Phase 4`).
  - [x] **Official Phase 5 — Animation, Idle Personality & Card Combat Feel (`READY FOR REVIEW` — [`V050_IMPLEMENTATION_REPORT.md`](V050_IMPLEMENTATION_REPORT.md)):** Modulární `CharacterMotionProfiles` pro všech 29 postav (6 archetypů: `spectral_sage`, `scholar_mystic`, `imperial_sovereign`, `martial_vanguard`, `corsair_trickster`, `syndicate_fixer`), oprava planární registrace 2.5D vrstev (`PropLayer25D`/`HeadLayer25D`), reakce `idle`/`thinking`/`attack`/`hit`/`victory`/`defeat`, sjednocený `UiMotion` timing & 3D card staging/hop feedback a 100% **Reduced Motion** parita napříč Lobby, Kampaní (`RegionalMap25D`), `CameraRecoilSpring`, `CinematicDirector` a `BattleTable3D` (`61/61` `verify_v050_phase5_motion.gd` + OpenGL QA; čeká na lidský playtest a uzamčení artu z Fází 1–4 pro `v0.5.0-alpha` gate).
  - [ ] **Phases 6–10 — VFX/Comics, 4 BGM Stems (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`), Full QA, Windows Export & RC (`NOT STARTED`).**

---

## 🚀 Archivní plán `v0.3.0 Closed Beta` (hotovo)

- [x] **GitHub Repository Refresh (Příprava):** Smazání zastaralých médií (`alpha_showcase/`, `LIALO_Alpha_Review_Pack.pdf`), archivace 11 historických dokumentů do `docs/archive/`, přidání čistých screenshotů do `docs/media/` a kompletní přepis `README.md`.
- [x] **Den 1 — Značka & Save Migrace:** Sjednocení `Fujara` → `Fujira Studios` (`project.godot`), `SaveStore.migrate_legacy_user_dir()`, `--dev` gating pro DEV tlačítka, oprava `Rádce Theodorit → Theodorik`, úklid `tools/`.
- [x] **Den 2 — Ekonomika & 20 Unikátních Bossů:** Single-Source-of-Truth čísla (`lialo_catalog.gd` → `scoring_engine.gd` + karty + Press Kit), oprava `SPEC_MIDAS`, `TRELIC_GOLD_SCALES`, `REL_ERA_LEDGER` a `CARD_CLASSES`, 5 nových boss modifikátorů + **250-run balance simulátor (`sim_balance_telemetry.gd`)**.
- [x] **Den 3 — Bitevní HUD, Onboarding & Ovládání:** 2-vrstvý HUD + mutex overlayů, čitelné siluety tříd karet, progresivní odhalování v 1. éře, mini-průvodce „Jak hrát Prší“, First-Launch Quick Setup, `InputMap` remapping UI + **Bez limitu tahu (`0 s`)**.
- [x] **Den 4 — `LialoI18n` & Font Fallbacks:** Centrální JSON i18n engine, 10-jazykový přepínač, SIL OFL serif font fallbacky pro azbuku & CJK a extrakce ~1 580+ stringů (`cs` + `en` 100 %).
- [x] **Den 5 — 8 dalších světových jazyků & Komiksy:** Překlady `zh_CN`, `es`, `de`, `fr`, `pt_BR`, `ru`, `ja`, `ko` (bez ukrajinštiny), overflow QA (`de`/`ru`/CJK) a vycentrování 1. panelu komiksů.
- [x] **Den 6 — LAN/VPN Multiplayer, 3D Mapy & Audio:** Poctivé označení **LAN / Soukromý stůl (s přáteli) + Trénink proti botům** bez `QUICK PLAY`/`Offline`, zabydlená 4P MP aréna, doladění Pirátského moře & 3D Světové mapy + 3 MP3 review vzorky.
- [x] **Den 7 — GPU FPS Benchmark, Press Kit v2 & Release `v0.3.0-beta`:** Reálný OpenGL 3.3 GPU benchmark (`1920×1080` Avg + 1%/5% Low FPS), opravený Press Kit (`parse_seals()`, sim data, audio), 18+ testů PASS, bezztrátový `LIALO.exe` (`~478 MB`) + tag `v0.3.0-beta`.

---

## 👤 Úkol pro Kámoše — Manuální QA všech 20 Power Karet & animací

> **Zadání:** Ručně si v souboji i přes Dev Tool `[F9]` (`--dev`) postupně spusť a ohodnoť **všech 20 Power Karet** (15 základních + 5 Mýtických Érových). Sleduj: (1) kvalitu a detail 3D objektu z blízka, (2) tempo & kameru bez záseků, (3) návrat kamery do ruky a souhru se skóre, (4) hlasitost a timing SFX/hudby, (5) jestli neproběhne žádný zbytečný blesk/duplicitní efekt. Ke každé napiš krátký verdikt (`OK` nebo co doladit):

- [ ] **1. `SPEC_VAMPIRE`** *(Upíří pijavice / Vampire Leech)* — temná krčma, 3D Krvavý kalich, sání bodů `-15 / +15`: `___`
- [ ] **2. `SPEC_STORM`** *(Úder blesku / Thunder Strike)* — 3D Bouřkové kopí, blesky a dopad na soupeře: `___`
- [ ] **3. `SPEC_MIRROR`** *(Zrcadlo ozvěn / Twin Mirror)* — barokní oválné zrcadlo (`SHADER_ANTIQUE_MIRROR`), střepy bez levné plochy: `___`
- [ ] **4. `SPEC_ALCHEMIST`** *(Alchymista / Gold Transmuter)* — alchymistický kelímek, smaragdový vír, transmutace: `___`
- [ ] **5. `SPEC_PHOENIX`** *(Fénix z popela / Ash Phoenix)* — 3D Fénix bez 2D křídel, plameny a závěrečný odlet: `___`
- [ ] **6. `SPEC_MIDAS`** *(Midasův dotek / Midas Touch)* — 3D zlatá rukavice + dočasné pozlacení soupeře: `___`
- [ ] **7. `SPEC_CHRONOS`** *(Přesýpací hodiny / Chronos Glass)* — 3D Astroláb, zastavení času, čistý návrat: `___`
- [ ] **8. `SPEC_ORACLE`** *(Oko věštce / Seer's Eye)* — 3D Věštecké oko, souhvězdí, světelný kužel: `___`
- [ ] **9. `SPEC_JESTER`** *(Krčmový šašek / Tavern Jester)* — rozdělená benátská maska s brokátovou čepicí, karty, chaos: `___`
- [ ] **10. `SPEC_HEX`** *(Kletba stínu / Shadow Hex)* — okovaný grimoár s řetězy, zámkem, lebkou a pergamenem: `___`
- [ ] **11. `SPEC_MAGNET`** *(Runový magnet / Rune Magnet)* — kardanový magnetovec s cívkami & elektrickými výboji: `___`
- [ ] **12. `SPEC_SHIELD`** *(Železná bašta / Iron Bastion)* — zakřivené gotické pavézy se nýty + stojící štít u hráče: `___`
- [ ] **13. `SPEC_GAMBLER`** *(Cinknuté kostky / Loaded Dice)* — 3D kostky + MultiMesh déšť kostek + zlatá kostka na stole: `___`
- [ ] **14. `SPEC_PLAGUE`** *(Mrazivá zhouba / Frost Blight)* — Hitsugaya ledová křídla, krystaly + námraza soupeře: `___`
- [ ] **15. `SPEC_CROWN`** *(Královský glejt / Royal Decree)* — 3D koruna, prapory, pečetní vosk a královský verdikt: `___`
- [ ] **16. `SPEC_ERA_RA`** *(Sluneční oko Ra / Solar Eye of Ra)* — Mýtická éra Antika, solární výboj & vyléčení `+1 HP`: `___`
- [ ] **17. `SPEC_ERA_AQUILA`** *(Zlatý orel legie / Legion's Golden Aquila)* — Mýtická éra Řím, legionářský štít + násobič: `___`
- [ ] **18. `SPEC_ERA_GOLEM`** *(Pražský Golem / Clay Golem of Prague)* — Mýtická éra Středověk, úder a omráčení soupeře: `___`
- [ ] **19. `SPEC_ERA_KRAKEN`** *(Hlubinný Kraken / Abyssal Kraken)* — Mýtická éra Piráti, bouřlivý vír `+4` lízání: `___`
- [ ] **20. `SPEC_ERA_TOMMY`** *(Převrat Syndikátu / Syndicate Overdrive)* — Mýtická éra Prohibice, salva + ohnivá baňka + tah navíc: `___`

---

## 🎨 Zbývající volitelná AI grafika (`image-generator`)
- [x] Hotovo všech 5 městských komiksů (`COMIC_CITY_ALEXANDRIA`, `COMIC_CITY_LONDINIUM`, `COMIC_CITY_VENICE`, `COMIC_CITY_HMS_PEARL`, `COMIC_CITY_ALCATRAZ`) + obě 4vrstvé 2.5D loutky (`objavy_norrington`, `prohibicia_warden`).

---

## 📱 Sociální sítě (TikTok & Instagram — Human-Edited Pipeline)
> **Master Strategie:** [docs/SOCIAL_MEDIA_CONTENT_PLAN.md](docs/SOCIAL_MEDIA_CONTENT_PLAN.md) | **Audio Prompty:** [docs/SFX_GENERATION_LIST.md](docs/SFX_GENERATION_LIST.md)

- [ ] **1. Odsouhlasení stylu Pilotní dávky #1:** Potvrdit jazyk videí (`EN` vs. `CZ + EN` verze), typ komentáře/titulků (SFX + rytmické titulky vs. hlas) a přesné koncové CTA (`Steam Wishlist` / `Discord` / název hry).
- [x] **2. Lokální Capture + FFmpeg Human-Edited Pipeline (`tools/capture_social_clips.gd`, `tools/build_social_videos.py`):** Vytvořena automatická záznamová cesta (`9:16` i `16:9`) + dávkový Python/FFmpeg export do MP4 (`libx264`) a GIF.
- [ ] **3. Pilotní dávka #1 (5× `9:16` Video + 2× `4:5` Karusel):** Vygenerovat finální `.mp4` a karuselové PNG balíky připravené pro ruční publikaci na TikTok a Instagram.

