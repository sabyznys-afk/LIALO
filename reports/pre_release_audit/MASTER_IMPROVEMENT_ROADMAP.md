# Phase J — Master Improvement Roadmap (`LIALO`)

**Owner-Reviewable Backlog:** Approve individual Task IDs (`W1-*` .. `W6-*`) before implementation.  
**Priority Scale:** `P0` (blocks publication / harms gameplay) • `P1` (needed before Early Access) • `P2` (valuable polish) • `P3` (optional future).

---

## Wave 1 — Performance & Stability

| ID | Pri | Description & Reason | Evidence | Expected Improvement | Est. Hours | Dependencies | Risk | Acceptance Criteria | Affected Files / Assets |
| :--- | :---: | :--- | :--- | :--- | :---: | :--- | :---: | :--- | :--- |
| **W1-01** | **P0** | Prewarm `power_card_vfx_showcase.gd` shaders/materials and pool VFX nodes to eliminate mid-combat Power Card freezes. | `Battle_PowerVFX_Storm` measured `1,207.5 ms` cold / `175.2 ms` warm. | VFX spawn drops from `175–1207 ms` to `< 4 ms`. | 10–14h | None | Medium | `profile_gpu_audit.gd` shows `Battle_PowerVFX_Storm` total `< 20 ms` cold & warm; `verify_power_25d_p2b` passes. | `scripts/battle/power_card_vfx_showcase.gd`, `scripts/battle_table_3d.gd` |
| **W1-02** | **P0** | Batch `WorldMap3D` mountains (`68`) and trees (`150+`) into `MultiMeshInstance3D` and disable distant perimeter shadows. | `WorldMap3D` measured `5,933–6,390` draw calls (`6,561` objects). | Draw calls drop `6,390 -> < 400`. | 6–8h | None | Low-Med | `WorldMap3D` draw calls `< 450` at `1080p`; visual capture matches baseline. | `scripts/downpour_root.gd` |
| **W1-03** | **P0** | Defer heavy `WorldMap3D` and `BattleTable3D` 3D construction out of synchronous `main.tscn` `_ready()`. | Cold boot `MainLobby` measured `27,252.2 ms`; cold battle `9,314 ms`. | Cold boot `< 5,000 ms`; lower idle RAM. | 8–12h | W1-01, W1-02 | Medium | Cold boot to Lobby `< 5s` on isolated profile; no transition crashes. | `scripts/downpour_root.gd`, `scenes/main.tscn` |
| **W1-04** | **P1** | Batch static tavern architecture in `tavern_scene_builder.gd` and cap shadow-casting `OmniLight3D`s (`<= 2`). | `Battle_Idle` / `MP_Arena_4P` emit `2,632–2,674` draw calls (`6,763` nodes). | Battle/MP draw calls `< 800`. | 8–10h | None | Medium | Battle/MP draw calls `< 900` with candlelit visual parity in 1080p capture. | `scripts/battle/tavern_scene_builder.gd`, `scripts/battle_table_3d.gd` |
| **W1-05** | **P1** | Reuse `PeddlerShop` 3D stall & shared cached textures instead of rebuilding per open. | `PeddlerShop_1366x768` load `1,702.9 ms`, spike `38.65 ms`, VRAM `852.9 MB`. | Shop open `< 150 ms`, `-100 MB` peak VRAM. | 4–6h | None | Low | Shop open load `< 200 ms`; max frame `<= 16.67 ms`. | `scripts/ui/peddler_stall_3d.gd`, `scripts/downpour_root.gd` |
| **W1-06** | **P2** | Pool `12–16` reusable 3D hand card nodes in `_rebuild_all_3d_hands()` instead of `queue_free()` + `.new()`. | Structural rebuild measured `17.07 ms` (`768p`). | Structural rebuild `< 5 ms`. | 6–8h | None | Medium | Structural hand rebuild total `< 8 ms`; `verify_v050_phase5_motion` passes. | `scripts/battle_table_3d.gd` |

---

## Wave 2 — Human Art Integration

