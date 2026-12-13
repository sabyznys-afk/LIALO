# Phase F — Campaign Map & Environment Quality Audit (`LIALO`)

**Scope:** All 5 historical regional maps (`assets/maps/region_*.png`, `1376×768`) + Act VI backdrop + in-game `RegionalMap25D` framing (`scripts/ui/regional_map_25d.gd`). Inspected directly at native resolution via `read_file` and profiled in OpenGL 3.3.

---

## 1. Map-by-Map Quality Grades & Decisions

| Map | Era | Grade | What Is Already Strong | Concrete Defects | Decision | Priority | Effort | Human Artist? |
| :--- | :--- | :---: | :--- | :--- | :--- | :---: | :---: | :---: |
| `region_objavy.png` | IV — Age of Exploration | **A** | Authentic 16th-century portolan rhumb lines, compass rose, sea monster, galleons, paper crease & aging stains. Genuine publication quality. | None blocking; minor text/label check on coastal pins at 768p. | **KEEP** | — | 0h | No |
| `region_prohibicia.png` | V — 1929 Prohibition | **B+** | Rich aged parchment vignette, corner art-deco linework, compass rose, crisp railway/highway lines & Great Lakes hatching. | Great Plains & Midwest center feels slightly bare without key city emblems (Chicago, New York, New Orleans). | **POLISH** | P2 | 2–3h | Optional (3 small ink city stamps) |
| `region_antika.png` | I — Antiquity | **B** | Clean Nile delta green wash, Pharos lighthouse, pyramids, sphinx, Karnak obelisks, and Abu Simbel (faux lintel text already cleaned). | Left ~40% of the map (Western Desert) is largely empty tan parchment; outer frame lacks cartographic compass/border ornament. | **POLISH** | P1 | 3–4h | Recommended (cartouche + Western Desert hatching) |
| `region_rim.png` | II — Imperial Rome | **C+** | Clear Mediterranean coastlines and mountain hachures. | **1.** Anachronistic Ottoman/Byzantine **Hagia Sophia with minarets** in Anatolia for a Classical Roman map.<br>**2.** Tiny stamped Colosseum/arch icons float awkwardly on empty land.<br>**3.** Upper-right/Gaul lacks cartographic detail and road network. | **POLISH / PARTIAL REDESIGN** | **P1** | 5–6h | **Yes** (replace Constantinople landmark + Roman roads/cartouche) |
| `region_stredovek.png` | III — Medieval Europe | **C** | Readable river contours and Alpine/Carpathian hatching; Prague/Bohemia castle landmark looks decent. | **1.** Weakest map overall: large empty featureless parchment expanses across France, Germany, Poland, and Hungary.<br>**2.** Landmarks (Notre-Dame, Prague, Venice, Vienna) read like isolated small stickers pasted onto blank paper.<br>**3.** No medieval heraldic compass, border ornament, or trade routes. | **REDESIGN / ARTIST PAINTOVER** | **P1** | 8–12h | **Yes** (primary human-artist map showcase) |
| **Act VI** (`bg_act_vi` / `battle_table_3d`) | Act VI Epilogue | **B** | Cohesive candlelit scribe chamber mood inside `battle_table_3d.gd` (`theodoric` + `exp_unnamed_scribe`). | No dedicated standalone regional map screen (intentionally transitions directly via narrative/contract path). | **KEEP / MINOR POLISH** | P2 | 1–2h | No |

## 2. Structural Recommendations
1. **Do NOT homogenize eras:** Keep `region_objavy` as a naval portolan chart, `region_prohibicia` as a 1929 railway/atlas map, and `region_stredovek` as an illuminated medieval woodcut folio.
2. **Performance Note on Maps:** See `PERFORMANCE_AUDIT.md` — `RegionalMap25D` currently renders **behind-the-overlay 3D scenes** (`~5,590+` draw calls active while browsing a 2D map!). Fixing visibility culling on underlying 3D viewports will boost map responsiveness immediately alongside art upgrades.
