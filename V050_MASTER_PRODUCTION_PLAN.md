# LIALO v0.5.0 Visual Renaissance — Autonomous Master Production Plan

**Branch:** `release/v0.5.0-visual-renaissance` (from `integration/v050-friend-updates` @ `3204a25`)  
**Engine & Target:** Godot `4.7.2.stable`, `GL Compatibility` (`OpenGL 3.3`), `1366×768` base viewport (`canvas_items`, `expand`), Windows x64 Desktop  
**Authoritative Inputs:** [`TO-DO-LIST.md`](TO-DO-LIST.md), [`ART_DIRECTION_MASTER.md`](ART_DIRECTION_MASTER.md), [`SOUNDTRACK_AUDIT.md`](SOUNDTRACK_AUDIT.md), [`V050_ASSET_REGISTER.md`](V050_ASSET_REGISTER.md)

---

## 1. Milestone Architecture & Dependency Graph

`v0.5.0` ships in three internal quality gates (**`v0.5.0-alpha`** -> **`v0.5.0-beta`** -> **`v0.5.0` RC**):

```mermaid
flowchart LR
  P0["Phase 0: Audit & Plan (VERIFIED)"] --> P1["Phase 1: 12-Asset Gold Standard Vertical Slice"]
  P1 --> P2["Phase 2: Character Renaissance (29 Rigs)"]
  P1 --> P3["Phase 3: Era Environments & Act VI Worlds"]
  P1 --> P4["Phase 4: Cards, Relics & UI Renaissance"]
  P2 --> P5["Phase 5: Animation, Idle & Impact Personality"]
  P3 --> P6["Phase 6: VFX, Shaders & Comic Cutscenes"]
  P4 --> P6
  P5 --> AGate["GATE: v0.5.0-alpha Asset Lock"]
  P6 --> AGate
  P0 --> P7["Phase 7: 4 Bespoke BGMs & Audio Polish"]
  P7 --> BGate["GATE: v0.5.0-beta Visual + Audio Feature Complete"]
  AGate --> P8["Phase 8: Multi-Resolution Visual QA & Playtest"]
  P7 --> P8
  P8 --> P9["Phase 9: RAM / Load-Time Optimization & Export"]
  P9 --> P10["Phase 10: Release RC, Changelog & Regression Lock"]
```

### Parallel Execution Streams
- **Stream A (Characters & Narrative Presentation):** Phase 2 (`29` 2.5D cutouts, `8` `exp_*` rebuilds, `6` P1 polishes) -> Phase 5 (per-archetype reactions/blinks) -> Phase 6 (`story/` comic uniformity).
- **Stream B (Worlds, Cards & UI):** Phase 3 (5 eras + Act VI lighting/backdrops + unused `lobby/menu_bg` archive) -> Phase 4 (21 `SPEC_*` cards + suit `H/K` variety + 27 Blender relic/shop repaints + `LialoTheme` unification).
- **Stream C (Audio & Engine Optimization — Parallelizable after Phase 1 lock):** Phase 7 (4 missing tracks + LUFS/loop check) -> Phase 9 (`ResourceStreamer` RAM audit + orphan cleanup + Windows Desktop export).

---

## 2. Preservation & Technical Guardrails (Non-Negotiable)

All `v0.5.0` commits MUST preserve intact:
1. **Combat & Rules:** Core *Prší* Combo-Slam rules (`ScoringEngine`, `BattleRulesEngine`), all **17** `EncounterRulesEngine` modifiers, `EncounterIntegrityResolver` objectives.
2. **Campaign & Lore:** 5 eras, 20 `CampaignStopProfiles` stops, 12 side contracts, 14 tavern events (`CampaignExpansionData`), 5 Factions, `CharacterRelationshipSystem`, Act VI & 3 narrative endings (`docs/LORE_BIBLE.md`).
3. **Multiplayer & Onboarding:** Host-authoritative ENet validation (`MpAuthority`, `MpTransport`), 4 MP modes (FFA, 2v2 Tavern Pact, King of the Table, Co-op Seal Raid), 4 Tutorial Academy lessons + Practice Duel.
4. **Persistence, i18n, Engine & Legacy Builds:** `SaveStore` (`SAVE_SCHEMA_VERSION = 3`) tested strictly under isolated `LIALO_TEST_PROFILE_DIR`; **10 locales** (`3,247` keys, `0` errors); `GL Compatibility` OpenGL 3.3 target; all prior `build/windows/v0.4.*` EXEs untouched.
5. **Anti-AI Authenticity:** Every new or repaired asset MUST pass checkerboard + contact-sheet + live OpenGL inspection before commit (zero pseudo-text, zero desk-wing horizontal bars, zero rectangular cover patches, zero neon-cyan/purple gradients).

