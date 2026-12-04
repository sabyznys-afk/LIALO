# LIALO — Critics & Press Review Dossier (Alpha v0.2.0)

> **Fujira Studios** • Historical *Prší* Roguelike Deckbuilder & 3D Tavern Strategy  
> **Build:** `Alpha v0.2.0` (`2026-12-03`) • **Engine:** Godot 4.7.2 (OpenGL 3.3 Compatibility) • **Platform:** Windows 64-bit

---

## 1. Press Fact Sheet & Elevator Pitch

**One-Line Hook:** *LIALO* fuses the beloved Central European tavern card game ***Prší*** with roguelike combo-slam scoring, a tactile 3D tavern table with interactive relics and sword wagers, 4 card classes, 20 historical opponents across 5 eras, and 27 layered woodcut motion-comics.

| Field | Details |
| :--- | :--- |
| **Title** | LIALO |
| **Developer** | Fujira Studios |
| **Current Version** | `Alpha v0.2.0` (`2026-12-03`, Save Schema v`2`) |
| **Genre** | Roguelike Deckbuilder / Tactical Card Battler / 3D Tavern Strategy |
| **Engine & Renderer** | Godot `4.7.2` (GL Compatibility / OpenGL 3.3, 51 custom shaders) |
| **Platform & Distribution** | Windows 64-bit (`LIALO.exe` **477.8 MB** / Playable ZIP **406.2 MB**) |
| **Players & Modes** | 1P Narrative Campaign (5 Eras / 20 Duels + Ascension 1–10), Ouroboros Endless Mode, Tutorial, Quick Game, Card Collection, 2–4P LAN/VPN Multiplayer |
| **Languages** | Czech (`cs`, default) & English (`en`), hot-switchable live in Options |
| **Input & Accessibility** | Mouse + Keyboard (`InputMap` `lialo_*`), Gamepad (`A/B/X/Y/LB/RB/D-Pad`), Large Text HUD, Colorblind Suit Symbols, 3-Tier Battle Speed (`1× / 1.5× / 2×`) |
| **Code & Asset Scope** | 55 GDScript files (65,200+ lines), 51 shaders, 27 comics (80 panels), 21 multi-layer 2.5D characters, 144 GLB 3D assets, 13 BGM/Ambience tracks & 134 SFX |

## 2. What Makes *LIALO* Distinct (Key Highlights for Reviews)

1. **Prší Reinvented as a Tactical Combo Engine:** Traditional shed-to-zero matches remain threatening, while scoring chases target thresholds via **same-rank Combo Slams** (e.g., 2× Eight or 4× Ace) multiplied by Card Classes, Relics, and Abyssal Boss Rules.
2. **Two-Perspective 3D Tabletop Interaction:** Toggle seamlessly between **Cards View** and **3D Table View (`[SPACE]` / `[TAB]`)** to stake your forged Sword wager, pull the Peddler's 3D Hellfire Phial `IGNIS`, or activate glowing hand-carved **3D Tabletop Relics** resting physically on the oak tavern mat.
3. **Uncompromising Woodcut & Ink Identity:** Crisp cross-hatched shaders, etched serif typography, parchment cartography world/regional maps (including a full 3D Pirate Caribbean sea map with lighthouse & sailing vessels), and zero generic sci-fi UI chrome.
4. **Theatrical Multi-Act Power Card Cinematics:** Every active **Power Card (`SPEC_*`)** triggers an out-zoomed multi-camera Blender 3D VFX showcase with impact frames and dynamic BGM ducking (always cleanly skippable).
5. **Full Fail-Forward Progression:** Even defeats grant consolation Florins, progressive **Retry Blessings (1–3×)**, and free Blacksmith card-class forging so runs never hit unfair brick walls.

## 3. Story & World Synopsis

### Premise (Spoiler-Free)

