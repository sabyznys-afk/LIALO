# LIALO Milestone 2 — TikTok Promotional Video Production Reports

**Studio:** Fujira Studios  
**Branch:** `feat/major-content-expansion`  
**Output Directory:** `marketing/tiktok/milestone_2/`  
**Date:** 2026-12-29  
**Music & Licensing Companion:** [`MUSIC_RESEARCH_AND_LICENSING_REPORT.md`](MUSIC_RESEARCH_AND_LICENSING_REPORT.md)

---

## 1. Shared Export & Mastering Settings

| Parameter | Value |
|---|---|
| Resolution / Aspect | `1080 × 1920` (vertical `9:16`) |
| Frame Rate | `30 fps` (`30/1`) |
| Video Codec / Pixel Format | `H.264` (`libx264`, `-preset veryfast`, `-crf 19`, `yuv420p`, `+faststart`) |
| Audio Codec | `AAC-LC`, `192 kbps`, `48 kHz` stereo |
| Loudness Target | `-14 LUFS` integrated, True Peak `≤ -1.0 dBTP` (EBU R128 `loudnorm` / `V05` `-2.2 dB` headroom remux) |
| Typography & Safe Zones | `LialoDisplay.ttf` & `LialoBody.ttf` (dark ink stroke + offset shadow, centered inside TikTok safe area; readable muted) |
| Brand End-Card | `assets/lobby/title_lialo.png` + tagline + Fujira Studios CTA |
| Editable Projects | `projects/video_01..05/{beat_analysis.json,timeline.json}` + `scripts/{analyze_beats.py,render_tiktok_videos.py}` |
| TikTok CML SFX-Only Stems | `audio_stems/01..05_tiktok_cml_sfx_slot.wav` (`48 kHz`, `16-bit PCM`, stereo) |
| Cover Thumbnails | `thumbnails/01..05_thumb.png` (`1080 × 1920`) |

---

## 2. Final `ffprobe` & `ebur128` QC Verification Table (ALL 5 PASS)

| Video File | Spec | Duration | Size | Loudness (`I`) | True Peak | Cin. + Motion | Real Gameplay | Visual QC |
|---|---|---:|---:|---:|---:|---:|---:|---|
| `01_history_is_your_playing_field.mp4` | `1080×1920` 30fps H.264 / AAC 48k | `21.5s` | `11.74 MB` | `-13.4 LUFS` | **`-1.2 dBFS`** | `59.1%` (`12.7s`) | `40.9%` (`8.8s`) | **PASS** (`qc/01_contact.png`) |
| `02_13_eras_one_table.mp4` | `1080×1920` 30fps H.264 / AAC 48k | `23.4s` | `13.21 MB` | `-13.8 LUFS` | **`-4.5 dBFS`** | `71.8%` (`16.8s`) | `28.2%` (`6.6s`) | **PASS** (`qc/02_contact.png`) |
| `03_meet_your_opponent.mp4` | `1080×1920` 30fps H.264 / AAC 48k | `20.6s` | `9.61 MB` | `-13.2 LUFS` | **`-3.7 dBFS`** | `50.0%` (`10.3s`) | `50.0%` (`10.3s`) | **PASS** (`qc/03_contact.png`) |
| `04_the_table_remembers.mp4` | `1080×1920` 30fps H.264 / AAC 48k | `21.6s` | `9.67 MB` | `-13.8 LUFS` | **`-1.1 dBFS`** | `64.8%` (`14.0s`) | `35.2%` (`7.6s`) | **PASS** (`qc/04_contact.png`) |
| `05_one_more_round.mp4` | `1080×1920` 30fps H.264 / AAC 48k | `21.6s` | `9.60 MB` | `-14.8 LUFS` | **`-2.6 dBFS`** | `62.5%` (`13.5s`) | `37.5%` (`8.1s`) | **PASS** (`qc/05_contact.png`) |

*Average ratio across all 5 videos: **61.6% original Krea 9:16 + motion graphics / 38.4% real OpenGL 3.3 gameplay**.*  
*Thumbnails (`01..05_thumb.png`): all 5 visually inspected via `read_file` — crisp Woodcut Renaissance composition, zero clipping or pseudo-text.*

---

## 3. Asset Provenance & Credit Ledger

