# Motion Comics Shadow-Lift & Clarity Review

Non-destructive clarity pass preserving `#120D08` woodcut ink contours (`shaders/comic_panel_grade.gdshader` `u_shadow_lift`) paired with human-artist paintover briefs for the darkest panels and shared duplicate plates.

**Status Key:** `Approved` | `Ready for Owner Review` | `Needs Human Artist` | `Needs Revision` | `Rejected` | `Production Integrated`

## Top 8 Darkest Panels — Before vs. Live Shader Candidate

![Top 8 Darkest Panels Before and After](../assets/comics/top_8_darkest_before_after.png)

| Comic | Panel | Priority | BG Mean Lum | Mid Mean Lum | Status | Candidate Comparison |
|---|---:|---|---:|---:|---|---|
| `COMIC_ERA5_INTRO` | 2 | **HIGH** | 27.6 | 53.5 | `Ready for Owner Review` | [Compare](../assets/comics/COMIC_ERA5_INTRO_p2_compare.png) |
| `COMIC_EPILOGUE_THRONE` | 1 | **HIGH** | 33.7 | None | `Ready for Owner Review` | [Compare](../assets/comics/COMIC_EPILOGUE_THRONE_p1_compare.png) |
| `COMIC_ERA5_INTRO` | 1 | **HIGH** | 33.7 | None | `Ready for Owner Review` | [Compare](../assets/comics/COMIC_ERA5_INTRO_p1_compare.png) |
| `COMIC_CITY_VENICE` | 2 | **HIGH** | 35.1 | None | `Ready for Owner Review` | [Compare](../assets/comics/COMIC_CITY_VENICE_p2_compare.png) |
| `COMIC_CITY_ALCATRAZ` | 2 | **HIGH** | 35.6 | None | `Ready for Owner Review` | [Compare](../assets/comics/COMIC_CITY_ALCATRAZ_p2_compare.png) |
| `COMIC_EPILOGUE_DEATH` | 3 | **HIGH** | 38.7 | None | `Ready for Owner Review` | [Compare](../assets/comics/COMIC_EPILOGUE_DEATH_p3_compare.png) |
| `COMIC_ERA2_WIN` | 3 | **HIGH** | 40.4 | 39.4 | `Ready for Owner Review` | [Compare](../assets/comics/COMIC_ERA2_WIN_p3_compare.png) |
| `COMIC_FLASHBACK_DEBT_LEDGER` | 3 | **MEDIUM** | 45.7 | 53.3 | `Ready for Owner Review` | [Compare](../assets/comics/COMIC_FLASHBACK_DEBT_LEDGER_p3_compare.png) |

## Duplicate Background Plates Detected (`Needs Human Artist` Custom Compositions)

| SHA-256 Prefix | Shared By Panels | Recommended Artist Action | Status |
|---|---|---|---|
| `8241b8439f94` | COMIC_CAPONE_PHASE3_FLASH/p2, COMIC_EPILOGUE_FINALE/p2, COMIC_ERA5_INTRO/p4 | Paint unique framing per story beat | `Needs Human Artist` |
| `9d47b23c8b32` | COMIC_EPILOGUE_THRONE/p1, COMIC_ERA5_INTRO/p1 | Paint unique framing per story beat | `Needs Human Artist` |
| `733657c20ebe` | COMIC_ERA2_INTRO/p1, COMIC_ERA5_INTRO/p3 | Paint unique framing per story beat | `Needs Human Artist` |
