# LIALO — Sdílený To-Do List

Sdílený seznam úkolů a poznámek mezi námi v repozitáři.
- Přidávejte nové úkoly nebo vzkazy pro druhého přímo sem.
- **Jakmile je úkol hotový a ověřený, z tohoto souboru ho smažte.**

> Všechny úkoly z v0.196–v0.210 (Vlny A, B, C i D — EXTREME PUSH) jsou hotové a ověřené 6/6 headless testovacími sadami! Níže je **nový Master Plán Vlny E** (`E1`–`E6`) z aktuálního QA kola + prioritní plán sociálních médií a audio balík.

---

## 🔥 Aktuální Vlna E (`v0.211+`) — QA Overhaul, Opravené Bugy & 10× Epické 3D Power Karty
> **Master Blueprint:** [docs/WAVE_E_MASTER_FOCUS_PLAN.md](docs/WAVE_E_MASTER_FOCUS_PLAN.md)

### ✅ Vlna E1 — Kritické bugy, Tutoriál/Theodorik, 3 kola, IGNIS & Fujira Intro *(Hotovo — ověřeno 6/6 hlavními sadami)*
- [x] **E1.1 Fix `RIVAL'S TURN` Freeze Softlocku (`battle_table_3d.gd`, `cinematic_director.gd`):** Oprava `_finish_ai_3d_turn()` po `await`, zajištění callbacků při `skip_current()`, čisté větvení Rytířské mlhy a přidání 6s AI Turn Watchdogu v `_process()`.
- [x] **E1.2 Dvojitá židle, výška Theodorika & Theodorik v Tutoriálu 1 (`battle_table_3d.gd`):** Odstranění duplicitního `_spawn_chair_backrest_25d` (`L0_ChairBackrest`), vytažení Theodorika i soupeřů výš nad okraj stolu, posazení **Magistra Theodorika** přímo jako soupeře v Tutoriálu 1 (místo Khaemwaseta a bez dvojníka bokem) + vycentrování úvodní kamery.
- [x] **E1.3 Změna z 6 kol na 3 kola & nižší cílové skóre (`battle_table_3d.gd`, `downpour_root.gd`):** `MAX_MATCH_ROUNDS := 3`, oprava natvrdo zapsaného `"ROUND %d / 6"`, spuštění obchodu po 2. kole a snížení cílů v `ERAS_DATA` (`220 / 360 / 540 / 780 / 1080`).
- [x] **E1.4 Oprava dvojitého spouštění Power karet & návrat epického `SPEC_VAMPIRE` (`cinematic_director.gd`, `battle_table_3d.gd`, `power_card_vfx_showcase.gd`):** Zákaz starého TYBW / `SwordCardAnim` zásahu při aktivním `UnifiedPowerSpectacle`, plné cutscény v tutoriálu, odstranění falešného blesku mimo Bouři, sjednocení délky 5.4–6.0s bez brzkého zhasnutí a zvětšení 3D Krvavého kalichu.
- [x] **E1.5 `IGNIS` rework (`sword_card_animator.gd`, `battle_table_3d.gd`):** Smazání 2D piktogramů/pečetí při kliknutí i dopadu; oheň letí přímo na soupeře a pohltí ho vrstvenými sloupy plamenů a žhavých jisker.
- [x] **E1.6 Scoreboard pozadí — pomalý start a zrychlování (`score_board_bg_themes.gdshader`, `battle_table_3d.gd`):** Monotónně integrovaný `anim_time` uniform (`0.14×` na začátku → plynulé zrychlování až `2.75×` podle skóre a heatu).
- [x] **E1.7 Přirozené lidské texty Tutoriálu & Theodorika (`battle_table_3d.gd`):** Přepis krkolomných vět (`"LIALO — tavern duels of wit & steel..."`, `"7 = Rival +2 & 3× pts • Q (H) = Wild Suit."`) a odstranění syrových ID (`SPEC_VAMPIRE`).
- [x] **E1.8 Čistá mapa kampaně + Fujira Intro Hora & Slunce (`downpour_root.gd`, `fujira_studio_intro.gd`, `mountain_toon.gdshader`):** Odstranění vznášejících se kruhových piktogramů (`era_icons.png`) i obří šipky `STEP X — CLICK!` nad budovami; bohaté alpské barvy hory + komplexní vrstvené slunce se 32+12 paprsky, korónami a gradientem oblohy.

### ✅ Vlna E2 — MAXIMUM FOCUS: 10× Detail 3D Objektů Power Karet & Epické Cutscény *(Hotovo — ověřeno RTX 4060 GPU QA i 6/6 headless sadami)*
- [x] **E2.1 `Mirror Gate` (`SPEC_MIRROR`) 10× Detail Rebuild (`tools/generate_power_3d_heroes.py`, `shaders/antique_mirror_surface.gdshader`, `power_card_vfx_showcase.gd`):** Přestavba levné modré brány na barokní stojaté oválné zrcadlo (`11 588` troj.) se sraženým oválným sklem (`SHADER_ANTIQUE_MIRROR` s hlubokým stříbrno-kobaltovým odleskem a vírem), 28 perlovými cvočky, klenutým hřebenem, postranními svícny, lvími tlapami a orbitujícími krystalovými střepy bez překrývající 2D plochy.
- [x] **E2.2 `Shadow Hex` (`SPEC_HEX`) & `Fool's Gambit` (`SPEC_JESTER`) 10× Detail Rebuild (`tools/generate_power_3d_heroes.py`, `power_card_vfx_showcase.gd`):** Prokletý okovaný grimoár (`20 320` troj.) s 8 kovanými rohy, reliéfy lebek, propletenými řetězy s dolním visacím zámkem, kroutícími se pergamenovými stránkami a novou texturou `grimoire_parchment_ink.png`; rozdělená benátská šaškovská maska (`8 364` troj.) se zlatými filigránovými očními obroučkami a úsměvem, skládaným límcem, 5rohou čepicí (`jester_brocade_ink.png`), rolničkami a loutkovým křížem.
- [x] **E2.3 Mikro-detaily, větší měřítko & delší epická choreografie pro všech 15 Power karet (`tools/generate_power_3d_heroes.py`, `cinematic_profiles.gd`, `power_card_vfx_showcase.gd`):** `Arcane Magnet` (`9 324` troj., cívky + jádro v kardanovém kruhu + výboje), `Iron Bastion` (`9 040` troj., vodotěsné zakřivené gotické pavézy se 40 nýty a liliemi), `Midas Gauntlet` (`9 840` troj., 5 anatomicky rozložených prstů nad lázní tekutého zlata), `Alchemist Crucible` (`10 876` troj.), `Chronos Astrolabe` (`13 708` troj.), `Oracle Eye` (`5 968` troj.), `Frost Plague` (`4 032` troj.), `Loaded Fate` (`4 552 + 4 216` troj.), `Royal Crown` (`7 684` troj.), `Ash Phoenix` (`5 512` troj., čistě bez 2D křídel), `Storm Spear` (`4 520` troj.) & `Vampire Chalice` (`14 204` troj.); odstraněny předčasné `3.25s` fade-outy (plná choreografie `5.90–6.30s` s heroickým měřítkem `1.38–1.48×`).

### ✅ Vlna E3 — Skutečné 3D Postavy v Ručně Rytém Woodcut & Gouache Shaderu *(Hotovo — ověřeno RTX 4060 GPU QA i 6/6 headless sadami)*
- [x] **E3.1 3D modely postav místo plochých 2D kartonů (`shaders/character_3d_woodcut_gouache.gdshader`, `scripts/battle/character_rig_3d.gd`, `scripts/battle_table_3d.gd`, `assets/models/opponents/variants/`, `assets/textures/characters_3d/`):**
  - Vytvořen object-space triplanární shader `character_3d_woodcut_gouache.gdshader` (funguje na UV-free Blender bustách bez lesklého plastu, kreslí dvoje dřevorytové šrafy ve stínech, teplé kvašové pásy, kaligrafické Fresnelovy linky a podporuje živé bitevní FX `midas_gold`, `frost_ice`, `hit_flash`, `ok_flash`).
  - Vygenerováno 6 bezešvých 1024×1024 dřevorytových/kvašových textur (`char_skin_gouache_ink`, `char_cloth_woodcut_ink`, `char_steel_woodcut_ink`, `char_gold_woodcut_ink`, `char_cloak_soot_ink`, `char_bone_woodcut_ink`) a 11 vyřezávaných 3D variantních doplňků (`var_theodoric_quill`, Khopesh, Vizier Mitre, Galerus, Senator Circlet, Merc Gorget & Plume, Hussite Wings, Corsair Cutlass, Admiral Plumes, Enforcer Scarf & Pince-Nez).
  - Nahrazeny ploché 2.5D PNG kartony za **16/16 skutečných 3D postav**: plně artikulovaný 3D **Magister Theodoric** (`ghost_shroud/skull/jaw/hands/lantern` + brk + mluvící čelist + azurová lucerna v Tutoriálu 1) a všech **15 soupeřů/bossů** (`opp_*.glb` + tier doplňky / `boss_*.glb` regálie + lidské oči se sklérou/duhovkou/zorničkou). Ověřeno přes `verify_e3_hero6_closeup.png`, `verify_e3_all16_chars.png` na RTX 4060 a **6/6** headless testy (`exit 0`).

### ✅ Vlna E4 — Proper 3D Budovy na Mapě & Přirozené Dialogy Všech Bossů *(Hotovo — ověřeno RTX 4060 GPU QA i 6/6 headless sadami)*
- [x] **E4.1 Blender Sculpted 3D Landmarks (`tools/blender_generate_map_landmarks.py`, `tools/generate_map_landmark_textures.py`, `assets/models/map/`, `assets/textures/map_landmarks/`, `scripts/downpour_root.gd`):**
  - Vytvořeny 4 bezešvé architektonické woodcut textury (`map_stone_woodcut_ink`, `map_roof_woodcut_ink`, `map_wood_woodcut_ink`, `map_deco_facade_ink`) a 5 detailních 3D modelů v Blenderu 5.3.0 se sjednoceným woodcut/gouache shaderem (`_apply_landmark_woodcut_style`):
    - **Egypt (`landmark_antika.glb`):** Stupňovitá pyramida se zlatým pyramidionem, menší pyramida, chrámový pylon, dva obelisky, sochařská Sfinga a 3 datlové palmy.
    - **Řím (`landmark_rim.glb`):** 3+1patrové eliptické Koloseum s 20 klenutými oblouky, prasklou čelní stěnou odhalující mramorové hlediště (*cavea*) & arénu, prapory a vítězným portikem s orlem.
    - **Středověk (`landmark_stredovek.glb`):** Gotický Karlštejn na skalním útesu s Velkou věží, dřevěným podsebitím, valbovými střechami, palácem, 4 nárožními věžemi, cimbuřím, bránou s mříží a královskými prapory.
    - **Objevy (`landmark_objavy.glb`):** Útesová pirátská pevnost se 4 děly, maják se zářícím lucernovým oknem, dřevěné molo se sudy, tyrkysová zátoka a 3stěžňová galeona se 6 vzdutými plachtami.
    - **Prohibice (`landmark_prohibicia.glb`):** Třístupňový chicagský Art-Deco mrakodrap se svislými zářícími okny a věžičkou, cihlový speakeasy bar se světelnou markýzou a požárním schodištěm, dřevěná střešní nádrž na vodu a pouliční lampy.
