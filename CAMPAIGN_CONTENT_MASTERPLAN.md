# LIALO — 13-Campaign Content Masterplan (Chapter 1)

**Branch:** `feat/major-content-expansion`  
**Base Commit:** `7f78dfbf7520d4c9264b8d0e9616b0ffd18ae34b` (`origin/fix/tester-feedback-map-and-transition`, untouched)  
**Canonical Lore Authority:** [`docs/story/LIALO_LORE_CANON.md`](docs/story/LIALO_LORE_CANON.md) *(Phase 4 Canon Lock — supersedes older 2027-traveler notes in `CAMPAIGN_STORYLINE_MASTER.md` and `FUTURE_ERAS_EXPANSION_TODO.md`)*  
**Visual Style Lock:** Central European Woodcut Renaissance (`ART_DIRECTION_MASTER.md`) — carved ink linework (`#120D08`), muted hand-tinted washes, aged parchment (`#F0E4CB`), candlelit `2700K–3200K`, zero AI pseudo-text.

---

## 0. Canonical Lore Reconciliation

Earlier planning docs (`docs/development/CAMPAIGN_STORYLINE_MASTER.md`, `docs/development/FUTURE_ERAS_EXPANSION_TODO.md`) referenced a "2027 US time traveler stranded in history trying to fix an apocalypse." Under **`LIALO_LORE_CANON.md`** (the authoritative Phase 4 lock):
- **The protagonist is born and native to Prehistoric Ukraine (~15,000 BC).** He is NOT from 2027 and NOT stranded.
- **There was NO apocalypse before the Time Machine.** Humanity simply built an eccentric mountain-ridge stone **Observatory-Temple** containing a tall (~2.5–3 m) upright mechanical chronometer console.
- Switching it on sent harmless-to-the-world **temporal glitches** rippling backward into history. One struck the prehistoric card-player, halting his aging and echoing across eras where other sparks landed.
- **Motivation:** Pure love of playing cards, testing worthy rivals, sharpening his deck, and discovering weirder regional rules across history.
- **Era Guardians Rule:** Rulers, shamans, jarls, captains, and bosses guard their own era and Seal at the card table under the *Law of Matching Marks*.

---

## 1. Ground-Truth 13-Campaign Status Matrix (Base `7f78dfb` → Milestone 1 Target)

| # | Act / Branch | Era ID | Period | Encounters (`7f78dfb`) | Map / Diorama | 3D Arena | Table Theme | Status @ `7f78dfb` | Milestone 1 Target |
| :-: | :--- | :--- | :--- | :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | Act I | `pravek_ua` | ~15,000 BC | 5 (Demo) | Expanded `172×118` steppe/river/bridge | Bespoke Mammoth-Bone Camp | Log Table + Living Props | **Playable (no era card/relic)** | **Add `SPEC_ERA_IVORY` + `REL_ERA_BONE_TOTEM` + Living Props** |
| 2 | Act I | `antika` | ~1279–1213 BC | 10 | Expanded `EgyptCampaignWorldBuilder` | Bespoke Temple Sanctum | Limestone/Lapis + Living Props | **Playable (Complete)** | **Living Table + Draw-Call Optimization** |
| 3 | Act I | `rim` | 49–44 BC | 10 | Expanded `RomeCampaignWorldBuilder` | Bespoke Praetorium Atrium | Travertine/Crimson + Living Props | **Playable (Complete)** | **Living Table + Pivot Batching** |
| 4 | Act I Bridge | `vikings` | ~850–1014 AD | **0** | **Missing** | **Missing** | **Missing** | **Planned Only (Pin on Globe)** | **FULL PLAYABLE (10 enc, 3D Fjord, Norse Mead-Hall, 4 Rigs, 2 Rules, Card/Relic, 10 Locales)** |
| 5 | Act II | `stredovek` | 1271–1357 AD | 10 | Legacy `44×28` diorama | Shared Tavern | Tavern Default | **Playable (Needs Bespoke Arena + Marco Polo)** | **Bespoke Bohemian Chapel Arena + Living Props** |
| 6 | Act II West | `inca` | ~1438–1490 AD | 0 | Missing | Missing | Missing | **Planned Only (Pin on Globe)** | Masterplan + Table Config Ready |
| 7 | Act II West | `objavy` | 1492–1720 AD | 10 | `PirateOceanMap3D` | Shared Tavern | Tavern Default | **Playable (Needs Bespoke Arena + Columbus)** | **Bespoke Galleon Deck Arena + Compass Props** |
| 8 | Act II East | `samurai` | ~1580–1635 AD | 0 | Missing | Missing | Missing | **Planned Only (Pin on Globe)** | Masterplan + Table Config Ready |
| 9 | Act II East | `pacific` | ~1750–1790 AD | 0 | Missing | Missing | Missing | **Planned Only (Pin on Globe)** | Masterplan + Table Config Ready |
| 10 | Act III | `england_industrial` | ~1830–1880 AD | 0 | Missing | Missing | Missing | **Planned Only (Pin on Globe)** | Masterplan + Table Config Ready |
| 11 | Act III | `prohibicia` | 1929 AD | 10 | Legacy `44×28` diorama | Shared Tavern | Tavern Default | **Playable (Needs Bespoke Arena)** | **Bespoke Art Deco Speakeasy Arena + Living Props** |
| 12 | Act III | `japan_1945` | Summer 1945 | 0 | Missing | Missing | Missing | **Planned Only (Pin on Globe)** | Masterplan + Table Config Ready |
| 13 | Finale | `usa_2027` | Peak Era | 0 | Missing | Missing | Missing | **Planned Only (Pin on Globe)** | Masterplan + Table Config Ready |
| Epilogue | Secret | `act_vi` | Outside Time | 1 Side Contract (`SIDE_ACT_VI_SCRIBES_DOOR`) | N/A | Shared Tavern | Living Act VI Props | **Playable Contract** | **Living Page Zero Table Props** |

