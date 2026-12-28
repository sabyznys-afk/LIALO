# LIALO — Phase B Human Playtest Guide & Checklist

**Status:** **Pending user testing** *(do NOT mark completed until a real player plays the build with mouse & keyboard)*

---

## 1. Branch & Reference Duel Configuration

- **Branch:** `fix/phase-b-stabilization` (off `feat/core-gameplay-phase-b` @ `e8f915bd37b2f2caca13cb7cb7b0917045bf6d41`)
- **Encounter:** `ANT_03_PTOLEMOS` — **Scribe Ptolemos** (`Ancient Egypt`, encounter index `2`, side contract)
- **Encounter Rule:** `PAPYRUS_AUCTION` *(Gula/Bells grant `+12 Fl` & `+20 Score`; voluntary deck draws cost `4 Fl` scroll tax)*
- **Opponent Personality:** `NEARSIGHTED_SCRIBE` (`unpredictable` AI strategy)
- **Recommended Difficulty:** `Strategist (Normal)` / `classic`
- **4-Class Check:** Enter and complete or test hands with **Mage**, **Knight**, **Thief** (new Shadow Cut: `+12 pts, -8 Rival, ×1.25` ambush on 2+ combo / `7` / Power), and **Merchant** (Gilded Leverage).
- **Recommended Presets:** **`Gold & Relic Tempo`** (`SPEC_MIDAS`, `SPEC_VAMPIRE`, `SPEC_CROWN`), **`Balanced Shield & Draw`**, or **`Combo Burst`**
- **Expected Pace:** ~5–8 minutes, ~8–12 turns

---

## 2. Launch Instructions (Isolated Test Profile — Existing Saves Protected)

### Option A — Standalone Windows Release Build (Recommended)
```powershell
$env:LIALO_TEST_PROFILE_DIR = "$env:TEMP\lialo_phase_b_playtest"
New-Item -ItemType Directory -Force $env:LIALO_TEST_PROFILE_DIR | Out-Null
& "D:\downpour-godot-wt-core-gameplay-phase-b\build\windows\phase_b_playtest\LIALO.exe" --rendering-driver opengl3
```
*(Verified build: `827.93 MB`, `EXPORT_EXIT=0`, 10s isolated OpenGL smoke launch passed cleanly.)*

### Option B — Godot 4.7.2 Editor / Console Launch
```powershell
$env:LIALO_TEST_PROFILE_DIR = "$env:TEMP\lialo_phase_b_playtest"
New-Item -ItemType Directory -Force $env:LIALO_TEST_PROFILE_DIR | Out-Null
& "C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path "D:\downpour-godot-wt-core-gameplay-phase-b" --rendering-driver opengl3
```

> Do NOT let anyone explain the rules to the tester beforehand. Record genuine confusion, friction, and highlights.

---

## 3. 10-Point Human Playtest Checklist

1. [ ] Did you understand the rules (`PAPYRUS_AUCTION`, suit/rank matching, HP vs Score) without external explanation?
2. [ ] Did you have meaningful decisions on most turns (play vs draw, single vs combo, save counter, change suit)?
3. [ ] Were combos (2–3 matching cards, incl. `7/9/10/D/H/K`) easy to discover and use?
4. [ ] Did the AI feel fair (same combo rules, legal moves, reasonable suit choices)?
5. [ ] Did the opponent (Scribe Ptolemos) feel distinctive?
6. [ ] Were card effects (`MAGE` 2/2, `THIEF` Shadow Cut, `MERCHANT` Gilded Leverage, Power Cards) clear?
7. [ ] Did invalid move feedback make sense?
8. [ ] Was the pacing (intro, raised hand, animations, turn rhythm) satisfying?
9. [ ] Did your choices influence the result?
10. [ ] Would you play another duel?

### Final Feedback Prompt

> **What is the single biggest thing that would make you want to play LIALO again?**
>
> *(Write answer here)*

---

## 4. Session Feedback Sheet

| Field | Value |
| :--- | :--- |
| Tester / Date | |
| Branch / Build | `fix/phase-b-stabilization` / `build/windows/phase_b_playtest/LIALO.exe` |
| Resolution | `1600×900` / `1366×768` |
| Class / Preset | |
| Encounter | `ANT_03_PTOLEMOS` (or other: ) |
| Seed (if applicable) | |
| Outcome (Win / Loss) | |
| Approx. Duration | |
| Most Satisfying Moment | |
| Most Frustrating Moment | |
| Confusing Interactions | |
| Suggested Improvements | |

## 5. Screenshot & Recording Locations

- Automated GPU baseline captures (`1600×900` & `1366×768`):
  `C:\Users\arnos\.gemini\antigravity\brain\02a6f496-4145-4718-8de1-d68db18d58fb\scratch\phase_b_stab_captures\`
- Save your human playtest screenshots/clips under a separate folder (do not overwrite the automated baseline captures), covering:
  1. Battle intro
  2. Starting hand
  3. Staging a 2-card combo + live preview pill (click-tested)
  4. AI response
  5. Victory / defeat screen
  6. Deck Wizard Step 1 (`Gold & Relic Tempo`)
