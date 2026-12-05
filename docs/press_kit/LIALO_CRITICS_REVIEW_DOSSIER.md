# LIALO — Critics & Press Review Dossier (Closed Beta v0.3.0)

> **Fujira Studios** • Historical *Prší* Roguelike Deckbuilder & 3D Tavern Strategy  
> **Build:** `Closed Beta v0.3.0` (`2026-12-06`) • **Engine:** Godot 4.7.2 (OpenGL 3.3 Compatibility) • **Platform:** Windows 64-bit

---

## 1. Press Fact Sheet & Elevator Pitch

**One-Line Hook:** *LIALO* fuses the beloved Central European tavern card game ***Prší*** with roguelike combo-slam scoring, a tactile 3D tavern table with interactive relics and sword wagers, 4 card classes, 20 unique opponents across 5 historical eras, 10 world languages, and 27 layered woodcut motion-comics.

| Field | Details |
| :--- | :--- |
| **Title** | LIALO |
| **Developer** | Fujira Studios *(auto-migrates legacy `Fujara` user saves safely on startup)* |
| **Current Version** | `Closed Beta v0.3.0` (`2026-12-06`, Save Schema v`2`) |
| **Genre** | Roguelike Deckbuilder / Tactical Card Battler / 3D Tavern Strategy |
| **Engine & Renderer** | Godot `4.7.2` (GL Compatibility / OpenGL 3.3, `51` custom shaders) |
| **Platform & Distribution** | Windows 64-bit (`LIALO.exe` **504.5 MB** lossless embedded PCK / Playable ZIP **432.9 MB**) |
| **Players & Modes** | 1P Narrative Campaign (5 Eras / 20 Unique Duels + Ascension 1–10), Ouroboros Endless Mode, Interactive Tutorial, Quick Game, Card Collection, Honest 2–4P **LAN / Private Table (VPN)** + **Practice vs. 3 AI Bots** |
| **Languages (10 Locales)** | Czech (`cs`, default), English (`en`), Simplified Chinese (`zh_CN`), Spanish (`es`), German (`de`), French (`fr`), Brazilian Portuguese (`pt_BR`), Russian (`ru`), Japanese (`ja`), Korean (`ko`) — `2,103` keys × 10 locales (`21,030` strings) hot-switchable live |
| **Input & Accessibility** | Mouse + Remappable Keyboard (`InputMap` `lialo_*` UI remapper), Gamepad, Turn Timer presets incl. `0 s (No Limit)`, Large Text HUD, Colorblind Suit Symbols, 3-Tier Battle Speed (`1× / 1.5× / 2×`), `[F1]` *How to Play Prší* Guide |
| **Code & Asset Scope** | `57` GDScript files (`73,081` lines), `51` shaders, 27 comics (80 panels), 21 multi-layer 2.5D characters, `144` GLB 3D assets, `147` audio assets (+ 4 Press Kit MP3 samples) |

## 2. What Makes *LIALO* Distinct (Key Highlights for Reviews)

1. **Prší Reinvented as a Deterministic Combo Engine:** Single Source of Truth values in `lialo_catalog.gd` and `scoring_engine.gd` power same-rank Combo Slams multiplied by 4 Card Classes, 13 Passive Relics, 10 3D Table Relics, and 20 distinct Stage Modifiers.
2. **Two-Perspective 3D Tabletop Interaction & Clean 2-Layer HUD:** Compact battle HUD (`<= 14%` viewport footprint, mutually exclusive `[L]` Log / `[I]` Piles / `[F1]` Guide drawers) paired with `[SPACE]` / `[TAB]` camera toggle for 3D Sword Wagers, `IGNIS` Hellfire Phials, and oak-table relics.
3. **Genuine 10-Language Localization & Typography:** Full `LialoI18n` engine with CLDR plural rules and SIL OFL Noto Serif CJK/Cyrillic/Symbols2 font fallbacks — switching seamlessly live across 10 languages with zero missing glyphs.
4. **Theatrical Multi-Act Power Card Cinematics:** Every active **Power Card (`SPEC_*`)** triggers an out-zoomed multi-camera Blender 3D VFX showcase with impact frames and dynamic smooth BGM ducking (`duck_bgm`).
5. **Honest LAN/VPN + AI Bot Tavern Multiplayer:** No fake public queue or misleading `QUICK PLAY` buttons — hosts open a warm candlelit 4-seat ENet table on LAN/ZeroTier/Radmin (`port 24780`) or spin up a full **Practice vs. 3 AI Bots** match immediately.

## 3. Story & World Synopsis

### Premise (Spoiler-Free)

Drawn into the timeless timber halls of the **Ouroboros Tavern**, you play a wanderer bound by an ancient debt. At your elbow sits **Magister Theodoric** — scarred, sardonic scribe and tutor — guiding your hand through the **Chronicle Atlas**. Across **5 historical eras** spanning Ancient Egypt, Imperial Rome, Medieval Bohemia, the Caribbean Golden Age of Piracy, and 1920s Prohibition America, you duel twenty historical figures, scholars, marshals, corsairs, and syndicates to reclaim **The Five Seals** woven into `27` hand-drawn woodcut motion-comics (`80` illustrated panels).

### The Five Seals & Endings *(Spoiler Notice)*

<details>
<summary><strong>Click to expand Five Seals keepers & 3 Story Endings (spoilers for late-game acts)</strong></summary>


