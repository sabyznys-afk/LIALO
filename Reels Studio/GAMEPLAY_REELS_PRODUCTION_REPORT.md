# LIALO — Gameplay-Only TikTok Reels Production Report (v2 Corrected)

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Repository Commit Used for Game Fixes & Capture:** `7287afc` (refreshing build manifest over game fixes in `fd54fb3`; base captures also verified from `c2ed644`)  
**Corresponding Re-Exported Windows Build:** `build/windows/v0.5.0/LIALO.exe` (`888,882,968` bytes / `847.70 MB`) & `LIALO.pck` (`779,554,060` bytes / `743.44 MB`), **GitHub CI GREEN** ([Run 52736751030](https://github.com/sabyznys-afk/LIALO/actions/runs/52736751030)).  
**Date:** 2026-12-30

---

## 1. Non-Negotiable Visual Purity & Archived Krea Workflow

- **100% real moving gameplay footage** captured directly from the running **Godot `4.7.2.stable` OpenGL 3.3** `LIALO` game (`scenes/main.tscn`, Movie Maker `--write-movie`, zero editor chrome, isolated `LIALO_TEST_PROFILE_DIR`).
- **Zero Krea images, zero AI-generated images/video, zero stock footage, zero static Ken Burns slideshows, zero reuse of the earlier Krea videos.**
- Previous Krea-based marketing scripts and projects have been archived cleanly to `marketing/tiktok/milestone_2/_archived_krea_workflow/` with [`ARCHIVED_SUPERSEDED.md`](../marketing/tiktok/milestone_2/ARCHIVED_SUPERSEDED.md) so they cannot be mistaken for the canonical `Reels Studio/` workflow.
- Every vertical fill background is a softly blurred, darkened live `split` of the **exact same moving gameplay clip**.
- Typography overlays use `assets/fonts/LialoDisplay.ttf`, `assets/fonts/LialoBody.ttf`, and `assets/lobby/title_lialo.png` (ASCII `TO` used instead of Unicode `→`, which `LialoDisplay.ttf` lacks).

---

## 2. Dynamic Mobile-First Framing Presets (`render_gameplay_reels.py`)

Replaced the previous narrow fixed `608px` strip with content-aware dynamic framing + strict `yuv420p` (`tv` range):

| Preset | Foreground Band (`W × H`, `y`) | Used For |
|---|---|---|
| `closeup` | `1080 × 960` (`y=450`, **50% screen height**) | Flying card slams, hand fan interactions, combo VFX, bespoke PBR opponent busts |
| `table` | `1080 × 900` (`y=480`) | Uninterrupted 1× Living Table 2.0 transitions, props & wager anchors |
| `wide` | `1080 × 740` (`y=550`) | Spinning 3D Earth globe, full 3D regional maps, relic-on-table toast |
| `ui` | `1080 × 608` (`y=612`, exact `16:9` uncropped) | Crossroads Peddler 3D Relic Shop (`ON TABLE`) & Victory Summary overlay |

---

## 3. Source Gameplay Recordings (`Reels Studio/raw videos/`, gitignored)

| Raw Recording | Resolution / FPS | Duration | Size | Actual In-Game Actions Recorded |
|---|---|---:|---:|---|
| `raw_01_prsi_roguelike.mp4` | `1600×900`, `60 fps` | `34.20s` | `109.76 MB` | Rome regional 3D map → `rim_cassius` (`rim_centurion.glb`) battle → hand hover sweep → `GULA:7` slam → 2-card combo slam → `PHASE 2: CROSS THE RUBICON` VFX. |
| `raw_01_roguelike_progression.mp4` | `1600×900`, `60 fps` | `13.85s` | `26.20 MB` | Live Rome battle → **real Crossroads Peddler 3D Relic Shop** (`ROUND 1`, `120–135 Florins`, 3 real 3D Relic offers) → purchasing left Relic (`ON TABLE` state!) → live battle table with purchased Relic glowing → **real `✦ VICTORY! ✦` Summary & Spoils overlay**. |
| `raw_02_thirteen_eras.mp4` | `1600×900`, `30 fps` | `112.03s` | `186.85 MB` | Spinning 3D Earth globe → 10 regional 3D maps → 10 bespoke PBR opponent arenas (`fallback=false`). |
| `raw_02_missing_and_upgraded.mp4` | `1600×900`, `30 fps` | `27.43s` | `31.91 MB` | **3 previously missing campaigns** (`stredovek`, `objavy`, `prohibicia` maps + `fallback=false` PBR battles `stredovek_karel`, `objavy_anne_bonny`, `prohibicia_capone`) + all 7 upgraded expansion 3D maps from `fd54fb3` (`vikings`, `inca`, `samurai`, `pacific`, `england_industrial`, `japan_1945`, `usa_2027`). |
| `raw_03_living_table.mp4` | `1600×900`, `60 fps` | `34.23s` | `103.99 MB` | Medieval Bohemia duel → `ZALUD:H` slam & shockwave → **4 real timed `instant=false` Living Table 2.0 transitions at 1× runtime speed** (`stredovek → rim → vikings → samurai → usa_2027`) → 2-card combo slam on obsidian table. |

---

## 4. Final Exported Reels (`Reels Studio/export/`, gitignored) — Verified Specs & SHA-256

| Output File | Format | Duration | Size | Loudness (`I`) | True Peak | SHA-256 | End-to-End Watch QC |
|---|---|---:|---:|---:|---:|---|---|
| `01_wait_this_is_prsi.mp4` | `1080×1920`, `30 fps`, H.264 `yuv420p tv` / AAC `48 kHz 2ch` | `20.55s` | `23,406,625 B` | `-13.5 LUFS` | `-1.4 dBFS` | `708AF57BA351EC6718E0D4B9716F999305284D7EF5D9112ECFC0A9CA7BD99AF3` | **PASS** (watched w/ audio; Peddler Shop & Victory Summary uncropped) |
| `02_thirteen_eras_one_game.mp4` | `1080×1920`, `30 fps`, H.264 `yuv420p tv` / AAC `48 kHz 2ch` | `27.93s` | `34,117,881 B` | `-14.1 LUFS` | `-2.5 dBFS` | `7B8E4A5BF6E2BCC179803EE5C50CD7D750DFCF9A284FB34AD6782C5C03C1C77C` | **PASS** (watched w/ audio; all 13/13 campaigns verified, clean cuts) |
| `03_the_table_changes.mp4` | `1080×1920`, `30 fps`, H.264 `yuv420p tv` / AAC `48 kHz 2ch` | `23.82s` | `29,183,851 B` | `-13.3 LUFS` | `-2.6 dBFS` | `2ADE0F0A4153B45B45438B3E682A96490E6286AE73CD5C7EF5EBCAA137C39146` | **PASS** (watched w/ audio; all 4 1× table transitions & props uncropped) |

---

## 5. Exact 13-Campaign Verification Table — `02_thirteen_eras_one_game.mp4`

| Time | # | Campaign | Visual Shown On Screen | Source Clip |
|---:|---|---|---|
| `00:00–00:01` | — | Intro | Spinning real 3D campaign globe | `raw_02_thirteen_eras.mp4` |
| `00:02` | `01/13` | Prehistoric Ukraine (`pravek_ua`) | *Elder Bone Carver* (`prv_steppe_scout`) cave arena | `raw_02_thirteen_eras.mp4` |
| `00:03–00:04` | `02/13` | Ancient Egypt (`antika`) | *Pharaoh Ramesses* (`opp_antika`) temple arena | `raw_02_thirteen_eras.mp4` |
| `00:05–00:06` | `03/13` | Roman Empire (`rim`) | *Julius Caesar* (`rim_caesar`) senate arena | `raw_02_thirteen_eras.mp4` |
| `00:07–00:08` | `04/13` | Viking Fjords (`vikings`) | Upgraded fjord 3D map + *Astrid Jarl* (`vikings_astrid_jarl`) | `raw_02_missing_and_upgraded.mp4` + `raw_02_thirteen_eras.mp4` |
| `00:09–00:11` | `05/13` | Medieval Bohemia (`stredovek`) | **NEW:** Bohemia castle 3D map + *King Charles IV* (`stredovek_karel`) | `raw_02_missing_and_upgraded.mp4` |
| `00:12–00:13` | `06/13` | Age of Discovery (`objavy`) | **NEW:** Caribbean galleon 3D map + *Anne Bonny* (`objavy_anne_bonny`) | `raw_02_missing_and_upgraded.mp4` |
| `00:14–00:15` | `07/13` | Inca Empire (`inca`) | *Yupanqui* (`inca_yupanqui`) temple arena | `raw_02_thirteen_eras.mp4` |
| `00:16` | `08/13` | Samurai Japan (`samurai`) | *Kageyama* (`samurai_kageyama`) dojo arena | `raw_02_thirteen_eras.mp4` |
| `00:17–00:18` | `09/13` | Pacific Sanctuary (`pacific`) | *Tama* (`pacific_tama`) bespoke PBR bust | `raw_02_thirteen_eras.mp4` |
| `00:19` | `10/13` | Industrial England (`england_industrial`) | *The Engineer* (`england_engineer`) bespoke PBR bust | `raw_02_thirteen_eras.mp4` |
| `00:20–00:22` | `11/13` | Prohibition 1929 (`prohibicia`) | **NEW:** Chicago midnight 3D map + *Al Capone* (`prohibicia_capone`) | `raw_02_missing_and_upgraded.mp4` |
| `00:23` | `12/13` | Japan 1945 (`japan_1945`) | Upgraded indigo-slate cove 3D map | `raw_02_missing_and_upgraded.mp4` |
| `00:24` | `13/13` | USA 2027 (`usa_2027`) | *The Horologist* (`usa_2027_horologist`) Observatory-Temple | `raw_02_thirteen_eras.mp4` |
| `00:25–00:27` | — | Outro | Return spinning 3D globe + `LIALO` emblem | `raw_02_thirteen_eras.mp4` |

---

## 6. Audio Sources, Mixing & Licensing Status

Native `48 kHz` stereo Godot game audio is mixed underneath each beat-matched music bed, normalized to `~-13.5 LUFS` / `<= -1.4 dBFS`. Clean **game-audio-only WAV stems** (`cml_game_audio_slot.wav`) remain inside each project folder for optional native TikTok Commercial Music Library replacement.

| Reel | Embedded Music Track | Source URL | License / Content ID |
|---|---|---|---|
| `01_wait_this_is_prsi.mp4` | *Cinematic Orchestral* — **AtlasAudio** (`56.17s+`) | https://pixabay.com/music/orchestral-cinematic-orchestral-635578/ | Pixabay Content License — **No Content ID notice shown**. |
| `02_thirteen_eras_one_game.mp4` | *Historical Cinematic Music* — **Tunetank** (`87.91s+`) | https://pixabay.com/music/epic-classical-historical-cinematic-music-348343/ | Pixabay Content License — **YouTube Content ID Registered** (cleared TikTok/IG). |
| `03_the_table_changes.mp4` | *Phonk Hard Instrumental* — **Sub_Clair** (`60.65s+`) | https://pixabay.com/music/phonk-phonk-hard-instrumental-630140/ | Pixabay Content License (non-AI) — **YouTube Content ID Registered** (cleared TikTok/IG). |

---

## 7. Known Limitations & Honest Notes

1. **Source Resolution Clamped by Desktop DPI:** `DisplayServer.window_set_size(1920, 1080)` clamped windowed capture to `1600×900` (`16:9`). In `closeup` (`960px` high) and `table` (`900px` high) shots, height is near-native/supersampled and cleanly centers on the opponent, pile, fanned hand, and props.
2. **Expansion Regional Map Visual Tier:** The 6 expansion 3D regional maps (including `japan_1945` shown at `00:23` in Reel 02) now carry bespoke era terrain palettes, HUD titles, and sculpted Blender landmark kits (`fd54fb3`), though they remain simpler in organic terrain geometry than Egypt, Rome, and Medieval Bohemia's custom handcrafted maps.
3. **HyperFrames / `.venv` Not Installed Locally:** `Reels Studio/.venv` and global `hyperframes` CLI are not installed on this workstation; rendering, audio mixing, contact sheets, and QC ran cleanly via FFmpeg, FFprobe, and Pillow in `Reels Studio/scripts/render_gameplay_reels.py`.
4. **Exit Leak Warnings in Diagnostic Capture:** Closing Godot immediately after cycling 10 regional 3D maps in one capture session logged `276 ObjectDB instances` / GLES3 resource leak warnings at exit (`SUPP02_GODOT_EXIT=0`; not observed as gameplay errors, logged as a minor cleanup backlog item).
5. **Human Playtesting Still Pending:** Automated headless suites, live CI Run `52736751030`, 10s OpenGL 3.3 smoke launch, and end-to-end video watching all passed; real human foreground playtesting of the re-exported `build/windows/v0.5.0/LIALO.exe` remains open.
6. **Local Binary Storage:** Raw recordings (`raw videos/*.mp4`), final exports (`export/*.mp4`), `cml_game_audio_slot.wav`, and `qc_contact.png` stay preserved locally on disk and excluded from Git.
