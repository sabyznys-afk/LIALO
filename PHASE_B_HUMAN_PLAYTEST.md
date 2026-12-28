# LIALO — Human Playtest Guide, Telemetry & 6-Session Protocol

**Status:** **Pending user testing** *(do NOT mark any session completed until a real person plays the build with mouse & keyboard)*

---

## 1. Reference Encounter Configuration

- **Encounter:** `ANT_03_PTOLEMOS` — **Scribe Ptolemos** (`Ancient Egypt`, index `2`, side contract)
- **Encounter Rule:** `PAPYRUS_AUCTION` *(Gula/Bells grant `+12 Fl` & `+20 Score`; voluntary deck draws cost `4 Fl` scroll tax)*
- **Opponent Personality:** `NEARSIGHTED_SCRIBE` (`unpredictable` AI strategy)
- **Difficulty:** `Strategist (Normal)` / `classic`
- **Expected Duration:** ~5–8 minutes, ~8–12 turns

---

## 2. Verified Playtest Builds & Launch Instructions (Isolated Profile)

> Existing player saves are **never** touched when `LIALO_TEST_PROFILE_DIR` is set.

### A. Telemetry-Enabled Playtest Build (`feat/playtest-telemetry` — Recommended)
```powershell
$env:LIALO_TEST_PROFILE_DIR = "$env:TEMP\lialo_playtest_profile"
New-Item -ItemType Directory -Force $env:LIALO_TEST_PROFILE_DIR | Out-Null
& "D:\downpour-godot-wt-playtest-telemetry\build\windows\playtest_telemetry\LIALO.exe" --rendering-driver opengl3 --playtest-mode
```

### B. Godot 4.7.2 Editor / Console Launch (`feat/playtest-telemetry`)
```powershell
$env:LIALO_TEST_PROFILE_DIR = "$env:TEMP\lialo_playtest_profile"
New-Item -ItemType Directory -Force $env:LIALO_TEST_PROFILE_DIR | Out-Null
& "C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path "D:\downpour-godot-wt-playtest-telemetry" --rendering-driver opengl3 --playtest-mode
```

### C. Prior Pre-Telemetry Stabilization Export (Provenance)
- `D:\downpour-godot-wt-core-gameplay-phase-b\build\windows\phase_b_playtest\LIALO.exe` (`868,151,624` bytes / `827.93 MB`, built 2026-12-27 from `fix/phase-b-stabilization` prior to Playtest Mode telemetry; passed 10s isolated OpenGL smoke launch).

---

## 3. Tester Quick-Start Guide (Playtest Mode, Feedback & Local Bug Reports)

1. **Enable Playtest Mode** *(OFF by default in normal play)*:
   - Pass `--playtest-mode` on launch (already included in the PowerShell command above), **or**
   - Inside the game, open **Options → Playtest Mode: ON**, **or**
   - Set environment variable `LIALO_PLAYTEST_MODE=1`.
2. **Play a session:**
   - Select **Scribe Ptolemos** (`ANT_03_PTOLEMOS`, `Ancient Egypt`, Classic difficulty) or follow the 6-session table below.
   - Play normally; every discrete action flushes locally to JSONL with zero network traffic.
3. **Submit optional post-encounter feedback:**
   - On the Victory or Defeat screen, click **`✦ Playtest Feedback`**.
   - Fill out any of the 8 ratings (`1–10`) and 5 optional text prompts, then click **Submit Feedback** (or **Skip Feedback**).
   - **Privacy reminder:** Do **NOT** enter your name, email, or personal information. Free-text fields receive best-effort path/email/IPv4 redaction only and are stored locally on your PC (never uploaded).
4. **Report a bug or frustrating moment mid-duel:**
   - Press **`[F9]`** or click **`Report Issue [F9]`** (bottom-right) during any duel.
   - Briefly describe what happened (no personal info!), leave screenshot checked if helpful, and click **Save Local Report**. Your duel continues uninterrupted.
