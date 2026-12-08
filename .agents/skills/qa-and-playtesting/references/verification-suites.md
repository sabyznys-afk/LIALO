# LIALO Automated Verification Suites (`tools/`)

Always run with `$env:LIALO_TEST_PROFILE_DIR` pointing to a scratch directory and `NotificationTimeoutSeconds <= 120`.

## Core & Integrity Suites (Godot Headless)

| Script (`res://tools/...`) | Domain Covered |
| :--- | :--- |
| `verify_v0431_tutorial_recovery.gd` | Tutorial Academy `mouse_filter`, Lessons 1–3 end-to-end play, Lesson 4 Deck Builder -> Practice Duel (`49` checks) |
| `verify_v043_player_experience.gd` | `SaveStore` isolation, `TutorialDirector` contract, `DeckBuilderPanel`, `BUG-004..007`, `UiMotion`, `ResourceStreamer` (`97` checks) |
| `verify_alpha_readiness.gd` | `29/29` 4-layer 2.5D chars, `27` comics, regional maps, `.bak` save recovery, `export_presets.cfg`, studio intro (`15` checks) |
| `verify_engine_30.gd` | 30-item engine & campaign mechanics (`ScoringEngine`, `BattleRulesEngine`, pile inspector, resonance, seeded RNG) (`28` checks) |
| `verify_v041_campaign_integrity.gd` | All 5 objectives, boss phases, Act VI contracts, bribes, taxes (`41` checks) |
| `verify_v041_mp_integrity.gd` | MP authority validation, reconnects, all 4 MP game modes (`22` checks) |
| `verify_v042_world_identity.gd` | `17` encounter rules, `20` stops, `12` contracts, `14` events, relationships, era atmosphere, MP seat HUDs (`134` checks) |
| `verify_progression_mp.gd` | Progression migration, MP config, relics, turn timers, historical waves (`OK 1`–`OK 13`) |
| `verify_i18n_ui.gd` | UI layout overflow across `de/ru/zh_CN/ja/ko` & `ComicCutscenePlayer` centering (`46` checks) |
| `verify_i18n_runtime.gd` | 10-language pack counts, CJK fallbacks, symbol font, plural rules (`28` checks) |
| `verify_audio_mix.gd` | 5-bus mixer, Master limiter, `duck_bgm`, press-kit stems, MP Lobby card states (`26` checks) |
| `verify_story_comics.gd` | 27 layered comics / SFX audio presence |
| `verify_power_25d_p2b.gd` | 15/15 True-3D Power Cards + 5 era Power Cards + 4/4 SFX stems |

## Python Validators & Helpers

| Script (`python tools/...`) | Purpose |
| :--- | :--- |
| `verify_i18n.py --require-all-10` | Validates 100% key, placeholder, and glyph parity across all `10` locales (`3,207` EN keys) |
| `validate_ai_studio.py` | Validates `AGENTS.md`, `GEMINI.md`, `.agents/hooks.json`, Rules frontmatter/budgets, Skills/links/overlap, `docs/ai-studio/` |
| `ai_studio_inspect.py {summary,tests,assets,changes}` | Read-only AI Studio dashboard, suite discovery, PNG header/size audit, and diff-to-test advisor |
