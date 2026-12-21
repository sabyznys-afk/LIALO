# LIALO — Phase 4.2: Build Provenance Investigation, Missing Changes & Player-Facing Restoration Report

- **Repository:** `sabyznys-afk/LIALO` (`D:\downpour-godot`)
- **Branch:** `feat/ch1-bw-motion-comics` (local commits only; **NOT pushed to `origin`, NOT merged into `main`**)
- **Source Commit (Exported Build):** `a8dae19` (`a8dae19c8b05d4ebfd6ff9e64d47de95586aff0e`) atop `db35a27` (Phase 4.2 core fixes) atop `8312894` / `a34593c` (Phase 4.1)
- **Remote Branch Commit at Build:** `53dc5e45fe0bdbc483ad70f78e5b51ac27013453` (local branch is intentionally ahead locally; zero push/merge)
- **Engine / Renderer:** Godot `4.7.2.stable` — OpenGL 3.3 Compatibility (`GL_COMPATIBILITY`)
- **Build Manifest Status:** `dirty = false` (`0.5.0-demo-phase4.2`, `demo-qa-phase4_2`)
- **Date:** 2026-12-21

---

## 1. Exact Reason the User Did Not See the Expected Changes

This was a **dual root cause** — **both** stale builds sitting alongside the QA builds **and** 10 concrete player-facing bugs that still existed inside Phase 4.1 (`a34593c`) itself:

1. **Stale Default Exports & Shortcut on Disk:** `dist/demo/LIALO_Demo.exe`, `dist/demo/LIALO_Demo.zip`, and `dist/demo/LIALO_Demo_Windows_x64.zip` (which appears in `Windows\Recent\LIALO_Demo_Windows_x64.lnk`) are **pre-Phase-4 builds** (`NO_MANIFEST`, `suits=False`, `caesar=False`, `birds=False`). Legacy copies also exist in `build/windows/`, `D:\LIALO_v0.5.0_Windows`, and `C:\Users\arnos\OneDrive\Plocha\PLAY_LIALO.bat`.
2. **Real Bugs Inside Phase 4.1 (`a34593c`) Exported PCK:** Even when launching the correct Phase 4.1 EXE (`A79986A8...`), the player still saw:
   - **Invisible Roman Tiber Bridge deck** (CCW winding `-Y` downward normal caused 100% backface culling from above).
   - **Invisible Roman Via Appia cobblestone road** (CCW winding `-Y` downward normal caused 100% backface culling).
   - **Invisible Prehistoric Ukraine dirt road** (CCW winding `-Y` downward normal caused 100% backface culling).
   - **Flat / indistinct Prehistoric terrain & missing in-frame rocky mountain** (`_pravek_pad_pts` populated *after* `_build_relief_terrain()`, near-identical ground colors without pale river gravel or dark eastern forest floor, subtle rock edge seams, low highland elevation).
   - **Warm sepia + cream margins + black book frames** on opening comic panels `p2, p4, p5` (plus thin top/bottom border on `p3`), clashing with pure B&W `p1, p6, p7, p8`.
   - **Incomplete ElevenLabs voiceover package** (missing 8 Czech translations and pronunciation notes).
   - **Residual Unicode suit symbols (`♥ ♠ ♣ ♦ ●`) & direct suit PNG paths** in `downpour_root.gd`, `battle_table_3d.gd`, `mp/mp_battle_table_3d.gd`, and `lialo_catalog.gd`.
   - **Legacy `opp_rim.glb` fallback on `exp_vexillus`** (`RIM_03_VEXILLUS`, `RIM_06_HYPOCAUST`) and missing explicit `model_glb` on all 6 Egypt profiles.
   - **Fresh demo saves defaulted to Czech (`"cs"`)** instead of canonical English (`"en"`).
   - **No rendered OpenGL screenshot verification had ever been run against the extracted exported `LIALO_Demo.exe`** — Phase 4.1 only ran a 7-second boot check on the EXE.

---

## 2. Wrong EXE vs. Correct EXE With Incorrect Content

**Both occurred:**
- `Windows\Recent\LIALO_Demo_Windows_x64.lnk` (`2026-12-20 14:01:15`) points to the stale pre-Phase-4 `D:\downpour-godot\dist\demo\LIALO_Demo_Windows_x64.zip`.
- `C:\Users\arnos\AppData\Roaming\Godot\app_userdata\LIALO — Fujira Studios\logs\godot2026-12-21T19.44.15.log` and `godot.log` (`19:45:29`) **prove the owner DID also launch Phase 4.1 (`a34593c`)** in both `--dev-unlock-campaigns` and normal modes — and therefore genuinely saw the 10 real bugs listed above inside `a34593c`.

