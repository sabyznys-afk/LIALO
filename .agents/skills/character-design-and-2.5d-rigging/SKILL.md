---
name: character-design-and-2.5d-rigging
description: Manages LIALO canonical character identity sheets, proportion rules, 768x1024 4-layer RGBA 2.5D cutouts, and bespoke character silhouette/rig integration across all 29 rigs.
---

# Character Design & 2.5D Rigging

## When to Use
- Designing or remastering characters (Theodoric, Wandering Peddler, Five Seal Keepers, 4 MP Champions, 8 Expansion NPCs), canonical identity sheets, or `CharacterRig3D` / `assets/characters/25d/` cutouts.

## When NOT to Use
- Static environment backdrops (`environment-art-and-worldbuilding`) or writing character lore dialogue (`narrative-lore-and-dialogue`).

## LIALO Context & Key Files
- Rig & shader system: `scripts/battle/character_rig_3d.gd`, `shaders/`
- Build scripts & counts: `tools/build_v042_bespoke_25d.py`, `tools/build_character_multilayer_25d.py`, `29` rigs (`21` core + `8` `exp_*` bespoke 4-layer cutouts)
- Format: `768×1024` RGBA (`L1_torso.png`, `L2_head.png`, `L3_prop.png`, `glow.png`)

## Workflow
1. **Define Canonical Sheet First:** Document face shape, nose/brow proportions, hair/beard, period costume, signature prop (e.g., Vaelen's brass abacus, Ptolemos's lens, Tommy's double fedoras), palette, and lighting so the character stays identical across portraits, comics, codex, and 2.5D duel table.
2. **Build Clean Layer Separations:** Paint/pack `L1_torso`, `L2_head`, `L3_prop`, and `glow` at consistent `768×1024` RGBA dimensions and anchored lower-bust pivots.
3. **Eliminate Silhouette Artifacts:** Never allow horizontal "desk horizon wings" protruding into outer RGBA space (`exp_*` busts sit cleanly behind the 3D table). Check `(0,0)` outer alpha `== 0.0`.
4. **Verify Distinct Profiles in `CharacterRig3D`:** Ensure headgear, accessories (`CharacterRig3D.attach_variant_accessory`), and gouache rim colors match character lore and react cleanly during card-play/damage/victory states.

## Decision Criteria & Quality Checklist
- [ ] Facial identity recognizable across dossier, cutscene, and duel table.
- [ ] All 4 layers (`L1_torso`, `L2_head`, `L3_prop`, `glow`) present with crisp RGBA edges.
- [ ] `verify_alpha_readiness.gd` (`29/29` 4-layer completeness) + `verify_v042_world_identity.gd` pass.

## Verification & Expected Output
- Run `verify_alpha_readiness.gd`, `verify_characters_e3_gpu.gd` (when applicable under OpenGL), and inspect side-by-side contact sheets + in-match framing via `read_file`.
