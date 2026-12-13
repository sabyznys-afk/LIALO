# LIALO — Music Inventory & Era-Specific Pool Assignment (`MusicDirector`)

**Audio Truthfulness Rule:** Every track listed below was verified directly on disk under `assets/audio/` (`baseline_audit.json`). Zero track names are invented or substituted from outside the owner's collection.

---

## 1. Complete Verified Audio Inventory (`11` BGM + `1` Ambience)

| Track | File (`res://assets/audio/`) | Size | Duration (`MP3/WAV`) | Intended Era | Intended Usage | Current Usage (`downpour_root.gd`) |
|---|---|---:|---:|---|---|---|
| **Lobby Znělka** | `bgm_lobby_znelka.mp3` | `1,645,348 B` | `71.90s` | Universal / Tavern Hearth | Main Lobby, Victory Stinger | `"lobby"`, `"victory"` |
| **Cartographic Journey** | `bgm_campaign_map.mp3` | `1,596,499 B` | `70.42s` | Global Atlas & Chronicle | Global Campaign Map, Comic Cutscenes | `"map"`, `"comic"` |
| **Calm Tavern Duel** | `bgm_battle_calm.mp3` | `2,567,929 B` | `110.06s` | Universal Duel / Trade | Tutorial, Opening Rounds, Peddler Shop | `"battle_calm"`, `"shop"` |
| **Layered Battle Epic** | `bgm_battle_epic.mp3` | `2,594,550 B` | `109.73s` | Escalating Combat | Mid/Late Combat Escalation, Elites | `"battle_epic"` |
| **Seal Guardian Boss** | `bgm_boss_final.mp3` | `4,379,312 B` | `182.47s` | Climax / Act VI | All Boss Encounters, Act VI Epilogue | `"battle_climax"`, `"battle_boss"`, `"era_act_vi"` |
| **Gallows Dirge** | `bgm_defeat_gallows.mp3` | `4,638,238 B` | `193.25s` | Defeat / Penalty | Defeat Screen | `"defeat"` |
| **Nile Sands Motif** | `bgm_era1_egypt.mp3` | `4,081,516 B` | `170.06s` | Era I — Ancient Egypt | Region I Map & Antiquity Battles | `"era_antika"` |
| **Imperial Legions Motif** | `bgm_era2_rome.mp3` | `4,308,468 B` | `179.51s` | Era II — Imperial Rome | Region II Map & Roman Battles | `"era_rim"` |
| **Bohemian Crown Motif** | `bgm_era3_bohemia.mp3` | `4,782,434 B` | `199.26s` | Era III — Medieval Bohemia | Region III Map & Medieval Battles | `"era_stredovek"` |
| **Tempest Sea Shanty** | `bgm_era4_pirates.mp3` | `3,563,038 B` | `148.45s` | Era IV — Age of Piracy | Region IV Map & Maritime Battles | `"era_objavy"` |
| **Chicago 1929 Noir** | `bgm_era5_chicago.mp3` | `4,168,034 B` | `173.66s` | Era V — Prohibition 1929 | Region V Map & Speakeasy Battles | `"era_prohibicia"` |
| **Tavern Hearth Ambience** | `amb_tavern.wav` | `2,822,444 B` | `16.00s` | Universal Diegetic Layer | `Ambience` bus beneath battles | `amb_player` when `with_tavern_amb=true` |

---

## 2. Why Players Perceived Repetition & How `MusicDirector` Fixes It

1. **Structural Problem in 50-Encounter Campaign:** With `10` encounters per era (`DUEL`, `TACTICAL_TRIAL`, `SIDE_CONTRACT`, `EVENT_PACT`, `ELITE`, `BOSS`), playing the identical stage-0 pitch/calm stem on every encounter would cause listener fatigue across 10 matches in one region.
2. **Legacy Stage-Idx Bug Risk:** `downpour_root.gd` previously tested `stage_idx >= 3` to detect boss battles; with 10 encounters (`0..9`), indices `3..8` would falsely trigger `bgm_boss_final` on ordinary duels! We update this cleanly to check `is_boss` (true ONLY at encounter `9` or explicit `stage_idx >= 3` on legacy 4-stage maps while preserving `verify_v043_player_experience.gd`).
3. **Weighted Non-Repeating Pool Design (`scripts/core/music_director.gd`):**
   - **Global Campaign Atlas:** `bgm_campaign_map` (primary), softly alternating with `bgm_battle_calm` on return visits so global map navigation never feels stale.
   - **Regional Maps (5 Eras):** Primary era theme (`era_antika`..`era_prohibicia`) at subtle `-9.5 dB` atmospheric bed (`pitch 0.94–0.98`) so entering each historical period immediately establishes its own sonic signature.
   - **Per-Encounter-Type Battle Mix Profiles:**
     - `DUEL`: Opens on era motif (`bgm_era*`), escalates on score/HP tension to `bgm_battle_epic`, then `bgm_boss_final` climax only on true danger (`>= 78%`).
     - `TACTICAL_TRIAL`: Opens on `bgm_battle_calm` (weighted rotation with era motif via non-repeating history buffer) for focused thinking, escalates cleanly to `bgm_era*` / `bgm_battle_epic`.
     - `SIDE_CONTRACT` / `EVENT_PACT`: Alternates weighted pool (`bgm_era*`, `bgm_battle_calm`, `bgm_lobby_znelka` tavern flavor for Bohemian/pact events) avoiding back-to-back repeats.
     - `ELITE`: Opens mid-intensity (`bgm_battle_epic` / `bgm_era*` rotated away from prior duel's track).
     - `BOSS` / `ACT_VI`: Reserves dramatic `bgm_boss_final.mp3` for Seal Guardians & The Unnamed Scribe.
4. **Audio Bus & Performance Integrity:**
   - All streams load lazily through `GameAudio` / cached `bgm_cache` on demand (zero upfront bulk decode spike).
   - Preserves `Master` (`AudioEffectLimiter` `<= -0.49 dB`), `Music`, `SFX`, `Ambience`, `UI`, window-focus pause, and `GameAudio.duck_bgm()`.


---

## 3. Implemented Architecture (`scripts/core/music_director.gd` + `scripts/downpour_root.gd`)

- Created `scripts/core/music_director.gd` (`class_name MusicDirector`) encoding all 11 verified `bgm_*.mp3` files plus `amb_tavern.wav` into `VERIFIED_BGM_PATHS` and `ERA_POOL_CONFIG`.
- Wired `_ensure_music_director()` into `scripts/downpour_root.gd`:
  - Global Atlas (`"map"`): delegates to `select_global_atlas_key()` (`bgm_campaign_map.mp3` alternating periodically with `bgm_battle_calm.mp3`).
  - Regional Maps (`"region"`): delegates to `select_region_map_key(active_region_era_id, true)` playing the era's signature motif and recording history so subsequent duels rotate cleanly.
  - Battles (`"battle"`): `_get_stage_bgm_remix_profile()` delegates to `select_battle_opening_key(era_id, encounter_type, is_boss, eff_idx)` with `HISTORY_LIMIT = 2` anti-repeat protection and `_current_battle_bgm_sig()` keyed on `encounter_idx`, preventing stage `3..8` encounters in the 10-encounter campaign from triggering boss music unless `is_boss == true` (preserving `verify_v043_player_experience.gd`'s legacy `stage_idx >= 3` invariant for backward compatibility).
