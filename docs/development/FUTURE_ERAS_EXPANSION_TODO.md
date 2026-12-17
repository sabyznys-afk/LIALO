# LIALO — 13-Era Master Storyline & Expansion Roadmap (Chapter 1+)

> **Gate / Precondition:** Keep the currently playable 5 eras (`antika`, `rim`, `stredovek`, `objavy`, `prohibicia`) and `act_vi` rock-solid. Expand sequentially into the full **Chapter 1 (13 Eras, 15,000 BC → 2027 AD)** and *Battle Cats*-style **Chapter 2+** loops.
>
> **Core Storyline Rules:**
> - **2027 Time Machine Fracture:** A failed 2027 US Time Machine experiment freezes the player's personal time; cards are their only anchor, and reaching **America 2027** is their sole objective.
> - **Era Guardians Rule:** Bosses/rulers are **guardians of their era**, **NOT** abusers/exploiters of time anomalies.
> - **Presentation:** Anime-style animated cutscenes with **spoken voiceover and subtitles** (no wall-of-text story dumps).

## Chapter 1 Master Sequence (Act I–III + Finale)

1. `pravek_ua` — **Prehistory: Ukraine (Mammoth Steppe / Mezin)** `~15,000 BC` *(New)*
2. `antika` — **Ancient Egypt** `~1279–1213 BC` *(Implemented)*
3. `rim` — **Imperial Rome** `49–44 BC` *(Implemented)*
4. `vikings` — **Vikings: Scandinavia & North Sea** `~850–1014 AD` *(Act I Bridge — below)*
5. `stredovek` — **Medieval Europe: Marco Polo, Prester John & Bohemia** `1271–1357 AD` *(Implemented + Marco Polo / Prester John expansion)*
6. `inca` — **Inca Empire: Andes & Machu Picchu** `~1438–1490 AD` *(Act II Western Branch — below)*
7. `objavy` — **Caribbean: Columbus & Piracy** `1492–1720 AD` *(Implemented + Columbus 1492 hook)*
8. `samurai` — **Feudal Japan: Samurai** `~1580–1635 AD` *(Act II Eastern Branch — below)*
9. `pacific` — **Maori & Pacific: Polynesia / Aotearoa** `~1750–1790 AD` *(Act II Eastern Branch — below)*
10. `england_industrial` — **Industrial Revolution: England** `~1830–1880 AD` *(New — Act III)*
11. `prohibicia` — **Chicago Prohibition** `1929 AD` *(Implemented — Act III)*
12. `japan_1945` — **World War II: Japan (Pre-Atomic Summer)** `Summer 1945` *(New — Act III, respectful historical tone)*
13. `usa_2027` — **America 2027: Time Machine Epicenter** `2027 AD` *(New — Chapter 1 Finale)*

---

