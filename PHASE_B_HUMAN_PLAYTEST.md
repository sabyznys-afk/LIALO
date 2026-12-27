# LIALO — Phase B Human Playtest Guide & Checklist

**Status:** **Pending user testing** *(do NOT mark completed until a human plays the build with mouse & keyboard)*

---

## 1. Reference Duel Configuration

- **Encounter:** `ANT_03_PTOLEMOS` — **Scribe Ptolemos** (`Ancient Egypt`, encounter index `2`, side contract)
- **Encounter Rule:** `PAPYRUS_AUCTION` *(Gula/Bells grant `+12 Fl` & `+20 Score`; voluntary deck draws cost `4 Fl` scroll tax)*
- **Opponent Personality:** `NEARSIGHTED_SCRIBE` (`unpredictable` AI strategy)
- **Recommended Difficulty:** `Strategist (Normal)` / `classic`
- **Recommended Deck / Presets:** Test with **`Gold & Relic Tempo`** (`SPEC_MIDAS`, `SPEC_VAMPIRE`, `SPEC_CROWN`), **`Balanced Shield & Draw`**, or **`Combo Burst`**
- **Expected Pace:** ~5–8 minutes, 8–12 turns

### Windows Launch Command (Isolated Profile)
```powershell
$env:LIALO_TEST_PROFILE_DIR = "$env:TEMP\lialo_phase_b_playtest"
New-Item -ItemType Directory -Force $env:LIALO_TEST_PROFILE_DIR | Out-Null
& "C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path "D:\downpour-godot-wt-core-gameplay-phase-b"
```

---

## 2. 10-Point Human Playtest Checklist

1. [ ] Did you understand the rules (`PAPYRUS_AUCTION`, suit/rank matching, HP vs Score) without external explanation?
2. [ ] Did you face meaningful decisions on most turns (play vs draw, single vs combo, save counter, change suit)?
3. [ ] Were same-rank combos (2–3 matching cards, incl. `7/9/10/D/H/K`) easy to discover, stage, cancel, and execute?
4. [ ] Did the AI feel fair (same combo rules, legal moves, reasonable suit choices)?
5. [ ] Did Scribe Ptolemos's personality & `PAPYRUS_AUCTION` rule feel distinct?
6. [ ] Were card effects, `MERCHANT` Gilded Leverage, and pre-commit combo previews clear and accurate?
7. [ ] Did you understand why an invalid move was rejected?
8. [ ] Did the duel pace (intro banner, raised hand, animations, turn rhythm) feel satisfying?
9. [ ] Did you feel your choices influenced winning or losing?
10. [ ] Would you willingly click to play another duel?

---

## 3. Session Feedback Sheet

| Field | Value |
| :--- | :--- |
| Tester / Date | |
| Branch / Build SHA | `feat/core-gameplay-phase-b` |
| Resolution | `1600×900` / `1366×768` |
| Class / Preset | |
| Encounter | `ANT_03_PTOLEMOS` (or other: ) |
| Outcome (Win / Loss) | |
| Approx. Duration | |
| Most Satisfying Moment | |
| Most Frustrating Moment | |
| Confusing Interactions | |
| Suggested Improvements | |

## 4. Recommended Playtest Evidence to Attach
- Screenshot or short clip of: (1) intro banner, (2) active hand-fan turn, (3) staging a 2-card non-`8`/`E` combo (e.g., two `10`s), (4) pre-commit preview tooltip, (5) end-of-duel victory/defeat overlay, (6) Deck Wizard Step 1 after clicking `Gold & Relic Tempo`.