| ID | Pri | Description & Reason | Evidence | Expected Improvement | Est. Hours | Dependencies | Risk | Acceptance Criteria | Affected Files / Assets |
| :--- | :---: | :--- | :--- | :--- | :---: | :--- | :---: | :--- | :--- |
| **W2-01** | **P1** | Set up `assets_raw_human/`, `assets_master_editable/`, and deterministic cleanup/slicing script per `HUMAN_TO_GAME_ASSET_PIPELINE.md`. | Artist onboarding starting now; must protect raw drawings. | Repeatable zero-AI-hallucination ingest. | 3–4h | Owner + Artist kickoff | Low | 1 test drawing converted cleanly to `768×1024 RGBA` and verified in OpenGL. | `tools/human_art_ingest.py` *(new)*, `assets_raw_human/` |

---

## Wave 3 — Character & Visual Identity

| ID | Pri | Description & Reason | Evidence | Expected Improvement | Est. Hours | Dependencies | Risk | Acceptance Criteria | Affected Files / Assets |
| :--- | :---: | :--- | :--- | :--- | :---: | :--- | :---: | :--- | :--- |
| **W3-01** | **P1** | Human artist full redraw of 3 highest-AI-feel rigs (`exp_zdislava`, `exp_tommy_twohats`, `exp_vexillus`) without bottom desk slabs. | `CHARACTER_ART_AUDIT.md` & `characters_expansion_ingame_before_after.jpg`. | Flagship authentic character silhouettes. | 16–24h artist + 3h tech | W2-01 | Low | Zero desk cutoffs, `#120D08` ink parity, OpenGL 768p/1080p capture approved. | `assets/characters/25d_multi/exp_{zdislava,tommy_twohats,vexillus}/` |
| **W3-02** | **P1** | Structural rework / paint-over on remaining 5 `exp_*` rigs (`exp_ptolemos`, `exp_vaelen`, `exp_barnabas`, `exp_barnacle_bob`, `exp_unnamed_scribe` scroll text). | `CHARACTER_ART_AUDIT.md` (`exp_unnamed_scribe` scroll scribble). | Cohesive 29/29 character roster. | 12–18h artist + 3h tech | W2-01 | Low | Clean scroll hatching; no `y>880` desk bars; harmonized tone. | `assets/characters/25d_multi/exp_{ptolemos,vaelen,barnabas,barnacle_bob,unnamed_scribe}/` |
| **W3-03** | **P1** | Repaint ~25–27 glossy Blender clay `REL_*`, `TRELIC_*`, and `shop/*` icons into engraved woodcut brass. | `V050_ASSET_REGISTER.md` + `VISUAL_RENAISSANCE_GAP_ANALYSIS.md`. | Eliminates clay-vs-woodcut UI clash. | 10–14h | W2-01 | Low | Contact sheet shows unified brass/ink style across all 49 icons. | `assets/relics/`, `assets/shop/` |
| **W3-04** | **P2** | Minor cleanup: mute `objavy_bartholomew` cyan compass glow, taper `amenhotep`/`hypatia` lower robes, differentiate `H`/`K` suit poses. | `CHARACTER_ART_AUDIT.md`, `V050_ASSET_REGISTER.md`. | Higher suit & boss polish. | 8–12h | None | Low | OpenGL inspection passes with zero visual regressions. | `assets/characters/25d_multi/`, `assets/cards/` |

---

## Wave 4 — Campaign Maps & Environment

| ID | Pri | Description & Reason | Evidence | Expected Improvement | Est. Hours | Dependencies | Risk | Acceptance Criteria | Affected Files / Assets |
| :--- | :---: | :--- | :--- | :--- | :---: | :--- | :---: | :--- | :--- |
| **W4-01** | **P1** | Redesign/paint-over `region_stredovek.png` (Grade C) with rich medieval cartography, trade routes, compass, and cohesive Bohemian/European landmarks. | Direct visual inspection (`CAMPAIGN_MAP_QUALITY_AUDIT.md`). | Raises weakest map from Grade C to A-. | 8–12h artist + 2h tech | W2-01 | Low | Map pins align cleanly in `RegionalMap25D` at 768p/1080p. | `assets/maps/region_stredovek.png`, `scripts/ui/regional_map_25d.gd` |
| **W4-02** | **P1** | Rework `region_rim.png` (Grade C+): remove anachronistic Hagia Sophia minarets, unify landmark scale, enrich Gaul/Hispania. | Direct visual inspection (`region_rim.png`). | Historical accuracy & visual parity. | 5–6h | W2-01 | Low | Zero Ottoman/anachronistic landmarks; cohesive scale. | `assets/maps/region_rim.png` |
| **W4-03** | **P1** | Polish `region_antika.png` (Grade B) left desert hatching/cartouche and add subtle city stamps to `region_prohibicia.png` (B+). | Direct visual inspection (`region_antika.png`, `region_prohibicia.png`). | Eliminates empty 40% desert void. | 4–6h | None | Low | Balanced parchment density across all 5 maps. | `assets/maps/region_antika.png`, `assets/maps/region_prohibicia.png` |

