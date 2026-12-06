# LIALO — Aktivní To-Do List (`v0.4.3.1` Tutorial Recovery → `future-update` / `v0.5.0`)

Aktivní pracovní plán v repozitáři `d:\downpour-godot` (hlavní větev `main` = `v0.4.3` Player Experience build; kamarádovy nezačleněné MP/Steam novinky jsou bezpečně uloženy na větvi `future-update`).  
> **Zadání `v0.4.3.1` Tutorial Recovery:** [docs/MASTER_PLAN_V0431_TUTORIAL_RECOVERY.md](docs/MASTER_PLAN_V0431_TUTORIAL_RECOVERY.md)  
> **Kompletní `v0.4.3` report:** [LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md](LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md)  
> **Testovací návod pro nováčky:** [NEW_PLAYER_TESTING_GUIDE.md](NEW_PLAYER_TESTING_GUIDE.md)  
> **Audio & Art standardy:** [SOUNDTRACK_AUDIT.md](SOUNDTRACK_AUDIT.md) • [ART_DIRECTION_MASTER.md](ART_DIRECTION_MASTER.md)  
> **Archiv dokončených historických plánů:** [docs/archive/](docs/archive/)

---

## 🔥 Priorita #1 — `v0.4.3.1`: Tutorial Recovery & Complete Learning Experience Redesign

> **Cílová větev:** `fix/v0.4.3.1-tutorial-recovery` *(zachovat `v0.4.3` release & historické reporty)*  
> **Design princip:** **SHOW → LET THE PLAYER TRY → GIVE SHORT FEEDBACK → CONTINUE PLAYING** *(učení hraním místo textových oken)*

- [x] **1. Diagnostika & oprava blokátoru vstupu v tutoriálu *(P0)*:** Zreprodukovat a opravit příčinu, proč hráč v `v0.4.3` po vstupu do tutoriálu nemůže provádět herní akce (`scripts/tutorial/tutorial_director.gd`, `scripts/ui/tutorial_academy_modal.gd`, `scripts/battle_table_3d.gd`, `scripts/downpour_root.gd`, `scripts/ui/deck_builder_panel.gd`, modaly/input/turn state/move validation).
- [x] **2. Zrušení textových oken & zavedení nové filozofie:** Odstranit velká textová okna, opakované modaly a dlouhé odstavce; hráč musí téměř všechen čas aktivně hrát s krátkým kontextovým pokynem a okamžitou odezvou.
- [x] **3. Redesign všech 4 progresivních lekcí:**
  - *Lesson 1 – Learn to Play:* shoda barvy, shoda hodnoty, lízání při blokaci, dokončení ruky + zjednodušený HUD.
  - *Lesson 2 – Special Cards:* postupně při setkání představit Sedmu (+2), Divokou Dámu (změna barvy), rozdíl Knight vs. Merchant a Power Karty.
  - *Lesson 3 – Combos and Slams:* příprava karet (`staging`), více-karetní kombinace, Combo-Slam, skórování a zásah srdcí s krátkou jasnou zpětnou vazbou.
  - *Lesson 4 – Build Your First Deck:* přímo v reálném Deck Builderu (dostupné karty → inspekce → presety → přehled složení → úprava 1–2 karet → validita → reálný **Practice Duel** s právě sestaveným balíčkem).
- [x] **4. Minimální kontextové UI & adaptivní nápověda:** Kompaktní panel ve stylu LIALO (tmavý ořech, teplý pergamen, tlumená zlatá, `UiMotion`), zvýraznění jediné relevantní akce, adaptivní nápověda podle chyb (1. chyba nudge → 2. chyba jasnější zvýraznění → volitelná ukázka) + skip/replay pro pokročilé.
- [x] **5. Přirozené představení mechanik v kampani:** První Relikvie, Frakce, Kampaně Modifikátor, Side Contract, Boss i Combo vysvětlit kontextově při prvním reálném výskytu bez zbytečných modalů.
- [x] **6. Lokalizace, verifikace & live playtest:** Lokalizovat nový obsah do všech **10 jazyků** (`cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`), napsat `verify_v0431_tutorial_recovery.gd`, otestovat na čistém profilu v reálném Windows buildu.
- [x] **7. Finální výstupy `v0.4.3.1`:** Napsat `LIALO_TUTORIAL_RECOVERY_REPORT.md` a `LIALO_TUTORIAL_PLAYTEST_GUIDE.md` a po plném ověření všech lekcí exportovat nový Windows release.