Drawn into the timeless timber halls of the **Ouroboros Tavern**, you play a wanderer bound by an ancient debt. At your elbow sits **Magister Theodoric** — scarred, sardonic scribe and tutor — guiding your hand through the **Chronicle Atlas**. Across **5 historical eras** spanning Ancient Egypt, Imperial Rome, Medieval Bohemia, the Caribbean Golden Age of Piracy, and 1920s Prohibition America, you duel twenty historical figures, scholars, marshals, corsairs, and syndicates to reclaim **The Five Seals** woven into `27` hand-drawn woodcut motion-comics (`80` illustrated panels).

### The Five Seals & Endings *(Spoiler Notice)*

<details>
<summary><strong>Click to expand Five Seals keepers & 3 Story Endings (spoilers for late-game acts)</strong></summary>


| # | Seal (EN / CZ) | Era | Seal Keeper |
| :-: | :--- | :--- | :--- |

**Three Chronicle Endings tracked in the Codex:**
- **True Ending — Lantern's Dawn (`ending_dawn`):** *Burn the Ledger — Free Magister Theodoric.*
- **Dark Ending — Eternal Keeper (`ending_throne`):** *Claim the Five Seals — Become Keeper of the Ouroboros Tavern.*
- **Tragic Ending — Ash Ferryman (`ending_death`):** *Unlocked upon falling during the final Prohibition Syndicate gauntlet.*

</details>

## 4. Core Gameplay Loop & Combat Mechanics

- **Duel Objective:** Reach the encounter's **Target Score** (or reduce Rival HP to `0`) while managing draw penalties (`+2` Sevens stack / Ace skips / Queen wild Suit shifts) and defending against enemy **Boss Phase-2 Escalations** and **Intents**.
- **Two-Stage Turns & Opening Veto:** Each turn lets you inspect/fire 3D tabletop items first (`ITEM_REVIEW`, auto-skipped when empty) before committing cards (`CARD_PLAY`). Before turn 1, press **`[V]`** to veto your opening hand or stake your Sword for high-stakes Florin swings.
- **Deck Forge (`5 Steps`) & Blacksmith:** Customize starting Suit Archetype, up to **3 active Power Cards**, **4-card Grand Seal (`Bankai`) combo**, **up to 2 Passive Relics**, and spend Florins in **Peddler's Wagon** on **10 3D Table Relics**, **5 Swords**, **7 Alchemy Sculpting Elixirs**, or repairing broken artifacts.
- **Post-Victory Roguelite Loops:** Earn **3-Star City Bounties**, choose from a **1-of-3 Loot Draft**, visit **Mid-Era Field Camps** (stage 2), and upon clearing all 5 eras unlock **Ouroboros Endless Mode (Epoch 6+)** and **Ascension Tiers `1–10`**.

### Card Classes (`CARD_CLASSES`)

| Class | Name (EN / CZ) | Shop Cost | Florins / Play | Effect Summary |
| :--- | :--- | ---: | ---: | :--- |
| `NORMAL` | **Ironborne** / *Obyčejná* | 0g | +6g | Classic tavern card. Steady points and +6 bonus Florins on every play! |
| `MAGE` | **Runecaster** / *Mág* | 26g | +2g | Charges in hand (+1/round to 2/2). At 2/2: +20 pts, ×2.0 Mult, -12 Rival & +1 Card! (+5 pts uncharged). |
| `KNIGHT` | **Mistblade** / *Rytíř* | 24g | +2g | Stealth strike (+10 pts, ×1.5) & +1/3 Aegis Shield! 3 Knights (3/3) forge +1 Full Shield (blocks 1 HP DMG). |
| `MERCHANT` | **Guildsman** / *Kupec* | 22g | +15g | Skips card power, but grants +5 pts & +15 Florins on play! Easy target for Thieves. |
| `THIEF` | **Cutpurse** / *Zloděj* | 28g | +4g | Shadow Cut (+10 pts). Guess 2+ matching non-Mages in Rival's hand: steal 1 card & Rival draws +2! |

