# LIALO v0.4.3.1 — Tutorial Human Playtest Guide

Use this quick checklist when launching [build/windows/v0.4.3.1/LIALO.exe](file:///d:/downpour-godot/build/windows/v0.4.3.1/LIALO.exe) (or running from the Godot editor) on a clean profile to verify human feel, pacing, and responsiveness across all four lessons and the Practice Duel.

---

## Pre-Check
1. Launch `build/windows/v0.4.3.1/LIALO.exe` (or open **Tutorial Academy** from Main Menu).
2. Confirm **Tutorial Academy** displays Lessons 1–4 cleanly and closes smoothly with zero residual click blocking behind it.

---

## Lesson 1 — Learn to Play (`~1 min`)
1. Launch **1. Learn to Play**.
   - **Verify:** Camera rests in standard seated duel view (not trapped close-up on Theodoric's face) and your hand cards are raised at the bottom.
   - **Verify:** Top-center strip reads cleanly (`LESSON 1 • 1/4`) with `Hint`, `Pause`, and `Skip`.
2. **Test Mistake Recovery (Optional):** Click the Draw Deck or a non-target card three times.
   - Mistake 1 -> gentle nudge banner.
   - Mistake 2 -> contextual `Hint` toggles on automatically.
   - Mistake 3 -> `Show Me` button appears next to `Pause`/`Skip`.
3. **Complete All 4 Steps by Playing:**
   - **1/4 (Match Suit):** Click `♥ 10` (or press `[W]`). Watch it score + Theodoric respond.
   - **2/4 (Match Rank):** Click `♣ King` to switch active suit to `♣ Acorns`.
   - **3/4 (Draw When Blocked):** Click the glowing **Draw Deck** pill/pile (or press `[S]`) -> draws `♦ 10`.
   - **4/4 (Finish Hand):** Click `♦ 10` -> brief victory feedback -> returns `+25 Fl` to Academy.

---

## Lesson 2 — Special Cards (`~2 min`)
1. Launch **2. Special Cards** -> verify ♥ Heart HP bars appear for both you and Theodoric.
2. **Step 1/4 (Seven Attack):** Play `♥ 7` -> confirm Theodoric draws `+2` cards.
3. **Step 2/4 (Wild Queen):** Play `♥ H` -> Suit Modal opens cleanly -> click a suit (optional: try any non-Acorn suit first to see the gentle hint, then click `♣ Acorns` or explore again).
4. **Step 3/4 (Knight vs. Merchant):** Pick either **Knight `♣ 8`** (builds `1/3` Shield) or **Merchant `♣ 10`** (bonus Florins + points) -> confirm consequence feedback matches your exact pick.
5. **Step 4/4 (Power Card):** Click gold-framed **Seer's Oracle** and choose any suit -> `+25 Fl`.

---

## Lesson 3 — Combos & Slams (`~1 min`)
1. Launch **3. Combos and Slams** -> verify Combo multiplier HUD is visible top-left.
2. **Step 1/2 (Stage & Slam Eights):** Click both `8` cards (or right-click / `[E]`), then click the bottom **`8 × 2 = +16 [W]`** Slam bar (or press `[W]`).
3. **Step 2/2 (Ace Knockout):** Select both `E` Aces (`♥ E` + `♣ E`) and Slam -> Theodoric drops to `0 ♥ HP`, Lesson 3 finishes cleanly without opening Campaign Summary, awards `+25 Fl`.

---

## Lesson 4 — Build Your First Deck -> Practice Duel (`~2 min`)
1. Launch **4. Build Your First Deck**.
   - **Verify:** Dark walnut + muted gold banner (`LESSON 4 • 1/4`) matches Deck Builder styling.
2. **Complete the 4 Real Builder Steps:**
   - **1/4:** Click any card row in **Available Cards** -> inspect **Selected Card Guide** on the right.
   - **2/4:** Click any **Beginner Build** preset button above -> watch **Current Deck** & **Strategy** update immediately.
   - **3/4:** Click a card's Class button or toggle a **Power Card** in Step 3 (`3. Power Cards`) -> confirm `✓ Valid` remains green.
   - **4/4:** Click **`⚔ Test Deck in Practice Duel`**.
3. **Practice Duel Check:**
   - Confirm Theodoric is seated (NOT Pharaoh / Nile Flood modifier), target goal is `45 pts`, and your selected Power Card / Class edits are active in the duel.
4. **Skip & Pause Check:**
   - Start any incomplete lesson -> click **`Pause`** / **`Resume`** -> then click **`Skip`** and confirm **no `+25 Fl` reward** was granted.
