# Implemented UI, Onboarding, Audio & Localization Systems

Evidence source: `scripts/downpour_root.gd`, `scripts/tutorial/tutorial_director.gd`, `scripts/ui/peddler_stall_3d.gd`, `scripts/ui/comic_cutscene_player.gd`, `scripts/core/lialo_i18n.gd`, `scripts/core/game_audio.gd`.

## 1. Tutorial Academy & Practice Duel

- **4 Interactive Lessons (`TutorialDirector.LESSON_ORDER`):** `TUT_1_FIRST_HAND`, `TUT_2_POWER_SPECIALS`, `TUT_3_COMBOS_SCORING`, `TUT_4_FIRST_DECK` + seamless `Practice Duel` transition vs Theodoric without campaign boss modifiers.
- **Verification:** `tools/verify_v0431_tutorial_recovery.gd` passed **49 passed, 0 failed** (after `verify_v043_player_experience.gd` **97 passed, 0 failed**). Note: `verify_v0431_tutorial_recovery.gd` logs an internal clamping warning in `EncounterIntegrityResolver` (`target_rounds (4) > max_rounds (3)`) during simulated rounds while passing all 49 assertions.

## 2. Peddler Shop (`PeddlerStall3D`) & Deck Builder

- **Peddler's 3D Stall (`scripts/ui/peddler_stall_3d.gd`):** Isolated 3D `SubViewport` with interactive tabletop offers, brass coasters, reroll support, and `UPDATE_DISABLED` gating when closed.
- **Performance Impact:** Caching shared card plaque/coaster materials & lowering shop `SubViewport` MSAA from high to `MSAA_2X` reduced `1366x768` opening time from **1,702.9 ms -> 45.6 ms** median across 5 OpenGL runs, with max frame time **5.43 ms** (`244.0 FPS`).
- **Deck Builder & Comic Cutscenes:** `DeckBuilderPanel` runs at **409.3 FPS** (`2.40 ms` median frame, `36.5 ms` load) and `ComicCutscenePlayer` (`scripts/ui/comic_cutscene_player.gd`) runs at **418.9 FPS** (`2.34 ms` median, `173.7 ms` load) after hiding `world_3d_root` during cutscene playback.

## 3. 10-Language Localization & 5-Bus Audio

- **Localization (`LialoI18n`):** All 10 supported locale codes verified (`cs, en, zh_CN, es, de, fr, pt_BR, ru, ja, ko`), runtime switching verified across `verify_i18n_runtime.gd`, `verify_i18n_ui.gd`, and JA live HUD refresh in `verify_audio_mix.gd`.
- **5-Bus Audio (`GameAudio`):** Buses `Master`, `Music`, `SFX`, `Ambience`, `UI` verified active with `-0.50 dB` `AudioEffectLimiter` on `Master`, BGM ducking, and SFX anti-spam throttling (`verify_audio_mix.gd`: **26 passed, 0 failed**).
