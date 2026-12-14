# LIALO — Motion Comic Quality Review (`27` Comics / `80` Panels)

**Methodology:** Automated pixel luminance & layer-separation scan (`tools/audit_campaign_overhaul_baseline.py` -> `reports/campaign_overhaul/baseline_audit.json`) across all **27** comic folders (`80` panels total: `*_L0_bg.png` + `*_L1_mid.png` + `*_L2_fx.png` + `*_L3_fg.png` + `*_emissive.png`) paired with shader inspection of `shaders/comic_panel_grade.gdshader` and `scripts/ui/comic_cutscene_player.gd`.

**Key Diagnostic Finding:**  
1. Almost every comic background suffers from heavy dark-value compression (`bg_mean` ranges `27.6` to `59.1` out of `255`), which `comic_panel_grade.gdshader` currently deepens further via `u_ink_crush = 0.03` and `mix(c, PAPER * 0.55, 0.35)` on read panels.  
2. On foreground puppet layers (`*_L1_mid.png`), `14` panels show `mid_mean ≈ 30.2–39.4` with **`78.9%–82.9%` of opaque pixels below luminance 30**, making faces and silhouette contours merge muddy dark-on-dark with `L0_bg`.  
3. Forensic SHA-256 hashing also discovered **3 duplicate `L0_bg` plate groups** and **2 duplicate `L1_mid` cutout groups** reused identically across distinct story beats.

---

## 1. Severity Distribution (`80` Total Panels)

| Severity | Criteria | Count | Impact |
|---|---|---:|---|
| **HIGH** | `bg_mean < 42.0` OR `bg_dark<30 >= 72%` | **7** | Severe black crush; environmental features & faces disappear on uncalibrated displays |
| **MEDIUM** | `mid_dark<30 >= 75%` OR `bg_dark<30 >= 60%` | **35** | Muddy foreground/background separation or reused dark puppet plates |
| **LOW** | `bg_dark<30` between `50%` and `59.9%` | **28** | Acceptable woodcut mood, benefits from gentle midtone shadow recovery |
| **OK** | Balanced woodcut contrast (`dark<30 < 50%`) | **10** | Strong baseline readability (`COMIC_ERA1_INTRO/p1`, `COMIC_ERA1_WIN/p2`, etc.) |

---

## 2. Priority Problem Panels (`7` HIGH + Top `15` MEDIUM Crushed Panels)

