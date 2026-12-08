---
name: environment-art-and-worldbuilding
description: Directs historical differentiation across LIALO's five eras (Egypt, Rome, Bohemia, Age of Exploration, 1929 Chicago) and Act VI across lobby, maps, and 3D battle lighting/props.
---

# Environment Art & Worldbuilding

## When to Use
- Designing or upgrading `assets/lobby/` (`menu_bg*.png`), `assets/maps/` (`region_*.png`), `EraEnvironmentDirector` atmospheric presets, `TavernSceneBuilder`, or Act VI (`act_vi`) staging.

## When NOT to Use
- Character anatomy/rigging (`character-design-and-2.5d-rigging`) or card front illustration.

## LIALO Context & Key Files
- 3D atmosphere & props: `scripts/battle/era_environment_director.gd`, `scripts/battle/tavern_scene_builder.gd`, `scripts/battle/tavern_reality_shift.gd`
- Maps & ocean travel: `scripts/ui/regional_map_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`
- Assets: `assets/maps/` (`1376×768`), `assets/lobby/` (`1376×768`)

## Workflow
1. **Honor Each Era's Visual Signature:**
   - **Era I (`antika`):** Sandstone, papyrus, ancient carvings, muted Nile amber (`#D8A95B`).
   - **Era II (`rim`):** Weathered marble, Roman arches, imperial crimson/bronze (`#A94238`).
   - **Era III (`stredovek`):** Carved oak timber, stone keeps, linen, `2700K–3200K` hearth candlelight (`#C98C4E`).
   - **Era IV (`objavy`):** Maritime charts, weathered ship oak, compass brass, salt-spray slate (`#5E808A`).
   - **Era V (`prohibicia`):** Art Deco walnut/brass geometry, smoky speakeasy noir (`#8D7344`).
   - **Act VI (`act_vi`):** Deep ink-flooded threshold below the Ouroboros vault, golden lantern accents tied directly to the main tavern.
2. **Enforce 3-Plane Tabletop Depth:** Keep background maps/walls restrained in value and detail so foreground cards, Draw Deck, Score Chalice, Heart HP, and HUD captions remain effortlessly readable.
3. **Anchor 3D Storytelling Props Safely:** Mount props on `EraStoryPropsRoot` outside card/relic collision zones (`TavernRealityShift` baseline-safe) and reject garbled signage on any backdrop.

## Decision Criteria & Quality Checklist
- [ ] Eras look unmistakably distinct yet painted in the exact same woodcut ink/wash world.
- [ ] Background props never occlude cards or collide with relics.

## Verification & Expected Output
- Run `verify_v042_world_identity.gd`, `verify_map_landmarks_e4_gpu.gd` (OpenGL), and inspect rendered frames at `1920×1080` and `1366×768`.
