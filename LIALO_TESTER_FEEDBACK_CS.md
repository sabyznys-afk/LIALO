# LIALO — Záznam zpětné vazby externího testera (`d tes.docx`)

**Zdrojový dokument:** `D:\d tes.docx` (včetně 5 extrahovaných PNG screenshotů: `image1.png`, `image3.png`, `image5.png`, `image6.png`, `image7.png`)  
**Video důkazy:** `D:\border.mp4` (prohlédnuto, snímky `00:00–00:06`), `D:\prebliknutie.mp4` (prohlédnuto, `00:00–00:07` + detail `00:04.400–00:05.100` při 10 FPS)  
**Testovaný build (historický):** `0.5.0-demo-phase8` (`ca161e8`)  
**Operační systém:** Windows 11  
**GPU:** NVIDIA GeForce RTX 3070 Laptop GPU (8 GB)  
**Rozlišení:** `2560 × 1440`  
**Cílová větev oprav:** `fix/tester-feedback-map-and-transition` (založena z `feat/playtest-polish-overhaul` @ `fd40c84536e38825c63a719eafc531d50881b66f`)

---

## 1. Přehled všech 6 nahlášených chyb

### BUG-01 — Pravěká Ukrajina: Mezera mezi dřevěným mostem a prašnou cestou
- **Priorita / Závažnost:** P2 (vizuální integrita mapy)
- **Červeně označená položka v reportu:** Ano (`EE0000`)
- **Kroky k reprodukci:** Vstoupit na mapu Pravěké Ukrajiny (`pravek_ua`) a přiblížit dřevěný most přes řeku Desnu.
- **Očekávaný výsledek:** Dřevěný most navazuje plynule na prašnou cestu z obou stran bez viditelných mezer.
- **Skutečný výsledek (tester `ca161e8`):** Malá mezera mezi koncem mostu a začátkem cesty na pravé straně.
- **Důkaz:** `d tes.docx` → `image1.png` (`Desna Timber Crossing [Locked]`); stav před opravou na `fd40c84` zachycen v `before_01_prv_bridge.png`.
- **Stav po kontrole / opravě:** `CONFIRMED FIXED` *(ověřeno v `verify_tester_feedback_fixes.gd`: levý přesah `-0.159 m`, pravý přesah `-0.234 m`, a vizuálně v OpenGL 3.3 `after_01_prv_bridge.png`).*

### BUG-02 — Úvodní komiks: Krátké probliknutí hlavního menu při přechodu na glóbus
- **Priorita / Závažnost:** P1 (kvalita přechodu / UX)
- **Červeně označená položka v reportu:** Ne (samostatný textový bugreport)
- **Kroky k reprodukci:** Kliknout na Campaign a mačkat `Space`, dokud neskončí krátký úvodní příběh (`COMIC_GLOBAL_OPENING`).
- **Očekávaný výsledek:** Přímý přechod z komiksu na 3D glóbus bez mezizobrazení.
- **Skutečný výsledek (tester `ca161e8`):** Hlavní menu se na krátký okamžik (1–few frames) zobrazí mezi koncem komiksu a glóbem.
- **Důkaz:** `D:\prebliknutie.mp4` — **exaktně zachyceno v čase `00:05.000`** (mezi panelem 8 v `00:04.900` a glóbem v `00:05.100`).
- **Stav po kontrole / opravě:** `CONFIRMED FIXED` *(skrytí `menu_control` při startu celoobrazovkového komiksu i v handleru `scene_finished` + přímé přepnutí na `WORLD_3D` s tmavým fade-in; ověřeno v `verify_tester_feedback_fixes.gd` s nulovým výskytem `menu_control.visible == true`).*

### BUG-03 — Pravěká Ukrajina: Nejasné objekty a strom rostoucí z domu
- **Priorita / Závažnost:** P2 (vizuální srozumitelnost / kolize objektů)
- **Červeně označená položka v reportu:** Ne (samostatný textový bugreport)
- **Kroky k reprodukci:** Rozhlédnout se po mapě Pravěké Ukrajiny.
- **Očekávaný výsledek:** Srozumitelné siluety objektů a žádné stromy prolínající budovami.
- **Skutečný výsledek (tester `ca161e8`):**
  1. Bílý objekt vlevo vypadá nejasně (možný glitch — ve skutečnosti `prv_bone_totem_shelter.glb` s výrazně světlými kostěnými žebry bez textury).
  2. Světle hnědá stavba vpravo není jasně čitelná a **vychází z ní strom**.
- **Důkaz:** `d tes.docx` → `image3.png` (dva červené kruhy testera); strom prolínající budovou **potvrzen i v `fd40c84`** v `before_02_prv_objects.png`.
- **Stav po kontrole / opravě:** `CONFIRMED FIXED` *(`CampaignBiomePopulator` nyní umisťuje budovy jako PRVNÍ s vyhrazeným okrajem proti stromům `+1.95 m` a keřům/trávě `+0.75 m` + respektuje `road_polylines`; `prv_bone_totem_shelter.glb` má `no_batch=true` a teplý tón stařené slonoviny `Color(0.56, 0.48, 0.36)`. Ověřeno `hits=0` a `after_02_prv_objects.png`.)*

