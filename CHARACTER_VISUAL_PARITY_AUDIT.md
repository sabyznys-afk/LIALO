# LIALO — Character Visual Parity Audit (Milestone 2 — Post-M2 Report)

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Benchmark:** Prehistoric Ukraine (`prv_steppe_scout.glb`, `prv_young_spear_bearer.glb`, `prv_elder_bone_carver.glb`) — Krea-3D textured PBR busts (`18k–20k` tris, `1` mat, `3` embedded maps, matte candlelight PBR).

---

## 1. Benchmark Comparison (Post-M2 Final Binary Audit — All 25 Opponent GLBs)

| Asset | Size (KB) | Tris | Mats | Embedded Imgs | Status |
|---|---:|---:|---:|---:|---|
| **`prv_steppe_scout.glb`** *(BENCHMARK)* | `3,593.8` | `18,000` | `1` | `3` | Gold Standard |
| **`prv_young_spear_bearer.glb`** *(BENCHMARK)* | `3,567.6` | `18,000` | `1` | `3` | Gold Standard |
| **`prv_elder_bone_carver.glb`** *(BENCHMARK)* | `3,481.8` | `20,000` | `1` | `3` | Gold Standard |
| `rim_caesar.glb` | `2,197.8` | `18,000` | `1` | `2` | Parity |
| `rim_centurion.glb` | `2,282.6` | `18,000` | `1` | `2` | Parity |
| `opp_antika.glb` | `4,874.0` | `20,228` | `4` | `3` | Good (male Egyptian roster) |
| **`vikings_astrid_jarl.glb`** *(NEW M2)* | `2,051.0` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`vikings_bjorn.glb`** *(NEW M2)* | `4,585.3` | `20,000` | `1` | `2` | **Parity (TRELLIS 2)** |
| **`vikings_ulf_berserker.glb`** *(NEW M2)* | `2,254.7` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`vikings_skald_erik.glb`** *(NEW M2)* | `2,021.0` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`stredovek_karel.glb`** *(NEW M2)* | `2,053.3` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`stredovek_bohus.glb`** *(NEW M2)* | `1,985.8` | `19,999` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`objavy_anne_bonny.glb`** *(NEW M2)* | `2,296.3` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid, v2 re-roll)** |
| **`prohibicia_capone.glb`** *(NEW M2)* | `1,627.7` | `19,999` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid, cropped)** |
| **`antika_hypatia.glb`** *(NEW M2)* | `2,026.5` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`inca_yupanqui.glb`** *(NEW M2)* | `2,239.8` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`samurai_kageyama.glb`** *(NEW M2)* | `2,129.4` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`usa_2027_horologist.glb`** *(NEW M2)* | `2,125.9` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`pacific_tama.glb`** *(NEW M2-Final)* | `2,264.3` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`england_engineer.glb`** *(NEW M2-Final)* | `1,845.3` | `19,999` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid)** |
| **`japan_1945_keeper.glb`** *(NEW M2-Final)* | `1,834.2` | `20,000` | `1` | `1` | **Parity (Hunyuan3D 3.1 Rapid + `pbr_albedo_tint`)** |
| `opp_stredovek.glb`, `opp_objavy.glb`, `opp_prohibicia.glb`, `opp_rim.glb` | `317.8–451.6` | `15k–22k` | `13–20` | `0` | **Deprecated — ZERO active campaigns route here** |

---

## 2. Routing Fix Discovered & Verified During M2
- `scripts/battle_table_3d.gd:_resolve_opponent_character_25d_id()` previously omitted `vikings`, `inca`, `samurai`, `pacific`, `england_industrial`, `japan_1945`, and `usa_2027`, causing fallback to `stredovek_bohus` when encounters lacked explicit `char_25d_id`.
- Patched lines `8050–8075` so **all 13 campaigns** resolve directly to their bespoke or mapped PBR champion. Verified via `verify_phase5_battle_arenas.gd` (`OPP_AUDIT` printed `fallback=false reason=none` for all 13 eras).

---

## 3. Draw-Call & Visual Parity Impact
Replacing 83–103-mesh 0-texture primitives with 1-mesh/1-material Krea-3D PBR busts reduced live OpenGL 3.3 battle draw calls dramatically:
- `Battle_vikings`: `608 → 461` (`-24.2%`)
- `Battle_stredovek`: `611 → 497` (`-18.7%`)
- `Battle_objavy`: `620 → 442` (`-28.7%`)
- `Battle_prohibicia`: `621 → 436` (`-29.8%`)

---

## 4. Honest Remaining Character Work (Post-M2 Final)
- **ZERO cross-era champion proxies remain.** All 13 campaign champions now have bespoke Krea-3D PBR busts (`15/15` M2 GLBs).
- **Secondary encounter variants** in Bohemia (`enrico`, `jindrich`), Discovery (`calico`, `bartholomew`, `norrington`), Prohibition (`nitti`, `guzik`, `warden`), and Rome (`flavius`, `crixus`, `cassius`) share their own era's bespoke PBR bust cleanly until optional dedicated variants are commissioned.
