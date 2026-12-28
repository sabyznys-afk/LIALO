# LIALO — Closed Playtest Build 0.1: Six-Session Testing Guide

Thank you for playtesting **LIALO** (*Fujira Studios*)!  
This build transitions us from automated QA to real human player experience. Please play honestly — confusing moments and frustrations are the most valuable feedback you can give us.

---

## Quick Start

1. **Extract the entire ZIP** to a normal folder (e.g. `C:\Games\LIALO_Playtest_0.1`). Do **not** run inside the ZIP archive.
2. Choose your launcher:
   - **`Play_LIALO_Playtest_Mode.bat`** *(recommended for Sessions 1–6)* — enables **Playtest Mode ON**, unlocks all eras cleanly **without** dev banners or build watermarks so you can jump straight to `ANT_03_PTOLEMOS`, and stores saves, telemetry logs, and bug reports locally inside `playtest_data\playtest_sessions\`.
   - **`Play_LIALO_Session1_FTUE.bat`** *(optional pure first-time progression for Session 1)* — runs with `--no-dev-unlock` and isolated `playtest_data_ftue\` to test retail-like era unlocks from the start.
   - Zero automatic network uploads in all modes.
3. **Reference Duel (Sessions 1–5):**
   - Encounter: **`ANT_03_PTOLEMOS` — Scribe Ptolemos** (*Ancient Egypt*)
   - Rule: `PAPYRUS_AUCTION` (*Gula/Bells grant +12 Fl & +20 Score; voluntary deck draws cost 4 Fl*)
   - Difficulty: **Classic** (*Strategist / Normal*)
   - Expected duration: **~5–8 minutes** (~8–12 turns) per duel
4. **Feedback & Bug Reporting:**
   - **After each duel:** Click **`✦ Playtest Feedback`** on the Victory/Defeat screen (8 ratings `1–10` + optional text notes).
   - **During a duel:** Press **`[F9]`** (or click **`Report Issue [F9]`** in the bottom-right corner) to save a local snapshot + optional screenshot without losing your run.
5. **Privacy Reminder:**
   - Please do **NOT** enter your real name, email address, phone number, or other personal information in any free-text field. Free-text fields receive best-effort path/email/IPv4 redaction only and are stored locally on your PC.

---

## Six-Session Testing Plan

### Session 1 — First Impression *(No Rules Explained)*
- **Setup:** If you are playing with an observer, **do NOT explain the rules before starting.** Pick any class/preset or the default deck and enter your first duel.
- **Goal:** Discover how to win, how to play/match cards, what special cards do, and whether combos are discoverable naturally.

| Field | Your Notes |
| :--- | :--- |
| Time played (min) | |
| Encounter completion (`Win` / `Loss` / `Abandoned`) | |
| Difficulty perception (`1=Way too easy` … `10=Unfair`) | |
| Confusing mechanics | |
| Frustrating moments | |
| Enjoyable moments | |
| Bugs and unexpected behavior | |

---

### Session 2 — Mage (`MAGE`)
- **Suggested Preset:** `PRESET_COMBO_BURST` / `MISTBLADE_DUELIST` (or any Mage-focused deck)
- **Focus:** Pay attention to combo staging, Spell/Power Card synergy, and the Mage 2/2 burst identity.

| Field | Your Notes |
| :--- | :--- |
| Time played (min) | |
| Encounter completion (`Win` / `Loss` / `Abandoned`) | |
| Difficulty perception (`1=Way too easy` … `10=Unfair`) | |
| Confusing mechanics | |
| Frustrating moments | |
| Enjoyable moments | |
| Bugs and unexpected behavior | |

---

### Session 3 — Knight (`KNIGHT`)
- **Suggested Preset:** `PRESET_SHIELD_DRAW` / `GUILLOTINE_ACES` (or any Knight-focused deck)
- **Focus:** Pay attention to defense, Shield clarity, countering enemy pressure, and pacing vs Scribe Ptolemos.

| Field | Your Notes |
| :--- | :--- |
| Time played (min) | |
| Encounter completion (`Win` / `Loss` / `Abandoned`) | |
| Difficulty perception (`1=Way too easy` … `10=Unfair`) | |
| Confusing mechanics | |
| Frustrating moments | |
| Enjoyable moments | |
| Bugs and unexpected behavior | |

---

### Session 4 — Thief (`THIEF`)
- **Suggested Preset:** `CHAOS_JESTER` (Shadow Cut build) or any Thief-focused deck
- **Focus:** Pay attention to ambush/drain feedback, risk-reward turns, and whether Thief feels viable and distinct.

| Field | Your Notes |
| :--- | :--- |
| Time played (min) | |
| Encounter completion (`Win` / `Loss` / `Abandoned`) | |
| Difficulty perception (`1=Way too easy` … `10=Unfair`) | |
| Confusing mechanics | |
| Frustrating moments | |
| Enjoyable moments | |
| Bugs and unexpected behavior | |

---

### Session 5 — Merchant (`MERCHANT`)
- **Suggested Preset:** `PRESET_GOLD_RELIC` (Gilded Leverage) or any Merchant-focused deck
- **Focus:** Pay attention to Florins income/spending under `PAPYRUS_AUCTION`, economy scaling, and whether gold choices feel meaningful.

| Field | Your Notes |
| :--- | :--- |
| Time played (min) | |
| Encounter completion (`Win` / `Loss` / `Abandoned`) | |
| Difficulty perception (`1=Way too easy` … `10=Unfair`) | |
| Confusing mechanics | |
| Frustrating moments | |
| Enjoyable moments | |
| Bugs and unexpected behavior | |

---

### Session 6 — Free-Choice Replayability
- **Setup:** Choose **any class, preset, and encounter** you genuinely want to play again. No recommendations.
- **Focus:** Notice whether builds feel meaningfully different, whether the AI feels fair, and whether you want another duel.

| Field | Your Notes |
| :--- | :--- |
| Chosen class / preset / encounter | |
| Time played (min) | |
| Encounter completion (`Win` / `Loss` / `Abandoned`) | |
| Difficulty perception (`1=Way too easy` … `10=Unfair`) | |
| Confusing mechanics | |
| Frustrating moments | |
| Enjoyable moments | |
| Bugs and unexpected behavior | |

---

## Final Reflection

> **What is the single biggest thing that would make you want to play LIALO again?**
>
> *(Write your answer here or inside the in-game `✦ Playtest Feedback` modal.)*

---

## Returning Your Playtest Data

Because telemetry is strictly offline, nothing is uploaded automatically. When finished, share:
1. This completed `PLAYTEST_GUIDE_6_SESSIONS.md` file (remove any personal info first).
2. The contents of **`playtest_data\playtest_sessions\`** (contains `session_*.jsonl` and optional `bug_reports\`).

To inspect your own logs offline (if you have Python 3 installed in the repo):
```powershell
python tools\analyze_playtest_sessions.py --input "playtest_data\playtest_sessions" --out "playtest_report"
```