<details>
<summary>📄 Celé zadání promptu LIALO v0.4.3.1 (verbatim)</summary>

```markdown
# LIALO v0.4.3.1 – TUTORIAL RECOVERY & COMPLETE LEARNING EXPERIENCE REDESIGN

## ROLE

You are a senior AAA gameplay designer, UX specialist, tutorial designer, Godot engineer, and professional game director.

You are working on LIALO, an existing Godot 4.7.2 game.

You have received direct feedback from an actual player who tested the latest v0.4.3 build.

The current tutorial is NOT acceptable.

There are two critical problems:

### PROBLEM 1: THE TUTORIAL DOES NOT LET THE PLAYER PLAY

The game asks the player to start or play the tutorial, but once entering it, the player cannot properly perform the expected gameplay actions.

The tutorial appears to be blocking or failing to enable the actual gameplay interaction.

This is a critical functional defect.

### PROBLEM 2: THE TUTORIAL HAS BECOME A COLLECTION OF TEXT WINDOWS

Instead of making the game easier to understand, the current tutorial introduces too many explanations, text panels, instructional windows, and information-heavy interactions.

The player does not feel like they are learning by playing.

The experience feels unnecessarily complicated.

This completely contradicts the original purpose of onboarding.

**Your mission is to investigate the broken interaction system and redesign the tutorial experience from the ground up.**

Do not just patch a few text windows.

Do not simply add more explanations.

Make the tutorial genuinely playable, intuitive, minimal, and enjoyable.

---

# 1. FIRST PRIORITY: REPRODUCE AND FIX THE GAMEPLAY BLOCKER

Before redesigning anything, diagnose why the tutorial does not allow the player to play.

Inspect:

- scripts/tutorial/tutorial_director.gd
- scripts/ui/tutorial_academy_modal.gd
- scripts/battle_table_3d.gd
- scripts/downpour_root.gd
- scripts/ui/deck_builder_panel.gd
- Existing tutorial state persistence.
- Scene transitions.
- Input handling.
- Any overlays that can intercept input.
- Tutorial-specific encounter configuration.

Investigate the complete path:

1. Player opens the main lobby.
2. Player selects Tutorial.
3. Tutorial Academy appears.
4. Player selects Lesson 1.
5. The tutorial encounter launches.
6. Player receives their hand.
7. Player attempts to play a card.
8. The game processes the action.
9. The lesson recognizes the action.
10. The next step becomes available.

Determine exactly where the interaction breaks.

Investigate potential causes such as:

- Input being disabled.
- Incorrect tutorial state.
- A modal remaining active.
- Input events being intercepted.
- Incorrect player turn state.
- Invalid lesson hand configuration.
- Move validation rejecting legitimate actions.
- Incorrect state synchronization.
- The lesson waiting for an event that never arrives.
- A tutorial overlay blocking the battle interface.
- Incorrect hand or card-selection state.

Do not assume which issue is responsible.

Reproduce it and identify its root cause.

### CRITICAL ACCEPTANCE CRITERIA

The player must be able to:

- Enter each tutorial lesson.
- See their actual playable hand.
- Select cards.
- Play valid cards.
- Use special actions when introduced.
- Draw cards when appropriate.
- Execute combos.
- See opponents respond.
- Complete the encounter.
- Exit or pause without breaking the game.

There must be no situation where the game asks the player to perform an action but prevents that action from happening.

Test every lesson from beginning to completion.

---

# 2. COMPLETELY CHANGE THE TUTORIAL PHILOSOPHY

The previous implementation over-explains the game.

We need the opposite.

### NEW DESIGN PRINCIPLE:

**SHOW → LET THE PLAYER TRY → GIVE SHORT FEEDBACK → CONTINUE PLAYING.**

The tutorial should be an actual game with small contextual teaching elements.

It should not feel like reading documentation.

### What the tutorial should NOT contain

Avoid:

- Large text-heavy instructional windows.
- Long paragraphs explaining rules.
- Repeated modal dialogs.
- Full-screen explanations during battles.
- Multiple popups competing for attention.
- Excessive congratulatory messages.
- Repeated explanations of already learned mechanics.
- Complicated tutorial navigation.

Do not turn every new mechanic into another dialog box.

### What it SHOULD contain

Use:

- One short contextual instruction.
- Highlighted cards.
- Animated arrows.
- A subtle glow around the relevant area.
- Small visual hints.
- Actual player-controlled actions.
- Short feedback after an action.
- Natural transitions into the next gameplay situation.

The player should spend almost all tutorial time actually playing.

---

# 3. REDESIGN THE FOUR LESSONS

Keep the existing four-lesson structure where useful, but make each lesson significantly simpler.

Each lesson should teach one major concept at a time.

## LESSON 1 – LEARN TO PLAY

Goal: Understand the basic Prší gameplay loop.

The player enters an actual simplified duel.

Teach through gameplay:

1. Match a suit.
2. Match a rank.
3. Draw a card when unable to play.
4. Understand how to finish a hand.

Presentation:

Show a short instruction near the relevant card.

Example:

"Match the suit or rank to play a card."

Highlight one valid example in the player's hand.

Then let the player act.

After playing the card, briefly show what happened.

Do not open a large explanation window.

Use a simplified HUD so the player sees only what is necessary.

## LESSON 2 – SPECIAL CARDS

Goal: Learn how special cards change the game.

Introduce:
- Seven and its draw penalty.
- Wild Queen and suit switching.
- Knight and Merchant card differences.
- Power Cards.

Do not introduce all four concepts simultaneously.

Present each mechanic when the player encounters it.

Example:

When the Seven becomes available:

"7: The next player draws two cards."

Highlight the Seven.

Let the player play it.

Show the actual opponent reaction.

Continue naturally.

Use the same principle for the other mechanics.

## LESSON 3 – COMBOS AND SLAMS

Goal: Learn how multiple cards can create stronger plays.

Introduce:
- Card staging.
- Multiple-card combinations.
- Combo-Slam.
- Scoring and damage.

Give the player a hand designed for an obvious combination.

Show a subtle hint:

"Try selecting two cards with the same rank."

Highlight the available combination.

Let the player discover and perform the action.

Show a satisfying animation and clear scoring feedback.

Explain the result in one short sentence.

## LESSON 4 – BUILD YOUR FIRST DECK

Goal: Build a functional beginner deck.

This lesson must happen primarily inside the real Deck Builder.

Do not explain the entire Deck Builder using a separate instructional modal.

Instead:

1. Highlight Available Cards.
2. Let the player inspect a card.
3. Highlight the Beginner Presets.
4. Let the player select a preset.
5. Explain the deck composition with a short visual summary.
6. Let the player modify one or two choices.
7. Show whether the deck is valid.
8. Let the player launch Practice Duel.
9. Actually use their constructed deck in the duel.

Make sure changes made in the Deck Builder are reflected in the real practice battle.

---

# 4. BUILD A MINIMAL CONTEXTUAL TUTORIAL INTERFACE

Create a clean teaching system.

I want the tutorial to feel integrated into the game, not like a separate application.

### Visual design

Use the established LIALO visual identity:

- Dark walnut.
- Warm parchment.
- Muted gold.
- Subtle woodcut ornaments.
- Existing typography.
- Consistent UiMotion transitions.

Create a small contextual instruction panel.

It should:

- Occupy minimal screen space.
- Never obscure important cards.
- Never overlap important HUD elements.
- Use a short title and one brief instruction.
- Disappear when no longer needed.
- Allow the player to request a hint.

A contextual instruction should normally contain no more than one or two short sentences.

The player should be able to read it almost instantly.

### Visual hints

Use:
- Card outlines.
- Gentle pulsing highlights.
- Directional arrows.
- Small action indicators.
- Subtle highlights on important buttons.

Avoid:
- Constant screen-wide glowing effects.
- Excessive animated arrows.
- Too many simultaneous highlights.

Only highlight the most relevant action.

### Teaching feedback

After a correct action, provide short feedback.

Example:

"Good! You matched the suit."

Then immediately continue gameplay.

Do not open a large congratulations panel.

---

# 5. MAKE THE TUTORIAL ADAPT TO THE PLAYER

The tutorial should distinguish between:

- A player who understands a mechanic immediately.
- A player who makes several mistakes.
- A player who wants additional help.
- A player who wants to learn faster.

Implement adaptive hints where practical.

For example:

First incorrect action:
- Small visual nudge.

Second incorrect action:
- Shorter and clearer explanation.
- Highlight the correct action.

Repeated confusion:
- Optional demonstration.

Do not punish mistakes.

Never permanently block a player because they did not perform the exact tutorial-scripted action.

Allow exploration when it is safe.

### Advanced players

Allow experienced players to:

- Skip individual lessons.
- Skip all tutorials.
- Enter the campaign directly.
- Replay lessons later.

Do not force returning players through onboarding again.

---

# 6. MAKE THE GAME INTRODUCE MECHANICS NATURALLY

Not every mechanic belongs in the initial tutorial.

Some features should be introduced when they first become relevant during the campaign.

Examples:

- First Relic: short visual explanation.
- First Faction interaction: brief reputation indicator.
- First Campaign Modifier: explain the specific rule.
- First Character Contract: explain the optional objective.
- First Boss: show its special behavior.
- First Combo opportunity: demonstrate additional tactical possibilities.

These should be contextual explanations attached to real gameplay.

Do not create a new modal for every mechanic.

Keep the HUD uncluttered.

---

# 7. REVIEW THE COMPLETE FIRST-TIME EXPERIENCE

After fixing the tutorial, start the game using a completely fresh disposable save profile.

Test the entire initial experience:

1. Launch the game.
2. Enter the tavern.
3. Find the tutorial.
4. Start Lesson 1.
5. Actually play Lesson 1.
6. Complete Lesson 2.
7. Complete Lesson 3.
8. Build a deck in Lesson 4.
9. Start Practice Duel.
10. Enter the first campaign encounter.

Check whether the player understands what is happening without external assistance.

Pay particular attention to the difference between:

- Understanding an instruction.
- Successfully performing an action.
- Understanding why the action was useful.

These are not the same thing.

---

# 8. TECHNICAL REQUIREMENTS

The existing core game must remain intact.

Preserve:
- All core Prší mechanics.
- Campaign progression.
- Alternate objectives.
- Existing multiplayer.
- Save compatibility.
- Deck Builder data.
- Audio architecture.
- Localization.
- Existing animation system.

Do not rewrite the entire battle engine to fix tutorial input.

Use the smallest clean architectural changes that solve the problem.

Maintain compatibility with existing tutorial mastery saves where possible.

Ensure that a partially completed lesson can be safely resumed or restarted.

All new tutorial content must be localized in the ten supported languages:

cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN.

---

# 9. TESTING REQUIREMENTS

This update cannot be verified solely by checking whether tutorial scripts compile.

Create a new test suite:

`verify_v0431_tutorial_recovery.gd`

Test:

- Tutorial Academy launch.
- Every lesson launch.
- Player input enabled during correct states.
- Card selection.
- Valid card play.
- Invalid action feedback.
- Correct lesson progression.
- Opponent response.
- Completion persistence.
- Pause and resume.
- Hint behavior.
- Skip behavior.
- Practice Duel.
- Deck Builder loadout synchronization.
- Clean save profile behavior.

### MANDATORY LIVE PLAYTEST

Launch the actual Windows build.

Use a fresh save profile.

Perform the complete tutorial using actual mouse or keyboard interactions if the development environment supports desktop control.

Do not substitute a scripted state transition for actual gameplay.

If actual interactive input is unavailable, state that explicitly and create a manual test route.

Capture useful screenshots, but remember that screenshots alone do not prove that the tutorial is playable.

---

# 10. FINAL DELIVERABLES

Create:

`LIALO_TUTORIAL_RECOVERY_REPORT.md`

Include:

1. Original problem.
2. Reproduced tutorial failure.
3. Root cause.
4. Exact technical fix.
5. New tutorial design.
6. Lesson-by-lesson changes.
7. Removed text-heavy interactions.
8. New contextual hints.
9. Input validation results.
10. Deck Builder integration.
11. Localization results.
12. Automated verification.
13. Actual interactive testing results.
14. Known remaining issues.

Also create:

`LIALO_TUTORIAL_PLAYTEST_GUIDE.md`

Include a simple test route for someone who has never played the game.

Do not overwrite historical reports.

Preserve v0.4.3.

Use a separate branch:

`fix/v0.4.3.1-tutorial-recovery`

Build a new Windows release only after verifying that all lessons are genuinely playable.

---

# FINAL DESIGN DIRECTIVE

I do not want a tutorial that tells players how to play through endless text windows.

I want a tutorial where players learn by playing.

The player should enter a battle, see a useful visual hint, perform an action, understand its result, and continue.

Keep explanations short.

Keep the screen clean.

Keep the player in control.

Never ask a player to perform an action that the game does not allow.

**The most important requirement is simple: the tutorial must actually work and must make the game easier to learn, not more complicated.**

Do not add more systems to hide the original problem.

Find the root cause, repair it, simplify the experience, and verify it through actual gameplay.
```