- **Original Krea 9:16 Cinematic Stills (12 PNGs):** Generated via native Krea.ai browser interface (`Nano Banana 3`, `9:16`, `2K`, `PNG`). Credits: **`10,383 → 9,804`** (**`579` spent**). Exact CDN URLs & prompts logged in [`krea_assets/MANIFEST.json`](krea_assets/MANIFEST.json). Zero pseudo-text or broken hands observed on `krea_assets_contact.png`.
- **Authentic OpenGL 3.3 Gameplay Clips (5 standalone MP4s preserved locally in `gameplay_clips/`):**
  - `clip_globe_spin.mp4` (90 frames, 3D world globe)
  - `clip_region_maps.mp4` (112 frames, showcase regions: `pravek_ua`, `antika`, `rim`, `vikings`)
  - `clip_opponents_3d.mp4` (132 frames, forward duel reveals: `pravek_ua`, `antika`, `vikings`, `pacific_tama`, `england_engineer`, `japan_1945_keeper`)
  - `clip_living_table_morph.mp4` (128 frames, real timed `instant=false` `stredovek → rim → vikings → samurai → usa_2027` transition)
  - `clip_card_battle.mp4` (75 frames, live duel frame)
- **Audio & SFX Provenance:**
  - Embedded music: Pixabay IDs `635578` (V01), `348343` (V02), `630140` (V03); first-party LIALO studio stems `bgm_comic_global_opening.mp3` (V04) & `bgm_boss_final.mp3` (V05).
  - Layered native LIALO SFX from `assets/audio/` (`sfx_card_slam`, `sfx_anim_combo_slam`, `sfx_anim_sword_unsheathe`, `sfx_anim_sword_slash`, `sfx_anim_sword_cleave`, `sfx_anim_parry_clang`, `sfx_comic_whoosh`, `sfx_comic_shing`, `sfx_comic_seal_crack`, `sfx_comic_ink_brush`, `sfx_comic_wooden_slam`, `sfx_card_ace_strike`, `sfx_card_shuffle`, `sfx_power_chronos_shift/impact`, `sfx_power_storm_impact`, `sfx_bankai_ignite`, `sfx_overcharge_warn`, `sfx_relic_soul_bell`) plus NumPy-synthesized risers & sub-bass drops.

---

## 4. Per-Video Scripts & Shot Lists

### Video 01 — *"History Is Your Playing Field"* (`21.5s`, Drop at `7.13s`)
- `0.0–2.4s`: Krea `v01_hook_hand_card.png` — *"HISTORY ISN'T WRITTEN."* + `sfx_card_slam`
- `2.4–4.7s`: Krea `v01_viking_longship.png` — *"IT'S PLAYED. / NORDIC FJORDS"*
- `4.7–7.1s`: Krea `v01_roman_arena.png` — *"ACROSS EMPIRES / ANCIENT ROME"* + riser
- `7.1–9.7s` (**DROP**): Real gameplay `clip_globe_spin.mp4` — *"13 HISTORICAL ERAS / ONE WORLD"* + sub-drop + `sfx_anim_combo_slam`
- `9.7–12.0s`: Krea `v01_samurai_temple_rain.png` — *"EVERY DUEL / EDO JAPAN"*
- `12.0–15.4s`: Real gameplay `clip_living_table_morph.mp4` — *"ONE LIVING TABLE / REAL-TIME TRANSITIONS"*
- `15.4–18.2s`: Real gameplay `clip_card_battle.mp4` — *"ROGUELIKE PRSI / COMBO • RELICS • BETRAYAL"*
- `18.2–21.5s`: End-card (`title_lialo.png`) — *"HISTORY ISN'T WRITTEN. IT'S PLAYED."* / *"13 ERAS • ONE LIVING TABLE"*

### Video 02 — *"13 Eras. One Table."* (`23.4s`, Drop at `5.39s`)
- `0.0–2.0s`: Krea `v02_prehistoric_mammoth_hearth.png` — *"PREHISTORIC UKRAINE"*
- `2.0–3.8s`: Krea `v02_egypt_obelisk_dusk.png` — *"ANCIENT EGYPT"*
- `3.8–5.4s`: Krea `v01_roman_arena.png` — *"ROMAN EMPIRE"* + riser
- `5.4–9.6s` (**DROP**): Real gameplay `clip_region_maps.mp4` — *"EXPLORE EVERY ERA / PREHISTORIC • EGYPT • ROME • VIKINGS"*
- `9.6–11.1s`: Krea `v01_viking_longship.png` — *"VIKING FJORDS"*
- `11.1–12.8s`: Krea `v02_inca_andes_sun.png` — *"INCA EMPIRE"*
- `12.8–14.4s`: Krea `v01_samurai_temple_rain.png` — *"SAMURAI JAPAN"*
- `14.4–16.1s`: Krea `v02_england_industrial_fog.png` — *"INDUSTRIAL ENGLAND"*
- `16.1–17.8s`: Krea `v02_usa_2027_observatory.png` — *"USA 2027 / THE OBSERVATORY"*
- `17.8–20.2s`: Real gameplay `clip_living_table_morph.mp4` — *"ONE TABLE / 13 IDENTITIES"*
- `20.2–23.4s`: End-card — *"13 ERAS. DIFFERENT WORLDS. ONE TABLE."*

