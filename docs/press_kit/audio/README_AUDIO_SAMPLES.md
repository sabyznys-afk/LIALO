# LIALO v0.3.0 — Audio Mix & Review Samples

## 5-Bus Architecture (`default_bus_layout.tres` & `scripts/core/game_audio.gd`)

1. **`Master`** — Hardware `-0.5 dB` ceiling `AudioEffectLimiter` preventing clipping during stacked 4-card slams + Power Card VFX.
2. **`Music`** — Dynamic dual-deck crossfaded BGM + temporary **Power VFX Ducking (`GameAudio.duck_bgm(-6.0, 1.6)`)** + cutscene muting.
3. **`SFX`** — 16-voice polyphonic round-robin pool with `35 ms` per-cue anti-spam throttle so 4-card multi-play slams sound punchy instead of phasing.
4. **`Ambience`** — Atmospheric tavern hearth, night rain, and map wind bed (`-12.5 dB`).
5. **`UI`** — Tactile parchment flip, stamp press, and hover cues with `45 ms` throttle isolation.

## Reviewer MP3 Samples

| File | Length | Description |
| :--- | :---: | :--- |
| `01_bgm_lobby_znelka.mp3` | 45s | Main tavern lobby motif preview (`bgm_lobby_znelka.mp3`) |
| `02_bgm_era1_egypt.mp3` | 50s | Era I (Ancient Egypt — Alexandria) campaign theme (`bgm_era1_egypt.mp3`) |
| `03_bgm_battle_epic.mp3` | 50s | High-intensity boss/combo battle suite (`bgm_battle_epic.mp3`) |
| `04_sfx_combat_showcase.mp3` | ~9s | Stitched combat cue highlight (`card_slam` -> `power_storm_master` -> `power_vampire_master` -> `comic_wooden_slam`) |
