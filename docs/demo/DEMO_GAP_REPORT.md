# LIALO — Windows Demo Gap Report (Day 1: December 20–21, 2026)

**Branch:** `feat/ch1-bw-motion-comics`  
**Engine:** Godot `4.7.2.stable`, `GL Compatibility` (OpenGL 3.3)  
**Target Deadline:** December 23, 2026  
**Scope:** Playable standalone Windows demo — **Prehistoric Ukraine → Ancient Egypt → Imperial Rome**

---

## 1. Baseline Verification Results (Actually Executed)

| Script | Result | Details |
|---|---|---|
| `tools/verify_story_comics.gd` | **PASS** (`EXIT=0`) | `VERIFY STORY & MOTION-COMICS v2.0: ALL CHECKS PASSED` |
| `tools/verify_campaign_encounters.gd` | **PASS** (`EXIT=0`) | `695 passed, 0 failed` across 50 encounters (5 eras × 10) |
| `tools/verify_egypt_rome_campaigns.gd` | **PASS** (`EXIT=0`) | `240 passed, 0 failed` (`antika` + `rim` verified) |
| `tools/verify_campaign_overhaul.gd` | **PARTIAL** (`EXIT=1`) | `211 passed, 4 failed` (1 gameplay assertion: `RegionalMap25D('antika') unlocked landmark 0 launches encounter immediately`; 3 stale doc baseline checks) |
| Standalone EXE export (`dist/demo/LIALO_Demo.exe`) | **PASS** | `EXPORT_EXIT=0`, `704.07 MB` embedded PCK, `511.06 MB` ZIP |
| 10s OpenGL 3.3 smoke test (exported EXE) | **PASS** | `HAS_EXITED=False`, `RESPONDING=True`, `RAM=357.7 MB`, `STDERR_LINES=0` |

---

## 2. Campaign Flow & Architecture Map

```text
Main Menu (downpour_root.gd)
  └─► Campaign Selection (ScreenState.WORLD_3D / GlobalCampaignAtlas2D)
        ├─► [GAP] COMIC_GLOBAL_OPENING auto-play on first entry (currently COMICS_ENABLED = false)
        ├─► Era Selection (LialoCatalog.ERA_ORDER vs CHAPTER_1_TIMELINE_ORDER)
        │     ├─► pravek_ua  [MISSING from ERA_ORDER & CampaignEncounterAtlas]
        │     ├─► antika     [DONE — 10 playable encounters]
        │     └─► rim        [DONE — 10 playable encounters]
        ├─► Regional Map / Encounter Selection (regional_map_25d.gd)
        ├─► 3D Card Duel (BattleTable3D — ScoringEngine + BattleRulesEngine)
        ├─► Victory / Rewards (campaign_rewards_modal.gd + Florins + unlocks)
        ├─► Deck Builder / Small Hub (deck_builder_panel.gd)
        └─► Persistent Save (SaveStore — user://lialo_profile.cfg, atomic + backup)
```

---

## 3. Gap & Status Matrix

| Requirement | Current Status | Gap / Action Needed |
|---|---|---|
| Core Prší card game, scoring, special cards, AI | **DONE** | Reused directly; zero rewrite needed |
| Ancient Egypt (`antika`) playable encounters | **DONE** | 10 encounters verified (`verify_egypt_rome_campaigns.gd`) |
| Imperial Rome (`rim`) playable encounters | **DONE** | 10 encounters verified (`verify_egypt_rome_campaigns.gd`) |
| **Prehistoric Ukraine (`pravek_ua`) playable campaign** | **NOT STARTED → IN PROGRESS** | Exists in `CHAPTER_1_TIMELINE_ORDER` and `campaign_story_data.gd`, **missing** from `ERA_ORDER`, `ERA_BASE_TARGETS`, `CLASSIC_BASE_TARGETS`, `CLASSIC_STAGE_MULTS`, `CAMPAIGN_UNLOCK_LADDER`, and `CampaignEncounterAtlas.ENCOUNTERS_BY_ERA` |
| **Sequential Demo Unlocks (`Prehistory → Egypt → Rome`)** | **NOT STARTED → IN PROGRESS** | `is_era_unlocked()` unlocks both `pravek_ua` and `antika` immediately; add `DEMO_CAMPAIGN_ORDER` & `is_demo_era_unlocked()` |
| Save/Load persistence (`SaveStore`, atomic backup) | **DONE** | Existing `user://lialo_profile.cfg` + `lialo_options.cfg` verified in exported EXE |
| `COMIC_GLOBAL_OPENING` on first entry to campaign select | **IMPLEMENTED, UNVERIFIED** | Scene & 8 B&W plates exist; gated behind `COMICS_ENABLED = false` in `downpour_root.gd:29` |
| White `PLACEHOLDER` panels for unfinished comics | **NOT STARTED → IN PROGRESS** | Upgrade fallback in `ComicCutscenePlayer` to crisp white background + `PLACEHOLDER` label + description; prevent autoplaying unfinished comics |
| Audio (music + SFX + ambient, no VO) | **DONE** | 5-bus `GameAudio` included in export |
| English localization | **DONE** | All 10 locales preserved; English supported |
| Interactive Tutorial | **IMPLEMENTED, UNVERIFIED** | `TutorialDirector` / `tutorial_academy_modal.gd` exist; needs end-to-end check on Day 2 |
| Multiplayer hidden / preserved | **DONE** | Preserved intact; singleplayer priority |
| Asset licensing & redistribution rights | **DONE** | **RESOLVED PER PROJECT OWNER** — existing license records preserved; no broad licensing audit required |
| Physical GTX 1060 3/6 GB benchmark | **UNVERIFIED** | Not available on dev machine (RTX 4060 verified; conservative `GraphicsQuality` auto-preset implemented) |

---

## 4. Release Blockers & Risks

1. **Blocker (Day 1–2):** `pravek_ua` is not registered as a playable campaign in `CampaignEncounterAtlas` or `LialoCatalog` cost/target tables.
2. **Blocker (Day 2):** `COMIC_GLOBAL_OPENING` must play once on first entry to campaign selection (skippable & replayable), while unfinished comics show clean white `PLACEHOLDER` panels and never autoplay.
3. **Minor Risk:** `verify_campaign_overhaul.gd` reports 1 gameplay failure (`RegionalMap25D('antika') unlocked landmark 0 launches encounter immediately`) + 3 doc string mismatches — investigate on Day 2 if it affects clicking Egypt's first encounter.
4. **External Distribution Note:** Binary is unsigned (`SmartScreen` warning) and physical GTX 1060 hardware is not yet benchmarked.

---

## 5. Day 1 → Day 2 → Day 3 Concrete Plan

- **Day 1 (Today):** Register `pravek_ua` in `LialoCatalog` & `CampaignEncounterAtlas` (3 real linear encounters: Steppe Threshold → Ivory Trial → Elder Bone-Carver Seal Boss), add `DEMO_CAMPAIGN_ORDER` + `is_demo_era_unlocked()`, upgrade unfinished comic fallback to crisp **white `PLACEHOLDER` panel** with scene description, and run regression tests.
- **Day 2:** Wire `COMIC_GLOBAL_OPENING` first-entry trigger + replay/skip, verify full `Prehistory → Egypt → Rome` reward/deck/unlock/save cycle & interactive tutorial, and capture demo UI review.
- **Day 3:** Full end-to-end test, clean Windows demo re-export, `TESTER_GUIDE.md`, `FEEDBACK_FORM.md`, and `docs/demo/DEMO_RELEASE_REPORT.md`. *(Asset licensing is resolved per project owner confirmation.)*
