# LIALO Codebase Responsibility Map (`74` GDScript Files)

## Root & Core (`scripts/` & `scripts/core/`)
- `downpour_root.gd`: Top-level state machine (`SPLASH`, `MAIN_MENU`, `WORLD_3D`, `REGION_MAP`, `MATCH_3D`), lazy subscreen init, BGM selection, tutorial/practice launch.
- `lialo_catalog.gd`: Version constants (`ALPHA_VERSION`, `SAVE_SCHEMA_VERSION = 3`), Decks, Power Cards (`20`), Relics, Sword Skins, Achievements, Profile defaults.
- `battle_table_3d.gd`: Core 3D *Prší* tavern table, turn flow, card interaction, tutorial HUD hooks, scoring stagers, win/loss resolution.
- `scoring_engine.gd`: Hand score calculation, Class bonuses, Relics, Combos, Multipliers, Formulas.
- `core/lialo_i18n.gd`: 10-language runtime pack loader, `_tr` / `tr_text` / `tr_field` helpers, plural rules.
- `core/save_store.gd`: Atomic save I/O, `.bak` fallback recovery, `LIALO_TEST_PROFILE_DIR` redirection.
- `core/game_audio.gd`: 5-bus mixer (`Master`, `Music`, `SFX`, `Ambience`, `UI`), BGM ducking, SFX anti-spam throttling.
- `core/resource_streamer.gd`: Asynchronous & lazy era asset loading / VRAM residency management.
- `core/encounter_rules_engine.gd`: Data-driven definitions & runtime hooks for all **17** encounter modifiers + NPC personalities.
- `core/achievement_manager.gd`, `core/game_events.gd`: Persistent unlocks and signal bus.

## Battle (`scripts/battle/`)
- `battle_rules_engine.gd`, `encounter_integrity_resolver.gd`: Card play legality, seeded RNG, objective win checks (`SCORE_RACE`, `COMBO_CONTRACT`, `GOLD_WAGER`, `EMPTY_HAND_FIRST`, `SURVIVE_ROUNDS`).
- `character_rig_3d.gd`: Builds & styles all `29` `2.5D` woodcut character busts (`L1_torso`, `L2_head`, `L3_prop`, `glow`).
- `era_environment_director.gd`: Lighting, fog, rim tints, and rear storytelling props for Eras I–V + Act VI.
- `tavern_scene_builder.gd`, `tavern_reality_shift.gd`: Room props, table felt/shaders, reality-shift ambience.
- `battle_inspector_overlay.gd`, `combat_log_drawer.gd`, `table_relic_manager.gd`, `bankai_fx.gd`, `power_card_vfx_showcase.gd`, `relic_living_fx.gd`, `tankard_bubbles_fx.gd`.

## Campaign (`scripts/campaign/`)
- `campaign_stop_profiles.gd`: Differentiated specs for all `20` main campaign stops + Deck synergy summaries.
- `campaign_expansion_data.gd`: `12` side contracts, `14` tavern events, Lore fragments.
- `campaign_story_data.gd`: Story dialogues, barks, comic definitions (`27` comics / `80` panels), Act VI endings.
- `campaign_event_director.gd`, `character_relationship_system.gd`, `lore_codex_data.gd`, `campaign_rewards_modal.gd`.

## Tutorial & UI (`scripts/tutorial/` & `scripts/ui/`)
- `tutorial/tutorial_director.gd`: Play-first 4-lesson + `PRACTICE_DUEL` state machine & validation.
- `ui/tutorial_academy_modal.gd`, `ui/deck_builder_panel.gd`: Lesson launcher, 3-pillar Deck Builder, Beginner Builds.
- `ui/lialo_theme.gd`, `ui/lialo_icons.gd`, `ui/ui_motion.gd`: Walnut/gold style system, icons, unified tweens + `Reduced Motion`.
- `ui/regional_map_25d.gd`, `ui/pirate_ocean_map_3d.gd`, `ui/comic_cutscene_player.gd`, `ui/peddler_stall_3d.gd`, `ui/chronicle_codex_panel.gd`, `ui/fujira_studio_intro.gd`, `ui/tavern_event_modal.gd`, `ui/story_interlude_modal.gd`, `ui/act_vi_epilogue_modal.gd`.

## Multiplayer (`scripts/mp/`)
- `mp_authority.gd`: Authoritative host validation, card/bribe/draft adjudication, snapshots.
- `mp_network.gd`, `mp_transport.gd`: ENet lifecycle, reconnects, `LIALO://` invite URI transport.
- `mp_battle_table_3d.gd`, `mp_lobby_overlay.gd`, `mp_config.gd`, `mp_history.gd`, `mp_anim_fx.gd`, `mp_dev_entry.gd`.
