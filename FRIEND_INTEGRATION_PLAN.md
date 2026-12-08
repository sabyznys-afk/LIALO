# LIALO — Friend Parallel Workstream & Mini-Update Integration Plan

**Phase:** `v0.5.0` Phase 5 — Parallel Workstreams & Friend's Mini-Update Integration  
**Integration Branch:** `integration/v050-friend-updates`  
**Audited Source Branch:** `future-update` (`5c536671e04e94559d812bed2a4f49078fffc93d`, ahead of `main` `efb8922`)  
**Protected Baseline:** `fix/v0.4.3.1-tutorial-recovery` (`a558e72`) + `chore/lialo-ai-studio-portable` (`36705bf`)  
**Last Audited:** 2026-12-06

---

## 1. Integration Protocol & File Ownership Rules

To prevent merge conflicts and protect both contributors' work during Phase 5 and `v0.5.0`:

1. **Delivery & Inspection First:** Incoming teammate work arrives on `future-update` (or a dedicated teammate feature branch). Never blind-merge a diverged branch onto `main` or `release/v0.5.0-visual-renaissance`; always inspect full diffs (`git log --stat`, `git show <sha>`) first.
2. **Semantic Cherry-Pick / Selective Integration:** Integrate approved features onto `integration/v050-friend-updates` in small, logically separated commits preserving original authorship/commit provenance.
3. **Conflict Resolution Policy:**
   - Preserve orthogonal remote gameplay/MP additions intact.
   - Prefer locally curated art (`v0.4.2`/`v0.4.3` bespoke `768×1024` 4-layer cutouts), Tutorial (`v0.4.3.1` + Phase 5b Tutorial Polish), UI (`LialoTheme`), and localization (`3,218` keys across 10 locales) on direct overlaps.
   - Wrap any newly integrated player-facing text in `_tr(...)` / `LialoI18n.tr_text(...)` and pass `python tools/verify_i18n.py --require-all-10`.
4. **Exclusive Shared-File Ownership Matrix:**
   - `scripts/battle_table_3d.gd` (~21.4k lines): Single writer at a time (currently owned by Phase 5b Tutorial Polish; extract new systems into `scripts/battle/*.gd`).
   - `scripts/downpour_root.gd` (~9.2k lines): Integration Lead only; hook via minimal 3-line calls.
   - `scripts/mp/*.gd`: Safe parallel lane for teammate MP features (`MpDraftEngine`, `MpAuthority`, `SteamMpBridge`), verified via `verify_v041_mp_integrity.gd` + `verify_progression_mp.gd`.
   - `assets/i18n/*/*.json`: Merged sequentially after code extraction (`extract_i18n.py` + `verify_i18n.py --require-all-10`).
5. **Post-Merge Verification Gate:** Every integrated commit must pass `verify_phase5b_tutorial_polish.gd`, `verify_v0431_tutorial_recovery.gd`, `verify_v043_player_experience.gd`, `verify_v041_campaign_integrity.gd`, `verify_v041_mp_integrity.gd`, `verify_engine_30.gd`, and `verify_i18n.py --require-all-10` under isolated `LIALO_TEST_PROFILE_DIR`.

---

## 2. Discovered `future-update` Commits (Full Branch Inventory)

Audited via `git branch -a`, `git log --stat --no-merges main..future-update`, and `git show <sha>`:

- `ee40882eb9e3f104821bcfccf5990493e4fce03a` — `feat(v0.4.1): Waves 1-3 - MP Draft (Triple/Mega), Character Passives, Steam 1v1 Bridge, Ranked Ladder, RAM Eviction, 4 Boss Portraits & Campaign QOL` (`84` files: `26` scripts/docs/tools + `58` boss portrait binaries/imports; `krejcis`)
- `9cf99018847463efdda935a7cbcb6a27ec52ecf4` — `chore(release): bump version to v0.4.2` (`3` files: `export_presets.cfg`, `scripts/lialo_catalog.gd`, `tools/verify_alpha_readiness.gd`)
- `73d162f` — Merge commit (`expansion/v0.4.2-world-identity` into older `main`)
- `5c536671e04e94559d812bed2a4f49078fffc93d` — `docs: update TO-DO-LIST with v0.4.2 remaining items and v0.4.3 UX overhaul roadmap` (`TO-DO-LIST.md`)

