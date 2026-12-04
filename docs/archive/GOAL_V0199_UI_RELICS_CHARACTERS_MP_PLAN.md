# LIALO v0.199 — Master `/goal` Plan: UI/HUD & Světlo, Oprava 3D Relikvií, MP Lobby 2.0, Rework Postav & Filmové Tempo

> **Stav:** Schválený plán po `/grill-me` (připraveno pro realizaci přes `/goal` nebo `/teamwork`).  
> **Zdroj:** 11 uživatelských bodů + 11 anotovaných screenshotů + 4 uzamčená architektonická rozhodnutí (A1–A4).  
> **4 Pilíře v0.199:**
> 1. **Čisté a čitelné UI bez šumu** — opravené bannery Power karet, sjednocený Heart+Shield odznak, framed Spirko pop-up s `[✕]`, snížený Turn banner, utlumené středové světlo & enchant glint.
> 2. **Vodotěsné 3D Relikvie & Kreslený 3D Styl** — trvalá oprava spár v `add_rounded_box()`, výrazný 24k zlatý pohár (`TRELIC_BLOOD_SEAL`) bez modálu `3D Inspect`, kompletní rework zvonu (`TRELIC_SOUL_BELL`), bezespárový monolith (`TRELIC_STAR_BOW`) a organický dřevorytový 3D styl (`Ash Phoenix` + item-mounted VFX).
> 3. **Multiplayer Lobby 2.0 (Liar's Bar / Balatro styl)** — okamžitě pochopitelný 2-krokový flow bez přehlcených záložek.
> 4. **Hybridní 3D+Kreslené Postavy & ~1.6× Filmové Tempo** — kompletní rework všech hráčových i rivalových postav napříč 5 érami + čitelné pomalejší tempo a plynulý zoom kamery na každou aktivní schopnost a nabití Štítu.

---

## Uzamčená rozhodnutí z `/grill-me` (A1–A4)

| Rozhodnutí | Zvolená varianta | Dopad na implementaci |
|---|---|---|
| **A1 — Styl postav & organických 3D tvorů** | **Hybrid 3D + Kresba** | Proporční vymodelované 3D tělo, plášť a kloubové 3D ruce držící karty + matný dřevorytový ink-crosshatch shader (`handdrawn_relic_3d.gdshader`, 0 plastových koulí) + expresivní hlavy s animací očí a výrazů. |
| **A2 — MP Lobby layout** | **Čistý 2-krokový flow** (*Liar's Bar / Balatro*) | **Krok 1:** 3 velké karty (`QUICK PLAY`, `CREATE ROOM`, `JOIN CODE`) + kompaktní výběr balíčku (`⚙ Advanced` jen v malém popoveru). **Krok 2:** 4-místný stůl (4 karty hráčů, 1 kopírovatelný kód, 3 inline přepínače pravidel, chat, obří `READY / START` + `LEAVE`). |
| **A3 — Tempo hry & Zoom na schopnosti/štít** | **~1.6× pomalejší filmové tempo + zoom na vše aktivní i štít** | Globální `PACING_SCALE := 1.60` + plynulý camera zoom-in (`-6°` až `-9.5°` FOV + focus pan) při **každé aktivaci schopnosti** i při **každém nabití Rytířského štítu (`+1/3`, `+2/3`, `3/3 FORGED!`)**. |
| **A4 — Pořadí fází** | **Fáze 1 → Fáze 2 → Fáze 3 → Fáze 4** | 1. Rychlé UI/HUD/světlo/glint opravy → 2. Geometrie relikvií, Zlatý pohár, Rework Zvonu & 3D detaily → 3. MP Lobby 2.0 → 4. Rework postav & Filmové tempo/zoom. |

---

## Fáze 1 — Rychlé UI, HUD, Osvětlení & Enchant Glint Opravy (Body #1, #2b, #5, #6, #7, #9, #10)

### 1.1 Texty na Power Kartách & Zarovnání Paty Karty (Bod #1)
- **Problém ze screenu:** Na ilustracích Power karet v Arzenálu i Deck Builderu jsou prázdný barevný banner pro název i prázdný hnědý štítek dole, zatímco štítek `Unlocked (MP Ready)` a zdroj (`Antiquity • High Scribe (or Shop)`) přetékají přes spodní okraj karty a kazí zarovnání mřížky.
- **Dotčené soubory:**
  - `scripts/downpour_root.gd` (sekce `Arsenal`, řádky ~2577–2835)
  - `scripts/ui/deck_builder_panel.gd` (`_build_step_2_power_cards`, řádky ~1005–1095)
  - `scripts/battle_table_3d.gd` / generátor 3D líce Power karty (`card_3d` / texture overlay)
- **Přesné změny:**
  1. Do horního barevného banneru přímo uvnitř rámu Power karty (`~72–82 %` výšky textury karty) vykreslit **lokalizovaný název karty** s inkoustovým obrysem a dynamickým auto-fitem velikosti písma (`font_size` zmenšit jen při delším názvu, aby nikdy nevyjel ze stuhy).
  2. Do spodní menší hnědé plaketky (`~86–92 %` výšky) vykreslit **stručnou hodnotu / efekt** (např. `+X pts / Drain`).
  3. Štítek `Unlocked (MP Ready)` / `Zamčeno` + zdroj (`unlock_source`) přesunout do **samostatného pevně dimenzovaného footer bloku POD kartou** uvnitř `VBoxContainer` buňky, zvětšit `custom_minimum_size.y` buňky v Arzenálu a zapnout `clip_text` / max 2 řádky se stálou výškou, aby všechny karty v řádku lícovaly.

### 1.2 Odstranění modálu `3D Inspect` (Bod #2b)
- **Problém:** Modální okno `3D Inspect` je nadbytečné — relikvie se už plynule otáčejí přímo v živém 3D `SubViewport` v každé dlaždici.
- **Dotčené soubory:**
  - `scripts/downpour_root.gd` (řádky ~3035–3050: odstranit větev otevírající `relic_inspect_3d`; kliknutí na relikvii otevře standardní `collection_detail_modal`)
  - `scripts/ui/deck_builder_panel.gd` (řádky 18, 74, 533–555, 1460–1466: odstranit `RELIC_INSPECT_PATH`, `_relic_inspect`, `_ensure_relic_inspect`, `_open_relic_inspect` a tlačítko `insp_btn` s tooltipem `"Inspect 3D Relic"`)
  - `scripts/battle_table_3d.gd` (řádky 36, 203: odstranit nepoužívané reference na `RelicInspect3D`)
  - `scripts/ui/relic_inspect_3d.gd` (vyřadit / smazat po ověření, že na něj nevede žádný `preload`/`load`)
- **Zachovat:** Živý rotující 3D `SubViewport` náhled přímo v dlaždici Arzenálu a Step 4 Deck Builderu.

### 1.3 `SPIRKO'S TIP` jako Rámované Pop-up Okno s Křížkem `[✕]` (Bod #5)
- **Problém ze screenu:** Text `SPIRKO'S TIP — GRAND SEAL SHIELD-PIERCE` plave bez pozadí příliš nízko přes meč, ampulku a stůl.
- **Dotčené soubory:** `scripts/battle_table_3d.gd` (HUD builder + `_check_campaign_micro_tutorial`, řádky ~9879–9897).
- **Přesné změny:**
  1. Oddělit Spirko Tipy od surového plovoucího `_flash_turn_toast()`.
  2. Vytvořit samostatný `spirko_tip_popup: PanelContainer` ukotvený vysoko u horního okraje obrazovky (`anchor_top = 0.0`, `offset_top = 18`, šířka `~560–640 px`, centrovaný).
  3. Styl: tmavý ořechový podklad se zlatým dřevorytovým rámečkem, ikonka/odznak `SPIRKO'S TIP`, čitelný zalamovaný text, a v pravém horním rohu výrazné tlačítko **`[✕]`** (zavře se i klávesou `Esc`; volitelně jemný auto-dismiss až po odehrání tahu, nikdy však nepřekrývá střed stolu, meč ani ampulku).

### 1.4 Sjednocený Odznak Srdce + Rytířský Štít pod Srdcem (Bod #6)
- **Problém ze screenu:** Kolem hráčova Srdce obíhá zlatý kruhový indikátor nabíjení a Štít (`0/3`) sedí odtrženě vedle Srdce vpravo bez společného rámu.
- **Dotčené soubory:** `scripts/heartbeat_hp_display.gd` a `scripts/battle_table_3d.gd` (volání `set_hp_with_status` / `trigger_shield_charge_pulse` na řádcích 777, 7595, 11151, 13594–13610).
- **Přesné změny:**
  1. Z `scripts/heartbeat_hp_display.gd` úplně odstranit kreslení/shader kruhového indikátoru nabíjení kolem Srdce.
  2. Přesunout 3-dílný Rytířský Štít + počítadlo `X/3` **přímo POD Srdce a řádek `10/10`** do vertikálního stacku.
  3. Rozšířit tmavě zlatě lemované pozadí Srdce tak, aby plynule obepínalo **Srdce i Štít dohromady jako jeden ucelený erbovní odznak** (HUD karta).
  4. Zachovat vizuální pulz jednotlivých segmentů štítu přímo na ikoně štítu pod srdcem.

### 1.5 Posun Bloku `TURN / YOUR TURN / Cards & Gold` Níž (Bod #7)
- **Problém ze screenu:** Spodní levý klastr (`TURN: 31s` pill, velký nápis `YOUR TURN` a `Cards: 5 • 2525`) leží zbytečně vysoko nad spodním okrajem.
- **Dotčené soubory:** `scripts/battle_table_3d.gd` (`turn_banner_grp` řádky 8085–8130, `turn_timer_pill` řádky 8132–8165, a spodní `Cards / Gold` panel).
- **Přesné změny:** Snížit `offset_top`/`offset_bottom` celého spodního levého bloku o `~55–75 px` směrem ke spodní hraně obrazovky a zkontrolovat rozestupy při `1280×720`, `1920×1080` a `2560×1440`, aby nikdy nekolidoval s vějířem karet v ruce ani se sjednoceným odznakem Srdce+Štít.

### 1.6 Snížení Světla a Přepáleného Jasu na Středu Stolu (Bod #9)
- **Problém ze screenu:** Střed stolu a odkládací balíček (např. *GUILD +60* Král) jsou přesvícené jasnou žlutou září a zaniká kontrast karet i stolních detailů.
- **Dotčené soubory:** `scripts/battle_table_3d.gd` (`table_spot_light` řádky 1335–1344 a 2917–2922) + `scripts/tavern_scene_builder.gd` (stropní/hlavní světla nad stolem).
- **Přesné změny:**
  1. Snížit základní `table_spot_light.light_energy` z `1.65` (a stropu `2.4`) na **`0.92–1.05`** (a strop při flare max **`1.30`**), změkčit `spot_angle_attenuation` a posunout `light_color` k teplejší přirozené svíčkové barvě bez žlutého přepalu.
  2. Utlumit emisivní záři kruhu aktivní karty / odkládací hromádky uprostřed stolu a zkontrolovat `Environment` glow/tonemap expozici.

### 1.7 Výrazné Utlumení Enchant Glintu Karet (Bod #10)
- **Problém ze screenu:** MAGE i KNIGHT enchant glint je příliš silný — zakrývá kresbu, přepaluje okraje a splývá s okolním světlem.
- **Dotčené soubory:** `shaders/card_fx.gdshader` (řádky 118–199).
- **Přesné úpravy parametrů v `card_fx.gdshader`:**
  - **MAGE (`edition_id == 1`, ř. 139–144):** Snížit `border_glow`, `circle_glow` a `fresnel` příspěvek do `fx_emit` o **65–70 %**; centrový mix na `base` udržet maximálně na `0.04–0.07`, aby perokresba karty zůstala 100% ostrá.
  - **KNIGHT (`edition_id == 2`, ř. 166–170):** Snížit ocelový závoj přes střed ilustrace (`plate_frame` vliv na vnitřek karty) a ztlumit `spec_sweep` + `fx_emit` o **65 %**.
  - **MERCHANT (`edition_id == 3`, ř. 181):** Snížit zlaté `fx_emit` o **~60 %**.
  - **THIEF (`edition_id == 4`, ř. 191):** Snížit zelený/karmínový `fx_emit` o **~55 %**.
  - **Hover & Playable rim (ř. 197–198):** Zjemnit `playable` zlatý okraj z `0.12` na `~0.05` a `hover_glow` ztlumit o `~40 %`.

---

## Fáze 2 — Geometrie Relikvií, Zlatý Pohár, Rework Zvonu & Kreslený 3D Styl (Body #2a, #3, #4)

### 2.1 Trvalá Oprava Spár u Hran v `add_rounded_box()` (Bod #4a)
- **Kořenová příčina (ověřena v `tools/generate_all_handdrawn_relics.py`, ř. 325–327):**
  ```python
  ex = cx - (max(-0.85, min(0.85, cx)) if abs(fn[0]) < 0.5 else 0.0)
  ```
  Protože 6 stěn krychle počítá vektor zkosení rozdílně pro osu normály (`abs(fn[i]) < 0.5`), sousední stěny nemají na sdílené hraně shodné pozice vrcholů. Mezi stěnami vznikají mezery a shader `handdrawn_outline_3d.gdshader` (`cull_front`) skrz ně vykresluje tlusté černé praskliny — přesně jak je vidět na podstavci `TRELIC_STAR_BOW` i na dřevěném sloupku `TRELIC_SOUL_BELL`.
- **Dotčené soubory:** `tools/generate_all_handdrawn_relics.py` (ř. 278–343), `tools/generate_tankard_relic.py` (`validate_mesh_winding_and_uvs`).
- **Přesné změny:**
  1. Nahradit výpočet v `add_rounded_box()` plně symetrickou, na směru stěny nezávislou projekcí zaobleného kvádru (každý bod na rozhraní dvou stěn dává **matematicky identický** `(px, py, pz)` a sdílenou normálu).
  2. Do `validate_mesh_winding_and_uvs()` přidat automatický **Edge-Seam & Watertight Test** (každá neokrajová hrana musí mít spárovaný protějšek v toleranci `< 1e-5`, pokud nejde o úmyslnou dutinu — všechny uzavřené bloky/podstavce musí mít `0` otevřených hran).
  3. Po opravě přegenerovat všechny `.glb` relikvií i 3D Power hero modely využívající `add_rounded_box`.

### 2.2 `TRELIC_BLOOD_SEAL` (Crimson Blood Goblet) — Bohaté 24k Zlato & Větší Detaily (Bod #2a)
- **Problém ze screenu:** Kalich působí vybledle béžovo-šedě místo bohatého zlata a detaily (rubíny, reliéf, stopka) jsou příliš drobné.
- **Dotčené soubory:** `tools/generate_all_handdrawn_relics.py` (`build_trelic_blood_seal`, ř. 853).
- **Přesné změny:**
  1. Přebarvit texturu kalichu na **syté leštěné 24k zlato** s ručně inkovaným dřevorytovým stínováním a hlubší normálovou mapou (`normal_tex`).
  2. **Zvětšit zlaté detaily:** výrazná vystouplá svislá gotická žebra po obvodu číše, robustní reliéfní uzel (knop) na stopce, široká tvarovaná korunková obruba horního lemu a větší tepané zlaté kleštiny kolem jasně rudých rubínů + pečetní vosk se zlatým okrajem.
  3. Zachovat dynamickou hladinu šplouchající krve a padající 3D kapky.

### 2.3 `TRELIC_SOUL_BELL` (Graveyard Toll Bell) — Kompletní Rework Modelu & Textury (Bod #3)
- **Problém ze screenu:** Dřevěná konstrukce šibenice vypadá rozlomeně se svislou černou štěrbinou uprostřed a textura zvonu má rozbité ploché vodorovné pruhy.
- **Dotčené soubory:** `tools/generate_all_handdrawn_relics.py` (`build_trelic_soul_bell`, ř. 1064).
- **Přesné změny (rework od nuly):**
  1. **Nová dřevěná konstrukce:** jeden pevný masivní dubový sloupek (vytvořený novým bezespárovým `add_rounded_box()`), masivní horní příčné břevno (yoke), úhlopříčná tesařská vzpěra a kované železné objímky s nýtky + základnový sokl — nulové zdvojené sloupky a nulové černé mezery.
  2. **Nový model zvonu:** silnostěnný gotický odlévaný zvon se zdobeným horním závěsným okem (crown/canons), reliéfními prstenci a nápisovým pásem, viditelným závěsným srdcem (clapper) uvnitř a jemným spektrálním tyrkysovým efektem ze zvonu.
  3. **Nová 1024px woodcut textura + normal mapa:** zvětralý litý bronz se zelenavou měděnkou (verdigris) a ruční dřevorytovou šrafurou místo pruhovaných artefaktů.

### 2.4 `TRELIC_STAR_BOW` & Kreslený 3D Styl Přesně Jako na Kartách + Bohatší Item Efekty (Bod #4b)
- **Problém ze screenu:** Podstavec `TRELIC_STAR_BOW` má viditelné černé mezery na okrajích; 3D modely Power karet jako `power_ash_phoenix.glb` působí geometricky/hranatě a mnohé relikvie i itemy potřebují jemnější kreslený dřevorytový look + výraznější lokální efekty přímo na objektu.
- **Dotčené soubory:** `tools/generate_all_handdrawn_relics.py` (`build_trelic_star_bow`, ř. 776 + detailní pasáž pro `TRELIC_HOLLOW_MASK`, `TRELIC_IRON_CHAIN`, `TRELIC_GOLD_SCALES`, `TRELIC_CENSER`, `TRELIC_PHOENIX_BOX`, `TRELIC_ASH_GLASS`), `tools/generate_power_hero_meshes.py`, `scripts/battle/power_card_vfx_showcase.gd`, `scripts/relic_mesh_factory.gd`.
- **Přesné změny:**
  1. **`TRELIC_STAR_BOW`:** Přestavět podstavec i břidlicový monolit s novým `add_rounded_box()` bez jakýchkoli mezer, přidat ostřeji tesané hrany, hlouběji vyrytou světélkující runu, kovové svorky/dráty bez průsaku a orbitující úlomky s jiskřením.
  2. **Hybridní kreslený 3D styl na Power kartách (`Ash Phoenix` a další):** Zjemnit geometrii z hranatých destiček na vrstvené organické sochané tvary (u Fénixe: plynulý krk s chocholkou a zahnutým zobákem, vrstvené letky křídel se zubatou inkoustovou texturou peří, dlouhá plynule zakřivená ocasní pera) vykreslené v jednotném matném woodcut stylu karet + přidat živé VFX přímo navázané na item (oheň a žhavé jiskry stoupající přímo z peří Fénixe, kouř z kadidelnice, jiskry na řetězu atd.).

---

## Fáze 3 — Kompletní Redesign Multiplayer Lobby 2.0 (Bod #11)

- **Problém:** Současné `scripts/mp/mp_lobby_overlay.gd` (2 545 řádků) mísí najednou 3D arénu, zásuvku módů, taby, žebříčky, přehled balíčku, host/join/VPN/LAN/Pub/Code panely, dev nastavení, sedadla i chat — hráč se v tom okamžitě ztratí.
- **Inspirace & Vzor:** *Liar's Bar*, *Buckshot Roulette*, *Balatro Multiplayer* — jedna čistá obrazovka na každý krok, nulové zbytečné sub-taby, jasná vizuální hierarchie.
- **Dotčené soubory:**
  - `scripts/mp/mp_lobby_overlay.gd` (hlavní orchestrátor; volitelně čistě rozdělit na pomocné třídy `scripts/mp/mp_lobby_entry_view.gd` a `scripts/mp/mp_lobby_room_view.gd`)
  - Zachovat plnou kompatibilitu se stávajícími signály/RPC vrstvami (`MPNetworkManager`, `scripts/mp/mp_battle_table_3d.gd`).

### Návrh obrazovek (2-Krokový Čistý Flow — Rozhodnutí A2)
1. **KROK 1 — Vstupní obrazovka (Entry Hub):**
   - Tmavé atmosférické krčmové pozadí s logem Multiplayeru vlevo nahoře.
   - Uprostřed pouze **3 čisté, velké akční karty vedle sebe**:
     1. **`QUICK PLAY`** — najdi nejbližší veřejný stůl jedním klikem.
     2. **`CREATE ROOM`** — okamžitě založ stůl a přejdi do Kroku 2 (kód se vygeneruje automaticky).
     3. **`JOIN BY CODE`** — velký 6-znakový vstup kódu + tlačítko **`[PASTE]`** + **`[JOIN]`**.
   - **Spodní lišta:** Stručná pilulka aktivního balíčku (`3× Power • 2× Relics • Blade`) + tlačítko **`[EDIT DECK]`** + **`[BACK TO MENU]`**.
   - **Skryté pokročilé sítě (`[⚙ Advanced]`):** LAN discovery, Direct IP, VPN/Port, Relay toggle a Debug volby se otevřou pouze po rozkliknutí malého diskrétního popoveru v rohu — nikdy nezabírají hlavní plochu!

2. **KROK 2 — Místnost Stolu (4-Seat Table Room):**
   - **Horní lišta (1 řádek):** `[← LEAVE ROOM]` vlevo • Název stolu uprostřed • Výrazný zlatý odznak **`[ROOM CODE: XXXXXX  📋 COPY]`** vpravo.
   - **Střed (hlavní plocha):** **4 čisté karty sedadel u stolu** (přehledný 2×2 nebo 4-sloupcový stůl):
     - Avatar/éra hráče, přezdívka, královská korunka Hostitele, kompaktní ikony vybavených Relikvií, a velká nepřehlédnutelná vosková pečeť **`READY`** (zelená) / **`WAITING`** (tlumená).
     - Prázdné sedadlo zobrazuje jen **`OPEN SEAT`** (pro Hostitele malé tlačítko **`+ BOT`** / na obsazeném **`✕ Kick`**).
   - **Pravý/spodní kompaktní pruh:**
     - **3 stručné přepínače pravidel** (Herní mód • Sázka / Stakes • Limit tahu) — hostitel kliká přímo, hosté čtou `read-only`.
     - **Kompaktní kolapsibilní Chat** (nezabírá víc než ~180 px na výšku).
   - **Patička (Footer):** Jedno obří dominantní tlačítko **`[READY]`** (pro hosty) / **`[START MATCH]`** (pro hostitele, zvýrazněné jakmile jsou všichni ready).

---

## Fáze 4 — Hybridní 3D+Kreslené Postavy, ~1.6× Filmové Tempo & Camera Zoom (Bod #8)

### 4.1 Detailní Rework Hráčových i Rivalových Postav Napříč Všemi 5 Érami
- **Problém ze screenu (`media_1795953495609_2e8f821f.jpg`):** Současné postavy jsou složené z hladkých lesklých koulí a válců, mají nepřirozeně překřížené ruce, před hrudí jim levituje rovná tyč a nad hlavou svítí podivný oválný halo oblouk. Vůbec neladí s dřevorytovým stylem karet a krčmy.
- **Dotčené soubory:**
  - Nový modul `scripts/battle/character_rig_3d.gd` + generátor/asset sada `tools/generate_character_meshes.py` (`.glb` díly těl, plášťů, rukou, helem/klobouků s 1024px woodcut ink texturami a normálovými mapami)
  - `scripts/battle_table_3d.gd` (náhrada `_build_opponent_silhouette_for_era` na ř. 2030, `_build_opponent_sculpted_head` na ř. 6560 a zobrazení hráčova těla/rukou u stolu)
- **Pravidla pro nové Hybridní 3D + Kreslené Postavy (Rozhodnutí A1):**
  1. **Zákaz plastových primitiv & artefaktů:** Odstranit hladké lesklé koule na ramenech/hlavě, odstranit levitující hůl před hrudí, odstranit průsvitný halo ovál nad hlavou i křečovitě překřížené paže.
  2. **Anatomické proporce & Kloubová 3D kostra:**
     - Sculptované 3D ramenní díly, předloktí a článkované ruce v rukavicích/manžetách.
     - Přirozené pózy u stolu: jedna ruka drží vějíř reálných 3D rubů karet mírně nakloněný k tělu, druhá ruka se zvedá k vyložení karty na stůl nebo spočívá na okraji dubového stolu.
     - Kvalitní vrstvený trup a splývavý plášť / tabard se záhyby.
  3. **Jednotný matný woodcut shader:** Všechny části postav renderovat přes `handdrawn_relic_3d.gdshader` (inkoustová křížová šrafura, tenký tmavý obrys, nulové plastové odlesky).
  4. **5 Ér + Hráč:** Unikátní charakterní hlavy, pokrývky hlavy a zbroj/oděv pro všech 5 ér (*Antiquity* Písař/Věštec, *Rome* Gladiátor/Senátor, *Middle Ages* Rytíř s detailním hledím/kroužky, *Age of Sail* Kapitán/Kormidelník, *Prohibition* Syndikát Boss) + hráčovy pohledové 3D paže/ruce.
  5. **Živé animace výrazu a stavu:** Plynulé dýchání, přirozené mrkání očí a změna obočí, otočení hlavy na zahranou kartu, záškub při zásahu (`recoil`), výhrůžné předklonění při aktivaci boss fáze.

### 4.2 ~1.6× Pomalejší Filmové Tempo & Camera Zoom na Schopnosti i Nabíjení Štítu
- **Problém:** Souboj běží překotně — hráč nestíhá sledovat, kdy se aktivuje schopnost karty/relikvie a kdy se nabíjí Rytířský štít (`+1/3`, `+2/3`, `3/3`), a chybí kamerový důraz.
- **Dotčené soubory:** `scripts/battle_table_3d.gd` (`_execute_balatro_stagger_timeline`, AI turn cooldowny, blok Rytířského štítu ř. 13594–13610, kamerový rig `_process` FOV/target interpolace).
- **Přesná specifikace tempa & kamery (Rozhodnutí A3):**
  1. **Globální násobič tempa `PACING_SCALE := 1.60`** (s volitelnou možností v Nastavení `Cinematic (1.6×)` jako výchozí / `Fast (1.0×)` pro opakované průchody):
     - Zpomalit prodlevu před tahem AI, intervaly mezi jednotlivými kroky ve `_execute_balatro_stagger_timeline`, dobu zobrazení pop-up bodů i přechod mezi vyhodnocením a rozdáním další karty přibližně **1.6×**.
  2. **Nová kamera funkce `_trigger_focus_zoom(world_target: Vector3, fov_delta: float, hold_sec: float)`:**
     - Plynule přiblíží `camera_3d.fov` a lehce natočí pohled na cílový bod na stole, pak se hladce vrátí do základního záběru.
     - **Nabití Rytířského štítu (`+1/3` a `+2/3`):** Vždy vyhrazený samostatný takt **`0.75 s`**, **`-7.0°` FOV zoom** na štít / zahranou Knight kartu, kovový zvuk úderu kladiva a viditelné rozsvícení segmentu štítu (až po dokončení tohoto taktu běží další efekt).
     - **Ukování Rytířského štítu (`3/3 FORGED!`):** Výraznější **`1.15 s`** dramatický moment, **`-9.5°` FOV zoom**, jiskry kovadliny + uzamčení železného štítu.
     - **Každá aktivní schopnost karty / archetypu / relikvie:** Vlastní takt **`0.60–0.85 s`** + **`-6.0°` až `-8.0°` FOV zoom** přímo na zdroj schopnosti (karta nebo relikvie na stole), aby každý efekt vynikl a nikdy neproletěl bez povšimnutí.

---

## Multi-Agentní Exekuční Plán & QA Brány (Jakmile spustíš implementaci)

> Pokud spustíš `/teamwork`, fáze lze rozdělit mezi 3–4 specializované agenty při striktním respektování pořadí závislostí:
> - **Agent A (UI/HUD + Světlo + Glint):** Fáze 1 (#1, #2b, #5, #6, #7, #9, #10).
> - **Agent B (3D Relikvie & Kreslený Styl):** Fáze 2 (`add_rounded_box`, `TRELIC_BLOOD_SEAL`, `TRELIC_SOUL_BELL`, `TRELIC_STAR_BOW`, `Ash Phoenix` + item VFX).
> - **Agent C (Multiplayer Lobby 2.0):** Fáze 3 (`mp_lobby_overlay.gd`).
> - **Agent D (Hybridní 3D Postavy + Pacing & Camera Zoom):** Fáze 4 (`character_rig_3d.gd`, 5 ér, `PACING_SCALE := 1.60`, `_trigger_focus_zoom`).

### Povinné QA Brány po Každé Fázi
1. **Brána Fáze 1:** In-game GPU screenshoty: (a) Arzenál Power karet (čitelné bannery + srovnané patičky), (b) Souboj s otevřeným `Spirko's Tip` pop-upem s `[✕]`, (c) Sjednocený Heart+Shield badge bez kruhu + níž posunutý `TURN / YOUR TURN`, (d) Střed stolu s tlumeným světlem a čistými MAGE/KNIGHT kartami.
2. **Brána Fáze 2:** `validate_mesh_winding_and_uvs()` hlásí **`0` obrácených ploch a `0` otevřených hranových spár** + RTX GPU multi-angle QA sheet pro `TRELIC_BLOOD_SEAL` (zlato), `TRELIC_SOUL_BELL` (nový zvon + sloupek), `TRELIC_STAR_BOW` a `power_ash_phoenix.glb`.
3. **Brána Fáze 3:** GPU screenshoty Krok 1 (Entry) + Krok 2 (4-Seat Table Room) + bezchybný průchod headless MP lobby testem.
4. **Brána Fáze 4:** Multi-era QA sheet všech 5 rivalových postav u stolu + časový log souboje potvrzující ~1.6× tempo a samostatné zoom takty na schopnosti i Štít (`+1/3`, `+2/3`, `3/3`) + **4/4 Godot headless testy (`exit code 0`)**.