## 5. Complete Alpha v0.2.0 Content Compendium

### 5.1 Historical Campaign: 5 Eras × 4 Cities (20 Opponents)

#### 1. Ancient Egypt & Greece (*Starověký Egypt a Řecko*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Abu Simbel (*Abú Simbel*)** | Khaemwaset, Sun-Gate Warden | ×0.78 | +75g | Standard Skirmish |
| 2/4 | **Luxor** | Amenhotep, High Scribe of Karnak | ×0.94 | +95g | `SCROLL_TAX` — Deck draws cost 2 pts; same suit grants Flow bonus! |
| 3/4 | **Alexandria (*Alexandrie*)** | Hypatia, Oracle of the Lighthouse | ×1.12 | +125g | `SCROLL_TAX` — Pharos flame taxes lone cards; Suit combos shine! |
| 4/4 | **Giza (*Gíza*)** | Pharaoh Ramesses II (BOSS) | ×1.35 | +210g | `PHARAOH_SEAL` — Solo plays <20 pts pay -2 tax; Power Cards & Combos gain +15! |

#### 2. Imperial Rome (*Římské impérium*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Constantinople (*Konstantinopol*)** | Flavius, Bosporus Prefect | ×0.78 | +90g | Standard Skirmish |
| 2/4 | **Carthago (*Kartágo*)** | Crixus, Arena Champion | ×0.94 | +115g | `IRON_WALL` — Rival opens with +15 Score skirmish lead. |
| 3/4 | **Londinium** | Centurion Cassius, Thames Wall | ×1.12 | +145g | `IRON_WALL` — Imperial shield wall grants Rival early momentum. |
| 4/4 | **Roma (*Řím*)** | Gaius Julius Caesar (BOSS) | ×1.35 | +240g | `CAESAR_TRIBUTE` — Solo plays grant Rival +4 pts; Combos strike +25! |

#### 3. Medieval Bohemia & Europe (*Středověké Čechy a Evropa*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Paris (*Paříž*)** | Chevalier d'Orléans, Duelist | ×0.78 | +105g | Standard Skirmish |
| 2/4 | **Venice (*Benátky*)** | Enrico, Masked Merchant of Venice | ×0.94 | +135g | `IRON_JOUST` — Sevens, Combos & Power Cards get +20 Bonus (-1 solo). |
| 3/4 | **Vienna (*Vídeň*)** | Sir Henry of Lipá, Imperial Marshal | ×1.12 | +170g | `IRON_JOUST` — Danube tournament favors Combos & Sevens (+20). |
| 4/4 | **Prague (*Praha*)** | King Charles IV (BOSS) | ×1.35 | +275g | `CROWN_DECREE` — Rival Court cards gain +4 pts unless blocked by Shields! |

#### 4. Age of Piracy & Caribbean (*Věk pirátů — Karibské moře*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Queen Anne's Revenge (*Pomsta královny Anny*)** | Calico Jack, Quartermaster | ×0.78 | +120g | Standard Skirmish |
| 2/4 | **Whydah Gally** | Captain Black Sam, Gale Navigator | ×0.94 | +155g | `SHIFTING_WINDS` — Winds rotate the Active Suit every 3 turns! |
| 3/4 | **HMS Pearl** | Commodore Norrington, Royal Navy | ×1.12 | +195g | `SHIFTING_WINDS` — Cannon volleys shift the Active Suit every 3 turns! |
| 4/4 | **Port Royal** | Pirate Queen Anne Bonny (BOSS) | ×1.35 | +310g | `PLUNDER` — Rival Aces or 7s raid 4 pts unless blocked by Shields! |

#### 5. 1920s Prohibition America (*Amerika v době prohibice*)

| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |
| :-: | :--- | :--- | ---: | ---: | :--- |
| 1/4 | **Brooklyn** | Frank Nitti, Five Points Enforcer | ×0.78 | +140g | Standard Skirmish |
| 2/4 | **Chicago** | Jake Guzik, Outfit Accountant | ×0.94 | +180g | `SYNDICATE_CUT` — Solo plays pay 5% fee; 2×+ Combos earn +30 bonus! |
| 3/4 | **Alcatraz** | Warden Johnston, The Rock | ×1.12 | +225g | `SYNDICATE_CUT` — Cellblock lock taxes solo plays; Combos break out (+30)! |
| 4/4 | **Palm Island** | Alfonso Capone (FINAL BOSS) | ×1.35 | +360g | `DON_RACKETEER` — Starts at +20 pts & +3 Seven Threat! |

### 5.2 Active Power Cards (20 Cards: 15 Core + 5 Mythic Era)

| ID | Name (EN / CZ) | Class | Effect Description |
| :--- | :--- | :--- | :--- |
| `SPEC_VAMPIRE` | **Vampire Leech** / *Upíří pijavice* | `THIEF` | Steals 15 pts from Rival (×1.5 Mult if Hearts active). |
| `SPEC_STORM` | **Thunder Strike** / *Úder blesku* | `MAGE` | Rival draws +3 cards & next Combo gains ×1.5 Surge! |
| `SPEC_MIRROR` | **Twin Mirror** / *Zrcadlo ozvěn* | `MAGE` | WILD: Copies the last played card and triggers its power again! |
| `SPEC_ALCHEMIST` | **Gold Transmuter** / *Alchymista* | `MERCHANT` | Turns 1 Normal card in hand into Mage/Knight/Thief & adds +1 Fire Phial! |
| `SPEC_ORACLE` | **Seer's Eye** / *Oko věštce* | `MAGE` | Flips Rival's cards face-up for 2 turns & draws +1 card. |
| `SPEC_PHOENIX` | **Ash Phoenix** / *Fénix z popela* | `MAGE` | Cancels pending Draw curses, adds +30 pts & returns to Deck! |
| `SPEC_MIDAS` | **Midas Touch** / *Midasův dotek* | `MERCHANT` | Grants +20 bonus pts & +15 Florins! |
| `SPEC_CHRONOS` | **Chronos Glass** / *Presýpací hodiny* | `MAGE` | WILD: Freezes time — you take another turn immediately! |
| `SPEC_JESTER` | **Tavern Jester** / *Krčmový šašek* | `THIEF` | WILD: Fires all your equipped Relics twice in this Slam! |
| `SPEC_HEX` | **Shadow Hex** / *Kletba stínu* | `THIEF` | Curses Rival for -15 pts & adds +15 bonus points. |
| `SPEC_MAGNET` | **Rune Magnet** / *Runový magnet* | `MAGE` | Pulls up to 2 matching-rank cards from Deck into your hand! |
| `SPEC_SHIELD` | **Iron Bastion** / *Železná bašta* | `KNIGHT` | Grants 2 Shields: blocks & rebounds Rival attacks! |
| `SPEC_GAMBLER` | **Loaded Dice** / *Cinknuté kostky* | `MERCHANT` | WILD: Deterministic ×2.0 Mult solo, or ×3.0 Mult when played in a Combo! |
| `SPEC_PLAGUE` | **Frost Blight** / *Mrazivá zhouba* | `THIEF` | Chills Rival (-15 pts) & stuns them for 1 turn! |
| `SPEC_CROWN` | **Royal Decree** / *Královský glejt* | `KNIGHT` | Adds +20 pts for every Court Card (D/H/K/E) in your hand! |
| `SPEC_ERA_RA` | **Solar Eye of Ra** / *Sluneční oko Ra* | `MAGE` | MYTHIC ERA: WILD card. Deals +35 Solar Burn, ×1.4 Combo Mult & heals +1 HP! |
| `SPEC_ERA_AQUILA` | **Legion's Golden Aquila** / *Zlatý orel legie* | `KNIGHT` | MYTHIC ERA: Raises +3 Shields, +28 Score & ×1.35 Legion Mult! |
| `SPEC_ERA_GOLEM` | **Clay Golem of Prague** / *Pražský Golem* | `KNIGHT` | MYTHIC ERA: Strikes +22 Score, crushes -22 Rival pts & stuns Rival for 1 turn! |
| `SPEC_ERA_KRAKEN` | **Abyssal Kraken** / *Hlubinný Kraken* | `KNIGHT` | MYTHIC ERA: WILD card. Forces Rival +4 Draw, drains -15 pts & ×1.5 Surge! |
| `SPEC_ERA_TOMMY` | **Syndicate Overdrive** / *Převrat Syndikátu* | `THIEF` | MYTHIC ERA: WILD card. +30 Score, +25 Florins, +1 Fire Phial & Extra Turn! |

