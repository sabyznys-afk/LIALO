# LIALO — Never-Get-To Backlog & Automation Candidates

Central tracker for valuable but non-urgent improvements, technical debt, and recurring manual chores deferred outside active hotfixes. Agents must **not** silently execute these items mid-task; review them during milestone planning or when converting repetitive chores into scripts/skills.

---

| ID | Category | Item | Expected Value | Effort | Dependencies | Priority | Automatable? | Target |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `NB-01` | UX | **Phase 5b Tutorial Polish:** Dynamic reading timers + strict per-step allowlist validation (`LIALO_TUTORIAL_POLISH_REPORT.md`) | High (smooth human pacing, zero accidental bypass) | M | `v0.4.3.1` tutorial baseline | P1 | Partial (tests) | `v0.5.0` Phase 5b |
| `NB-02` | Art | Repaint stylized spell cards in `assets/lobby/menu_bg.png` into candlelit parchment cards matching `SPEC_*` woodcuts | High (removes lobby art clash) | M | `V050_VISUAL_GOLD_STANDARD.md` | P1 | Partial (crop/pack) | `v0.5.0` Phase 3 |
| `NB-03` | Art | Upgrade remaining core & boss cards (`assets/cards/`) with uniform `540×810` corner ornaments + subtle foil/paper bump shaders | High (tabletop flagship craft) | L | Gold Standard cards approved | P1 | Partial (batch pack) | `v0.5.0` Phase 4 |
| `NB-04` | Art | Multi-frame idle/anticipation/reaction overlays for key 2.5D bosses & Seal Guardians | High (character life & charm) | L | Canonical Character Sheets | P2 | Partial (rig build) | `v0.5.0` Phase 2 |
| `NB-05` | UI / Art | Upgrade `LialoIcons` key emblems from raster to crisp high-DPI/SVG at `3840×2160` | Medium (4K razor-sharp HUD) | M | Gold Standard UI frames | P2 | Partial | `v0.5.0` Phase 4 |
| `NB-06` | Art / Env | Interactive animated harbor water & subtle weather layers on `region_*.png` maps | Medium (world map vitality) | M | Phase 3 map repaint | P3 | Partial (shader) | `v0.5.0` Phase 3 |
| `NB-07` | Animation | Audit & unify cross-screen tween timings (`ComicCutscenePlayer`, `CampaignRewardsModal`, `MpBattleTable3D`) with `UiMotion` + `Reduced Motion` | Medium (cohesive studio feel) | M | `UiMotion` baseline | P2 | Yes (grep check) | `v0.5.0` Phase 6 |
| `NB-08` | Audio | Compose 4 dedicated stems (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`) & verify commercial licenses | High (stops audio stem sharing) | M | Audio direction & ElevenLabs/composer | P1 | Partial (ebur128 check) | `v0.5.0` Phase 7 |
| `NB-09` | Audio / Perf | Deduplicate 36 SHA-256 identical SFX file groups via alias mapping once `verify_power_25d_p2b` / `verify_story_comics` assertions migrate cleanly | Medium (smaller build size) | S | Test suite update approval | P3 | Yes (Python) | `v0.5.0` Phase 9 |
| `NB-10` | Engineering | Extract self-contained tutorial HUD strip, shop UI, or VFX helpers from `battle_table_3d.gd` (`21.4k` lines) into `scripts/battle/` modules | High (halves merge conflicts) | L | Regression sweep green | P2 | Partial | `v0.5.0`+ |
| `NB-11` | Gameplay / MP | Curated triage & merge of `future-update` commits (`MpTransport`, Steam 1v1, Ranked, MP Draft) onto `integration/v050-friend-updates` | High (preserves teammate work) | M | Phase 5 merge window | P1 | Partial (diff scan) | `v0.5.0` Phase 5 |
| `NB-12` | Performance | Per-era texture VRAM budget profiler & mipmap/compression audit under OpenGL 3.3 | Medium (guards frame pacing) | M | `ResourceStreamer` | P2 | Yes (`verify_` bench) | `v0.5.0` Phase 9 |
| `NB-13` | QA | Multi-process headless 4-peer ENet integration harness (`Host + 3 Clients`) testing reconnect + Ranked sync | Medium (reduces manual MP QA) | M | Clean port binding in CI/PC | P2 | Yes (Python+Godot) | `v0.5.0` Phase 5/10 |
| `NB-14` | Tooling | Automated contact-sheet generator (PIL/OpenGL grid) assembling `assets/cards/`, `assets/characters/25d/`, and `assets/maps/` thumbnails | High (1-glance style consistency QA) | S | Python + Pillow/Godot | P1 | Yes | `v0.5.0` Phase 0/1 |
| `NB-15` | Release | Steamworks build checklist (AppID manifest, depot exclusions, cold-boot timing, crash log hygiene) | Medium (storefront readiness) | S | Steamworks SDK integration | P3 | Partial | Post-`v0.5.0` |
| `NB-16` | Docs | Keep `tools/verify_*.gd` coverage table in sync when adding new test suites (`ai_studio_inspect.py tests`) | Low (prevents stale test docs) | XS | None | P3 | Yes (`ai_studio_inspect.py`) | Continuous |

---

- **Post-5-Era Expansion Roadmap (Gated):** See [`docs/development/FUTURE_ERAS_EXPANSION_TODO.md`](../development/FUTURE_ERAS_EXPANSION_TODO.md) for the 4 future eras (Vikings, Samurai, Maori / Pacific, Inca Empire) to be built **only after** the existing 5 eras are finalized.
