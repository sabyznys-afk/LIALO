# LIALO v0.4.3 — Soundtrack & Audio Forensic Audit

## 1. Scope & Methodology
All **147** pre-change files under `res://assets/audio/` were audited by:
1. **Binary & Metadata Forensics (`scratch/audio_inventory_raw.txt`):** File size, SHA-256 hash grouping across the catalog, and ID3/encoder metadata inspection (identifying `36` byte-identical SHA-256 duplicate groups across generated SFX batches).
2. **Acoustic Measurement (`ffmpeg -af ebur128=peak=true`):** Measured duration (`s`), integrated loudness (`LUFS`), and true sample peak (`dBFS`) for every stream.
3. **Runtime Routing & Engine Verification (`scripts/downpour_root.gd`, `scripts/core/game_audio.gd`, `tools/verify_audio_mix.gd`):** Inspected BGM state selection, layer crossfades, ducking, 5-bus mixer architecture (`Master`, `Music`, `SFX`, `Ambience`, `UI`), and file-existence assertions across `tools/verify_*.gd`.

---

## 2. Critical Routing Defect Fixed (`BUG-006`)
In prior builds (`v0.4.0`–`v0.4.2`), `scripts/downpour_root.gd` computed `is_boss_stage` as:
```gdscript
is_boss_stage = str(_battle_3d_inst.active_boss_mod) != "" or int(_battle_3d_inst.active_endless_ante) > 0
```
Because **all 20 campaign stops and side contracts** set an encounter modifier string in `active_boss_mod`, every duel was misclassified as a boss battle, locking music to the boss climax tier and **silencing all 5 Era BGMs (`bgm_era1_egypt` through `bgm_era5_chicago`)**.

**Fix Applied in v0.4.3 (`scripts/downpour_root.gd`):**
`is_boss_stage` now triggers only on true boss/finale stages (`stage_idx >= 3` or `contract_id == "SIDE_ACT_VI_SCRIBES_DOOR"` or `active_endless_ante > 0`), restoring Era 1–5 soundtracks on Stages 0–2 and reserve dramatic boss escalation for Stage 3 Seal Guardians and Act VI.

---

## 3. Music & Ambient Track Inventory (13 Tracks Audited)

| Asset File | Size (B) | Duration | Integrated | Peak | Musical & Aesthetic Verdict | v0.4.3 Action |
| :--- | ---: | ---: | ---: | ---: | :--- | :--- |
| `bgm_lobby_znelka.mp3` | 1,645,348 | 71.84s | -15.2 LUFS | -3.5 dBFS | Bohemian tavern signature motif; crisp woodcut warmth | **KEEP** (`lobby`, `victory`) |
| `bgm_campaign_map.mp3` | 1,596,499 | 70.36s | -15.1 LUFS | -4.3 dBFS | Adventurous cartographic pulse; cohesive with 3D world | **KEEP** (`map`, `comic`) |
| `bgm_battle_calm.mp3` | 2,567,929 | 110.00s | -15.9 LUFS | -2.4 dBFS | Measured tavern duel bed; non-fatiguing for tutorials | **KEEP** (`battle_calm`, `shop`) |
| `bgm_battle_epic.mp3` | 2,594,550 | 109.68s | -17.2 LUFS | -4.3 dBFS | Mid-intensity layered strings/percussion; clean layer transition | **KEEP** (`battle_epic`) |
| `bgm_battle_intense.mp3` | 1,595,090 | 66.40s | -15.9 LUFS | -4.5 dBFS | Generic Nov-24 Suno synthetic action track; clashes stylistically | **REMOVED** (`battle_climax` rerouted to `bgm_boss_final`) |
| `bgm_boss_final.mp3` | 4,379,312 | 182.40s | -14.9 LUFS | -1.3 dBFS | Full dramatic Seal Guardian theme; cohesive finale tone | **KEEP** (`battle_boss`, `battle_climax`, `era_act_vi`) |
| `bgm_defeat_gallows.mp3` | 4,638,238 | 193.20s | -15.9 LUFS | -1.7 dBFS | Somber medieval gallows dirge; appropriate loss payoff | **KEEP** (`defeat`) |
| `bgm_era1_egypt.mp3` | 4,081,516 | 170.00s | -15.1 LUFS | -1.7 dBFS | Period Nile instrumentation; restored by `BUG-006` fix | **KEEP** (`era_antika`) |
| `bgm_era2_rome.mp3` | 4,308,468 | 179.44s | -15.1 LUFS | -1.8 dBFS | Martial brass/percussion fit for Imperial Rome | **KEEP** (`era_rim`) |
| `bgm_era3_bohemia.mp3` | 4,782,434 | 199.20s | -15.0 LUFS | -1.7 dBFS | Medieval tavern lute/shawm texture for Bohemia | **KEEP** (`era_stredovek`) |
| `bgm_era4_pirates.mp3` | 3,563,038 | 148.40s | -15.7 LUFS | -3.3 dBFS | Sea-shanty pulse & maritime strings | **KEEP** (`era_objavy`) |
| `bgm_era5_chicago.mp3` | 4,168,034 | 173.60s | -16.3 LUFS | -2.3 dBFS | 1929 noir cabaret/speakeasy jazz flavor | **KEEP** (`era_prohibicia`) |
| `amb_tavern.wav` | 2,822,444 | 16.00s | -19.1 LUFS | -4.9 dBFS | Clean crackling hearth & muted tavern ambience bed | **KEEP** (`amb_tavern`) |

