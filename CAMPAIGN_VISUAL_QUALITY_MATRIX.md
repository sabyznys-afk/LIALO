# LIALO — 13-Campaign Visual Quality Matrix (Milestone 2 — Post-M2 Update)

**Legend:** **PROD** = Production Ready (benchmark parity, inspected in live OpenGL 3.3) | **POLISH** = Integrated and playable; minor polish queued | **TEMP** = Proxy/reused asset (honestly flagged for M3) | **MISS** = Not yet built (upcoming campaign) | **N/A** = Not applicable

| Campaign | Environment (Map) | Buildings | Vegetation | Ground | Landmarks | Opponents (Post-M2) | Arena (3D) | Living Table 2.0 (4 Props) | Lighting (`<=8`) | Effects | Card/Medallion Art | Animations |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `pravek_ua` | PROD | PROD | PROD | PROD | PROD | **PROD** (`prv_*` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | PROD | PROD |
| `antika` | PROD | PROD | PROD | PROD | PROD | **PROD** (`opp_antika` + `antika_hypatia` Krea) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | PROD | PROD |
| `rim` | PROD | PROD | PROD | PROD | PROD | **PROD** (`rim_*` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | PROD | PROD |
| `vikings` | POLISH | POLISH | POLISH | POLISH (triplanar rock/wood; flat fjord water & bright snowcaps noted) | POLISH | **PROD** (4 bespoke Krea busts!) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | POLISH | PROD |
| `stredovek` | POLISH | POLISH | POLISH | POLISH | POLISH | **PROD** (`karel` + `bohus` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | PROD | PROD |
| `inca` | MISS | MISS | MISS | MISS | MISS | **PROD** (`inca_yupanqui` Krea PBR) | **PROD** (Ashlar temple) | **PROD** (Tier 0–3, 4 props) | PROD | PROD | MISS | POLISH |
| `objavy` | POLISH | POLISH | POLISH | POLISH | POLISH | **PROD** (`objavy_anne_bonny` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | PROD | PROD |
| `samurai` | MISS | MISS | MISS | MISS | MISS | **PROD** (`samurai_kageyama` Krea PBR) | **PROD** (Shoji dojo) | **PROD** (Tier 0–3, 4 props) | PROD | PROD | MISS | POLISH |
| `pacific` | MISS | MISS | MISS | MISS | MISS | **TEMP** (`pacific_tama` → `vikings_bjorn.glb`; M3 bust) | **PROD** (Coastal pavilion) | **PROD** (Tier 0–3, 4 props) | PROD | PROD | MISS | POLISH |
| `england_industrial` | MISS | MISS | MISS | MISS | MISS | **TEMP** (`england_engineer` → `usa_2027_horologist.glb`; M3 bust) | **PROD** (Brick clockwork) | **PROD** (Tier 0–3, 4 props) | PROD | PROD | MISS | POLISH |
| `prohibicia` | POLISH | POLISH | N/A | POLISH | POLISH | **PROD** (`prohibicia_capone` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | PROD | PROD |
| `japan_1945` | MISS | MISS | MISS | MISS | MISS | **TEMP** (`japan_1945_keeper` → `samurai_kageyama.glb`; M3 bust) | **PROD** (Lantern courtyard) | **PROD** (Tier 0–3, 4 props) | PROD | PROD | MISS | POLISH |
| `usa_2027` | MISS | MISS | MISS | MISS | MISS | **PROD** (`usa_2027_horologist` Krea PBR) | **PROD** (Canonical Observatory-Temple) | **PROD** (Tier 0–3, 4 props) | PROD | PROD | MISS | POLISH |

### Honest Summary of Gaps Remaining (Milestone 3)
1. **3 Bespoke Opponent Busts for Upcoming Eras:** `pacific_tama.glb`, `england_engineer.glb`, `japan_1945_keeper.glb` (plus optional secondary variants for Bohemia/Discovery/Prohibition/Rome).
2. **Regional 3D Maps & Encounter Progression for 6 Upcoming Eras:** `inca`, `samurai`, `pacific`, `england_industrial`, `japan_1945`, `usa_2027` now have PROD arenas, Living Table 2.0 themes, and champion profiles/arenas, but do NOT yet have playable regional maps or 10-stop encounter datasets.
3. **Vikings Fjord Regional Map Polish:** Water shader / shoreline foam and matte tone on stave-hall snowcaps (`vikings_fjord_diorama.png`).
4. **Era-Specific Interactive Wager Anchor:** `player_sword_root` stays visible as the clickable "Blood Oath" wager anchor across eras; swapping its silhouette per era (e.g. tommy-gun / katana / bronze khopesh) is queued for M3.
