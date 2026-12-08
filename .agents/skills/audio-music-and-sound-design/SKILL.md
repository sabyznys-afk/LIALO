---
name: audio-music-and-sound-design
description: Directs LIALO's 5-bus GameAudio mixer, historical instrumentation, EBU R128 loudness standards, loop checks, and the four v0.5.0 bespoke soundtrack compositions.
---

# Audio, Music & Sound Design

## When to Use
- Auditing or adding BGM tracks, SFX triggers, audio bus mixing (`GameAudio`), `_bgm_paths` scene routing, loudness checks, or licensing clearance (`SOUNDTRACK_AUDIT.md`).

## When NOT to Use
- Visual FX/shaders (`animation-and-game-feel`) or unrelated GDScript UI logic.

## LIALO Context & Key Files
- Audio blueprint: [`SOUNDTRACK_AUDIT.md`](../../../SOUNDTRACK_AUDIT.md)
- Mixer & layout: `scripts/core/game_audio.gd`, `default_bus_layout.tres`, `scripts/downpour_root.gd` (`_bgm_paths`, `is_boss_stage`)
- Target `v0.5.0` compositions: `bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`

## Workflow
1. **Enforce Sound Direction Palette:** Acoustic historical ensembles (lute, frame drum, chamber strings, shawm/reed, low brass, cabaret jazz for Act V); reject generic EDM risers or dissonant AI buzz.
2. **Measure Loudness & Peaks:** Run `ffmpeg -af ebur128=peak=true` on any new/updated stem. Keep sustained BGM within `-15.0` to `-17.0 LUFS` and true peaks `< -1.0 dBFS` so `Master` limiter (`<= -0.49 dB`) never pumps.
3. **Preserve 5-Bus Routing & Stage-3 Gating:** Route streams through `Master`, `Music`, `SFX`, `Ambience`, `UI`. Keep `is_boss_stage` scoped to Stage `>= 3`, Act VI, or Endless so Eras 1–5 (`bgm_era1..5`) play on Stages 0–2.
4. **Verify Loops & Commercial Rights:** Confirm seamless loop points, clean `duck_bgm()` / `stop_all()` recovery, and store commercial usage provenance alongside assets before release.

## Decision Criteria & Quality Checklist
- [ ] Every key in `_bgm_paths` maps to a real verified stem on disk (`0` silent misses).
- [ ] Zero clipping (`peak < -1.0 dBFS`), proper bus routing, and `verify_audio_mix.gd` passes (`26/26`).

## Verification & Expected Output
- Run `verify_audio_mix.gd`, `verify_power_25d_p2b.gd` (`4/4` SFX stems per Power Card), `verify_story_comics.gd`, and attach measured LUFS/peak readings.
