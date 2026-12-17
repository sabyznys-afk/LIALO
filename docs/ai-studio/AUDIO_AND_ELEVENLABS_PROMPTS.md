# LIALO — Music & ElevenLabs SFX Prompts (Ordered Production Pack)

Drop finished audio files into `assets/audio/` with the **exact filenames** below (keeping existing extensions so `GameAudio` and `downpour_root.gd` load them automatically with zero code changes).

---

## PART A — Campaign & Cosmic Globe Music (Suno / Udio)

> **Common negative constraints for all music:** No lyrics, no lead vocals, no EDM/synth-pop, no heavy rock drums, no recognizable imitation of copyrighted soundtracks. Export MP3 320 kbps or WAV 48 kHz, seamless loop.

### 1. Cosmic Space Globe — `bgm_campaign_map.mp3` (Main World Atlas, 2:30–3:00 loop)
**Style / Prompt:**
`cinematic cosmic orchestral ambient, celestial glass harmonics, subtle shimmering space pads, warm deep brass swells, lush atmospheric strings, ethereal wordless choir whispers, delicate astrolabe chimes, ancient historical discovery floating in space, slow evolving layers, majestic, mysterious, wonder, 60 bpm, instrumental, seamless loop`

**Exclude:** `vocals, lyrics, drum kit, electronic dubstep, trap, rock guitar, aggressive percussion`

### 2. Ancient Egypt Campaign — `bgm_era1_egypt.mp3` (Egypt Map & Early Stages, 2:30 loop)
**Style / Prompt:**
`cinematic ancient Egypt historical ambient, warm desert dawn over the Nile, solo ney flute, authentic oud and kanun arpeggios, deep warm cello drone, subtle soft frame drum pulse, faint wordless ethereal female hum, sunlit golden sandstone mood, spacious, mystical, instrumental, seamless loop`

**Exclude:** `vocals, lyrics, modern synth bass, electronic drums, pop`

---

## PART B — ElevenLabs Sound Effects v2 (Exact Filename Replacements)

> **ElevenLabs settings tip:** Keep Prompt Influence around `0.35–0.50` for natural acoustic foley, and check **Loop** only on `amb_globe_space.wav`.

### Group 1 — Globe & Space Navigation
| # | Target Filename | Duration | ElevenLabs Prompt |
|---|---|---:|---|
| 1 | `sfx_globe_hover.wav` | `0.4s` | `subtle antique glass astrolabe chime mixed with a very soft dry parchment rustle, delicate warm UI hover sound, clean isolated` |
| 2 | `sfx_globe_marker_select.wav` | `0.8s` | `warm antique brass compass click followed by a gentle resonant celestial bell chime, historical strategy map selection, clean isolated` |
| 3 | `amb_globe_space.wav` | `12.0s` (Loop) | `extremely subtle deep space cosmic wind and warm low ethereal harmonic pad drone, peaceful quiet nocturnal atmosphere, seamless loop` |

### Group 2 — HUD & Interface
| # | Target Filename | Duration | ElevenLabs Prompt |
|---|---|---:|---|
| 4 | `sfx_ui_hover.wav` | `0.2s` | `very soft dry antique walnut wood tap, minimal clean UI hover tick, subtle, acoustic` |
| 5 | `sfx_ui_click.wav` | `0.3s` | `crisp warm wooden latch click with a faint antique brass catch, tactile medieval tabletop UI confirm, clean isolated` |
| 6 | `sfx_btn_wooden_slam.mp3` | `0.5s` | `solid heavy medieval oak block press on a wooden table, warm tactile button slam, clean studio foley` |
| 7 | `sfx_btn_card_tick.mp3` | `0.2s` | `crisp single stiff linen playing card edge flick, short clean acoustic tick` |
| 8 | `sfx_error.wav` | `0.4s` | `muted low double wooden knock with a dull soft brass thud, gentle invalid action sound, acoustic not digital` |
| 9 | `sfx_turn_player.wav` | `0.8s` | `soft warm small brass bell chime paired with a crisp parchment page turn, gentle turn notification` |

### Group 3 — Card Actions (Highest Priority Replacements)
| # | Target Filename | Duration | ElevenLabs Prompt |
|---|---|---:|---|
| 10 | `sfx_card_slam.mp3` | `0.4s` | `crisp forceful slap of a heavy linen playing card onto a solid oak tavern table, warm low wood resonance, dry studio foley` |
| 11 | `sfx_card_deal.mp3` | `0.35s` | `single textured playing card briskly sliding across a polished dark wood table, crisp paper friction` |
| 12 | `sfx_card_draw.wav` | `0.3s` | `clean single heavy cardstock playing card pulled off the top of a deck, subtle crisp paper snap` |
| 13 | `sfx_card_hover.wav` | `0.2s` | `very delicate soft playing card lift and subtle paper brush, quiet clean foley` |
| 14 | `sfx_card_shuffle.wav` | `1.4s` | `authentic manual riffle and overhand shuffle of a thick linen playing card deck on a wooden table, realistic crisp paper flutter` |
| 15 | `sfx_card_throw_whoosh.wav` | `0.35s` | `quick crisp cardstock flick whoosh through air, short clean acoustic card throw` |
| 16 | `sfx_card_ace_strike.mp3` | `0.7s` | `forceful playing card slam onto oak wood layered with a sharp ringing antique steel chime, impactful card strike` |
| 17 | `sfx_card_seven_curse.mp3` | `0.9s` | `heavy playing card slap followed by an eerie low bowed cello swell and faint dark bell resonance` |
| 18 | `sfx_card_suit_shift.mp3` | `0.7s` | `crisp fanned deck of playing cards flutter followed by a shimmering antique harp glissando` |
| 19 | `sfx_card_shield_guard.mp3` | `0.6s` | `solid oak shield thud with a restrained dull iron rim ring, medieval tabletop defense sound` |

### Group 4 — Combat Impacts & Match Outcome
| # | Target Filename | Duration | ElevenLabs Prompt |
|---|---|---:|---|
| 20 | `sfx_anim_combo_slam.mp3` | `0.8s` | `heavy resonant fist and card slam on a thick medieval oak tavern table with subtle deep drum impact` |
| 21 | `sfx_anim_sword_slash.mp3` | `0.5s` | `realistic sharp steel medieval sword slicing cleanly through air, crisp acoustic whoosh` |
| 22 | `sfx_anim_parry_clang.mp3` | `0.6s` | `authentic sharp steel-on-steel medieval sword parry clang with brief metallic ring, dry clean foley` |
| 23 | `sfx_win.mp3` | `2.5s` | `short triumphant Renaissance brass horn and acoustic harp chord swell with warm bell shimmer, victory stinger` |
| 24 | `sfx_lose.mp3` | `2.2s` | `low somber cello and brass chord with a distant soft tolling iron bell, dignified defeat stinger` |
