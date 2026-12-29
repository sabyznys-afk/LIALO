# LIALO — Character Visual Parity Audit (Milestone 2, Stage A)

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Visual Quality Benchmark:** Prehistoric Ukraine (`prv_steppe_scout.glb`, `prv_young_spear_bearer.glb`, `prv_elder_bone_carver.glb`) — verified Krea-3D textured PBR busts matching our Central European Woodcut Renaissance tabletop aesthetic.

---

## 1. Benchmark Specification (Minimum Bar for All 13 Campaigns)

Direct binary inspection of `assets/models/opponents/*.glb`:

| Asset | Size | Meshes | Tris | Mats | Embedded Imgs | Rig Pivots | Quality Tier |
|---|---:|---:|---:|---:|---:|---|---|
| **`prv_steppe_scout.glb`** *(BENCHMARK)* | `3,593.8 KB` | `1` | `18,000` | `1` | `3` | `Torso/Head/ArmL/ArmR` | **Gold Standard (Krea-3D PBR)** |
| **`prv_young_spear_bearer.glb`** *(BENCHMARK)* | `3,567.6 KB` | `1` | `18,000` | `1` | `3` | `Torso/Head/ArmL/ArmR` | **Gold Standard (Krea-3D PBR)** |
| **`prv_elder_bone_carver.glb`** *(BENCHMARK)* | `3,481.8 KB` | `1` | `20,000` | `1` | `3` | `Torso/Head/ArmL/ArmR` | **Gold Standard (Krea-3D PBR)** |
| `rim_caesar.glb` | `2,197.8 KB` | `1` | `18,000` | `1` | `2` | `Torso/Head/ArmL/ArmR` | **Parity (Krea-3D PBR)** |
| `rim_centurion.glb` | `2,282.6 KB` | `1` | `18,000` | `1` | `2` | `Torso/Head/ArmL/ArmR` | **Parity (Krea-3D PBR)** |
| `opp_antika.glb` | `4,874.0 KB` | `4` | `20,228` | `4` | `3` | `Torso/Head/ArmL/ArmR/EyeL/EyeR` | **Good (High-res bust; lacks female Hypatia model)** |
| `opp_rim.glb` | `451.6 KB` | `135` | `22,348` | `15` | `0` | Multi-mesh legacy | **Superseded by `rim_*.glb`** |
| **`opp_stredovek.glb`** *(LEGACY)* | **`396.0 KB`** | **`83`** | `19,772` | `13` | **`0`** | Multi-mesh legacy + brows/eyes | **BELOW PAR (No PBR textures, blocky primitive feel)** |
| **`opp_objavy.glb`** *(LEGACY)* | **`329.0 KB`** | **`103`** | `15,180` | `16` | **`0`** | Multi-mesh legacy + beard/eyes | **BELOW PAR (No PBR textures, fragmented primitives)** |
| **`opp_prohibicia.glb`** *(LEGACY)* | **`317.8 KB`** | **`88`** | `15,208` | `20` | **`0`** | Multi-mesh legacy + brows/eyes | **BELOW PAR (No PBR textures, flat-shaded silhouette)** |

### What Makes the Benchmark Stronger
1. **Continuous Sculpted Anatomy & Period Garment Folds:** Single watertight sculpted PBR mesh vs. disconnected boxes/cylinders/spheres.
2. **Baked Hand-Painted Surface Detail (`1024px`, 2–3 maps):** Organic fur, woven wool, hammered bronze, leather straps, weathered skin shading, and beard strands read clearly under `2700K–3200K` candlelight.
3. **Matte Candlelight PBR Bounds:** `Roughness >= 0.74`, `Metallic <= 0.22` — avoids plastic sheen or flat vertex shading.
4. **Canonical Grounding & Framing:** Waist-up height `0.85–0.96 m` facing Godot `+Z`, bottom-center grounded at `(0, 0, 0)`, wrapped under `TorsoPivot` / `HeadPivot` / `ArmLPivot` / `ArmRPivot`.
5. **Draw-Call Efficiency:** `1` mesh + `1` material = **1 draw call** vs `83–103` draw calls (requiring batching workarounds) on legacy primitives.

---

## 2. Full 13-Campaign Opponent Character Matrix (Baseline Before M2 Upgrades)

