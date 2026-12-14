# LIALO / Fujira Games — Meme Wave 01 TO-DO List (Production Backup)

> **Status:** `BLOCKED_MISSING_SONG` — Creative pivot complete; all real anime/meme visuals, shared `vine_boom.mp3` & `meme_fart.mp3` SFX, timelines, captions, and LIALO gameplay captures are ready in local `social_output/meme_wave_01/`.  
> **Removed:** `"I Have No Enemies"` has been removed from Wave 01.

---

## 1. TO-DO: Drop Real Songs Before Rendering

Place the exact MP3 files into their respective folders under `social_output/meme_wave_01/` (or attach platform-authorized audio directly in TikTok / Instagram Reels / YouTube Shorts on upload). **Never** substitute generic or AI-generated music.

- [ ] **V01 — JJK Domain Expansion**
  - **Drop File:** `social_output/meme_wave_01/video_01_jjk_domain_expansion/music_drop_here/King_Gnu_-_SPECIALZ.mp3`
  - **Song:** **SPECIALZ** — *King Gnu*
  - **Section:** `0:44` – `1:01` | **Insert at:** `0.0s` | **Beat Drop:** `0:48` → `4.0s`
  - **SFX:** `vine_boom.mp3` @ `1.6s`, `meme_fart.mp3` @ `3.5s`
- [ ] **V02 — "Nah, I'd Win" vs. Al Capone**
  - **Drop File:** `social_output/meme_wave_01/video_02_nah_id_win_capone/music_drop_here/Adele_-_Skyfall.mp3`
  - **Song:** **Skyfall** — *Adele*
  - **Section:** `1:09` – `1:24` | **Insert at:** `0.0s` | **Beat Drop:** `1:13.2` → `4.2s`
  - **SFX:** `vine_boom.mp3` @ `2.0s`, `meme_fart.mp3` @ `4.3s`
- [ ] **V03 — "Huss Huss Huss / In This Town" Training Montage**
  - **Drop File:** `social_output/meme_wave_01/video_03_huss_huss_training/music_drop_here/In_This_Town_Huss_Huss_Huss.mp3`
  - **Song:** **In This Town (Huss Huss Huss)** — *Viral TikTok Edit Sound* *(alt: **MONTAGEM CORAL** — DJ Holanda, MC GW, MC TH & MC Cyclope @ `0:14`–`0:30`)*
  - **Section:** `0:00` – `0:15` | **Insert at:** `0.0s` | **Beat Drop:** `4.2s`
  - **SFX:** `meme_fart.mp3` @ `3.8s`, `vine_boom.mp3` @ `4.2s` & `9.5s`
- [ ] **V04 — Anime Power-Up (Ichigo Bankai) + Surprised Pikachu**
  - **Drop File:** `social_output/meme_wave_01/video_04_anime_powerup_bankai/music_drop_here/Shiro_Sagisu_-_Number_One_Bankai.mp3`
  - **Song:** **Number One (Bankai)** — *Shiro Sagisu (feat. Hazel Fernandes)*
  - **Section:** `0:40` – `0:56` | **Insert at:** `0.0s` | **Beat Drop:** `0:44.5` → `4.5s`
  - **SFX:** `vine_boom.mp3` @ `1.8s`, `meme_fart.mp3` @ `4.0s`

---

## 2. TO-DO: Render & Final Acceptance Gate

After dropping the 4 song files, run:
```powershell
python D:\downpour-godot\social_output\meme_wave_01\scripts\assemble_meme_wave01.py --check
python D:\downpour-godot\social_output\meme_wave_01\scripts\assemble_meme_wave01.py --render all
```

### Final Acceptance Checklist (Per Video)
- [ ] Recognizable original meme/anime opening.
- [ ] Actual sourced anime footage or fan art where the concept requires it.
- [ ] At least one exact Vine Boom (`vine_boom.mp3`).
- [ ] At least one exact meme fart sound (`meme_fart.mp3`).
- [ ] A specifically selected recognizable song.
- [ ] Large, synchronized captions.
- [ ] A clear comedic payoff.
- [ ] A natural LIALO or Fujira Games connection.
- [ ] Verified source and licensing notes.

---

## 3. Sourced Asset URLs (Reference Backup)

### Shared SFX (`social_output/meme_wave_01/sound_library/`)
- `vine_boom.mp3`: `https://archive.org/download/vine-boom-sound-effect/Vine%20Boom%20Sound%20Effect.m4a` (Internet Archive)
- `meme_fart.mp3`: `https://archive.org/download/fart-with-reverb/fart-meme-sound.mp3` (Internet Archive)
- `bruh.mp3`: `https://www.myinstants.com/media/sounds/movie_1.mp3`
- `record_scratch.mp3`: `https://www.myinstants.com/media/sounds/record-scratch-clean.mp3`
- `windows_error.mp3`: `https://www.myinstants.com/media/sounds/windows-xp-critical-error-full-version.mp3`

### Visual References (`social_output/meme_wave_01/visual_references/`)
- **V01** (`v01_jjk_domain_expansion.gif`): `https://media1.tenor.com/m/t3wQFlUV6McAAAAC/gojo-satoru.gif`
- **V02** (`v02_nah_id_win_gojo_panel.png`): `https://i.imgflip.com/86m21a.png`
- **V03** (`v03_anime_training_montage.gif`): `https://media1.tenor.com/m/pt79gi7kGW0AAAAC/baki-boxing-air.gif`
- **V04** (`v04_bleach_ichigo_bankai.gif`): `https://media1.tenor.com/m/R5ffFWpjsccAAAAC/bleach-thousand-year-blood-war-tybw.gif`
- **V04** (`v04_reaction_surprised_pikachu.gif`): `https://media1.tenor.com/m/UZJd1pjj4NMAAAAC/surprised-pikachu.gif`

> **Licensing Reminder:** Anime scenes, manga panels, and commercial songs are not automatically licensed for commercial reuse. Verify commercial rights or attach platform-authorized audio in-app on TikTok / Instagram Reels / YouTube Shorts before publishing.
