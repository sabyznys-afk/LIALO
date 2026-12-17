# LIALO — External Tester Guide (Windows Demo v0.5.0-demo)

## 1. What is LIALO?
**LIALO** (*Fujira Studios*) is a strategic roguelike deckbuilder built around Central European **Prší** card play. Historical eras, characters, and story beats support tactical card duels, combo chains, special cards, and deck progression.

## 2. What is Included in This Demo
Three sequential campaigns (**23 total encounters**):
1. **Prehistoric Ukraine** (*3 encounters*) — available immediately.
2. **Ancient Egypt** (*10 encounters*) — unlocks after clearing Prehistory.
3. **Imperial Rome** (*10 encounters*) — unlocks after clearing Egypt.

Additional features:
- Global opening motion comic (`COMIC_GLOBAL_OPENING`) on first entry to campaign selection (skippable & replayable).
- Interactive in-game tutorial.
- Rewards, Florin currency, card collection, and Deck Builder.
- Automatic GPU-based graphics preset selection (`Low` / `Medium` / `High` / `Auto`) keeping 2D UI & card graphics razor-sharp.

## 3. How to Install & Launch
1. Extract `LIALO_Demo.zip` to a writable folder (e.g. `C:\Games\LIALO_Demo`).
2. Run `LIALO_Demo.exe`. No Godot installation or extra runtime is required.
3. *SmartScreen note:* This test binary is **unsigned**. If Windows displays *"Windows protected your PC"*, click **More info → Run anyway**.

## 4. Controls
- **Mouse:** Left click to select/play cards & navigate; Right click / `Esc` to cancel/go back.
- **Keyboard:** `A`/`D` or `←`/`→` browse cards • `Space`/`Enter` confirm/play • `W` play • `E` stage • `S`/`D` draw • `R` sort hand • `V` veto • `Tab` toggle view • `L` combat log • `I` inspect deck • `F1` help.

## 5. How to Play a Duel & Progress
- Match the active **suit** or **rank** using Central European Prší rules (*Červeň*, *Zeleň*, *Žalud*, *Guľa*).
- Chain matching cards for **Combo-Slam** bonuses.
- **Special Power Cards** add tactical effects — hover/inspect them on the table or in the Deck Builder.
- Win encounters to earn **Florins**, unlock new cards/relics, edit your deck, and advance sequentially: **Prehistory → Egypt → Rome**.
- **Save & Continue:** Progress saves automatically to `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\` with atomic backup recovery.

## 6. Known Limitations
- Only `COMIC_GLOBAL_OPENING` is finalized; other campaign comic scenes intentionally show white **`PLACEHOLDER`** screens with short English descriptions and do **not** autoplay.
- No voice acting (music, SFX, and ambient audio are included).
- Physical **GTX 1060 / 8 GB RAM** benchmarking has not yet been performed on dev hardware — please include your GPU/RAM and observed FPS in your feedback!
- Binary is unsigned (SmartScreen prompt possible).
- Multiplayer is preserved in code but **not** a focus of this singleplayer demo.

## 7. How to Report a Bug
Use [FEEDBACK_FORM.md](FEEDBACK_FORM.md) and include:
- Exact campaign & encounter name
- Steps to reproduce
- Screenshot or `F12` diagnostic bundle if available