---

## 3. Original EXE Inventory, Paths, SHA-256 & User Verification Commands

### Complete Exported Build Inventory

| File | Full Path | Size (Bytes) | Last Modified | SHA-256 | Embedded PCK Build Identity |
|---|---|---:|---|---|---|
| `LIALO_Demo.exe` | `D:\downpour-godot\dist\demo\LIALO_Demo.exe` | `982,127,000` | `2026-12-20 19:32:25` | `779FA217B01545AFB916CE53A5EBF7FBF044E4E4D27ABECBC3FAB7BF512F81A1` | Pre-Phase 4 (`NO_MANIFEST`, `suits=False`, `caesar=False`, `birds=False`) |
| `LIALO_Demo.zip` | `D:\downpour-godot\dist\demo\LIALO_Demo.zip` | `777,191,915` | `2026-12-20 19:33:04` | `4DF2CD9A9FC9D3F8282150C1B14973A294509ABF42D0C46B747ED3F511E26ABB` | Pre-Phase 4 archive (**stale**) |
| `LIALO_Demo_Windows_x64.zip` | `D:\downpour-godot\dist\demo\LIALO_Demo_Windows_x64.zip` | `535,887,093` | `2026-12-20 14:03:39` | `4F2FA7807F367BE0BB2DAD53BC9439262A0F534280BA62D81DEAAC04D83E5DDB` | Pre-Phase 4 archive (**stale, in Recent**) |
| `LIALO_Demo.exe` | `D:\downpour-godot\dist\qa\phase4\551fa42_p4\LIALO_Demo.exe` | `810,667,056` | `2026-12-20 21:04:06` | `392400B81024F2F4D53E214E435EFF88451B3D3C239430E556C669711D427795` | `551fa42` (`dirty=True`, `demo-qa-phase4`) |
| `LIALO_Demo_phase4_551fa42.zip` | `D:\downpour-godot\dist\qa\phase4\551fa42_p4\LIALO_Demo_phase4_551fa42.zip` | `607,747,134` | `2026-12-20 21:04:54` | `0A3FD64D6B77E354A7FD9D696E7E99E46448BAFE047BAEBEE2A7DD354078BE43` | Phase 4 QA archive |
| `LIALO_Demo.exe` | `D:\downpour-godot\dist\qa\phase4_1\a34593c\LIALO_Demo.exe` | `810,886,640` | `2026-12-21 17:44:58` | `A79986A89B97FB3C0439FC8963BC674EDA88DBF36AB465AFF19A59ECA58408BC` | `a34593c` (`dirty=False`, `demo-qa-phase4_1`) — **original Phase 4.1 baseline** |
| `LIALO_Demo_phase4_1_a34593c.zip` | `D:\downpour-godot\dist\qa\phase4_1\a34593c\LIALO_Demo_phase4_1_a34593c.zip` | `607,969,549` | `2026-12-21 17:45:25` | `CAE91354DAEE7583535137E1724EEE4134E411F8F4AF9E54994D9AE7D7E0685F` | Phase 4.1 QA archive (**repro verified**) |
| `LIALO.exe` | `D:\downpour-godot\build\windows\v0.4.3.1\LIALO.exe` | `544,831,896` | `2026-12-06 19:01:41` | `B2233B7E950771451964B997AF52549068D2C174F506D6BFF82BDF7290D9F721` | Legacy `v0.4.3.1` (**untouched**) |
| `LIALO.exe` | `D:\downpour-godot\build\windows\LIALO.exe` | `500,974,352` | `2026-12-04 15:57:57` | `37272BEF999EDD666FC4B92974D1A9A63440AB8C69B1C739C3B554887BAD919C` | Legacy `v0.4.x` (**untouched**) |
| **`LIALO_Demo.exe`** | **`D:\downpour-godot\dist\qa\phase4_2\a8dae19\LIALO_Demo.exe`** | **`803,479,616`** | **`2026-12-21 21:33:08`** | **`474C7A6ECB3745D48378FB3AB694FE0C3A4E20418412EE1D1B3940B084DDEBE6`** | **`a8dae19` (`dirty=False`, `demo-qa-phase4_2`) — LATEST** |
| **`LIALO_Demo_phase4_2_a8dae19.zip`** | **`D:\downpour-godot\dist\qa\phase4_2\a8dae19\LIALO_Demo_phase4_2_a8dae19.zip`** | **`601,883,600`** | **`2026-12-21 21:37:12`** | **`06693D2FC0B291EF2C34F5F95F0785E063EF22823F67CE076BD82CCBA7B80495`** | **Phase 4.2 final QA archive** |

