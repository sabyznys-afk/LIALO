# LIALO — Project Context Snapshot

**Last Updated:** 2026-12-08  
**Active Version:** `Chronicles Expansion v0.4.3.1` (`export_presets.cfg`: `0.4.3.1`, Windows Desktop -> `build/windows/v0.4.3.1/LIALO.exe`)  
**Branches:**
- `main`: `v0.4.3` baseline (`efb8922`)
- `fix/v0.4.3.1-tutorial-recovery`: `v0.4.3.1` playable tutorial recovery + `v0.5.0` / Phase 5b roadmap additions (`a558e72`)
- `future-update`: parallel friend-contributed MP/Steam work queued for curated `v0.5.0` integration (`5c53667`)
- `integration/v050-friend-updates`: closed Historical Pre-Phase 5 (Legacy Phase 5a/5b) friend + tutorial integration complete (`3204a25` — `PHASE_5_IMPLEMENTATION_REPORT.md`)
- `release/v0.5.0-visual-renaissance`: active `v0.5.0` branch (Phase 0 `VERIFIED`; **Official `v0.5.0` Phase 5 — Animation, Idle Personality & Card Combat Feel**, Tasks 0–5 implemented & `READY FOR REVIEW` in [`V050_IMPLEMENTATION_REPORT.md`](../../V050_IMPLEMENTATION_REPORT.md); Phases 1–4 art passes remain `NOT STARTED` on this branch)

---

## 1. Runtime Environment & Commands

| Tool / Artifact | Exact Path | Role |
| :--- | :--- | :--- |
| **Godot Console Binary** | `Godot_v4.7.2-stable_win64_console.exe` *(local Godot `4.7.2.stable` install or `PATH`)* | Headless verification, OpenGL capture, Windows release export |
| **Main Scene** | `scenes/main.tscn` -> `scripts/downpour_root.gd` (`DownpourRoot`) | Root screen coordinator, lobby, audio routing, match launch |
| **Autoloads** | `GameEvents` (`scripts/core/game_events.gd`), `GameAudio` (`scripts/core/game_audio.gd`) | Event bus and 5-bus audio mixer (`Master`, `Music`, `SFX`, `Ambience`, `UI`) |
| **Core Render Config** | `project.godot` | Godot `4.7`, `GL Compatibility` (`OpenGL 3.3`), `1366×768` base (`canvas_items`, `expand`) |
| **Real User Saves** | `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\` | `lialo_profile.cfg`, `lialo_options.cfg` — **must isolate with `LIALO_TEST_PROFILE_DIR` during tests** |
| **AI Studio Validator** | `tools/validate_ai_studio.py`, `tools/ai_studio_inspect.py` | Customization lint, broken-link check, test/asset/diff inspection |

---

## 2. Major Working Systems (`scripts/`)

| Domain | Key Scripts | Verified Scale |
| :--- | :--- | :--- |
| **Combat & Scoring** | `battle_table_3d.gd`, `scoring_engine.gd`, `scripts/battle/battle_rules_engine.gd`, `encounter_integrity_resolver.gd`, `encounter_rules_engine.gd` | *Prší* suits/ranks, multi-card combos/slams, Knight/Mage/Thief/Merchant classes, Heart HP, 17 encounter rules |
| **Campaign & Lore** | `lialo_catalog.gd`, `scripts/campaign/{campaign_stop_profiles,campaign_expansion_data,campaign_event_director,campaign_story_data,character_relationship_system,lore_codex_data}.gd` | 5 Eras, 20 stops, 12 side contracts, 14 tavern events, 5 factions, NPC relationships, Act VI + 3 endings, 27 comics |
| **Tutorial & Deck Builder** | `scripts/tutorial/tutorial_director.gd`, `scripts/ui/tutorial_academy_modal.gd`, `scripts/ui/deck_builder_panel.gd` | 4 interactive lessons + clean `PRACTICE_DUEL` against Theodoric; 3-pillar Deck Builder with presets |
| **Multiplayer** | `scripts/mp/{mp_authority,mp_network,mp_transport,mp_battle_table_3d,mp_lobby_overlay,mp_config,mp_history}.gd` | FFA, 2v2 Pact, King of the Table, Co-op Seal Raid; `LIALO://` invite URI; LAN/VPN ready |
| **Art, 2.5D & VFX** | `scripts/battle/{character_rig_3d,character_motion_profiles,era_environment_director,tavern_scene_builder,tavern_reality_shift}.gd`, `toon_style.gd`, `fx_lib.gd`, `cinematic_director.gd`, `camera_recoil_spring.gd` | 29 `2.5D` character rigs (`768×1024` 4-layer, 6 personality archetypes, planar 2.5D registration), 53 cards (`540×810`), 5 era lighting/prop profiles |
| **UI, Audio & Perf** | `scripts/ui/{lialo_theme,lialo_icons,ui_motion,regional_map_25d,comic_cutscene_player,peddler_stall_3d}.gd`, `scripts/core/{lialo_i18n,save_store,resource_streamer,game_audio}.gd` | 10 locales (`3,247` keys), `Reduced Motion` / `Large Text` / `Colorblind`, lazy era + 25D battle texture eviction (`FR-001`) |