---

## 3. Phased Execution Plan & Acceptance Gates

### Phase 0 — Complete Production Audit & Autonomous Planning (**VERIFIED**)
- **Deliverables:** `tools/v050_asset_audit.py`, 5 visual contact sheets, `V050_ASSET_REGISTER.md`, `V050_MASTER_PRODUCTION_PLAN.md`, `V050_PRODUCTION_TRACKER.md`.
- **Gate:** `v050_asset_audit.py` exits 0; all 5 sheets inspected; `validate_ai_studio.py --require-report` and `verify_i18n.py --require-all-10` pass with 0 errors.

### Phase 1 — Visual Gold Standard Vertical Slice (`V050_VISUAL_GOLD_STANDARD.md`)
- **Scope (No Mass Generation Before Approval):** Produce/calibrate **12 reference assets** covering all pipelines and inspect both in checkerboard contact sheet and live OpenGL Godot `1366×768` & `1920×1080`:
  - **4 Characters:** 1 gold-standard benchmark calibration (`theodoric`), 1 `exp_*` full woodcut rebuild proving desk-free anatomy (`exp_unnamed_scribe` or `exp_zdislava`), 1 core red-dot/cloak fix (`rim_caesar`), 1 bottom-span taper fix (`antika_amenhotep`).
  - **2 Environments:** 1 active Era III Tavern/Battle look-dev reference + 1 normalized map calibration (`region_antika` matched to `region_stredovek`).
  - **2 Cards:** 1 unified Power Card template (`SPEC_ORACLE` corner repair + standardized top numeral/pip + `SPEC_ERA_RA` vignette proof) + 1 differentiated suit court card proof (`ZALUD_K` or `GULA_H`).
  - **2 UI/Relic Elements:** 1 repainted engraved brass/woodcut relic replacing Blender clay (`REL_PRISM_ORB` or `shop/mirror.png`) + 1 calibrated title/panel specimen (`title_lialo.png` woodcut gold polish).
  - **1 Lobby Reference:** Verified `ui/lobby_tavern_handdrawn.png` framing & safe margins (and archive abandoned neon `lobby/menu_bg.png` + `lobby/title_downpour.png`).
  - **1 Story Comic Panel:** Reference woodcut gutter/caption presentation check from `COMIC_PROLOGUE_INTRO`.
- **Gate:** Contact sheet + OpenGL `1366×768` & `1920×1080` visual sign-off recorded in `V050_VISUAL_GOLD_STANDARD.md`.

### Phase 2 — Character Renaissance (29 Rigs + Lore Accuracy)
- **Scope:**
  - Rebuild all 8 `exp_*` (`exp_barnabas`, `exp_barnacle_bob`, `exp_ptolemos`, `exp_tommy_twohats`, `exp_unnamed_scribe`, `exp_vaelen`, `exp_vexillus`, `exp_zdislava`) in unified `768×1024 RGBA` etched cross-hatching with desk-free lower torsos cleanly masked for the 3D battle table (`L1_torso`, `L2_head`, `L3_prop`, `glow`).
  - Execute P1 fixes: remove bright red finger/ring LEDs on `rim_caesar` & `rim_cassius`; taper lower garment spans (`<=500px`) on `antika_amenhotep`, `antika_hypatia`, `stredovek_karel`; tone back overly bright emissive dots on `objavy_bartholomew` & `antika_ramesses`.
  - Archive/prune unused duplicate `assets/characters/25d/*_glow.png` (23 redundant files) and keep `25d/*_body.png` synced cleanly or consolidated.