*(Also preserved intact: intermediate Phase 4.2 build `dist/qa/phase4_2/db35a27/` prior to QA-driver modal-close fix; `D:\LIALO_v0.5.0_Windows` and `C:\Users\arnos\OneDrive\Plocha\PLAY_LIALO.bat` are older launchers.)*

### Exact PowerShell Commands to Launch & Verify the Correct Build

```powershell
# 1. Verify exact SHA-256 of the Phase 4.2 executable
Get-FileHash -Algorithm SHA256 "D:\downpour-godot\dist\qa\phase4_2\a8dae19\LIALO_Demo.exe"
# Expected: 474C7A6ECB3745D48378FB3AB694FE0C3A4E20418412EE1D1B3940B084DDEBE6

# 2. Launch normally showing exact runtime build badge
Start-Process "D:\downpour-godot\dist\qa\phase4_2\a8dae19\extracted_verify\LIALO_Demo.exe" -ArgumentList "--rendering-driver","opengl3","--show-build-id"

# 3. Launch with direct Egypt & Rome developer access (save-isolated)
Start-Process "D:\downpour-godot\dist\qa\phase4_2\a8dae19\extracted_verify\LIALO_Demo.exe" -ArgumentList "--rendering-driver","opengl3","--dev-unlock-campaigns"
```

---

## 4. Corrected Phase 4.2 EXE Path & SHA-256

- **Built EXE:** `D:\downpour-godot\dist\qa\phase4_2\a8dae19\LIALO_Demo.exe`
- **Extracted Verified EXE:** `D:\downpour-godot\dist\qa\phase4_2\a8dae19\extracted_verify\LIALO_Demo.exe`
- **ZIP Archive:** `D:\downpour-godot\dist\qa\phase4_2\a8dae19\LIALO_Demo_phase4_2_a8dae19.zip`
- **EXE SHA-256:** `474C7A6ECB3745D48378FB3AB694FE0C3A4E20418412EE1D1B3940B084DDEBE6`
- **Extracted EXE SHA-256:** `474C7A6ECB3745D48378FB3AB694FE0C3A4E20418412EE1D1B3940B084DDEBE6` (**byte-for-byte MATCH = `True`**)
- **ZIP SHA-256:** `06693D2FC0B291EF2C34F5F95F0785E063EF22823F67CE076BD82CCBA7B80495`

---

## 5. Build Manifest & Actual Runtime Build Identity

Embedded `res://assets/meta/build_manifest.json` (`MD5_MISMATCH=0`, `MISSING_MD5=0` across all critical asset directories):
```json
{
  "game_version": "0.5.0-demo-phase4.2",
  "full_commit": "a8dae19c8b05d4ebfd6ff9e64d47de95586aff0e",
  "short_commit": "a8dae19",
  "branch": "feat/ch1-bw-motion-comics",
  "remote_branch_commit": "53dc5e45fe0bdbc483ad70f78e5b51ac27013453",
  "dirty": false,
  "build_timestamp_utc": "2026-12-21T20:31:29Z",
  "renderer": "GL_COMPATIBILITY",
  "build_config": "demo-qa-phase4_2",
  "engine": "Godot 4.7.2.stable"
}
```
Verified verbatim from the **extracted exported Windows EXE**:
- **Normal Mode (`--show-build-id`):** `LIALO BUILD | a8dae19 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY` + `[LIALO DEV_UNLOCK] active=false source=none`
- **Dev Unlock Mode (`--dev-unlock-campaigns`):** `LIALO BUILD | a8dae19 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY | DEV_UNLOCK` + `[LIALO DEV_UNLOCK] active=true source=cmdline:--dev-unlock-campaigns`
- **Canonical Boot Language (fresh save):** `language_boot = "en"` (confirmed on Quick Setup modal & Lobby buttons!)

---

## 6. Root Cause of Each Missing / Outdated Asset or Feature