### 5.3 Passive Relics (13 Active Relics: 8 Core + 5 Era Relics)

| ID | Name (EN / CZ) | Cost | Effect Description |
| :--- | :--- | ---: | :--- |
| `REL_FORGEMASTER` | **Executioner's Anvil** / *Katova kovadlina* | 22g | GUILLOTINE RELIC: +15 pts on every Ace (E) or Knight card & +20 pts on 2+ card Combos. |
| `REL_FINAL_TOLL` | **Executioner's Oath** / *Katova přísaha* | 28g | GUILLOTINE RELIC: ×1.5 X-Mult on 2+ card Combos (×2.0 when finishing with ≤1 card left)! |
| `REL_ROYAL` | **Monarch's Signet** / *Královská pečeť* | 24g | MONARCH RELIC: Court Cards (D/H/K/E) score +12 extra pts & Kings grant +1 Shield. |
| `REL_IRON_BOOT` | **Aegis Greaves** / *Královské holeně* | 22g | MONARCH RELIC: Start every match with +1 Shield & +25 Score; Queens/Jacks gain ×1.25 Mult. |
| `REL_GREED` | **Trickster's Scale** / *Šaškovy váhy* | 20g | JESTER RELIC: +8 Florins on Bells (●) or Power plays & +12 pts on Wild Queens (H). |
| `REL_SEVEN_GRIMOIRE` | **Grimoire of Sevens** / *Grimoár sedmiček* | 26g | JESTER RELIC: Every Seven (7) or Thief play adds +12 pts & drains -10 pts from Rival! |
| `REL_FANG` | **Phantom Fang** / *Stínový tesák* | 22g | MISTBLADE RELIC: Hearts (♥) & Shadow combos drain -12 pts from Rival & add +8 pts. |
| `REL_OVERCHARGE` | **Mistborn Conduit** / *Mlžný reaktor* | 28g | MISTBLADE RELIC: 2+ Combos grant +1 Mage Charge & ×1.45 Mult on Mage/Power bursts! |
| `REL_ERA_SCARAB` | **Sun Scarab** / *Sluneční skarabeus* | 28g | ERA RELIC: Bells (●) & Power Cards add +14 Score & +4 Florins! |
| `REL_ERA_LAUREL` | **Imperial Laurel** / *Císařský vavřín* | 30g | ERA RELIC: 2+ Card Combos grant +18 Score & +1 Shield! |
| `REL_ERA_ASTRONOMICAL` | **Orloj Gear** / *Kolo Orloje* | 32g | ERA RELIC: Tens (10), Kings (K) & Aces (E) gain ×1.30 X-Mult & +10 Score! |
| `REL_ERA_COMPASS` | **Corsair's Astrolabe** / *Korzárský astroláb* | 34g | ERA RELIC: Leaves (♠) & Wild cards drain -14 Rival pts & add +12 Score! |
| `REL_ERA_LEDGER` | **Black Ledger** / *Černá kniha dluhů* | 36g | ERA RELIC: Every Power Card gains +25 Score & ×1.25 X-Mult! |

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
| `TRELIC_GOLD_SCALES` | **Guild Coin Purse** / *Měšec kupce* | 1 | 20g | TABLE RELIC (1×/duel): Heavy merchant pouch — mints +22 Florins & draws +1 card immediately! |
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
| `ALC_INFUSE_MERCHANT` | **Guildsman Charter** / *Listina Kupce* | 16g | Make 1 card MERCHANT: skips ability for +5 pts & +15 Florins on play! |
| `ALC_INFUSE_THIEF` | **Cutpurse Dagger** / *Dýka Zloděje* | 22g | Make 1 card THIEF: guess Rival pairs to steal cards & +2 Draw! |