- **Verification:** `v050_asset_audit.py` reports 0 wing flags & 29 complete `25d_multi` rigs; `verify_power_25d_p2b.gd` passes; OpenGL battle duel captures confirm clean table seating & rim lighting across all 5 eras.

### Phase 3 — Environment & World Renaissance (5 Eras + Act VI + MP Hall)
- **Scope:** Differentiate lighting warmth, table props, backdrop shaders, and atmospheric grading across Egypt (`Antika`), Rome (`Řím`), Bohemia (`Čechy`), Age of Exploration (`Zámořské objevy`), Prohibition 1929 (`Chicago`), and Act VI (`The Eternal Night`) while protecting foreground card & HUD contrast (`>= 4.5:1` legibility). Normalize `region_antika.png` parchment warmth and verify `mp_arena_bg.png` & Peddler stall contrast.
- **Verification:** OpenGL `1366×768` & `1920×1080` screenshots for Lobby, World Map, all 5 Regional Maps, 5 Era battle tables, Act VI, and MP Arena + `verify_story_cutscenes.gd`.

### Phase 4 — Card & Graphical Interface Renaissance
- **Scope:**
  - Power Cards: Fix duplicate `"X"` Roman numerals on all 5 `SPEC_ERA_*` cards, convert `SPEC_ERA_RA` / `SPEC_ERA_GOLEM` from boxed backgrounds to open parchment vignettes, remove `SPEC_ORACLE` corner patch, unify corner suit pips across all 21 `SPEC_*` PNGs.
  - Standard Suit Cards: Differentiate `H` (`Horník`) and `K` (`Král`) illustrations across all 4 suits (`CERVEN`, `GULA`, `ZELEN`, `ZALUD`) while keeping suit glyph & pip clarity instantaneous.
  - Relics & Shop Icons: Repaint ~27 Blender clay/plastic `REL_*`, `TRELIC_*`, and `shop/*` icons into cohesive engraved brass/woodcut ink (`512×512` / `256×256` RGBA).
  - UI Cohesion: Polish `lobby/title_lialo.png`, reconcile unused `ui/blender/ui_*_3d.png`, enforce uniform 2px gold borders & walnut surfaces across Deck Forge, Chronicle Codex, Shop, Pause, and MP Room.
- **Verification:** `v050_asset_audit.py` contact sheets (`02`, `03`, `05`), `verify_power_25d_p2b.gd`, `verify_deck_builder.gd`, and multi-res HUD layout captures.

### Official Phase 5 — Animation, Idle Personality & Card Combat Feel (`v0.5.0-alpha` Milestone)
> **Naming Note:** This is the sole active **Official `v0.5.0` Phase 5** (Tasks 0–5). The earlier friend-update & tutorial integration work (`integration/v050-friend-updates` @ `3204a25`, documented in `PHASE_5_IMPLEMENTATION_REPORT.md`) is closed **Historical Pre-Phase 5 (Legacy Phase 5a/5b)** and is not an active `v0.5.0` Phase 5 workstream.
- **Scope:** Upgrade `character_rig_3d.gd` (`animate_character_rig`) & `battle_table_3d.gd` with differentiated per-archetype idle/thinking/hit/victory/nervous motion profiles, crisp `UiMotion` (`ui_motion.gd`) card draw/play/slap feedback, scene-local `CombatPresentationDirector` / `CharacterPresenter` orchestration, and zero gameplay delay regression (`Reduced Motion` respected strictly).
- **Gate (`v0.5.0-alpha`):** Phases 1–4 art locked; 14+ automated headless suites green; interactive UI checks and foreground human playtest pass.

### Phase 6 — VFX, Shaders, Candlelight & Story Comic Polish
- **Scope:** Recalibrate 40 `vfx/` sprites & battle ink-splatter/ember shaders for woodcut cohesion; audit `story/` (`342` panels across `27` `COMIC_*` folders) to fix the 8 off-ratio panels (`896×1200` / `768×1024` -> uniform framing/gutter parity) and inspect cutscenes sequentially (`verify_story_comics.gd`, `verify_story_cutscenes.gd`).

