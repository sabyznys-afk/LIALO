# LIALO — 13-Campaign Visual Quality Matrix (Milestone 2 — Post-M2 Update)

**Legend:** **PROD** = Production Ready (benchmark parity, inspected in live OpenGL 3.3) | **POLISH** = Integrated and playable; minor polish queued | **TEMP** = Proxy/reused asset (honestly flagged for M3) | **MISS** = Not yet built (upcoming campaign) | **N/A** = Not applicable

| Campaign | Environment (Map) | Buildings | Vegetation | Ground | Landmarks | Opponents (Post-M2) | Arena (3D) | Living Table 2.0 (4 Props) | Lighting (`<=8`) | Effects | Card/Medallion Art | Animations |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `pravek_ua` | PROD | PROD | PROD | PROD | PROD | **PROD** (`prv_*` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | PROD | PROD |
| `antika` | PROD | PROD | PROD | PROD | PROD | **PROD** (`opp_antika` + `antika_hypatia` Krea) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | PROD | PROD |
| `rim` | PROD | PROD | PROD | PROD | PROD | **PROD** (`rim_*` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props) | PROD | PROD | PROD | PROD |
| `vikings` | POLISH | POLISH | POLISH | POLISH (vertex-colored glacial fjord water; stave-hall roofs remain slightly bright) | POLISH | **PROD** (4 bespoke Krea busts!) | **PROD** | **PROD** (Tier 0–3, 4 props + rune axe anchor) | PROD | PROD | POLISH | PROD |
| `stredovek` | POLISH | POLISH | POLISH | POLISH | POLISH | **PROD** (`karel` + `bohus` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props + wager anchor) | PROD | PROD | PROD | PROD |
| `inca` | POLISH (procedural 3D map, 10 encounters) | POLISH | POLISH | POLISH | POLISH | **PROD** (`inca_yupanqui` Krea PBR) | **PROD** (Ashlar temple) | **PROD** (Tier 0–3, 4 props + tumi anchor) | PROD | PROD | POLISH | POLISH |
| `objavy` | POLISH | POLISH | POLISH | POLISH | POLISH | **PROD** (`objavy_anne_bonny` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props + wager anchor) | PROD | PROD | PROD | PROD |
| `samurai` | POLISH (procedural 3D map, 10 encounters) | POLISH | POLISH | POLISH | POLISH | **PROD** (`samurai_kageyama` Krea PBR) | **PROD** (Shoji dojo) | **PROD** (Tier 0–3, 4 props + wager anchor) | PROD | PROD | POLISH | POLISH |
| `pacific` | POLISH (procedural 3D map, 10 encounters) | POLISH | POLISH | POLISH | POLISH | **PROD** (`pacific_tama` Krea PBR) | **PROD** (Coastal pavilion) | **PROD** (Tier 0–3, 4 props + jade patu anchor) | PROD | PROD | POLISH | POLISH |
| `england_industrial` | POLISH (procedural 3D map, 10 encounters) | POLISH | POLISH | POLISH | POLISH | **PROD** (`england_engineer` Krea PBR) | **PROD** (Brick clockwork) | **PROD** (Tier 0–3, 4 props + brass caliper anchor) | PROD | PROD | POLISH | POLISH |
| `prohibicia` | POLISH | POLISH | N/A | POLISH | POLISH | **PROD** (`prohibicia_capone` Krea PBR) | **PROD** | **PROD** (Tier 0–3, 4 props + wager anchor) | PROD | PROD | PROD | PROD |
| `japan_1945` | POLISH (procedural 3D map, 10 encounters) | POLISH | POLISH | POLISH | POLISH | **PROD** (`japan_1945_keeper` Krea PBR, exposure tuned) | **PROD** (Lantern courtyard) | **PROD** (Tier 0–3, 4 props + chronometer/hanko anchor) | PROD | PROD | POLISH | POLISH |
| `usa_2027` | POLISH (procedural 3D map, 10 encounters) | POLISH | POLISH | POLISH | POLISH | **PROD** (`usa_2027_horologist` Krea PBR) | **PROD** (Canonical Observatory-Temple) | **PROD** (Tier 0–3, 4 props + key-blade anchor) | PROD | PROD | POLISH | POLISH |

### Honest Summary of Milestone 2 Final State & Remaining Polish
1. **All 15 Bespoke Krea-3D Opponent Busts Complete:** Zero cross-era proxies remain (`pacific_tama.glb`, `england_engineer.glb`, `japan_1945_keeper.glb` added in `8eb19db`).
2. **All 13 Regional 3D Maps & 10-Encounter Datasets Complete:** All 6 expansion campaigns (`inca`, `samurai`, `pacific`, `england_industrial`, `japan_1945`, `usa_2027`) now have playable regional 3D maps and 10 unique encounters each (`34cdc6a`). **Honest visual caveat:** these 6 new maps use clean, readable, stylized procedural low-poly geometry rather than sculpted Blender kitbash packs like Egypt/Rome.
3. **Vikings Fjord Water & Snowcaps Fixed (`4004a50`):** Replaced flat blue plane with vertex-colored `56×36` depth/shoreline/wake `ArrayMesh` and lowered snow material exposure (`Color(0.64, 0.69, 0.75)`). **Honest caveat:** stave-hall roofs still carry slightly bright baked albedo/texture in high-angle views.
4. **13 Campaign-Specific Blood Oath Wager Anchors (`4004a50`):** Implemented via `scripts/battle/era_wager_anchor_builder.gd` preserving full click/hover/skin interaction and `0` added lights.
