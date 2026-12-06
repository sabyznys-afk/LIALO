---
trigger: model_decision
description: "Apply whenever generating, auditing, editing, or integrating 2D/2.5D/3D visual art, portraits, cards, maps, tavern backdrops, or UI icons."
---

# Art Direction & Anti-AI Quality Rules

1. **Master Style:** Enforce **Central European Woodcut Renaissance** per [`ART_DIRECTION_MASTER.md`](../../ART_DIRECTION_MASTER.md) (`#120D08` ink contours `2–3px`, `1px` cross-hatching, warm parchment `#F0E4CB`, walnut `#17110C`, antique gold `#D6A84C`, `2700K–3200K` candlelight).
2. **Zero AI Defects:** Immediately reject or repair:
   - Unreadable AI pseudo-text, fake Latin, or distorted numerals on stone lintels, signs, maps, or scrolls.
   - Anatomical defects (extra/missing fingers, melted faces, mismatched eyes, incoherent limbs).
   - Protruding horizontal "desk horizon wings" jutting into empty RGBA space on `768×1024` `2.5D` busts.
   - Off-model corner twigs/specks breaking `540×810` card frame symmetry.
   - Plastic airbrushed gradients, neon purple/blue glow, or photorealistic PBR clashes.
3. **Production Gates (`v0.5.0`+):** Do not batch-generate final assets before verifying canonical references/gold standard contact sheets and inspecting actual in-engine renders via `read_file`.
4. **Provenance:** Track source, edits made, licensing, and final integration target for all new visual assets.