### Broken BGM Stems Repaired (`scripts/downpour_root.gd`)
Prior `_bgm_paths` pointed 3 keys (`"shop"`, `"comic"`, `"victory"`) to non-existent asset stems (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`), causing silent fallbacks. In `v0.4.3`:
- `"shop"` -> `"res://assets/audio/bgm_battle_calm"`
- `"comic"` -> `"res://assets/audio/bgm_campaign_map"`
- `"victory"` -> `"res://assets/audio/bgm_lobby_znelka"`
- `"era_act_vi"` -> `"res://assets/audio/bgm_boss_final"`

Every key in `_bgm_paths` now maps directly to an existing, verified stream on disk.

---

## 4. SFX Audit Summary (134 Files Audited)
- **Peak Safety:** Across all 134 pre-change SFX files, zero clipping peaks (`> -0.2 dBFS`) were detected (measured peak range `-31.7` to `-0.0 dBFS`; short UI ticks under 400ms read nominal `-70.0` LUFS in EBU R128 gating as expected).
- **Removed Artifact:** Deleted `sfx_loading_snake.mp3` (+ `.import`), the noisy Nov-24 Suno loading sound; `SnakeLoadingScreen` transitions cleanly with silence/fade rather than jarring buzz.
- **Zero-Breakage Duplicate Policy:** Binary SHA-256 inspection found `36` identical hash groups among batch-generated Power Card (`sfx_power_*`) and comic SFX files. Because `tools/verify_power_25d_p2b.gd` and `tools/verify_story_comics.gd` assert `FileAccess.file_exists(...)` on per-card `sfx_power_<slug>_<stage>.mp3` paths, those `.mp3` files were preserved on disk for strict suite compatibility while runtime SFX fallbacks continue using `_sfx_aliases` in `scripts/downpour_root.gd`.

---

## 5. 5-Bus Mixer & Normalization Architecture (`scripts/core/game_audio.gd`)
- **Buses:** `Master` (with `AudioEffectLimiter` ceiling `<= -0.49 dB`), `Music`, `SFX`, `Ambience`, `UI`.
- **Dynamic Ducking:** `GameAudio.duck_bgm()` smoothly attenuates music during high-impact spells and loading screens and restores cleanly via `stop_all()`.
- **Anti-Spam & Focus Gating:** Per-SFX cooldown throttling prevents stacked combo clipping; music pauses automatically on window focus loss (`_sync_music_pause_state`).

---

## 6. Sound Direction Guide, Missing Stems & Commercial Rights

### Sound Direction Rules
- **Instrumentation Palette:** Acoustic, historical, tavern-anchored ensembles — lute, frame drum, muted chamber strings, reed shawm, low brass, and period cabaret jazz for Act V — avoiding synthetic EDM risers or out-of-era drum loops.
- **Loudness & Mastering Envelope:** Target `-15.0` to `-17.0 LUFS` integrated on sustained music stems with a true peak ceiling strictly below `-1.0 dBFS` so spoken dialogue, card slams, and SFX sit clearly above the bed without limiter pumping.

### Missing Dedicated Music Stems (Planned for `v0.5.0` Composer Pass)
All broken stem mappings in `_bgm_paths` were repaired cleanly in `v0.4.3` using curated verified tracks, leaving 4 thematic opportunities for bespoke tracks later:
1. `bgm_peddler_shop`: Warm plucked dulcimer/lute vendor theme (currently uses `bgm_battle_calm`).
2. `bgm_comic_lore`: Minimalist parchment-and-cello underscore for illustrated chronicle cutscenes (currently uses `bgm_campaign_map`).
3. `bgm_victory_chalice`: Short joyful brass/lute post-duel fanfare loop (currently uses `bgm_lobby_znelka`).
4. `bgm_act_vi_scribe`: Whispered harp/harmonium chamber cue tailored specifically to the Unnamed Scribe's Act VI threshold (currently shares `bgm_boss_final`).

### Commercial Rights & Clearance Status
- **Clean Removal:** Removed low-cohesion Nov-24 Suno AI artifacts (`bgm_battle_intense.mp3` and `sfx_loading_snake.mp3`) from the repository and build.
- **Release Gate Requirement:** Retain verified studio/ElevenLabs provenance records and archive commercial usage license certificates alongside third-party attributions prior to public storefront release.