| Comic Identifier | Panel | `bg_mean` | `bg < 30` | `mid_mean` | `mid < 30` | Problem Description | Recommended Correction | Priority |
|---|---|---:|---:|---:|---:|---|---|---|
| `COMIC_ERA5_INTRO` | `p2` | `27.6` | `85.5%` | `53.5` | `59.7%` | Darkest panel in game (`p50=10.8`); Capone prohibition alley crushed nearly black. | Shadow S-curve lift (`gamma ~0.78` on darks) + rim contrast behind mid-layer. | **P0 (`HIGH`)** |
| `COMIC_EPILOGUE_THRONE` | `p1` | `33.7` | `80.9%` | — | — | Same dark tavern exterior/chamber plate as `ERA5_INTRO/p1`; lost ink line separation. | Recover lower-midtone parchment tooth + subtle warm hearth key lift. | **P0 (`HIGH`)** |
| `COMIC_ERA5_INTRO` | `p1` | `33.7` | `80.9%` | — | — | Byte-identical `L0_bg` (`9d47b23c8b32`) shared with `EPILOGUE_THRONE/p1`. | Shadow recovery + add unique noir rain/streetlamp glow separation in review pass. | **P0 (`HIGH`)** |
| `COMIC_CITY_VENICE` | `p2` | `35.1` | `71.4%` | — | — | `p50=1.6` — over 71% near-black Canal shadows bury gondolas & plague-mask clues. | Lift canal water & stone arch halftones while preserving `#120D08` ink strokes. | **P0 (`HIGH`)** |
| `COMIC_CITY_ALCATRAZ` | `p2` | `35.6` | `74.9%` | — | — | `p50=0.2` — clipped black cellblock shadows erase bar silhouettes & faces. | Non-destructive shadow fill + moonlit grate bounce light candidate. | **P0 (`HIGH`)** |
| `COMIC_EPILOGUE_DEATH` | `p3` | `38.7` | `80.5%` | — | — | `80.5%` under lum 30; tragic gallows silhouette loses woodcut sky gradient. | Soft twilight sky graduation lift behind silhouette. | **P0 (`HIGH`)** |
| `COMIC_ERA2_WIN` | `p3` | `40.4` | `83.4%` | `39.4` | `78.9%` | Both `L0_bg` (`83.4%` dark) and `L1_mid` (`78.9%` dark) collapse together. | Distinct foreground midtone lift + parchment rim backlight between `L1` and `L0`. | **P0 (`HIGH`)** |
| `COMIC_FLASHBACK_DEBT_LEDGER` | `p3` | `45.7` | `65.1%` | `53.3` | `58.5%` | Heavy shadow pooling across ledger & figure clothing. | Shader shadow recovery + gentle contrast expansion on ledger. | **P1 (`MED`)** |
| `COMIC_CAPONE_PHASE2` | `p2` | `46.7` | `71.2%` | `30.2` | `82.9%` | Foreground cutout plate (`3ea59c5cff67`) is `82.9%` black; lost facial readability during cut-in. | Lift `L1_mid` darks + subtle warm rim outline. | **P1 (`MED`)** |
| `COMIC_CAPONE_PHASE3_FLASH` | `p2` | `50.7` | `68.1%` | `30.3` | `82.9%` | Uses identical `L0_bg` (`8241b8439f94`) as `EPILOGUE_FINALE/p2` and `ERA5_INTRO/p4`. | Differentiate framing/grade + lift puppet exposure (`L1_mid`). | **P1 (`MED`)** |
| `COMIC_EPILOGUE_FINALE` | `p2`, `p4` | `50.7–51.2` | `56–68%` | `30.2` | `82.9%` | Crushed `L1_mid` puppet shadow + reused `L0` plate (`8241b8439f94`). | Per-layer `L1_mid` brightness lift in shader + review candidate. | **P1 (`MED`)** |
| `COMIC_CITY_LONDINIUM` | `p2` | `51.4` | `65.8%` | — | — | `p50=3.4` — deep fog/timber shadow crushing Londinium bridge. | Open dark timber values + misty river backlight. | **P1 (`MED`)** |
| `COMIC_BOSS2_PHASE2` / `BOSS3_PHASE2` / `BOSS4_PHASE2` | `p2` | `52.5+` | `57%+` | `30.2` | `82.9%` | All 4 boss cut-ins reuse identical `L1_mid` (`3ea59c5cff67`) with `82.9%` crushed black. | Artist paint-over / unique boss silhouettes queued; shader lifts immediate readability. | **P1 (`MED`)** |

---

## 3. Forensic Duplicate Plate Findings (Evidence for Future Artist Pass)

- **Duplicate `L0_bg` SHA-256 (`8241b8439f94`):** `COMIC_CAPONE_PHASE3_FLASH/p2`, `COMIC_EPILOGUE_FINALE/p2`, `COMIC_ERA5_INTRO/p4`
- **Duplicate `L0_bg` SHA-256 (`9d47b23c8b32`):** `COMIC_EPILOGUE_THRONE/p1`, `COMIC_ERA5_INTRO/p1`
- **Duplicate `L0_bg` SHA-256 (`733657c20ebe`):** `COMIC_ERA2_INTRO/p1`, `COMIC_ERA5_INTRO/p3`
- **Duplicate `L1_mid` SHA-256 (`3ea59c5cff67`):** `COMIC_BOSS2_PHASE2/p2`, `COMIC_BOSS3_PHASE2/p2`, `COMIC_BOSS4_PHASE2/p2`, `COMIC_CAPONE_PHASE2/p2`
- **Duplicate `L1_mid` SHA-256 (`1a1202955b49`):** `COMIC_ERA1_WIN/p3`, `COMIC_ERA3_INTRO/p3`, `COMIC_ERA5_INTRO/p4`

---

## 4. Non-Destructive Correction Plan

1. **Immediate In-Engine Polish (`shaders/comic_panel_grade.gdshader` + `comic_cutscene_player.gd`):** Add a woodcut-faithful shadow recovery curve (`u_shadow_lift`) that opens crushed `0.05..0.28` shadow detail—especially stronger on foreground `L1_mid` puppet layers—without washing out `#120D08` ink strokes or modifying original PNG files.
2. **GitHub Review Candidates (`docs/art_review/comics/`):** Generate before/after visual comparison contact sheets for the top 8 shadow-crushed panels and document duplicate-plate replacement briefs for the human artist (`Ready for Owner Review` / `Needs Human Artist`).
