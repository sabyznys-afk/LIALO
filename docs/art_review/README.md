# LIALO Visual Art & Asset Review Gallery

Official GitHub-native review portal on branch `feat/campaign-overhaul-renaissance`. Every candidate preserves original sources (`assets_raw_human/`, gitignored) and tracks SHA-256 provenance.

**Locked Baseline:** Tabletop Relics (`TRELIC_*`) carry status **`Approved`** and remain **frozen/unchanged** per owner directive.

## Standard Acceptance Statuses
`Approved` · `Ready for Owner Review` · `Needs Human Artist` · `Needs Revision` · `Rejected` · `Production Integrated`

## Gallery Sections

| Section | Coverage | Current Status Mix | Open |
|---|---|---|---|
| **Hand-Drawn Card Suits** | `zalud`, `zelen`, `cerven`, `gula` (`4` suits + scale strips) | `Ready for Owner Review` (deterministic cleanups) | [suits/index.md](suits/index.md) |
| **Complete Character Roster** | All **29/29** rigs (`21` core incl. `25d_multi/` + `8 exp_*` asymmetry audit) | `Approved` (reviewed only), `Needs Revision`, `Needs Human Artist` | [characters/index.md](characters/index.md) |
| **Global Atlas & Regional Maps** | `atlas_2d` + all **5** regions (`151–186` dc OpenGL 3.3) | `Ready for Owner Review`, `Approved`, `Needs Revision` | [maps/index.md](maps/index.md) |
| **Motion Comic Clarity & Shader-Free A/B** | Top **8** darkest / **7 HIGH** panels (`12` evaluated + `shader_free_mode=true`) | `Ready for Owner Review` (`Shader-Free + Source Candidates`) + `Needs Human Artist` | [comics/index.md](comics/index.md) · [shader_free_comparison.md](comics/shader_free_comparison.md) |
| **Pre-Merge Dual-Res GPU Captures** | `1366×768` & `1920×1080` live OpenGL 3.3 PNGs (`RTX 4060`) | Visually Inspected | [assets/pre_merge/](assets/pre_merge/) · [Pre-Merge Reports](../../reports/pre_merge/EXECUTIVE_REPAIR_REPORT.md) |
| **Tabletop Relics** | All existing 3D tabletop relics | **`Approved` (Frozen — Do Not Redesign)** | Verified Locked |
| **Reviewer Standards** | Framing, Anti-AI rules, Privacy & Sign-off workflow | Mandatory | [GALLERY_GUIDE.md](GALLERY_GUIDE.md) |