5. **Where your local telemetry files are stored (offline only, never auto-uploaded):**
   - **With isolated profile (`LIALO_TEST_PROFILE_DIR` set above):**
     - Session logs: `%TEMP%\lialo_playtest_profile\playtest_sessions\session_*.jsonl`
     - Bug reports & screenshots: `%TEMP%\lialo_playtest_profile\playtest_sessions\bug_reports\bug_*.json`
   - **Default Godot user directory (without `LIALO_TEST_PROFILE_DIR`):**
     - Session logs: `%APPDATA%\Godot\app_userdata\LIALO\playtest_sessions\session_*.jsonl`
     - Bug reports & screenshots: `%APPDATA%\Godot\app_userdata\LIALO\playtest_sessions\bug_reports\bug_*.json`
   - *(Note: only unanimous `source == "human"` sessions are included in human analysis; `unknown`, `conflict`, `simulation`, and `test` files are isolated automatically.)*

---

## 4. Offline Playtest Analysis Command

```powershell
python "D:\downpour-godot-wt-playtest-telemetry\tools\analyze_playtest_sessions.py" `
  --input "$env:TEMP\lialo_playtest_profile\playtest_sessions" `
  --out "$env:TEMP\lialo_playtest_report"
```

Outputs generated locally (zero internet required; strictly separates `source == "human"` from synthetic/test logs):
- `playtest_summary.json`
- `playtest_events.csv`
- `playtest_sessions.csv`
- `PLAYTEST_ANALYSIS_REPORT.md`
- `playtest_dashboard.html`

---

## 5. Structured 6-Session Human Playtest Protocol (All Pending)

| Session | Focus | Class / Preset | Rules Given? | Status |
| :---: | :--- | :--- | :---: | :---: |
| **1** | **First Impression** | Unfamiliar player picks freely | **NO — do not explain rules** | Pending user testing |
| **2** | **Class Comparison** | `MAGE` (`PRESET_COMBO_BURST` / `MISTBLADE_DUELIST`) | Standard | Pending user testing |
| **3** | **Class Comparison** | `KNIGHT` (`PRESET_SHIELD_DRAW` / `GUILLOTINE_ACES`) | Standard | Pending user testing |
| **4** | **Class Comparison** | `THIEF` (`CHAOS_JESTER` Shadow Cut build) | Standard | Pending user testing |
| **5** | **Class Comparison** | `MERCHANT` (`PRESET_GOLD_RELIC` Gilded Leverage) | Standard | Pending user testing |
| **6** | **Replayability** | Player chooses class & preset freely | No recommendation | Pending user testing |

### Session 1 Observation Notes (First Impression)
- [ ] Did the player understand the objective without help?
- [ ] Did the player immediately know how to play a card?
- [ ] Were card effects understandable?
- [ ] Did the player discover combos naturally?

### Session 6 Observation Notes (Replayability)
- [ ] Did the player want to replay?
- [ ] Did they experiment with another strategy?
- [ ] Did they understand differences between builds?

---

## 6. 10-Point Post-Duel Checklist & Feedback Prompt

1. [ ] Did you understand the rules (`PAPYRUS_AUCTION`, suit/rank matching, HP vs Score)?
2. [ ] Did you have meaningful decisions on most turns?
3. [ ] Were combos (2–3 matching cards, incl. `7/9/10/D/H/K`) easy to discover and use?
4. [ ] Did the AI feel fair (same combo rules, legal moves, suit choices)?
5. [ ] Did Scribe Ptolemos feel distinctive?
6. [ ] Were card effects (`MAGE` 2/2, `THIEF` Shadow Cut, `MERCHANT` Gilded Leverage, Power Cards) clear?
7. [ ] Did invalid move feedback make sense?
8. [ ] Was the pacing satisfying?
9. [ ] Did your choices influence the result?
10. [ ] Would you play another duel?

> **What is the single biggest thing that would make you want to play LIALO again?**
>
> *(Recorded locally in the optional `✦ Playtest Feedback` modal or below.)*

| Field | Value |
| :--- | :--- |
| Tester / Date | |
| Branch / Build | `feat/playtest-telemetry` / `build/windows/playtest_telemetry/LIALO.exe` |
| Anonymous Session ID | |
| Resolution | `1600×900` / `1366×768` |
| Class / Preset | |
| Encounter | `ANT_03_PTOLEMOS` |
| Outcome (Win / Loss) | |
| Approx. Duration | |
| Most Satisfying Moment | |
| Most Frustrating Moment | |
| Confusing Interactions | |
| Suggested Improvements | |
