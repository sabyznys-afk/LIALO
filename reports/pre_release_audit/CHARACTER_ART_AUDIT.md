# Phase D — Character Art & Anti-AI Visual Quality Audit (`LIALO`)

**Scope:** All **29** production `2.5D` character rigs (`assets/characters/25d_multi/<id>/{L1_torso,L2_head,L3_prop,glow}.png`, `768×1024 RGBA`), evaluated against `ART_DIRECTION_MASTER.md` (Central European Woodcut Renaissance) and direct visual inspection of `docs/art_renaissance/characters_expansion_ingame_before_after.jpg`, `characters_rome_rings_before_after.jpg`, and `LIALO_CHARACTER_ART_AUDIT.md`.

**Important Note on External Playtesters vs. Owner Perception:** While 3 external playtesters did not flag AI art strongly, direct owner and art-director inspection confirms that the 8 `exp_*` rigs still carry telltale AI/modern-digital traits (over-smooth vector-comic faces, symmetric "passport-photo" front-facing framing, and cut-off horizontal tabletop props at `y>880`), even after `v050_character_harmonize.py` luminance/saturation grading.

---

## 1. Complete 29-Character Decision Table

| Character ID | Era / Role | Current Visual Quality | Visual Identity | AI-Feel Risk | Anatomy | Silhouette | Expression | Clothing & Props | Consistency | Technical Asset (`768×1024`) | Recommended Action |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `antika_khaemwaset` | Era I | Strong | High (khopesh + scale) | Low | Good | Crisp | Stern | Period-accurate | High | Clean 4-layer | **KEEP** |
| `antika_amenhotep` | Era I | Strong | High (ankh + scroll) | Low | Good | Wide robe bottom (`551px`, masked by hand fan) | Calm | Cohesive | High | Clean (`551px` bottom span) | **MINOR CLEANUP** (taper lower robe alpha if UI changes) |
| `antika_hypatia` | Era I | Strong | High (astrolabe) | Low | Good | Wide robe bottom (`605px`, masked by fan) | Sharp | Cohesive | High | Clean (`605px` bottom span) | **MINOR CLEANUP** (taper lower robe alpha) |
| `antika_ramesses` | Era I Boss | Very Strong | Iconic (scarab + nemes) | Low | Good | Crisp | Regal | Authentic | High | Clean | **KEEP** |
| `rim_flavius` | Era II | Flagship | High (legate cuirass) | Low | Good | Crisp | Weathered | Authentic | Excellent | Clean | **KEEP** |
| `rim_crixus` | Era II | Strong | High (gladiator) | Low | Good | Crisp | Fierce | Authentic | High | Clean | **KEEP** |
| `rim_cassius` | Era II | Strong *(ring fixed)* | High | Low | Good | Crisp | Calculating | Lorica + helmet | High | Ring halo removed in `v0.5.0` | **KEEP** |
| `rim_caesar` | Era II Boss | Strong *(ring fixed)* | Iconic (laurel + crimson) | Low | Good | Crisp | Imperious | Authentic | High | Ring halo removed in `v0.5.0` | **KEEP** |
| `stredovek_bohus` | Era III | Strong | High (coif + axe) | Low | Good | Crisp | Stoic | Medieval mail | High | Minor amber orb | **KEEP** |
| `stredovek_enrico` | Era III | Very Strong | Unmistakable (plague mask) | Very Low | Good | Iconic | Masked | Period plague coat | Excellent | Clean | **KEEP** |
| `stredovek_jindrich` | Era III | Flagship | High (beret + fur + chain) | Very Low | Good | Crisp | Confident | Benchmark woodcut | Excellent | Clean | **KEEP** |
| `stredovek_karel` | Era III Boss | Strong | Royal (crown + orb) | Low | Good | Wide cloak (`501px`) | Dignified | Authentic | High | Clean | **KEEP** (optional bottom taper) |
| `objavy_calico` | Era IV | Strong | High (bandana + pistols) | Low | Good | Crisp | Gritty | Pirate-period | High | Clean | **KEEP** |
| `objavy_bartholomew` | Era IV | Strong | High (tricorn + compass) | Low | Good | Crisp | Grizzled | Compass glow slightly cyan | High | Clean | **MINOR CLEANUP** (mute cyan compass glow to smoked teal) |
| `objavy_norrington` | Era IV | Flagship | High (bicorne + spyglass) | Very Low | Good | Crisp | Sharp | Benchmark woodcut | Excellent | Clean | **KEEP** |
| `objavy_anne_bonny` | Era IV Boss | Strong | High (cutlass + red hair) | Low | Good | Crisp | Fierce | Cohesive | High | Clean | **KEEP** |
| `prohibicia_nitti` | Era V | Strong | High (fedora + cigarette) | Low | Good | Crisp | Cold | 1929 noir | High | Clean | **KEEP** |
| `prohibicia_guzik` | Era V | Strong | High (bowler + ledger) | Low | Good | Crisp | Shrewd | Period suit | High | Clean | **KEEP** |
| `prohibicia_warden` | Era V | Flagship | High (peaked cap + keys) | Very Low | Good | Crisp | Grim | Benchmark noir woodcut | Excellent | Clean | **KEEP** |
| `prohibicia_capone` | Era V Boss | Strong | Iconic (white fedora + tommy) | Low | Good | Crisp | Menacing | Period-authentic | High | Clean | **KEEP** |
| `theodoric` | Guide / Act VI | Flagship | Iconic (hood + teal lantern) | Very Low | Good | Iconic | Mysterious | Benchmark cloak/hood | Excellent | Clean | **KEEP** |
| `exp_barnabas` | Expansion | Harmonized tone, off-style line | Medium | **High** | Front-symmetric | Bottom coin/goblet props | Generic cheerful smile | Smooth modern comic ink | Medium-Low | Desk props at `y>880` | **ARTIST PAINTOVER** (lower-half + ink hatch) |
| `exp_barnacle_bob` | Expansion | Harmonized tone, off-style beard | Medium-High | **Medium** | Good | Barrel/compass props | Gruff | Cleaner comic ink than `objavy_*` | Medium | Desk props at `y>880` | **ARTIST PAINTOVER** |
| `exp_ptolemos` | Expansion | Harmonized tone, brightest face | Medium | **High** | Front-symmetric | Monocle + bottom scroll/table | Flat neutral stare | Smooth skin shading | Medium-Low | Desk edge at `y>880` | **STRUCTURAL REWORK** (human redraw/paint-over) |
| `exp_tommy_twohats` | Expansion | Harmonized tone, uncanny grin | High concept (2 hats) | **High** | Mirrored posture | Chips/cards at bottom | Uncanny AI-grin | Suit too smooth/digital | Medium-Low | Desk props at `y>880` | **FULL REDRAW** (by human artist — huge personality upside) |
| `exp_unnamed_scribe` | Expansion / Act VI | Strong concept, scroll defect | High (blindfold/hood) | **Medium** | Good | Clean upper hood | Mysterious | Scroll carries scribble pseudo-text | Medium | Scroll pseudo-text | **ARTIST PAINTOVER** (clean scroll + ink tooth) |
| `exp_vaelen` | Expansion | Harmonized tone, flat face | Medium | **High** | Rigid front pose | Abacus/book slab at bottom | Blank stare | Smooth modern linework | Low-Medium | Desk slab at `y>880` | **STRUCTURAL REWORK** (human artist) |
| `exp_vexillus` | Expansion | Harmonized tone, plastic face | Medium | **High** | Rigid front pose | Gavel/desk edge at bottom | Generic scowl | Clean digital toga, weak hatching | Low-Medium | Desk edge at `y>880` | **FULL REDRAW** (by human artist) |
| `exp_zdislava` | Expansion | Harmonized tone, porcelain AI face | Medium-High | **High** | Symmetric portrait | Book slab at bottom | Porcelain doll symmetry | Wimple & gold brocade look AI-smooth | Low-Medium | Desk edge at `y>880` | **FULL REDRAW** (ideal flagship human-artist showcase) |

## 2. Summary Tally
- **KEEP:** 18 (`theodoric` + 17 core era rigs)
- **MINOR CLEANUP:** 3 (`antika_amenhotep`, `antika_hypatia`, `objavy_bartholomew`)
- **ARTIST PAINTOVER:** 3 (`exp_barnabas`, `exp_barnacle_bob`, `exp_unnamed_scribe`)
- **STRUCTURAL REWORK:** 2 (`exp_ptolemos`, `exp_vaelen`)
- **FULL REDRAW (Human Artist):** 3 (`exp_zdislava`, `exp_tommy_twohats`, `exp_vexillus`)
