# LIALO Skill & Verification Routing Matrix

| Task Domain | Primary Skill(s) | Companion Reference / Doc | Mandatory Verification |
| :--- | :--- | :--- | :--- |
| Multi-step / ambiguous project goal | `outcome-first-task-planning`, `game-direction-and-critical-thinking` | `docs/ai-studio/TASK_BRIEF_TEMPLATE.md` | Clear milestone plan & acceptance gates |
| GDScript gameplay / engine logic | `godot-gdscript-engineering`, `gameplay-system-design` | `scripts/core/`, `scripts/battle/` | `verify_engine_30.gd` + domain suite |
| 3D / 2D UI, panels, modals, responsive layout | `godot-scene-and-ui-engineering` | `scripts/ui/lialo_theme.gd`, `ui_motion.gd` | `verify_i18n_ui.gd` + OpenGL 3.3 `1920×1080` & `1366×768` PNGs |
| Bug investigation / freeze / input lock | `debugging-root-cause-analysis` | Relevant `scripts/` & reproduction trace | Minimal fix + new/updated regression check |
| Refactoring monoliths (`battle_table_3d`, `downpour_root`) | `software-architecture-and-safe-refactoring` | `godot-gdscript-engineering/references/lialo-codebase-map.md` | Full affected suite sweep before & after |
| Cards, Classes, Relics, Deck Builder | `card-and-deckbuilder-design` | `scripts/lialo_catalog.gd`, `deck_builder_panel.gd` | `verify_v043_player_experience.gd`, `verify_power_25d_p2b.gd` |
| Campaign stops, rules, contracts, events | `campaign-and-level-design` | `campaign_stop_profiles.gd`, `encounter_rules_engine.gd` | `verify_v041_campaign_integrity.gd`, `verify_v042_world_identity.gd` |
| Story, lore, characters, factions, comics | `narrative-lore-and-dialogue` | `docs/LORE_BIBLE.md`, `campaign_story_data.gd` | `verify_story_comics.gd`, `verify_lore_and_codex.gd` |
| Tutorial & first-time onboarding | `ux-tutorial-and-onboarding` | `tutorial_director.gd`, `tutorial_academy_modal.gd` | `verify_v0431_tutorial_recovery.gd`, `verify_v043_player_experience.gd` |
| Visual direction, contact sheets, AI QA | `art-direction-and-anti-ai-authenticity`, `image-generation-and-asset-production` | `ART_DIRECTION_MASTER.md`, `anti-ai-quality-checklist.md` | Contact sheet + `read_file` GPU render inspection |
| 2.5D character busts & layers | `character-design-and-2.5d-rigging` | `character_rig_3d.gd`, `build_v042_bespoke_25d.py` | `verify_alpha_readiness.gd`, OpenGL battle frame check |
| Era backdrops, maps, tavern props | `environment-art-and-worldbuilding` | `era_environment_director.gd`, `docs/ART_DIRECTION_V042.md` | `verify_v042_world_identity.gd` + OpenGL 3.3 check |
| Animations & UI motion | `animation-and-game-feel` | `ui_motion.gd`, `camera_recoil_spring.gd` | Reduced Motion toggle test + GPU frame check |
| Music, SFX & 5-bus mix | `audio-music-and-sound-design` | `SOUNDTRACK_AUDIT.md`, `game_audio.gd` | `verify_audio_mix.gd`, `ffmpeg ebur128` envelope |
| Translations, fonts & accessibility | `localization-and-accessibility` | `docs/I18N_GLOSSARY.md`, `assets/i18n/` | `extract_i18n.py`, `verify_i18n.py --require-all-10`, `verify_i18n_ui.gd` |
| Multiplayer authority & transport | `multiplayer-and-network-engineering` | `scripts/mp/*.gd` | `verify_v041_mp_integrity.gd`, `verify_progression_mp.gd` |
| Memory, FPS, streaming | `performance-memory-and-profiling` | `resource_streamer.gd` | Live OpenGL measurement (`WorkingSet64`, FPS) |
| Friend branch / parallel merges | `git-parallel-integration` | `docs/ai-studio/TEAM_COLLABORATION_PROTOCOL.md` | Full domain + i18n sweep post-merge |
| Windows EXE export & handoff | `build-release-delivery` | `export_presets.cfg`, `verify_alpha_readiness.gd` | Export + 10s OpenGL smoke test (`STDERR == 0`) |
