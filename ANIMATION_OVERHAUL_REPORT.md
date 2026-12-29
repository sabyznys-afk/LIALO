# LIALO — Animation & Presentation Overhaul Report

## 1. Shared Motion Primitives Added (`scripts/ui/ui_motion.gd`)

All new animations strictly honor `UiMotion.pace_duration()` and `UiMotion.is_reduced_motion()` for instant accessibility parity:

1. **`card_deal_arc_3d(...)`** — Parabolic 3D draw arc from the real physical draw shoe (`Vector3(-0.92, 0.96, -0.34)`) to the target hand/slot transform, combining height lift, gentle pitch/roll settle, and `TRANS_CUBIC` / `EASE_OUT` deceleration.
2. **`camera_turn_settle(...)`** — Coordinated turn-transition camera offset/settle helper that avoids fighting continuous camera FOV lerps.
3. **`reward_badge_stagger(...)`** — Staggered scale + fade reveal for post-duel spoils, cards, and relic badges with crisp overlapping cadence.

---

## 2. Gameplay & Tabletop Integration

- **Card Dealing (`scripts/battle_table_3d.gd`):** Upgraded `_animate_deal_pop_in()` to launch dealt cards along a natural 3D arc from the draw shoe instead of popping vertically in place.
- **Turn-Owner Camera Breathing (`scripts/battle_table_3d.gd`):** Integrated rival-turn FOV breathing (`+1.2°` via `turn_fov_add`) directly into `_process()`'s existing `target_fov` lerp so it never fights the camera controller.
- **Living Table Events (`scripts/battle/living_table_director.gd`):**
  - Smooth `0.42s` tabletop tint transitions between eras (instant under Reduced Motion or `instant=true`).
  - Staggered drop-in / retreat animations for pooled era props across stage tiers `0..3`.
  - Dynamic `TableLivingPulseRing` pulse & color response for `card_play`, `combo_slam`, `seven_curse`, `ace_strike`, `suit_change`, `power_card`, `boss_phase_two`, `victory`, and `defeat`.
- **Reward Modal Presentation (`scripts/campaign/campaign_rewards_modal.gd`):** Switched draft card reveal to `UiMotion.reward_badge_stagger()`.
- **Opponent Rig Expressiveness (`scripts/battle/character_rig_3d.gd` + `scripts/battle/character_motion_profiles.gd`):**
  - Added archetypes & motion profiles for 4 Viking characters (`vikings_bjorn`, `vikings_skald_erik`, `vikings_ulf_berserker`, `vikings_astrid_jarl`).
  - Preserved all articulated facial/prop pivots (`JawRoot`, `EyeL`, `EyeR`, `SculptedBrow_L`, `SculptedBrow_R`, `VisorHingePivot_L`, `VisorHingePivot_R`, `GhostLanternHolder`) during static pivot mesh batching — verified by `verify_phase7_living_opponents.gd` (**32/32 passed**).
- **Arena Sway & Atmosphere (`scripts/battle/battle_arena_environment.gd`):** All 7 bespoke arenas include wind-swaying banners/pennants and ambient motes/spray/embers driven by `step_arena()`.

---

## 3. Verification Status

- **Automated Tested:** `verify_major_expansion.gd` (**109/109**), `verify_phase7_living_opponents.gd` (**32/32**).
- **Visually Inspected (Static Stills):** Active `TableLivingPulseRing` + Tier 3 props verified in live OpenGL 3.3 stills (`06_battle_vikings_fixed_1080p.png`, `10_battle_vikings_tier3_reaction_1080p.png`).
- **Unverified / Pending Human Playtest:** Subjective motion feel, arc timing speed across rapid multi-card turns, and camera FOV breathing comfort during extended live play sessions.
