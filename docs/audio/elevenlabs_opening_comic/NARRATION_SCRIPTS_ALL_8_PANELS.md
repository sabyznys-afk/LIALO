# Global Opening Comic — Narration Scripts, Translations & Audio Timeline (All 8 Panels)

**Voiceover Status:** **Prepared only — NO ElevenLabs audio files have been generated and 0 paid credits have been spent.** Explicit owner approval + cost estimate are required before generating audio.

**Total Timeline Duration:** `50.5s` (`00:00.0` → `00:50.5`)  
**Canonical Demo Language:** English (`en`)  
**Synchronized Translation:** Czech (`cs`)  
**Music Cue:** `assets/audio/bgm_comic_global_opening.mp3` (Godot `Music` bus, `03:17`, audited clean — **0 metallic sword clash anywhere in track**)  
**SFX Cue:** *(none across all 8 panels; fullscreen cinema suppresses all legacy transition/stamp SFX)*

---

## Panel-by-Panel Timeline & Verbatim Scripts

| Panel | Timecode | Dur | File Name (EN) | English Narration (Verbatim) | Czech Translation (Verbatim) | Direction |
|---|---|---:|---|---|---|---|
| `p01` | `00:00.0–00:06.0` | `6.0s` | `p01_narration.mp3` | Earth was completely fine. Just a normal planet doing its thing. | Země byla úplně v pohodě. Normální planeta, žádný konec světa. | Calm, conversational, slight dry humor |
| `p02` | `00:06.0–00:11.9` | `5.9s` | `p02_narration.mp3` | Naturally, someone asked: "What if we could mess with time?" | A pak se samozřejmě někdo zeptal: „Co kdybychom si pohráli s časem?“ | Dry, knowing, light smile |
| `p03` | `00:11.9–00:18.2` | `6.3s` | `p03_narration.mp3` | So they built an observatory on a mountain ridge — and put a tall time machine inside. | Tak postavili observatoř na vrcholu hory — a dovnitř dali velký stroj času. | Matter-of-fact, slightly wry |
| `p04` | `00:18.2–00:24.0` | `5.8s` | `p04_narration.mp3` | They flipped the switches and pulled the lever. It actually worked. | Cvakli vypínači a zatáhli za páku. Fakt to fungovalo. | Quick beat, understated surprise |
| `p05` | `00:24.0–00:30.4` | `6.4s` | `p05_narration.mp3` | Then it didn't. The dial snapped hard, kicking a glitch straight backwards. | A pak přestalo. Ciferník cukl zpátky a vystřelil chybu rovnou do minulosti. | Crisp comedic timing, slight snap |
| `p06` | `00:30.4–00:36.8` | `6.4s` | `p06_narration.mp3` | No end of the world. Just weird little time glitches firing into history. | Žádný konec světa. Jen divné časové záblesky rozlétající se do dějin. | Clear, slightly amused |
| `p07` | `00:36.8–00:43.3` | `6.5s` | `p07_narration.mp3` | One hit a guy in the prehistoric steppe. Now he sees cards a little differently. | Jeden trefil chlápka v pravěké stepi. Od té chvíle vidí karty trochu jinak. | Warm, direct, intrigued |
| `p08` | `00:43.3–00:50.5` | `7.2s` | `p08_narration.mp3` | Prehistoric Ukraine. You've got a deck, five rivals, and nothing to save. Let's play. | Pravěká Ukrajina. Máš balíček, pět soupeřů a nic k záchraně. Jdeme hrát. | Confident, inviting, game-on finish |

---

## Audio File Naming Convention & Runtime Auto-Discovery

Place approved generated voiceover files under:
- **English (default demo):** `assets/audio/voice/comic_global_opening/p01_narration.mp3` .. `p08_narration.mp3` (also supports `.ogg` or `.wav`)
- **Czech (optional localized pack):** `assets/audio/vo/COMIC_GLOBAL_OPENING_p1_cs.ogg` .. `COMIC_GLOBAL_OPENING_p8_cs.ogg`
- **Target Loudness:** `-16 LUFS` integrated, true peak `<= -1.5 dBTP`, mono or stereo `48 kHz`, zero baked-in BGM or SFX.
- **Bus Routing:** `VO` bus (independent of `Music` bus).

Individual text files are stored in this folder as `panel_01.txt` .. `panel_08.txt` (EN) and `panel_01_cs.txt` .. `panel_08_cs.txt` (CS).

---

## Pronunciation Notes

| Term | Recommended Pronunciation (EN) | Notes (CS / Context) |
|---|---|---|
| **LIALO** | `LEE-ah-loh` (`/ˈliː.ɑː.loʊ/`) | Three crisp syllables, light stress on first syllable |
| **Ukraine** | `yoo-KRAYN` (`/juːˈkreɪn/`) | Standard contemporary pronunciation |
| **prehistoric** | `pree-his-TOR-ik` | Keep conversational, avoid theatrical boom |
| **observatory** | `ub-ZER-vuh-tor-ee` | Clear middle `z`, crisp ending |
| **Desna** *(if referenced)* | `DES-nah` (`/ˈdɛs.nɑː/`) | River in northern Ukraine |
| **Mezin** *(if referenced)* | `MEH-zin` (`/ˈmɛ.zɪn/`) | Upper Paleolithic archaeological site |
| **Prší** *(if referenced)* | `PER-shee` (approx. Czech `PR-shee`) | Traditional Czech card game (rolled `r` optional in EN) |

---

## Voice Direction Summary

See [VOICE_DESIGN_PROMPTS.md](VOICE_DESIGN_PROMPTS.md) for full copy-paste prompts:
- **Option 1 — Deep Male Narrator:** Low warm baritone, confident, grounded, subtle dry humor, zero trailer boom.
- **Option 2 — Female Narrator:** Warm lower-mid register, confident, clear, intelligent, conversational, zero theatrical exaggeration.
- **General Delivery:** Direct, modern, crisp diction, short natural pauses, consistent vocal tone across all 8 panels.

---

## Opening Comic Audio Guard Verification

- All 8 panels of `COMIC_GLOBAL_OPENING` in `scripts/campaign/campaign_story_data.gd` declare `"sfx": ""` and `"stamp": ""`.
- `scripts/ui/comic_cutscene_player.gd` suppresses all legacy stamp and panel-enter SFX (`comic_shing`, `comic_whoosh`, `comic_seal_crack`, `comic_wooden_slam`, `comic_ink_brush`) when `_is_fullscreen_cinema == true`.
- `assets/audio/bgm_comic_global_opening.mp3` was audited directly (`00:00–03:17`) with zero metallic sword/blade clash anywhere in the track.
