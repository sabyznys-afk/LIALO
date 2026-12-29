# LIALO — Character Model Production Tracker (Milestone 2)

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Krea Account Credits Remaining:** `10,883 / 20,000` (Individual Pro, renews Jan 14)  
**Blender Normalizer:** `Blender 5.3` + [`tools/normalize_krea_character_bust.py`](tools/normalize_krea_character_bust.py) (`customdata_custom_splitnormals_clear()`, `use_smooth=True`, matte candlelight PBR clamp)

| # | Char ID | Campaign | Role | Krea Batch | Krea Model | Normalized GLB | Tris | Size (KB) | Mats / Imgs | Preview Checked | In-Game GPU Checked | Status |
|---:|---|---|---|---|---|---|---:|---:|---:|---|---|---|
| 1 | `vikings_astrid_jarl` | `vikings` | Boss | B3 upgrade | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/vikings_astrid_jarl.glb` | `20,000` | `2,051.0` | `1 / 1` | Yes (`10/10`) | Yes (`vikings_astrid_fixed.png`, exposure fixed, AAA) | **PROD** |
| 2 | `vikings_bjorn` | `vikings` | Opener | B1 smooth | `TRELLIS 2` | `assets/models/opponents/vikings_bjorn.glb` | `20,000` | `4,585.3` | `1 / 2` | Yes (Great) | Yes (`vikings_bjorn_tier0.png`, AAA) | **PROD** |
| 3 | `vikings_ulf_berserker` | `vikings` | Mid/Elite | B4 upgrade | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/vikings_ulf_berserker.glb` | `20,000` | `2,254.7` | `1 / 1` | Yes (`10/10`) | Yes (`vikings_ulf.png`, AAA) | **PROD** |
| 4 | `vikings_skald_erik` | `vikings` | Skald | B1 smooth | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/vikings_skald_erik.glb` | `20,000` | `2,021.0` | `1 / 1` | Yes (`10/10`) | Yes (`vikings_skald.png`, AAA) | **PROD** |
| 5 | `stredovek_karel` | `stredovek` | Boss | B2 | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/stredovek_karel.glb` | `20,000` | `2,053.3` | `1 / 1` | Yes (`10/10`) | Yes (`stredovek_karel.png`, AAA) | **PROD** |
| 6 | `stredovek_bohus` | `stredovek` | Core | B2 | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/stredovek_bohus.glb` | `19,999` | `1,985.8` | `1 / 1` | Yes (`10/10`) | Yes (`stredovek_bohus.png`, AAA) | **PROD** |
| 7 | `objavy_anne_bonny` | `objavy` | Boss | B4 re-roll | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/objavy_anne_bonny.glb` | `20,000` | `2,296.3` | `1 / 1` | Yes (`9.5/10`) | Yes (`objavy_anne_bonny.png`, natural skin) | **PROD** |
| 8 | `prohibicia_capone` | `prohibicia` | Boss | B2 (`--crop-z-frac 0.24`) | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/prohibicia_capone.glb` | `19,999` | `1,627.7` | `1 / 1` | Yes (`11/10`) | Yes (`prohibicia_capone.png`, AAA) | **PROD** |
| 9 | `antika_hypatia` | `antika` | Scholar | B3 | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/antika_hypatia.glb` | `20,000` | `2,026.5` | `1 / 1` | Yes (`10/10`) | Yes (`antika_hypatia_fixed.png`, exposure fixed, AAA) | **PROD** |
| 10 | `inca_yupanqui` | `inca` | Boss | B3 | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/inca_yupanqui.glb` | `20,000` | `2,239.8` | `1 / 1` | Yes (`10/10`) | Yes (`inca_yupanqui.png`, AAA) | **PROD** |
| 11 | `samurai_kageyama` | `samurai` | Boss | B3 | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/samurai_kageyama.glb` | `20,000` | `2,129.4` | `1 / 1` | Yes (`10/10`) | Yes (`samurai_kageyama.png`, AAA) | **PROD** |
| 12 | `usa_2027_horologist` | `usa_2027` | Boss | B3 | `Hunyuan3D 3.1 Rapid` | `assets/models/opponents/usa_2027_horologist.glb` | `20,000` | `2,125.9` | `1 / 1` | Yes (`12/10`) | Yes (`usa_2027_horologist.png`, AAA) | **PROD** |

### Secondary / Proxy Mappings Remaining for Milestone 3
- `stredovek_enrico`, `stredovek_jindrich` → `stredovek_bohus.glb` *(PBR upgrade — replaces 0-texture `opp_stredovek.glb`)*
- `objavy_calico`, `objavy_bartholomew`, `objavy_norrington` → `objavy_anne_bonny.glb` *(PBR upgrade — replaces 0-texture `opp_objavy.glb`)*
- `prohibicia_nitti`, `prohibicia_guzik`, `prohibicia_warden` → `prohibicia_capone.glb` *(PBR upgrade — replaces 0-texture `opp_prohibicia.glb`)*
- `pacific_tama` → `vikings_bjorn.glb` *(M3 target: bespoke Polynesian navigator bust)*
- `england_engineer` → `usa_2027_horologist.glb` *(M3 target: bespoke Victorian railway/steam engineer bust)*
- `japan_1945_keeper` → `samurai_kageyama.glb` *(M3 target: bespoke 1945 Kyoto archivist bust)*
- Note: Legacy `opp_stredovek.glb`, `opp_objavy.glb`, `opp_prohibicia.glb`, `opp_rim.glb` remain on disk untouched for historical backwards-safety, but **zero active campaigns route to them**.
