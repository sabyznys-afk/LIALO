# LIALO — Plán 3D assetů a plně 3D postav (200 kreditů + free Nano Banana reference)

> [!IMPORTANT]
> **KLÍČOVÁ ZÁSADA:**
> Všechny postavy ve hře **MUSÍ být plně 3D modely (`.glb`)**, nikoli 2D/2.5D obrázkové výřezy.
> Tváře se vygenerují **zdarma (0 kreditů) v Nano Banana** jako výtvarná reference pro předělání anatomie a tvarů v Blenderu 5.3 tak, aby výsledné 3D postavy vypadaly výrazně a proporčně správně.

---

## 1. Fáze 0 — Free reference tváří v Nano Banana (0 kreditů)

- Pro každou klíčovou postavu vygenerovat čistý **čelný (front) a 3/4 portrétní referenční list tváře a siluety hlavy** ve stylu **Central European Woodcut Renaissance**:
  - Černý řezaný konturový inkoust `#120D08`, teplé kvašové tóny, aged parchment paleta, bez jakéhokoli AI pseudo-textu.
- Dvojí využití těchto bezplatných referencí:
  1. **Vstupní podklad pro Image-to-3D** generování tam, kde pomáhá přesné zaměření podoby.
  2. **Modelovací a sochařský podklad v Blenderu 5.3** (background image plane) pro manuální přemodelování tvaru lebky, lícních kostí, nosu, očí, vousů a pokrývek hlavy.

---

## 2. Rozpočet 200 kreditů (Krea 3D / Rodin V2.5 Fast, ~10–15 cr / model)

### Track A — Plně 3D hrdinské postavy (120 kreditů, 8 × 15 cr)
1. `theodoric` — Magister Theodoric (mentor / hráčská postava) — **15 cr**
2. `antika_ramesses` — Faraon Ramesse II. (Egypt Boss) — **15 cr**
3. `antika_khaemwaset` — Khaemwaset (Egypt rival) — **15 cr**
4. `antika_hypatia` — Hypatia z Alexandrie (Egypt rival) — **15 cr**
5. `rim_caesar` — Julius Caesar (Řím Boss) — **15 cr**
6. `rim_flavius` — Flavius / římský prefekt (Řím rival) — **15 cr**
7. `stredovek_karel` — Karel IV. / český panovník (Čechy Boss) — **15 cr**
8. `prohibicia_capone` — Al Capone (Chicago Boss) — **15 cr**

*(Zbývající postavy vzniknou s nulovými kreditovými náklady — **0 cr** — jako přeproporcované Blender 5.3 varianty na sdílené 3D topologii s unikátními pokrývkami hlavy, vousy, rekvizitami a tvářemi přemodelovanými podle free Nano Banana referencí.)*

### Track B — 3D dominanty pro globus a kampaně Egypt/Řím (65 kreditů, 5 hero assetů)
1. Římské Koloseum (`globe_landmark_colosseum_krea3d.glb` + Řím kampaň) — **15 cr**
2. Velká Sfinga & Karnacký pylon (`egypt_sphinx_pylon_krea3d.glb`) — **15 cr**
3. Římský Pantheon & vítězný oblouk (`rome_pantheon_krea3d.glb`) — **15 cr**
4. Pražský hrad / gotická katedrála (`globe_landmark_prague_krea3d.glb`) — **10 cr**
5. Detailní alpský masiv & pouštní skalní monument pro globus (`globe_mtn_hero_krea3d.glb`) — **10 cr**

### Track C — Rezerva na opravy / regeneraci (15 kreditů)
- **15 cr** vyhrazeno na 1–2 opravné regenerace v případě, že některý vygenerovaný 3D model neprojde kontrolou anatomie obličeje nebo siluety.

**Celkový rozpočet:** `120 + 65 + 15 = 200 kreditů`.

---

## 3. Blender 5.3 Post-Processing & Rigging Pipeline (0 kreditů)

1. Načtení Nano Banana referencí tváří jako pohledového pozadí (front + 3/4) v Blenderu 5.3.
2. Přemodelování a vyčištění geometrie (Sculpt / Proportional Edit): srovnání proporcí hlavy, nosu, očních důlků, brady, ramen a siluety kostýmu.
3. Optimalizace pro OpenGL 3.3 (`GL Compatibility`):
   - **Postavy:** rozpočet `4 000–8 000` trojúhelníků na postavu.
   - **Dominanty:** rozpočet `2 500–6 000` trojúhelníků na model.
   - Čisté UV mapování, přepočítané hladké normály, bez degenerovaných trojúhelníků.
4. Oddělení hierarchických uzlů/pivotů (`head`, `torso`, `left_arm`, `right_arm` / rekvizita), aby postavy v `CharacterRig3D` podporovaly plynulé idle dýchání, přemýšlení i reakční údery bez deformace kartonových ploch.
5. Export do `.glb` do `assets/models/characters_3d/` a `assets/models/globe_diorama/`.

---

## 4. Integrace v Godotu 4.7.2 (OpenGL 3.3)

- **Plně 3D postavy:**
  - Napojení true-3D `.glb` meshů v `scripts/battle/character_rig_3d.gd` (`CharacterRig3D`) a `scripts/battle_table_3d.gd` tak, aby nahradily 2D obrázkové výřezy v soubojích.
  - Sjednocené dřevorytné a kvašové stínování přes `shaders/character_3d_woodcut_gouache.gdshader` a kaligrafické linky přes `shaders/handdrawn_outline_3d.gdshader`.
- **3D dominanty na globusu a v kampaních:**
  - Napojení nových dominant v `scripts/world/globe_surface_diorama_3d.gd`, `scripts/world/egypt_campaign_world_builder.gd` a `scripts/world/rome_campaign_world_builder.gd`.

---

## 5. Ověřovací brány před uzavřením realizace

1. **Asset & Anti-AI brána:**
   - Blender `asset-gate` audit (počty trojúhelníků, UV pokrytí, reálné měřítko, 0 obrácených normál).
   - Manuální kontrola Anti-AI Visual Authenticity (tváře bez artefaktů, správné proporce prstů/očí/hlav, nulový pseudo-text).
2. **Headless regrese v Godotu:**
   - `tools/verify_characters_e3_gpu.gd`
   - `tools/verify_v050_character_state.gd`
   - `tools/verify_egypt_rome_campaigns.gd`
   - `tools/verify_premium_planet_globe.gd`
   - `python tools/verify_i18n.py --require-all-10`
   - `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`
3. **OpenGL 3.3 GPU vizuální kontrola:**
   - Pořízení a kontrola screenshotů (`1366×768` a `1920×1080`) v reálném souboji (3D postavy u stolu) i na globusu / v Egyptě / v Římě přes `read_file`.
