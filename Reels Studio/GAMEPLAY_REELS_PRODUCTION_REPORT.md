# LIALO — Gameplay-Only TikTok Reels Production Report

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Repository Commit Used for Recording:** `c2ed644ef0fac8764a02a2a96129c5985315dbff`  
**Corresponding Windows Build:** `build/windows/v0.5.0/LIALO.exe` (`901,528,296` bytes) / `LIALO.pck` (`792,199,436` bytes), **GitHub CI GREEN** ([Run 52518616399](https://github.com/sabyznys-afk/LIALO/actions/runs/52518616399), [Run 52525729728](https://github.com/sabyznys-afk/LIALO/actions/runs/52525729728)).  
**Date:** 2026-12-30

---

## 1. Non-Negotiable Visual Purity Guarantee

- **100% real moving gameplay footage** captured directly from the running **Godot `4.7.2.stable` OpenGL 3.3** `LIALO` game (`scenes/main.tscn`, Movie Maker `--write-movie`, zero editor chrome, isolated `LIALO_TEST_PROFILE_DIR`).
- **Zero Krea images, zero AI-generated images/video, zero stock footage, zero static Ken Burns slideshows, zero reuse of the previous 5 videos.**
- Every vertical fill background is a softly blurred, darkened live `split` of the **exact same moving gameplay clip**.
- Transparent typography overlays use `assets/fonts/LialoDisplay.ttf`, `assets/fonts/LialoBody.ttf`, and `assets/lobby/title_lialo.png` inside `Reels Studio/STYLE_SHEET.md` safe zones (`right >= 140px`, top/bottom safe bands).

---

## 2. Original Source Gameplay Recordings (`Reels Studio/raw videos/`)

| Raw Recording | Resolution / FPS | Duration | Size | Audio | Actual In-Game Actions Recorded |
|---|---|---:|---:|---|---|
| `raw_01_prsi_roguelike.mp4` | `1600×900`, `60 fps` | `34.20s` | `115.1 MB` | Native Godot `48 kHz` stereo | Rome regional 3D map → `rim_cassius` (`rim_centurion.glb`) battle → hand hover sweep → **`GULA:7`** Seven Curse + Shield shockwave → overhead `TABLE_ITEMS` + real Blood Oath sword click → **`GULA:E + CERVEN:E` (`combo=2`)** combo slam → **`GULA:9`** → **`PHASE 2: CROSS THE RUBICON`** ink-shatter VFX + real in-game card modal. |
| `raw_02_thirteen_eras.mp4` | `1600×900`, `30 fps` | `112.03s` | `195.9 MB` | Native Godot `48 kHz` stereo | Spinning 3D Earth globe → **10 real regional 3D maps** (`pravek_ua`, `antika`, `rim`, `vikings`, `inca`, `samurai`, `pacific`, `england_industrial`, `japan_1945`, `usa_2027`) → **10 real PBR opponent arenas** (all `fallback=false`: `prv_steppe_scout`, `opp_antika`, `rim_caesar`, `vikings_astrid_jarl`, `inca_yupanqui`, `samurai_kageyama`, `pacific_tama`, `england_engineer`, `japan_1945_keeper`, `usa_2027_horologist`) → return spinning 3D globe. |
| `raw_03_living_table.mp4` | `1600×900`, `60 fps` | `34.23s` | `109.0 MB` | Native Godot `48 kHz` stereo | Medieval Bohemia (`stredovek_karel`) duel → **`ZALUD:H`** card slam + `IGNIS (2×)` & `SHIELD REFLECTED` VFX → sweep to `TABLE_ITEMS` → **4 real timed `instant=false` Living Table 2.0 transitions at 1× runtime speed** (`stredovek → rim → vikings → samurai → usa_2027`) → sweep back to `CARDS` → **`ZALUD:8 + GULA:8` (`combo=2`)** slam on the transformed obsidian-slate table → closing shot. |

---

## 3. Final Exported Reels (`Reels Studio/export/`) & Measured QC

| Output File | Format | Duration | Size | Loudness (`I`) | True Peak | Visual & Video QC |
|---|---|---:|---:|---:|---:|---|
| `01_wait_this_is_prsi.mp4` | `1080×1920`, `30 fps`, H.264 / AAC `48 kHz` | `21.07s` | `24.06 MB` | `-13.4 LUFS` | **`-1.4 dBFS`** | **PASS** (`qc_contact.png` + watched) |
| `02_thirteen_eras_one_game.mp4` | `1080×1920`, `30 fps`, H.264 / AAC `48 kHz` | `24.80s` | `21.44 MB` | `-13.7 LUFS` | **`-3.2 dBFS`** | **PASS** (`qc_contact.png` + watched w/ audio) |
| `03_the_table_changes.mp4` | `1080×1920`, `30 fps`, H.264 / AAC `48 kHz` | `24.90s` | `23.31 MB` | `-13.3 LUFS` | **`-3.3 dBFS`** | **PASS** (`qc_contact.png` + watched w/ audio) |

*Note on pixel format metadata:* Source Godot MJPEG `.avi` frames carried full-range color metadata (`yuvj420p`), preserved by FFmpeg in the exported MP4 headers (standard H.264 baseline/main decoders play this cleanly across desktop and mobile).

---

## 4. Audio Sources, Mixing & Licensing Status

Every Reel mixes **real recorded native 48 kHz stereo Godot game audio** (card hover ticks, card slams, combo impacts, sword wager clicks, table ambience) cleanly underneath a beat-matched licensed music bed, normalized to `~-13.5 LUFS` / `<= -1.4 dBFS`. Clean **game-audio-only WAV stems** (`cml_game_audio_slot.wav`) are saved in each project folder for optional native TikTok Commercial Music Library replacement at upload time.

| Reel | Embedded Music Track | Source URL | License / Content ID |
|---|---|---|---|
| `01_wait_this_is_prsi.mp4` | *Cinematic Orchestral* — **AtlasAudio** (`56.17s+`) | https://pixabay.com/music/orchestral-cinematic-orchestral-635578/ | Pixabay Content License — **No Content ID notice shown** (cleared for TikTok/IG promo). |
| `02_thirteen_eras_one_game.mp4` | *Historical Cinematic Music* — **Tunetank** (`87.91s+`) | https://pixabay.com/music/epic-classical-historical-cinematic-music-348343/ | Pixabay Content License — **YouTube Content ID Registered** (cleared TikTok/IG; keep license doc for YT). |
| `03_the_table_changes.mp4` | *Phonk Hard Instrumental* — **Sub_Clair** (`60.65s+`) | https://pixabay.com/music/phonk-phonk-hard-instrumental-630140/ | Pixabay Content License (non-AI) — **YouTube Content ID Registered** (cleared TikTok/IG; keep license doc for YT). |

*TikTok Creative Center note:* `/music` redirected behind login and `/trends/hashtag` returned HTTP `500` during browser research; no gate was bypassed.

---

## 5. Known Limitations & Honest Notes

1. **Source Resolution Clamped by Desktop DPI:** `DisplayServer.window_set_size(1920, 1080)` clamped windowed capture to `1600×900` (still exact `16:9` and `~1.5×` supersampled relative to the `1080×608` foreground gameplay band in the vertical `1080×1920` export).
2. **Expansion Regional Map Visual Tier:** Inside `02_thirteen_eras_one_game.mp4` (`00:06–00:09`), the newly added `Inca`, `Pacific`, and `Industrial England` regional 3D maps visibly read as simpler stylized low-poly procedural geometry compared to Egypt and Rome's sculpted Nile/Tiber maps.
3. **HyperFrames / `.venv` Not Installed Locally:** `Reels Studio/.venv` (Whisper / Edge TTS) and global `hyperframes` CLI were not installed on this machine; composition, mixing, rendering, and QC used FFmpeg, FFprobe, and Pillow via `Reels Studio/scripts/render_gameplay_reels.py`. No voiceover narration was needed because gameplay + crisp woodcut captions carry each edit cleanly muted or unmuted.
4. **Local Binary Storage:** Raw recordings (`raw videos/*.mp4`), final exports (`export/*.mp4`), and `cml_game_audio_slot.wav` stems remain preserved locally on disk and excluded from Git via existing `.gitignore` rules.
