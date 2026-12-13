# LIALO — Final Release Impact Report (Target: January 31, 2027)

**Branch:** `fix/performance-release-jan-2027` (base: `main` `600325c`)  
**Scope:** Critical Performance Recovery + Implemented Feature Usage & Integration Audit  
**Detailed Evidence:**
- [FINAL_PERFORMANCE_REPORT.md](FINAL_PERFORMANCE_REPORT.md)
- [FEATURE_USAGE_AUDIT.md](../feature_review/FEATURE_USAGE_AUDIT.md)
- [Feature Review Index](../../docs/feature_review/README.md)

## 1. Release Readiness Impact Against Hard Release Target (Jan 31, 2027)

| Release Pillar | Before This Work (`600325c` Audit) | After `fix/performance-release-jan-2027` | Remaining Gate |
|---|---|---|---|
| **Startup & responsiveness** | 27.25s cold lobby boot; 9.31s battle load; 1.70s shop open; 1.21s cold VFX freeze | **3.60s** boot, **1.39s** battle load, **45.6 ms** shop open, **14.63 ms** cold VFX (`1366×768` 5× median) | Verified on RTX 4060; low-spec / iGPU pass still needed |
| **Rendering budget (OpenGL 3.3)** | `5,933–6,390` WorldMap dc; `2,651` Battle dc; `2,636` MP dc | **433–436** WorldMap dc (`<450`), **849–855** Battle dc (`<900`), **683** MP dc (`<900`, pre-avatar-unmerge; see §5 perf report) | Optional future `Region_objavy` (803 dc) optimization |
| **Core systems & content parity** | Audited in `CODE_ARCHITECTURE_AUDIT.md` | **17/17** modifiers, **20/20** stops + Act VI, **12** contracts, **14** events, **20** Power Cards, **4** tutorial lessons, **10** locales, **5-bus** audio all live-verified | Clean human playtest regression after merging |
| **Multiplayer** | 4 modes local-verified; high draw calls | Authoritative logic + 3D woodcut shader + 3 candle lights verified (`verify_v041_mp_integrity.gd` 22/22, `verify_audio_mix.gd` 26/26) | Real cross-machine WAN / firewall playtest unverified |
| **Steamworks / Legal / Storefront** | Partner tax onboarding blocked; no GodotSteam in tracked `main` | Untracked `scripts/core/steam_service.gd` preserved outside perf branch | Partner tax clearance + GodotSteam GDExtension + Steam depot setup |
| **Art & Visual Renaissance** | 8 `exp_*` rigs + 3 weak maps (`stredovek`, `rim`, `antika`) + suit artwork needed review | Handled on dedicated review branch **`art/human-artist-review-gallery`** (`docs/art_review/`) without polluting runtime code or overwriting `assets/` | Owner artistic selection & final asset sign-off |

## 2. Recommended Next Action for Owner

1. Review and pull-request-merge `fix/performance-release-jan-2027` into `main` after a quick foreground launch sanity check.
2. Review the processed hand-drawn suits (`zalud`, `zelen`, `cerven`, `gula`), 8 `exp_*` character sheets, and 3 map callouts on `art/human-artist-review-gallery` via GitHub web UI (`docs/art_review/README.md`).
3. Keep `scripts/core/steam_service.gd` / native GodotSteam integration for a dedicated Steamworks branch once Steam Partner onboarding clears.
