# VLNA E — Master Focus & QA Overhaul Plan (`v0.211+`)

> Komplexní plán vycházející přímo z QA feedbacku a 6 screenshotů po Vlně D (`9a7b547`). Rozděleno do 6 soustředěných vln (`E1`–`E6`), kde **Vlna E1** opravuje všechny kritické bugy, softlocky a quick-win vizuály okamžitě, a **Vlna E2** je absolutní **MAXIMUM FOCUS** pro přepracování 3D objektů Power karet a jejich epických cutscén.

---

## ⚡ Vlna E1 — Kritické opravy, hratelnost & rychlé vizuální upgrady *(Implementováno okamžitě)*

1. **E1.1 Fix `RIVAL'S TURN` Freeze Softlock (`battle_table_3d.gd`, `cinematic_director.gd`):**
   - Odstranění křehké kontroly `_score_resolve_token` po `await` v `_finish_ai_3d_turn()`, která mohla tiše zahodit předání tahu hráči.
   - Zajištění `skip_current()` v `cinematic_director.gd`, aby před vyčištěním cutscény vždy doběhl `on_impact` i `on_finished`.
   - Přidání bezpečnostního `_ai_turn_watchdog_t` hlídače (`6.0s` bez aktivního animování/modálu/cutscény -> bezpečné zotavení tahu).
   - Oprava větvení Rytířské mlhy (`_open_mist_guess_modal`) + smazání mrtvého kódu za `return`.
2. **E1.2 Dvojitá židle, výška Theodorika & Theodorik jako soupeř v Tutoriálu 1 (`battle_table_3d.gd`):**
   - Zrušení duplicitní 2.5D židle `_spawn_chair_backrest_25d` (`L0_ChairBackrest` před reálnou 3D krčmovou židlí).
   - Zvednutí Magistra Theodorika výše nad stůl a intro box, aby byl vidět celý včetně lucerny a brku.
   - V Tutoriálu 1 posazení **samotného Magistra Theodorika** přímo naproti hráči (místo Khaemwaseta a bez druhého Theodorika bokem) + úprava úvodní kamery na střed stolu.
3. **E1.3 3 kola místo 6 & nižší cílové skóre (`battle_table_3d.gd`, `downpour_root.gd`):**
   - `MAX_MATCH_ROUNDS := 3` a odstranění natvrdo zapsaného `"ROUND %d / 6"` v HUDu.
   - Spouštění volitelného obchodu po 2. kole (`finished_r == 2`), aby hráč obchod ještě zažil před finálním 3. kolem.
   - Snížení fallback/Quick Duel cílů v `ERAS_DATA` z `520 / 920 / 1500 / 2400 / 3800` na svižnějších **`220 / 360 / 540 / 780 / 1080`**.
4. **E1.4 Fix duplicitního spouštění Power karet & návrat epického Vampire Leech (`cinematic_director.gd`, `battle_table_3d.gd`, `power_card_vfx_showcase.gd`):**
   - Potlačení starých `_trigger_tybw_manifest_fx()` / `_trigger_tybw_climax_fx()` a starého `SwordCardAnim` zásahu, když běží nový `UnifiedPowerSpectacle`.
   - Zapnutí plné cutscény Power karty ve všech krocích tutoriálu od kroku 6+, odstranění náhodného blesku pro ne-bouřkové karty.
   - Zarovnání fade-outu v `power_card_vfx_showcase.gd` na skutečných `5.4–6.0s` + zvětšení a vytažení 3D Krvavého kalichu u `SPEC_VAMPIRE`.
5. **E1.5 IGNIS — bez 2D piktogramů, oheň fyzicky pohltí soupeře (`sword_card_animator.gd`, `battle_table_3d.gd`):**
   - Zrušení plovoucích 2D pečetí/piktogramů při hodu i dopadu baňky IGNIS.
   - Baňka letí přímo na soupeře a při dopadu rozpoutá vícestupňové sloupy žhavého ohně a jisker (`CPUParticles3D` + additive ohnivé jazyky), které soupeře reálně obklopí plameny.
6. **E1.6 Scoreboard pozadí: mega-pomalý start → plynulé zrychlování (`score_board_bg_themes.gdshader`, `battle_table_3d.gd`):**
   - Zavedení spojitě integrovaného uniformu `anim_time` (start `0.14×` rychlostí při 0 % skóre a plynulé zrychlování až na `~2.75×` podle postupu do Kalicha a combo heat bez cukání při poklesu heatu).
7. **E1.7 Přirozené, lidské texty Tutoriálu & Theodorika (`battle_table_3d.gd`):**
   - Přepis krkolomných hlášek typu `"LIALO — tavern duels of wit & steel. I'm Theodoric!"` a `"7 = Rival +2 & 3× pts • Q (H) = Wild Suit."` do přirozené lidské mluvy bez interních kódů.
8. **E1.8 Odstranění piktogramů na Kampaně mapě + Fujira Intro Hora & Slunce (`downpour_root.gd`, `fujira_studio_intro.gd`, `mountain_toon.gdshader`):**
   - Zrušení vznášejících se kruhových medailonků (`era_icons.png`) i obří žluté šipky `"STEP X — CLICK!"` nad budovami na mapě.
   - Vícetónové alpské zbarvení Kriváně v `mountain_toon.gdshader` + mnohem komplexnější vrstvené slunce (atmosférický přechod oblohy, 5 halo kruhů, 32+12 protiběžných paprsků, rytá korona a vícevrstvý kotouč).