- [x] **E4.2 Přirozený lidský přepis dialogů Bossů, Soupeřů & Theodorika (`scripts/campaign/campaign_story_data.gd`, `scripts/ui/deck_builder_panel.gd`):**
  - Přepsány všechny bubliny ve **22/22 komiksech** (`COMIC_SCENES`), všech **15×4 bojových replik** (`COMBAT_BARKS`), všech **5 érách náhodných hlášek** (`RANDOM_COMBAT_BARKS`) i hlášky rádce v Deck Builderu v EN i CS do úderného lidského tónu bez AI frází a technických kódů v řeči postav (včetně opravy `antika` nápovědy na Bazar po 2. kole). Ověřeno přes [verify_e4_landmarks_closeup.png](screenshots/verify_e4_landmarks_closeup.png) na RTX 4060 GPU a **6/6** headless testy (`exit 0`).

### ✅ Vlna E5 — Lobby 100+ Měnících se Animací Karet *(Minecraft Splash Style — Hotovo & Ověřeno)*
- [x] **E5.1 109 karetních animací v pozadí Lobby (`scripts/ui/lobby_card_choreographer.gd`, `scripts/downpour_root.gd`):** Generátor & přehrávač **109 unikátních choreografií** napříč **26 vizuálními enginy** (*Ouroboros Loop*, *Cathedral Rose*, *Twin DNA Helix*, *Prague Clockwork*, *Storm Maelstrom*, *Mirror Shatter Gate*, *Pharaoh Pyramid*, *Celestial Orrery*, *Imperial Fireworks*, 5× karetní duely rytíře/fénixe/šaška aj.) s Fisher-Yates náhodným střídáním bez opakování a klikacím Minecraft-splash štítkem vlevo dole. Ověřeno na RTX 4060 GPU (`verify_e5_lobby_choreographies.png`) i headless testem (`verify_wave_e5_e6_m5.gd`).

### ✅ Vlna E6 — Multiplayer (`MP`) Overhaul & ElevenLabs Audio Integrace *(Hotovo & Ověřeno)*
- [x] **E6.1 MP 10+ Animací, Assets, Piktogramy & VFX (`tools/generate_mp_woodcut_icons.py`, `scripts/mp/mp_anim_fx.gd`, `scripts/mp/mp_battle_table_3d.gd`, `scripts/mp/mp_lobby_overlay.gd`):** Vygenerováno **12 ručně rytých woodcut MP ikon** (`assets/ui/icons/icon_mp_*.png`) + rytý arénový prstenec `mp_card_clash_ring.png`; vytvořen modul `MpAnimFx` se **14 3D animacemi a VFX** (`CARD_PLAY`, `2×–4×` kombo střety, sedmový řetěz, esové kopí, H-vír, štítová kupole & odraz, `PARRY_WINDUP`, `PARRY_DEFLECT`, `SHED_OVERDRIVE`, `BLOOD_DRAW`, `GHOST_ACT`, `CHRONOS_SAVE`, `BANKAI_AWAKENING` + směrový recoil postav) a přidána 4tlačítková taktická lišta reakcí vedle `Log [L]`. Ověřeno přes `verify_e6_mp_icon_sheet.png`, `verify_e6_mp_icons_vfx.png` na RTX 4060 GPU i `verify_wave_e5_e6_m5.gd`.
- [x] **E6.2 ElevenLabs Audio Pack:** Integrováno všech **20 unikátních ElevenLabs MP3** z archivu do `assets/audio/` (**Priorita B:** `10/10` stolních relikvií + **Priorita C:** `shield_charge_1/2`, `shield_block`, `shield_reflect`, `bankai_ignite`, `overcharge_warn`, `edition_mage/knight/merchant/thief`), doplněno **6 bezduplicitních aliasů** v `downpour_root.gd` (`shield_charge_3`, `prop_coins`, `prop_dice`, `prop_tankard`, `boss_omen`, `sword_draw`) a napojeny všechny živé herní spouštěče v `battle_table_3d.gd`, `mp/mp_battle_table_3d.gd` i `battle/bankai_fx.gd`. Ověřeno přes `--import`, všech **26/26** klíčů + `BankaiFx` stinger a **6/6** hlavních headless testovacích sad (`exit 0`).

---

## ✅ Dokončená Vlna D (v0.210) — 15/15 Živých 5vrstvých 2.5D Postav, 22/22 `[VRSTVY]` Komiksů & 10× Epické Power Card VFX
> **Master Blueprint:** [docs/WAVE_D_EXTREME_PUSH_PLAN.md](docs/WAVE_D_EXTREME_PUSH_PLAN.md)
> **Stav:** Hotovo a ověřeno 6/6 headless sadami (`verify_battle_redesign`, `verify_era_opponents`, `verify_story_comics`, `verify_cinematic_system`, `verify_power_25d_p2b`, `verify_master_overhaul` — `exit 0`, 0 chyb).

- [x] **D1a + D1b. Živé 5vrstvé usazené 2.5D-v-3D postavy v krčmě — všech `15/15` + Theodorik (`tools/build_character_multilayer_25d.py`, `shaders/character_25d_lit_puppet.gdshader`, `scripts/battle_table_3d.gd`):**
  - Kompletní `assets/characters/25d/` (`30` PNG = všech 15 postav) a `assets/characters/25d_multi/` (`16` 5vrstvých složek: `theodoric` + všech 15 soupeřů/bossů včetně `prohibicia_nitti`, `prohibicia_guzik`, `prohibicia_capone`) + všech 5 Boss Model Sheetů v `assets/story/sheets/` (`sheet_ramesses.png`, `sheet_caesar.png`, `sheet_charles4.png`, `sheet_anne_bonny.png`, `sheet_capone.png`).

- [x] **D2 / C7. Kompletní `22/22 [VRSTVY]` Ručně Kreslené Komiksy Kampaně (`0 [KONCEPT]` v `[F10]`, `65` panelů):**
  - Všech 21 zbývajících scén (61 panelů) vygenerováno přes vylepšený `tools/build_comic_layers.py --batch` (vrstvy `L0_bg`, `L1_mid`, `L2_fx`, `emissive`, `L3_fg`): **Éry I–IV** s novými widescreen dřevorytovými malbami + **Éra V / Flashbacky / Epilogy** se stylizovanými dřevorytovými krčmovými vrstvami a výřezy Capona, Nittiho, Guzika a Theodorika (možno kdykoli volitelně vyměnit za dedikované malby pro Chicago/Výheň/Svítání/Trůn).

- [x] **D3. 10× Epické 4-Aktové Cutscény & MultiMesh Roje pro všech 15 Power Karet (`shaders/power_cutscene_post.gdshader`, `scripts/cinematic_director.gd`, `scripts/battle/power_card_vfx_showcase.gd`):**
  - Přidáno `power_cutscene_post.gdshader` + Akt 0 (`75ms` Reality Shatter) + Akt 2 (`80ms` Hitstop) + 7vrstvé pozadí (3 protiběžné mandaly, 5 objemových god-ray šachet, `_d3_impact_flash_light` záblesk) + 150–260 instancí `MultiMeshInstance3D` pro každou ze 15 karet, 56 kostek u `SPEC_GAMBLER`, Hitsugaya ledová křídla & 10 krystalových pilířů u `SPEC_PLAGUE`, křídla Fénixe, stínové trny u `SPEC_HEX` a královské prapory u `SPEC_CROWN`.

---

## ✅ Dokončená Vlna C (v0.209–v0.210) — UI Minimalizace, `15/15` Postav, Deck Builder Tutoriál, Rework 13 Power Karet & `22/22` Komiksů

### 🤖 Hotový `/goal` příkaz ke zkopírování pro kámoše
> Zkopíruj přesně tento blok do Antigravity (použije příkaz `/goal`, rozdělí Vlnu C na dílčí podvlny, vše implementuje a po každé podvlně ověří headless testy i GPU screenshoty):

```text
/goal Splň kompletně celou Vlnu C z TO-DO-LIST.md (úkoly C1 až C7) v repozitáři d:\downpour-godot, postupuj po logických podvlnách s průběžným ověřením:

1. [C1 Minimalizace textu & Tooltip fix] V battle_table_3d.gd oprav bug úzkého hover_inspect_panel po reset_size() (nastav custom_minimum_size = Vector2(280, 0) a čisté pravé ukotvení) a zkrať všechny popisky v karetním tooltipu (odstraň "Worth X × count pts." apod. na ultra-stručné odrážky) i zbytečně ukecané texty v celém UI/HUD/tutoriálu/Deck Builderu na minimum slov + ikonky.
2. [C2 15× 2.5D-v-3D Postav ve stylu Theodorika] Zobecni tools/build_theodoric_25d_layers.py na build_character_25d_layers.py + vyrob ručně kreslené 2.5D-v-3D vrstvy (assets/characters/25d/) pro všech 15 historických soupeřů & bossů všech 5 Ér v battle_table_3d.gd (zachovej GLB kompatibilitu opp_silhouette_root). Požadavek stylu: VĚTŠÍ detail než Theodorik a výrazně "human-made" organická ruční kresba bez AI symetrie (asymetrické pózy, jizvy/výrazy, rozdílná tloušťka tušové linky, ruční šrafování, osobité rekvizity, emissivní akcenty, dýchací sway & hit-recoil).
3. [C3 Deck Builder Tutoriál po 2. kampaně bitvě] V downpour_root.gd, deck_builder_panel.gd a lialo_catalog.gd napoj interaktivní krátký tutoriál Deck Builderu automaticky ihned po výhře 2. kampaně bitvy (stage_idx == 1, před bossem Ramesse II.) s perzistentním příznakem [story] deck_builder_tutorial_done.
4. [C4 + C5 Rework 13 Power Karet + Bohatší pozadí u všech 15 karet] V cinematic_director.gd, cinematic_profiles.gd, battle_table_3d.gd, power_card_vfx_showcase.gd a shaderech přepracuj do vyššího ručně kresleného 2.5D detailu a unikátních animací těchto 13 karet:
   - SPEC_MIRROR: cool starožitný ručně kreslený 2.5D magický artefakt zrcadla (ne modrou desku).
   - SPEC_ALCHEMIST: detailní ručně kreslený alchymistický kotel/alembik a bohatá transmutace.
   - SPEC_ORACLE: víc 2.5D ručně kreslená věštecká koule v astrolábu.
   - SPEC_PHOENIX: mnohem detailnější ručně kreslený fénix + na konci viditelně odletí pryč.
   - SPEC_MIDAS: oprav všechny bugy + dočasná epická proměna soupeře v ryzí zlato (zlatý shader na opp_silhouette_root + sypající se prach/mince).
   - SPEC_CHRONOS: víc ručních clockwork/hourglass detailů + bohatší časové efekty.
   - SPEC_JESTER: mnohem víc detailů & výrazný vrstvený 2.5D chaos (maska, karty, nitě).
   - SPEC_HEX: přepracovat divnou knihu na pořádný okovaný ručně kreslený prokletý grimoár.
   - SPEC_MAGNET: kompletní rework od nuly (cool runový magnetovec s elektrickými/magnetickými oblouky strhávajícími karty a jiskry).
   - SPEC_SHIELD: víc ručních detailů středověké pavézy + štít po seslání zůstane chvíli viditelně stát/vznášet se u hráče.
   - SPEC_GAMBLER: epický déšť kostek z nebe všude po stole + na konci zůstane ležet zlatá kostka na stole před hráčem.
   - SPEC_PLAGUE: Bleach Captain Hitsugaya vibe — mrazivá bouře & ledové krystaly, soupeř viditelně obroste ledem.
   - SPEC_CROWN: kompletní rework Sovereign Decree (2.5D královský dekret, pečeť, žezlo, prapory).
   Navíc u VŠECH 15 Power karet (včetně SPEC_VAMPIRE a SPEC_STORM) přidej propracovanější pozadí s minimálně 5 vrstvenými mini-animacemi a mikro-detaily v pozadí.
5. [C6 Power Card Hudba] V cinematic_director.gd / downpour_root.gd napoj automatické načítání a přehrávání bgm_power_<slug>.mp3 z assets/audio/ (prompty jsou v docs/SFX_GENERATION_LIST.md Priorita E) s plynulým ztlumením bitevní hudby během cutscény.
6. [C7 21 Komiksů (#14b)] Dokonči sjednocení zbývajících 21 komiksových cutscén kampaně na 2.5D vrstvenou kvalitu Prologu #1.

Po každé dokončené podvlně spusť všechny aktivní headless testovací sady v C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe (--headless --path d:\downpour-godot, max timeout 120s), udělej RTX GPU vizuální QA screenshoty a ověř 0 chyb i 0 ObjectDB/Resource leaků. Nakonec aktualizuj TO-DO-LIST.md a commitni s pushnutím na origin/main.
```

