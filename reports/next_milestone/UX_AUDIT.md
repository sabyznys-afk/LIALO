# LIALO Complete Player Journey & UX Audit (`feat/post-merge-milestone-v051`)

**Scope:** `Main Menu -> Tutorial Academy (4 Lessons) -> Practice Duel -> Deck Builder -> Global Atlas -> Regional Map (10 Landmarks) -> Battle -> Rewards/Stars -> Peddler Shop -> Act VI Epilogue -> Multiplayer Arena`

---

## 1. End-to-End Flow Verification (`tools/verify_player_journey_ux.gd`)

Created and executed [`tools/verify_player_journey_ux.gd`](../../tools/verify_player_journey_ux.gd) against live `scenes/main.tscn` (`DownpourRoot`) under isolated `LIALO_TEST_PROFILE_DIR` — **24 passed, 0 failed (`exit 0`)**:

| Journey Stage | Checked UX & Progression Invariants | Result |
|---|---|---|
| **1. Main Menu Lazy Boot** | Boots to `SPLASH` / transitions cleanly to `MAIN_MENU`; defers `world_3d_root` construction (`era_storm_clouds.size() == 0`) so lobby becomes interactive in `1.66s–2.47s` | **PASS** `[01..03]` |
| **2. Tutorial Academy (4 Lessons) & Practice Duel** | `TutorialDirector.LESSON_ORDER` holds 4 ordered lessons (`TUT_1`–`TUT_4`); mistake nudges -> hint -> optional Show Me without blocking hand input; skipping Lesson 4 does not fake-complete; Practice Duel seats Theodoric with no boss modifiers; `is_tut_match` victories no longer leak into campaign `era_encounter_idx`/`completed_encounters` | **PASS** (`v0431` 49/49 + UX `[04..05, 17]`) |
| **3. Deck Builder (`DeckBuilderPanel`)** | Opens, configures deck/synergy preview, edits cleanly, closes without leaving modal input guards | **PASS** `[06..08]` |
| **4. Global Atlas -> Regional Maps** | `ScreenState.WORLD_3D` initializes lazy atlas & 5 storm clouds (`verify_campaign_g1.gd`); opening `antika`, `stredovek`, `rim`, `prohibicia`, `objavy` exposes 10 clickable frameless landmarks (`activate_landmark`), restrained hover/selected nameplates with `_info_panel` overlap avoidance, and keyboard `ui_left/right` + `ui_accept` navigation | **PASS** (`CO` `[163..194]` + `G1` + UX `[09..12]`) |
| **5. Combat HUD & `GameplayVisualGrammar`** | `15` canonical eligible HUD text-bearing channels: **`10 / 15` (`66.7%`) visually replaced/transformed** (`9 / 15 = 60.0%` procedural pictograms + `1 / 15` visual micro-badge; `1 / 15` shortened-only excluded). Live `1366x768_battle_live_ux.png` inspected showing crisp `[card] -> suit +points`, chain beads, mage crest, and tutorial tooltip clarity at `797` draw calls (`< 900`) | **PASS** (`CO` `[195, 213..215]` + GPU Inspected) |
| **6. Rewards, 3-Star Keying, Replay & Act VI** | Encounters `0..9` store stars under distinct `"<era>_<enc_idx>"` keys (Bug 1 closed); replay of unlocked stop never double-advances; Boss first-clear sets interlude/seal while Boss replay skips both (Bug 3a closed); clearing all 5 bosses unlocks Act VI + Endless + `ascension = 2` and resets all 5 `era_encounter_idx = 0` & `completed_encounters = []` (Bug 3b closed); `SIDE_ACT_VI_SCRIBES_DOOR` triggers `_pending_act_vi_epilogue` | **PASS** `[13..21]` |
| **7. Peddler Shop, Comics & Multiplayer** | `PeddlerStall3D` / shop opens & closes cleanly; `ComicCutscenePlayer` defaults to `shader_free_mode = true` (`0` active shaders); `MpConfig` exposes all `4` modes (`FFA`, `TEAM_2V2`, `KING_OF_TABLE`, `COOP_RAID`) with host authority checks | **PASS** `[22..24]` + `MP=0` + `AUD=0` |

---

## 2. Subjective UX Items Requiring Human Playtest

Automated SceneTree and GPU frame captures confirm structural responsiveness, non-blocking mouse filters, signal routing, and draw-call budgets, **not human feel**:
- Card hover/drag cadence and tutorial pacing feel during live mouse play across all 4 lessons (`Unverified` by human this session).
- Manual multi-stop click/scroll feel across 50 campaign stops and `14` tavern events (including Auditor Vaelen `> 180 Fl` event popup frequency in mid-campaign play — observed firing deterministically when test save accumulated `660 Fl`).
