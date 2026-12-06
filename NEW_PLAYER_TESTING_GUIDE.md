# LIALO v0.4.3 — New Player Playtesting Guide & Feedback Sheet

This guide is designed for an **external human playtester who has never played LIALO before**. Please run through the 20-minute route using a **clean disposable save profile** and fill out the observation & friction sheet honestly.

---

## 1. Safe Disposable Profile Setup (Recommended)
Do **not** test with a completed veteran campaign save — first-time prompts (`TutorialAcademyModal`, progressive HUD disclosure, 0/4 Lesson mastery, and starter Power Cards) only fire on a fresh profile.

### Option A — Launch via Isolated Environment Variable (Zero Risk to Existing Saves)
Open PowerShell and run:
```powershell
$env:LIALO_TEST_PROFILE_DIR = "$env:TEMP\lialo_playtest_profile"
Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $env:LIALO_TEST_PROFILE_DIR
New-Item -ItemType Directory -Force -Path $env:LIALO_TEST_PROFILE_DIR | Out-Null
& "d:\downpour-godot\build\windows\v0.4.3\LIALO.exe"
```
When done, close the game and delete `$env:TEMP\lialo_playtest_profile`. Any existing save in `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\` will remain untouched.

---

## 2. Guided 20-Minute First-Time Playtest Route

1. **First Impression & Main Lobby (~2 min)**
   - Watch the opening logo and enter the tavern. Switch language if desired in Settings.
   - Click **`TUTORIAL`** (or **`CAMPAIGN`** for the first-time Academy prompt).
   - *Observe:* Is it immediately clear what the 4 lessons teach and how to start or skip?
2. **Lesson 1 — The First Hand (~3 min)**
   - Play through all 4 guided steps (Suit Match -> Rank Match -> Draw Card -> Finish Hand).
   - *Try making 1 intentional mistake* (e.g., clicking Draw when holding ♥ 10, or clicking the wrong card): verify whether the nudge clearly explains *why* that move wasn't what the lesson needed and whether `Show Hint`, `Pause`, and `Skip Lesson` behave intuitively.
3. **Lesson 2 — Power Cards & Specials (~3 min)**
   - Execute a Seven `+2`, cast a Wild Queen suit change, pick between `♣ 8` and `♣ 10`, and unleash `Seer's Oracle`.
   - *Observe:* Did the summary clearly explain how Knight `♣ 8` differed from Merchant `♣ 10`?
4. **Lesson 3 — Combos, Slams & Scoring (~3 min)**
   - Practice staging two Eights (right-click or `[E]`) into a Combo-Slam, then finish Theodoric with paired Aces.
   - *Observe:* Was right-click / `[E]` multi-card staging easy to discover?
5. **Lesson 4 & Deck Builder Redesign (~5 min)**
   - Follow Lesson 4 inside the **Deck Builder**: browse **Available Cards**, click cards to read the **Selected Card Guide** on the right, try one **Beginner Preset**, check **Current Deck** validity & Strategy summary, then click **`⚔ Test Deck in Practice Duel`**.
   - Play one short round against Theodoric to confirm your edits actually carried into battle.
6. **Real Campaign Opening — Era 1 (`Ancient Egypt`) Stage 0–1 (~4 min)**
   - Enter Campaign → Egypt map → click Stage 0 (**Abu Simbel**).
   - *Observe:* Audio transition (`bgm_era1_egypt`), legibility of combat pace, stop objective clarity, and post-match collapsible breakdown.

---

## 3. Core Usability Verification Checklist

| # | Question for the New Player | Yes / Partial / No | Notes / Exact Screen Where Confusion Happened |
| :-: | :--- | :--- | :--- |
| 1 | Could you immediately tell how you win a duel (Chalice target vs Heart Knockout)? | | |
| 2 | Did Lesson 1 feel interactive rather than like reading a wall of text? | | |
| 3 | After Lesson 2, do you understand `7` (+2), `Queen` (Suit Swap), and Power Cards? | | |
| 4 | Did you figure out how to stage multiple matching cards (`RMB` / `[E]`) in Lesson 3 without guessing? | | |
| 5 | Inside Deck Builder, can you tell which cards are unlocked vs locked and in your deck? | | |
| 6 | Does the Selected Card Guide + Deck Strategy panel explain *why* cards belong together? | | |
| 7 | Were opponent turn speed and animations comfortable (and smooth if toggling `Reduced Motion`)? | | |
| 8 | Did campaign stops & rewards on the Egypt Regional Map make sense? | | |
| 9 | Did music, card sound effects, and tavern ambience fit each scene comfortably? | | |
| 10 | Would you feel confident continuing the campaign without consulting external guides? | | |

---

## 4. Playtester Rating Rubric (1 = Confusing / Frustrating, 5 = Clear / Enjoyable)

| Area | Score (1–5) | Top Positive Highlight | Top Single Improvement Needed |
| :--- | :---: | :--- | :--- |
| **Tutorial Clarity & Interactivity** | `/ 5` | | |
| **Combat Pace & HUD Legibility** | `/ 5` | | |
| **Deck Builder Comprehensibility** | `/ 5` | | |
| **Animations & Tactile Feel** | `/ 5` | | |
| **Soundtrack & Audio Balance** | `/ 5` | | |
| **Visual Art Consistency** | `/ 5` | | |

---

## 5. Confusion & Bug Report Template
Copy one block per issue noticed:

```text
- Tester Name / Date / Language Played:
- Resolution & GPU (e.g., 1920x1080 / Laptop):
- Screen / Lesson / Campaign Stop:
- Severity (Blocker / Confusing / Visual-Audio Defect / Typo):
- What I tried to do:
- What actually happened / what felt unclear:
- Expected behavior:
```