### Checklist Úkolů Vlny C

- [x] **C1. Minimalizace textů v celém UI & Oprava úzkého tooltipu karty (`scripts/battle_table_3d.gd`, `scripts/scoring_engine.gd`, `scripts/ui/deck_builder_panel.gd`):**
  - **Root cause úzkého tooltipu (`hover_inspect_panel`):** Přidán `_fit_hover_inspect_panel()` s `custom_minimum_size = Vector2(280, 0)`, pravým ukotvením (`GROW_DIRECTION_BEGIN`, `offset_right = -16`) a `custom_minimum_size.x = 252` na title/sub/desc labelu.
  - **Zestručnění tooltipu i UI:** Odstraněny redundantní texty (`Worth X × count pts.`, `Body:`, `Typ:`, `Efekt:`) -> čisté odrážky (`• 21 b.`, `• ♥ Červené`, `• Soupeř +2 (přebij 7)`); zkráceny texty tutoriálu a rádce v Deck Builderu.

- [x] **C2. Rework všech 15 postav kampaně ve stylu Magistra Theodorika (`tools/build_character_25d_layers.py`, `shaders/theodoric_25d_card.gdshader`, `scripts/battle_table_3d.gd`, `assets/characters/25d/`):**
  - *(15/15 hotovo)* Kompletní Éry I–V (Egypt, Řím, Čechy, Piráti i Chicago: `prohibicia_nitti`, `prohibicia_guzik`, `prohibicia_capone` + `sheet_capone.png`) včetně 5vrstvého rig exportu v `assets/characters/25d_multi/`.

- [x] **C3. Interaktivní Tutoriál Deck Builderu ihned po 2. kampaně bitvě (`scripts/downpour_root.gd`, `scripts/ui/deck_builder_panel.gd`, `scripts/lialo_catalog.gd`):**
  - Spouští se automaticky po 1. vítězství ve **2. kampaně bitvě** (`won_stage_idx == 1` — Amenhotep, před Ramessem II.) po zavření obchodu.
  - Perzistentní příznak `[story] deck_builder_tutorial_done` v `lialo_catalog.gd` (resetovatelný z Dev Toolu 2 `[F10]`), 4krokový interaktivní banner v `DeckBuilderPanel`.

- [x] **C4. Rework 13 konkrétních Power Karet — vyšší ruční 2.5D detail, opravy bugů & unikátní efekty (`tools/generate_power_c4_woodcut_art.py`, `scripts/battle/power_card_vfx_showcase.gd`, `scripts/battle_table_3d.gd`, `shaders/theodoric_25d_card.gdshader`):**
  - Vygenerováno 9 ručně šrafovaných woodcut 2.5D vrstev v `assets/textures/power_c4/` (`mirror_artifact_25d`, `oracle_astrolabe_25d`, `phoenix_woodcut_25d`, `jester_chaos_25d`, `hex_grimoire_25d`, `magnet_lodestone_25d`, `shield_pavise_25d`, `crown_decree_25d`, `plague_ice_flower_25d`).
  - Přepracováno všech 13 karet včetně odletu Fénixe (`SPEC_PHOENIX`), dočasné zlaté proměny soupeře (`SPEC_MIDAS`), stojícího štítu u hráče (`SPEC_SHIELD`), deště 24 kostek + zlaté kostky na stole (`SPEC_GAMBLER`), Hitsugaya ledové bouře s obrostlým soupeřem (`SPEC_PLAGUE`) a královského dekretu (`SPEC_CROWN`).

- [x] **C5. Bohatší pozadí u VŠECH 15 Power Karet (+5 mini animací & detailů v pozadí každé karty):**
  - Implementováno `_build_rich_card_background` a `_animate_rich_card_background` v `power_card_vfx_showcase.gd` pro všech 15 Power karet: parallax mlžný závoj, 2 protiběžné runové mandaly (`fx_ring.gdshader`), 3 světelné šachty (`fx_arcane_pillar.gdshader`), 18 hloubkových částic a 4 tematické siluety v pozadí.

- [x] **C6. Epická hudba ke všem 15 Power Kartám (`docs/SFX_GENERATION_LIST.md` Priorita E + `scripts/cinematic_director.gd` / `scripts/battle_table_3d.gd` / `scripts/downpour_root.gd`):**
  - Napojen signál `power_bgm_requested(slug, active)` -> `power_card_bgm_requested` -> dedikovaný `power_bgm_player` načítající `assets/audio/bgm_power_<slug>.mp3` s plynulým ztlumením bitevní hudby (`-22 dB` / `-10 dB`) a návratem po dohrání nebo přeskočení.

- [x] **C7. Sjednocení zbývajících 21 komiksových cutscén kampaně (`#14b`):**
  - Všech **22/22 scén (65 panelů)** má vygenerované a naimportované vrstvy (`L0_bg`, `L1_mid`, `L2_fx`, `emissive`, `L3_fg`) v `assets/story/comics/`.

---

## ✅ Dokončená Vlna B (v0.208) — Rework Theodorika, Organická Srdce, 12 Animací Scoreboardu, 5× Karetní VFX/IGNIS & Komiksové Bubliny
> **Stav:** Hotovo, ověřeno aktivními headless sadami + GPU vizuální QA.
- [x] **#2b. Grafický rework Magistra Theodorika (`build_theodoric_25d_layers.py`, `theodoric_25d_card.gdshader`, `battle_table_3d.gd`):** Theodorik u stolu přepracován na věrnou 2.5D-v-3D ručně kreslenou podobu podle `sheet_theodoric.png` z 1. cutscény (hloubkový inkoustový stín, vlající plášť, pulzující tyrkysová lucerna a pronikavé oči v kápi) při zachování kompatibility GLB uzlů.
- [x] **#9. Organické ručně kreslené Srdce HP (`assets/ui/heart_2d_player.png`, `heart_2d_boss.png`):** Nové jednodušší, přirozeně asymetrické ručně kreslené srdce hráče i okované srdce bosse bez složitých zlatých žilek (`512×512` čisté RGBA výřezy).
- [x] **#10. 12 Animací pozadí pro Džbán & Počítací Score Panel (`shaders/score_board_bg_themes.gdshader`, `battle_table_3d.gd`):** Implementováno 12 unikátních rotujících atmosférických světů (oheň výhně, astroláb, déšť, runy, krev, zlaťáky, světlušky, bouře, přesýpací hodiny, vitráž, mlha lucerny, zatmění) za Kalichem i rovnicí skóre.
- [x] **#14a. 5× Detailnější Karetní VFX & Plná 4-Aktová IGNIS Cutscéna (`shaders/fx_arcane_pillar.gdshader`, `shaders/fx_ring.gdshader`, `fx_lib.gd`, `sword_card_animator.gd`, `battle_table_3d.gd`):** Jednoduché válce a toroidy nahrazeny protiběžnými runovými sloupy, trojitými rytými mandalami, inkoustovými kapkami a zlatými jiskrami; IGNIS dostal plnou 4fázovou animaci (pečeť -> ohnivá kometa s letovými prstenci -> sloup ohně + dvojitá mandala -> dohořívající runa).
- [x] **#14c. Náhodné hlášky postav v komiksových bublinách (`campaign_story_data.gd`, `battle_table_3d.gd`):** Přidány charakterové profily hlasových tónů + náhodné hlášky pro soupeře i bossy všech 5 ér při tazích, zásazích a zásahu IGNISem v nově stylizované pergamenové komiksové bublině se šipkou k hlavě postavy.

---

## ✅ Dokončená Vlna A (v0.207) — Fonty, Tutoriál bez Veta/Sázky, IGNIS Audio, Popupy, `Log [L]` & 15s Battle Mist
> **Stav:** Hotovo, ověřeno 8/8 headless sadami + GPU vizuální QA.
- [x] **1. & 4. Sjednocení fontu & zkrácení textů (`battle_table_3d.gd`):** Písmo `tutorial_ghost_quill` i popisků sjednoceno na `LialoBody.ttf` (konec rozhozených mezer u `y`, `f` a `e` z `LialoQuill.ttf`); texty v tutoriálu zkráceny a zjednodušeny.
- [x] **2a. Odstranění Veta & Sázky Mečem z 1. tutoriálu (`battle_table_3d.gd`):** První tutoriál nyní přeskakuje Veto/Meč (`0 -> 2`, badge `KROK 1..6 / 6`), učí hráče čistě základy hraní a Veto/Meč představí až jednorázový tip před 1. normálním duelem.
- [x] **3. IGNIS Cutscene Audio (`battle_table_3d.gd`, `downpour_root.gd`, `SFX_GENERATION_LIST.md`):** Napojena dramatická vrstvená zvuková směs (`power_phoenix_*` + `anim_sword_*` + automatické načtení budoucího `sfx_ignis_cutscene.mp3`) a dopsán ElevenLabs prompt do `SFX_GENERATION_LIST.md`.
- [x] **5. Oprava překrývání `Play Now! ▸` a spodních tlačítek:** Vycentrovaná karta závěru/úvodu tutoriálu zvednuta a `quick_action_bar` (`PLAY CARD [W]`, `VIEW TABLE [SPACE]`) během ní korektně skrytý.
- [x] **6. Bodový Tooltip karty:** Hover detail karty přeformátován na 3 přehledné odrážky (`• Body`, `• Typ`, `• Efekt`).
- [x] **7. Svitek vpravo dole bez prázdného místa:** Přidán dynamický výpočet výšky `_fit_bottom_right_drawer_height()` podle skutečně viditelných tlačítek.
- [x] **8. Detailnější & větší ikony `?` a `⚙` (`52×52 px`):** Piktogramy překresleny ostrou vektorovou kresbou (8zubé mosazné kolo a zdobený medailon `?`), které plně vyplňují kruhy.
- [x] **11. Zrušení lišty `No Relics` & čisté `Log [L]` (`combat_log_drawer.gd`):** Odstraněna překážející lišta nad soupeřovým srdcem; ponecháno pouze kompaktní tlačítko `Log [L]` vlevo od HUDu soupeře.
- [x] **12. Oprava spoileru v Mlze + šťavnatější popupy:** Opravena chyba, kdy hláška `RIVAL PLAYED` prozrazovala skrytou kartu Rytíře (nyní `? (MLHA)`), zkráceny popisy a vylepšeny pop-in animace bannerů.
- [x] **13. Animované 15s okno Battle Mist s barevnými piktogramy:** Přidán živý 15sekundový odpočet (bar + sekundy s automatickým vypršením) a velké ručně kreslené barevné symboly Červených, Zelených, Kulí a Žaludů.