</details>

---

## ✅ Hotovo v `main` — `v0.4.3` Player Experience, Interactive Onboarding & Polish

- [x] **v0.4.0 Chronicles Expansion:** 25 lore fragmentů, 5 frakcí, 20 profilů postav, 10 vedlejších kontraktů (včetně Act VI bosse), 10 tavern eventů, MP módy (2v2, King of the Table, Co-op Raid), 28 achievementů, 10 jazyků.
- [x] **v0.4.1 Integrity Overhaul:** Opravy alternativních cílů, daní a úplatků, frakční perky, toasty, rozpis skóre, 3 konce Act VI, chování bossů, 3 fáze Raid bosse a optimalizace FPS.
- [x] **v0.4.2 World Identity:** 20 rozlišených zastávek kampaně, 17 pravidel střetnutí, 12 vedlejších kontraktů, 14 tavern eventů, paměť NPC, 8 bespoke 4vrstvých 2.5D portrétů, osvětlení/rekvizity ér a `ResourceStreamer`.
- [x] **v0.4.3 Interaktivní onboarding (`TutorialDirector` + `TutorialAcademyModal`):** 4 samostatné progresivní lekce (`TUT_1_FIRST_HAND`, `TUT_2_POWER_SPECIALS`, `TUT_3_COMBOS_SCORING`, `TUT_4_FIRST_DECK`) + cvičný souboj `PRACTICE_DUEL` s aktivní validací tahů, nápovědou, pauzou a progresivním odhalováním HUD.
- [x] **v0.4.3 Redesign Deck Builderu (`DeckBuilderPanel`):** Přehledné 3-sloupcové rozhraní (Dostupné karty + vyhledávání/filtry, Průvodce vybranou kartou bez žargonu, Aktuální balíček & Strategie bez falešného skóre síly), 3 začátečnické šablony a tlačítko **Vyzkoušet deck v cvičném duelu**.
- [x] **v0.4.3 Animace, Audio & Art čistka:** Jednotný `UiMotion` + přepínač **Reduced Motion**, audit 147 audio souborů + oprava `BUG-006` (obnovení hudby Ér 1–5) + odstranění slabých Nov-24 Suno stop, `ART_DIRECTION_MASTER.md` + vyčištění 7 prioritních vizuálních defektů, 3 087 klíčů v 10 jazycích (`verify_i18n.py` 0 chyb) a export `build/windows/v0.4.3/LIALO.exe`.

