# LIALO — Art Asset Roadmap & 29-Character Audit Matrix

**Art Direction Anchor:** Central European Renaissance Woodcut (`#120D08` ink contours, muted hand-tinted washes, aged rag parchment `#F0E4CB`, candlelit `2700K–3200K` warmth).  
**Hard Freeze Policy:** All **10 Tabletop Relics (`TRELIC_*`)** are **APPROVED & FROZEN**. Zero redesigns or destructive asset edits will be performed on tabletop relics.  
**Production Safety Policy:** Zero production PNGs under `assets/characters/`, `assets/cards/`, or `assets/story/comics/` are overwritten without explicit owner approval via the GitHub Visual Review Gallery (`docs/art_review/`).

---

## 1. Card Suits — Hand-Drawn Integration Pipeline

Four untouched pencil drawings from the owner/artist are archived privately in gitignored `assets_raw_human/suits/` and processed deterministically via `tools/human_art_ingest.py` (`Pillow + NumPy` local high-pass shadow normalization + `#120D08` ink threshold + LIALO color washes):

| Suit | Symbol | Source Archive (`gitignored`) | Gallery Variants Generated | Status | Next Action |
|---|---|---|---|---|---|
| **Srdce / Červen** | Engraved Oak-Scroll Heart | `cerven_raw.jpg` | Clean Ink, Transparent, Warm Wash, Antique Gilt, 128/64/32px Strip | **Ready for Owner Review** | Awaiting owner selection (`Wash` vs `Gilt`) before swapping production card/UI atlas glyphs |
| **Zelené / List** | Ornate Oak Leaf | `zelen_raw.jpg` | Clean Ink, Transparent, Warm Wash, Antique Gilt, 128/64/32px Strip | **Ready for Owner Review** | Same; verify clean alpha readability at `32×32` HUD pips |
| **Žaludy** | Filigree Acorn | `zalud_raw.jpg` | Clean Ink, Transparent, Warm Wash, Antique Gilt, 128/64/32px Strip | **Ready for Owner Review** | Same; check dark ink weight on parchment cards |
| **Kule / Gula** | Heraldic Sleigh Bell | `gula_raw.jpg` | Clean Ink, Transparent, Warm Wash, Antique Gilt, 128/64/32px Strip | **Ready for Owner Review** | Same; phone cast shadow already cleanly removed |

---

## 2. Complete 29-Character Art Matrix (`768×1024`, 4-Layer `2.5D` Rigs)

Verified from `assets/characters/25d_multi/*/{L1_torso,L2_head,L3_prop,glow}.png` (29 directories) and `CHARACTER_ART_AUDIT.md`:

