# LIALO — Phase B Authoritative Combo Rules (`Option A`)

**Single Source of Truth:** [`scripts/battle/combo_rules_engine.gd`](scripts/battle/combo_rules_engine.gd) (`class_name ComboRulesEngine`)

Both **player** and **AI** share the exact same validation, rank caps, partner discovery, action enumeration, effect resolution, and scoring math.

---

## 1. Legality & Rank Limits

- **Core Rule:** Any **2 or 3 cards** of the same eligible printed rank may be played together as a single combo action.
- **Mixed Standard Ranks:** **Strictly illegal** (e.g., `7 + 10` rejected).
- **Lead Playability:** Under `validate_combo(cards, can_play_fn)`, at least one staged card must satisfy the current table legality check (`_can_play`), and pending `7`/Phoenix or `E`/Chronos restrictions still apply cleanly.
- **Per-Rank Caps:**
  - `8` (Eight): max **4** cards (`MAX_EIGHT_COMBO = 4`)
  - `E` (Ace): max **3** cards (`MAX_ACES_PER_COMBO = 3`)
  - `7, 9, 10, D, H, K`: max **3** cards (`MAX_STANDARD_COMBO = 3`)
  - `PWR` (Power Cards): max **4** cards (`MAX_POWER_COMBO = 4`)
  - Wild Power Cards (`wild == true` / `is_wild == true`): may pair with a matching base rank or other Power Cards.
- **Class Handling:** `MERCHANT` cards may legally join same-rank combos for both player and AI; per `resolve_rank_combo_effects()`, `MERCHANT` standard cards skip their printed rank ability in exchange for their class bonus (`+8 + min(20, floor(gold/15))` pts, `+10g`, and `×1.25` at `>= 60 Fl`).

---

## 2. Per-Rank Combo Behavior Table

| Rank | Base Chip | 1-Card Effect | 2-Card Effect | 3-Card Effect | Cap | Stacks | Resolution | Counterable By | Player Choice |
| :--- | :---: | :--- | :--- | :--- | :---: | :---: | :--- | :--- | :--- |
| `7` | `7` | Rival draws `+2` | Rival draws `+4`; `14` base pts | Rival draws `+6`; `21` base pts | `3` | Yes | `per_card` | `7`, `SPEC_PHOENIX` | None |
| `8` | `8` | Chain linker | `16` base pts (faster shed) | `24` base pts (`4× = 32`) | `4` | Yes | `per_card` | None | None |
| `9` | `9` | `+1` Mage Charge, `+1` Redraw* | `+2` Charge, `+2` Redraws; `18` base pts | `+3` Charge, `+3` Redraws; `27` base pts | `3` | Yes | `per_card` | None | None |
| `10` | `10` | `+5` Florins* | `+10` Florins; `20` base pts | `+15` Florins; `30` base pts | `3` | Yes | `per_card` | None | None |
| `D` (Jack) | `12` | `+1` Guard Shield* | `+2` Shields; `24` base pts | `+3` Shields; `36` base pts | `3` | Yes | `per_card` | None | None |
| `H` (Queen) | `16` | Wild suit change | Suit chosen once; `32` base pts | Suit chosen once; `48` base pts | `3` | No | `once` | None | Choose Suit |
| `K` (King) | `18` | `1–3 ♥` dmg + Curse | Curse applies once (lead suit); `36` base pts | Curse applies once; `54` base pts | `3` | No | `once` | `K` | None |
| `E` (Ace) | `20` | `1 ♥` dmg + Turn Lock | **`4 ♥` dmg** + Turn Lock; `40` base pts | **`6 ♥` dmg** + Turn Lock; `60` base pts | `3` | Yes | `escalating` | `E`, `SPEC_CHRONOS` | None |

*\*Disabled during early tutorial steps (`tutorial_mode && tutorial_step < 3`).*

---

## 3. Scoring Formula & Honest Labels

- **Linear Base Subtotal:** `base_subtotal = lead_val × cnt` (when all cards share value) or `sum(card_values)`.
- **Combo Synergy Multiplier (`COMBO_SYNERGY_MULT`):** `1.0` for `1, 2, 3, 4` cards (exact linear contract matching `verify_gameplay_overhaul.gd`).
- **Real Multipliers (`x_mult_product`):** Only genuine multiplicative sources modify `x_mult_product` (e.g., Knight `×1.5`, Mage 2/2 `×2.0`, Merchant Gilded Leverage `×1.25` at `>= 60 Fl`, Loaded Dice, active Relics, Grand Seal, Class Resonance, boss modifiers). Soft-capped above `6.0×` via `6.0 + (x - 6.0) * 0.35`.
- **UI Labels (`ScoringEngine.get_slam_name`):**
  - `1`: `Single Play` / `Arcane Play`
  - `2`: `Double Combo (2 cards)` *(never misleading `×2`!)*
  - `3`: `Triple Combo (3 cards)`
  - `4`: `Quad Combo (4 cards)`
- **Pre-Commit Preview:** `_preplay_preview_lbl` and `stack_action_btn` read live `ScoringEngine.calculate_hand_score()` (including `encounter_rule`, `round_num`, `player_gold`) plus `ComboRules.format_combo_preview_effects()`, displaying `(×M)` **only** when `x_mult_product > 1.01`.

---

## 4. AI Interpretation & Counterplay

- `BattleRulesEngine.choose_ai_play_plan()` enumerates moves strictly via `ComboRulesEngine.enumerate_legal_plays(ai_hand, can_play_fn, can_combo)`.
- Each candidate is scored with real `ScoringEngine.calculate_hand_score()` passing `encounter_rule`, `boss_mod`, `round_num`, and `is_preview = true` (fixing the Phase A `RANK_INVERSION_TIDE` asymmetry and `×1.35` combo EV inflation).
- `BattleTable3D._apply_ai_cards_play_state()` re-validates every AI plan with `ComboRules.validate_combo()` before execution, clamping to the lead card and logging an error if ever violated.
- **Counterplay:** Players can counter stacked `7`s with `7` or `SPEC_PHOENIX`, counter `E` Turn Locks with `E` or `SPEC_CHRONOS`, and block `K` Curses with `K`.
