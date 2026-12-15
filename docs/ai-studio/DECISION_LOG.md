# LIALO — Architecture & Production Decision Log (`ADR`)

Searchable record of permanent creative, technical, and workflow decisions affecting future LIALO development. Add new entries via the `decision-log-and-project-memory` skill rather than burying lasting choices in chat logs.

---

### ADR-001 — Unified Art Direction: Central European Woodcut Renaissance
- **Date:** 2026-12-06 (`v0.4.3` -> `v0.5.0`)
- **Decision:** Standardize all 2D, 2.5D, UI, and environment art around Central European woodcut engravings (`#120D08`, `2–3px` outer contours, `1px` cross-hatching), warm aged parchment (`#F0E4CB`), dark walnut chrome (`#17110C`), muted antique gold (`#D6A84C`), and candlelight (`2700K–3200K`), with strict rejection of unreviewed AI pseudo-text, malformed anatomy, or plastic gradients.
- **Alternatives Considered:** Glossy digital fantasy painting or photorealistic PBR props mixed with sketchy cards.
- **Trade-offs & Implications:** Higher upfront review cost (mandatory contact sheets + 12-asset Visual Gold Standard gate before mass `v0.5.0` production), in exchange for an unmistakable coherent indie visual identity.
- **Affected Systems:** `ART_DIRECTION_MASTER.md`, `LialoTheme`, `assets/{cards,characters,maps,lobby,story,ui}/`.
- **Status:** Accepted / Active Baseline.

### ADR-002 — OpenGL 3.3 Compatibility Renderer & Lazy `ResourceStreamer`
- **Date:** 2026-12-06 (`v0.4.2`)
- **Decision:** Target Godot `GL Compatibility` (`OpenGL 3.3`) and load heavy 3D arenas, regional maps, and full card face textures lazily via `ResourceStreamer` rather than preloading every asset at boot.
- **Alternatives Considered:** Preloading all textures on startup or requiring Vulkan-only desktop GPUs.
- **Trade-offs & Implications:** Requires GPU shader prewarming and explicit texture streaming discipline, but keeps Windows EXE memory around `~575 MB` WorkingSet and ensures broad PC compatibility.
- **Affected Systems:** `project.godot`, `scripts/core/resource_streamer.gd`, `scripts/downpour_root.gd`, `shaders/`.
- **Status:** Accepted / Enforced.

### ADR-003 — Play-First Onboarding (`v0.4.3.1`) & Scoped Phase 5b Polish
- **Date:** 2026-12-06 (`v0.4.3.1`)
- **Decision:** Keep the 4-lesson + `PRACTICE_DUEL` `TutorialDirector` architecture (`SHOW -> LET PLAYER TRY -> SHORT FEEDBACK -> CONTINUE`) with raised hands and a non-blocking `MOUSE_FILTER_PASS` top strip (`tutorial_step = 2` isolating interactive lessons from legacy locks). Schedule remaining reading-time tuning and step-allowlist hardening as a small, strictly scoped **Phase 5b** task under `v0.5.0` Phase 5 rather than another tutorial rewrite.
- **Alternatives Considered:** Keeping multi-paragraph dialog overlays or rebuilding onboarding from scratch in `v0.5.0`.
- **Trade-offs & Implications:** Preserves verified `49/49` tutorial functionality while keeping `v0.5.0` polish surgical and low-risk.
- **Affected Systems:** `scripts/tutorial/tutorial_director.gd`, `scripts/battle_table_3d.gd`, `scripts/ui/deck_builder_panel.gd`, `scripts/downpour_root.gd`.
- **Status:** Accepted / Active (`v0.4.3.1` live; Phase 5b queued).

### ADR-004 — `SaveStore` Schema v3 & Mandatory `LIALO_TEST_PROFILE_DIR` Isolation
- **Date:** 2026-12-06 (`v0.4.x`)
- **Decision:** Preserve save compatibility (`SAVE_SCHEMA_VERSION = 3`, `.bak` automatic recovery) and route all automated Godot runs, screenshot captures, and EXE smoke tests through `LIALO_TEST_PROFILE_DIR` instead of `%APPDATA%`.
- **Alternatives Considered:** Running verification suites directly against `user://`.
- **Trade-offs & Implications:** Zero risk of corrupting developer/player campaign saves during automated verification.
- **Affected Systems:** `scripts/core/save_store.gd`, `scripts/lialo_catalog.gd`, all `tools/verify_*.gd`.
- **Status:** Accepted / Mandatory Rule.