| # | Seal (EN / CZ) | Era | Seal Keeper |
| :-: | :--- | :--- | :--- |
| 1 | **First Seal — The Sun Scarab (♦)** / *1. Pečeť — Sluneční Skarabeus (♦)* | `antika` | Pharaoh Ramesses II |
| 2 | **Second Seal — The Iron Laurel (♣)** / *2. Pečeť — Železný Vavřín (♣)* | `rim` | Gaius Julius Caesar |
| 3 | **Third Seal — The Prague Crown (♥)** / *3. Pečeť — Pražská Koruna (♥)* | `stredovek` | King Charles IV |
| 4 | **Fourth Seal — The Tempest Compass (♠)** / *4. Pečeť — Kompas Bouří (♠)* | `objavy` | Pirate Queen Anne Bonny |
| 5 | **Fifth Seal — The Ouroboros Ledger** / *5. Pečeť — Kniha Úroboru* | `prohibicia` | Alfonso Capone |

**Three Chronicle Endings tracked in the Codex:**
- **True Ending — Lantern's Dawn (`ending_dawn`):** *Burn the Ledger — Free Magister Theodoric.*
- **Dark Ending — Eternal Keeper (`ending_throne`):** *Claim the Five Seals — Become Keeper of the Ouroboros Tavern.*
- **Tragic Ending — Ash Ferryman (`ending_death`):** *Unlocked upon falling during the final Prohibition Syndicate gauntlet.*

</details>

## 4. Core Gameplay Loop & Combat Mechanics

- **Duel Objective:** Reach the encounter's **Target Score** (or reduce Rival HP to `0`) while managing draw penalties (`+2` Sevens stack / Ace skips / Queen wild Suit shifts) and defending against enemy **Boss Phase-2 Escalations** and **Intents**.
- **Two-Stage Turns & Opening Veto:** Inspect/fire 3D tabletop items first (`ITEM_REVIEW`, auto-skipped when empty) before committing cards (`CARD_PLAY`). Press **`[V]`** before turn 1 to veto your opening hand or stake your Sword for Florin swings.
- **Deck Forge (`5 Steps`) & Peddler's Wagon:** Customize starting Suit Archetype, up to **3 active Power Cards**, **4-card Grand Seal (`Bankai`) combo**, **up to 2 Passive Relics**, and spend balanced Florins in **Peddler's Wagon** on **10 3D Table Relics**, **5 Swords**, **7 Alchemy Sculpting Elixirs**, or card class upgrades.
- **Post-Victory Roguelite Loops:** Earn **3-Star City Bounties**, draft **1-of-3 Loot**, visit **Mid-Era Field Camps**, and unlock **Ouroboros Endless Mode (Epoch 6+)** and **Ascension Tiers `1–10`**.

### Card Classes (`CARD_CLASSES`)

| Class | Name (EN / CZ) | Shop Cost | Florins / Play | Effect Summary |
| :--- | :--- | ---: | ---: | :--- |
| `NORMAL` | **Ironborne** / *Obyčejná* | 0g | +2g | Classic tavern card. Steady points and +2 bonus Florins on every play! |
| `MAGE` | **Runecaster** / *Mág* | 26g | +2g | Charges in hand (+1/round to 2/2). At 2/2: +20 pts, ×2.0 Mult, -12 Rival & +1 Card! (+5 pts uncharged). |
| `KNIGHT` | **Mistblade** / *Rytíř* | 24g | +2g | Stealth strike (+10 pts, ×1.5) & +1/3 Aegis Shield! 3 Knights (3/3) forge +1 Full Shield (blocks 1 HP DMG). |
| `MERCHANT` | **Guildsman** / *Kupec* | 26g | +10g | Skips card power, but grants +8 pts & +10 Florins on play! Easy target for Thieves. |
| `THIEF` | **Cutpurse** / *Zloděj* | 28g | +4g | Shadow Cut (+10 pts). Guess 2+ matching non-Mages in Rival's hand: steal 1 card & Rival draws +2! |

## 5. Complete Closed Beta v0.3.0 Content Compendium

### 5.1 Historical Campaign: 5 Eras × 4 Cities (20 Opponents & Distinct Modifiers)

#### 1. Ancient Egypt & Greece (*Starověký Egypt a Řecko*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Abu Simbel (*Abú Simbel*)** | Khaemwaset, Sun-Gate Warden | ×0.78 | +18g | Standard Skirmish |
| 2/4 | **Luxor** | Amenhotep, High Scribe of Karnak | ×0.94 | +22g | `SCROLL_TAX` — Deck draws cost 2 pts; same suit grants Flow bonus! |
| 3/4 | **Alexandria (*Alexandrie*)** | Hypatia, Oracle of the Lighthouse | ×1.12 | +28g | `PHAROS_BEACON` — Even turns: Hearts/Bells +12 pts; off-suit solo plays grant Rival +4! |
| 4/4 | **Giza (*Gíza*)** | Pharaoh Ramesses II (BOSS) | ×1.35 | +40g | `PHARAOH_SEAL` — Solo plays <20 pts pay -2 tax; Power Cards & Combos gain +15! |

#### 2. Imperial Rome (*Římské impérium*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Constantinople (*Konstantinopol*)** | Flavius, Bosporus Prefect | ×0.78 | +22g | Standard Skirmish |
| 2/4 | **Carthago (*Kartágo*)** | Crixus, Arena Champion | ×0.94 | +28g | `IRON_WALL` — Rival opens with +15 Score skirmish lead. |
| 3/4 | **Londinium** | Centurion Cassius, Thames Wall | ×1.12 | +34g | `TESTUDO_PHALANX` — Shield Wall: solo plays -20%; 3+ Combos or Knights strike +25! |
| 4/4 | **Roma (*Řím*)** | Gaius Julius Caesar (BOSS) | ×1.35 | +48g | `CAESAR_TRIBUTE` — Solo plays grant Rival +4 pts; Combos strike +25! |

