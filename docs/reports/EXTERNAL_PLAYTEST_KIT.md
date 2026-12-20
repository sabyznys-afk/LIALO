# LIALO — External Playtest Kit (5–10 Players)

**Status:** **PENDING HUMAN VALIDATION** — *No external testers have run this Phase 2 build yet.*  
**Target Build:** `dist/demo/LIALO_Demo.exe` (`dist/demo/LIALO_Demo.zip`)  
**Branch / Mode:** `feat/ch1-bw-motion-comics` — Normal demo progression (**do NOT pass `--dev-unlock-campaigns`** during first-time observation).  
**Optional Dev Analytics (Moderator Only):** Launch with `--gameplay-analytics` (or `$env:LIALO_GAMEPLAY_ANALYTICS="1"`) to capture local JSON/CSV turn metrics under `%APPDATA%\Godot\app_userdata\LIALO\analytics\`. Zero remote telemetry, zero PII.

---

## 1. Tester Cohort Target (5–10 Players)
- **2–3 Casual / Non-Deckbuilder Players** (tests onboarding clarity, comic comprehension, visual appeal)
- **2–3 Traditional *Prší* / Card-Game Players** (tests rules feel, Queen/Seven/Ace tension, AI fairness)
- **2–4 Roguelike / Deckbuilder Veterans** (*Slay the Spire*, *Balatro*, *Inscryption* — tests decision depth, combos, Shop/build loop, voluntary replay)

---

## 2. Moderator Protocol (Strict Non-Coaching)
1. Launch `LIALO_Demo.exe` fresh (isolated profile folder if testing multiple players on one PC).
2. Say **only**: *"Try playing the demo for about 20–30 minutes. Think out loud if you want, and let me know whenever you feel like stopping."*
3. **Do NOT** explain strategies, right-click combo pairing, power card synergies, or Shop buttons.
4. Record timestamps and direct quotes silently on the observation sheet below.
5. **The Central Enjoyability Check:** After the player finishes `PRV_03_ELDER_BOSS` (or after their first loss/win in Egypt), pause without nudging and say *"Feel free to stop here or keep playing."* Record whether they **voluntarily click another match**.

---

## 3. Session Observation Sheet

| Observation Check | Result / Notes | Timestamp |
|---|---|---|
| **First-Time Comic (`0–2m`):** Watched to panel 8 or held ESC to skip? Understood `Continue to Campaign`? | | |
| **Opening Campaign Map:** Time from lobby → launching `PRV_01_STEPPE_THRESHOLD`? Noticed `DECK` / `SHOP`? | | |
| **First Match (`PRV_01`):** Understood matching suit/rank immediately? Used `REDRAW [M]` when stuck? | | |
| **Combo Discovery (`PRV_02`):** Discovered multi-card combo pairing organically or missed it? | | |
| **Prehistoric Boss (`PRV_03`):** Noticed Elder Bone-Carver's shield / `P2_BONE_TALLY` rule? | | |
| **Opponent Personalities:** Did players comment on AI playing combos or switching Queen suits smartly? | | |
| **Mid-Campaign (Egypt / Rome):** Did `NILE_FLOOD_CYCLE`, `RANK_INVERSION_TIDE`, or `BOSPORUS_TOLL` change how they played? | | |
| **Deckbuilding / Shop:** Did they spend Florins in `SHOP` between matches? Which cards appealed? | | |
| **Frustration / Dead Air:** Any multi-turn draw streaks, unclear tooltips, slow turns, or confusion? | | |
| **Voluntary Replay Test:** Clicked another match unprompted after finishing a duel? (`YES` / `NO`) | | |

---

## 4. Post-Session Questionnaire (Consistent Across All Testers)

Ask **after** play ends (rate 1–10 where applicable):

1. **Fun / Replay Pull (1–10):** *"Right after your last match ended, how strongly did you want to play one more match?"*
2. **Agency vs. Luck (1–10):** *"When you won or lost, how much did it feel decided by your choices versus random draws?"*
3. **Favorite Card / Power Card:** *"Which card or special card felt best to play, and why?"*
4. **Least Fun / Confusing Card:** *"Was any card confusing, too weak, or felt useless?"*
5. **Most Memorable Opponent:** *"Which opponent do you remember best? Did they feel different from each other?"*
6. **Difficulty Feel:** *"Was the match pacing and difficulty too easy, just right, or too hard? Did the AI ever feel unfair or robotic?"*
7. **Biggest Frustration:** *"What single moment annoyed you the most or made you want to quit?"*
8. **Shop & Progression:** *"Did Florins and the Shop feel worth caring about, or did you ignore them?"*
9. **Technical / Visual Notes:** *"Any lag, stutter, visual flaw, unreadable text, or audio issue?"*
10. **Open Quote:** *"In one sentence, how would you describe LIALO to a friend?"*

---

## 5. Pass Criteria for External Validation
- **≥ 60%** of testers voluntarily start another match without prompting.
- **≥ 7 / 10** median agency score (choices matter more than raw luck).
- **0** softlocks, crashes, or progression blockers reported across all sessions.
- Clear qualitative signal identifying **2+ memorable opponents** and **1+ exciting combo/power-card moment** per session.