## 6. Multiplayer Tavern Mode (2–4 Players)

- **Topology & Protocol:** Authoritative host ENet multiplayer over LAN, **Radmin VPN**, or **ZeroTier** on UDP port `24780` (`MP_PROTOCOL_VERSION = "0.9.1-mp2"`), supporting **2–4 players** with optional AI bots.
- **Playable Archetypes (4 Sculpted 3D Blender Heroes):** *Executioner* (`CHAR_GUILLOTINE`), *Parry Monarch* (`CHAR_MONARCH`), *Chaos Jester* (`CHAR_JESTER`), and *Mistblade Shadow* (`CHAR_MISTBLADE`).
- **Visuals & Persistence:** Dedicated 14-effect 3D clash VFX engine (`MpAnimFx`), ELO/W-L tracking, recent opponents rematch list, and corruption-safe atomic history persistence (`user://lialo_mp_history.json`).

## 7. Visual Direction, Audio & Technical Architecture

- **Visual Consistency System:** Shared `Toon` material/outline/texture cache (reducing 500 uncached shader allocations down to `5` shared materials — **99% reduction**), locked *Ultra Detailed* gouache/woodcut visual preset, unified warm-walnut `LialoTheme`, and `LialoIcons` brass/woodcut icon atlas.
- **Audio Engineering:** 5-bus `AudioServer` layout (`Master` with `-0.5 dB` `AudioEffectLimiter`, `Music`, `SFX`, `Ambience`, `UI`), 16-voice SFX pool with anti-spam throttling (`35 ms` SFX / `45 ms` UI), dual-deck BGM crossfade + 0.35 s smooth fades, and lazy on-demand stream loading (`13` BGM/ambience tracks + `134` SFX files).
- **Persistence & Zero-Leak Reliability:** Atomic temp-write + `.bak` recovery (`SaveStore`) across Profile (`user://lialo_profile.cfg`), Options (`user://lialo_options.cfg`), MP History, and Mid-Battle Resume snapshots (`user://lialo_mid_battle.json`). Verified at `0` orphan nodes and `0` ObjectDB/CanvasItem leaks on full scene boot & teardown.
- **Measured Engine Overhaul Benchmarks (Headless Suite):** `UNIQUE_MATS` `500 → 5`, Boot Static Memory `+437.2 MB → +389.6 MB`, Battle `_process()` avg `0.577 ms → 0.498 ms`.

## 8. Critic's Guided Playtest Walkthrough & Controls

### Quick Review Paths

- **30-Minute First Impressions:** Watch the minimalistic 3D mountain Fujira Studios intro -> Switch language to English in **Options** if desired -> Enter **Tutorial** to experience Theodoric, Sword Wagers, Knight Mistblade cards, and the first Power Card cutscene -> Enter **Campaign > Ancient Egypt** and fight through *Abu Simbel* & *Luxor*, then visit **Peddler's Wagon** and **Deck Forge**.
- **2-Hour Deep Dive:** Clear Ancient Egypt's 4-stage ladder + Ramesses II Boss -> Unlock **1st Seal** & Era Interlude moral choice -> Try **Quick Game** or **2–4P Multiplayer** -> Toggle `2×` battle speed & **Pile Inspector (`[I]`)**.

### Complete Controls Cheat Sheet (`InputMap` `lialo_*`)