---

## Wave 5 — Comics & Narrative

| ID | Pri | Description & Reason | Evidence | Expected Improvement | Est. Hours | Dependencies | Risk | Acceptance Criteria | Affected Files / Assets |
| :--- | :---: | :--- | :--- | :--- | :---: | :--- | :---: | :--- | :--- |
| **W5-01** | **P1** | Lift moonlight/lantern rim on ~6–8 darkest night `L0_bg`/`L1_mid` comic panels & fix `exp_unnamed_scribe` comic cut-out scroll. | Visual inspection of `comic_prologue_intro_before_after.jpg` & `comic_era1_intro_before_after.jpg`. | Shadow detail readable at 768p. | 4–6h | None | Low | Dark night panels show clear silhouette separation at 768p. | `assets/story/comics/` |
| **W5-02** | **P2** | Style `ComicCutscenePlayer` top header buttons as manuscript folio tabs; update `verify_alpha_readiness.gd` & archive `53` unused `L2_fx` files. | Visual inspection + `LIALO_COMIC_VISUAL_OVERHAUL_REPORT.md`. | Full book-page aesthetic & cleaner build. | 3–4h | None | Low | `verify_story_comics.gd`, `verify_alpha_readiness.gd`, `verify_i18n_ui.gd` pass. | `scripts/ui/comic_cutscene_player.gd`, `tools/verify_alpha_readiness.gd` |

---

## Wave 6 — Release Candidate & Steam Prep

| ID | Pri | Description & Reason | Evidence | Expected Improvement | Est. Hours | Dependencies | Risk | Acceptance Criteria | Affected Files / Assets |
| :--- | :---: | :--- | :--- | :--- | :---: | :--- | :---: | :--- | :--- |
| **W6-01** | **P0** | Execute full foreground human playtest (`V050_PLAYTEST_CHECKLIST.md`) including Prologue, Lesson 1–4, 5 Eras, Shop, Deck Builder, MP. | Marked pending across `V050_PRODUCTION_TRACKER.md`. | Real player feel sign-off. | 3–4h owner | Wave 1 | Low | Zero P0/P1 playtest blockers recorded. | `V050_PLAYTEST_CHECKLIST.md` |
| **W6-02** | **P1** | Complete Steam Partner tax onboarding, enter App/Depot IDs, add GodotSteam 4.7.2 binary, wire `SteamService` to `AchievementManager`, build Steam capsules & trailer. | `STEAMWORKS_TESTING.md`, `RELEASE_READINESS_AND_FORECAST.md`. | Unblocks Steam Early Access. | 10–16h + Valve review | Partner tax portal | Medium | `steam_package.py` reports `upload_ready: true`; online Steam overlay & achievement verified. | `scripts/core/steam_service.gd`, `Gemini/steam/configs/lialo.steam.json` |
| **W6-03** | **P1** | Produce 4 missing `v0.5.0` BGM tracks (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`) & verify Suno commercial licensing / Steam AI Disclosure. | `SOUNDTRACK_AUDIT.md`, `LEGAL_NOTICE.md`. | Full bespoke soundtrack & legal clearance. | 6–10h | Composer / Pro account | Low | `verify_audio_mix.gd` passes with all 4 stems present & `-15..-17 LUFS`. | `assets/audio/`, `scripts/downpour_root.gd` |
| **W6-04** | **P2** | Archive ~42 MB dead `assets/characters/25d/` legacy busts from export & clean/update legacy `verify_battle_redesign.gd`. | `CODE_ARCHITECTURE_AUDIT.md` (`ARCH-04`, `ARCH-05`). | Smaller export (`~340 MB`) & 100% green QA. | 2–3h | None | Low | Export succeeds; `run_all_verifiers_headless.gd` passes cleanly. | `export_presets.cfg`, `tools/verify_battle_redesign.gd` |
