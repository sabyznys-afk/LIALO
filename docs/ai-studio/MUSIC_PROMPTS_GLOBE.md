# LIALO – Globe & Campaign Music Prompts (for Suno / Udio / similar)

Common negatives for every prompt: no lyrics, no lead vocals, no EDM/synth-pop, no aggressive percussion, no imitation of any existing soundtrack. Target 2:30–3:00, seamless loop (ends on the same sustained harmony it starts from). Export WAV/MP3 320k, then drop into `assets/audio/` and tell me the filename.

## 1. Globe – "Cinematic World Discovery" (main prompt)
**Style field:**
`cinematic orchestral ambient, atmospheric strings, warm deep brass swells, ethereal wordless choir, delicate celestial bells, subtle ancient frame drums and oud, slow evolving layers, majestic, mysterious, wonder, instrumental, seamless loop, 60 bpm`

**Lyrics / structure field (instrumental):**
```
[Instrumental]
[Intro: soft pad, distant bells, low drone, mysterious]
[Build: solo cello and violas enter, wordless choir whispers]
[Swell: warm horns carry slow melody, strings widen, sense of wonder]
[Peak: full orchestra, gentle timpani heartbeat, restrained, elegant]
[Outro: layers thin out to the opening drone for a seamless loop]
```
**Exclude:** `vocals, lyrics, drums kit, electronic bass, dubstep, trap, rock`

## 2. Globe – shorter alternative (calmer, for long idle sessions)
`minimal cinematic ambient, long strings pads, glass harmonics, soft choir "ahh" textures, distant singing bowls, slowly shifting harmony, floating in space, reverent, no percussion, instrumental, loopable`

## 3. Egypt campaign (the existing bgm_era1_egypt.mp3 can stay; this is an optional replacement)
`cinematic ancient Egypt, desert dawn, ney flute, oud, kanun, hand frame drums, low cello drones, subtle wordless female choir, warm brass undertone, slow and spacious, mystical, instrumental, loopable, no modern electronics`

## Integration notes
- I'll wire the globe track through `GameAudio` on the **Music** bus (respects Music slider and mute) with crossfade, once the file is in `assets/audio/`.
- Suggested filename: `bgm_globe_discovery.mp3`.