### Video 03 — *"Meet Your Opponent"* (`20.6s`, Drop at `7.13s`)
- `0.0–2.1s`: Krea `v03_challenger_backdrop.png` — *"EVERY ERA / HAS ITS LEGENDS"*
- `2.1–3.7s`: Krea `v02_prehistoric_mammoth_hearth.png` — *"OUTPLAY / ANCIENT ELDERS"*
- `3.7–5.3s`: Krea `v01_roman_arena.png` — *"OUTSMART / IMPERIAL RULERS"*
- `5.3–7.1s`: Krea `v02_england_industrial_fog.png` — *"SURVIVE / MASTERMINDS"* + riser
- `7.1–14.3s` (**DROP**): Real gameplay `clip_opponents_3d.mp4` — *"FACE THE CHALLENGERS"* (forward 3D reveals)
- `14.3–17.4s`: Real gameplay `clip_card_battle.mp4` — *"EVERY HAND MATTERS"*
- `17.4–20.6s`: End-card — *"EVERY ERA HAS ITS LEGENDS. EVERY LEGEND, A CHALLENGER."* / *"15 BESPOKE 3D OPPONENTS"*

### Video 04 — *"The Table Remembers"* (`21.6s`, Drop at `7.50s`)
- `0.0–3.2s`: Krea `v04_living_table_macro.png` — *"THE WORLD CHANGES. / 54 CAMPAIGN PROPS"*
- `3.2–5.4s`: Krea `v01_hook_hand_card.png` — *"EVERY SEAL. / EVERY RELIC."*
- `5.4–7.5s`: Krea `v02_usa_2027_observatory.png` — *"EVERY ERA. / LEAVE ITS MARK"* + riser
- `7.5–15.1s` (**DROP**): Real gameplay `clip_living_table_morph.mp4` — *"THE TABLE REMEMBERS. / ROME → VIKINGS → SAMURAI → 2027"*
- `15.1–18.3s`: Krea `v04_living_table_macro.png` — *"13 WAGER ANCHORS / SMOOTH MATERIAL CROSSFADES"*
- `18.3–21.6s`: End-card — *"THE WORLD CHANGES. THE TABLE REMEMBERS."* / *"LIVING TABLE 2.0"*

### Video 05 — *"One More Round"* (`21.6s`, Drop at `7.43s`)
- `0.0–3.0s`: Krea `v05_tense_match_duel.png` — *"ONE MORE MATCH. / THE CANDLE BURNS LOW"*
- `3.0–5.3s`: Krea `v01_hook_hand_card.png` — *"ONE MORE DECISION. / BET EVERYTHING"*
- `5.3–7.4s`: Krea `v03_challenger_backdrop.png` — *"ONE BAD DRAW... / CHANGES HISTORY"* + riser
- `7.4–12.2s` (**DROP**): Real gameplay `clip_card_battle.mp4` — *"STRIKE THE COMBO / IGNIS • RELICS • BLOOD OATH"*
- `12.2–15.5s`: Real gameplay `clip_opponents_3d.mp4` — *"NO SECOND CHANCES / BREAK THEIR SEAL"*
- `15.5–18.4s`: Krea `v05_tense_match_duel.png` — *"ONE MORE RUN."*
- `18.4–21.6s`: End-card — *"ONE MORE MATCH. ONE MORE DECISION. ONE MORE RUN."* / *"LIALO — OUT IN EARLY DEV"*

---

## 5. Honest Production Notes
- All 5 videos use **real recorded OpenGL 3.3 LIALO gameplay** wrapped inside walnut-and-gold woodcut frames (zero fake gameplay claims).
- In `03_meet_your_opponent.mp4`, the gameplay segment includes brief camera settling right as the duel switches from `pravek_ua` into `antika`, visible in frame 3 of `qc/03_contact.png`.
- Large rendered binaries (`*.mp4`, `audio_stems/*.wav`, `audio_sources/*.mp3`, `krea_assets/*.png`, `qc/`) remain preserved locally on disk and excluded from Git via `.gitignore`.