| Action | Mouse / Keyboard | Gamepad |
| :--- | :--- | :--- |
| Select / Focus Card | Hover / `Left` `Right` Arrows | `D-Pad Left / Right` |
| Play Selected / Combo Stack | Double-click or **`[W]`** (`lialo_play`) | **`A`** (`lialo_play`) |
| Stage / Unstage Combo Partner | Right-click | **`Y`** (`lialo_confirm`) |
| Draw Card | Click 3D Deck or **`[S]` / `[D]`** (`lialo_draw`) | **`X`** (`lialo_draw`) |
| Switch Camera: Hand ↔ 3D Table Props | **`[SPACE]` / `[TAB]`** (`lialo_view_toggle`) | **`RB`** (`lialo_view_toggle`) |
| Sort Hand (`Rank / Suit / Power`) | **`[R]`** or `[1]` `[2]` `[3]` (`lialo_sort`) | **`LB`** (`lialo_sort`) |
| Opening Hand Veto (Turn 1) | **`[V]`** (`lialo_veto`) | **`Back / Select`** (`lialo_veto`) |
| Draw / Discard Pile Inspector | **`[I]`** (`lialo_deck_inspect`) | — |
| Toggle Combat Log | **`[L]`** (`lialo_combat_log`) | — |
| Rules Guide & Shortcut Overlay | **`[F1]`** / **`[H]`** (`lialo_help`) | **`Start`** (`lialo_help`) |
| Clear Stack / Options Menu | **`[ESC]`** (`lialo_cancel`) | **`B`** (`lialo_cancel`) |
| **Save Bug Report + Screenshot** | **`[F12]`** (saves PNG + TXT in `app_userdata/.../alpha_reports/` & copies summary to clipboard) | — |

### Save Folder & Fresh-Run Reset

- **Windows Save Path:** `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\`
- **To start a clean review run:** Open **Options → Reset Alpha Progress** (2-click safety confirm). This backs up the prior profile before restoring starter gold, decks, and tutorials.

## 9. Alpha v0.2.0 Known Scope & Upcoming Roadmap

- **Windows SmartScreen Note:** `LIALO.exe` is currently an unsigned Alpha binary — click *More info → Run anyway* if SmartScreen prompts.
- **Language Default:** Launches in **Czech (`cs`)**; switch to **English (`en`)** anytime in Top-Left **NASTAVENÍ / OPTIONS**.
- **Upcoming Roadmap:** Planned **4-Hour Campaign Expansion** adding branching Skirmish/Elite paths (6 nodes per era = 30 encounters), 10 era-specific interactive narrative/puzzle events, and true 2-Phase Escalation Bosses.

## 10. Included Press Kit Assets & Usage Rights

Press, reviewers, streamers, and content creators are explicitly permitted to capture video, stream, crop, and publish all screenshots, logo files, key art, maps, card illustrations, and music samples bundled inside `LIALO_Critics_Review_Kit_v0.2.zip` for editorial coverage and reviews with attribution to **Fujira Studios**.

| Folder | Contents |
| :--- | :--- |
| `assets/screenshots/` | 15 live 1080p/720p RTX-4060 gameplay & UI screenshots (`01_fujira_intro.png` – `13b_mp_arena.png`) |
| `assets/key_art/` | Game icon, *LIALO* woodcut title logo, tavern backdrop, carved sign UI & 5 regional maps |
| `assets/cards/` | 8 high-resolution Power Card & Mythic Era card illustrations |
| `assets/audio_samples/` | 3 mastered MP3 soundtrack samples (`bgm_lobby_znelka`, `bgm_era1_egypt`, `bgm_battle_epic`) |
| `docs/` | Bilingual tester quickstart (`README_TESTERS_CZ_EN.txt`) & `ALPHA_TESTER_CHECKLIST.md` |
| `/` (Root) | Interactive `LIALO_Critics_Review_Kit.html` & `LIALO_CRITICS_REVIEW_DOSSIER.md` |
