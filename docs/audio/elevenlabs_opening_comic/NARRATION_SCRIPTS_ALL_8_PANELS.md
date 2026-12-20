# Global Opening Comic — Narration Scripts & Audio Timeline (All 8 Panels)

| Panel | Target Dur | Music Cue | SFX | Narration Text (EN — read verbatim) | Direction |
|---|---|---|---|---|---|
| `p01` | `6.0s` | `bgm_comic_global_opening` | *(none)* | Earth was completely fine. Just a normal planet doing its thing. | Calm, conversational, slight dry humor |
| `p02` | `5.9s` | `bgm_comic_global_opening` | *(none)* | Naturally, someone asked: "What if we could mess with time?" | Dry, knowing, light smile |
| `p03` | `6.3s` | `bgm_comic_global_opening` | *(none)* | So they built an observatory on a mountain ridge — and put a tall time machine inside. | Matter-of-fact, slightly wry |
| `p04` | `5.8s` | `bgm_comic_global_opening` | *(none)* | They flipped the switches and pulled the lever. It actually worked. | Quick beat, understated surprise |
| `p05` | `6.4s` | `bgm_comic_global_opening` | *(none)* | Then it didn't. The dial snapped hard, kicking a glitch straight backwards. | Crisp comedic timing, slight snap |
| `p06` | `6.4s` | `bgm_comic_global_opening` | *(none)* | No end of the world. Just weird little time glitches firing into history. | Clear, slightly amused |
| `p07` | `6.5s` | `bgm_comic_global_opening` | *(none)* | One hit a guy in the prehistoric steppe. Now he sees cards a little differently. | Warm, direct, intrigued |
| `p08` | `7.2s` | `bgm_comic_global_opening` | *(none)* | Prehistoric Ukraine. You've got a deck, five rivals, and nothing to save. Let's play. | Confident, inviting, game-on finish |

## Sword Sound Investigation Findings
- **Source checked:** All 8 panels of `COMIC_GLOBAL_OPENING` declare `"sfx": ""` and `"stamp": ""`.
- **Code guard added:** In `scripts/ui/comic_cutscene_player.gd`, fullscreen cinema (`_is_fullscreen_cinema == true`) now explicitly blocks ALL legacy panel-enter SFX (`comic_shing`, `comic_whoosh`, `comic_seal_crack`, `comic_wooden_slam`) and stamp-matched SFX so zero sword-like sound can trigger from slide transitions.
- **BGM note:** `ffmpeg` is not installed on this machine, so `assets/audio/bgm_comic_global_opening.mp3` itself could not be spectrally decoded locally to rule out a metallic cymbal/swell transient around ~38–45s (panel 7). If a metallic sound is still heard after updating, it originates inside the music track itself and can be trimmed/EQ'd once verified by ear.