| Area | Root Cause Found in Phase 4.1 (`a34593c`) |
|---|---|
| **Roman Tiber stone bridge deck** | `regional_river_bridge_builder.gd` emitted carriageway & parapet triangles with CCW winding (`-Y` downward normals), backface-culled from above so river water showed right through. |
| **Roman Via Appia road** | `rome_campaign_world_builder.gd` emitted road & curb triangles with `-Y` downward normals (100% invisible). |
| **Prehistoric Ukraine dirt road** | `regional_env_diorama_25d.gd` emitted `SmoothCatmullRoad` triangles with `-Y` downward normals (100% invisible) and did not store `pravek_ua` polylines. |
| **Prehistoric 5-biome terrain & mountain** | `_pravek_pad_pts` populated *after* `_build_relief_terrain()`; `campaign_terrain_3d.gdshader` blended near-identical olive tones with zero river gravel or forest floor; mountain ridge sat outside camera view; `pravek_steppe_rock_albedo.png` used non-bilinear domain wrap causing faint seam lines. |
| **Opening comic `p2, p4, p5` (+ `p3` border)** | Middle panels were warm sepia (`mean_chroma ~31`) with orange/cyan tints, cream outer margins, and black rectangular book frames (`p3` had ~10px top/bottom border); `p4/p5_L2_fx.png` held 0.3% legacy tinted pixels. |
| **ElevenLabs VO package** | `NARRATION_SCRIPTS_ALL_8_PANELS.md` omitted the 8 Czech translations, cumulative timecodes, and pronunciation notes (`panel_01_cs.txt..panel_08_cs.txt` missing). |
| **Residual Unicode suit chars & direct paths** | `battle_table_3d.gd` (`SUITS`, tutorial prompts, `_refresh_table_labels`), `mp_battle_table_3d.gd` (`sb.icon`), `downpour_root.gd` (`LOBBY_SUITS`, `suit_map`, `cap`, How to Play), `lialo_catalog.gd` (relic/shop descriptions incl. `Bells (●)` at L467). |
| **Opponent fallbacks** | `exp_vexillus` (`RIM_03_VEXILLUS`, `RIM_06_HYPOCAUST`) omitted `model_glb` and fell back to `opp_rim.glb`; all 6 Egypt profiles omitted explicit `model_glb` (`fallback=true` in `[LIALO OPP_AUDIT]`). |
| **Fresh demo language** | `lialo_catalog.gd:1710,1821,1857` defaulted to `"cs"` even in `"demo"` feature exports. |
| **No exported-EXE visual QA** | Phase 4.1 only checked stdout after 7s; no OpenGL screenshots were ever captured from the extracted EXE. |

---

## 7. All Corrections Made (Exact Files & Symbols)

