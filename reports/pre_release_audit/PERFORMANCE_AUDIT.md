# Phase B — Performance Audit (`LIALO`)

**Profiler:** `reports/pre_release_audit/profile_gpu_audit.gd` (`--rendering-driver opengl3`, `VSYNC_DISABLED`, `Engine.max_fps = 0`, isolated `LIALO_TEST_PROFILE_DIR`)  
**Measured Hardware:** Windows 10.0.26300 • `12th Gen Intel(R) Core(TM) i5-12400F` (12 threads) • `NVIDIA GeForce RTX 4060` (OpenGL `3.3.0 NVIDIA 610.88`) • Godot `4.7.2-stable`  
**Raw Telemetry:** `reports/pre_release_audit/gpu_profile_results.json` (`exit_orphan_nodes: 0`)

---

## 1. Measured Scene-by-Scene GPU Profile (`1366×768` Cold & `1920×1080` Warm)

| Scene | Load (`768p` / `1080p`) | Avg FPS (`768p` / `1080p`) | Median ms | P95 ms | P99 ms | Max Spike ms | Draw Calls | Rendered Objects | Active Nodes | VRAM MB (`768p`->`1080p`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **1. Main Lobby** | **27,252.2 ms** / 2,155.6 ms | 786.4 / 683.7 | 1.19 / 1.41 | 1.67 / 1.78 | 1.75 / 1.83 | 1.81 / 2.78 | **114 / 105** | 417 / 412 | 4,284 | 379.8 -> 504.1 |
| **2. 3D World Map** | 277.9 ms / 40.5 ms | 96.0 / 92.0 | 10.30 / 10.66 | 11.87 / 12.22 | 12.48 / 13.15 | 12.86 / 13.69 | **5,933 / 6,390** | 6,112 / 6,561 | 4,284 | 418.1 -> 578.7 |
| **3a. Region Antika** | 188.0 ms / 31.8 ms | 82.3 / 88.8 | 12.15 / 11.37 | 15.51 / 13.08 | 16.05 / 13.25 | 16.15 / 13.35 | 5,590 / 5,623 | 7,429 / 7,761 | 4,345 | 420.1 -> 579.4 |
| **3b. Region Rím** | 33.5 ms / — | 91.1 / — | 10.68 / — | 13.49 / — | 13.55 / — | 14.48 / — | 5,593 | 8,212 | 4,345 | 420.0 |
| **3c. Region Středověk** | 30.6 ms / — | 86.1 / — | 11.05 / — | 14.32 / — | 14.36 / — | 15.96 / — | 5,597 | 7,865 | 4,350 | 420.0 |
| **3d. Region Objavy** | 455.7 ms / 48.7 ms | 99.5 / 92.9 | 9.92 / 10.60 | 11.06 / 12.27 | 11.09 / 12.51 | 11.94 / 13.14 | 5,606 / 5,593 | 7,812 / 8,190 | 4,350 | 424.1 -> 583.5 |
| **3e. Region Prohibícia** | 25.8 ms / — | 90.9 / — | 11.08 / — | 12.49 / — | 12.60 / — | 12.84 / — | 5,608 | 8,670 | 4,345 | 420.0 |
| **4. Deck Builder** | 602.9 ms / 30.8 ms | 95.5 / 85.9 | 10.33 / 10.47 | 11.74 / 16.69 | 11.76 / 17.02 | 12.59 / **18.88** | 5,561 / 5,555 | 6,122 / 6,200 | 4,326 | 420.7 -> 579.8 |
| **5. Comic Prologue** | 1,936.2 ms / 210.2 ms | 100.5 / 96.1 | 9.70 / 10.14 | 11.26 / 12.16 | 11.93 / 13.22 | 12.63 / 14.50 | 5,500 / 5,493 | 5,774 / 5,860 | 4,362 | 487.7 -> 646.7 |
| **6. Battle Table Idle** | **9,314.0 ms** / 900.7 ms | 111.6 / 108.0 | 8.70 / 9.06 | 10.69 / 10.56 | 13.57 / 10.87 | 15.18 / 11.73 | **2,651 / 2,674** | 4,445 / 4,479 | 6,763 | 622.3 -> 714.0 |
| **7. Battle During VFX** | — | 118.1 / 107.3 | 8.37 / 8.61 | 9.62 / 10.19 | 9.79 / 15.40 | 10.13 / **29.00** | 2,636 / 2,577 | 4,505 / 4,329 | 6,907 | 678.0 -> 769.7 |
| **8. Peddler's Shop** | **1,702.9 ms** / 416.3 ms | 89.6 / 99.9 | 10.37 / 9.67 | 11.56 / 11.47 | 11.79 / 12.39 | **38.65** / 14.57 | 2,474 / 2,466 | 4,403 / 4,404 | 6,971 | 720.9 -> **852.9** |
| **9. MP Arena 4P (3 Bots)** | **4,817.7 ms** / 743.7 ms | 122.4 / 131.8 | 8.19 / 7.54 | 9.42 / 8.23 | 9.58 / 8.28 | 10.11 / 9.91 | **2,636 / 2,632** | 3,170 / 3,166 | 2,068 | 198.4 -> 242.7 |

*(Note: In our standalone harness, Region/DeckBuilder/Comic were mounted directly over `WorldMap3D`, inheriting `WorldMap3D`'s `~5,500` draw calls; in `downpour_root._switch_to(REGION_MAP)`, `world_3d_root.visible = false` culls `WorldMap3D`, leaving only `WorldMap3D` itself at `6,390` draw calls.)*

### Measured Action Spikes (Inside Live Battle Table)

| Action | Cold (`1366×768`) Sync / Next Frame / Total | Warm (`1920×1080`) Sync / Next Frame / Total | Verdict |
| :--- | :---: | :---: | :--- |
| `Battle_RefreshHand_FastPath` | 2.94 / 14.05 / **16.99 ms** | 3.12 / 12.18 / **15.29 ms** | Acceptable (`_last_hand_struct_sig` cache works) |
| `Battle_StructuralRebuildHands` | 3.37 / 13.70 / **17.07 ms** | 2.21 / 13.09 / **15.30 ms** | Borderline 16.67ms budget on 12th-gen CPU; pools can halve it |
| `Battle_SortHand` | 0.01 / 8.45 / **8.46 ms** | 0.01 / 8.34 / **8.35 ms** | Fast |
| **`Battle_PowerVFX_Storm`** (`_spawn_signature_play_vfx`) | **1,154.66 / 52.87 / 1,207.53 ms** | **157.11 / 18.12 / 175.23 ms** | **P0 CRITICAL FREEZE (72-frame cold / 10-frame warm stall)** |

---

## 2. Ranked Bottlenecks & Fixes

| ID | Priority | Bottleneck | Evidence & Root Cause | Recommended Fix | Expected Improvement | Risk | Effort |
| :--- | :---: | :--- | :--- | :--- | :--- | :---: | :---: |
| **PERF-01** | **P0** | **1.2s Cold / 175ms Warm Freeze on Power Card VFX** | `Battle_PowerVFX_Storm`: `1,207.5 ms` cold / `175.2 ms` warm. `power_card_vfx_showcase.gd` (`4,074` lines) instantiates `21` `StandardMaterial3D.new()`, `22` `ShaderMaterial.new()`, `33` `MeshInstance3D.new()`, `4` `OmniLight3D.new()` dynamically, triggering GL3 shader compilation + GPU buffer uploads mid-combat. | Pre-warm all `power_card_vfx_showcase.gd` shaders/materials at battle load (or loading screen) AND pool VFX `MeshInstance3D`/`CPUParticles3D` nodes instead of `.new()`/`queue_free()` per card play. | Eliminate `1.2s` cold hitch and drop warm VFX spawn from `157 ms` to **`< 4 ms`**. | Medium | 10–14h |
| **PERF-02** | **P0** | **6,390 Draw Calls on 3D World Map** | `WorldMap3D` hits `5,933–6,390` draw calls (`6,561` objects) for a tabletop map. `downpour_root.gd:5485–5520` spawns `68` mountains + `150+` trees + landmarks as separate shadow-casting `MeshInstance3D` nodes under `SHADOW_PARALLEL_2_SPLITS`. | Batch static mountains & forest trees into `MultiMeshInstance3D` (2 draw calls instead of 400+); disable shadow casting on distant perimeter trees; bake static map ambient occlusion. | Drop World Map draw calls from `6,390` to **`< 400`** (**2–3× FPS gain on iGPUs/laptops**). | Low-Med | 6–8h |
| **PERF-03** | **P0** | **27.25s Cold App Boot + 9.31s Cold Battle Load** | `MainLobby_1366x768` took `27,252 ms` cold (`4,284` nodes built synchronously on boot, including World Map + `BattleTable3D`); `Battle_Idle` took `9,314 ms` cold. | Defer `WorldMap3D` and `BattleTable3D` heavy 3D tavern/prop construction until transition (or async loading screen coroutine) instead of building all 3D worlds during `main.tscn` `_ready()`. | Cut cold boot to **`< 4–5 s`** and keep idle Lobby RAM lower. | Medium | 8–12h |
| **PERF-04** | **P1** | **2,650 Draw Calls & 6,763 Nodes in 1v1 Battle / MP Arena** | `Battle_Idle` (`2,674` dc, `6,763` nodes) and `MP_Arena_4P` (`2,636` dc) allocate `188` `MeshInstance3D.new()`, `54` `StandardMaterial3D.new()`, `29` `ShaderMaterial.new()`, `15` `OmniLight3D.new()` in `battle_table_3d.gd`. | Merge static tavern planks/pillars/walls in `tavern_scene_builder.gd` (or use `MultiMesh`), cap shadow-casting `OmniLight3D`s to `<= 2` (others shadowless), share static materials. | Drop Battle/MP draw calls from `2,650` to **`< 800`**; major weak-GPU gain. | Medium | 8–10h |
| **PERF-05** | **P1** | **Peddler's Shop 1.7s Load & 853 MB VRAM Peak** | `PeddlerShop_1366x768` stalls `1,702.9 ms` (`38.65 ms` max spike) and pushes VRAM from `714 MB` -> `852.9 MB` (`peddler_stall_3d.gd` + `_rebuild_peddler_ui` + relic/shop icons). | Reuse shop 3D stall instance (`visible = false` instead of rebuild) and share cached `Toon.tex()` icons across shop/codex. | Shop open `< 150 ms`, `-100 MB` peak VRAM. | Low | 4–6h |
| **PERF-06** | **P2** | **Structural Card Hand Rebuild (`15–17 ms` frame)** | `_rebuild_all_3d_hands()` (`battle_table_3d.gd:13180`) still calls `queue_free()` and reconstructs card node trees whenever hand count/composition changes (every draw/play). | Pool `12–16` reusable 3D card nodes per hand and update `ShaderMaterial` texture/label uniforms in-place instead of `queue_free()` + `.new()`. | Drop structural rebuild frame from `17 ms` to **`< 5 ms`**. | Medium | 6–8h |

---

## 3. Target Acceptance Matrix
- **Ordinary Gameplay (`1366×768` & `1920×1080`, mid-tier GPU):** Avg `>= 60 FPS` (`<= 16.67 ms`), P95 `<= 18.0 ms`, P99 `<= 25.0 ms`, zero spikes `> 33.3 ms`.
- **Power Card VFX Trigger:** `<= 20 ms` (no `> 100 ms` shader/allocation freeze).
- **Cold Boot to Lobby:** `<= 5,000 ms`; **Battle Init:** `<= 1,500 ms` (or progressive loading curtain); **Draw Calls:** `< 800` in Battle, `< 400` in World Map.