---

## 3. Canonical Art & Audio Targets

- **Cards (`assets/cards/`):** `540×810` RGBA engraved fronts/backs; zero corner twigs or illegible suit/rank marks.
- **2.5D Characters (`assets/characters/25d/`):** `768×1024` RGBA 4-layer stacks (`L1_torso`, `L2_head`, `L3_prop`, `glow`); zero protruding desk horizon wings.
- **Environments & Maps (`assets/lobby/`, `assets/maps/`):** `1376×768` woodcut scenes; strictly zero AI faux-text (`"umuuenes"`, `"10480"`, etc. already purged in `v0.4.3`).
- **Audio (`assets/audio/`):** Sustainable BGM envelope `-15.0` to `-17.0 LUFS`, peaks `< -1.0 dBFS`, `AudioEffectLimiter <= -0.49 dB` on `Master`. Missing `v0.5.0` custom stems tracked in `SOUNDTRACK_AUDIT.md`.

---

## 4. Known Technical Constraints & Active Priorities

1. **Headless Renderer (`--headless`):** Dummy renderer never emits `RenderingServer.frame_post_draw`; GPU capture scripts must run with `--rendering-driver opengl3`.
2. **Large Coordinator Files:** `scripts/battle_table_3d.gd` (~21.4k lines) and `scripts/downpour_root.gd` (~9.2k lines) have high merge-conflict sensitivity; prefer extracting helper logic into modular scripts under `scripts/battle/` or `scripts/ui/`.
3. **Interactive Window Focus:** Background automation shells without foreground window focus simulate clicks/keys via SceneTree/signal calls; human desktop feel-testing uses [`LIALO_TUTORIAL_PLAYTEST_GUIDE.md`](../../LIALO_TUTORIAL_PLAYTEST_GUIDE.md).
4. **Immediate Roadmap (`TO-DO-LIST.md`):** Execute **LIALO `v0.5.0` Visual Renaissance** on `release/v0.5.0-visual-renaissance`: Phase 0 is `VERIFIED`, **Official `v0.5.0` Phase 5 (Animation, Idle Personality & Card Combat Feel)** Tasks 0–5 are implemented & `READY FOR REVIEW` (pending human playtest + Phases 1–4 art lock), while **Phases 1–4** (12-asset Vertical Slice, 29-rig art polish/rebuild, Environments, Cards/Relics/UI art) remain `NOT STARTED` on this branch (friend's parallel `art/v0.5.0-art-renaissance` branch holds the art overhaul for post-Task-4 integration). Closed Historical Pre-Phase 5 (`integration/v050-friend-updates`) is archived in `PHASE_5_IMPLEMENTATION_REPORT.md`; `FR-004`–`FR-006` remain deferred post-`v0.5.0`.
