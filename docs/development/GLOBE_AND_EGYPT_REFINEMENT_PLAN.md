# LIALO — Plán dalších úprav Glóbu a kampaně Starověký Egypt

**Stav:** Plán ke schválení (zatím bez implementace kódu)  
**Cílová větev:** `main`  
**Asset pipeline:** Krea AI (`Nano Banana 3`) + lokální normal/roughness derivace + OpenGL 3.3 (`GL Compatibility`)

---

## 1. Glóbus — Egypt viditelný z vesmíru (3D modely při přiblížení)

Při přiblížení kamery na oblast Egypta na 3D glóbu (`scripts/ui/global_world_globe_3d.gd` + `scripts/world/globe_surface_diorama.gd`) nahradit současné drobné povrchové objekty čitelnou prostorovou kompozicí:

- **Velká 3D pyramida na jedné straně Egypta:** výrazná, čistě čitelná dominanta (vápencový blok s ostrými hranami a pískovou základnou), vytvořená podle referencí a textur z **Krea AI (Nano Banana 3)**.
- **Písečné duny na druhé straně Egypta:** souvislejší 3D reliéfní duny se zřetelnými větrnými hřebeny, aby byl z vesmíru jasně vidět kontrast mezi monumenty a pouští.
- **Oáza viditelná už z vesmíru jako 3D model:** kompaktní modrozelená tůňka obklopená miniaturními 3D palmami zasazená do pouště západně od Nilu.
- **Technické omezení:** modely i textury optimalizovat pro povolený maximální zoom glóbu (`CAM_DIST_MIN = 46.0`), bez zbytečných mikro-detailů.

---

## 2. Glóbus — markery kampaní (hvězdička + text pouze při najetí)

Upravit chování a vykreslování pinů v `scripts/ui/global_world_globe_3d.gd` (`_draw_pins_canvas`):

- **Odstranit text `"Jsi v pohodě"`** — v produkčním UI nemá být.
- **Skrytý text v klidovém stavu:** když hráč na marker **nenajíždí** myší, nemá se kolem něj zobrazovat trvalá cedule s názvem (ani `"Ancient Egypt"`). Viditelná zůstane **pouze čistá historická hvězdička / ikona markeru**.
- **Zobrazení názvu až při hoveru:** teprve při najetí kurzoru na hvězdičku se s krátkou, elegantní animací zobrazí název éry (např. `Ancient Egypt` + volitelný rok/stav).
- **Aktivační glow:** zlatý aktivační kruh zůstává spuštěný pouze při reálném kliknutí na marker.

---

## 3. Glóbus — mraky, voda, reálné řeky, ostré hranice a písková Afrika

### 3.1 Mraky (`shaders/globe_clouds.gdshader`)
- Zachovat stávající vrstvenou globální oblačnost a přidat **ještě jeden zřetelný typ mraků** (např. vysoké vláknité cirrostratus pruhy / bouřkové kovadlinové pásy s odlišnou výškou, rychlostí proudění a kontrastem vůči spodním kupovitým mrakům).

### 3.2 Ostřejší voda na glóbu (`shaders/globe_ocean.gdshader` / `shaders/globe_earth.gdshader`)
- Zostřit obraz vodní hladiny: vyšší rozlišení detailu vln a normálové mapy, čistší přechod pobřežní mělčiny a méně rozmazaný odlesk slunce na oceánech a mořích.

### 3.3 Reálné řeky místo nakreslených čar (`shaders/globe_earth.gdshader` + mapové podklady)
- Současné řeky na textuře působí jen jako nakreslené linky.
- **Plánovaný převod na skutečné řeky:**
  1. Vyčlenit samostatnou vysokokontrastní říční masku (Nil, Dunaj, Rýn, Amazonka, Eufrat/Tigris, Mississippi apod.).
  2. V shaderu planety aplikovat na říční koryta **zářez do výškové/normálové mapy** (jemné prohloubení údolí), **skutečný vodní materiál** (nízká roughness, směrový třpyt/odlesk oblohy a jemně animovaný tok vody) a plynulé ústí do moří a delt.

### 3.4 Ostřejší a čitelnější hranice (`shaders/globe_earth.gdshader`)
- Zpřesnit detekci hranic z `country_lut_tex` (ostřejší, užší a kontrastnější vykreslení se správným sub-pixelovým vyhlazením bez rozpití), aby byly jednotlivé státy a regiony na první pohled snadno rozpoznatelné.

### 3.5 Pískovější Afrika a nové duny
- **Afrika na glóbu:** prosvětlit a oteplit saharský a severoafrický pás do autentického pískového odstínu (místo tmavší zemité/šedé barvy), s přirozeným přechodem do savan a zeleného povodí Nilu.
- **Duny:** současné duny na glóbu i v kampani zatím nevypadají přesvědčivě — vygenerovat nové referenční i dlaždicové podklady pomocí **Krea AI (Nano Banana 3)** a nahradit současné tvary dun čistšími větrnými hřebeny.

---

## 4. Kampaň Starověký Egypt — navazující terénní a kamenná proměna

Po schválení podkladů z Krea AI (`Nano Banana 3`) provést v `shaders/egypt_campaign_terrain.gdshader` a `scripts/world/egypt_campaign_world_builder.gd`:

1. **Více typů pouštního povrchu (4 zóny):** jemný větrem zvlněný písek, hrubší štěrkovitý písek, tmavší udupaná karavanní hlína/vádí a skalnatý pískovcový svah.
2. **4 nové 3D archetypy pískovcových skal** místo jednotvárných zaoblených kamenů.
3. **Zachování ověřených prvků:** ponechat stávající kamenný obloukový most přes Nil, opravený tok vody Nilu, minimalistický HUD i 3D datlové palmy (jen s drobným doladěním detailů).

---

## 5. Pořadí realizace po schválení plánu

1. **Glóbus UI:** odstranění `"Jsi v pohodě"`, skrytí názvů mimo hover (čistá hvězdička -> hover zobrazí název).
2. **Glóbus Krea `Nano Banana 3` assety:** nová velká pyramida, duny a 3D oáza pro Egypt + ostřejší voda, další typ mraků, reálné řeky, ostré hranice a písková Afrika.
3. **Egypt kampaň:** nasazení 4 pouštních materiálů, nových dun a 4 archetypů skal z Krea `Nano Banana 3`.
4. **Ověření:** headless testy + OpenGL 3.3 GPU screenshoty před/po z reálné herní kamery.

---

## 6. Otevřený TODO list (další iterace)

Aktuální chyby z testování a požadavky na další kolo (odstranění bílých mraků `EgyptHorizonCloud_*`, obrovské obvodové hory zakrývající horizont i konec mapy/Nilu včetně referenčních screenshotů) jsou zapsány v [`docs/development/EGYPT_HORIZON_TODO.md`](EGYPT_HORIZON_TODO.md).
