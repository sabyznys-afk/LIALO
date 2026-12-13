# Executive Summary — LIALO Pre-Release Deep Quality Audit

**Project:** LIALO — Chronicles of the Eternal Table (`D:\downpour-godot`, `main` @ `7392ce8`)  
**Audit Date:** `2026-12-13` • **Test Hardware:** `NVIDIA GeForce RTX 4060` + `Intel i5-12400F` (`OpenGL 3.3`, Godot `4.7.2.stable`)

---

## Bottom Line
LIALO has a **strong, distinct core game** (Prší Combo-Slam rules, 17 encounter modifiers, Lobby, Options, Card Inspection, 10-language i18n, and `v0.5.0` comic folio layout) that does **not** need a core redesign. However, it is **not yet ready for Steam Early Access** due to three concrete, verified gaps:

1. **P0 Performance Spikes & Draw-Call Bloat:** Real OpenGL 3.3 profiling on an `RTX 4060` proved **1,207.5 ms cold / 175.2 ms warm freezes** when triggering Power Card VFX (`Battle_PowerVFX_Storm`), a **27.25 s** cold boot, a **9.31 s** cold battle load, **6,390 draw calls** on `WorldMap3D`, and a **1.70 s** stall opening `PeddlerShop`.
2. **Targeted Art Dissonance (Not a Full Redraw):** Only **8 `exp_*` character rigs** (AI-symmetric faces + bottom desk slabs), **~25–27 Blender clay relic/shop icons**, and **2–3 campaign maps** (`region_stredovek` Grade C, `region_rim` Grade C+ with anachronistic Hagia Sophia minarets, `region_antika` empty desert) pull down visual cohesion — while `theodoric`, 18 core rigs, `Lobby`, `Suit/Power Cards`, and `region_objavy` (Grade A) are already strong.
3. **Release & Steam Gates:** Human foreground playtest is still pending, **4 Phase 7 BGM stems** remain unproduced, and Steam publishing is gated by **Steam Partner tax onboarding**, real App/Depot IDs, GodotSteam 4.7.2 binary wiring, and Steam store capsules/trailer.

## Recommended Decision Order
1. **Approve Wave 1 (`W1-01`..`W1-05`) first** — fixes the `1.2s` VFX freeze, `6,390` WorldMap draw calls, and `27s` cold boot without touching gameplay or art.
2. **Onboard Human Artist onto Wave 2–4 (`W2-01`, `W3-01`, `W3-03`, `W4-01`, `W4-02`)** — prioritize `exp_zdislava`, `exp_tommy_twohats`, `exp_vexillus`, `region_stredovek`, `region_rim`, and clay relic/shop icons.
3. **Complete Wave 6 (`W6-01`..`W6-03`)** — human playtest, Steam Partner tax/App ID setup, and 4 BGM stems.