#### 3. Medieval Bohemia & Europe (*Středověké Čechy a Evropa*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Paris (*Paříž*)** | Chevalier d'Orléans, Duelist | ×0.78 | +26g | Standard Skirmish |
| 2/4 | **Venice (*Benátky*)** | Enrico, Masked Merchant of Venice | ×0.94 | +32g | `IRON_JOUST` — Sevens, Combos & Power Cards get +20 Bonus (-1 solo). |
| 3/4 | **Vienna (*Vídeň*)** | Sir Henry of Lipá, Imperial Marshal | ×1.12 | +40g | `GUILD_CHARTER` — Class cards or Combos +14 pts & +4g; repeating same suit solo costs -6! |
| 4/4 | **Prague (*Praha*)** | King Charles IV (BOSS) | ×1.35 | +56g | `CROWN_DECREE` — Rival Court cards gain +4 pts unless blocked by Shields! |

#### 4. Age of Piracy & Caribbean (*Věk pirátů — Karibské moře*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Queen Anne's Revenge (*Pomsta královny Anny*)** | Calico Jack, Quartermaster | ×0.78 | +30g | Standard Skirmish |
| 2/4 | **Whydah Gally** | Captain Black Sam, Gale Navigator | ×0.94 | +38g | `SHIFTING_WINDS` — Winds rotate the Active Suit every 3 turns! |
| 3/4 | **HMS Pearl** | Commodore Norrington, Royal Navy | ×1.12 | +46g | `BROADSIDE_SALVO` — Sevens & Power Cards fire +16/-8 broadside; lone 8/9 cards take -4! |
| 4/4 | **Port Royal** | Pirate Queen Anne Bonny (BOSS) | ×1.35 | +64g | `PLUNDER` — Rival Aces or 7s raid 4 pts unless blocked by Shields! |

#### 5. 1920s Prohibition America (*Amerika v době prohibice*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Brooklyn** | Frank Nitti, Five Points Enforcer | ×0.78 | +34g | Standard Skirmish |
| 2/4 | **Chicago** | Jake Guzik, Outfit Accountant | ×0.94 | +42g | `SYNDICATE_CUT` — Solo plays pay 5% fee; 2×+ Combos earn +30 bonus! |
| 3/4 | **Alcatraz** | Warden Johnston, The Rock | ×1.12 | +52g | `CELLBLOCK_LOCKDOWN` — Solo non-Power plays lose -5 pts; 3+ Combos or Wilds break out ×1.35! |
| 4/4 | **Palm Island** | Alfonso Capone (FINAL BOSS) | ×1.35 | +75g | `DON_RACKETEER` — Starts at +20 pts & +3 Seven Threat! |

### 5.2 Active Power Cards (20 Cards: 15 Core + 5 Mythic Era)

| ID | Name (EN / CZ) | Class | Effect Description |
| :--- | :--- | :--- | :--- |
| `SPEC_VAMPIRE` | **Vampire Leech** / *Upíří pijavice* | `THIEF` | Steals 15 pts from Rival (×1.5 Mult if Hearts active). |
| `SPEC_STORM` | **Thunder Strike** / *Úder blesku* | `MAGE` | Rival draws +3 cards & next Combo gains ×1.5 Surge! |
| `SPEC_MIRROR` | **Twin Mirror** / *Zrcadlo ozvěn* | `MAGE` | WILD: Copies the last played card and triggers its power again! |
| `SPEC_ALCHEMIST` | **Gold Transmuter** / *Alchymista* | `MERCHANT` | Turns 1 Normal card in hand into Mage/Knight/Thief & adds +1 Fire Phial! |
| `SPEC_ORACLE` | **Seer's Eye** / *Oko věštce* | `MAGE` | Flips Rival's cards face-up for 2 turns & draws +1 card. |
| `SPEC_PHOENIX` | **Ash Phoenix** / *Fénix z popela* | `MAGE` | Cancels pending Draw curses, adds +30 pts & returns to Deck! |
| `SPEC_MIDAS` | **Midas Touch** / *Midasův dotek* | `MERCHANT` | Grants +20 bonus pts & +10 Florins! |
| `SPEC_CHRONOS` | **Chronos Glass** / *Presýpací hodiny* | `MAGE` | WILD: Freezes time — you take another turn immediately! |
| `SPEC_JESTER` | **Tavern Jester** / *Krčmový šašek* | `THIEF` | WILD: Fires all your equipped Relics twice in this Slam! |
| `SPEC_HEX` | **Shadow Hex** / *Kletba stínu* | `THIEF` | Curses Rival for -15 pts & adds +15 bonus points. |
| `SPEC_MAGNET` | **Rune Magnet** / *Runový magnet* | `MAGE` | Pulls up to 2 matching-rank cards from Deck into your hand! |
| `SPEC_SHIELD` | **Iron Bastion** / *Železná bašta* | `KNIGHT` | Grants 2 Shields: blocks & rebounds Rival attacks! |
| `SPEC_GAMBLER` | **Loaded Dice** / *Cinknuté kostky* | `MERCHANT` | WILD: Deterministic ×1.75 Mult solo, or ×2.5 Mult when played in a Combo! |
| `SPEC_PLAGUE` | **Frost Blight** / *Mrazivá zhouba* | `THIEF` | Chills Rival (-15 pts) & stuns them for 1 turn! |
| `SPEC_CROWN` | **Royal Decree** / *Královský glejt* | `KNIGHT` | Adds +20 pts for every Court Card (D/H/K/E) in your hand! |
| `SPEC_ERA_RA` | **Solar Eye of Ra** / *Sluneční oko Ra* | `MAGE` | MYTHIC ERA: WILD card. Deals +35 Solar Burn, ×1.4 Combo Mult & heals +1 HP! |
| `SPEC_ERA_AQUILA` | **Legion's Golden Aquila** / *Zlatý orel legie* | `KNIGHT` | MYTHIC ERA: Raises +3 Shields, +28 Score & ×1.35 Legion Mult! |
| `SPEC_ERA_GOLEM` | **Clay Golem of Prague** / *Pražský Golem* | `KNIGHT` | MYTHIC ERA: Strikes +24 Score, crushes -24 Rival pts & stuns Rival for 1 turn! |
| `SPEC_ERA_KRAKEN` | **Abyssal Kraken** / *Hlubinný Kraken* | `KNIGHT` | MYTHIC ERA: WILD card. Forces Rival +4 Draw, drains -15 pts & ×1.5 Surge! |
| `SPEC_ERA_TOMMY` | **Syndicate Overdrive** / *Převrat Syndikátu* | `THIEF` | MYTHIC ERA: WILD card. +30 Score, +18 Florins, +1 Fire Phial & Extra Turn! |