---

## 🔥 VYSOKÁ PRIORITA (P0) — Kompletní Plán Tvorby Obsahu na Sociální Média (100% Antigravity Pipeline)
> **Cíl:** Kompletně naplánovat a následně přes Antigravity autonomně vyrábět virální video i grafický obsah pro maximalizaci **Steam Wishlistů** a organického dosahu ještě před vydáním.
- [x] **1. Master Strategie & Dokument `docs/SOCIAL_MEDIA_CONTENT_PLAN.md`:** Navrhnout kompletní obsahový plán — 5 hlavních pilířů obsahu (*Power Karty & 3D Transformace Krčmy*, *Historický Lore & Bossové: „Kdo porazí Al Capona českými kartami?“*, *Devlog Před/Po & Woodcut Shader*, *Taktické Rychlotipy / Prší Combo*, *Fujira & Úroborový Had*), 4týdenní publikační kalendář, databázi 3s úvodních hooků (CZ + EN), šablony popisků/hashtagů, vizuální branding s novým miniaturním logem (`assets/ui/lialo_logo_miniature.png`) a měřitelné KPI + konverzní trychtýř na **Steam Wishlist / Discord**. *(Hotovo: `docs/SOCIAL_MEDIA_CONTENT_PLAN.md`)*
- [ ] **2. Plně Automatická Výrobní Pipeline v Antigravity (Bez ručního střihu):**
  - Automatický **Godot Capture Pipeline** (`9:16` vertikální výřezy 1080×1920 + `16:9` 1920×1080 z Dev Toolu 1 `[F9]` a Dev Toolu 2 `[F10]` bez šumu HUDu).
  - Skriptované scénáře + TTS/titulky/SFX střih přes **InVideo / FFmpeg pipeline** (dynamické titulky po slovech, 3s hook karta, end-card se Steam tlačítkem).
  - Generování statických miniatur, karuselů (kreslené karty, relikvie, komiksové stránky) a A/B testovaných náhledů.
- [ ] **3. Rozdělení Platform & Formátů (Kde co pobeží):**
  - **TikTok:** Krátká vertikální `9:16` videa (15–45 s) s agresivním 3s vizuálním hookem (dopad Power karty, Boss Phase 2 komiksový cut-in, „Český Prší Roguelike vs Al Capone“) + denní/obdenní kadence a trendové herní tagy (`#indiegame #roguelike #deckbuilder #godot`).
  - **Instagram (Reels + 4:5 Carousels + Stories):** Křížové `9:16` Reels bez vodoznaku + vysokokvalitní `4:5` karusely ukazující detaily ručně kreslených karet/relikvií/komiksových panelů a hlasování ve Stories (*„Který boss má nejlepší cut-in?“*).
  - **YouTube Shorts (+ Long-form 16:9 Devlog & Trailer):** Krátké `9:16` sestřihy s odkazem v připnutém komentáři na **16:9 hlavní trailer / Steam stránku** pro dlouhodobé organické vyhledávání.
  - **Reddit (`r/indiegaming`, `r/godot`, `r/roguelites`, `r/deckbuilding`, `r/DestroyMyGame`):** Natívní GIFy/krátká videa s technickým rozborem shaderu, 3D stolu a poctivou zpětnou vazbou od hráčů (nejvyšší konverze na Steam Wishlisty!).
  - **X / Twitter + Discord + Steam Community Hub:** Pravidelné `#screenshotsaturday` a `#indiedev` mini-klipy, přímé devlog posty na Steamu a komunitní role pro testery na Discordu.
- [ ] **4. Pilotní Dávka Obsahu (Prvních 10 Příspěvků):** Vyprodukovat, zkontrolovat a připravit ke zveřejnění úvodní balík 10 videí + 3 karuselů včetně přesných textů a plánu publikace.

---

## ✅ Dokončená Vlna (v0.206) — Tutoriál (Vampire Leech & Levý Panel), Ztlumení Hudby při Loadingu, Auto-Komiks jen s `OK` & Rework Fujira Intra
> **Stav:** Hotovo, ověřeno 8/8 headless sadami + GPU vizuální QA.
- [x] **1. Tutoriál — Oprava Vampire Leech (`SPEC_VAMPIRE`) & nové animace (`scripts/battle_table_3d.gd`, `scripts/cinematic_director.gd`):** Přidán 0.65s skip-guard (`can_user_skip()`) proti nechtěnému přeskočení 3D animace, garantováno `ai_score >= 30`, `player_score >= 25`, `puf_charges >= 1` a `target_score` v kroku 6, doplněna synchronizace HUD skóre + `-15` popup + Boss recoil + Action Caption Bar při dopadu, a opraven přechod do `substep == 1` (reset `TurnStage.CARD_PLAY`, `cards_tucked = false`, kamera `CARDS` a zobrazená baňka IGNIS).
- [x] **2. Tutoriál — Přesun textu z horního středu vlevo (`scripts/battle_table_3d.gd` — `_layout_tutorial_ghost_center_panel`):** Panel instrukcí (`tutorial_ghost_center_panel`) přesunut pro aktivní kroky 1–7 na levou stranu (`offset_left = 14.0`, šířka `330 px`, pod sjednocený blok Poháru + Srdce + Štítu na osu `spirko_tip_popup`).
- [x] **3. Loading Screen — Ztlumení herní hudby proti překrývání (`scripts/downpour_root.gd`):** Přidán `_loading_music_muted` a sjednocený helper `_is_music_muted_or_paused()` / `_sync_music_pause_state()` pro `bgm_player`, `amb_player` i `battle_bgm_players` (včetně `_play_bgm` při `on_mid` přechodu), s čistým obnovením po `loader.finished` / `tree_exited`.
- [x] **4. Komiksový Lore — Automatický běh bez tlačítek + tlačítko `OK` až na konci (`scripts/ui/comic_cutscene_player.gd`, `scripts/downpour_root.gd`):** Přidán přepínač `dev_controls` (výchozí `false` pro hru i galerii, `true` jen pro Dev Tool 2 `[F10]` a embedded náhled). V herním režimu běží panely automaticky (`auto_advance = true`) bez průběžných tlačítek a na posledním panelu se zastaví se zobrazením jediného tlačítka **`OK`**.
- [x] **5. Fujira Studios Intro — Původní barvy, bez ptáků/zvířat, detailnější & menší hora Kriváň, jen jemný sníh (`scripts/ui/fujira_studio_intro.gd`):** Obnovena teplá paleta (`rock_tint (0.86, 0.44, 0.20)`, `shadow_tint (0.42, 0.24, 0.20)`, teplé slunce & zlatý rim), odstraněni kamzíci/zvířata nad horou, hora zmenšena (`scale = 0.60`) a posazena přesně na horizont s vyšším detailem (`uv_scale (3.8, 3.8)`), sníh zredukován na lehký poprašek (`24` 3D částic + `14` jemných 2D vloček).
- [x] **6. Ověření po implementaci v0.206:** 8/8 headless sad (`exit 0`) + GPU vizuální QA (`qa_fujira_intro.png`, `qa_comic_mid.png`, `qa_comic_end.png`, `qa_tutorial_step6_left.png`).

---

## ✅ Dokončená Vlna Grafiky & Příběhu (Campaign Story v2.0 — M2B–M6)
> **Master Blueprint:** [CAMPAIGN_STORY_V2_MASTER_PLAN.md](docs/CAMPAIGN_STORY_V2_MASTER_PLAN.md)
- [x] **M2B + M3 (Model Sheets 5 Bossů + Vlna 1 Grafiky Akt I–V & Epilog):** Vygenerovány `sheet_ramesses.png`, `sheet_caesar.png`, `sheet_charles4.png`, `sheet_anne_bonny.png`, `sheet_capone.png` v `assets/story/sheets/` + všech `22/22` komiksů (`65` panelů, 5 vrstev) v `assets/story/comics/` *(dokončeno ve Vlně D)*.
- [x] **M4 (Vlna 2 Boss Phase 2/3 Cut-In Grafika):** Vygenerovány všechny vrstvené panely pro `COMIC_BOSS1..4_PHASE2` a `COMIC_CAPONE_PHASE3_FLASH` *(dokončeno ve Vlně D)*.
- [x] **M5 (Mezihry, 3 Konce & Kronika Codex — `story_interlude_modal.gd`, `chronicle_codex_panel.gd`, `downpour_root.gd`):** Vytvořen po-bossový dialog `StoryInterludeModal` pro všech 5 ér s větvícími volbami (Cesta Úsvitu vs Cesta Trůnu, odměny v zlaťácích a odemykání pečetí/konců včetně `COMIC_EPILOGUE_FINALE`, `COMIC_EPILOGUE_THRONE` a `COMIC_EPILOGUE_DEATH` při porážce od Capona) + `ChronicleCodexPanel` v Kronice (5 Pečetí, ukazatel cesty Úsvit/Trůn, přehrávač 3 epilogů). Ověřeno přes `verify_m5_interlude.png`, `verify_m5_codex.png` a `verify_wave_e5_e6_m5.gd`.
- [x] **M6 (Audio Příběhu):** Charakterové voice profily (`VOICE_PROFILES` v `campaign_story_data.gd`) i všech 5 komiksových SFX (`sfx_comic_ink_brush`, `sfx_comic_seal_crack`, `sfx_comic_shing`, `sfx_comic_wooden_slam`, `sfx_comic_whoosh`) a `boss_omen` integrovány a napojeny v `downpour_root.gd` & `comic_cutscene_player.gd`.

---

## ⚡ Performance Optimalizace & Cleanup Vlna (Hotovo & Ověřeno)
- [x] **Skryté 3D `SubViewport`y (`downpour_root.gd`, `deck_builder_panel.gd`, `dev_asset_inspector.gd`, `battle_table_3d.gd`):** Všech `20+` modálních a inspector `SubViewport`ů přepnuto z `UPDATE_ALWAYS` na `UPDATE_WHEN_VISIBLE` / `UPDATE_DISABLED` (nulové renderování 3D náhledů na pozadí při zavřeném okně).
- [x] **Původní grafika & stíny beze změny + zjednodušení kódu (`battle_table_3d.gd`, `downpour_root.gd`):** Veškeré původní osvětlení i stíny zůstaly 100% beze změny; odstraněno `16` mrtvých nepoužívaných funkcí (`~265` řádků balastu).
- [x] **Eliminace per-frame alokací & dirty-tracking HUD (`heartbeat_hp_display.gd`, `power_card_vfx_showcase.gd`, `battle_table_3d.gd`):** Cachované `StyleBoxFlat`y mimo `_draw()`, jednorázové ověření `sfx_power_*` stemů při startu, dirty-tracking textů/progress barů v `_process()`, cache `CardFaceMesh` materiálu odhozených karet a `GhostWaveBorder`, přeskočení zbytečné smyčky nad `GPUParticles3D` prachem.
- [x] **Oprava ObjectDB & Resource leaků (`sword_card_animator.gd`, `verify_cinematic_system.gd`):** Headless audio guard, úklid `AudioStreamPlayer` v `_exit_tree()` a `clear_static_caches()` (`3 ObjectDB leaky + 1 resource leak -> 0/0`).
- [x] **Úklid mrtvých duplicitních `.wav` (`-14,5 MB`):** Odstraněno 8 nepoužívaných / MP3 zastíněných `.wav` souborů (`bgm_battle_tavern`, `bgm_lobby_znelka`, `bgm_campaign_map`, `sfx_card_deal`, `sfx_card_slam`, `sfx_lose`, `sfx_puf`, `sfx_win`).
- [x] **Ověření:** 8/8 headless testů (`exit 0`, 0 leaků) + RTX 4060 GPU QA (`perf_battle_qa.png`).