---

## 🔥 Vlna E2 — MAXIMUM FOCUS: 10× Detail Power Card 3D Objektů & Delší Epické Cutscény

> **Priorita #1 další vlny:** Hráč musí chtít Power karty zahrát. Žádné levné "brány", tenké knihy nebo holé geometrické modely.

- **E2.1 `Mirror Gate` (`SPEC_MIRROR`):** Kompletní přestavba `power_mirror_gate.glb` z levné modré brány na **5×–10× detailnější starožitné okované zrcadlo** (barokní rám s reliéfy, ryté runy po obvodu, praskající stříbrno-obsidiánová zrcadlová plocha, plovoucí střepy s odlesky, portálový vír v hloubce zrcadla, větší měřítko na stole).
- **E2.2 `Shadow Hex` (`SPEC_HEX`) & `Fool's Gambit` (`SPEC_JESTER`):** Kompletní sochařský Blender rebuild `power_hex_grimoire.glb` (okovaný kožený grimoár se zámkem, řetězy, lebkou a samostatně animovanými rozevřenými stránkami + inkoustové chapadla) a `power_jester_mask.glb` (detailní dvoutvářná divadelní maska, rolničky, šaškovská loutka s vlajícími nitěmi, létající tarot karty).
- **E2.3 Mikro-detaily & měřítko pro zbývajících 12 Power Card GLB (`tools/generate_power_hero_glbs.py`):** Zvětšení hrdinských 3D předmětů a přidání mikro-detailů (nýty, rytiny, řetězy, krystaly, ozubená kola, runové prstence) u `Arcane Magnet`, `Alchemist Crucible`, `Oracle Orb`, `Iron Bastion`, `Chronos Astrolabe`, `Midas Gauntlet`, `Ash Phoenix`, `Frost Plague`, `Loaded Fate`, `Sovereign Decree`.
- **E2.4 Epická choreografie cutscén (`6.0–7.5s` volitelně/dynamicky, dramatické nájezdy kamery, nulová tolerance pro levné shadery nebo překryvy):** Zajištění čistého nástupu, vrcholu se slow-mo/hitstopem a důstojného dozvuku u všech 15 karet.

---

## 🗿 Vlna E3 — Pravé 3D Postavy v Hand-Inked Woodcut & Gouache Texturách

- Vygenerování plnohodnotných 3D bust/horních polovin těl (Magistr Theodorik + všech 15 soupeřů/bossů) v Blenderu se skeletem (`TorsoPivot`, `HeadPivot`, `ArmLPivot`, `ArmRPivot`, `EyeL`, `EyeR`).
- Speciální 3D prostorový shader kombinující **ruční dřevorytové tušové obrysy, křížové šrafování ve stínech a nepravidelnou gouache/akvarelovou texturu** (aby postavy nebyly ploché PNG kartony, ale zachovaly identitu ruční kresby).

---

## 🏛️ Vlna E4 — Proper 3D Budovy na Kampaně Mapě & Přirozené Dialogy Všech Bossů

- **E4.1 Blender Sculpted Landmarks (`assets/models/map/`):** Nahrazení primitivního „slopu“ (bílých válců + červeného kvádru v Římě, žluté kostky v Egyptě) poctivými 3D památkami:
  - *Egypt:* Velká stupňovitá pyramida + Sfinga + pískovcový chrám + palmy a obelisky.
  - *Řím:* Vícepatrové obloukové Koloseum s tribunami a mramorovým chrámem.
  - *Středověk:* Gotický hrad Karlštejn s věžemi, cimbuřím, branou a prapory.
  - *Objevy:* Pirátská zátoková pevnost s majákem a zakotvenou galeonou.
  - *Prohibice:* Detailní 1920s Art-Deco cihlový mrakodrap / Chicago speakeasy s markýzou a požárním schodištěm.
- **E4.2 Přirozené texty Bossů & Soupeřů (`campaign_story_data.gd`, `battle_table_3d.gd`, `lialo_catalog.gd`):** Přepis všech křečovitých/robotických „AI“ replik (úvodní hlášky, combat barky, vítězné a porážkové věty) do autentického, úderného a charakterově přesvědčivého tónu.

---

## 🃏 Vlna E5 — 100+ Rotujících Animací Karet v Lobby *(Minecraft Splash Style)*

- Rozšíření pozadí v hlavním lobby o katalog **100+ unikátních choreografií karet** (různé formace, rituální kruhy, duely figur, pády zlatých karet, bouřkové vějíře, alchymistické spirály, pirátské salvy, mafiánské rozdávání), které se při každém návratu i v pravidelných intervalech plynule střídají jako ikonické Minecraft úvodní hlášky.

---

## ⚔️ Vlna E6 — Multiplayer (`MP`) Polish + ElevenLabs Audio Balík

- **E6.1 Multiplayer 10+ Animací & Assets:** Přidání minimálně 10 vlastních animací pro MP tahy (přetahování karet, synchronní kombo střety, štítové odrazy, prohození pořadí, reakce hráčů), nové 2D/3D MP piktogramy, čistší HUD indikátory a VFX.
- **E6.2 ElevenLabs Audio Integrace:** Napojení nových MP3 souborů od uživatele (jakmile budou nahrány do projektu) pro karty, cutscény, ignis a dialogové efekty.
