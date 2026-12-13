# Phase I — Release Readiness & Publishability Forecast (`LIALO`)

**Audit Date:** `2026-12-13`  
**Current Baseline:** `main` @ `7392ce8` (`v0.5.0` Release Candidate)

---

## 1. Publishability Gate Matrix

| Gate | Status | Evidence & Remaining Blockers |
| :--- | :---: | :--- |
| **Windows Export & Clean Launch** | **VERIFIED** | `build/windows/v0.5.0/LIALO.exe` (`384.53 MB`) exported cleanly (`EXPORT_EXIT=0`), 10s isolated OpenGL 3.3 smoke launch passed (`V050_FINAL_QA_REPORT.md`). |
| **Core Gameplay & Progression** | **VERIFIED** | 34/35 automated suites + `16/16` extended headless runner (`EXIT=0`), `SaveStore` v3 migration (`12/12`), 10-locale i18n (`3,250` keys × 10 locales, 0 overflow). |
| **Performance (60 FPS Target)** | **PARTIAL / P0 HIT** | Idle scenes run 82–786 FPS on `RTX 4060`, **BUT** `Battle_PowerVFX_Storm` stalls **`1,207.5 ms` cold / `175.2 ms` warm**, cold boot takes **`27.25 s`**, `WorldMap3D` emits **`6,390` draw calls**, and `PeddlerShop` spikes `1.70 s`. Must fix Wave 1 before Early Access. |
| **First-Time Player & Playtest** | **READY FOR HUMAN TEST** | `v0.4.3.1` + Phase 5b automated suites pass (`49/49`, `37/37`); full foreground human playthrough of `v0.5.0` still pending (`V050_PLAYTEST_CHECKLIST.md`). |
| **Multiplayer Stability** | **PARTIAL** | Localhost ENet + 3 bots verified (`122–132 FPS`); WAN NAT-punch / Steam P2P (`FR-006`) deferred pending Partner App ID & GodotSteam binary. |
| **Steamworks Integration** | **PARTIAL / BLOCKED** | Offline-safe `scripts/core/steam_service.gd` verified headless + `steam_package.py` dry-run verified. **Blocked on:** real Steam Partner App/Depot IDs, GodotSteam 4.7.2 GDExtension binary, and **Steam Partner tax/identity onboarding** (reported in prior project context; cannot be verified programmatically without authorized Partner portal access). |
| **Audio & Legal Compliance** | **PARTIAL** | 5-bus `GameAudio` verified; **4 Phase 7 BGM stems** (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`) not yet produced (currently fallback-mapped); must verify Suno Pro/Premier rights & fill Steam AI Content Disclosure (`LEGAL_NOTICE.md`). |
| **Store Page, Capsules & Trailer** | **PARTIAL** | Press-kit screenshots (`build/LIALO_AI_Critic_Upload_Pack/`) exist; Steam store capsules (Header, Small, Main, Vertical) and 60–90s gameplay trailer still needed. |

---

## 2. Readiness Classification
- **Technical / Internal Release Candidate:** **NEAR-READY** (blocked only by Wave 1 performance fixes + 1 foreground human playtest).
- **External Closed Beta:** **2–3 weeks away** (after Wave 1 performance + initial Wave 2–4 priority human art fixes + human playtest).
- **Steam Early Access:** **Blocked by Steam Partner tax onboarding + App ID + GodotSteam wiring + Store Capsules/Trailer + Wave 1–4 polish.**
- **Full v1.0:** **Post-Early-Access** (requires remaining Wave 5 comic/narrative polish, 4 bespoke BGM tracks, and optional Steam P2P/achievements).

---

## 3. Realistic Publishability Forecast (From `2026-12-13`)

| Milestone | Critical Path & Dependencies | Optimistic | Most Realistic | Conservative |
| :--- | :--- | :---: | :---: | :---: |
| **1. Internal Release Candidate** | Wave 1 (`PERF-01`..`06` fixes) + verify `verify_battle_redesign.gd` + full human playtest (`V050_PLAYTEST_CHECKLIST.md`) | `2026-12-20` – `2026-12-23` | `2026-12-27` – `2027-01-03` | `2027-01-10` – `2027-01-17` |
| **2. External Closed Beta** | Internal RC + Wave 2/3 priority human art (`exp_zdislava`, `exp_tommy_twohats`, `exp_vexillus`, `exp_unnamed_scribe` scroll) + Wave 4 (`region_stredovek`, `region_rim`) | `2027-01-04` – `2027-01-11` | `2027-01-18` – `2027-01-31` | `2027-02-14` – `2027-02-28` |
| **3. Steam Early Access** | Closed Beta + **Steam Partner Tax Onboarding & App ID** (external gate) + Valve Store/Build Review (`~5–10 business days`) + Steam Capsules & Trailer + GodotSteam 4.7.2 wiring + Suno/AI Disclosure | `2027-01-25` – `2027-02-07` | `2027-02-20` – `2027-03-15` | `2027-04-01` – `2027-04-30` |
| **4. Full v1.0** | Early Access feedback + remaining `exp_*` / relic clay repaints + 4 Phase 7 BGM tracks + Steam Achievements/Cloud/P2P + `FR-004`/`005` if desired | `2027-03-15` – `2027-04-15` | `2027-05-01` – `2027-06-15` | `2027-07-15` – `2027-09-01` |

*(Explicit Blocker Note: Steam Partner tax/banking verification and Valve's mandatory coming-soon/build review window sit outside engineering control and govern the earliest possible Steam Early Access launch.)*