### 5.3 Passive Relics (13 Active Relics: 8 Core + 5 Era Relics)

| ID | Name (EN / CZ) | Cost | Effect Description |
| :--- | :--- | ---: | :--- |
| `REL_FORGEMASTER` | **Executioner's Anvil** / *Katova kovadlina* | 22g | GUILLOTINE RELIC: +15 pts on every Ace (E) or Knight card & +20 pts on 2+ card Combos. |
| `REL_FINAL_TOLL` | **Executioner's Oath** / *Katova přísaha* | 34g | GUILLOTINE RELIC: ×1.4 X-Mult on 2+ card Combos (×1.85 when finishing with ≤1 card left)! |
| `REL_ROYAL` | **Monarch's Signet** / *Královská pečeť* | 24g | MONARCH RELIC: Court Cards (D/H/K/E) score +12 extra pts & Kings grant +1 Shield. |
| `REL_IRON_BOOT` | **Aegis Greaves** / *Královské holeně* | 22g | MONARCH RELIC: Start every match with +1 Shield & +25 Score; Queens/Jacks gain ×1.25 Mult. |
| `REL_GREED` | **Trickster's Scale** / *Šaškovy váhy* | 20g | JESTER RELIC: +8 Florins on Bells (●) or Power plays & +12 pts on Wild Queens (H). |
| `REL_SEVEN_GRIMOIRE` | **Grimoire of Sevens** / *Grimoár sedmiček* | 26g | JESTER RELIC: Every Seven (7) or Thief play adds +12 pts & drains -10 pts from Rival! |
| `REL_FANG` | **Phantom Fang** / *Stínový tesák* | 22g | MISTBLADE RELIC: Hearts (♥) & Shadow combos drain -12 pts from Rival & add +8 pts. |
| `REL_OVERCHARGE` | **Mistborn Conduit** / *Mlžný reaktor* | 34g | MISTBLADE RELIC: 2+ Combos grant +1 Mage Charge & ×1.45 Mult on Mage/Power bursts! |
| `REL_ERA_SCARAB` | **Sun Scarab** / *Sluneční skarabeus* | 32g | ERA RELIC: Bells (●) & Power Cards add +14 Score & +4 Florins! |
| `REL_ERA_LAUREL` | **Imperial Laurel** / *Císařský vavřín* | 34g | ERA RELIC: 2+ Card Combos grant +18 Score & +1 Shield! |
| `REL_ERA_ASTRONOMICAL` | **Orloj Gear** / *Kolo Orloje* | 36g | ERA RELIC: Tens (10), Kings (K) & Aces (E) gain ×1.30 X-Mult & +10 Score! |
| `REL_ERA_COMPASS` | **Corsair's Astrolabe** / *Korzárský astroláb* | 38g | ERA RELIC: Leaves (♠) & Wild cards drain -14 Rival pts & add +12 Score! |
| `REL_ERA_LEDGER` | **Black Ledger** / *Černá kniha dluhů* | 48g | ERA RELIC: Power Cards played in a 2+ Combo gain +15 Score & ×1.20 X-Mult! |

### 5.4 Interactive 3D Tabletop Relics (10 Relics)