---

## 🎯 LIALO v0.205 — Oprava Spouštění Animací při Startu, Story & Lore Dev Tool 2 (`F10`), Miniaturní Logo Hry (`icon.png`) & Prioritní Plán Sociálních Médií

### Checklist Fází (v0.205 — Hotovo & Ověřeno)
- [x] **Oprava Spouštění Animací při Startu & Vstupu do Kampaně (`lialo_catalog.gd`, `downpour_root.gd`, `fujira_studio_intro.gd`):** Odstraněno znečišťování `seen_comics` při headless testech, přidána jednorázová migrace `story_comic_version = 205` + `reset_seen_comics()`, tlačítko **KAMPAŇ** nyní při prvním vstupu přehraje `COMIC_PROLOGUE_INTRO`, **TUTORIÁL** Prolog vždy zopakuje a úvodní Fujira Studios intro dostalo ochrannou pojistku proti náhodnému přeskočení v prvních `0.45 s` i adaptivní vykreslování v libovolném rámu.
- [x] **Story & Lore Dev Tool 2 (`scripts/ui/story_lore_dev_tool.gd`, tlačítko `DEV 2: LORE [F10]` nad stávajícím `DEV`):** Kompletní dedikovaný nástroj se 3 záložkami — (1) všech 22 Motion-Comics scén s živým přehrávačem (`CZ/EN`, `Confirm/Auto`, `Celá obrazovka`, náhled vstupů a otřesů, tlačítko `Reset viděných komiksů`), (2) Kampaň 5 Ér × 15 Historických Soupeřů + rychlé spuštění Boss Phase 2/3 Cut-Inů + všech 60 `COMBAT_BARKS` v CZ i EN, (3) Lore Pěti Pečetí, Mezihry, Model Sheet Mistra Theodorika, Miniaturní Logo a živý náhled Fujira Studios Intra i Úroborového Hada.
- [x] **Miniaturní Logo Hry & Ikona (`tools/build_logo_icon.py`, `icon.png`, `assets/ui/lialo_logo_miniature.png`, `project.godot`):** Vysokokontrastní `512×512` woodcut & zlacený emblém (Úroboros kousající svůj ocas kolem královského rubínového srdce a karet) čitelný až do `32×32 px`, zaregistrovaný jako `config/icon="res://icon.png"`.
- [x] **Vysoká Priorita (P0) Plán Sociálních Médií (`TO-DO-LIST.md`):** Kompletní prioritní rozpis výroby obsahu přes Antigravity pipeline pro **TikTok**, **Instagram** (Reels, 4:5 Carousels, Stories), **YouTube Shorts**, **Reddit**, **X** a **Discord / Steam**.
- [x] **Ověření:** 8/8 headless sad (`exit 0`) + RTX 4060 GPU QA snímky (`v0205_*_qa.png`) pro všechny 3 záložky Dev Toolu 2, tlačítka v lobby i miniaturní čitelnost loga.

---

## 🎯 LIALO v0.204 — Kreslený Styl Komiksů (Bez AI), Variabilní Příchody & Otřesy, Skládané Panely, Confirm Bar, Špičaté Bubliny, Čisté SFX, Kamzíkový Kriváň & Úroborový Had

### Checklist Fází (v0.204 — Hotovo & Ověřeno)
- [x] **Kreslený Print Stylizer (`build_comic_layers.py`, `comic_woodcut_post.gdshader`):** Edge-preserving cel kvantizace, výrazné Sobel černé tušové obrysy a Ben-Day tiskový rastr ve stínech přes `sheet_theodoric.png` i panely `p1..p4`.
- [x] **Variabilní Panely, Skládané Layouty & Čisté SFX (`comic_cutscene_player.gd`, `campaign_story_data.gd`, `downpour_root.gd`):** Skládané rozvržení (`STACKED_SPLIT_4` — 2 panely uprostřed nad sebou, `SPLASH_HERO` — 2 vpravo nad sebou, `FLASHBACK_TORN` — 2 řádky), 6 směrů příchodů (`slide_left`, `slash_right` s jiskřivým švihem, `drop_top`, `rise_bottom`, `zoom_punch`), 4 směrové otřesy, ruční tlačítko **Confirm / Pokračovat ▸ [SPACE]** + komiksové bubliny se špičatým ocáskem a ztlumení BGM hudby během komiksů (jen SFX).
- [x] **Obnovené & Vylepšené Fujira Intro (`fujira_studio_intro.gd`):** Návrat 3 skákajících 3D Tatranských kamzíků (`intro_chamois.glb`) nad horou Kriváň bez oříznutí na horním okraji, měkký 10-krokový mlžný přechod horizontu, 6cípé sněhové vločky a nulový počet `TankardRelic` warningů.
- [x] **Rework Úroborového Hada (`build_ouroboros_art.py`, `assets/ui/ouroboros_*.png`, `snake_loading_screen.gd`):** Nové ručně kreslené woodcut textury hlavy (zavřená/otevřená tlama), bezešvého šupinatého těla a ostnatého zlatého ocasu bez bílého hala, alchymistický prstenec Pěti Pečetí a typografie `LialoDisplay.ttf`.
- [x] **Ověření:** 8/8 headless sad (`exit 0`, 0 `TankardRelic` warningů) + 4× RTX 4060 GPU QA (`v0204_*_qa.png`).

---

## 🎯 LIALO v0.203 — Campaign Story v2.0, Mistr Theodorik + 15 Historických Jmen, Motion-Comic Engine v2.0 & Prolog Grafika

### Checklist Fází (v0.203 — Hotovo & Ověřeno)
- [x] **Master Plan & Historické Přejmenování (`lialo_catalog.gd`, `battle_table_3d.gd`, `deck_builder_panel.gd`):** Přejmenování herních textů ze *Spirka* na **Mistra Theodorika (*Magister Theodoric*)**, úprava všech 15 soupeřů v `ERA_STAGES` na historické postavy (Khaemwaset, Amenhotep, Ramesse II., Crixus, Cassius, Caesar, Bohuš z Karlštejna, Jindřich z Lipé, Karel IV., Calico Jack, Bartholomew, Anne Bonny, Frank Nitti, Jake Guzik, Al Capone) + perzistence voleb/kodexu/konců v sekci `[story]`.
- [x] **Rozšíření Příběhu na 22 Scén (`campaign_story_data.gd`):** 22 komiksových scén napříč 3 vlnami, 5× Boss Phase 2/3 komiksové cut-iny, reaktivní `COMBAT_BARKS` pro všech 15 soupeřů (CZ/EN), `INTERLUDE_CHOICES` a `SEALS_CODEX`.
- [x] **Motion-Comic Engine v2.0 + 3 Shadery (`comic_cutscene_player.gd`, `shaders/comic_*.gdshader`):** `comic_ink_reveal.gdshader`, `comic_woodcut_post.gdshader` (sépie + rastr + impact invert), `comic_puppet_sway.gdshader`, 6 filmových rozvržení (`STAIRCASE_4`, `TRIPTYCH_TALL`, `SPLASH_HERO`, `DIAGONAL_SLASH`, `FLASHBACK_TORN`, `MID_BATTLE_CUTIN`), 4-vrstvý 2.5D parallax, opravené přeskakování typewriteru a ovládání vpřed/vzad/auto.
- [x] **Napojení v Boji, Galerii & `F9` Inspectoru:** Všech 5 Boss Phase 2 (+ Capone Fáze 3) mid-battle cut-inů, neblokující `CombatBarkPanel` v `battle_table_3d.gd`, 22-scénová galerie s počítadlem Pečetí v `downpour_root.gd`, detail vrstev v `dev_asset_inspector.gd`.
- [x] **Grafika Prologu (`assets/story/` + `tools/build_comic_layers.py`):** Master sheet `sheet_theodoric.png` + 4 vrstvené dark-woodcut panely (`p1..p4` `L0_bg` / `emissive` / `L3_fg`) pro `COMIC_PROLOGUE_INTRO`.
- [x] **Ověření (8/8 testů + GPU QA):** Nová sada `verify_story_comics.gd` + všech 7 stávajících sad (`8/8 exit 0`) a kontrola RTX 4060 GPU snímků (`v0203_prologue_comic_v2_qa.png`, `v0203_flashback_twist_qa.png`, `v0203_boss_cutin_qa.png`).

---

## 🎯 LIALO v0.202 — Sjednocený Goblet + Srdce + Štít HUD, Signature HUD Odlesky, Spirko Tip Vlevo Střed & First-Person Card-Play Mini-Zoom

### Checklist Fází (v0.202)
- [x] **Sjednocení Poháru + Srdce + Štítu (`player_hud_grp` + `heartbeat_hp_display.gd`):** Hráčské srdce a rytířský štít jsou přímou součástí levého horního bloku pod pohárem (`138×186 px`, nulový horní rám s napojením na `ScoreBoardBg3D`, mosazné nýty, kosočtvercový klenot v děliči), pilulka `stagger_callout_pill` posunuta vpravo (`x = 174`) mimo sloupec.
- [x] **Signature náhodné HUD mikro-animace:** Periodické náhodné odlesky — diagonální kovový odlesk a třpyt ráfku na štítu (`_sig_shield_sheen_t`), jiskra na korunním rubínu srdce (`_sig_heart_glint_t`), třpyt na rubínu a ráfku poháru + zlatý přejezd horní lišty tabule + shimmer spodního pruhu karet/zlata (`hud_sheen_overlay`).
- [x] **Přesun `SPIRKO'S TIP` vlevo pod pohár & úprava popisku tahů:** `spirko_tip_popup` umístěno vlevo střed přímo pod spojený Goblet+Heart+Shield panel (`x = 14, y = 372, width = 330`), `action_caption_panel` posunuto čistě k hornímu okraji (`offset_top = 18`).
- [x] **První osoba při hraní karet (žádný automatický top-down pohled):** Při zahrání běžné karty hráčem i soupeřem kamera zůstává v pohledu ruky hráče a provede plynulý mini-zoom + lehký předklon (`_trigger_focus_zoom`) bez přepnutí do `TABLE_ITEMS`; manuální `[TAB]` pro prohlédnutí relikvií na stole zachováno.
- [x] **Vizuální GPU QA + testy (7/7):** Ověřeno snímky na RTX 4060 (`v0202_unified_hud_spirko_qa.png`, `v0202_card_play_pov_qa.png`) a aktualizovaným testem `verify_hearts_3d.gd` — všech 7 headless sad prošlo (`exit 0`).

---

## 🎯 LIALO v0.201 — Animation v2 (Kamera & Otřesy), Rework 4+ Relikvií, Klidný Stůl + Okolní Efekty & SFX Zoznam

> **SFX Generátor Průvodce:** [SFX_GENERATION_LIST.md](docs/SFX_GENERATION_LIST.md)