No other unmerged teammate branches exist on `origin`.

---

## 3. Incoming Feature Ledger & `v0.5.0` Disposition

| Feature ID | Feature Name | Author | Source Branch | Commit | Changed Files | Dependencies | Test Status | Integration Status | Final Destination |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`FR-001`** | Texture RAM Eviction (`Toon.evict_texture`, `clear_era_textures`, `trim_texture_cache`) | Friend (`krejcis`) | `future-update` | `ee40882` | `scripts/toon_style.gd`, `scripts/downpour_root.gd` (2-line `_switch_to` hook), `scripts/ui/regional_map_25d.gd` (preserved local `ResourceStreamer`), `scripts/ui/pirate_ocean_map_3d.gd`, `scripts/ui/comic_cutscene_player.gd` | `ToonStyle` cache, `ResourceStreamer` | **Verified** (`13` headless suites PASS on `integration/v050-friend-updates`) | **Merged & Verified** | **`INCLUDE IN v0.5.0`** |
| **`FR-002`** | Campaign QOL (`GameEvents.custom_toast_requested`, Map Deck Synergy Pill, Auto-Tavern Event Cadence, Codex tweaks) | Friend (`krejcis`) | `future-update` | `ee40882` | `scripts/core/game_events.gd`, `scripts/ui/chronicle_toast_manager.gd`, `scripts/ui/regional_map_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`, `scripts/ui/chronicle_codex_panel.gd`, `scripts/downpour_root.gd` | `GameEvents`, `LialoI18n` (must localize hardcoded English synergy pill string `"Power %d/3 • Relics %d/%d"` across 10 locales) | Verified (144-check verify_phase5a_fr002_fr003.gd + OpenGL 1366x768/1920x1080) | **Merged & Verified** | **`INCLUDE IN v0.5.0`** |
| **`FR-003`** | MP 4 Champion Passives (`CHAR_GUILLOTINE`, `CHAR_MISTBLADE`, `CHAR_JESTER`, `CHAR_MONARCH`) + 1v1 Turn Timeout | Friend (`krejcis`) | `future-update` | `ee40882` | `scripts/mp/mp_authority.gd`, `scripts/mp/mp_config.gd`, `scripts/mp/mp_battle_table_3d.gd` | `MpAuthority` authoritative RPCs, `MpConfig`, 10-locale passive descriptions | Verified (144-check suite incl. localhost ENet) | **Merged & Verified** | **`INCLUDE IN v0.5.0`** |
| **`FR-004`** | MP Triple / Mega Draft (`MpDraftEngine`, `MpDraftModal`, `MpDevEntry`) | Friend (`krejcis`) | `future-update` | `ee40882` | `scripts/mp/mp_draft_engine.gd` (605 lines), `scripts/ui/mp_draft_modal.gd` (387 lines), `scripts/mp/mp_dev_entry.gd` (102 lines), `scripts/mp/mp_lobby_overlay.gd` | `LialoTheme` walnut/gold UI parity, 10-locale extraction, MP lobby regression | Unverified on `v0.4.3.1`; large unlocalized UI surface | **Deferred** (needs `v0.5.0` UI theme & i18n pass) | **`MERGE BUT DEFER`** |
| **`FR-005`** | Ranked ELO Ladder & Shared Florins (`MpHistory`, `SaveStore`) | Friend (`krejcis`) | `future-update` | `ee40882` | `scripts/mp/mp_history.gd`, `scripts/mp/mp_config.gd`, `scripts/core/save_store.gd`, `scripts/mp/mp_lobby_overlay.gd` | `SaveStore` (`SAVE_SCHEMA_VERSION = 3`) migration safety, economy balance | Unverified against `v0.4.3.1` save schema | **Deferred** (requires SaveStore audit) | **`MERGE BUT DEFER`** |
| **`FR-006`** | Steam 1v1 P2P Bridge (`SteamMpBridge`, dual-transport `MpNetwork`, `STEAMWORKS_SETUP.md`) | Friend (`krejcis`) | `future-update` | `ee40882` | `scripts/mp/steam_mp_bridge.gd` (295 lines), `scripts/mp/mp_network.gd` (+185 lines), `docs/STEAMWORKS_SETUP.md` | External **GodotSteam GDExtension (`addons/godotsteam/`)** + real Steam AppID (not yet delivered) | Local fallback only; live Steam P2P unverified | **`PENDING_EXTERNAL_DELIVERY`** (GodotSteam + AppID) | **`MERGE BUT DEFER`** |
| **`FR-007`** | Earlier 4 Boss Portraits (`exp_barnabas`, `exp_ptolemos`, `exp_unnamed_scribe`, `exp_vaelen`) & `battle_table_3d.gd` mapping | Friend (`krejcis`) | `future-update` | `ee40882` | `assets/characters/25d/exp_*`, `assets/characters/25d_multi/exp_*`, `scripts/battle_table_3d.gd` | Superseded by local `v0.4.2`/`v0.4.3` curated 8-character bespoke `768×1024` 4-layer cutouts | Superseded | **Excluded** (keep local curated art) | **`KEEP OUTSIDE v0.5.0`** |
| **`FR-008`** | Legacy `v0.4.2` Version Bump & Outdated `TO-DO-LIST.md` | Friend (`krejcis`) | `future-update` | `9cf9901`, `5c53667` | `export_presets.cfg`, `scripts/lialo_catalog.gd`, `tools/verify_alpha_readiness.gd`, `TO-DO-LIST.md` | Superseded by `v0.4.3.1` release & `v0.5.0` Master Directive | Superseded | **Excluded** | **`KEEP OUTSIDE v0.5.0`** |
| **`FR-009`** | Manual QA of 20 Power Cards & Animations (`TO-DO-LIST.md` Friend Checklist) | Friend | *(Manual Playtest)* | *(None yet)* | Playtest feedback notes in `TO-DO-LIST.md` | Human playtest on `v0.4.3.1` / `v0.5.0` | Pending human execution | **`PENDING_EXTERNAL_DELIVERY`** | **`INCLUDE IN v0.5.0`** (feedback input for Phase 6) |