| ID | Name (EN / CZ) | Charges | Cost | Tabletop Action |
| :--- | :--- | :-: | ---: | :--- |
| `TRELIC_SOUL_BELL` | **Graveyard Toll Bell** / *Hřbitovní zvonec* | 1 | 22g | TABLE RELIC (1×/duel): Cracked bronze bell — shatters Rival Shields & drains -18 Rival pts! |
| `TRELIC_BLOOD_SEAL` | **Crimson Blood Goblet** / *Krvavý kalich* | 1 | 26g | TABLE RELIC (1×/duel): Ornate ruby goblet — stamps next play ×2.0 Score & drains -10 Rival pts! |
| `TRELIC_STAR_BOW` | **Arcane Slate Rune** / *Ohnivá runa* | 1 | 24g | TABLE RELIC (1×/duel): Carved fiery slate stone — reveals Rival hand for 2t & deals 1 ♥ HP strike! |
| `TRELIC_ASH_GLASS` | **Fate Hourglass** / *Přesýpací hodiny* | 1 | 24g | TABLE RELIC (1×/duel): Brass hourglass of fate — +2 free Redraws & charges all Mages to 2/2! |
| `TRELIC_WAR_HORN` | **Tavern Ale Tankard** / *Krčmový korbel piva* | 1 | 22g | TABLE RELIC (1×/duel): Foaming oak ale mug — grants +2 Iron Shields & fortifies a Knight card! |
| `TRELIC_HOLLOW_MASK` | **Loaded Bone Dice** / *Cinknuté kostky* | 1 | 30g | TABLE RELIC (1×/duel): Carved ivory dice (-1 ♥ HP) — next play becomes WILD on any suit at ×2.0 Mult! |
| `TRELIC_CENSER` | **Alchemist's Ember Censer** / *Alchymistická kadidelnice* | 1 | 25g | TABLE RELIC (1×/duel): Hanging brass censer — turns 1 card into full-charge Mage (2/2) & +1 Hellfire Phial! |
| `TRELIC_GOLD_SCALES` | **Guild Coin Purse** / *Měšec kupce* | 1 | 32g | TABLE RELIC (1×/duel): Heavy merchant pouch — mints +14 Florins & draws +1 card immediately! |
| `TRELIC_IRON_CHAIN` | **Executioner's Whetstone** / *Brousek na čepel* | 1 | 28g | TABLE RELIC (1×/duel): Iron whetstone — sharpens your strike (+14 pts) & forces Rival +2 Draw! |
| `TRELIC_PHOENIX_BOX` | **Phoenix Ember Reliquary** / *Fénixův relikviář* | 1 | 28g | TABLE RELIC (1×/duel): Blazing phoenix chest — restores +2 ♥ HP, clears curses & adds +16 pts! |

### 5.5 Collectible Wager Swords (5) & Alchemy Elixirs (7)

**Wager Swords (`SWORD_*`):**

| ID | Sword (EN / CZ) | Cost | Description |
| :--- | :--- | ---: | :--- |
| `SWORD_IRON` | **Tavern Falchion** / *Krčmový tesák* | 0g | Starter steel blade resting beside your mat. |
| `SWORD_GILDED` | **Royal Claymore** / *Královský meč* | 30g | Damascus blade with gilded royal crossguard. |
| `SWORD_CRIMSON` | **Vampire Saber** / *Krvavá šavle* | 40g | Smoked iron saber glowing with crimson fire. |
| `SWORD_RUNE` | **Tempest Runeblade** / *Runová čepel bouře* | 48g | Sky-forged steel crackling with storm runes. |
| `SWORD_DRAGON` | **Dragonfire Greatsword** / *Meč dračího ohně* | 62g | Volcanic black steel burning with ember veins. |

**Alchemy Deck-Sculpting Elixirs (`ALC_*`):**

| ID | Elixir (EN / CZ) | Cost | Effect |
| :--- | :--- | ---: | :--- |
| `ALC_REMOVE` | **Acid of Oblivion** / *Kyselina zapomnění* | 15g | Dissolve 1 chosen card from your deck (min 12 cards). |
| `ALC_CLONE` | **Doppelganger Phial** / *Klonovací lektvar* | 20g | Clone 1 chosen card in your deck (keeps Suit & Class)! |
| `ALC_CONVERT_SUIT` | **Prismatic Suit Ink** / *Měnič barvy* | 14g | Convert 1 card's Suit to ♥ Hearts or ♣ Acorns! |
| `ALC_INFUSE_MAGE` | **Runecaster Tome** / *Kniha Mága* | 16g | Make 1 card MAGE: charges in hand (2/2) for +20 pts & ×2.0! |
| `ALC_INFUSE_KNIGHT` | **Mistblade Banner** / *Prapor Rytíře* | 18g | Make 1 card KNIGHT: +10 pts, ×1.5 & Battle Mist trap! |
| `ALC_INFUSE_MERCHANT` | **Guildsman Charter** / *Listina Kupce* | 24g | Make 1 card MERCHANT: skips ability for +8 pts & +10 Florins on play! |
| `ALC_INFUSE_THIEF` | **Cutpurse Dagger** / *Dýka Zloděje* | 22g | Make 1 card THIEF: guess Rival pairs to steal cards & +2 Draw! |

## 6. Multiplayer Tavern Mode & 10-Language Localization

- **Honest LAN / VPN & Bot Practice Flow:** Eliminates misleading `QUICK PLAY` and `Offline` badges in favor of 3 transparent actions: **Host Private Table (LAN / VPN + Copy Invite)**, **Join Table (IP:Port / Code)**, and **Practice vs. 3 AI Bots**.
- **Topology & Warm 3D Arena:** Authoritative ENet UDP `port 24780` (`MP_PROTOCOL_VERSION = "0.9.1-mp2"`), 4 Sculpted Blender Heroes, warm candlelit 3D oak table (`3` beeswax candles + golden active turn ring + opponent heraldic plaques), and live `language_changed` HUD refresh.
- **10 World Languages (`LialoI18n`):** Complete `2,103`-key parity across `cs`, `en`, `zh_CN`, `es`, `de`, `fr`, `pt_BR`, `ru`, `ja`, and `ko` with automatic CLDR plurals and SIL OFL serif/CJK/Cyrillic font fallbacks.