### BUG-04 — Starověký Egypt: Možnost zajet kamerou do okrajového útesu mapy
- **Priorita / Závažnost:** P1 (navigace / clipping kamery)
- **Červeně označená položka v reportu:** Ne (samostatný textový bugreport)
- **Kroky k reprodukci:** Otevřít Starověký Egypt (`antika`) a posunout kameru až k okraji mapy (např. na jih).
- **Očekávaný výsledek:** Hráč ani kamera nemohou vstoupit do okrajových útesů za hratelnou oblastí.
- **Skutečný výsledek (tester `ca161e8`):** Kamera proniká přímo do hnědé skalní stěny okraje mapy.
- **Důkaz:** `D:\border.mp4` (`00:01–00:05`) a **plně reprodukováno i na `fd40c84`** v `before_03_egypt_south_border.png`.
- **Stav po kontrole / opravě:** `CONFIRMED FIXED` *(jižní řady útesů posunuty na `z=148..218`, asymetrické `get_pan_bounds` pro `antika` + pevný clamp `cam.position` uvnitř `[-134,134] × [-84,132]`; ověřeno `clips=0`, `unreachable=0` při zoomech `0.14–0.52`, vizuálně `after_03_egypt_south_border.png`, `after_04_egypt_south_unzoom.png`, `after_10_egypt_sw_1080p.png`).*

### BUG-05 — Římské impérium: Chybějící úseky čedičové cesty (tráva místo cesty)
- **Priorita / Závažnost:** P2 (vizuální integrita silniční sítě)
- **Červeně označená položka v reportu:** Ano (`EE0000`)
- **Kroky k reprodukci:** Rozhlédnout se po mapě Římského impéria (`rim`), zejména severně od pevnosti `rome_castrum_fort` (`RIM_08_HADRIAN`).
- **Očekávaný výsledek:** Čedičová silnice Via Appia navazuje souvisle bez travnatých výřezů.
- **Skutečný výsledek (tester `ca161e8`):** V cestě se objevuje tráva / mezera v zatáčce u pevnosti.
- **Důkaz:** `d tes.docx` → `image5.png`; na `fd40c84` audit zjistil **86 penetrací** terénu nad cestu (max `0.63 m` u `(41.99, -32.03)`), viditelných v `before_05_rome_castrum_road.png`.
- **Stav po kontrole / opravě:** `CONFIRMED FIXED` *(zavedena exaktní barycentrická interpolace trojúhelníků terénu `_sample_terrain_tri_y` + `_road_surface_clearance_y`, zvednutí středu cesty/apronů a ztmavení vnějších svahových sukní; ověřeno `count=0, max=0.000` v `verify_tester_feedback_fixes.gd` a vizuálně `after_06_rome_castrum_road.png`).*

### BUG-06 — Římské impérium: Umístění Kolosea a rozestupy římských budov
- **Priorita / Závažnost:** P2 (kompozice a průjezdnost mapy)
- **Červeně označená položka v reportu:** Ano (`EE0000`)
- **Kroky k reprodukci:** Rozhlédnout se kolem Kolosea, Přístavu, Insulae, Pantheonu, Villy, Akvaduktu a Castrumu.
- **Očekávaný výsledek:** Budovy sedí správně na terénu, nezasahují do silnice a zachovávají čitelný odstup.
- **Skutečný výsledek (tester `ca161e8`):** Koloseum působí, že zabírá příliš mnoho místa z cesty; požadována kontrola všech ostatních staveb.
- **Důkaz:** `d tes.docx` → `image6.png` (Akvadukt), `image7.png` (Koloseum).
- **Stav po kontrole / opravě:** `CONFIRMED FIXED` *(Koloseum již v `fd40c84` sedělo `6.95 m` od cesty a po doladění má `7.71 m`; navíc opraveny blízké `rome_castrum_fort` (`3.10 m → 6.98 m`) a `rome_insulae_market` (`3.63 m → 7.40 m`) a všech 9 unikátních budov nyní drží odstup `6.65–15.78 m` od Via Appia. Vizuálně potvrzeno v `after_06_rome_castrum_road.png`, `after_07_rome_colosseum.png`, `after_08_rome_aqueduct.png`, `after_09_rome_ostia_insulae_pantheon.png`.)*

---

## 2. Souhrn odškrtnutých položek (úspěšně ověřeno testerem v `ca161e8`)

- Game launches cleanly without crashing.
- World Globe direct Demo access (Prehistoric Ukraine, Ancient Egypt, Imperial Rome).
- Prehistoric Ukraine: smooth zoom limits, northern gorge waterfall & plunge pool, southeast canyon exit, grounded buildings (Shaman Dome Lodge), primitive rough-log battle table.
- Ancient Egypt: wind-carved asymmetric dunes, new matte sculpted Egyptian opponent.
- Imperial Rome: Northern Apennine limestone ridges.
- Gameplay: start duel from any campaign map, play cards/combos, finish duel and return cleanly to map.

*(Nezaškrtnuté položky z reportu jsou bez zkreslení zdokumentovány v `LIALO_UNVERIFIED_TESTING_GUIDE.md`.)*

---

## ALL RED-MARKED FINDINGS - COMPLETE ISSUE LIST

Následující položky byly v původním dokumentu `D:\d tes.docx` označeny červenou barvou písma (`#EE0000`), uvedeny doslovně bez vynechání či zkrácení:

1. `[ ] Wooden bridge connects smoothly to the dirt roads on both sides.` *(Sekce 3. Prehistoric Ukraine — barva `EE0000`)*
2. `[ ] Basalt roads connect continuously without gaps.` *(Sekce 5. Imperial Rome — barva `EE0000`)*
3. `[ ] Buildings (Harbor, Insulae, Pantheon, Villa, Aqueduct) sit correctly.` *(Sekce 5. Imperial Rome — barva `EE0000`)*

*(Doplňující křížový odkaz — další 3 textově nahlášené chyby v druhé části dokumentu bez červeného obarvení písma: probliknutí hlavního menu při přechodu z úvodního komiksu na glóbus [`prebliknutie.mp4`], nejasný bílý objekt a strom v domě v Pravěké Ukrajině [`image3.png`], průnik kamery do okrajového útesu ve Starověkém Egyptě [`border.mp4`].)*
