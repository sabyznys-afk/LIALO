# LIALO — World Globe Exploration Music Generation Prompt

Target placement: `bgm_campaign_map` / World Globe screen (`GlobalWorldGlobe3D`), `Music` bus in `GameAudio` (`default_bus_layout.tres`).
Loudness & mix target (`SOUNDTRACK_AUDIT.md`): sustained `-15.5 LUFS` to `-16.5 LUFS`, true peak `< -1.2 dBFS`, seamless loop (`48 kHz` / `16-bit` PCM WAV -> `.ogg` vorbis), zero sudden riser spikes.

---

## Primary Production Prompt (Copy-Paste Ready — Suno / Udio / Gemini Lyria / Krea Music)

> **Title / Working Track:** *Astrolabe of the Five Seals (Chronicle World Globe)*
>
> **Prompt:**
> Majestic historical Renaissance astronomical map chamber & celestial voyage instrumental, strictly acoustic period ensemble blended with subtle warm chamber strings: slow plucked baroque lute and triple concert harp arpeggios evoking spinning brass astrolabe rings, expressive viola da gamba and solo cello carrying a noble, contemplative European modal melody (D Dorian / F Lydian), delicate wooden recorder and oboe d'amore motifs answering across continents, grounded by soft warm French horn swells, muffled frame-drum heartbeat pulse, and subtle parchment-room air ambience. Vast sense of planetary scale, timeless cartography, candlelight at dusk, serene curiosity rather than combat urgency. Seamless 90–120 second loopable arrangement at 74 BPM in 3/4 swaying triple meter, organic hall reverb, warm vinyl-free mastering, crisp midrange clarity.

---

## Compact Prompt Variant (Character-Limited Generators)

> `74 BPM, 3/4, D Dorian. Majestic Renaissance cartographic exploration theme for a colossal 3D world globe. Warm plucked lute & harp astrolabe ostinato, lyrical viola da gamba & chamber strings, gentle oboe d'amore & soft French horn swells, subtle muffled frame drum heartbeat. Awe-inspiring planetary scale, candlelit historical atmosphere, seamless loop, acoustic ensemble only.`

---

## Musical Parameters & Loop Engineering (`GameAudio` Compliance)

- **Tempo & Meter:** `74 BPM`, `3/4` gentle astrological orbit waltz (or `6/8` compound flow) so camera orbiting and 10-second stone bridge construction feel unhurried and monumental.
- **Harmonic Palette:** D Dorian (`D minor` with warm raised B natural) modulating briefly into F Lydian when soaring over sunlit oceans and golden desert horizons.
- **Dynamic Curve:** Steady, non-fatiguing dynamic plateau (`-16 LUFS` integrated) with sparse brass blooms every 16 bars so players can linger on the globe inspecting nations without ear fatigue.
- **Post-Download Verification Command:**
  ```powershell
  ffmpeg -i bgm_world_globe.wav -af ebur128=peak=true -f null -
  ```

---

## Negative Tags (Strict Exclusions)

> `no drums kit, no snare roll, no electronic synth, no EDM riser, no sub-bass drop, no distorted electric guitar, no epic trailer brass braaams, no choirs shouting, no modern pop beat, no lo-fi crackle, no vocals, no sudden fade-out`