## 7. Independently Verifiable Performance & Economy Telemetry *(Zero Missing-Data Gaps)*

### 7.1 Real OpenGL 3.3 GPU FPS Benchmark (`1920×1080` & `3440×1440` Ultrawide)

# LIALO v0.3.0 — Real OpenGL 3.3 GPU FPS Benchmark & Ultrawide Audit

> Generated by `tools/benchmark_gpu_fps.gd` in live OpenGL 3.3 window mode (`VSync OFF`, `Engine.max_fps = 0`).

## 1. Test Hardware & Environment

| Parameter | Measured Value |
| :--- | :--- |
| **Operating System** | `Windows 10.0.26300` |
| **CPU** | `12th Gen Intel(R) Core(TM) i5-12400F` (12 logical threads) |
| **GPU Adapter** | `NVIDIA GeForce RTX 4060` (NVIDIA) |
| **Graphics API / Engine** | OpenGL `3.3.0 NVIDIA 610.88` (`gl_compatibility`) • Godot `4.7.2-stable (official)` |
| **Target Viewport / Window** | `1920×1080` (`root.content_scale_size = 1920×1080`, Window `=1920x1080`) |
| **Measurement Sample** | 18 warmup frames + 90 timed frames per scene (120 frames combined for Map) |

## 2. 4-Scene Real GPU Performance Results (`1920×1080`)

| Scene | Load Time | Avg FPS | Avg Frame | 5% Low FPS | 1% Low FPS | VRAM Used | Static RAM |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **1. Main Lobby (3D Table + Lighting + Menu)** | 4304.2 ms | **706.3 FPS** | 1.42 ms | 566.9 FPS | 526.3 FPS | 608.7 MB | 216.1 MB |
| **2. 3D World Map + 2.5D Regional Map** | 97.6 ms | **97.1 FPS** | 10.30 ms | 84.0 FPS | 79.3 FPS | 628.3 MB | 223.7 MB |
| **3. Active Battle + Power Card 3D VFX** | 913.8 ms | **58.7 FPS** | 17.03 ms | 50.8 FPS | 38.0 FPS | 758.4 MB | 249.5 MB |
| **4. 4-Player MP Tavern Arena (3 Bots)** | 724.3 ms | **56.6 FPS** | 17.67 ms | 49.5 FPS | 46.0 FPS | 236.8 MB | 178.6 MB |

- *Sub-scene Map Breakdown:* **3D World Map** `98.6 FPS` (`1% Low 86.6 FPS`), **2.5D Regional Map** `95.6 FPS` (`1% Low 79.3 FPS`).

## 3. Ultrawide `3440×1440` UI Anchoring Audit

| UI Module | Containers Checked | Bounds & Layout Status |
| :--- | ---: | :--- |
| `LobbyOptions3D` | 4 | PASS (0 clipping/NaN) |
| `DeckBuilderPanel` | 6 | PASS (0 clipping/NaN) |
| `MpLobbyOverlay` | 9 | PASS (0 clipping/NaN) |

- **Exit Orphan Node Count (`OBJECT_ORPHAN_NODE_COUNT`):** `0`

### 7.2 250-Run Monte Carlo Economy & Win-Rate Simulation (`tools/sim_balance_telemetry.gd`)

# LIALO v0.3.0 — 250-Run Monte Carlo Balance Telemetry Report

- **Seed:** `20260301` | **Runs:** `250` (`50` per archetype across Traveler / Strategist / Master)
- **Structural Check:** `20/20` stages | `15` unique non-opener boss modifiers (`0` within-era duplicates)
- **Max Single-Hand Combo Score Observed:** `1576 pts`

## Per-Era Duel Win-Rate, Tempo & Shop Gold Curve

| Era | Duels Played | Duel Win-Rate | Avg Turns / Duel | Avg Gold Entering Shop |
| :--- | :---: | :---: | :---: | :---: |
| `antika` | 886 | 93.6% | 4.01 | 87 Fl |
| `rim` | 727 | 96.3% | 4.47 | 89 Fl |
| `stredovek` | 641 | 96.9% | 5.70 | 112 Fl |
| `objavy` | 566 | 97.5% | 7.69 | 168 Fl |
| `prohibicia` | 514 | 97.1% | 8.62 | 234 Fl |

## Full 5-Era Campaign Clear Rate by Archetype

| Archetype | Runs | Full Clears | Clear Rate |
| :--- | :---: | :---: | :---: |
| `GUILLOTINE_ACES` | 50 | 30 | 60.0% |
| `MIRROR_MONARCH` | 50 | 39 | 78.0% |
| `CHAOS_JESTER` | 50 | 12 | 24.0% |
| `MISTBLADE_DUELIST` | 50 | 34 | 68.0% |
| `MERCHANT_ECO` | 50 | 2 | 4.0% |

## Clear Rate by Difficulty Preset

| Difficulty | Runs | Full Clears | Clear Rate |
| :--- | :---: | :---: | :---: |
| `traveler` | 75 | 39 | 52.0% |
| `classic` | 125 | 58 | 46.4% |
| `master` | 50 | 20 | 40.0% |

## 8. Auditable Source Code & Multilingual Narrative Samples

### 8.1 Registered `InputMap` Actions (`project.godot` — Remappable via Options)

