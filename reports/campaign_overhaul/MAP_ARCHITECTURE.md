# LIALO — Two-Level Campaign Map Architecture & Save Migration Specification

## 1. Current State & Problem Statement (Verified Code Inspection)

In `scripts/downpour_root.gd`, `ScreenState` currently uses:
```gdscript
enum ScreenState { SPLASH, MAIN_MENU, WORLD_3D, REGION_MAP, MATCH_3D }
```
- **Current Global Map (`WORLD_3D`):** Built lazily inside `_ensure_world_3d()` (PR #5 reduced draw calls from `5,933` to `433` and boot from `27.2s` to `3.6s`). Visually it still presents 5 stone pillar nodes seated in a generic pine-valley basin rather than an unmistakable hand-illustrated historical atlas.
- **Current Regional Maps (`REGION_MAP`):**
  - Eras `antika`, `rim`, `stredovek`, `prohibicia` open `RegionalMap25D` (`scripts/ui/regional_map_25d.gd`): a flat parchment `TextureRect` (`assets/maps/region_*.png`) with 4 stage pins, custom vector trail canvas, and cloud overlays (`133 dc`).
  - Era `objavy` opens `PirateOceanMap3D` (`scripts/ui/pirate_ocean_map_3d.gd`): a true 3D ocean viewport with waves, buoys, ships, and Port Royal island (`803 dc`), yet still only 4 nodes.

---

## 2. Target Two-Level Architecture

### Level A — Global Campaign Atlas (`GlobalCampaignAtlas2D`, `scripts/ui/global_campaign_atlas_2d.gd`)
Replaces direct visual presentation of `WORLD_3D` during `ScreenState.WORLD_3D`:
- **Aesthetic & Composition:** Warm Central European Renaissance woodcut parchment atlas (`res://assets/map/map_ground.png` + burnt-walnut hairline border + compass rose + rhumb lines + ink hachuring).
- **Cohesive Chronological Journey:** Five richly framed cartographic era medallions positioned along one continuous historical trade/chronicle arc (Southeast desert Nile -> Central Mediterranean Rome -> Northern European Crown Lands -> Transatlantic Caribbean -> North American 1929 Coast) joined by curved double-inked routes and an animated brass courier marker.
- **Smooth Camera & Interaction:** Hovering or selecting an era smoothly pans & subtly zooms the atlas canvas (`lerpf` / `UiMotion` aware), highlights the era seal (`X / 10` completion counter, earned Golden Stars, Boss Seal state), dims locked eras beneath carved woodcut storm clouds (`woodcut_storm_cloud.png`), and opens a crisp walnut-and-gold Era Dossier card.
- **Performance Win:** Hiding `world_3d_root` (`visible = false`, `PROCESS_MODE_DISABLED`) while `GlobalCampaignAtlas2D` is active cuts global map 3D draw calls from `433` down to pure 2D batched canvas rendering while preserving lazy `world_3d_root` invariants for legacy tests (`verify_campaign_g1.gd`).

### Level B — Top-Down 2.5D Regional Maps (`RegionalEnvDiorama25D` + `RegionalMap25D` / `PirateOceanMap3D`)
Entering an era transitions cleanly into a top-down 2.5D environmental map displaying all **10 encounters** (`CampaignEncounterAtlas`):

| Era | Viewport Architecture | Signature 2.5D Environmental Kit (`<= 3` Lights, Batched Props) | Lighting & Atmosphere Target | Budget (`dc` / FPS) |
|---|---|---|---|---|
| **I. Ancient Egypt & Greece** *(Phase 1 Lead Prototype)* | `RegionalMap25D` + `RegionalEnvDiorama25D` | Shimmering Nile ribbon, stepped Giza Pyramids, Karnak columns, Luxor obelisks, oasis palms, desert caravan stone road, golden dust motes | Warm `2900K` golden desert sun + amber rim light (`1.0, 0.84, 0.56`) | `< 140 dc` / `> 120 FPS` |
| **II. Imperial Rome** | `RegionalMap25D` + `RegionalEnvDiorama25D` | Oval Colosseum amphitheater ring, Roman aqueduct arches, paved Via Appia basalt road, marble column villas, cypress groves | Sunlit Tuscan ochre (`1.0, 0.88, 0.68`) + terracotta horizon | `< 140 dc` / `> 120 FPS` |
| **III. Medieval Bohemia** | `RegionalMap25D` + `RegionalEnvDiorama25D` | Walled Prague/Karlštejn castle keeps, cathedral spires, river bend, `MultiMeshInstance3D` pine forests, cobblestone Crown Road | Crisp afternoon amber + soft cool valley ambient mist | `< 140 dc` / `> 120 FPS` |
| **IV. Age of Piracy** | `PirateOceanMap3D` (Upgraded to 10 nodes) | Shader ocean waves, 3 pirate vessels, fortresses/ports, rocky stacks, reef atolls, lantern cask buoys | Golden maritime dusk sky (`1.0, 0.90, 0.72`) | `< 850 dc` / `> 120 FPS` |
| **V. 1920s Prohibition** | `RegionalMap25D` + `RegionalEnvDiorama25D` | Art Deco dark limestone towers with emissive amber windows, docks & rail piers, warm streetlamps, rain streaks | Midnight indigo noir + warm `2700K` amber sodium contrast | `< 140 dc` / `> 120 FPS` |

**OpenGL 3.3 Budget Enforcement:**
- `RegionalEnvDiorama25D` uses an isolated `SubViewport` (`own_world_3d = true`, `UPDATE_WHEN_VISIBLE`, `msaa_3d = Viewport.MSAA_2X`), `MeshBatchHelper` static merging for repeated architecture/nature, `SHADOW_CASTING_SETTING_OFF` on distant background props, and **strictly `<= 3` lights** (staying well under OpenGL 3.3's 8-light single-pass limit).
- All animations obey `UiMotion.is_reduced_motion()`.

---

## 3. Lossless Save Migration (`Schema 3` + `campaign_atlas_version = 250`)

Existing saves store:
- `era_stage[era_id]`: integer `0..3`
- `era_cleared[era_id]`: bool
- `city_stars[city_id]`: integer `0..3`

We add `[campaign_atlas]` fields in `LialoCatalog` (`scripts/lialo_catalog.gd`) **without breaking or removing legacy fields**:
- `campaign_atlas_version: int = 250`
- `era_encounter_idx: Dictionary` (`0..9` cursor per era)
- `completed_encounters: Dictionary` (`Array[int]` per era)
- `encounter_stars: Dictionary` (`encounter_id -> int`)

**Migration Rule (`campaign_atlas_version < 250`):**
1. If `era_cleared[eid] == true` -> mark all `0..9` completed and `era_encounter_idx[eid] = 9`.
2. Else map `era_stage[eid]`:
   - `0` -> `era_encounter_idx = 0`, `completed = []`
   - `1` -> `era_encounter_idx = 3`, `completed = [0, 1, 2]` *(clears prior main arc up to Stage 1 equivalent)*
   - `2` -> `era_encounter_idx = 6`, `completed = [0, 1, 2, 3, 4, 5]`
   - `3` -> `era_encounter_idx = 9`, `completed = [0, 1, 2, 3, 4, 5, 6, 7, 8]`
3. Conversely, whenever any encounter `k` completes in the new 50-encounter flow, we update `completed_encounters[eid]` and project `era_stage[eid] = maxi(old, encounter_idx_to_legacy_stage(k_next))`, ensuring legacy save inspection, endless unlock checks, and `verify_campaign_g1.gd` stay 100% consistent.
