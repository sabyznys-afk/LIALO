# LIALO Milestone 2 — Trending Epic TikTok Music Research & Licensing Report

**Project:** LIALO (*Fujira Studios*) — Historical *Prší* Roguelike & Deckbuilder  
**Branch:** `feat/major-content-expansion`  
**Date:** 2026-12-29  
**Scope:** 5 original vertical (9:16, `1080×1920`, 30 fps) promotional TikTok videos (`marketing/tiktok/milestone_2/`)

---

## 1. Native Browser Research Methodology & Honest Platform Findings

All music discovery and verification were performed through the native browser without bypassing login walls, CAPTCHAs, or anti-bot checks, and without using third-party MP3 rippers.

- **TikTok Creative Center (`ads.tiktok.com`):**
  - `/music` redirected directly to a TikTok login gate.
  - `/trends/hashtag` returned HTTP `500` without authentication.
  - **Action taken:** Stopped honestly without bypassing any gate. For publishers who wish to swap in trending TikTok Commercial Music Library (CML) audio natively inside TikTok at upload time, **clean SFX-only audio stems** (`audio_stems/01..05_tiktok_cml_sfx_slot.wav`, matching each video's exact timeline and drop timing) are exported alongside every rendered MP4.
- **Pixabay Music (`pixabay.com/music/`):**
  - Verified the **Pixabay Content License Summary** directly on `pixabay.com`: allows **free commercial and promotional use** on social media platforms including **TikTok and Instagram** (with note that *Content ID Registered* tracks may trigger automated claims on YouTube or certain social monitors unless disputed/cleared with the license certificate).
  - **15 candidate tracks (3 per video)** were researched and evaluated across 5 distinct musical moods.
  - **Download outcome:** Tracks 01–03 downloaded cleanly via Pixabay's native browser Download button into `audio_sources/`. On Track 04 (`Dark Cinematic` by Kulakovka, ID `620558`), Pixabay presented a bot/human verification challenge (`BOT_CHECK_DETECTED`). Following safety rules, downloading stopped immediately without bypassing it, and Track 05 was not attempted.
  - **Resolution for Videos 04 & 05:** Instead of downloading unauthorized audio, Videos 04 and 05 use **original first-party LIALO studio compositions** already owned by Fujira Studios inside `assets/audio/` (`bgm_comic_global_opening.mp3` and `bgm_boss_final.mp3`), layered with custom NumPy-synthesized risers, sub-bass drop booms, and native LIALO game SFX — **100% cleared across TikTok, Instagram, YouTube, and Steam with zero Content ID risk.**

---

## 2. Beat-Synced Editing & Mastering Specification

All 5 tracks were analyzed with `scripts/analyze_beats.py` (22.05 kHz mono RMS + low-end `<180 Hz` onset flux) to select the strongest **20.6–24.0 s** high-contrast segment and pinpoint each musical **drop** and **strongest accent hits**:

- Video cuts, golden flash frames, micro-zoom punches, risers, and sub-bass drop booms lock to each track's exact `drop_sec` and `strong_accents_sec` (stored in `projects/video_01..05/timeline.json`).
- All final rendered MP4 audio mixes are normalized to **-14.0 LUFS / True Peak ≤ -1.0 dBTP** (AAC 192 kbps, 48 kHz stereo).

---

## 3. Candidate Comparison & Selected Tracks (All 5 Videos, 15 Researched Candidates)

### Video 01 — *"History Is Your Playing Field"* (Epic Cinematic Orchestral w/ Drop)

| Status | Track & Artist | Source URL | Duration | Content ID / License Notes |
|---|---|---|---|---|
| **SELECTED & EMBEDDED** | *Cinematic Orchestral* — **AtlasAudio** | https://pixabay.com/music/orchestral-cinematic-orchestral-635578/ | `2:09` | **Pixabay Content License — No Content ID notice shown** (17K likes). Cleared for TikTok & Instagram commercial promo. |
| Candidate 2 (Runner-up) | *Epic Orchestral* — **Kulakovka** | https://pixabay.com/music/orchestral-epic-orchestral-274992/ | — | Pixabay Content License (alternative epic build option). |
| Candidate 3 (Runner-up) | *Epic - Epic Music* — **Tatamusic** | https://pixabay.com/music/epic-classical-epic-epic-music-644601/ | — | Pixabay Content License (trailer-style percussion alternative). |

- **Selected Segment:** `56.17s → 78.17s` (`22.0s`, rendered video `21.5s`), **Drop at `7.13s`**, ~`153.8 BPM`, accents `[9.06, 9.73, 10.03, 12.17, 13.03, 14.40, 18.02, 18.81]`.
- **Why it fits:** Opens dramatically for the card-slam hook (`0.08s`), builds through Vikings and Rome, and erupts into the live 3D Globe spin exactly at `7.13s`.
- **Delivery:** Embedded directly in `01_history_is_your_playing_field.mp4`; optional CML SFX-only slot at `audio_stems/01_tiktok_cml_sfx_slot.wav`.

---

### Video 02 — *"13 Eras. One Table."* (Fast-Paced Historical Montage)

| Status | Track & Artist | Source URL | Duration | Content ID / License Notes |
|---|---|---|---|---|
| **SELECTED & EMBEDDED** | *Historical Cinematic Music* — **Tunetank** | https://pixabay.com/music/epic-classical-historical-cinematic-music-348343/ | `2:17` | **Pixabay Content License — YouTube Content ID Registered** (permitted on TikTok/IG promo; keep Pixabay license PDF if disputing YT claims). |
| Candidate 2 (Runner-up) | *Historical - History Historical* — **lNPLUSMUSIC** | https://pixabay.com/music/epic-classical-historical-history-historical-613742/ | — | Pixabay Content License. |
| Candidate 3 (Runner-up) | *Historical History Documentary Music* — **ViacheslavStarostin** | https://pixabay.com/music/epic-classical-historical-history-documentary-music-366065/ | — | Pixabay Content License. |

- **Selected Segment:** `87.91s → 111.91s` (`24.0s`, rendered video `23.4s`), **Drop at `5.39s`**, ~`162.2 BPM`, accents `[1.70, 6.62, 10.31, 14.77, 16.63, 16.93, 21.64, 22.04]`.
- **Why it fits:** Driving historical percussion propels rapid 1.5–1.8s era cuts across Prehistoric Ukraine, Egypt, Rome, 6 live 3D campaign maps, Vikings, Inca, Samurai, Industrial England, and USA 2027.
- **Delivery:** Embedded directly in `02_13_eras_one_table.mp4`; optional CML SFX-only slot at `audio_stems/02_tiktok_cml_sfx_slot.wav`.

---

### Video 03 — *"Meet Your Opponent"* (Dark Phonk / Heavy Bass Character Edit)

| Status | Track & Artist | Source URL | Duration | Content ID / License Notes |
|---|---|---|---|---|
| **SELECTED & EMBEDDED** | *Phonk Hard Instrumental* — **Sub_Clair** | https://pixabay.com/music/phonk-phonk-hard-instrumental-630140/ | `2:07` | **Pixabay Content License — YouTube Content ID Registered**, non-AI badge (18K likes). Permitted on TikTok/IG promo; verify YT claim waiver if reposting on YouTube Shorts. |
| Candidate 2 (Runner-up) | *Phonk* — **APALONBeats** | https://pixabay.com/music/phonk-phonk-633765/ | — | Pixabay Content License. |
| Candidate 3 (Runner-up) | *Phonk - Phonk Music* — **The_Mountain** | https://pixabay.com/music/phonk-phonk-music-496450/ | — | Pixabay Content License (flagged with AI-generated badge on Pixabay). |

- **Selected Segment:** `60.65s → 81.65s` (`21.0s`, rendered video `20.6s`), **Drop at `7.13s`**, ~`171.4 BPM`, accents `[0.44, 1.14, 1.49, 4.32, 5.02, 7.15, 11.17, 16.70]`.
- **Why it fits:** Aggressive bass energy gives our bespoke 3D opponent busts (`pravek_ua`, `antika`, `vikings`, `pacific_tama`, `england_engineer`, `japan_1945_keeper`) authentic modern TikTok character-edit punch right on the `7.13s` drop.
- **Delivery:** Embedded directly in `03_meet_your_opponent.mp4`; optional CML SFX-only slot at `audio_stems/03_tiktok_cml_sfx_slot.wav`.

---

### Video 04 — *"The Table Remembers"* (Cinematic Ambient Build → Transformation Drop)

| Status | Track & Artist | Source URL | Duration | Content ID / License Notes |
|---|---|---|---|---|
| **USED & EMBEDDED (First-Party)** | *LIALO Global Opening Score* — **Fujira Studios** | `assets/audio/bgm_comic_global_opening.mp3` (internal repo) | `3:17` | **100% First-Party Studio Asset — Zero Content ID, Cleared Everywhere (TikTok, IG, YT, Steam).** |
| Pixabay Candidate 1 (Blocked on Download) | *Dark Cinematic* — **Kulakovka** | https://pixabay.com/music/suspense-dark-cinematic-620558/ | `1:52` | Pixabay Content License — **No Content ID** (15K likes). Native download hit `BOT_CHECK_DETECTED` (not bypassed). |
| Pixabay Candidate 2 (Runner-up) | *Dark Trailer* — **NastelBom** | https://pixabay.com/music/suspense-dark-trailer-638572/ | — | Pixabay Content License (not downloaded due to Pixabay bot gate). |
| Pixabay Candidate 3 (Runner-up) | *Ambient Cinematic* — **NastelBom** | https://pixabay.com/music/ambient-ambient-cinematic-638603/ | — | Pixabay Content License (not downloaded due to Pixabay bot gate). |

- **Selected Segment:** `45.35s → 67.35s` (`22.0s`, rendered video `21.6s`), **Drop at `7.50s`**, ~`162.2 BPM`, accents `[1.72, 2.16, 9.50, 11.59, 13.91, 14.54, 20.32, 20.74]`.
- **Why it fits:** Atmospheric ambient opening showcases the macro walnut Living Table, then snaps directly into the real timed non-instant `stredovek → rim → vikings → samurai → usa_2027` table transformation on the `7.50s` drop!
- **Delivery:** Embedded directly in `04_the_table_remembers.mp4`; optional CML SFX-only slot at `audio_stems/04_tiktok_cml_sfx_slot.wav`.

---

### Video 05 — *"One More Round"* (Emotional, Tense Cinematic → Final Payoff)

| Status | Track & Artist | Source URL | Duration | Content ID / License Notes |
|---|---|---|---|---|
| **USED & EMBEDDED (First-Party)** | *LIALO Final Boss Score* — **Fujira Studios** | `assets/audio/bgm_boss_final.mp3` (internal repo) | `3:02` | **100% First-Party Studio Asset — Zero Content ID, Cleared Everywhere (TikTok, IG, YT, Steam).** |
| Pixabay Candidate 1 (Not Downloaded) | *Epic Emotional* — **AtlasAudio** | https://pixabay.com/music/orchestral-epic-emotional-636092/ | `2:17` | Pixabay Content License (18K likes). Not attempted after Track 04 hit `BOT_CHECK_DETECTED`. |
| Pixabay Candidate 2 (Runner-up) | *Cinematic Tense* — **Sub_Clair** | https://pixabay.com/music/suspense-cinematic-tense-639157/ | — | Pixabay Content License. |
| Pixabay Candidate 3 (Runner-up) | *Tense Suspense Rising Dread* — **alex-morgan** | https://pixabay.com/music/suspense-tense-suspense-rising-dread-573934/ | — | Pixabay Content License (flagged AI-generated badge). |

- **Selected Segment:** `118.58s → 140.58s` (`22.0s`, rendered video `21.6s`), **Drop at `7.43s`**, ~`171.4 BPM`, accents `[3.72, 4.06, 8.71, 9.57, 13.10, 14.05, 14.91, 20.60]`.
- **Why it fits:** Builds intense final-hand suspense over the candlelit duel scene, erupts into live combo/Ignis gameplay at `7.43s`, and resolves on the signature LIALO heraldic end-card.
- **Delivery:** Embedded directly in `05_one_more_round.mp4`; optional CML SFX-only slot at `audio_stems/05_tiktok_cml_sfx_slot.wav`.

---

## 4. Platform Licensing Summary (TikTok vs. Instagram vs. YouTube)

| Video | Embedded Audio | TikTok Business / Creator | Instagram Reels | YouTube Shorts |
|---|---|---|---|---|
| **01** | Pixabay `635578` (AtlasAudio) | Cleared (Pixabay Content License) | Cleared (Pixabay Content License) | Cleared — no Content ID notice shown |
| **02** | Pixabay `348343` (Tunetank) | Cleared (Pixabay Content License) | Cleared (verify claim if Meta Rights flags) | YT Content ID Registered (keep license doc) |
| **03** | Pixabay `630140` (Sub_Clair) | Cleared (Pixabay Content License) | Cleared (verify claim if Meta Rights flags) | YT Content ID Registered (keep license doc) |
| **04** | First-Party `bgm_comic_global_opening.mp3` | Fully Owned (Zero Claim Risk) | Fully Owned (Zero Claim Risk) | Fully Owned (Zero Claim Risk) |
| **05** | First-Party `bgm_boss_final.mp3` | Fully Owned (Zero Claim Risk) | Fully Owned (Zero Claim Risk) | Fully Owned (Zero Claim Risk) |

> **TikTok CML Workflow Note:** To publish any video using an in-app trending TikTok Commercial Music Library track instead of the embedded soundtrack, pair the muted video track with `audio_stems/0X_tiktok_cml_sfx_slot.wav` inside CapCut/TikTok and align the CML track's drop to `drop_sec` listed above. Never extract CML audio for redistribution outside TikTok.