## 1. Vikings (Scandinavia / North Sea)
- **Coordinates:** `~60.4°N, 5.3°E` (Western Norway / North Sea fjords)
- **Environment & Landmarks:** Deep glacial fjords, carved dragon-prow longships, timber stave churches, runestones, snow-dusted coastal cliffs.
- **Boss Concept:** *Jarl Astrid Storm-Cleaver* — tactical raid commander who rewards aggressive multi-card slams and punishes passive hoarding.
- **1 Era Power Card:** `SPEC_ERA_RUNE` (*Runic Longship* / *Odin's Wake* — force-draws or shifts suit on storm/combo chains).
- **1 Era Relic:** `REL_ERA_SUNSTONE` (*Viking Sunstone* — passive suit-peek / draw-mitigation bonus once per round).
- **TODO:**
  - [ ] Globe pin, regional 2.5D/3D diorama (`viking_campaign_world_builder.gd`), and custom terrain/water shaders
  - [ ] 4 campaign stops + faction perks + 2.5D character rigs (`768×1024` 4-layer cutouts)
  - [ ] `SPEC_ERA_RUNE` card art + `REL_ERA_SUNSTONE` relic + `LialoI18n` (10 locales)

---

## 2. Samurai (Feudal Japan)
- **Coordinates:** `~35.0°N, 135.8°E` (Kyoto / Lake Biwa highlands)
- **Environment & Landmarks:** Mist-veiled mountain shrines, vermilion torii gates, cherry blossom groves, stone-walled tenshu castles.
- **Boss Concept:** *Daimyo Kageyama* — disciplined duelist focused on precision timing, counter-plays, and high-value single-turn finishers.
- **1 Era Power Card:** `SPEC_ERA_KATANA` (*Iaido Strike* — cuts active penalty stack or slices opponent hand advantage).
- **1 Era Relic:** `REL_ERA_TSUBA` (*Engraved Tsuba* — defensive guard bonus on Ace/Seven counter-plays).
- **TODO:**
  - [ ] Globe pin, regional 2.5D/3D diorama (`samurai_campaign_world_builder.gd`), and sakura/mist atmosphere
  - [ ] 4 campaign stops + faction perks + 2.5D character rigs (`768×1024` 4-layer cutouts)
  - [ ] `SPEC_ERA_KATANA` card art + `REL_ERA_TSUBA` relic + `LialoI18n` (10 locales)

---

## 3. Maori / Pacific (Polynesia / Aotearoa)
- **Coordinates:** `~38.1°S, 176.2°E` (Rotorua / Bay of Plenty, Aotearoa)
- **Environment & Landmarks:** Volcanic islands, turquoise coral atolls, carved double-hulled waka canoes, geothermal vents, meeting-house carvings.
- **Boss Concept:** *Navigator Tama-te-Rangi* — oceanic wayfinder who manipulates turn tempo, suit currents, and hand rotation.
- **1 Era Power Card:** `SPEC_ERA_WAKA` (*Starlight Wayfinder* — steers suit and swaps/cycles hand cards across the table).
- **1 Era Relic:** `REL_ERA_POUNAMU` (*Pounamu Hei-Tiki* — tide-turning Florin/score multiplier when playing from low hand count).
- **TODO:**
  - [ ] Globe pin, regional 2.5D/3D diorama (`pacific_campaign_world_builder.gd`), and volcanic/atoll water shaders
  - [ ] 4 campaign stops + faction perks + 2.5D character rigs (`768×1024` 4-layer cutouts)
  - [ ] `SPEC_ERA_WAKA` card art + `REL_ERA_POUNAMU` relic + `LialoI18n` (10 locales)

---

## 4. Inca Empire (Andes / Machu Picchu)
- **Coordinates:** `~13.16°S, 72.54°W` (Sacred Valley / Machu Picchu, Peru)
- **Environment & Landmarks:** Cloud-wrapped mountain agricultural terraces, golden Intihuatana sun temples, woven suspension stone bridges, terraced citadels.
- **Boss Concept:** *Sapa Capac Yupanqui* — high-altitude sun-priest strategist who builds escalating golden combo chains and tribute pressure.
- **1 Era Power Card:** `SPEC_ERA_INTI` (*Solar Terraces* — amplifies combo-slam point scaling and grants draw momentum).
- **1 Era Relic:** `REL_ERA_QUIPU` (*Golden Quipu* — tracks consecutive suit/rank chains for escalating Florin & score rewards).
- **TODO:**
  - [ ] Globe pin, regional 2.5D/3D diorama (`inca_campaign_world_builder.gd`), and high-altitude cloud/terrace shaders
  - [ ] 4 campaign stops + faction perks + 2.5D character rigs (`768×1024` 4-layer cutouts)
  - [ ] `SPEC_ERA_INTI` card art + `REL_ERA_QUIPU` relic + `LialoI18n` (10 locales)


---

## 5. Prehistory: Ukraine (Mammoth Steppe / Mezin, ~15,000 BC)
- **Coordinates:** `~51.8°N, 33.1°E` (Mezin / Desna River Mammoth Steppe, Ukraine)
- **Environment & Landmarks:** Snow-swept glacial steppe, mammoth-bone huts, flint-knapping hearths, aurora-lit winter skies.
- **Guardian Concept:** *Elder Bone-Carver* — tribal keeper who carves the first matching-mark bone tiles; guards the earliest temporal landing site without exploiting the anomaly.
- **Story Hook:** Opening 15s anime cutscene lands the player and 2027 particles here first.
- **TODO:**
  - [ ] Globe pin, steppe diorama, mammoth-bone landmarks, bone-carved card encounter rule, voiced/subtitled anime intro cutscene

---

## 6. Industrial Revolution: England (~1830–1880 AD)
- **Coordinates:** `~51.5°N, 0.1°W` (London / Manchester Steamworks, England)
- **Environment & Landmarks:** Soot-and-brass Victorian factories, iron railway bridges, gaslit cobblestone docks, giant clockwork chronometers.
- **Guardian Concept:** *Chief Chronometer Engineer* — guards the industrial threshold where humanity first attempts to measure and gear-drive time.
- **TODO:**
  - [ ] Globe pin, Victorian steam/gear diorama, chronometer encounter modifier, 2.5D/3D guardian & voiced/subtitled intro

---

## 7. World War II: Japan (Summer 1945 — Pre-Atomic)
- **Coordinates:** `~34.4°N, 132.5°E` (Seto Inland Sea / Hiroshima-Nagasaki threshold, Japan)
- **Environment & Landmarks:** Quiet coastal watchtowers, lantern-lit shrines, overcast summer sea, solemn pre-storm atmosphere.
- **Guardian Concept:** *Shrine Keeper of the Eastern Line* — tied to the same Kyoto shrine lineage as Era #8 (`samurai`); guards the final wartime threshold with quiet historical gravity.
- **TODO:**
  - [ ] Globe pin, solemn coastal shrine diorama, respectful mini-lore voiced/subtitled cutscene

---

## 8. Finale: America 2027 (Time Machine Epicenter)
- **Coordinates:** `~37.4°N, 122.1°W` (US Research Facility / 2027 Epicenter)
- **Environment & Landmarks:** Fractured 2027 laboratory ring suspended over the Eternal Table, linking directly to the Sixth Locked Door (`act_vi`).
- **Guardian / Final Boss Concept:** *Architect of the 2027 Machine* — final duel deciding whether to restart normal time (**Dawn**) or claim the Eternal Table (**Throne**).
- **TODO:**
  - [ ] Globe pin, 2027 laboratory finale arena, Chapter 1 ending cutscene + Chapter 2+ (*Battle Cats*-style) unlock hook