### ADR-005 — 10-Locale Extraction Parity & Bundled Font Glyph Discipline
- **Date:** 2026-12-06 (`v0.4.3.1`)
- **Decision:** Maintain exact key, placeholder, and font-glyph parity across all 10 locales (`cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`) via `tools/extract_i18n.py` + `tools/verify_i18n.py --require-all-10`. Disallow unbundled emoji in UI strings (use bundled symbols `✦`, `★`, `✓`, `▸`, `♥`, `♠`, `♣`, `♦`, `⚔`, `—`).
- **Alternatives Considered:** Ad-hoc hardcoded UI strings or CJK glyphs missing fallback fonts.
- **Trade-offs & Implications:** Every UI copy edit requires running extraction and parity checks, guaranteeing zero tofu boxes (`□`) or broken translations at `1366×768`–`1920×1080`.
- **Affected Systems:** `scripts/core/lialo_i18n.gd`, `assets/i18n/`, `scripts/ui/lialo_theme.gd`.
- **Status:** Accepted / Automated Gate.

### ADR-006 — 5-Bus `GameAudio` Architecture & Stage-3 Boss BGM Gating
- **Date:** 2026-12-06 (`v0.4.3`)
- **Decision:** Route all audio through `Master` (capped `<= -0.49 dB`), `Music`, `SFX`, `Ambience`, and `UI`, trigger boss music strictly on `stage_idx >= 3` / Act VI / Endless (`BUG-006` fix), and remove noisy Suno Nov-24 tracks while composing 4 bespoke historical stems (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`) in `v0.5.0`.
- **Alternatives Considered:** Leaving modifier strings overriding all Era BGMs.
- **Trade-offs & Implications:** Historical era music (`bgm_era1..5`) is actually heard during Stages 0–2.
- **Affected Systems:** `scripts/core/game_audio.gd`, `scripts/downpour_root.gd`, `default_bus_layout.tres`, `SOUNDTRACK_AUDIT.md`.
- **Status:** Accepted / Active.

### ADR-007 — Authoritative Host MP & Isolated Friend Integration Branch
- **Date:** 2026-12-06 (`v0.4.2` -> `v0.5.0`)
- **Decision:** Keep host-authoritative validation (`MpAuthority`) and `LIALO://` invite routing (`MpTransport`), isolate external teammate features on `future-update`, and integrate them selectively through `integration/v050-friend-updates` with local-first conflict resolution and mandatory regression verification.
- **Alternatives Considered:** Direct force-merging `future-update` onto release branches.
- **Trade-offs & Implications:** Protects polished UX/art releases while allowing parallel MP/Steam features to land cleanly when verified.
- **Affected Systems:** `scripts/mp/*.gd`, `integration/v050-friend-updates` (planned).
- **Status:** Accepted / Protocol Defined.

### ADR-008 — Progressive-Disclosure Antigravity AI Studio Design
- **Date:** 2026-12-06
- **Decision:** Structure project AI tooling as a thin always-on root brain (`AGENTS.md` + existing `GEMINI.md`), 8 lazy-activated Rules (`.agents/rules/*.md` using `glob`/`model_decision`), and 26 single-discipline Skills (`.agents/skills/*/SKILL.md`) backed by `docs/ai-studio/` memory and stdlib Python validators (`validate_ai_studio.py`, `ai_studio_inspect.py`).
- **Alternatives Considered:** Dumping thousands of lines of instructions into one monolithic `AGENTS.md` or always-on rules.
- **Trade-offs & Implications:** Minimizes baseline context token usage while keeping specialist standards deterministic and easily updatable from feedback.
- **Affected Systems:** `AGENTS.md`, `.agents/rules/`, `.agents/skills/`, `docs/ai-studio/`, `tools/validate_ai_studio.py`.
- **Status:** Accepted / Active.

### ADR-009 — `v0.5.0` Visual Renaissance Polish, WebP `q=0.88` Import Optimization & Stdlib i18n Glyph Verification
- **Date:** 2026-12-09 (`v0.5.0`)
- **Decision:** Keep source PNGs lossless on disk while setting Godot `.import` compression to Lossy WebP (`compress/mode=1`, `compress/lossy_quality=0.88`) specifically on large backdrop/comic/map textures (`assets/story/comics/`, `assets/maps/`, `assets/textures/`, `assets/ui/mp_arena_bg.png`) and retaining lossless `compress/mode=0` on cards, 2.5D characters, relics, and HUD icons. Add a pure-stdlib OpenType/TrueType `cmap` parser fallback (Formats 4 and 12 + TTC) in `tools/verify_i18n.py` so `--require-all-10` glyph verification runs cleanly without third-party `fontTools`.
- **Alternatives Considered:** Compressing cards/characters with lossy WebP (risks sharp woodcut contour ringing) or requiring manual `pip install fonttools` in CI/dev environments.
- **Trade-offs & Implications:** Reduces Windows EXE footprint by ~133 MB (`518.23 MB` -> `384.98 MB`) with zero visible artifacts on maps/comics in OpenGL 3.3, and guarantees offline 10-locale font glyph coverage verification on clean Python installations.
- **Affected Systems:** `tools/v050_optimize_import_compression.py`, `tools/verify_i18n.py`, `assets/{story/comics,maps,textures}/*.import`, `build/windows/v0.5.0/LIALO.exe`.
- **Status:** Accepted / Verified.

### ADR-010 — Non-Blocking `SceneLoadingCoordinator`, Frame-Budgeted `WorldResourceManager`, `CampaignRouteNetwork` & Opt-In 3D Character Prototypes
- **Date:** 2026-12-14 (`integration/world-globe-char-perf-overhaul`)
- **Decision:** Replace synchronous timer callbacks (`SnakeLoadingScreen._mid_cb`) and `ResourceLoader.load()` pending fallbacks with a persistent `SceneLoadingCoordinator` driving a dual-mode `SnakeLoadingScreen` (Live Ouroboros + preloaded Woodcut Fallback), `WorldResourceManager` (`use_sub_threads=true`, external `.glb` texture dependency pre-streaming, `max_finalize_per_frame=2` / `2.5ms` cap, `rc <= 0` LRU eviction), geographic `CampaignRouteNetwork` (`revealed_routes`/`visited_eras` inside Save v3), and opt-in Option C 3D rigs (`use_character_renaissance_prototypes = false` default) for Magister Theodoric and Al Capone while leaving lobby/tavern bar backgrounds untouched.
- **Alternatives Considered:** Merging `feat/world-globe-overhaul` blindly onto `main`, keeping blocking fallbacks hidden behind a timed animation, or forcing experimental 3D characters enabled by default prior to human playtesting.
- **Trade-offs & Implications:** Eliminates visible loading stalls (`103.6 FPS` / `19.43 ms` max during active async batches on RTX 4060 OpenGL 3.3) and preserves production safety (`50/50` encounters, zero Save v3 breakage) while allowing instant human A/B inspection and one-boolean promotion once approved.
- **Affected Systems:** `scripts/core/scene_loading_coordinator.gd`, `scripts/world/{world_resource_manager,campaign_route_network,campaign_world_system,globe_travel_transition}.gd`, `scripts/ui/{snake_loading_screen,global_world_globe_3d,pirate_ocean_map_3d,regional_env_diorama_25d,regional_map_25d}.gd`, `scripts/battle/character_renaissance_rig.gd`, `scripts/battle_table_3d.gd`, `scripts/downpour_root.gd`, `scripts/lialo_catalog.gd`, `shaders/globe_*.gdshader`.
- **Status:** Accepted / Active on `integration/world-globe-char-perf-overhaul`.

### ADR-011 — Campaign Visual Quality Overhaul: Massive Globe (`R=5.4`), 4K Cubic-SDF Cartography, 10 Space Systems & Multi-Material Regional Kits
- **Date:** 2026-12-14 (`feat/campaign-visual-quality-overhaul`)
- **Decision:** Scale `GlobalWorldGlobe3D` to `GLOBE_RADIUS = 5.4` (`CAM_DIST_DEFAULT = 10.15`, `ORBIT_SCROLL_STEP_DEG = 16.0`), upgrade Natural Earth 50m cartography to `4096×2048` strip-assembled textures with an antimeridian-wrapping smooth SDF channel (`globe_woodcut_mask.png`, `process/fix_alpha_border=false`, `A >= 1`) reconstructed via cubic Hermite `sample_sdf_bicubic()` + `fwidth(sdf)` in `shaders/globe_earth.gdshader`, encapsulate 10 OpenGL 3.3 `MultiMeshInstance3D`/shader ambient space systems inside `GlobeSpaceEnvironment`, generate 28 seamless `512×512` regional woodcut albedo+normal textures (`assets/textures/regional_env/`), wire triplanar normal mapping into `shaders/campaign_terrain_3d.gdshader`, and rebuild campaign architecture in Blender 5.3 with true curved semicircular arches, fluted columns, Egyptian cavetto pylons, and open-bowl Colosseum arena tiers shared cleanly via `MeshBatchHelper`.
- **Alternatives Considered:** Keeping `2048×1024` single-pass cartography or enabling `fix_alpha_border=true` on non-alpha data masks (causes axis-aligned SDF flood-fill boxes on extreme zoom), building single-mesh untextured environment blocks, or adding dynamic per-prop `Light3D` nodes that exceed OpenGL 3.3's 7-light surface cap.
- **Trade-offs & Implications:** Delivers razor-sharp coastlines across every zoom range, unmistakable Egyptian and Roman architectural identity, and ~180 FPS across globe and all 5 regional maps on OpenGL 3.3 (RTX 4060, `<= 106` 3D draw calls) while streaming all regional PBR textures through `WorldResourceManager`'s `256 MB` tiered LRU cache.
- **Affected Systems:** `tools/{generate_globe_cartography,generate_regional_env_textures,blender_build_campaign_env_kits,verify_campaign_visual_overhaul,capture_campaign_visual_overhaul_gpu}.*`, `scripts/world/{globe_space_environment,globe_travel_transition,campaign_route_network,world_resource_manager}.gd`, `scripts/ui/{global_world_globe_3d,regional_env_diorama_25d}.gd`, `shaders/{globe_earth,globe_clouds,globe_space_sky,globe_atmosphere,globe_aurora,campaign_terrain_3d}.gdshader`, `assets/maps/`, `assets/textures/regional_env/`, `assets/models/env_kits/`, `reports/CAMPAIGN_VISUAL_OVERHAUL_REPORT.md`.
- **Status:** Accepted / Verified on `feat/campaign-visual-quality-overhaul`.

### ADR-012 — World Globe Space Expansion, Hybrid GIS + Nano Banana LOD Streaming & `92×58` Linear 13-Archetype Egypt Campaign
- **Date:** 2026-12-15 (`feat/globe-egypt-visual-expansion`)
- **Decision:** Expand `GlobeSpaceEnvironment` (`CAM_DIST_DEFAULT = 16.6`, `fov = 48.0`) with a 3D `SunAssembly` + corona, cratered 3D `DistantMoon` (`globe_moon.gdshader`), 2,600 3-shell stars, galaxies, nebulae, and 24 displaced 3D asteroids; stream 5 Natural Earth 50m `1024×1024` regional LOD inset tiles (`PlanetLodStreamer`) plus 4 free Nano Banana toroidally seamless planet detail/cloud textures (`0` Krea credits consumed); expand Egypt (`antika`) via `EgyptCampaignWorldBuilder` to a `92.0×58.0` playable (`192×132` heightfield) 10-region landscape with 13 Blender 5.3 Egyptian architectural archetypes, merged multi-surface foliage LODs, strictly monotonic West-to-East DAG route validated by `CampaignEncounterAtlas.validate_linear_route("antika")`, and `DEFAULT_MEMORY_BUDGET_MB = 384.0` to retain Tier 4 warm caches alongside the higher-res globe/Egypt asset budgets.
- **Alternatives Considered:** Generating fictional global geography in AI image models (rejected in favor of real Natural Earth 50m GIS elevation/coastlines combined with seamless AI material detail), leaving Egypt at `44×28` with 4 building types and circular UI wrap-around, or keeping `256 MB` uncompressed-RGBA8 budget which starved Tier 4 warm cache after adding 4K maps + 1K planetary layers.
- **Trade-offs & Implications:** Sustains `187.3 FPS` on Globe and `156.4 FPS` (`115` draw calls) on `92×58` Egypt in OpenGL 3.3 at `1920×1080` while leaving the other 4 historical eras (`rim`, `stredovek`, `objavy`, `prohibicia`) and core card combat untouched.
- **Affected Systems:** `scripts/world/{globe_space_environment,planet_lod_streamer,egypt_campaign_world_builder,encounter_location_3d,region_weather_controller,world_resource_manager}.gd`, `scripts/ui/{global_world_globe_3d,regional_env_diorama_25d,regional_map_25d}.gd`, `scripts/campaign/campaign_encounter_atlas.gd`, `shaders/{globe_earth,globe_clouds,globe_space_sky,globe_atmosphere,globe_sun,globe_sun_corona,globe_moon,globe_star_twinkle,egypt_campaign_terrain,desert_heat_haze}.gdshader`, `assets/textures/planet/`, `assets/maps/planet_lod/`, `assets/models/env_kits/egypt/`, `tools/{process_planet_textures,build_planet_lod_tiles,blender_build_egypt_architecture_kit}.py`, `tools/{verify_globe_egypt_expansion,capture_globe_egypt_expansion_gpu}.gd`, `LIALO_GLOBE_EGYPT_VISUAL_EXPANSION_REPORT.md`.
- **Status:** Accepted / Verified on `feat/globe-egypt-visual-expansion`.

---

## Template for New Decisions

```markdown
### ADR-XXX — Short Title
- **Date:** YYYY-MM-DD (milestone/version)
- **Decision:** What was chosen and why.
- **Alternatives Considered:** Options rejected.
- **Trade-offs & Implications:** Costs, benefits, and constraints introduced.
- **Affected Systems:** Exact paths or modules.
- **Status:** Proposed | Accepted | Superseded by ADR-YYY
```
