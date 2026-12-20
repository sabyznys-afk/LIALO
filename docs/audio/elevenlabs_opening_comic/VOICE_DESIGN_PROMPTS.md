# ElevenLabs Voiceover Direction — Global Opening Comic (`COMIC_GLOBAL_OPENING`)

Status: **Prepared, awaiting voice selection & explicit user approval before any paid generation.**

## Voice Option 1: Deep Male Narrator

> Create an original adult male narrator voice with a low, warm baritone register. The voice should sound confident, grounded, slightly textured, and naturally expressive. It should feel like a modern game narrator speaking directly to the player. Use clear international English pronunciation, controlled pacing, and subtle dry humor where appropriate. Avoid theatrical fantasy narration, exaggerated movie-trailer delivery, artificial gravitas, and excessive vocal effects.

## Voice Option 2: Female Narrator

> Create an original adult female narrator voice in a warm, lower-mid register. The voice should sound confident, clear, intelligent, and naturally expressive. Use modern international English pronunciation with a conversational delivery and subtle personality. The voice should feel suitable for a stylish narrative-driven card game. Avoid exaggerated fantasy narration, overly sweet delivery, artificial excitement, and theatrical movie-trailer effects.

## Shared Narration Direction Prompt

> Read the supplied dialogue exactly as written. Do not add, remove, or paraphrase any words. Use natural conversational timing, clear diction, and short expressive pauses. The tone should be modern, direct, slightly playful when appropriate, and emotionally controlled. Avoid exaggerated drama, poetic delivery, forced slang, and artificial excitement. Keep character and vocal consistency across all eight panels.

## Output Specifications
- Place approved files in `assets/audio/voice/comic_global_opening/` named `p01_narration.mp3` .. `p08_narration.mp3` (also supports `.ogg` / `.wav`).
- Loudness target: `-16 LUFS` integrated, true peak `<= -1.5 dBTP`, mono or stereo 48 kHz.
- Zero background music or SFX baked into narration files (keep strictly isolated on Godot `VO` bus).
- `ComicCutscenePlayer` automatically discovers and plays each file cleanly on its matching slide.