- `lialo_play` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_stage` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_draw` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_sort` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_veto` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_view_toggle` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_combat_log` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_deck_inspect` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_confirm` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_cancel` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_help` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_card_prev` (configurable live via Options -> Controls Codex -> Remap Keys)
- `lialo_card_next` (configurable live via Options -> Controls Codex -> Remap Keys)

### 8.2 Card Classes Single-Source-of-Truth (`scripts/lialo_catalog.gd`)

```gdscript
const CARD_CLASSES := {
	"NORMAL": {
		"id": "NORMAL", "name": "Ironborne", "name_cs": "Obyčejná", "short_cls": "Normal", "short_cls_cs": "Klasika", "badge": "", "badge_cs": "", "shader_id": 0,
		"gold_bonus": 2, "max_charge": 0,
		"col": Color(0.84, 0.76, 0.56), "cost": 0,
		"desc": "Classic tavern card. Steady points and +2 bonus Florins on every play!",
		"desc_cs": "Klasická krčmová karta. Základní body a +2 Zlaté navíc při každém zahrání!"
	},
	"MAGE": {
		"id": "MAGE", "name": "Runecaster", "name_cs": "Mág", "short_cls": "Mage", "short_cls_cs": "Mág", "badge": "MAGE", "badge_cs": "MÁG", "shader_id": 1,
		"gold_bonus": 2, "max_charge": 2,
		"col": Color(0.56, 0.54, 0.86), "cost": 26,
		"desc": "Charges in hand (+1/round to 2/2). At 2/2: +20 pts, ×2.0 Mult, -12 Rival & +1 Card! (+5 pts uncharged).",
		"desc_cs": "Nabíjí se v ruce (+1/kolo do 2/2). Plná (2/2): +20 b., ×2.0, -12 soupeři a +1 karta! (+5 b. nenabitá)."
	},
	"KNIGHT": {
		"id": "KNIGHT", "name": "Mistblade", "name_cs": "Rytíř", "short_cls": "Knight", "short_cls_cs": "Rytíř", "badge": "KNIGHT", "badge_cs": "RYTÍŘ", "shader_id": 2,
		"gold_bonus": 2, "max_charge": 3,
		"col": Color(0.68, 0.76, 0.84), "cost": 24,
		"desc": "Stealth strike (+10 pts, ×1.5) & +1/3 Aegis Shield! 3 Knights (3/3) forge +1 Full Shield (blocks 1 HP DMG).",
		"desc_cs": "Rychlý úder (+10 b., ×1.5) v mlze a +1/3 Štítu! 3 Rytíři (3/3) ukovou +1 celý Štít (blokuje 1 HP DMG)."
	},
	"MERCHANT": {
		"id": "MERCHANT", "name": "Guildsman", "name_cs": "Kupec", "short_cls": "Merchant", "short_cls_cs": "Kupec", "badge": "GUILD", "badge_cs": "KUPEC", "shader_id": 3,
		"gold_bonus": 10, "max_charge": 0,
		"col": Color(0.88, 0.70, 0.28), "cost": 26,
		"desc": "Skips card power, but grants +8 pts & +10 Florins on play! Easy target for Thieves.",
		"desc_cs": "Nemá bojovou schopnost, ale dá +8 b. a +10 Zlatých! Snadný cíl pro Zloděje."
	},
	"THIEF": {
		"id": "THIEF", "name": "Cutpurse", "name_cs": "Zloděj", "short_cls": "Thief", "short_cls_cs": "Zloděj", "badge": "THIEF", "badge_cs": "ZLODĚJ", "shader_id": 4,
		"gold_bonus": 4, "max_charge": 0,
		"col": Color(0.32, 0.64, 0.48), "cost": 28,
		"desc": "Shadow Cut (+10 pts). Guess 2+ matching non-Mages in Rival's hand: steal 1 card & Rival draws +2!",
		"desc_cs": "Stínový řez (+10 b.). Tipni 2+ karty v ruce soupeře: ukradneš 1 kartu a soupeř lízne +2!"
	},
}
```

### 8.3 Deterministic Scoring Entry Point (`scripts/scoring_engine.gd`)

```gdscript
static func calculate_hand_score(
	played_cards: Array,
	active_relics: Array,
	current_hand: Array,
	context: Dictionary = {}
) -> Dictionary:
	var steps: Array[Dictionary] = []
	var cnt := played_cards.size()
	if cnt == 0:
		return {
			"card_value": 0,
			"card_count": 0,
			"base_chips": 0,
			"card_chips": 0,
			"total_chips": 0,
			"flat_mult": 1.0,
			"x_mult_product": 1.0,
			"effective_mult": 1.0,
			"final_score": 0,
			"slam_name": "No Cards",
			"shed_finisher": false,
			"shed_rem_turns": 0,
			"shed_x_mult": 1.0,
			"rival_drain": 0,
			"rival_bonus": 0,
			"bonus_gold": 0,
			"extra_draw": 0,
			"extra_skip": false,
			"lightning": false,
			"surge_kept": false,
			"new_surge_mult": 0.0,
			"jester_triggers": 1,
			"seven_grimoire_delta": 0.0,
			"seven_grimoire_new": 0.0,
			"seven_draw_bonus": 0,
			"ace_stun_bonus": 0,
			"ace_hp_damage": 0,
			"mage_charge_boost": 0,
			"mage_draws": 0,
			"shields_gained": 0,
			"redraws_gained": 0,
			"knight_mist_triggered": false,
			"thief_heist_triggered": false,
			"king_curse_suit": "",
			"formula_summary": "0 × 0 = 0",
			"steps": steps,
		}