1. [regional_river_bridge_builder.gd](file:///D:/downpour-godot/scripts/world/regional_river_bridge_builder.gd) — fixed CW `+Y` carriageway, `-Y` soffit, `+Y` coping tops, outward/inward spandrels & parapets on both sides, `+Y` timber catwalk, and added solid stone approach abutment blocks (`BridgeApproachAbutment_0/s1`).
2. [rome_campaign_world_builder.gd](file:///D:/downpour-godot/scripts/world/rome_campaign_world_builder.gd) — fixed CW `+Y` carriageway and left/right beveled curb winding in `_build_via_appia_roads()`.
3. [regional_env_diorama_25d.gd](file:///D:/downpour-godot/scripts/ui/regional_env_diorama_25d.gd) — populated `_pravek_pad_pts` before `_build_relief_terrain()`, fixed Prehistoric road CW `+Y` winding + width (`0.78`) + packed-earth soil material + bridge join + `_antika_road_polylines`, added visible in-frame northern rocky mountain ridge + 4 `crag` peaks, encoded distinct 5-biome RGBA vertex weights, enabled `pravek_biome_mode = 1.0` solely for `pravek_ua`.
4. [campaign_terrain_3d.gdshader](file:///D:/downpour-godot/shaders/campaign_terrain_3d.gdshader) — added `pravek_biome_mode` (default `0.0`, Egypt & Rome untouched) layering golden steppe grass, pale stony river gravel (zero blue marsh), limestone highlands, and dark eastern woodland floor.
5. [generate_pravek_rock_textures.py](file:///D:/downpour-godot/tools/generate_pravek_rock_textures.py) — switched domain-warp sampling to bilinear periodic wrap + seamless strata and regenerated `assets/textures/terrain/pravek_steppe_rock_{albedo,normal}.png`.
6. [campaign_ambient_wildlife.gd](file:///D:/downpour-godot/scripts/world/campaign_ambient_wildlife.gd) — adjusted Prehistoric hawk/bird scales (`1.48` / `1.35`) and orbit centers so winged GLB birds fly visibly inside the default camera frame.
7. [battle_table_3d.gd](file:///D:/downpour-godot/scripts/battle_table_3d.gd), [mp_battle_table_3d.gd](file:///D:/downpour-godot/scripts/mp/mp_battle_table_3d.gd), [downpour_root.gd](file:///D:/downpour-godot/scripts/downpour_root.gd), [lialo_catalog.gd](file:///D:/downpour-godot/scripts/lialo_catalog.gd) — removed residual Unicode suit symbols from suit tables/collection/tutorial/how-to-play/relics/shop, routed remaining suit icons through `SuitIdentityRegistry`, and defaulted `OS.has_feature("demo")` language to `"en"` (preserving `"cs"` outside demo).
8. [unify_opening_comic_bw.py](file:///D:/downpour-godot/tools/unify_opening_comic_bw.py) — backed up originals to `art_src/backup_comic_pre_phase4_2/`, cropped cream margins + book frames on `p2, p4, p5` (+ thin border on `p3`), cleared stale tinted `p4/p5_L2_fx.png`, graded `p2..p5` to pure neutral B&W (`max_chroma = 0` across all 8 panels!).
9. [NARRATION_SCRIPTS_ALL_8_PANELS.md](file:///D:/downpour-godot/docs/audio/elevenlabs_opening_comic/NARRATION_SCRIPTS_ALL_8_PANELS.md) + `panel_01_cs.txt..panel_08_cs.txt` — added 8 Czech translations, cumulative timecodes, pronunciation notes, naming convention, and explicit 0-paid-credit notice.
10. [character_rig_3d.gd](file:///D:/downpour-godot/scripts/battle/character_rig_3d.gd) — mapped `exp_vexillus` explicitly to `rim_centurion.glb` (`preserve_pbr_textures: true`) and all 6 Egypt profiles (`antika_*`, `exp_ptolemos`, `exp_vaelen`) explicitly to `opp_antika.glb`.
11. [qa_runtime_driver.gd](file:///D:/downpour-godot/scripts/core/qa_runtime_driver.gd) — added strictly opt-in `--qa-capture-dir=<dir>` / `--qa-res=<WxH>` runtime driver for real extracted-EXE OpenGL 3.3 verification and screenshot capture (zero impact on normal player launches).
12. [verify_phase4_2_acceptance.gd](file:///D:/downpour-godot/tools/verify_phase4_2_acceptance.gd) — added 27 assertions locking down bridge/road CW winding, 25/25 explicit opponent GLBs, pure B&W comic panels, zero residual Unicode suit symbols, and Prehistoric bird pivots.

---

## 8. Full Requested-Change Audit Matrix

| Requested Change | Expected Implementation | Actual Implementation | Visible in Extracted `a8dae19` EXE? | Root Cause (Before Fix) | Fix / Status |
|---|---|---|---|---|---|
| Build provenance & manifest | Exact Git hash, `dirty=false`, matching extracted SHA-256 | `a8dae19`, `dirty=false`, `EXE_SHA256 == EXT_EXE_SHA256` | **Yes** (lobby badge + stdout) | Stale `dist/demo/*` + prior `a34593c` bugs | **Correct and verified.** |
| Official 4 suit symbols (cards, lobby, deck builder, shop) | `SuitIdentityRegistry` + official RGBA artwork, zero stale Unicode | All 32 cards updated vs backup; Lobby shields, Deck Builder 16 buttons, Battle badge & MP picker routed cleanly | **Yes** (`lobby_branding.png`, `suit_cards_grid.png`, `deck_builder.png`, `shop.png`) | Residual Unicode chars & 2 direct `Toon.tex(...)` paths | **Correct and verified.** |
| Canonical English demo boot | Fresh demo opens in English (`en`) | `OS.has_feature("demo")` defaults to `"en"` | **Yes** (Quick Setup, Lobby, Deck Builder, Comic, Maps) | Defaulted to `"cs"` unconditionally | **Correct and verified.** |
| Opening comic true B&W & no book frames | All 8 panels pure neutral B&W, zero sepia/frames, tall time machine | `max_chroma = 0` on `p1..p8`, cream/black margins cropped cleanly | **Yes** (`comic_overview_p1_p8.png`, `comic_p4.png`, `comic_p5.png`) | `p2, p4, p5` were sepia with book frames + `p3` border | **Correct and verified.** |
| Opening comic modern lore & audio (0 sword SFX) | Normal Earth -> tall console -> glitch -> prehistoric card player; 0 stray SFX | All 8 captions modern EN/CS; `comic_stray_sfx_count: 0`; BGM audited clean | **Yes** (`qa_runtime_results.json` + OpenGL cinema 94/94) | Already fixed in Phase 4/4.1; re-verified end-to-end | **Correct and verified.** |
| ElevenLabs VO prep package | 8 EN + 8 CS scripts, timings, voice directions, pronunciation, naming | Complete under `docs/audio/elevenlabs_opening_comic/`, 0 paid credits spent | N/A (doc package) | Missing 8 CS files + pronunciation notes | **Correct and verified.** |
| Prehistoric Ukraine 5 stations & 5 biomes | 5 real encounters, dirt road connecting to timber bridge, mountain, gravel banks, birds | `pravek_pin_count=5`, CW `+Y` dirt road joins bridge cleanly, in-frame mountain ridge, `pravek_biome_mode` shader, seamless rock texture, 8 winged GLB birds (`pravek_hawk_wings_animated=true`) | **Yes** (`pravek_overview.png`, `pravek_bridge.png`, `pravek_river_mountain.png`, `pravek_birds.png`) | Backface-culled road, wrong `_pravek_pad_pts` order, subtle biome separation | **Correct and verified.** |
| Direct Egypt & Rome dev access + save isolation | `--dev-unlock-campaigns` clicks pins `1/2/3` without mutating `era_cleared`/`visited_eras` | `globe_*_pin_found=true`, `save_isolation_ok=true`, opens Egypt & Rome directly on fresh save | **Yes** (`globe_dev_unlock.png`, `egypt_map.png`, `rome_map.png`) | Phase 4.1 fixed cloud queue & save mutation; re-verified in EXE | **Correct and verified.** |
| Opponent model identity (all 25 demo battles) | Explicit GLB per encounter, zero Egypt leak, zero `opp_rim.glb` fallback | 25/25 explicit `model_glb`; `exp_vexillus` -> `rim_centurion.glb`; all 6 EXE `opp_audit` runs `fallback=false` | **Yes** (`qa_runtime_results.json` + battle logs) | `exp_vexillus` & Egypt profiles lacked explicit `model_glb` | **Correct and verified.** *(See Section 14 camera note.)* |
| Complete Roman Tiber stone bridge & Via Appia | Solid stone deck, abutments, continuous Via Appia cobblestone road | CW `+Y` bridge deck, soffit, coping, parapets, stone approach abutments, solid Via Appia road | **Yes** (`rome_bridge.png`, `rome_map.png`) | 100% backface-culled `-Y` winding on bridge & road | **Correct and verified.** |
| Anchored Roman progression pins | Zero floating/drifting pins across pan & zoom | `rome_pin_max_drift_px: 0.0` at both `1600×900` and `1366×768` | **Yes** (`rome_map.png`, `rome_bridge.png`) | Already fixed in Phase 4; re-verified in EXE | **Correct and verified.** |

---

## 9. Actual Player-Facing Extracted-EXE Results (`a8dae19`)

Verified directly inside `D:\downpour-godot\dist\qa\phase4_2\a8dae19\extracted_verify\LIALO_Demo.exe` (`OpenGL API 3.3.0 NVIDIA 610.88 - Compatibility`):

- **Build Identity:** Normal mode `LIALO BUILD | a8dae19 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY` (`active=false`); Dev mode `... | DEV_UNLOCK` (`source=cmdline:--dev-unlock-campaigns`).
- **Fresh Demo Language:** `"en"` (both `1600×900` and `1366×768`).
- **Opening Comic:** All 8 panels stepped cleanly to transition into 3D Globe; **`comic_stray_sfx_count = 0`**, `comic_stray_sfx = []`.
- **Save Isolation:**
  - `era_cleared_before == era_cleared_after == {"antika":false,"objavy":false,"prohibicia":false,"rim":false,"stredovek":false}`
  - `visited_before == visited_after == ["antika"]`
  - **`save_isolation_ok = true`** in both resolutions.
- **Prehistoric Wildlife & Stations:** `pravek_pin_count = 5`, `pravek_bird_count = 8`, `pravek_hawk_wings_animated = true`.
- **Roman Pin Anchor Check:** **`rome_pin_max_drift_px = 0.0`** in both `1600×900` and `1366×768`.
- **Live `[LIALO OPP_AUDIT]` inside Extracted EXE (all `fallback = false`, `reason = none`):**
  - `PRV_01_STEPPE_THRESHOLD` → `prv_steppe_scout` → `prv_steppe_scout.glb` (`fallback=false`)
  - `PRV_03_IVORY_TRIAL` → `prv_young_spear_bearer` → `prv_young_spear_bearer.glb` (`fallback=false`)
  - `PRV_05_ELDER_BOSS` → `prv_elder_bone_carver` → `prv_elder_bone_carver.glb` (`fallback=false`)
  - `ANT_01_ABU_SIMBEL` → `antika_khaemwaset` → `opp_antika.glb` (`fallback=false`)
  - `RIM_01_KONSTANTINOPLE` → `rim_flavius` → `rim_centurion.glb` (`fallback=false`)
  - `RIM_10_ROMA_BOSS` → `rim_caesar` → `rim_caesar.glb` (`fallback=false`)

---

## 10. Visually Inspected Screenshot Evidence (From Extracted `a8dae19` EXE)

Every screenshot below was generated by the **extracted exported `LIALO_Demo.exe`** in OpenGL 3.3 Compatibility and visually inspected via `read_file`:

### `1600×900` (`docs/reports/phase4_2_screenshots/1600x900/`)
- [lobby_branding.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/lobby_branding.png) — Crisp `LIALO` logo, 4 official suit shields, English buttons, unclipped `a8dae19` build badge
- [suit_cards_grid.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/suit_cards_grid.png) — All 4 official suit cards (`CERVEN_E`, `ZELEN_K`, `ZALUD_H`, `GULA_7`) + 512px transparent emblems
- [deck_builder.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/deck_builder.png) — Deck Wizard step 5 with all 16 official suit buttons expanded cleanly
- [shop.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/shop.png) — 3D Peddler's Stall Shop
- [comic_overview_p1_p8.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/comic_overview_p1_p8.png) — All 8 opening comic panels rendered live in pure cohesive B&W woodcut (`max_chroma = 0`)
- [comic_p4.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/comic_p4.png) & [comic_p5.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/comic_p5.png) — Tall chronometer console activation & glitch, zero sepia, zero book frames
- [globe_dev_unlock.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/globe_dev_unlock.png) — 3D Globe showing `DEV: ALL CAMPAIGNS UNLOCKED`, pins `1`, `2`, `3` open
- [pravek_overview.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/pravek_overview.png) — Golden steppe, packed-dirt road connecting to wooden bridge, northern rocky mountain peaks, soaring hawk
- [pravek_bridge.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/pravek_bridge.png) — Close-up wooden bridge & seamless dirt road connection across Desna river
- [pravek_river_mountain.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/pravek_river_mountain.png) — Seamless fractured granite/limestone texture & winged `prv_steppe_hawk.glb`
- [pravek_birds.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/pravek_birds.png) — Steppe -> road -> Cracked Tusk Clearing -> pale highland gravel transition + fauna
- [pravek_battle_0.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/pravek_battle_0.png), [pravek_battle_4.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/pravek_battle_4.png), [mixed_suit_hand.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/mixed_suit_hand.png) — Battle table + official active-suit emblem badge (overhead intro camera angle)
- [egypt_map.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/egypt_map.png) — Ancient Egypt map opened directly via Globe pin click
- [egypt_opponent.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/egypt_opponent.png) — Egypt `ANT_01_ABU_SIMBEL` (`opp_antika.glb`, `fallback=false`)
- [rome_map.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/rome_map.png) — Imperial Rome map with continuous cobblestone Via Appia & anchored pins
- [rome_bridge.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/rome_bridge.png) — Solid complete stone Tiber bridge deck, parapets, cutwater piers, seamless Via Appia join
- [rome_centurion.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/rome_centurion.png) & [rome_caesar.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1600x900/rome_caesar.png) — Rome battles (`rim_centurion.glb` & `rim_caesar.glb`, both `fallback=false`)

### `1366×768` (`docs/reports/phase4_2_screenshots/1366x768/`)
- [lobby_branding.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1366x768/lobby_branding.png) — Clean responsive `1366×768` lobby layout
- [pravek_overview.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1366x768/pravek_overview.png) — Clean `1366×768` Prehistoric Ukraine map
- [rome_map.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1366x768/rome_map.png) — Clean `1366×768` Imperial Rome map
- [rome_bridge.png](file:///D:/downpour-godot/docs/reports/phase4_2_screenshots/1366x768/rome_bridge.png) — Clean `1366×768` solid Roman Tiber bridge close-up

---

## 11. Automated Test Results

All **16 automated suites + credential secret scan** passed with **0 failures**:

| Suite | Mode | Result |
|---|---|---|
| `tools/verify_phase4_2_acceptance.gd` | Headless | **27/27 PASS** |
| `tools/verify_phase4_1_acceptance.gd` | Headless (`DEV OFF`) | **15/15 PASS** |
| `tools/verify_phase4_1_acceptance.gd` | Headless (`DEV ON`) | **32/32 PASS** |
| `tools/verify_phase4_integrity.gd` | Headless (`DEV OFF`) | **78/78 PASS** |
| `tools/verify_phase4_integrity.gd` | Headless (`DEV ON`) | **79/79 PASS** |
| `tools/verify_era_character_audit.gd` | Headless | **228/228 PASS** |
| `tools/verify_phase2_gameplay.gd` | Headless | **54/54 PASS** |
| `tools/verify_phase3_polish.gd` | Headless (`DEV OFF`) | **132/132 PASS** |
| `tools/verify_phase3_polish.gd` | Headless (`DEV ON`) | **159/159 PASS** |
| `tools/verify_egypt_rome_campaigns.gd` | Headless | **229/229 PASS** |
| `tools/verify_global_opening_cinema.gd` | **OpenGL 3.3 GPU** | **94/94 PASS** |
| `tools/verify_ci_headless.gd` | Headless | **ALL PASSED** (18 core scripts) |
| `tools/verify_demo_day1.gd` | Headless | **16/16 PASS** |
| `tools/verify_demo_day2.gd` | Headless | **25/25 PASS** |
| `tools/verify_demo_day3.gd` | Headless | **23/23 PASS** |
| `tools/verify_alpha_readiness.gd` | Headless | **15/15 PASS** |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | Python | **PASS (0 leaked credentials)** |

*(Re-verified `verify_ci_headless.gd` and `verify_phase4_2_acceptance.gd` 27/27 after the final `qa_runtime_driver.gd` commit `a8dae19`.)*

---

## 12. Final EXE & ZIP Sizes

- **`D:\downpour-godot\dist\qa\phase4_2\a8dae19\LIALO_Demo.exe`:** `803,479,616 bytes` (`766.26 MB`)
- **`D:\downpour-godot\dist\qa\phase4_2\a8dae19\LIALO_Demo_phase4_2_a8dae19.zip`:** `601,883,600 bytes` (`574.00 MB`)

---

## 13. ZIP / Extracted Executable Hash Comparison

| Artifact | SHA-256 | Match |
|---|---|---|
| Built `LIALO_Demo.exe` | `474C7A6ECB3745D48378FB3AB694FE0C3A4E20418412EE1D1B3940B084DDEBE6` | Reference |
| Extracted `extracted_verify\LIALO_Demo.exe` | `474C7A6ECB3745D48378FB3AB694FE0C3A4E20418412EE1D1B3940B084DDEBE6` | **Exact MATCH (`True`)** |
| Archive `LIALO_Demo_phase4_2_a8dae19.zip` | `06693D2FC0B291EF2C34F5F95F0785E063EF22823F67CE076BD82CCBA7B80495` | Verified |

---

## 14. Remaining Known Issues & Honest Verification Classifications

- **Verification Status:** **Implemented**, **Tested** (17 automated suites + secret scan), **Interactively Tested & Visually Inspected from Extracted Exported EXE (`a8dae19`)** at both `1600×900` and `1366×768`; **Human Tested (pending user hands-on playtest)**.
- **Battle Screenshot Camera Angle Note:** Our automated `QaRuntimeDriver` captured battles while the camera started in its default overhead `TABLE_ITEMS` intro angle (so the opponent's shoulders/hands, center discard card, and official active-suit HUD badge are clearly visible, while the opponent's head & player's bottom card fan sit outside the overhead view). Face-to-face `CARDS` view of the exact same GLB models was verified in Phase 4.1 (`p41_prv_01`, `p41_prv_05`, `battle_rim_centurion`, `battle_rim_caesar`), and `[LIALO OPP_AUDIT]` inside the extracted `a8dae19` EXE confirmed `fallback=false` for all 6 battles.
- **Residual Combat `♥ HP` Text Labels:** Non-suit combat HP damage readouts (e.g. `10 / 10 ♥ HP`) were intentionally kept intact to avoid disturbing unrelated combat HUD strings; all *card suit* displays, tables, tooltips, collection cards, deck builder buttons, catalog relic descriptions, and how-to-play legends use official suit artwork / plain names with zero Unicode suit glyphs.
- **Stale External Archives Preserved (Per Policy):** Earlier builds (`dist/demo/*`, `dist/qa/phase4/*`, `dist/qa/phase4_1/*`, `build/windows/*`) were NOT deleted or overwritten. Always launch from `dist\qa\phase4_2\a8dae19\`.
- **Pre-Existing Non-Blocking Engine Shutdown Warning:** Godot logs `WARNING: 55 ObjectDB instances were leaked at exit` on `--quit-after` abrupt termination.
- **ElevenLabs Audio:** Scripts, Czech translations, voice directions, and pronunciation notes are ready; **0 paid credits spent / no VO audio files generated yet**.
- **Prehistoric Bird Animation Detail:** `prv_steppe_hawk.glb` and `prv_woodland_bird.glb` contain pivoted `WingL`/`WingR` shoulder hierarchies animated procedurally each frame by `CampaignAmbientWildlife.step()` (`pravek_hawk_wings_animated = true`) rather than baked skeletal clips.