---

## 📦 Přesunuto do budoucího updatu — větev `future-update` / `v0.5.0`

Všechny kamarádovy dřívější změny z původního `origin/main` (`5c53667` / `ee40882`) zůstávají čistě uchované na samostatné větvi **`future-update`** pro další vývojovou vlnu, aby byl `main` čistě náš ověřený `v0.4.3` build:

- [ ] **Integrace větve `future-update` (`ee40882` / `5c53667`):** Sloučit a doladit MP Triple/Mega Draft (`MpDraftEngine`, `MpDraftModal`), 4 pasivní schopnosti postav, Ranked žebříček & sdílené Floriny, `MpSteamBridge` + ostré napojení GodotSteam GDExtension / Steam AppID.
- [ ] **Skutečný externí playtest (`NEW_PLAYER_TESTING_GUIDE.md`):** Projít hru s čistým profilem reálnými novými hráči (zapsat nálezy podle 10 otázek v průvodci).
- [ ] **v0.5.0 Plný grafický & hudební overhaul:** Repaint plovoucích fantasy karet v `menu_bg.png`, 4 nové dedikované hudební motivy (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`) a 4K vektorové UI ikony podle [ART_DIRECTION_MASTER.md](ART_DIRECTION_MASTER.md).

---

## 🚀 Archivní plán `v0.3.0 Closed Beta` (hotovo)

- [x] **GitHub Repository Refresh (Příprava):** Smazání zastaralých médií (`alpha_showcase/`, `LIALO_Alpha_Review_Pack.pdf`), archivace 11 historických dokumentů do `docs/archive/`, přidání čistých screenshotů do `docs/media/` a kompletní přepis `README.md`.
- [x] **Den 1 — Značka & Save Migrace:** Sjednocení `Fujara` → `Fujira Studios` (`project.godot`), `SaveStore.migrate_legacy_user_dir()`, `--dev` gating pro DEV tlačítka, oprava `Rádce Theodorit → Theodorik`, úklid `tools/`.
- [x] **Den 2 — Ekonomika & 20 Unikátních Bossů:** Single-Source-of-Truth čísla (`lialo_catalog.gd` → `scoring_engine.gd` + karty + Press Kit), oprava `SPEC_MIDAS`, `TRELIC_GOLD_SCALES`, `REL_ERA_LEDGER` a `CARD_CLASSES`, 5 nových boss modifikátorů + **250-run balance simulátor (`sim_balance_telemetry.gd`)**.
- [x] **Den 3 — Bitevní HUD, Onboarding & Ovládání:** 2-vrstvý HUD + mutex overlayů, čitelné siluety tříd karet, progresivní odhalování v 1. éře, mini-průvodce „Jak hrát Prší“, First-Launch Quick Setup, `InputMap` remapping UI + **Bez limitu tahu (`0 s`)**.
- [x] **Den 4 — `LialoI18n` & Font Fallbacks:** Centrální JSON i18n engine, 10-jazykový přepínač, SIL OFL serif font fallbacky pro azbuku & CJK a extrakce ~1 580+ stringů (`cs` + `en` 100 %).
- [x] **Den 5 — 8 dalších světových jazyků & Komiksy:** Překlady `zh_CN`, `es`, `de`, `fr`, `pt_BR`, `ru`, `ja`, `ko` (bez ukrajinštiny), overflow QA (`de`/`ru`/CJK) a vycentrování 1. panelu komiksů.
- [x] **Den 6 — LAN/VPN Multiplayer, 3D Mapy & Audio:** Poctivé označení **LAN / Soukromý stůl (s přáteli) + Trénink proti botům** bez `QUICK PLAY`/`Offline`, zabydlená 4P MP aréna, doladění Pirátského moře & 3D Světové mapy + 3 MP3 review vzorky.
- [x] **Den 7 — GPU FPS Benchmark, Press Kit v2 & Release `v0.3.0-beta`:** Reálný OpenGL 3.3 GPU benchmark (`1920×1080` Avg + 1%/5% Low FPS), opravený Press Kit (`parse_seals()`, sim data, audio), 18+ testů PASS, bezztrátový `LIALO.exe` (`~478 MB`) + tag `v0.3.0-beta`.

---

## 👤 Úkol pro Kámoše — Manuální QA všech 20 Power Karet & animací

> **Zadání:** Ručně si v souboji i přes Dev Tool `[F9]` (`--dev`) postupně spusť a ohodnoť **všech 20 Power Karet** (15 základních + 5 Mýtických Érových). Sleduj: (1) kvalitu a detail 3D objektu z blízka, (2) tempo & kameru bez záseků, (3) návrat kamery do ruky a souhru se skóre, (4) hlasitost a timing SFX/hudby, (5) jestli neproběhne žádný zbytečný blesk/duplicitní efekt. Ke každé napiš krátký verdikt (`OK` nebo co doladit):

- [ ] **1. `SPEC_VAMPIRE`** *(Upíří pijavice / Vampire Leech)* — temná krčma, 3D Krvavý kalich, sání bodů `-15 / +15`: `___`
- [ ] **2. `SPEC_STORM`** *(Úder blesku / Thunder Strike)* — 3D Bouřkové kopí, blesky a dopad na soupeře: `___`
- [ ] **3. `SPEC_MIRROR`** *(Zrcadlo ozvěn / Twin Mirror)* — barokní oválné zrcadlo (`SHADER_ANTIQUE_MIRROR`), střepy bez levné plochy: `___`
- [ ] **4. `SPEC_ALCHEMIST`** *(Alchymista / Gold Transmuter)* — alchymistický kelímek, smaragdový vír, transmutace: `___`
- [ ] **5. `SPEC_PHOENIX`** *(Fénix z popela / Ash Phoenix)* — 3D Fénix bez 2D křídel, plameny a závěrečný odlet: `___`
- [ ] **6. `SPEC_MIDAS`** *(Midasův dotek / Midas Touch)* — 3D zlatá rukavice + dočasné pozlacení soupeře: `___`
- [ ] **7. `SPEC_CHRONOS`** *(Přesýpací hodiny / Chronos Glass)* — 3D Astroláb, zastavení času, čistý návrat: `___`
- [ ] **8. `SPEC_ORACLE`** *(Oko věštce / Seer's Eye)* — 3D Věštecké oko, souhvězdí, světelný kužel: `___`
- [ ] **9. `SPEC_JESTER`** *(Krčmový šašek / Tavern Jester)* — rozdělená benátská maska s brokátovou čepicí, karty, chaos: `___`
- [ ] **10. `SPEC_HEX`** *(Kletba stínu / Shadow Hex)* — okovaný grimoár s řetězy, zámkem, lebkou a pergamenem: `___`
- [ ] **11. `SPEC_MAGNET`** *(Runový magnet / Rune Magnet)* — kardanový magnetovec s cívkami & elektrickými výboji: `___`
- [ ] **12. `SPEC_SHIELD`** *(Železná bašta / Iron Bastion)* — zakřivené gotické pavézy se nýty + stojící štít u hráče: `___`
- [ ] **13. `SPEC_GAMBLER`** *(Cinknuté kostky / Loaded Dice)* — 3D kostky + MultiMesh déšť kostek + zlatá kostka na stole: `___`
- [ ] **14. `SPEC_PLAGUE`** *(Mrazivá zhouba / Frost Blight)* — Hitsugaya ledová křídla, krystaly + námraza soupeře: `___`
- [ ] **15. `SPEC_CROWN`** *(Královský glejt / Royal Decree)* — 3D koruna, prapory, pečetní vosk a královský verdikt: `___`
- [ ] **16. `SPEC_ERA_RA`** *(Sluneční oko Ra / Solar Eye of Ra)* — Mýtická éra Antika, solární výboj & vyléčení `+1 HP`: `___`
- [ ] **17. `SPEC_ERA_AQUILA`** *(Zlatý orel legie / Legion's Golden Aquila)* — Mýtická éra Řím, legionářský štít + násobič: `___`
- [ ] **18. `SPEC_ERA_GOLEM`** *(Pražský Golem / Clay Golem of Prague)* — Mýtická éra Středověk, úder a omráčení soupeře: `___`
- [ ] **19. `SPEC_ERA_KRAKEN`** *(Hlubinný Kraken / Abyssal Kraken)* — Mýtická éra Piráti, bouřlivý vír `+4` lízání: `___`
- [ ] **20. `SPEC_ERA_TOMMY`** *(Převrat Syndikátu / Syndicate Overdrive)* — Mýtická éra Prohibice, salva + ohnivá baňka + tah navíc: `___`

---

## 🎨 Zbývající volitelná AI grafika (`image-generator`)
- [x] Hotovo všech 5 městských komiksů (`COMIC_CITY_ALEXANDRIA`, `COMIC_CITY_LONDINIUM`, `COMIC_CITY_VENICE`, `COMIC_CITY_HMS_PEARL`, `COMIC_CITY_ALCATRAZ`) + obě 4vrstvé 2.5D loutky (`objavy_norrington`, `prohibicia_warden`).

---

## 📱 Sociální sítě (TikTok & Instagram — Human-Edited Pipeline)
> **Master Strategie:** [docs/SOCIAL_MEDIA_CONTENT_PLAN.md](docs/SOCIAL_MEDIA_CONTENT_PLAN.md) | **Audio Prompty:** [docs/SFX_GENERATION_LIST.md](docs/SFX_GENERATION_LIST.md)

- [ ] **1. Odsouhlasení stylu Pilotní dávky #1:** Potvrdit jazyk videí (`EN` vs. `CZ + EN` verze), typ komentáře/titulků (SFX + rytmické titulky vs. hlas) a přesné koncové CTA (`Steam Wishlist` / `Discord` / název hry).
- [x] **2. Lokální Capture + FFmpeg Human-Edited Pipeline (`tools/capture_social_clips.gd`, `tools/build_social_videos.py`):** Vytvořena automatická záznamová cesta (`9:16` i `16:9`) + dávkový Python/FFmpeg export do MP4 (`libx264`) a GIF.
- [ ] **3. Pilotní dávka #1 (5× `9:16` Video + 2× `4:5` Karusel):** Vygenerovat finální `.mp4` a karuselové PNG balíky připravené pro ruční publikaci na TikTok a Instagram.