| Campaign | Opponent | Existing Model | Model Quality | Rig | Animation | Required Work (M2) |
|---|---|---|---|---|---|---|
| `pravek_ua` | `prv_steppe_scout` | `prv_steppe_scout.glb` | Gold (Krea PBR) | `rigid_bust` | `martial_vanguard` | Keep (benchmark) |
| `pravek_ua` | `prv_young_spear_bearer` | `prv_young_spear_bearer.glb` | Gold (Krea PBR) | `rigid_bust` | `corsair_trickster` | Keep (benchmark) |
| `pravek_ua` | `prv_elder_bone_carver` | `prv_elder_bone_carver.glb` | Gold (Krea PBR) | `rigid_bust` | `scholar_mystic` | Keep (benchmark) |
| `antika` | `antika_khaemwaset` | `opp_antika.glb` | Good (PBR) | `multipivot` | `scholar_mystic` | Keep (batched) |
| `antika` | `antika_amenhotep` | `opp_antika.glb` | Good (PBR) | `multipivot` | `scholar_mystic` | Keep (batched) |
| `antika` | `antika_hypatia` | `opp_antika.glb` *(male)* | **Mismatch** | `multipivot` | `scholar_mystic` | **NEW Krea-3D `antika_hypatia.glb`** |
| `antika` | `antika_ramesses` | `opp_antika.glb` | Good (PBR) | `multipivot` | `imperial_sovereign` | Keep |
| `rim` | `rim_flavius`, `rim_crixus`, `rim_cassius` | `rim_centurion.glb` | Parity (Krea PBR) | `rigid_bust` | sovereign/vanguard | Keep (M3: optional Senator bust) |
| `rim` | `rim_caesar` | `rim_caesar.glb` | Parity (Krea PBR) | `rigid_bust` | `imperial_sovereign` | Keep |
| **`vikings`** | `vikings_astrid_jarl` | `opp_objavy.glb` *(reused!)* | **Critical Gap** | legacy | `imperial_sovereign` | **NEW Krea-3D `vikings_astrid_jarl.glb`** |
| **`vikings`** | `vikings_bjorn` | `opp_stredovek.glb` *(reused!)* | **Critical Gap** | legacy | `martial_vanguard` | **NEW Krea-3D `vikings_bjorn.glb`** |
| **`vikings`** | `vikings_ulf_berserker` | `opp_stredovek.glb` *(reused!)* | **Critical Gap** | legacy | `martial_vanguard` | **NEW Krea-3D `vikings_ulf_berserker.glb`** |
| **`vikings`** | `vikings_skald_erik` | `opp_objavy.glb` *(reused!)* | **Critical Gap** | legacy | `corsair_trickster` | **NEW Krea-3D `vikings_skald_erik.glb`** |
| **`stredovek`** | `stredovek_karel` | `opp_stredovek.glb` | **Below Par** | legacy | `imperial_sovereign` | **NEW Krea-3D `stredovek_karel.glb`** |
| **`stredovek`** | `stredovek_bohus` (+`enrico`,`jindrich`) | `opp_stredovek.glb` | **Below Par** | legacy | vanguard/scholar | **NEW Krea-3D `stredovek_bohus.glb`** |
| **`objavy`** | `objavy_anne_bonny` (+`calico`,`bartholomew`,`norrington`) | `opp_objavy.glb` | **Below Par** | legacy | trickster/sovereign | **NEW Krea-3D `objavy_anne_bonny.glb`** |
| **`prohibicia`** | `prohibicia_capone` (+`nitti`,`guzik`,`warden`) | `opp_prohibicia.glb` | **Below Par** | legacy | fixer/vanguard | **NEW Krea-3D `prohibicia_capone.glb`** |
| **`inca`** | `inca_yupanqui` | *(Missing)* | **Missing** | none | none | **NEW Krea-3D `inca_yupanqui.glb` + Rig Profile** |
| **`samurai`** | `samurai_kageyama` | *(Missing)* | **Missing** | none | none | **NEW Krea-3D `samurai_kageyama.glb` + Rig Profile** |
| **`pacific`** | `pacific_tama` | *(Missing)* | **Missing** | none | none | Register profile (M3 Krea bust) |
| **`england_industrial`** | `england_engineer` | *(Missing)* | **Missing** | none | none | Register profile (M3 Krea bust) |
| **`japan_1945`** | `japan_1945_keeper` | *(Missing)* | **Missing** | none | none | Register profile (M3 Krea bust) |
| **`usa_2027`** | `usa_2027_horologist` | *(Missing)* | **Missing** | none | none | **NEW Krea-3D `usa_2027_horologist.glb` + Rig Profile** |