**Dormant Expansion Hooks (outside Chapter 1's 13 eras):** `siberia` (`EXPANSION_GEO_SPECS`), `agartha_secret` (`EXPANSION_GEO_SPECS`), `moon` (`CELESTIAL_DESTINATION_SPECS`).

---

## 2. Detailed 13-Campaign Design Specifications

### Campaign 1 — Prehistory: Ukraine (`pravek_ua`, ~15,000 BC)
1. **Identity:** The protagonist's actual homeland on the Desna River Mammoth Steppe (Mezin). Bone-carved cards, winter hearths, and flint duels.
2. **Environment & Atmosphere:** Glacial twilight steppe, birch/spruce forest edge, timber river crossing with animated waterfall, snow-dusted rock ridges, mammoth-bone shelters, amber campfire glow (`RegionWeatherController` golden motes).
3. **Story & Progression:** 5-encounter Demo arc (`PRV_01` → `PRV_05`): Desna Valley → Timber Crossing → Cracked Tusk Clearing → Birch Ridge → Mezin Bone-Shelter.
4. **Encounters & Boss:** Steppe Scout (`prv_steppe_scout`), Young Spear-Bearer (`prv_young_spear_bearer`), Boss **Elder Bone-Carver** (`prv_elder_bone_carver`, `ASH_COUNTDOWN`).
5. **Unique Mechanics:** Introduction to matching marks, `EMPTY_HAND_FIRST`, `TEMPEST_COMBO_CONTRACT`, `RANK_INVERSION_TIDE`, and `ASH_COUNTDOWN`.
6. **Cards, Relics & Rewards:** Starter ladder (`SPEC_SHIELD`, `REL_FORGEMASTER`, `SPEC_VAMPIRE`, `TRELIC_WAR_HORN`) + **Milestone 1 additions:** **`SPEC_ERA_IVORY`** (*Mammoth Ivory Totem*) and **`REL_ERA_BONE_TOTEM`** (*Carved Bone Totem*).
7. **Assets & Animations:** Existing `PrehistoricLogTableBuilder`, `prv_*.glb` busts, `prv_bone_totem_shelter.glb`, `prv_drying_rack_frame.glb`, mammoth herd, animated birds; **Milestone 1:** Living hearth stones, ivory totem pegs, bone rune talisman, rawhide herb pouch.
8. **Implemented vs Remaining:** **Implemented:** 5 encounters, expanded terrain/bridge/waterfall, 3 bust rigs, Mammoth-Bone Camp arena, log table. **Remaining:** 5 optional encounters to match full 10-node parity (deferred to post-Demo), skeletal rigs for `prv_*.glb`, bespoke BGM track (currently uses `bgm_campaign_map.mp3`), `SPEC_ERA_IVORY` card art (**Milestone 1**).

### Campaign 2 — Ancient Egypt (`antika`, ~1279–1213 BC)
1. **Identity:** First Seal (`♦` Bells / Sun Scarab). Solar Scribes of Karnak (`FAC_SOLAR_SCRIBES`), papyrus tallies, sun-drenched monumental vanity.
2. **Environment & Atmosphere:** Expanded Nile Valley diorama (`EgyptCampaignWorldBuilder`, 13 unique multi-material GLBs), golden dust motes & desert haze, sandstone hypostyle sanctum with lapis-gold frieze and winged solar disc.
3. **Story & Progression:** 10 encounters (`ANT_01_ABU_SIMBEL` → `ANT_10_GIZA_BOSS`), including side contracts with Scribe Ptolemos and Auditor Vaelen.
4. **Encounters & Boss:** Khaemwaset, Amenhotep, Hypatia, Scribe Ptolemos, Auditor Vaelen, Boss **Pharaoh Ramesses II** (`PHARAOH_SEAL`, Phase II suit lock).
5. **Unique Mechanics:** `NILE_FLOOD_CYCLE`, `PAPYRUS_AUCTION`, `SCRIBES_MARGINALIA`, `SCROLL_TAX`, `PHAROS_BEACON`, `PHARAOH_SEAL`.
6. **Cards, Relics & Rewards:** `SPEC_ERA_RA` (*Solar Eye of Ra*), `REL_ERA_SCARAB` (*Sun Scarab*), `SPEC_MIDAS`, `TRELIC_BLOOD_SEAL`, `TRELIC_SOUL_BELL`.
7. **Assets & Animations:** 13 Egypt GLB kits, `opp_antika.glb` (with `SculptedBrow_L/R`), Sandstone Temple Sanctum arena, swaying lapis banners; **Milestone 1:** Limestone/lapis table transition, scarab plinth, lotus oil cup, papyrus scroll & inkpot, pivot mesh batching.
8. **Implemented vs Remaining:** **Implemented:** Full 10-encounter campaign, 3D map, 3D arena, BGM (`bgm_era1_egypt.mp3`), card/relic. **Remaining:** Draw-call reduction on `opp_antika.glb` (**Milestone 1**), future comic VO lines.

### Campaign 3 — Imperial Rome (`rim`, 49–44 BC)
1. **Identity:** Second Seal (`♣` Acorns / Iron Laurel). The Iron Curia (`FAC_IRON_CURIA`), legion discipline, legal filibusters, marble prestige.
2. **Environment & Atmosphere:** Expanded Mediterranean/Latium world (`RomeCampaignWorldBuilder`, 9+ cleared landmarks, Via Appia basalt road, 32k sea, sunlit clouds), cool travertine Praetorium Atrium with aqueduct horizon & crimson vexillum standards.
3. **Story & Progression:** 10 encounters (`RIM_01_KONSTANTINOPLE` → `RIM_10_ROMA_BOSS`), spanning Bosporus, Capua, Londinium, Ostia, and Curia Alba.
4. **Encounters & Boss:** Flavius, Crixus, Cassius, Senator Marcus Vexillus, Boss **Gaius Julius Caesar** (`CAESAR_TRIBUTE`, Phase II shields).
5. **Unique Mechanics:** `BOSPORUS_TOLL`, `IRON_WALL`, `TESTUDO_PHALANX`, `SENATE_FILIBUSTER`, `CAESAR_TRIBUTE`.
6. **Cards, Relics & Rewards:** `SPEC_ERA_AQUILA` (*Legion's Golden Aquila*), `REL_ERA_LAUREL` (*Imperial Laurel*), `SPEC_ALCHEMIST`, `SPEC_MAGNET`, `SPEC_PLAGUE`.
7. **Assets & Animations:** Roman GLB kits, `rim_centurion.glb` / `rim_caesar.glb`, Praetorium Atrium arena; **Milestone 1:** Travertine/crimson living table, corner plinths, aquila wax seal, senate scroll, bronze incense brazier.
8. **Implemented vs Remaining:** **Implemented:** Full 10 encounters, map (BUG-05/06 fixed), arena, BGM (`bgm_era2_rome.mp3`), card/relic. **Remaining:** Outdated path assertions in `verify_egypt_rome_campaigns.gd` (**Milestone 1**), skeletal rigs for `rim_*.glb`.

### Campaign 4 — Vikings: Scandinavia & North Sea (`vikings`, ~850–1014 AD)
1. **Identity:** Northern maritime bridge between Imperial Rome and Medieval Bohemia. Longship raiders, carved oak runestones, solar navigation crystals, stormy fjords.
2. **Environment & Atmosphere:** Deep glacial fjord channels, snow-dusted basalt cliffs, taiga pine groves, stave churches, moored dragon-prow longships, drifting snow/sea-spray weather, carved timber **Norse Mead-Hall** battle arena with round shields, wolf/raven banners, and glowing runestone pillars.
3. **Story & Progression:** 10 encounters (`VIK_01_BERGEN_FJORD` → `VIK_10_NIDAROS_BOSS`): Bergen Fjord → Sogne Crossing → Skald's Hall → Kattegat Strait → Runestone Thing → Auditor's Fog → Lindisfarne → Orkney Gale → Drakkar Watch → Nidaros Hall.
4. **Encounters & Boss:** **Bjorn the Ice-Oar** (`vikings_bjorn`), **Skald Erik the Boastful** (`vikings_skald_erik`), **Ulf Iron-Hide** (`vikings_ulf_berserker`), Auditor Vaelen, Boss **Jarl Astrid Storm-Cleaver** (`vikings_astrid_jarl`, `RUNESTONE_OATH`).
5. **Unique Mechanics:** **2 new rules:** `FJORD_RAID_TIDE` (2+ combo raids grant +22 chips & +5 Fl; lone card <12 pts pays -4 chill penalty) and `RUNESTONE_OATH` (odd rounds empower Leaves/Sevens +16 chips & +1 Shield; even rounds empower Aces +1.25× surge).
6. **Cards, Relics & Rewards:** **`SPEC_ERA_RUNE`** (*Runic Longship* — WILD: +28 Score, ×1.45 Surge, Rival +2 Draw & +1 Shield), **`REL_ERA_SUNSTONE`** (*Viking Sunstone* — 2+ Combos or 7/E plays grant +14 Score & +1 Shield on 7/E counter).
7. **Assets & Animations:** New `SPEC_ERA_RUNE.png` (`540×810`), `era_medallion_vikings.png` (`512×512`), `VikingCampaignWorldBuilder` 3D fjord diorama, Norse Mead-Hall 3D arena, living runestones (glow on events!), carved dragon cleats, rotating brass sunstone dial, drinking horn rest.
8. **Implemented vs Remaining:** **Before Milestone 1:** Globe pin & route stub only. **After Milestone 1:** Full playable 10-encounter campaign, 2 rules, 4 character rigs & motion profiles, 3D fjord map, bespoke arena, living table props, era card/relic + art, 10-locale strings. **Remaining post-M1:** Bespoke Norse soundtrack stem (uses `bgm_era3_bohemia.mp3` / `bgm_battle_epic.mp3` temporarily), bespoke sculpted Viking GLB character busts & longship/stave-hall regional GLB kits, Viking intro/win motion comics.

### Campaign 5 — Medieval Europe: Marco Polo, Prester John & Bohemia (`stredovek`, 1271–1357 AD)
1. **Identity:** Third Seal (`♥` Hearts / Prague Crown). Bohemian Alchemists' & Minters' Guild (`FAC_BOHEMIAN_GUILD`), Karlštejn Pact of 1357, Silk Road bridge toward Asia.
2. **Environment & Atmosphere:** Existing `44×28` Bohemian castle/village/bridge diorama + **Milestone 1** bespoke **Karlštejn Chapel** 3D arena (Gothic ribs, gilded tapestries, stone arches, wrought-iron sconces).
3. **Story & Progression:** 10 encounters (`STR_01` → `STR_10`), plus side contracts with Lord Barnabáš & Lady Zdislava. Future expansion hook inserts Silk Road / Marco Polo / Prester John nodes.
4. **Encounters & Boss:** Chevalier d'Orléans, Enrico of Venice, Sir Henry of Lipá, Lord Barnabáš, Lady Zdislava, Boss **King Charles IV** (`CROWN_DECREE`).
5. **Unique Mechanics:** `TOURNEY_CHIVALRY`, `FLORIN_BUYOUT`, `ALCHEMIST_TRANSMUTE`, `GUILD_CHARTER`, `IRON_JOUST`, `CROWN_DECREE`.
6. **Cards, Relics & Rewards:** `SPEC_ERA_GOLEM` (*Clay Golem of Prague*), `REL_ERA_ASTRONOMICAL` (*Orloj Gear*), `SPEC_GAMBLER`, `SPEC_MIRROR`, `SPEC_CROWN`.
7. **Assets & Animations:** Medieval GLB kits, `opp_stredovek.glb`, Karlštejn Chapel arena (**Milestone 1**), living folio stand, astrolabe calipers, Kutná Hora silver florin stack, royal wax seal.
8. **Implemented vs Remaining:** **Implemented:** 10 encounters, map, BGM (`bgm_era3_bohemia.mp3`), card/relic. **Remaining:** Milestone 1 adds bespoke arena & living props; post-M1: expand map to `172×118` quality, add Marco Polo / Prester John narrative encounters.

### Campaign 6 — Inca Empire: Andes & Machu Picchu (`inca`, ~1438–1490 AD)
1. **Identity:** Act II Western Branch. High-altitude sun-priest astronomers, golden terraced citadels, woven *quipu* knot records echoing temporal glitches.
2. **Environment & Atmosphere:** Cloud-wrapped terraced stone peaks, Intihuatana sundial ridge, condor thermals, woven rope bridges, golden-emerald mountain light.
3. **Story & Progression (Planned 10-node):** Sacred Valley Approach → Terraced Canal → Quipu Archive → Rope Bridge Trial → Cloud Gate Pact → Auditor Vaelen → Cusco Courtyard → Inti Observatory → High Condor Watch → Machu Picchu Sun Temple.
4. **Encounters & Boss:** Terrace Warden, Quipu Keeper, Bridge Runner, Boss **Sapa Capac Yupanqui**.
5. **Unique Mechanics (Planned):** `SOLAR_TERRACES` (consecutive matching suits escalate combo multiplier +0.15× per step up to +0.60×), `QUIPU_TALLY` (rewards alternating high/low ranks).
6. **Cards, Relics & Rewards (Planned):** `SPEC_ERA_INTI` (*Solar Terraces*), `REL_ERA_QUIPU` (*Golden Quipu*).
7. **Assets & Animations Required:** `inca_campaign_world_builder.gd`, terrace/bridge/Intihuatana GLB kits, `era_medallion_inca.png`, living sandstone sundial/quipu cord/gold llama table props.
8. **Implemented vs Remaining:** **Implemented:** Globe pin & route spec, `LivingTableConfig` table theme entry. **Remaining:** Encounters, rules, character rigs, 3D world, card/relic art, localization, bespoke BGM.

### Campaign 7 — Caribbean: Columbus & Piracy (`objavy`, 1492–1720 AD)
1. **Identity:** Fourth Seal (`♠` Leaves / Tempest Compass). Brethren of the Compass (`FAC_TEMPEST_BRETHREN`), storm navigation, mutiny, contraband.
2. **Environment & Atmosphere:** `PirateOceanMap3D` tropical archipelago + **Milestone 1** bespoke **Galleon Quarterdeck** 3D arena (dark-oak railings, rope bollards, swaying sailcloth & crimson pennants, ship lanterns, turquoise mist).
3. **Story & Progression:** 10 encounters (`OBJ_01` → `OBJ_10`), plus side contracts with Barnacle Bob and Quartermaster Squall. Future expansion hook adds Columbus 1492 crossing.
4. **Encounters & Boss:** Calico Jack, Black Sam, Commodore Norrington, Barnacle Bob, Boss **Pirate Queen Anne Bonny** (`PLUNDER`).
5. **Unique Mechanics:** `POWDER_KEG_FUSE`, `SHIFTING_WINDS`, `BROADSIDE_SALVO`, `SHED_FIRST`, `TEMPEST_COMBO_CONTRACT`, `PLUNDER`.
6. **Cards, Relics & Rewards:** `SPEC_ERA_KRAKEN` (*Abyssal Kraken*), `REL_ERA_COMPASS` (*Corsair's Astrolabe*), `SPEC_STORM`, `SPEC_PHOENIX`, `SPEC_JESTER`.
7. **Assets & Animations:** `opp_objavy.glb`, `PirateOceanMap3D`, Galleon Deck arena (**Milestone 1**), living gimbaled compass (spins on suit change!), coiled hemp cleat, brass spyglass, oak coaster.
8. **Implemented vs Remaining:** **Implemented:** 10 encounters, ocean map, BGM (`bgm_era4_pirates.mp3`), card/relic. **Remaining:** Milestone 1 adds bespoke arena & rotating compass living table; post-M1: Columbus 1492 prologue encounter & expanded port props.

### Campaign 8 — Feudal Japan: Samurai (`samurai`, ~1580–1635 AD)
1. **Identity:** Act II Eastern Branch. Mist-veiled mountain shrines near Kyoto, precision blade duels, lacquerware discipline, ancestral link to `japan_1945`.
2. **Environment & Atmosphere:** Vermilion torii paths, cherry blossom petals drifting in mountain fog, stone-walled *tenshu* castle courtyard, dark cedar & tatami dojo battle arena with shoji lantern screens.
3. **Story & Progression (Planned 10-node):** Lake Biwa Ferry → Bamboo Pass → Tea House Wager → Vermilion Gate → Shrine Garden → Auditor Vaelen → Castle Keep → Moonlight Bridge → Ronin Duel → Kyoto Sanctum.
4. **Encounters & Boss:** Shrine Guard, Tea Master, Ronin Blade, Boss **Daimyo Kageyama**.
5. **Unique Mechanics (Planned):** `IAIDO_COUNTER` (single high-precision plays that match both suit or defeat a penalty earn bonus cuts), `PETAL_CALM` (reduced hand size grants multiplier).
6. **Cards, Relics & Rewards (Planned):** `SPEC_ERA_KATANA` (*Iaido Strike*), `REL_ERA_TSUBA` (*Engraved Tsuba*).
7. **Assets & Animations Required:** `samurai_campaign_world_builder.gd`, torii/tenshu/sakura GLB kits, shoji dojo arena, living tea bowl/lacquer box/tsuba charm table props.
8. **Implemented vs Remaining:** **Implemented:** Globe pin & route spec, `LivingTableConfig` table theme entry. **Remaining:** Full playable content package (encounters, rules, rigs, art, map, BGM).

### Campaign 9 — Maori & Pacific: Aotearoa (`pacific`, ~1750–1790 AD)
1. **Identity:** Act II Eastern Branch finale. Oceanic starlight wayfinding, carved *waka* double-hulled canoes, volcanic fjords & coral atolls.
2. **Environment & Atmosphere:** Turquoise lagoon, basalt volcanic peaks, geothermal steam vents, carved wooden *wharenui* meeting house, star-map open ocean twilight.
3. **Story & Progression (Planned 10-node):** Outer Atoll → Starlight Reef → Geothermal Ridge → Carved Canoe Pier → Marae Counsel → Auditor Vaelen → Volcanic Pass → Southern Strait → Trade Breeze → Aotearoa Sanctuary.
4. **Encounters & Boss:** Reef Fisher, Canoe Carver, Star Apprentice, Boss **Navigator Tama-te-Rangi**.
5. **Unique Mechanics (Planned):** `STARLIGHT_CURRENT` (cycles cards between hand and deck with draw bonuses), `LOW_HAND_TIDE` (bonus multiplier at ≤3 cards in hand).
6. **Cards, Relics & Rewards (Planned):** `SPEC_ERA_WAKA` (*Starlight Wayfinder*), `REL_ERA_POUNAMU` (*Pounamu Hei-Tiki*).
7. **Assets & Animations Required:** `pacific_campaign_world_builder.gd`, waka/wharenui/volcanic GLB kits, carved timber coastal arena, living pounamu pendant/star-chart shell/driftwood lamp props.
8. **Implemented vs Remaining:** **Implemented:** Globe pin & route spec, `LivingTableConfig` table theme entry. **Remaining:** Full playable content package.

### Campaign 10 — Industrial Revolution: England (`england_industrial`, ~1830–1880 AD)
1. **Identity:** Act III gateway. Victorian brass, soot, steam-driven looms, iron bridges, and humanity's first mechanical precision chronometers.
2. **Environment & Atmosphere:** Gaslit cobblestone docks, red-brick chimney skylines, iron railway viaducts, warm amber fog, gear-and-glass Victorian clockwork hall battle arena.
3. **Story & Progression (Planned 10-node):** Thames Dock → Foundry Yard → Gaslight Alley → Rail Viaduct → Guild Exchange → Auditor Vaelen → Patent Office → Clocktower Gearhouse → Foghorn Pier → Grand Chronometer Hall.
4. **Encounters & Boss:** Boiler Foreman, Telegraph Clerk, Railway Baron, Boss **Chief Chronometer Engineer**.
5. **Unique Mechanics (Planned):** `STEAM_PRESSURE` (builds gauge each play; vents automatically at 4 charges for burst score), `CHRONO_TICK` (alternating odd/even gear bonuses).
6. **Cards, Relics & Rewards (Planned):** `SPEC_ERA_GEAR` (*Brass Flywheel*), `REL_ERA_POCKETWATCH` (*Escapement Watch*).
7. **Assets & Animations Required:** `industrial_campaign_world_builder.gd`, brick factory/bridge/clocktower GLB kits, brass clockwork hall arena, living pressure gauge/gas lamp/brass gear props.
8. **Implemented vs Remaining:** **Implemented:** Globe pin & route spec, `LivingTableConfig` table theme entry. **Remaining:** Full playable content package.

### Campaign 11 — Chicago: Prohibition (`prohibicia`, 1929 AD)
1. **Identity:** Fifth Seal (`TIME` Ink / Ouroboros Ledger). The Black Ledger Syndicate (`FAC_BLACK_LEDGER`), Art Deco speakeasies, brass vaults, high-stakes compounding debt.
2. **Environment & Atmosphere:** Legacy `44×28` rainy Chicago skyline/rail bridge diorama + **Milestone 1** bespoke **Art Deco Speakeasy** 3D arena (walnut pilasters, gold chevron frieze, frosted amber transoms, velvet drapes, vault wheel silhouette).
3. **Story & Progression:** 10 encounters (`PRO_01_BROOKLYN` → `PRO_10_PALM_ISLAND_BOSS`), including side contracts with Tommy "Two-Hats" McGinty and Auditor Vaelen.
4. **Encounters & Boss:** Frank Nitti, Jake Guzik, Warden Johnston, Tommy McGinty, Auditor Vaelen, Boss **Alfonso Capone** (`DON_RACKETEER`).
5. **Unique Mechanics:** `SPEAKEASY_CONTRABAND`, `SYNDICATE_CUT`, `DOUBLE_WAGER_STAKES`, `AUDITOR_INTEREST_TAX`, `CELLBLOCK_LOCKDOWN`, `DON_RACKETEER`.
6. **Cards, Relics & Rewards:** `SPEC_ERA_TOMMY` (*Syndicate Overdrive*), `REL_ERA_LEDGER` (*Black Ledger*), `SPEC_CHRONOS`, Final Seal unlocking `act_vi`.
7. **Assets & Animations:** Chicago GLB kits, `opp_prohibicia.glb`, Art Deco Speakeasy arena (**Milestone 1**), living emerald banker lamp, silver chronometer, poker chip stack, stamped ledger.
8. **Implemented vs Remaining:** **Implemented:** Full 10 encounters, map, BGM (`bgm_era5_chicago.mp3`), card/relic. **Remaining:** Milestone 1 adds bespoke arena & living props; post-M1: expand diorama scale to match Egypt/Rome.

### Campaign 12 — World War II: Japan (`japan_1945`, Summer 1945)
1. **Identity:** Solemn, respectful pre-atomic summer threshold along the Seto Inland Sea. Continuity with the Kyoto shrine lineage from Campaign 8 (`samurai`).
2. **Environment & Atmosphere:** Overcast dusk coastal cliffs, stone lantern path, quiet tide, wooden cedar watchtower pavilion, soft firefly/rain ambience — strictly restrained historical tone.
3. **Story & Progression (Planned 8–10 node):** Inland Ferry → Cedar Watchtower → Paper Lantern Shrine → Dusk Harbor → Old Archive → Quiet Courtyard → Cliffside Tea Room → **Shrine Keeper of the Eastern Line**.
4. **Encounters & Boss:** Harbor Pilot, Lantern Scribe, Archive Elder, Boss **Shrine Keeper of the Eastern Line**.
5. **Unique Mechanics (Planned):** `STILL_WATER` (quiet deliberate low-combo plays earn steady discipline bonus; protects HP against rush penalties), `PAPER_VOW` (sealed suit vows that double when honored).
6. **Cards, Relics & Rewards (Planned):** `SPEC_ERA_LANTERN` (*Paper Lantern Vow*), `REL_ERA_CRANE` (*Folded Paper Crane*).
7. **Assets & Animations Required:** `japan1945_campaign_world_builder.gd`, coastal shrine/lantern GLB kits, dusk pavilion arena, living folding crane/stone lantern/ink brush props.
8. **Implemented vs Remaining:** **Implemented:** Globe pin & route spec, `LivingTableConfig` table theme entry. **Remaining:** Full playable content package + sensitivity/historical review.

### Campaign 13 — Mountain-Top Observatory-Temple: Time Machine Epicenter (`usa_2027`, Finale)
1. **Identity:** **Aligned with `LIALO_LORE_CANON.md`:** The eccentric carved-stone mountain **Observatory-Temple** housing the tall (~2.5–3 m) upright mechanical chronometer console (stone plinth, riveted iron-brass casing, circular clock dial, toggle switches, side flywheel, manual pull-lever). Pure joyous climax of card rivalry — NO apocalypse.
2. **Environment & Atmosphere:** Jagged alpine mountain peak beneath starry engraved sky, arched dome slit, warm brass cage lamps, turning gear shadows, clockwork stone floor.
3. **Story & Progression (Planned Finale Gauntlet):** Terraced Stairway → Lens Workshop → Pendulum Hall → Brass Balcony → **The Chronometer Console Duel** (leads directly into `act_vi` Page Zero & 3 endings).
4. **Encounters & Boss:** Lens Grinder, Gear Keeper, **The Horologist / Architect of the Machine** (final rival playing echoing rules from earlier eras).
5. **Unique Mechanics (Planned):** `TEMPORAL_ECHO` (rotates era modifiers smoothly every 2 rounds, echoing every table rule the player mastered across Chapters 1–12), `LEVER_RESET` (one-time per match hand/suit rewind).
6. **Cards, Relics & Rewards (Planned):** `SPEC_ERA_CHRONOMETER` (*Manual Pull-Lever*), `REL_ERA_PENDULUM` (*Brass Pendulum*), Chapter 1 Finale Clear + Chapter 2+ unlock hook.
7. **Assets & Animations Required:** `observatory_world_builder.gd`, upright chronometer console GLB (strictly faithful to Panel 4/5 silhouette!), domed stone arena, living brass gear/lens/toggle switch table props.
8. **Implemented vs Remaining:** **Implemented:** Globe pin & route spec, `LivingTableConfig` table theme entry, canonical Panel 3/4/5 comic art! **Remaining:** Playable finale arena, upright console GLB, gauntlet encounters, rewards, endings hook.

---

## 3. Recommended Production Sequence After Milestone 1

1. **Milestone 1 (This Execution):** `LivingTableDirector` + 4 bespoke arenas (`vikings`, `stredovek`, `objavy`, `prohibicia`) + **full playable `vikings` campaign** + `pravek_ua` signature card/relic + animation overhaul + draw-call & globe primitive optimization.
2. **Milestone 2:** **Inca Empire (`inca`)** + **Samurai (`samurai`)** (the two Act II branching openers) with dedicated 3D dioramas & arenas.
3. **Milestone 3:** **Maori & Pacific (`pacific`)** + **Industrial England (`england_industrial`)** (completing Act II & Act III bridge) + Marco Polo / Columbus expansion stops inside `stredovek` & `objavy`.
4. **Milestone 4:** **Japan 1945 (`japan_1945`)** + **Observatory-Temple Finale (`usa_2027`)** + Chapter 2+ loop + bespoke composer BGM stems across all eras.
