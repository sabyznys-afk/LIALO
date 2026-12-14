# LIALO — Project Context Snapshot

**Last Updated:** 2026-12-14  
**Active Version:** `Campaign Overhaul & Visual Renaissance v0.5.1` (`main` @ `bbfb7f9`, `export_presets.cfg`: `0.5.0`, Windows Desktop -> `build/windows/v0.5.0/LIALO.exe`)  
**Branches:**
- `main`: unified `v0.5.1` campaign overhaul + PR #5 performance + PR #6 art gallery (`bbfb7f9`)
- `future-update`: parallel friend-contributed MP/Steam work queued for post-`v0.5.0` (`FR-004`–`FR-006`)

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
4. **Immediate Roadmap (`V050_PRODUCTION_TRACKER.md`):** **LIALO `v0.5.0` Visual Renaissance** on `main` has completed Audit Closure, Phases 1–4 & 6 art polish (`READY FOR REVIEW`), Phase 5 Tasks 0–5 (`READY FOR REVIEW`), Phase 8 (33/35 automated suites `EXIT=0` + OpenGL 3.3 GPU QA + `verify_i18n.py` 100% glyph pass), Phase 9 (`build/windows/v0.5.0/LIALO.exe` compressed to `384.98 MB` & 10s OpenGL smoke-tested), and Phase 10 docs ([`V050_FINAL_QA_REPORT.md`](../../V050_FINAL_QA_REPORT.md), [`CHANGELOG.md`](../../CHANGELOG.md), [`V050_VISUAL_GOLD_STANDARD.md`](../../V050_VISUAL_GOLD_STANDARD.md), [`V050_PLAYTEST_CHECKLIST.md`](../../V050_PLAYTEST_CHECKLIST.md)). Remaining gates: 4 bespoke composer BGM tracks (`Phase 7`), human foreground playtest, and `FR-004`–`FR-006` post-`v0.5.0` on `future-update`.