### Checklist Fází (v0.201)
- [x] **Fáze 1 — Animace v2: Unikátní Kamery & 9 Typů Otřesů (`cinematic_profiles.gd`, `cinematic_director.gd`, `power_card_vfx_showcase.gd`):**
  - [x] 10 unikátních 5-shot kamerových choreografií (`_build_shots_*`) pro Power karty (nízký orbit u stolu, pád z výšky pod strop, stoupající jeřáb, Dutch crystal snap, paralelní kyvadlo času, plíživý nájezd).
  - [x] 9 fyzikálně rozdílných profilů otřesů (`heavy_thud`, `electric_jitter`, `blood_throb`, `shatter_snap`, `heat_roar`, `boil_pop`, `clock_tick`, `chaotic_wobble`, `frost_crack`) + 5 unikátních preview kamer v Kolekci.
- [x] **Fáze 2 — Kompletní Rework 3D Relikvií (`generate_all_handdrawn_relics.py`, `relic_mesh_factory.gd`, `relic_living_fx.gd`, `lialo_catalog.gd`):**
  - [x] `TRELIC_STAR_BOW` (**Slate Fire Rune**): položený plochý břidlicový kámen na podložce s vyrytou žhnoucí **ohnivou runou** (`rune_fire_ink.png`) — bez stojícího monolitu a plovoucích střepů.
  - [x] `TRELIC_ASH_GLASS` (**Fate Hourglass**): kompletní rework — tmavý anticko-bronzový gotický rám se štíhlými sloupy, lvími tlapkami, věžičkou a plynulou skleněnou ampulí s pískem.
  - [x] `REL_PHOENIX_F` (**Executioner's Oath**) & `TRELIC_IRON_CHAIN` (**Executioner's Whetstone**): kompletní rework obou čepelí kata + vyčištěná ocelová textura bez zebrovaných pruhů.
  - [x] `TRELIC_PHOENIX_BOX` (**Phoenix Ember Reliquary**): kompletní rework na gotickou katedrální relikviářovou svatyni s lomenými okny, křišťálovým jádrem a 3D křídly na hřebeni.
- [x] **Fáze 3 — Klidný Stůl & Efekty Prostředí (`table_cloth.gdshader`, `battle_table_3d.gd`, `tavern_scene_builder.gd`):**
  - [x] Odstraněno pasivní točení podsvícených kruhů na stole (`table_arcane_*` skryty), statický zlatý vykládaný vzor sametu (pulz jen reaktivně při dopadu karty), zklidněné stolní relikvie (`set_table_quiet_mode(true)`) i ležící odhozená karta.
  - [x] Rozšířeny dynamické světelné paprsky v oknech krčmy (`window_godray_mats`) napojené na denní dobu i bouřku + teplý krb, svíčky, vítr a prach v prostoru místnosti.
- [x] **Fáze 4 — Kompletní Seznam SFX (`docs/SFX_GENERATION_LIST.md`) & Auto-Loader:**
  - [x] Detailní český/slovenský seznam chybějících SFX (13 Power karet, 10 relikvií, Rytířský štít, Edice, Počasí) včetně přesných názvů souborů a anglických promptů + automatické načítání po vložení do `assets/audio/`.
- [x] **Fáze 5 — RTX 4060 GPU Vizuální QA & 7/7 Headless Testy (`exit code 0`)**

---

## 🎯 LIALO v0.200 — Master `/goal` Plan: Pravé 3D Power Karty (15/15), Popisky Každé Animace & Centrování Textů

> **Kompletní specifikace:** [GOAL_V0200_POWER_3D_CAPTIONS_ALIGNMENT_PLAN.md](docs/GOAL_V0200_POWER_3D_CAPTIONS_ALIGNMENT_PLAN.md)

### Checklist Fází `/goal` (v0.200)
- [x] **Milník 1 — Oprava vycentrování textů (7 skupin) + Univerzální Action Caption Bar (SP i MP):**
  - [x] Vycentrovat `turn_banner_sub_lbl` (Výhra/Prohra), `spirko_tip_popup` (symetrické `-220..+220` + levý spacer), `stagger_callout_pill`, `pending_seven_banner_pill`, `_spawn_score_popup`, `mp_battle_table_3d` (`slam_btn`/`cancel_btn`) a modal nadpisy.
  - [x] Přidat `grow_horizontal = GROW_DIRECTION_BOTH` na všechny středové `PanelContainer` panely.
  - [x] Opravit podklad + responzivní šířku banneru v `PowerCardVfxShowcase._draw_overlay()` (+ CZ/EN podpora) a zarovnání v `CinematicDirector._build_letterbox_overlay()`.
  - [x] Nasadit jednotný **Action Caption Bar** s jasným popisem „co se právě děje“ pro každou animaci (Power karty, Rytířský štít & blok, Edice, Prší karty, Relikvie, Grand Seal, Soupeř/Boss).
- [x] **Milník 2 — Power Karty #1–#5 polish + napojení všech 15/15 do bojového `CinematicDirector`:**
  - [x] Drobné grafické posílení `SPEC_VAMPIRE`, `SPEC_STORM`, `SPEC_MIRROR`, `SPEC_ALCHEMIST`, `SPEC_PHOENIX`.
  - [x] Přepojit bojový `CinematicDirector` ze 4 na všech **15/15 `SPEC_*`** včetně čistého `TavernRealityShiftController.reset()`.
- [x] **Milník 3 — Pravé 3D `.glb` + dynamika + vlastní `tavern_wall_shift` (režimy 6..10) pro karty #6–#10:**
  - [x] `SPEC_MIDAS`, `SPEC_CHRONOS`, `SPEC_ORACLE`, `SPEC_JESTER`, `SPEC_HEX` (+ vedlejší 3D projektily bez primitivních meshů).
- [x] **Milník 4 — Pravé 3D `.glb` + dynamika + vlastní `tavern_wall_shift` (režimy 11..15) pro karty #11–#15 + Plná QA:**
  - [x] `SPEC_MAGNET`, `SPEC_SHIELD`, `SPEC_GAMBLER`, `SPEC_PLAGUE`, `SPEC_CROWN`.
  - [x] Aktualizovat `verify_power_25d_p2b.gd` pro všech 15/15 True-3D karet, ověřit RTX 4060 GPU bočním náhledem & 6/6 Godot testy a pushnout.

---

## 🎯 LIALO v0.199 — Master `/goal` Plan: UI/HUD & Světlo, Oprava 3D Relikvií, MP Lobby 2.0, Rework Postav & Filmové Tempo