### Phase 7 — Audio, Music & Soundscapes (`v0.5.0-beta` Milestone)
- **Scope:** Produce the **4 missing bespoke `v0.5.0` tracks** (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`) at EBU R128 `-16 LUFS` (`<= -1.5 dBTP`, seamless loops), wire triggers cleanly through `GameAudio` (`MUSIC` + `duck_bgm`), and safely deduplicate the 36 SHA-256 SFX groups without breaking `verify_power_25d_p2b.gd` asset checks.
- **Verification:** `verify_audio_mix.gd` + new Phase 7 music trigger assertions + loop-point/clipping audit.

### Phase 8 — Automated Verification, GPU Visual QA & Human Playtest
- **Scope:** Full regression pass across all `tools/verify_*.gd` suites, `verify_i18n.py --require-all-10`, isolated profile save migration checks (`v0.4.3.1` -> `v0.5.0`), localhost ENet MP + passive checks, multi-res (`1366×768`, `1920×1080`, `2560×1080`) GPU screenshot sweeps, and structured foreground human playtest checklist covering Tutorial -> Era I -> Era III -> Act VI -> MP.

### Phase 9 — Performance, Memory Optimization & Packaging
- **Scope:** Profile startup & battle texture RAM (`ResourceStreamer`), compress oversized PNG/story assets where lossless quality holds (`596.84 MB` asset footprint target reduction >= 15–20% while keeping crisp 1080p clarity), remove verified orphan files (`lobby/menu_bg.png`, `title_downpour.png`, `25d/*_glow.png`, confirmed unused `.glb`/`.png` clutter), update `export_presets.cfg` version to `0.5.0`, export isolated `build/windows/v0.5.0/LIALO.exe`, and run 10s Windows OpenGL smoke test (`build/windows/v0.4.*` untouched).

### Phase 10 — Release Candidate, Documentation & Final Lock
- **Scope:** Write `V050_IMPLEMENTATION_REPORT.md`, update `CHANGELOG.md`, `PROJECT_CONTEXT.md`, `DECISION_LOG.md`, finalize `V050_PRODUCTION_TRACKER.md` (`VERIFIED`), verify `validate_ai_studio.py --require-report`, and push release tag cleanly.

---

## 4. Risks & Mitigations

| Risk | Likelihood | Impact | Mitigation |
| :--- | :---: | :---: | :--- |
| Image-gen AI introduces subtle pseudo-text, glowing neon rims, or cut-off bottom desks | High | High | Mandatory Phase 1 12-asset Vertical Slice + `v050_asset_audit.py` checkerboard sheets before any batch generation |
| Pruning unreferenced assets deletes dynamically formatted path (`res://assets/.../%s`) | Medium | High | Dual check: code prefix scan + running full `verify_*.gd` regression suite after archiving to staging first |
| Texture/comic size increase inflates Windows `.pck` RAM footprint above safe target | Medium | Medium | Lazy streaming in `ResourceStreamer` + post-Phase 6 resolution/quantization audit (`Phase 9`) |
| UI/battle art change accidentally overlaps HUD badges or breaks `1366×768` fit | Medium | Medium | Automated & visual OpenGL capture suite at `1366×768` + `1920×1080` at every phase gate |

---

## 5. Master Verification Matrix

Every milestone completion check must pass under isolated `LIALO_TEST_PROFILE_DIR` with `NotificationTimeoutSeconds <= 120`:
- Asset audit: `python tools/v050_asset_audit.py --json <tmp.json> --contact-sheets <tmp_dir/>`
- i18n integrity: `python tools/verify_i18n.py --require-all-10`
- AI Studio integrity: `python tools/validate_ai_studio.py --require-report`
- Headless Godot regression suites: `verify_alpha_readiness.gd`, `verify_battle_rules.gd`, `verify_gameplay_v2.gd`, `verify_power_25d_p2b.gd`, `verify_campaign_expansion.gd`, `verify_story_comics.gd`, `verify_story_cutscenes.gd`, `verify_tutorial_v0431.gd`, `verify_phase5a_fr002_fr003.gd`, `verify_v041_mp_integrity.gd`, `verify_audio_mix.gd`, `verify_deck_builder.gd`, `verify_codex_overlay.gd`, `verify_ux_polish.gd`.
- Live OpenGL GPU captures (`1366×768`, `1920×1080`) inspected via `read_file` before milestone closeout.