```

### 8.4 Comic Script & Dialogue Excerpts (`COMIC_PROLOGUE_INTRO` & `COMIC_CITY_ALEXANDRIA`)

**`COMIC_PROLOGUE_INTRO` — PROLOGUE — THE RAIN-SOAKED DEAL (*PROLOG — DEŠTIVÁ DOHODA*)**
- Panel 1: **EN:** "Cold rain hammers the shuttered windows of the Ouroboros Tavern." • **CS:** "Do zavřených okenic Krčmy Úroboru buší studený déšť."
- Panel 2: [Theodoric] **EN:** "Across the scarred oak table, Magister Theodoric lifts his lantern." • **CS:** "Na druhé straně dubového stolu zvedá Mistr Theodorik svou lucernu."
- Panel 3: **EN:** "Five rulers broke the Seals and locked their tables out of time." • **CS:** "Pět vládců si rozebralo Pečeti a zamklo své stoly mimo čas."

**`COMIC_CITY_ALEXANDRIA` — ALEXANDRIA — BEACON OF ASHES (*ALEXANDRIE — MAJÁK Z POPELA*)**
- Panel 1: **EN:** "Above the marble harbor, the Great Lighthouse burns with cold starlight." • **CS:** "Nad mramorovým přístavem plane Velký maják studeným světlem hvězd."
- Panel 2: [Hypatia] **EN:** "Hypatia turns her brass astrolabe toward your chair." • **CS:** "Hypatia otočí svůj mosazný astroláb přímo k tvé židli."
- Panel 3: **EN:** "Papyrus scrolls rustle as four gilded cards lock onto the table." • **CS:** "Papyry zašustí a na stůl dopadnou čtyři zlacené karty."

### 8.5 Cross-Script Localization Verification (`story.json` — Theodoric's Opener)

| Locale | Localized Dialogue Sample (`story.battle_table_3d.752f513a`) |
| :--- | :--- |
| `cs` | Posaď se a vydechni. Jsem Theodorik — než sem přijdou ostří hráči, rozdáme si pár cvičných tahů. |
| `en` | Sit down and catch your breath. I'm Theodoric — let's play a quick hand so you know the table before the real cutthroats arrive. |
| `de` | Setz dich und verschnaufe kurz. Ich bin Theodorich — lass uns eine rasche Hand spielen, damit du den Tisch kennst, bevor die wahren Halsabschneider eintreffen. |
| `ru` | Присядь и переведи дух. Я Теодорик — раскинем пару пробных карт, чтобы ты освоился за столом, пока не явились настоящие головорезы. |
| `zh_CN` | 坐下喘口气吧。我是提奥多里克——趁那些真正的亡命徒还没到，先陪我走几手热热身，熟络熟络这赌桌。 |
| `ja` | 腰を下ろして息を整えな。私はテオドリク——血に飢えた連中が来る前に、軽く一局交えて場の作法を覚えておこう。 |
| `ko` | 앉아서 숨 좀 돌리게. 나는 테오도리크라네. 진짜 살수들이 들이닥치기 전에 테이블이 익숙해지도록 가볍게 한 판 둬 보세. |

## 9. Critic's Guided Playtest Walkthrough & Controls

- **Default Launch & Language Switching:** Boots in **Czech (`cs`)** with First-Launch Quick Setup to choose any of **10 languages** live, toggle `large_text_mode` / `colorblind_suits`, set Turn Timer (`0 s — No Limit` supported), or remap keyboard bindings.
- **Windows SmartScreen Note (Closed Beta):** `LIALO.exe` is currently an unsigned Closed Beta binary — click *More info -> Run anyway* if SmartScreen prompts. Code-signing with an EV/OV certificate is planned prior to the public Steam Next Fest demo.
- **Save Path & Clean Run Reset:** `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\` (auto-migrates legacy `Fujara Studios` saves on boot; `[F12]` captures PNG + full diagnostics TXT report).

## 10. Included Press Kit v2 Assets & Editorial Usage Rights

Press, critics, streamers, and content creators are explicitly permitted to capture video, stream, crop, and publish all screenshots, logo files, key art, maps, card illustrations, benchmark/telemetry reports, and audio samples bundled inside `LIALO_Critics_Review_Kit_v0.3.zip` for editorial coverage with attribution to **Fujira Studios**.

| Folder | Contents |
| :--- | :--- |
| `assets/screenshots/` | 16 live 1440×810 RTX-4060 gameplay, 4P MP & 10-language UI screenshots (`01_fujira_intro.png` – `14_i18n_10_languages.png`) |
| `assets/key_art/` | Game icon, *LIALO* woodcut title logo, tavern backdrop, carved sign UI & 5 regional maps |
| `assets/cards/` | 8 high-resolution Power Card & Mythic Era card illustrations |
| `assets/audio_samples/` | 4 mastered MP3 review samples (3 BGM + 1 SFX Combat Showcase) |
| `docs/` | Closed Beta v0.3.0 Tester Guide (`README_TESTERS_CZ_EN.txt`), `ALPHA_TESTER_CHECKLIST.md`, `BENCHMARK_GPU_REPORT.md` & `BALANCE_SIM_REPORT.md` |
| `/` (Root) | Interactive `LIALO_Critics_Review_Kit.html` & `LIALO_CRITICS_REVIEW_DOSSIER.md` |