> **Kompletní detailní specifikace & exekuční blueprint (schváleno přes `/grill-me`):** [GOAL_V0199_UI_RELICS_CHARACTERS_MP_PLAN.md](docs/GOAL_V0199_UI_RELICS_CHARACTERS_MP_PLAN.md)
> **Uzamčená rozhodnutí:**
> - **Postavy & 3D Tvorové:** Hybrid 3D + Kresba (proporční 3D tělo, plášť a 3D ruce držící karty + matný dřevorytový shader bez plastových koulí + animace očí/výrazů).
> - **MP Lobby:** Čistý 2-krokový flow (*Liar's Bar / Balatro* styl — Krok 1: `QUICK PLAY` / `CREATE ROOM` / `JOIN CODE`, Krok 2: čistý 4-místný stůl, 1 kód, 3 pravidla, `READY / START`).
> - **Tempo & Zoom:** ~1.6× pomalejší filmové tempo + plynulý camera zoom-in (`-6°` až `-9.5°` FOV) na **každou aktivní schopnost i každé nabití Rytířského štítu (`+1/3`, `+2/3`, `3/3`)**.

### Checklist Fází `/goal` (v0.199)
- [x] **Fáze 1 — Rychlé UI, HUD, Světlo & Enchant Glint Opravy (#1, #2b, #5, #6, #7, #9, #10):**
  - [x] `#1` Power karty: vykreslit název & krátký efekt přímo do barevného banneru a hnědého štítku na kartě; zarovnat `Unlocked (MP Ready)` + zdroj čistě pod kartu (`scripts/downpour_root.gd`, `scripts/ui/deck_builder_panel.gd`).
  - [x] `#2b` Odstranit modální okno & tlačítko `3D Inspect` — ponechat jen plynulé otáčení v dlaždici (`relic_inspect_3d.gd` odstraněn).
  - [x] `#5` `SPIRKO'S TIP` posunout výš k hornímu okraji a předělat na rámované pop-up okno s zavíracím křížkem `[✕]` (`scripts/battle_table_3d.gd`).
  - [x] `#6` Odebrat kruhový indikátor kolem Srdce, přesunout Rytířský Štít (`0/3`) přímo **pod** Srdce a rozšířit společné tmavě-zlaté pozadí pod oba prvky (`scripts/heartbeat_hp_display.gd`, `scripts/battle_table_3d.gd`).
  - [x] `#7` Posunout spodní levý blok (`TURN: 31s` + `YOUR TURN` + `Cards & Gold`) níž ke spodní hraně (`scripts/battle_table_3d.gd`).
  - [x] `#9` Snížit intenzitu horního středového světla stolu (`table_spot_light`) a odstranit přesvícený žlutý přepal středu stolu.
  - [x] `#10` Výrazně utlumit enchant glint a emisivní záři u všech edic karet (`MAGE`, `KNIGHT`, `MERCHANT`, `THIEF`) v `shaders/card_fx.gdshader`.
- [x] **Fáze 2 — Oprava Spár Relikvií, Zlatý Pohár, Rework Zvonu & Kreslený 3D Styl (#2a, #3, #4):**
  - [x] `#4a` Trvalá oprava mezer u hran v `add_rounded_box()` (`tools/generate_all_handdrawn_relics.py`) + automatický Open-Edge / Crack check ve `validate_mesh_winding_and_uvs()`.
  - [x] `#2a` `TRELIC_BLOOD_SEAL` (Pohár): bohaté 24k zlato místo vybledlé šedé + výraznější větší zlatá žebra, kleštiny rubínů a reliéfní detaily.
  - [x] `#3` `TRELIC_SOUL_BELL` (Zvon): kompletní rework modelu i textury — jednotný celistvý dubový sloupek bez černé štěrbiny, nový gotický zvon se závěsem/srdcem a čistá woodcut bronzová textura bez pruhovaných artefaktů.
  - [x] `#4b` `TRELIC_STAR_BOW` bez spár + jemnější kreslený dřevorytový 3D styl jako na kartách (`power_ash_phoenix.glb` a další) + bohatší item-mounted VFX efekty přímo na relikviích a Power itemech.
- [x] **Fáze 3 — Kompletní Redesign Multiplayer Lobby 2.0 (#11):**
  - [x] Krok 1 (Entry): pouze 3 velké karty (`QUICK PLAY`, `CREATE ROOM`, `JOIN CODE`) + kompaktní lišta balíčku (`⚙ Advanced` jen v popoveru).
  - [x] Krok 2 (Room): 4 čistá sedadla u stolu, 1 kopírovatelný kód místnosti, 3 přepínače pravidel, kompaktní chat a obří `READY / START` tlačítko (`scripts/mp/mp_lobby_overlay.gd`).
- [x] **Fáze 4 — Detailní Rework Postav (Hybrid 3D+Kresba) & ~1.6× Filmové Tempo + Camera Zoom (#8):**
  - [x] Kompletní rework hráčových i rivalových postav napříč všemi 5 érami (`scripts/battle/character_rig_3d.gd` — bez plastových koulí, levitujících tyčí, halo kruhů a překřížených rukou; reálné 3D ruce držící karty, matný woodcut styl, animace očí/výrazu).
  - [x] Globální zpomalení průběhu tahů/staggeru na ~1.6× (`_pace` multiplikátor `1.60`) + `_trigger_focus_zoom()` kamery na **každou aktivní schopnost** i **každé nabití Rytířského štítu (`+1/3`, `+2/3`, `3/3 FORGED!`)**.

---

## 🎯 LIALO v0.198 — Master `/goal` Plan: Pravé 3D Dynamické Power Karty (15/15) + Oprava & Detail Všech Relikvií

> **Kompletní detailní specifikace & exekuční blueprint pro více agentů:** [GOAL_V0198_3D_POWER_AND_RELICS_PLAN.md](docs/GOAL_V0198_3D_POWER_AND_RELICS_PLAN.md)
> **Zásada zpracování:** Nejprve schválit po dávkách přes multi-angle GPU náhledy (čelně + 60° boční orbit + detail okrajů). **Žádné ploché 2D quad náhražky pevných objektů a žádné statické VFX zapečené do textur!**

### 4 Neporušitelné Zákony v0.198
1. **Pravé 3D Hero Modely (konec ohýbání ze strany):** `_make_25d_diorama()` používá plochý 2D `QuadMesh`, který se při pohledu z boku deformuje. Všech 15 Power karet dostane vícedílný pravý **3D `.glb` model** ve stylu `TRELIC_WAR_HORN.glb` (410 KB, 1024px woodcut ink textury, `handdrawn_relic_3d.gdshader`), funkční ze všech 360° úhlů.
2. **Fyzikální dynamika & 0 % statických efektů:** Žádný model nesmí mít na textuře namalovaný kouř, blesky, pírko ani zmrzlou tekutinu.
   - *Tekutina (`Vampire Chalice`, `Crucible`, `Midas Gold`, `Blood Goblet`):* Dynamicky šplouchající/poskakující 3D hladina + padající/kapající 3D kapky na stůl.
   - *Kopí (`SPEC_STORM`):* Čistý 3D model — samostatný živý objemový kouř, procedurálně větvené 3D modré blesky skákající po čepeli a fyzikálně vlající pírko/střapec.
3. **Proměna celého prostředí krčmy (`TavernRealityShiftController` + `tavern_wall_shift.gdshader`):** Každá Power karta dočasně změní stěny, soumrak/světlo, okna, strop i stůl krčmy (např. *Vampire:* stékající krev po kamenných stěnách + hluboký soumrak; *Plague:* namrzající jinovatka; *Midas:* zlaté žíly; *Storm:* bouře a blesky v oknech) a po skončení je plynule vrátí.
4. **Relikvie bez průhledných bugů na úrovni Piva (`TRELIC_WAR_HORN`):** Automatický Python validátor `validate_mesh_winding_and_uvs()`, oprava převrácených normál a konkávních profilů u `add_lathe()`, náprava skla přesýpacích hodin (`handdrawn_glass_3d.gdshader`), podpora `normal_tex` a upgrade všech 10 stolních + 8 core relikvií.

### Checklist Fází `/goal` (přechod z 2.5D v0.197b/c na plné 3D + fyzika + krčma)
- [x] **Fáze 0 — Core Engine & Validátory:** *(Hotovo — Milestone 1)*
  - [x] Opravit `add_lathe()` v `tools/generate_all_handdrawn_relics.py` + přidat `validate_mesh_winding_and_uvs()` v `tools/generate_tankard_relic.py`
  - [x] Vytvořit `shaders/handdrawn_glass_3d.gdshader` + přidat `normal_tex` do `shaders/handdrawn_relic_3d.gdshader` + přidat `shaders/dynamic_fluid_3d.gdshader` & `shaders/wind_plume_3d.gdshader`
  - [x] Vytvořit `scripts/battle/tavern_reality_shift.gd` + `shaders/tavern_wall_shift.gdshader` (stékající krev, soumrak, bouře, jinovatka, zlaté žíly, zrcadlové praskliny)
- [x] **Fáze 1 — Oprava průhledných textur & detailní resculpt Relikvií (10 Tabletop + 4 Core `.glb`):** *(Hotovo — Milestone 1)*
  - [x] Fix Bugů R1–R5 (převrácené normály dutých lemů, průsak `cull_front` obrysu, `DEPTH_DRAW_DISABLED` sklo)
  - [x] Top opravy: `TRELIC_SOUL_BELL` (lem/klenba zvonu bez děr), `TRELIC_BLOOD_SEAL` (lem číše + dynamická kapající krev), `TRELIC_STAR_BOW` (hluboké runy + dráty bez průsaku), `TRELIC_ASH_GLASS` (oprava skla), `TRELIC_HOLLOW_MASK` (pohárek bez děr)
  - [x] Detail upgrade k Tankardu: `TRELIC_CENSER`, `TRELIC_GOLD_SCALES`, `TRELIC_IRON_CHAIN`, `TRELIC_PHOENIX_BOX` + engraved normal maps
  - [x] Upgrade 4 zastaralých legacy Core `.glb` (`REL_PHOENIX_F`, `REL_KNUCKLE`, `REL_CHAMOIS`, `REL_FANG`) na Tankard standard + kontrola zděděných 4 relikvií
- [x] **Fáze 2 — Vlajkové Power Karty #1–#4 + Fénix v Pravém 3D + Krčma:** *(Hotovo — Milestone 1)*
  - [x] `SPEC_VAMPIRE`: Pravý 3D kalich + rotující 3D prstenec + dynamicky šplouchající & kapající krev + 3D netopýři + **tekoucí krev po zdech & soumrak krčmy**
  - [x] `SPEC_STORM`: Čisté 3D kopí + živý obíhající kouř + dynamické 3D blesky + vlající fyzikální pírko + bouřková proměna oken a stěn krčmy
  - [x] `SPEC_PHOENIX`: Kloubový 3D Fénix s reálným máváním křídel + živé 3D plameny + žhavé stěny krčmy
  - [x] `SPEC_MIRROR`: 3D zrcadlový portál + vlnící se tekuté sklo + 3D rozlétající se střepy + praskliny v krčmě
  - [x] `SPEC_ALCHEMIST`: 3D mosazný kelímek s trubkami a prstenci + vřící/přetékající elixír + přeměna krčmy
- [x] **Fáze 3 — Zbývajících 10 Power Karet po dávkách (vždy 3D `.glb` + dynamika + proměna krčmy):** *(Hotovo — v0.200)*
  - [x] Dávka 3A: `SPEC_MIDAS` (3D rukavice + tekoucí roztavené zlato + padající 3D floriny), `SPEC_CHRONOS` (3D astroláb + písek proti gravitaci + zamrzlá krčma), `SPEC_ORACLE` (3D oko + světelné kužely + souhvězdí na zdech)
  - [x] Dávka 3B: `SPEC_JESTER` (3D maska s houpajícími rolničkami + vír 3D karet), `SPEC_HEX` (3D grimoár + plazící se stínové úpony po stěnách), `SPEC_MAGNET` (3D podkova + dynamické siločáry)
  - [x] Dávka 3C: `SPEC_SHIELD` (3D nýtované pavézy + nárazové třísky), `SPEC_GAMBLER` (kutálející se 3D kostky + kolo štěstěny), `SPEC_PLAGUE` (3D morová maska + namrzající jinovatka po krčmě), `SPEC_CROWN` (3D koruna + kapající pečetní vosk + prapory krčmy)
- [x] **Fáze 4 — GPU Multi-Angle QA (čelně + 60° z boku) & 4/4 Godot Testy (`exit code 0`)** *(Hotovo — v0.200, 6/6 testů)*

---

### Předchozí mezikrok (v0.197b + v0.197c — živé 2.5D vrstvy)
- **v0.197b:** `SPEC_VAMPIRE`, `SPEC_STORM`, `SPEC_PHOENIX`, `SPEC_MIRROR` a `SPEC_ALCHEMIST` převedeny na vrstvený `power_25d_living.gdshader` bez rohových čárek.
- **v0.197c (commit `8e69293`):** Zbývajících 10 Power karet (`SPEC_MIDAS`, `SPEC_CHRONOS`, `SPEC_ORACLE`, `SPEC_JESTER`, `SPEC_HEX`, `SPEC_MAGNET`, `SPEC_SHIELD`, `SPEC_GAMBLER`, `SPEC_PLAGUE`, `SPEC_CROWN`) převedeno na 2.5D sprity (`anim_mode` 6–15) — ty v Fázi 3 výše přejdou rovnou na pravé 3D `.glb` + proměnu krčmy.

---


### Priorita #6 — Balík Audio / SFX & Epických Hudebních Promptů (47 vrstvených SFX & Epických Hudebních Promptů pro ElevenLabs SFX / Suno / Udio / Stable Audio)

> Anglické prompty zajišťují nejvyšší věrnost v generátorech AI zvuku; doporučené nastavení v **ElevenLabs SFX**: `duration_seconds` = `6.0` pro Master Cues a `1.5–3.0` pro stemy, `prompt_influence` = `0.65–0.80`. Po vygenerování uložit do `assets/audio/`.

#### A. 4 Relikvie (12 promptů)
- **`TRELIC_SOUL_BELL` (Graveyard Toll Bell)**
  1. *Idle/Ambient:* `Haunting low wind whistle through a cracked weathered bronze bell, faint wooden creak of gallows rope, dark gothic tavern silence, subtle spectral hum, seamless loop, dry close mic`
  2. *Activation/Click:* `Heavy iron latch click followed by a deep cracked cast bronze toll bell strike, dark metallic dissonance, lingering ghostly overtone, crisp transient`
  3. *Impact/Effect:* `Shattering spectral shockwave from a huge graveyard bell ring, sub-bass rumble, brittle armor crack and chilling wraith exhale, cavernous decay`
- **`TRELIC_BLOOD_SEAL` (Crimson Blood Goblet)**
  4. *Idle/Ambient:* `Thick crimson wine gently swirling in a silver chalice with delicate wet surface bubbles popping, soft resonant silverware ring, intimate close foley, seamless loop`
  5. *Activation/Click:* `Ornate silver goblet lifted from oak wood, wax seal snap and rich ruby liquid splash, sharp crystalline gem chime`
  6. *Impact/Effect:* `Visceral dark blood siphon whoosh, pulsing heartbeat sub-thump, magical ruby resonance swell and boiling liquid hiss`
- **`TRELIC_STAR_BOW` (Arcane Slate Rune)**
  7. *Idle/Ambient:* `Faint scraping stones slowly levitating in stone air, quiet low-frequency arcane hum and tiny crystalline static crackles, seamless loop`
  8. *Activation/Click:* `Heavy chiseled slate stone monolith grinding awake, ancient carved rune igniting with bright ethereal harp shimmer and crisp electrical spark`
  9. *Impact/Effect:* `Sharp lightning-etched rune seal detonation, piercing crystalline chord, deep stone thud and revealing mystical chime`
- **`TRELIC_ASH_GLASS` (Fate Hourglass)**
  10. *Idle/Ambient:* `Fine dry golden sand whispering softly through a narrow glass hourglass neck, delicate brass gear tick, serene mystical ticking, seamless loop`
  11. *Activation/Click:* `Brass hourglass flipped sharply on oak table, crisp glass clink, swirling sand rush and mechanical zodiac lock click`
  12. *Impact/Effect:* `Chronos time-freeze vacuum drop, reversed shimmering harp swell, suspended crystalline chimes and heavy clockwork echo`

#### B. 4 Vlajkové Power Karty — God-Tier Filmové SFX (20 promptů: 1× 6s Master + 4 vrstvené stemy na kartu)
- **`SPEC_VAMPIRE` (Vampire Leech — „Krvavé zatmění“)**
  13. *6s Full Master Cue:* **[HOTOVO — integrováno: `assets/audio/sfx_power_vampire_master.mp3`]** `Cinema trailer gothic blood magic climax, sharp card snap and rising reverse vacuum suction into split-second dead silence, colossal sub-bass braaam, hundred bat wings exploding outward, twin razor-sharp anime sword-sickle slashes, shattering crystal blood-moon impact with cavernous cathedral decay, wide stereo`
  14. *Stem 1 — Act I Cast & Gauntlet Transform:* **[HOTOVO — integrováno: `assets/audio/sfx_power_vampire_cast.mp3`]** `Sharp tarot card slam onto ancient oak followed by cold obsidian blade unsheathe, dark crimson armor plates locking over fingers, ominous low sub-bass swell`
  15. *Stem 2 — Act II Eclipse Reality Shift:* **[HOTOVO — integrováno: `assets/audio/sfx_power_vampire_shift.mp3`]** `Massive cathedral blackout vacuum drop, howling crimson eclipse wind, chaotic flock of leather bat wings panning violently across stereo field, eerie dissonant drone`
  16. *Stem 3 — Act III Climax Twin Crescent Impact:* **[HOTOVO — integrováno: `assets/audio/sfx_power_vampire_impact.mp3`]** `Half-second breath of total silence followed by twin supersonic calligraphic blade slashes, visceral crimson splash explosion, bone-chilling spectral shriek layer and chest-rattling sub-drop`
  17. *Stem 4 — Act IV Blood Siphon Tail:* **[HOTOVO — integrováno: `assets/audio/sfx_power_vampire_tail.mp3`]** `Swirling liquid ruby soul-ribbons spiraling backward into crystal phial, heavy slowing heartbeat thump dissolving into cold howling graveyard wind`
- **`SPEC_STORM` (Thunder Strike — „Nebeská bouře“)**
  18. *6s Full Master Cue:* **[HOTOVO — integrováno: `assets/audio/sfx_power_storm_master.mp3`]** `Anime lightning ultimate attack sound design, sizzling high-voltage rune rings spinning faster, roaring hurricane gale freezing into stark electric silence, seven celestial plasma spears whistling down, earth-shattering close-range thunderclap and orbital railgun arc impact, crackling ionized air tail`
  19. *Stem 1 — Act I Cast & Overcharge:* **[HOTOVO — integrováno: `assets/audio/sfx_power_storm_cast.mp3`]** `Snapping parchment card engulfed in high-voltage plasma arcs, rising ozone static hiss, heavy steel sword humming with electrical resonance`
  20. *Stem 2 — Act II Sky Shatter & Spears:* **[HOTOVO — integrováno: `assets/audio/sfx_power_storm_shift.mp3`]** `Tavern timber ceiling exploding into roaring storm gale that snaps into frozen time vacuum, seven crystalline lightning spears humming with deep sci-fi fantasy bass`
  21. *Stem 3 — Act III Cataclysmic Bolt Impact:* **[HOTOVO — integrováno: `assets/audio/sfx_power_storm_impact.mp3`]** `Blinding close-range lightning bolt whip-crack stacked with colossal mountain thunderclap, seared wood sizzle, metallic rune ring shockwave and deep sub-bass punch`
  22. *Stem 4 — Act IV Charged Aftermath:* **[HOTOVO — integrováno: `assets/audio/sfx_power_storm_tail.mp3`]** `Three electrified cursed cards whipping through heavy rain across stone floor, long rolling cathedral thunder tail fading into pouring storm`
- **`SPEC_MIRROR` (Twin Mirror — „Síň tříštících se zrcadel“)**
  23. *6s Full Master Cue:* `Surreal cosmic mirror dimension awakening, delicate silver glass bell turning into deafening crystalline dimension crack, swirling illusory echoes panning 360 degrees, colossal sixty-mirror symphony shatter explosion with massive sub-bass drop and sparkling prismatic glass rain`
  24. *Stem 1 — Act I Cast & Echo Split:* `Piercing silver hand-mirror chime, eerie harmonic glass bowl bend, ghostly doubled card snap and icy crystalline shimmer`
  25. *Stem 2 — Act II Reality Fracture:* `Dimension cracking along giant ice and mirror seams, eight towering cathedral mirrors rising out of oak floor with sweeping reverse shimmer and deep stone groan`
  26. *Stem 3 — Act III Sixty-Mirror Shatter Impact:* `Monumental stereo wall of sixty heavy bevelled mirrors exploding simultaneously, bright angelic prismatic chord detonation, whip-crack shockwave and chest-thumping sub hit`
  27. *Stem 4 — Act IV Prismatic Shard Rain:* `Thousands of glittering crystal glass fragments sprinkling across velvet and oak table, long haunting icy cathedral reverb tail`
- **`SPEC_ALCHEMIST` (Gold Transmuter — „Alchymistický kelímek“)**
  28. *6s Full Master Cue:* `Grand medieval alchemy transmutation climax, massive stone rune mandala igniting in roaring emerald firestorm, rhythmic heavy forging anvil strikes synced with bubbling molten gold vortex, blinding transmutation chime explosion and luminous glass phial clinking onto wood`
  29. *Stem 1 — Act I Cast & Mandala Ignite:* `Ancient vellum card igniting with roaring gunpowder ember whoosh, heavy bronze astrolabe lock slam, liquid gold sizzling in crucible`
  30. *Stem 2 — Act II Emerald Vortex:* `Massive arcane brass circle burning across stone floor, swirling emerald plasma cauldron roar, ascending harmonic alchemy bells building relentless tension`
  31. *Stem 3 — Act III Golden Transmutation Impact:* `Blinding golden flash impact, colossal mythical blacksmith hammer strike on sacred anvil stacked with cascading brass chimes, sparkling gold coin shower and deep sub-boom`
  32. *Stem 4 — Act IV Phial Materialize:* `Crystalline alchemy potion phial sparkling into existence and landing cleanly on solid oak, warm effervescent magical glow tail`

#### C. Multiplayer Lobby & Interiér Krčmy (7 promptů)
- **MP Stage Meče & Záložka módů**
  33. *MP Swords Unsheathe:* `Two heavy medieval longswords drawn simultaneously from leather scabbards, crisp steel hiss, deep dramatic leather strap snap`
  34. *MP Swords Clash & Lock:* `Powerful crossed-swords steel-on-steel parry clang on an oak table, flying metal sparks sizzle and long noble blade resonance`
  35. *MP Mode Drawer Slide:* `Smooth precision oiled oak and brass mechanical drawer sliding open, subtle felt rustle and crisp detent click`
  36. *MP Ready Wax Stamp:* `Heavy brass signet ring slamming into hot sealing wax on wooden desk, low triumphant horn chord swells underneath`
- **Interiér Krčmy (Oheň, Duch, Okna)**
  37. *Hearth Fire Loop:* `Warm cozy medieval stone fireplace roaring softly, snapping oak logs, popping embers and chimney draft rumble, seamless 15s loop`
  38. *Ghost Spirko Whisper:* `Gentle breathy spectral tavern keeper chuckle, soft hollow wind through ghostly cloth folds and tiny brass spirit-lantern glass rattle`
  39. *Storm Window Rain & Thunder:* `Heavy nocturnal rain pattering against leaded diamond window glass, muffled wooden shutters creak and distant rolling mountain thunder, seamless loop`

#### D. Epická Hudba — Power Card Stingery & Dynamic Battle BGM (8 promptů pro Suno / Udio / ElevenLabs Music)

> Nastavení pro **Suno / Udio**: zapnout `Instrumental`, držet přesné BPM z promptu kvůli synchronizaci se hrou.

- **4× 6s Power Card Hudební Stingery** (pozn.: ElevenLabs music stingery byly odstraněny — v soubojích hraje čistě původní BGM + 10 foley SFX stemů `sfx_power_vampire_*` a `sfx_power_storm_*`)
  40. **`SPEC_VAMPIRE` — Crimson Eclipse Drop (138 BPM, 6s stinger):** `Explosive 6-second dark-fantasy orchestral anime climax stinger, 138 BPM, D minor, screaming gothic pipe organ and solo cello screech building into a half-beat stop followed by furious Latin mixed choir burst, colossal taiko drums and earth-shaking brass braaam, instrumental only`
  41. **`SPEC_STORM` — Tempest Firmament Drop (150 BPM, 6s stinger):** `Electrifying 6-second symphonic anime ultimate attack stinger, 150 BPM, F# minor, blistering high-speed violin ostinato with roaring war horns and snare roll, abrupt electric gap then monumental thunderclap brass hit and distorted sub-bass drop, instrumental only`
  42. **`SPEC_MIRROR` — Hall of Shattered Glass Drop (132 BPM, 6s stinger):** `Surreal 6-second dark cosmic orchestral climax stinger, 132 BPM, C minor, eerie crystalline glass harmonica and reversed harp glissando exploding into staccato cathedral choir, shimmering celesta cascade and colossal orchestral brass hit, instrumental only`
  43. **`SPEC_ALCHEMIST` — Philosopher's Crucible Drop (128 BPM, 6s stinger):** `Majestic 6-second medieval arcane orchestral stinger, 128 BPM, G minor shifting to G major triumph, heavy metallic anvil percussion synced with soaring golden French horns, roaring brass swells, cathedral chimes and victorious choir chord, instrumental only`
- **4× Plná Epická Dynamic Battle & Boss BGM** (obnoveny originální battle BGM stopy z commitu `7b0b531`; ElevenLabs BGM soubory odstraněny)
  44. **`bgm_battle_calm_v2` (Taktické napětí v krčmě — 112 BPM):** `Dark medieval fantasy card duel soundtrack, 112 BPM, D minor, broody bowed cellos, gritty hurdy-gurdy drone, crisp harpsichord arpeggios, ominous tavern lute motif and deep tribal frame drum pulse, tense cunning atmosphere, seamless loop, instrumental only`
  45. **`bgm_battle_epic_v2` (Eskalace souboje — 128 BPM):** `Escalating dark-fantasy orchestral duel theme, 128 BPM, D minor, driving staccato string ostinato, heroic yet sinister brass horn countermelodies, pounding war drums and anvil strikes, brooding low male choir swells, high-stakes medieval showdown, seamless loop, instrumental only`
  46. **`bgm_battle_climax_v2` (Finální kolo / Overdrive — 142 BPM):** `Massive symphonic dark-fantasy anime final-blow soundtrack, 142 BPM, D minor, blazing full mixed choir chanting over roaring French horns, blistering solo violin, colossal taiko and timpani battery, cinematic trailer brass braaams and soaring tragic heroic melody, seamless loop, instrumental only`
  47. **`bgm_boss_awakening` (Boss Phase 2 & Velká Pečeť — 136 BPM):** `Apocalyptic gothic boss battle theme, 136 BPM, E minor, thundering cathedral pipe organ chords, furious Latin choir chant, earth-shaking orchestral brass slams, metallic sword-clash percussion and relentless dramatic string fury, Dark Souls meets anime climax energy, instrumental only`