| Character | Current Asset (`25d_multi/`) | Visual Quality | Hand-Drawn Candidate | Priority | Required Work |
|---|---|---|---|---|---|
| `exp_zdislava` | 4-layer (`L1..L3`, `glow`) | Low-Medium (porcelain AI symmetry, desk slab `y>880`) | **Yes — Flagship Human Candidate #1** | **P0** | Full hand-drawn woodcut redraw; remove slab cutoff, give authentic Bohemian noblewoman expression |
| `exp_tommy_twohats` | 4-layer (`L1..L3`, `glow`) | Medium (uncanny AI grin, smooth digital suit) | **Yes — Flagship Human Candidate #2** | **P0** | Full hand-drawn redraw preserving stacked twin-fedoras silhouette & noir charcoal hatching |
| `exp_vexillus` | 4-layer (`L1..L3`, `glow`) | Low-Medium (plastic toga shading, generic scowl) | **Yes — Flagship Human Candidate #3** | **P0** | Full hand-drawn redraw with carved senatorial scroll & toga cross-hatching |
| `exp_ptolemos` | 4-layer (`L1..L3`, `glow`) | Medium-Low (flat face, bright value mismatch) | Yes (Brief Ready) | **P1** | Structural paint-over / redraw: crooked monocle glasses, papyrus clutter free of bottom edge |
| `exp_vaelen` | 4-layer (`L1..L3`, `glow`) | Low-Medium (rigid passport symmetry) | Yes (Brief Ready) | **P1** | Structural paint-over / redraw: gaunt accountant posture, brass spectacles & ledger inkwork |
| `exp_barnabas` | 4-layer (`L1..L3`, `glow`) | Medium (modern comic ink weight) | Paint-Over Brief | **P1** | Artist paint-over on `L1`/`L3` to add engraving crosshatch & remove bottom goblet cutoff |
| `exp_barnacle_bob` | 4-layer (`L1..L3`, `glow`) | Medium-High (clean comic ink, barrel at bottom) | Paint-Over Brief | **P2** | Artist paint-over to coarsen ink contour lineweight to match `objavy_*` woodcuts |
| `exp_unnamed_scribe` | 4-layer (`L1..L3`, `glow`) | Strong concept (pseudo-text scribbles on scroll) | Paint-Over Brief | **P1** | Artist clean-up on `L3_prop` scroll glyphs (remove AI pseudo-script) + crisp hood ink |
| `antika_amenhotep` | 4-layer (`551px` bottom cloak) | Strong | Optional Taper | **P2** | Minor alpha edge taper at `y>920` so cloak sits behind card fan seamlessly |
| `antika_hypatia` | 4-layer (`605px` bottom cloak) | Strong | Optional Taper | **P2** | Minor alpha edge taper at `y>920`; keep sharp astrolabe silhouette |
| `objavy_bartholomew` | 4-layer | Strong (slightly bright cyan compass glow) | Palette Tweak Candidate | **P3** | Mute `glow.png` cyan toward antique teal-amber (`#D6A84C` / `#4E8A82`) |
| `antika_khaemwaset` | 4-layer | Strong | No | **KEEP** | Production Integrated — preserve as benchmark woodcut |
| `antika_ramesses` | 4-layer | Very Strong (Boss) | No | **KEEP** | Production Integrated — preserve |
| `rim_flavius` | 4-layer | Flagship | No | **KEEP** | Production Integrated — preserve |
| `rim_crixus` | 4-layer | Strong | No | **KEEP** | Production Integrated — preserve |
| `rim_cassius` | 4-layer | Strong *(ring fixed)* | No | **KEEP** | Production Integrated — preserve |
| `rim_caesar` | 4-layer | Strong (Boss, *ring fixed*) | No | **KEEP** | Production Integrated — preserve |
| `stredovek_bohus` | 4-layer | Strong | No | **KEEP** | Production Integrated — preserve |
| `stredovek_enrico` | 4-layer | Very Strong | No | **KEEP** | Production Integrated — preserve |
| `stredovek_jindrich` | 4-layer | Flagship | No | **KEEP** | Production Integrated — preserve |
| `stredovek_karel` | 4-layer | Strong (Boss) | No | **KEEP** | Production Integrated — preserve |
| `objavy_calico` | 4-layer | Strong | No | **KEEP** | Production Integrated — preserve |
| `objavy_norrington` | 4-layer | Flagship | No | **KEEP** | Production Integrated — preserve |
| `objavy_anne_bonny` | 4-layer | Strong (Boss) | No | **KEEP** | Production Integrated — preserve |
| `prohibicia_nitti` | 4-layer | Strong | No | **KEEP** | Production Integrated — preserve |
| `prohibicia_guzik` | 4-layer | Strong | No | **KEEP** | Production Integrated — preserve |
| `prohibicia_warden` | 4-layer | Flagship | No | **KEEP** | Production Integrated — preserve |
| `prohibicia_capone` | 4-layer | Strong (Boss) | No | **KEEP** | Production Integrated — preserve |
| `theodoric` | 4-layer | Flagship (Guide/Act VI) | No | **KEEP** | Production Integrated — preserve |

**Roster Totals:** `18 KEEP` (`Production Integrated`), `3 MINOR CLEANUP`, `8 exp_*` prioritized for human-artist redraw/paint-over (`3 P0 Full Redraw`, `2 P1 Structural Rework`, `3 P1–P2 Artist Paint-Over`).

---

## 3. Tabletop Relics Status (Frozen)
All 10 3D Tabletop Relics (`TRELIC_GOLD_SCALES`, `TRELIC_WAR_HORN`, `TRELIC_BLOOD_SEAL`, `TRELIC_SOUL_BELL`, `TRELIC_IRON_CHAIN`, `TRELIC_STAR_BOW`, `TRELIC_CENSER`, `TRELIC_HOLLOW_MASK`, `TRELIC_ASH_GLASS`, `TRELIC_PHOENIX_BOX`) remain **`Approved (Frozen — Do Not Redesign)`** per direct owner rule.