---

## 4. Recommended Integration Sequence

1. **Completed First (Phase 5b Milestone — Current Branch):** Land and verify **Phase 5b Tutorial Polish** (Reading Time, Instruction Persistence & Guided Input Control) on `integration/v050-friend-updates` so player onboarding has zero reading-time or bypass regressions before any remote merges.
2. **Next Selective Cherry-Pick Wave (`FR-001` → `FR-003`):**
   - Commit A: Integrate **`FR-001`** (Texture RAM Eviction in `toon_style.gd` + screen-switch/map-close trims) and measure memory residency.
   - Commit B: Integrate **`FR-002`** (Campaign QOL + localized Map Synergy Pill + `GameEvents.custom_toast_requested`) with full 10-locale parity.
   - Commit C: Integrate **`FR-003`** (4 MP Champion Passives + 1v1 turn timeout in `mp_authority.gd` / `mp_config.gd`) and run `verify_v041_mp_integrity.gd` + `verify_progression_mp.gd`.
3. **Deferred Wave (`FR-004`, `FR-005`, `FR-006`):** Keep outside the immediate `v0.5.0` Visual Renaissance critical path until `SaveStore` schema audit (`FR-005`), `LialoTheme` + 10-locale UI pass (`FR-004`), and external GodotSteam binaries/AppID (`FR-006`) are ready.

---

## 5. Risk Register

| Risk | Mitigation |
| :--- | :--- |
| Overwriting curated `v0.4.2`/`v0.4.3` art or `v0.4.3.1` + Phase 5b tutorial code | Never merge `future-update` wholesale; cherry-pick/port only `FR-001`–`FR-003` hunks and discard `FR-007`/`FR-008`. |
| Unlocalized English strings breaking `verify_i18n.py --require-all-10` | Audit every ported UI string in `FR-002`/`FR-003` through `extract_i18n.py` and translate all 10 locales before commit. |
| Save compatibility regression from Ranked/Shared Florin keys (`FR-005`) | Deferred until dedicated `SaveStore` v3 backward-compatibility test is written and verified under `LIALO_TEST_PROFILE_DIR`. |
| Waiting idly for unpushed friend work (`FR-006`, `FR-009`) | Marked `PENDING_EXTERNAL_DELIVERY`; independent Phase 5b & `v0.5.0` work proceeds uninterrupted. |

