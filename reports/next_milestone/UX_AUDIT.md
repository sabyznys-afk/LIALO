# LIALO Complete Player Journey & UX Audit (`feat/post-merge-milestone-v051`)

**Scope:** `Main Menu -> Tutorial Academy (4 Lessons) -> Practice Duel -> Deck Builder -> Global Atlas -> Regional Map (10 Landmarks) -> Battle -> Rewards/Stars -> Peddler Shop -> Act VI Epilogue -> Multiplayer Arena`

---

## 1. End-to-End Flow Verification (`tools/verify_player_journey_ux.gd` — `33 / 33 PASS`)

Expanded [`tools/verify_player_journey_ux.gd`](../../tools/verify_player_journey_ux.gd) from 24 to **33 automated checks** against live `scenes/main.tscn` (`DownpourRoot`) under isolated `LIALO_TEST_PROFILE_DIR` (**33 passed, 0 failed (`exit 0`)**):

| Journey Stage | Checked UX & Progression Invariants | Result |
|---|---|---|
| **1. Main Menu Lazy Boot** | Boots to `SPLASH` / transitions cleanly to `MAIN_MENU`; defers `world_3d_root` construction (`era_storm_clouds.size() == 0`) so lobby becomes interactive in `1.66s–2.47s` | **PASS** `[01..03]` |
| **2. Tutorial Academy (4 Lessons) & Practice Duel** | `TutorialDirector.LESSON_ORDER` holds 4 ordered lessons (`TUT_1`–`TUT_4`); mistake nudges -> hint -> optional Show Me without blocking hand input; skipping Lesson 4 does not fake-complete; Practice Duel seats Theodoric cleanly; `is_tut_match` victories never leak into campaign progression | **PASS** (`v0431` 49/49 + UX `[04..05, 17]`) |
| **3. Deck Builder (`DeckBuilderPanel`)** | Opens, configures deck/synergy preview, edits cleanly, closes without leaving modal input guards | **PASS** `[06..08]` |
| **4. Global Atlas -> Regional Maps** | Live `GlobalCampaignAtlas2D` exposes all 5 eras, advances selection on `KEY_RIGHT`, keeps `rim` locked cleanly before `antika` clears; `ScreenState.WORLD_3D` initializes lazy atlas & 5 storm clouds (`verify_campaign_g1.gd`); opening regional maps exposes 10 clickable frameless landmarks (`activate_landmark`), restrained hover/selected plates with anti-overlap offset, and keyboard `ui_left/right` + `ui_accept` navigation | **PASS** (`CO` `[163..194]` + `G1` + UX `[09..12, 22..24]`) |
| **5. Live Battle Launch, HUD & `GameplayVisualGrammar`** | Launching live `ANT_01_ABU_SIMBEL` mounts `BattleTable3D` with active `NILE_FLOOD_CYCLE` modifier; `15` canonical eligible HUD text-bearing channels hold **`10 / 15` (`66.7%`) visually replaced/transformed** (`9 / 15 = 60.0%` procedural pictograms + `1 / 15` visual micro-badge); `1366x768_battle_live_ux.png` inspected cleanly at `797` dc (`< 900`) | **PASS** (`CO` `[195, 213..215]` + UX `[25..26]` + GPU Inspected) |
| **6. Rewards, 3-Star Keying, Optional Advance, Replay & Act VI** | Encounters `0..9` store stars under distinct `"<era>_<enc_idx>"` keys (Bug 1 closed); winning mandatory stops skips consecutive optional cursor slots cleanly (Optional-Stop Soft-Lock closed via `next_main_encounter_idx()`); Boss replay skips duplicate comics/Ascension while genuine 5-era Ascension resets `era_cleared`, `era_encounter_idx=0`, and `completed_encounters=[]` across all 5 eras; `SIDE_ACT_VI_SCRIBES_DOOR` triggers `_pending_act_vi_epilogue` | **PASS** (`enc` `695/695` + UX `[13..21]`) |
| **7. Peddler Shop, Shader-Free Comics, Reduced Motion & Multiplayer** | `PeddlerStall3D` opens/closes cleanly; live `ComicCutscenePlayer` runs `COMIC_ERA2_WIN` with `shader_free_mode = true` (`0` shaders) and handles `advance_or_finish()` + `stop_scene()`; `UiMotion.set_reduced_motion(true/false)` restores cleanly; `MpConfig` exposes all `4` modes (`FFA`, `TEAM_2V2`, `KING_OF_TABLE`, `COOP_RAID`) with host authority checks and clean cross-mode state isolation | **PASS** (`UX [27..33]` + `MPEXP` `48/48` + `AUD` `26/26`) |

---

## 2. Subjective UX Items Requiring Human Playtest

Automated SceneTree and GPU frame captures confirm structural responsiveness, non-blocking mouse filters, signal routing, and draw-call budgets, **not human feel**:
- Card hover/drag cadence and tutorial pacing feel during live mouse play across all 4 lessons (`Unverified` by human this session).
- Manual multi-stop click/scroll feel across all 50 campaign stops and `14` tavern events (`Unverified` by human this session).
