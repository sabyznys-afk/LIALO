---
name: art-direction-and-anti-ai-authenticity
description: Enforces LIALO's Central European Woodcut Renaissance style and mandatory Anti-AI Visual Authenticity gate across all characters, cards, maps, environments, and UI assets.
---

# Art Direction & Anti-AI Visual Authenticity

## When to Use
- Reviewing, directing, approving, or auditing any 2D/2.5D/3D visual artwork, `V050_VISUAL_GOLD_STANDARD.md`, contact sheets, or image prompts.

## When NOT to Use
- Pure GDScript gameplay logic or audio mixing without visual asset evaluation.

## LIALO Context & Key Files
- Master Visual Style Bible: [`ART_DIRECTION_MASTER.md`](../../../ART_DIRECTION_MASTER.md)
- World Identity Art Spec: [`docs/ART_DIRECTION_V042.md`](../../../docs/ART_DIRECTION_V042.md)
- Detailed gate rubric: [`references/anti-ai-quality-checklist.md`](./references/anti-ai-quality-checklist.md)

## Workflow
1. **Anchor to Woodcut Renaissance:** Enforce carved ink silhouettes (`#120D08`, `2–3px` outer contours, `1px` directional hatching), muted watercolor/gouache washes over aged parchment (`#F0E4CB`), dark walnut UI (`#17110C`), antique gold (`#D6A84C`), and `2700K–3200K` candlelight.
2. **Reject Every Prohibited AI Defect:** Never approve assets with malformed hands/fingers, asymmetrical distorted eyes, impossible architecture, floating unsupported objects, generic glossy/airbrushed digital painting, or neon purple/blue glow.
3. **Zero Tolerance for AI Pseudo-Text:** Reject garbled Latin, distorted numerals, unreadable signs, or nonsense map cartouches. Create clean blanks and render real typography inside Godot or clean post-processing.
4. **Compare on Contact Sheets:** Evaluate assets grouped side-by-side (`card vs card`, `character vs character`, `era vs era`) before integration — isolated quality is not sufficient.
5. **Inspect In-Engine:** View final integrated assets in live OpenGL 3.3 screenshots at both tabletop scale (`1366×768`) and full HD (`1920×1080`).

## Decision Criteria & Quality Checklist
- [ ] Passed all 10 criteria in [`references/anti-ai-quality-checklist.md`](./references/anti-ai-quality-checklist.md).
- [ ] Provenance, edits made, and integration target documented.
- [ ] Approved against Gold Standard references (`V050_VISUAL_GOLD_STANDARD.md` once created).

## Verification & Expected Output
- Run `python tools/ai_studio_inspect.py assets`, inspect contact sheet + OpenGL scene PNGs via `read_file`, and emit pass/revise/reject verdicts with exact defects flagged.
