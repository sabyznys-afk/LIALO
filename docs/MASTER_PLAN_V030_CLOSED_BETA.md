# LIALO — Týdenní Master Plán v0.3.0 (Closed Beta Ready)

> **Studio:** Fujira Studios  
> **Výchozí verze:** Alpha `v0.2.0` (`65 200+` řádků GDScriptu, 55 skriptů, 51 shaderů, Godot `4.7.2` GL Compatibility)  
> **Cílová verze:** Closed Beta `v0.3.0` (10 světových jazyků, vyvážená ekonomika ověřená 250-run simulací, čistý 2-vrstvý bitevní HUD, poctivý LAN/VPN + Bot multiplayer, reálný GPU FPS benchmark, čistý GitHub repozitář a kompletní Press Kit v2)  
> **Odhadovaný rozsah:** **7 plných pracovních dnů (~45–60 hodin strukturované produkce)** — není to 5hodinová záplata, ale kompletní stabilizace projektu před `v0.4.0` expanzí kampaně.

---

## 1. Exekutivní shrnutí a Severka (`Alpha v0.2.0` → `Closed Beta v0.3.0`)

Nezávislé recenze tří kritiků potvrdily silnou identitu *LIALO* (historické Prší jako roguelike combo-slam deckbuilder v dřevořezové estetice na 3D stole krčmy Ouroboros, hodnocení vizuálu `8/10`), ale zároveň odhalily konkrétní bariéry bránící veřejnému demu nebo Steam Next Festu:
- rozbité self-funding ekonomické smyčky (`SPEC_MIDAS`, `TRELIC_GOLD_SCALES`, `REL_ERA_LEDGER`) a nesoulad čísel mezi 3D kartou a `scoring_engine.gd`,
- nekonzistentní značku studia (`Fujara Studios` vs `Fujira Studios`) a překlep `"Rádce Theodorit"`,
- neúplnou lokalizaci (`peddler_stall_3d.gd`, `mp_lobby_overlay.gd`, `mp_battle_table_3d.gd` v češtině zůstávaly anglicky),
- přetížený bitevní HUD na 1. tahu (překrývající se tutoriálové a boss overlaye + příliš mnoho systémů najednou),
- nepřesnou dokumentaci ovládání (`InputMap` vs `JOY_BUTTON_Y`, přetížený `[SPACE]`, chybějící remapping kláves a volba bez limitu tahu),
- zavádějící prezentaci multiplayeru (`QUICK PLAY` / `Offline`),
- slabší 3D scény (moiré na pirátském oceánu, tmavá řeka na 3D mapě, prázdný prostor u 1. panelu komiksu),
- chybějící důkazy v Press Kitu (prázdná tabulka Pěti pečetí, nulové GPU FPS benchmarky, nulové audio vzorky, zastaralé soubory v rootu GitHubu).

### Matice transformace hodnocení kritiků (`v0.2.0` → `v0.3.0`)

| Kategorie | Výchozí stav (`v0.2.0`) | Cíl (`v0.3.0`) | Hlavní dodávka & Ověřovací důkaz |
| :--- | :---: | :---: | :--- |
| **Core gameplay a mechaniky** | `7/10` | `8.5/10` | Progresivní odhalování systémů v 1. éře, srozumitelný průvodce „Jak se hraje Prší“ v 10 jazycích, jasná dvojí podmínka výhry. |
| **Ovládání a game feel** | `5–6/10` | `8.5/10` | Čistý `InputMap` (`lialo_stage`, `lialo_view_table`, `lialo_confirm`), plné přemapování kláves v Nastavení, volba **Bez limitu tahu (`0 s`)**. |
| **Level design a postup** | `6–7/10` | `8/10` | Nahrazení všech 5 duplicitních boss modifikátorů v rámci ér novými taktickými pravidly → **20 skutečně unikátních duelů**. |
| **Balance a ekonomika** | `3–5/10` | `8.5/10` | Single-Source-of-Truth tabulka čísel, oprava `SPEC_MIDAS` / `TRELIC_GOLD_SCALES` / `REL_ERA_LEDGER` / tříd karet + **250-run simulátor**. |
| **UI / UX** | `5–6/10` | `8.5/10` | 2-vrstvý bitevní HUD, přísný mutex překryvných oken (`_active_overlay_id`), čitelnější siluety tříd karet, skrytá `DEV` tlačítka mimo `--dev`. |
| **Vizuální stránka** | `8/10` | `9/10` | Zjemněná voda v Karibiku bez moiré, rytá břidlicová řeka a vegetace na 3D mapě světa, centrované panely komiksu, plná 4P MP aréna. |
| **Zvuk a hudba** | `6/10` / `n/a` | `8/10` | Audit 5-bus mixu (`Master`, `BGM`, `SFX`, `Ambience`, `UI`), BGM ducking, anti-spam throttling + 3 přiložené MP3 ukázky pro recenzenty. |
| **Příběh a narativ** | `5–7/10` | `8/10` | Opravená tabulka Five Seals v Press Kitu, ukázky scénáře a dialogů v Press Kitu, vyvážené tempo komiksů + Codex/mapa hover lore. |
| **Technická kvalita** | `5–7/10` | `8.5/10` | Skutečný OpenGL 3.3 GPU benchmark (`1920×1080`, Avg + 1%/5% Low FPS + VRAM + load time), 0 orphan/ObjectDB leaků, čistý GitHub. |
| **Přístupnost** | `6/10` | `8.5/10` | Uvítací Quick Setup modal při 1. spuštění (Jazyk, Velký text, Barvoslepé symboly, Časovač), škálování titulků komiksů, remapping kláves. |
| **Originalita a replay** | `6–7/10` | `8/10` | Kompletně lokalizovaných 10 světových jazyků, 20 unikátních duelů, stabilní základ připravený na `v0.4.0` větvení kampaně. |
| **Připravenost na trh / betu** | `5–6/10` | `8.5/10` | 10 světových jazyků, poctivý LAN/VPN + Bot MP bez falešného `QUICK PLAY`, aktualizovaný GitHub + kompletní Press Kit v2 bez `n/a` mezer. |

---

### Uzamčená exekutivní rozhodnutí (Závazná pravidla celého týdne)

1. **Značka studia:** Sjednoceno všude na **`Fujira Studios`** (odstranění překlepu `Fujara` z `project.godot`, `README.md`, `docs/alpha/README_TESTERS_CZ_EN.txt`), s automatickou beztrátovou migrací uživatelských dat z `%APPDATA%\Godot\app_userdata\LIALO — Fujara Studios\` do `LIALO — Fujira Studios\`.
2. **10 světových jazyků (`LialoI18n`):** Pouze hlavní světové herní jazyky + český originál; **žádná ukrajinština** (azbuku pokrývá ruština), **zjednodušená čínština zahrnuta**:
   1. `cs` — **Čeština** *(originál)*
   2. `en` — **English** *(globální výchozí & fallback)*
   3. `zh_CN` — **简体中文** *(Zjednodušená čínština)*
   4. `es` — **Español** *(Španělština)*
   5. `de` — **Deutsch** *(Němčina)*
   6. `fr` — **Français** *(Francouzština)*
   7. `pt_BR` — **Português (Brasil)** *(Brazilská portugalština)*
   8. `ru` — **Русский** *(Ruština — azbuka; bez ukrajinštiny)*
   9. `ja` — **日本語** *(Japonština)*
   10. `ko` — **한국어** *(Korejština — volitelně zaměnitelná za `pl` Polski ještě před zahájením Dne 5)*
3. **Multiplayer rámování:** Režim zůstává v hlavním menu, bude 100% přeložen do všech 10 jazyků a poctivě označen jako **„LAN / Soukromý stůl (s přáteli)“ / „LAN / Private Table (Friends via LAN/VPN)“** se 3 funkčními volbami (*Hostovat stůl*, *Připojit přes IP / kód*, *Trénink proti botům 2–4 hráčů*) — bez zavádějícího `QUICK PLAY` a matoucího stavu `Offline`.
4. **Velikost buildu a kvalita textur:** Zachovat bezztrátovou kvalitu Windows buildu (**`~478 MB`** `build/windows/LIALO.exe`), **nepoužívat** ztrátovou kompresi textur.
5. **Plný úklid GitHubu:** Odstranit zastaralý `LIALO_Alpha_Review_Pack.pdf` (`5.2 MB`) i zastaralou složku `alpha_showcase/` (`35` souborů vč. `21+ MB` starých GIFů z doby před overhaulem), nahradit čerstvými optimalizovanými screenshoty v `docs/media/`, archivovat 14 splněných Wave/Goal dokumentů do `docs/archive/`, uklidit `tools/` i `html/index.html` a kompletně přepsat `README.md` a `TO-DO-LIST.md`.
6. **Pořadí prací:** Nejprve uzavřít celý tento 7denní **v0.3.0 Closed Beta Polish, Balance & 10-Language Pass** a teprve poté rozšiřovat kampaň do **v0.4.0 (4-Hour Campaign Expansion — 6 uzlů/éra, větvení, eventy, elitní souboje, 2. fáze bossů)**.

---

## 2. Podrobný 7denní produkční harmonogram

---

### DEN 1 — Značka `Fujira Studios`, Bezpečná migrace savů, Skrytí DEV nástrojů a Kompletní úklid GitHubu
**Cíl dne:** Sjednotit identitu projektu, zabezpečit uživatelské savy při změně názvu aplikace, odstranit vývojářské prvky z produkčního UI a zbavit GitHub repozitář všech zastaralých dat.  
**Odhadovaný rozsah:** ~7–8 hodin (Dopoledne: Identita & Save migrace · Odpoledne: `--dev` gating & jména · Večer: Kompletní GitHub čistka & přepis dokumentace).

#### Blok 1A — Sjednocení značky & beztrátová migrace savů
- **`project.godot` (řádky 13–14):**
  - `config/name="LIALO — Fujira Studios"`
  - `config/description="Historical Prší Roguelike & Deckbuilder by Fujira Studios."`
- **`scripts/core/save_store.gd`:**
  - Přidat `SaveStore.migrate_legacy_user_dir(legacy_app_name: String = "LIALO — Fujara Studios") -> Dictionary`:
    - Zjistí nadřazenou složku `OS.get_user_data_dir()` (`app_userdata/`).
    - Pokud existuje složka `LIALO — Fujara Studios` a cílová složka `LIALO — Fujira Studios` ještě neobsahuje `campaign_save.cfg` ani `options.cfg`, bezpečně zkopíruje všechny `.cfg`, `.json` a `.bak` soubory pomocí atomického zápisu/ověření.
    - Původní soubory nemaže (zůstávají jako záchranná záloha) a zapíše marker `.migrated_from_fujara`.
- **`scripts/downpour_root.gd`:**
  - Zavolat `SaveStore.migrate_legacy_user_dir()` při startu `_ready()` **před** prvním načtením `options.cfg` a `campaign_save.cfg`.
  - Přidat v `scripts/core/game_events.gd` jednotný signál `language_changed(lang_code: String)` pro živou synchronizaci všech scén.
- **Přísné skrytí `DEV` nástrojů:**
  - Prověřit všechna místa s tlačítky `DEV` a `DEV 2: LORE [F10]` (hlavní menu v `downpour_root.gd`, inspektor v `scripts/ui/dev_asset_inspector.gd`, lore tool v `scripts/ui/story_lore_dev_tool.gd`, `[F9]` a `[F10]` zkratky).
  - Zpřístupnit je **výhradně** při explicitním parametru `"--dev" in OS.get_cmdline_args()` (nikdy v běžném spuštění z editoru bez `--dev`, nikdy v release exportu, nikdy na press screenshotech).
- **Oprava překlepů a konzistence jmen:**
  - `scripts/ui/deck_builder_panel.gd`: opravit `"Rádce Theodorit"` → `"Rádce Theodorik"`.
  - Zkontrolovat shodu všech 20 jmen bossů a měst mezi `scripts/lialo_catalog.gd` a `scripts/campaign/campaign_story_data.gd`.

#### Blok 1B — Kompletní úklid GitHub repozitáře (odstranění outdated dat)
- **Odstranění zastaralých binárek a před-overhaul médií z Gitu:**
  - Smazat sledovaný soubor `LIALO_Alpha_Review_Pack.pdf` (`5.2 MB`, zastaralý dokument z období před overhaulem).
  - Odstranit zastaralou složku `alpha_showcase/` (`35` sledovaných souborů včetně před-overhaul GIFů `anim_02_map_3d_living_world.gif` `6.62 MB`, `anim_03_combat_slam_and_puf.gif` `6.93 MB`, `anim_04_peek_and_sword_finisher.gif` `7.41 MB` = přes `21 MB` neaktuálních médií). Nahradí se 4–5 ostrými aktuálními screenshoty v `docs/media/` během Dne 7.
  - Smazat lokální nesledovaný archiv `LIALO_Alpha_Showcase.zip` (`39 MB`) v rootu projektu.
- **Audit `html/index.html`:**
  - Zkontrolovat `html/index.html` (`63 KB` z 1. 12.); buď ho aktualizovat na v0.3.0 web landing page, nebo jej vyřadit, pokud je nahrazen moderním Press Kit HTML hubem.
- **Archivace splněných plánů do `docs/archive/`:**
  - Přesunout 14 historických, již realizovaných plánovacích dokumentů z `docs/` do `docs/archive/`:
    - `ARCHIVE_PRISM_AND_HIDDEN_ITEMS.md`, `CAMPAIGN_STORY_PLAN.md`, `CAMPAIGN_STORY_V2_MASTER_PLAN.md`, `GOAL_V0198_3D_POWER_AND_RELICS_PLAN.md`, `GOAL_V0199_UI_RELICS_CHARACTERS_MP_PLAN.md`, `GOAL_V0200_POWER_3D_CAPTIONS_ALIGNMENT_PLAN.md`, `HANDDRAWN_3D_REWORK_PLAN.md`, `SFX_GENERATION_LIST.md`, `SOCIAL_MEDIA_CONTENT_PLAN.md`, `TIKTOK_5_VIDEO_INVIDEO_PLAN.md`, `TUTORIAL_DESIGN.md`, `WAVE_D_EXTREME_PUSH_PLAN.md`, `WAVE_E_MASTER_FOCUS_PLAN.md`, `WAVE_F_RADICAL_POLISH_PLAN.md`, `WAVE_H_MAJESTIC_CRAFT_PLAN.md` (podle aktuálnosti ponechat jen živé referenční dokumenty).
  - V kořeni `docs/` zůstanou pouze aktivní dokumenty: `MASTER_PLAN_V030_CLOSED_BETA.md`, `docs/alpha/`, `docs/press_kit/`, `docs/media/`, `docs/ARCHITECTURE.md` a `docs/I18N_GUIDE.md`.
- **Audit složky `tools/` (`46 .py` + `40 .gd` skriptů):**
  - Roztřídit jednorázové historické generátory z minulých vln do `tools/legacy/` (nebo nepoužívané smazat), aby hlavní složka `tools/` obsahovala jen aktivní ověřovací testy, benchmarky, telemetrický simulátor, i18n validátor a Press Kit builder.
- **Kompletní přepis `README.md`, `TO-DO-LIST.md` a dokumentace pro testery:**
  - `README.md`: přepsat od základu jako reprezentativní stránku celého projektu **LIALO (Fujira Studios)** — herní smyčka, přehled 5 ér, 10 jazyků, technická architektura (`LialoI18n`, `GameAudio`, `GameEvents`, `SaveStore`, `ScoringEngine`), přesná tabulka ovládání podle `project.godot`, příkazy pro všech 18+ testovacích sad a návod na spuštění/export.
  - `TO-DO-LIST.md`: vyčistit staré splněné položky Wave H a nahradit aktuálním stavem pro `v0.3.0 Closed Beta` a `v0.4.0 Campaign Expansion`.
  - `docs/alpha/README_TESTERS_CZ_EN.txt` & `docs/alpha/ALPHA_TESTER_CHECKLIST.md`: sjednotit na `Fujira Studios`, správnou save cestu a aktualizovaný postup bug reportů `[F12]`.

#### Akceptační kritéria Dne 1 (Definition of Done)
- Nový headless test `tools/verify_save_migration.gd` ověří atomickou migraci z mock složky `LIALO — Fujara Studios` do `LIALO — Fujira Studios` bez poškození záloh.
- `verify_alpha_readiness.gd` a `verify_engine_overhaul.gd` projdou s exit code `0`.
- Spuštění bez `--dev` nevykreslí žádné `DEV` tlačítko.
- `git status -sb` čistý, `LIALO_Alpha_Review_Pack.pdf` a `alpha_showcase/` odstraněny z aktivního stromu.

---

### DEN 2 — Single-Source-of-Truth Ekonomika, Hluboký Balanc, 20 Unikátních Bossů a 250-Run Simulátor
**Cíl dne:** Odstranit nejslabší místo z recenzí (`Balance 3–4/10`) — sjednotit všechna čísla do jediného zdroje pravdy, zavřít self-funding díry, dát všem 20 duelům unikátní pravidlo a ověřit balanc statisticky na 250 simulovaných runech.  
**Odhadovaný rozsah:** ~8 hodin (Dopoledne: Schema & rozbory karet · Odpoledne: Relikvie, třídy & 5 nových boss modifikátorů · Večer: 250-run simulátor & ladění KPI).

#### Blok 2A — Single-Source-of-Truth datové schéma (`lialo_catalog.gd` / `balance_table.json`)
- Centralizovat všechna číselná pole každé Power karty, relikvie, třídy, meče, elixíru i obtížnosti (`base_pts`, `bonus_chips`, `x_mult`, `bonus_gold`, `rival_drain`, `cost`, `charges`, `difficulty_mults`) na jedno místo v `scripts/lialo_catalog.gd` (exportovatelné jako `assets/data/balance_table.json`).
- **Tři konzumenti ze stejného zdroje:**
  1. `scripts/scoring_engine.gd` (výpočet skóre a ekonomiky)
  2. 3D karty a tooltipy v `scripts/battle_table_3d.gd` a `scripts/ui/deck_builder_panel.gd` (dynamická interpolace čísel do textů — žádná natvrdo napsaná čísla v popiscích!)
  3. `tools/build_critics_press_kit.py` (Press Kit tabulky generované přímo z kódu)
- **Tímto navždy zmizí všechny rozpory nalezené kritiky:**
  - `SPEC_ERA_RA`: sjednocení `pts: 32` vs `chips: 35`
  - `SPEC_ERA_AQUILA`: sjednocení `34` vs `+28`
  - `SPEC_ERA_GOLEM`: sjednocení `35` vs `+22`
  - `SPEC_ERA_KRAKEN`: sjednocení `36` vs `drain 15 / ×1.5`
  - `SPEC_ERA_TOMMY`: sjednocení `38` vs `+30 / +25g`
  - `SPEC_MIDAS`: sjednocení popisovaného `+15g` vs `"GUILD +16g"` na kartě

#### Blok 2B — Uzavření ekonomických děr & audit celého katalogu
- **`SPEC_MIDAS` (Midasův dotek):**
  - Cena v obchodě: `18 Fl` → **`28 Fl`**.
  - Efekt: `+20 bodů` & **`+10 Fl`** (čistá investice `-18 Fl`, žádné bezplatné samofinancování během 1 zahrání).
- **`TRELIC_GOLD_SCALES` (Měšec kupce / Merchant's Coin Purse):**
  - Cena: `20 Fl` → **`32 Fl`**.
  - Výnos: `+22 Fl` → **`+14 Fl + dobrání 1 karty`** (investice se vrátí až po 3 aktivacích napříč duely, nikoli se ziskem při 1. použití).
- **`REL_ERA_LEDGER` (Černá kniha dluhů):**
  - Cena: `36 Fl` → **`48 Fl`**.
  - Efekt: z bezpodmínečného `+25 & ×1.25` na každou Power kartu změnit na **podmíněný efekt `+15 bodů & ×1.20`**, který se spustí pouze při zahrání Power karty v **Kombu** nebo s **≥ 2 vyloženými kartami** (vysoká odměna za správnou stavbu tahu, ne pasivní auto-pick).
- **Třídy karet (`CARD_CLASSES`):**
  - `NORMAL`: `gold_bonus` snížen z `+6 Fl` → **`+3 Fl`** na zahrání (konec rané zlaté inflace v Egyptě).
  - `MERCHANT`: `gold_bonus` snížen z `+15 Fl` → **`+10 Fl`**, cena kovárny upravena z `22 Fl` → **`26 Fl`** (návratnost za ~4 zahrání místo 2–3).
- **Kompletní audit zbývajících položek:**
  - Projít všech 13 pasivních relikvií (pravidlo: každá relikvie s cenou `≥ 30 Fl` vyžaduje taktickou podmínku nebo trade-off), všech 10 stolních 3D relikvií, všech 5 mečů a 7 elixírů.
  - Prověřit strop násobičů u `SPEC_GAMBLER` (`scoring_engine.gd:802`, `×3.0` v kombu) a `REL_FINAL_TOLL` (`scoring_engine.gd:496`) pomocí simulátoru tak, aby žádná jednotlivá synergie nevyřadila křivku obtížnosti 4. a 5. éry.
- **Transparentní matematika obtížnosti:**
  - V UI i Press Kitu jasně vypsat přesné násobiče cílů a agresivity AI pro obtížnosti *Poutník (Lehčí)*, *Stratég (Normální)* a *Mistr (Těžší)*.

#### Blok 2C — 20 skutečně unikátních duelů (náhrada 5 duplicitních boss modifikátorů)
Dnes se v `scripts/lialo_catalog.gd` (`581/587`, `607/613`, `633/639`, `659/665`, `685/691`), `scripts/battle_table_3d.gd` a `scripts/scoring_engine.gd` opakují v každé éře modifikátory `SCROLL_TAX`, `IRON_WALL`, `IRON_JOUST`, `SHIFTING_WINDS`, `SYNDICATE_CUT` dvakrát. Nahradíme duplicitní výskyty **5 novými érově ukotvenými modifikátory**:
1. **Éra 1 — Alexandrie:** `PHAROS_BEACON` *(Světlo Majáku: každé sudé kolo jsou Červené/Žaludy posíleny o `+12 b.`, sólo líznutí přidá soupeři `+4 b.`)* — odděleno od `SCROLL_TAX` v Karnaku.
2. **Éra 2 — Londinium / Řím:** `TESTUDO_PHALANX` *(Želví formace: dokud má soupeř štít/HP > 50 %, sólo karty mají `-20%`, ale 3+ komba prorazí obranu s `+25 b.`)* — odděleno od `IRON_WALL`.
3. **Éra 3 — Benátky / Vídeň:** `GUILD_CHARTER` *(Cechovní glejt: každá zahraná třída karty dává progresivní cechovní bonus, ale opakování stejné barvy bez změny stojí `-6 b.`)* — odděleno od `IRON_JOUST`.
4. **Éra 4 — HMS Pearl:** `BROADSIDE_SALVO` *(Boční salva: každá Sedma či Power karta odpálí salvu `+14 b.` na oba stoly, remíza na konci tahu zraňuje nízké ruce)* — odděleno od `SHIFTING_WINDS`.
5. **Éra 5 — Alcatraz:** `CELLBLOCK_LOCKDOWN` *(Přísná vazba: maximálně 1 Power karta za 2 kola bez penalizace, ale čistá 4-karetní komba dávají `×1.40` průlom)* — odděleno od `SYNDICATE_CUT`.

#### Blok 2D — 250-Run Monte Carlo Balance Simulátor (`tools/sim_balance_telemetry.gd`) & lokální logování runů
- Napsat rychlý headless simulátor provádějící **250 kompletních runů kampaní** (5 build archetypů: `GUILLOTINE_ACES`, `MAGE_CHARGE`, `KNIGHT_BASTION`, `MERCHANT_ECO`, `THIEF_STEAL` × 3 obtížnosti).
- **Měřené metriky & cílové KPI pásma:**
  - Win-rate po érách na Normal: Éra 1 `78–88 %`, Éra 2 `68–80 %`, Éra 3 `58–70 %`, Éra 4 `50–64 %`, Éra 5 `42–58 %`.
  - Průměrný počet tahů na duel: `5–9` tahů (ani 2-tahový stomp, ani 20-tahový grind).
  - Průměrné zlaťáky při vstupu do Obchodníka: `110–250 Fl` (vždy reálná volba mezi 2–3 předměty, nikdy inflačních `850 Fl`).
  - Detektor anomálií: automatické varování při win-rate jakéhokoli archetypu `> 85 %` nebo `< 25 %`.
- **Lokální run log pro closed betu:**
  - Ukládat anonymizované statistiky dokončených duelů/runů do `user://telemetry_runs.json` přes `SaveStore` a automaticky je přibalovat k bug/feedback balíčku při stisku `[F12]` (`scripts/ui/alpha_diagnostics.gd`).

#### Akceptační kritéria Dne 2 (Definition of Done)
- `verify_catalog_cleanup.gd` a `verify_era_opponents.gd` hlásí `0` chyb a `20/20` unikátních duelových pravidel.
- `sim_balance_telemetry.gd` úspěšně doběhne pro 250 runů a všechny 5 archetypů spadá do definovaných KPI pásem.
- Ani na jedné kartě v kódu, 3D scéně ani Press Kitu se neobjeví protichůdná čísla.

---

### DEN 3 — Přepracování Bitevního HUD, Progresivní Onboarding (konec „System Overloadu“), Přemapování kláves a Přístupnost
**Cíl dne:** Snížit kognitivní zátěž bitvy na úroveň profesionální karetní hry, odstranit překrývání panelů a dát hráči úplnou kontrolu nad ovládáním i tempem.  
**Odhadovaný rozsah:** ~8 hodin (Dopoledne: 2-vrstvý HUD & overlay mutex · Odpoledne: Čitelnost karet, progresivní onboarding & „Jak hrát Prší“ · Večer: InputMap, Key Remapping UI & časovač bez limitu).

#### Blok 3A — Dvouvrstvý bitevní HUD & přísný mutex překryvných oken (`scripts/battle_table_3d.gd`)
- **Klidová vrstva (vždy viditelná, maximálně 3 jasné kotvy):**
  1. **Horní lišta cíle a stavu:** Dvojí podmínka vítězství srozumitelně vedle sebe (*„Cíl skóre: 0 / 55 (0 %)“* s normalizovaným `%` progress barem éry **NEBO** *„Vyprázdni ruku / Stáhni HP soupeře“*).
  2. **Kompaktní karta soupeře:** Portrét, aktuální HP/skóre, aktivní barva na stole a 1-řádkový název pravidla bosse.
  3. **Spodní herní lišta:** Ruka hráče + čistá klikatelná tlačítka akcí myší (`Hrát`, `Líznout`, `Seřadit`, `Stůl [TAB]`, `Balíček`, `Nápověda`).
- **Kontextová vrstva (pouze na vyžádání / při interakci):**
  - Detailní skórovací rovnice `(Base + Chips) × Mult`, dlouhé popisy relikvií/mečů a bojový deník (`combat_log_drawer.gd`) se zobrazí jen při najetí myší na kartu, skládání komba nebo otevření zásuvky.
- **Přísný mutex překryvných oken (`_active_overlay_id`):**
  - V jednom okamžiku smí být aktivní **nejvýše 1** pomocný overlay (`tutorial_popup` / `boss_intent` / `unlock_tip` / `modal`).
  - Během otevřeného tutoriálového okna (`_check_campaign_micro_tutorial` a `✦ VETO A SÁZKA MEČEM`) automaticky skrýt/odložit `_boss_intent_pill` (`battle_table_3d.gd:9997`) i sekundární bannery.
  - Překotvit tutoriálové panely mimo střed hrací desky a mimo pravý horní portrét soupeře.

#### Blok 3B — Čitelnost tříd karet a zvětšení písem
- **Vizuální odlišení 4 tříd karet (`Mág / Rytíř / Zloděj / Kupec`):**
  - Zvětšit odznaky tříd na 3D kartách v `battle_table_3d.gd` a v `scripts/ui/deck_builder_panel.gd` a doplnit výrazné vysoce kontrastní heraldické siluety (Plamenná hůl, Rytířský štít, Zkřížené dýky, Kupecké váhy), aby rozpoznání třídy nestálo jen na tenkém okraji rámečku.
- **Typografická hygiena:**
  - Zvětšit minimální velikost drobného písma na řádcích v `deck_builder_panel.gd`, na štítcích lodí v `pirate_ocean_map_3d.gd` a v nápovědě bitevního HUDu (čitelné i bez zapnutého Velkého písma).

#### Blok 3C — Řešení „System Overloadu“: Progresivní odhalování & globální „Jak hrát Prší“
- **Postupné představování mechanik v 1. éře (s volbou „Veterán / Odemknout vše ihned“ pro pokročilé hráče):**
  - **Duel 1 (Abú Simbel):** Základní pravidla *Prší* + Combo Slam (stejná hodnota karet) + jasná podmínka výhry. Žádné přetížení vedlejšími systémy.
  - **Duel 2 (Luxor):** Představení **Veta ruky + 3D stolu & Sázky mečem** (1 stručný nenáročný popup).
  - **Duel 3 (Karnak):** Odemčení **Tříd karet (Mág/Rytíř/Zloděj/Kupec), Power karet a Obchodníka**.
  - **Duel 4 (Alexandrie — Boss):** Zapojení **3D stolních relikvií, elixírů a Boss modifikátoru**.
  - *Rychlá hra, Endless režim a profil s přepínačem Veterán* mají všechny systémy odemčené od 1. tahu.
- **Vizuální 3-kartový mini-průvodce „Jak se hraje Prší“:**
  - Přístupný před 1. duelem i kdykoli z pauzy (`F1`): (1) Přikládání barvy/hodnoty, (2) Speciální efekty *Prší* (Sedma `+2`, Eso `Stop`, Svršek `Změna barvy`), (3) Roguelike vrstva (Combo Slams + cíl skóre). Navrženo tak, aby pravidla během 45 sekund pochopil i hráč v USA, Číně nebo Japonsku, který nikdy *Prší* nehrál.
- **First-Launch Quick Setup Modal (`scripts/downpour_root.gd`):**
  - Při úplném 1. spuštění profilu nabídne kompaktní dřevořezovou kartu s okamžitou volbou: **Jazyk (z 10 jazyků)**, **Velký text HUD**, **Symboly pro barvoslepé**, **Limit tahu (vč. Bez limitu)** a **Obtížnost s přesnými čísly**.

#### Blok 3D — Sjednocení `InputMap`, plné přemapování kláves & „Bez limitu tahu“
- **`project.godot` + `scripts/battle_table_3d.gd`:**
  - Vytvořit řádnou akci `lialo_stage` (`JOY_BUTTON_Y` + pravé tlačítko myši) pro skládání komba místo nekonzistentního přímého čtení `JOY_BUTTON_Y` a chybného popisu `lialo_confirm`.
  - Oddělit přepínání pohledu `lialo_view_table` (`[TAB]`) od potvrzení/posunu `lialo_confirm` (`[SPACE]` / `JOY_BUTTON_A`), aby mezerník neměl v boji 3 matoucí významy najednou.
  - Plné klikací ovládání myší jako primární cesta + intuitivnější zkratky + stručný 6-klávesový přehled v pauze/`F1`.
- **`scripts/lobby_options_3d.gd`:**
  - **Plný Key Remapping UI:** sekce v Nastavení umožňující kliknutím přemapovat libovolnou akci `lialo_*` (s ochranou proti kolizi kláves a tlačítkem *Obnovit výchozí*), uloženou v `options.cfg`.
  - **Časovač tahu bez limitu:** opravit dosavadní omezení `clampi(..., 30, 45)` na řádku `1312` v `lobby_options_3d.gd` a zavést cyklus **`Bez limitu (0 s)` / `35 s` / `45 s` / `60 s`**.
  - **Sjednocení rychlosti bitvy:** opravit rozpor řádku `1273` (`"Normální (1.4×)"`) vs `1.0× / 1.5× / 2.0×` tak, aby kód, UI i dokumentace uváděly jednotné hodnoty **`1.0× / 1.5× / 2.0×`**.

#### Akceptační kritéria Dne 3 (Definition of Done)
- Nový test `tools/verify_hud_and_controls.gd` ověří: max 1 aktivní overlay v bitvě, nulový překryv rectů `_boss_intent_pill` vs tutoriál popup, funkci všech `lialo_*` akcí včetně remappingu i volby `turn_timer_sec = 0` (Bez limitu).
- `verify_battle_redesign.gd` a `verify_gameplay_overhaul.gd` projdou bez chyb.

---

### DEN 4 — Architektura 10 světových jazyků (`LialoI18n`), Font Fallback Pipeline a Extrakce všech 1 580+ stringů
**Cíl dne:** Vytáhnout z kódu všech 1 580+ rozptýlených podmínek `_lang == "cs"` / `name_cs`, postavit čistou datovou vrstvu `LialoI18n`, zajistit kompletní podporu azbuky i CJK fontů bez jediného prázdného znaku a dokončit 100% `cs` + `en` základnu.  
**Odhadovaný rozsah:** ~8 hodin (Dopoledne: `LialoI18n` engine + Font fallbacks · Odpoledne & Večer: Extrakce a migrace všech 25 skriptů do JSON domén).

#### Blok 4A — Centrální lokalizační engine (`scripts/core/lialo_i18n.gd`)
- Struktura překladových dat pod `assets/i18n/<lang>/`:
  - `ui.json` — hlavní menu, možnosti, key remapping, bitevní HUD, obchodník (`peddler_stall_3d.gd`), Deck Forge, MP Lobby, MP Aréna, tutoriál „Jak hrát Prší“, chyby, hlášky
  - `catalog.json` — 20 Power karet, 13 pasivních relikvií, 10 stolních relikvií, 5 mečů, 7 elixírů, 4 třídy karet, 20 bossů, měst a všech 20 boss modifikátorů
  - `story.json` — 27 komiksů (80 panelů), 5 pečetí, 3 konce, Codex, Theodorikovy komentáře a interlude texty
- **API `LialoI18n`:**
  - `LialoI18n.set_language(code: String)` (validuje proti 10 podporovaným kódům, ukládá do `options.cfg`, vysílá `GameEvents.language_changed`).
  - `LialoI18n.tr_key(key: String, params: Dictionary = {}) -> String` (s podporou pojmenovaných parametrů `{gold}`, `{pts}`, `{mult}` a automatickým fallbackem `<lang> → en`).
  - `LialoI18n.tr_plural(key: String, count: int, params: Dictionary = {}) -> String` (pro správné tvary v češtině, ruštině, francouzštině atd.).
  - `LialoI18n.get_supported_languages()` vracející endonyma pro přepínač v `lobby_options_3d.gd`: `Čeština`, `English`, `简体中文`, `Español`, `Deutsch`, `Français`, `Português (Brasil)`, `Русский`, `日本語`, `한국어`.

#### Blok 4B — Typografie a Multi-Script Font Fallback Pipeline (`scripts/ui/lialo_theme.gd`)
- Ponechat všechny 4 autorské dřevořezové fonty (`LialoDisplay.ttf`, `LialoBody.ttf`, `LialoQuill.ttf`, `LialoScript.ttf`) jako primární písma pro latinku (vč. kompletní české, německé, francouzské, španělské a portugalské diakritiky).
- Do `assets/fonts/fallbacks/` přidat legální open-source (SIL Open Font License) patkové/knižní fallback fonty pokrývající:
  - **Azbuku (`ru`)** — kompatibilní klasický serif s českou/ruskou šířkovou metrikou
  - **Zjednodušenou čínštinu (`zh_CN`)** — Noto Serif SC (subset / CJK serif)
  - **Japonštinu (`ja`)** — Noto Serif JP (kanji + hiragana + katakana)
  - **Korejštinu (`ko`)** — Noto Serif KR (hangul)
- V `LialoTheme._get_font()` je napevno propojit přes `FontFile.fallbacks`, aby **všech 10 jazyků** fungovalo okamžitě i v 3D `Label3D`, bohatém `RichTextLabel` a standardních `Control` prvcích bez jediného `□□□` tofu znaku.

#### Blok 4C — Kompletní refaktor 25 skriptů (extrakce 1 580+ inline větví)
Převést na `LialoI18n.tr_key(...)` veškerý kód v těchto souborech (od největších po nejmenší):
1. `scripts/battle_table_3d.gd` (`~650` zásahů)
2. `scripts/downpour_root.gd` (`~277` zásahů)
3. `scripts/lialo_catalog.gd` (`~271` zásahů)
4. `scripts/ui/deck_builder_panel.gd` (`~71` zásahů)
5. `scripts/cinematic_profiles.gd` (`~64` zásahů)
6. `scripts/campaign/campaign_story_data.gd` (`~59` zásahů)
7. `scripts/mp/mp_lobby_overlay.gd` (`~30` zásahů)
8. `scripts/ui/story_lore_dev_tool.gd`, `scripts/battle/battle_rules_engine.gd`, `scripts/battle/power_card_vfx_showcase.gd`, `scripts/scoring_engine.gd`, `scripts/campaign/campaign_rewards_modal.gd`, `scripts/ui/regional_map_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`, `scripts/battle/combat_log_drawer.gd`, `scripts/mp/mp_config.gd`, `scripts/ui/comic_cutscene_player.gd`, `scripts/lobby_options_3d.gd`, `scripts/ui/lobby_card_choreographer.gd`, `scripts/cinematic_director.gd`, `scripts/ui/story_interlude_modal.gd`, `scripts/ui/alpha_diagnostics.gd`, `scripts/ui/chronicle_codex_panel.gd`, `scripts/battle/bankai_fx.gd`.
9. Navíc nově napojit dříve čistě anglické skripty: `scripts/ui/peddler_stall_3d.gd` (`"★ PEDDLER'S WAGON ★"`, `"Florins"`, `"Reroll"`, `"Leave Stall"`, `"Buy"`), `scripts/mp/mp_battle_table_3d.gd` (`"YOUR TURN"`, `"DRAW"`, `"Leave"`) a `scripts/mp/mp_dev_entry.gd`.

#### Akceptační kritéria Dne 4 (Definition of Done)
- Vznikne automatický validátor `tools/verify_i18n.py` kontrolující:
  - 100% paritu klíčů mezi `en` a `cs`,
  - 100% paritu `{placeholderů}`,
  - nulový zbytkový hardcodovaný UI text v `peddler_stall_3d.gd` a `mp_battle_table_3d.gd`,
  - kontrolu pokrytí Unicode glyfů v připojených fontech.

---

### DEN 5 — Překlad zbylých 8 světových jazyků, UI Overflow QA (DE/RU/CJK) a Pacing Komiksů
**Cíl dne:** Dodat kompletní, literárně stylizované překlady všech 8 dalších světových jazyků (včetně zjednodušené čínštiny a ruštiny), ověřit rozložení UI proti oříznutí textu a vylepšit rámování komiksů.  
**Odhadovaný rozsah:** ~8–9 hodin (Dopoledne: Glosář & Evropské jazyky `de/fr/es/pt_BR` · Odpoledne: `ru/zh_CN/ja/ko` · Večer: Stress-test UI přetečení + komiksy).

#### Blok 5A — Jednotný terminologický glosář & kompletní překlad 8 jazyků
Aby hra nepůsobila jako strojový překlad, vytvoříme závazný **LIALO Woodcut & Tavern Glossary** pro stálé pojmy (*Prší, Zlaťáky/Florins, Combo Slam, Sázka mečem, Veto ruky, Mocná karta, Relikvie, Pět pečetí, Rádce Theodorik, Cechovní třídy*) a přeložíme kompletně všechny 3 JSON domény (`ui.json`, `catalog.json`, `story.json`):
- **Vlna 1 — Evropské & Latinskoamerické jazyky:**
  - `de` (**Deutsch**) — s ohledem na +30–40 % delší složená slova a přesnou herní terminologii (*Mau-Mau / Prší* kontext)
  - `fr` (**Français**) — pečlivá typografie a práce s rody u názvů karet a relikvií
  - `es` (**Español**) — neutrální srozumitelná španělština pro ES + LatAm
  - `pt_BR` (**Português — Brasil**) — přirozená brazilská herní terminologie pro roguelike deckbuildery
- **Vlna 2 — Azbuka & Východoasijské jazyky:**
  - `ru` (**Русский**) — bez ukrajinštiny; správná práce s `tr_plural` pro skloňování bodů a zlaťáků
  - `zh_CN` (**简体中文**) — stručné, úderné termíny pro deckbuilder mechaniky v tradičním literárním tónu
  - `ja` (**日本語**) — přirozená terminologie japonských karetních her + historická atmosféra
  - `ko` (**한국어**) — kompletní lokalizace bez zalomených slov uprostřed slabik

#### Blok 5B — Stress-Language UI Overflow & Glyph QA (`tools/verify_i18n_ui.gd`)
- Automatizovaný průchod hlavních obrazovek (Hlavní menu, Nastavení, Obchodník, Deck Forge, Bitevní HUD, MP Lobby, Komiks) v nejnáročnějších jazycích:
  - **Nejdelší texty (`de`, `ru`):** kontrola, že se žádné tlačítko neořízne (`clip_text`), `Label` / `RichTextLabel` používají `AUTOWRAP_WORD_SMART` a kontejnery mají dostatečnou rezervu.
  - **CJK (`zh_CN`, `ja`, `ko`):** kontrola zalamování bez nutnosti mezer a nulový výskyt chybějících glyfů `□`.

#### Blok 5C — Rámování komiksových cutscén, titulky a vyprávěcí tempo (`scripts/ui/comic_cutscene_player.gd`)
- **Oprava prázdné plochy u 1. panelu:** Když je zatím odhalen jen 1. panel kompozice, aktivní panel se inteligentně vycentruje / zvětší s pečetěným pergamenovým okrajem (už žádných 2/3 prázdného místa jako v původním screenshotu `12_comic_cutscene.png`).
- **Přístupnost titulků:** Velikost písma komiksových dialogů se přímo škáluje podle `large_text_mode`.
- **Narativní rytmus:** Hlavní komiksové cutscény zůstávají pro klíčové epochové zvraty, Pečeti a 3 konce; doplňkové historické pozadí se přesune do volitelných mapových a Codex tooltipů pro plynulejší herní spád.

#### Akceptační kritéria Dne 5 (Definition of Done)
- `tools/verify_i18n.py` hlásí **10 / 10 jazyků = 100.0 % pokrytí klíčů, 0 neshod placeholderů, 0 chybějících glyfů**.
- `tools/verify_i18n_ui.gd` a `verify_story_comics.gd` projdou s nulovým přetečením UI.

---

### DEN 6 — Férový LAN/VPN Multiplayer + Bot Arena, Vizuální doladění 3D scén a Audio Mix Audit
**Cíl dne:** Uvést multiplayer do naprosto poctivého a vizuálně plnohodnotného stavu, dotáhnout jediné 3 slabší 3D obrazovky na úroveň zbytku hry a připravit zvukové ukázky pro kritiky.  
**Odhadovaný rozsah:** ~7 hodin (Dopoledne: Multiplayer UX & Aréna · Odpoledne: Pirátské moře & 3D Světová mapa · Večer: Audio bus audit & Press vzorky).

#### Blok 6A — Poctivý LAN / Soukromý stůl Multiplayer (`mp_dev_entry.gd`, `mp_lobby_overlay.gd`, `mp_battle_table_3d.gd`)
- **Čisté pojmenování v Hlavním menu i Lobby (přeloženo do všech 10 jazyků):**
  - Název režimu: **„LAN / Soukromý stůl (s přáteli)“ / „LAN / Private Table (Friends via LAN/VPN)“**.
  - Kompletně odstranit falešnou kartu **`QUICK PLAY`** („Auto-join a public tavern table“) i matoucí stav **`Offline`**.
  - **3 funkční a jasné karty v MP Lobby:**
    1. **Hostovat soukromý stůl (LAN / VPN)** — zobrazí lokální/VPN IP, port `24780`, tlačítko pro zkopírování pozvánky do schránky a krátký návod na LAN / ZeroTier / Radmin.
    2. **Připojit se ke stolu (IP / kód)** — přímé připojení k příteli bez klamavých slibů veřejného matchmakingu.
    3. **Trénink proti botům (2–4 hráči)** — plnohodnotná offline 4-player krčma k vyzkoušení ihned.
  - Stavový odznak změnit z `"Offline"` na **`Připraveno (LAN / VPN)`**.
- **Oživení 3D Multiplayer Arény (`mp_battle_table_3d.gd`):**
  - Napojit 100 % HUDu na `LialoI18n` a živou změnu jazyka.
  - Doplnit teplejší svíčkové osvětlení stolu, portréty a rubové vějíře karet obsazených botů/soupeřů a zřetelný zlatý indikátor aktivního tahu, aby MP aréna nepůsobila chladně ani prázdně vedle single-playeru.

#### Blok 6B — Vizuální doladění 3 slabších obrazovek *(beze změny komprese textur)*
- **3D Pirátská karibská mapa (`scripts/ui/pirate_ocean_map_3d.gd`):**
  - Zjemnit frekvenci a kontrast vln v oceánském shaderu (odstranit moiré šum), oteplit barvu hladiny do rytého dřevořezového tyrkysu ladícího s pergamenem, sjednotit titulek a štítky lodí na `LialoTheme.display_font()`.
- **3D Světová mapa (`scripts/downpour_root.gd`):**
  - Upravit černý plochý materiál řeky na stylizovanou inkoustově-břidlicovou rytou vodní hladinu a zahustit shluky dřevořezových stromů a orientačních prvků podél cest i pobřeží.
- **Konzistenční kontrola napříč všemi 5 érami:**
  - Finální kontrola osvětlení 3D stolních relikvií a nových siluetových odznaků tříd karet.

#### Blok 6C — Audit 5-Bus Audio Mixu & Export vzorků (`scripts/core/game_audio.gd`, `default_bus_layout.tres`)
- Ověřit chování sběrnic (`Master`, `BGM`, `SFX`, `Ambience`, `UI`), limiteru (`-0.5 dB`), plynulého duckingu hudby během Power Card 3D efektů a anti-spam throttlingu při rychlém zahrání 4 karet najednou.
- Vyčlenit a otestovat **3 čisté MP3 audio ukázky** (`bgm_lobby_znelka.mp3`, `bgm_era1_egypt.mp3`, `bgm_battle_epic.mp3` + krátký záznam soubojových SFX) do Press Kitu v2, aby recenzenti mohli plně hodnotit i hudbu a zvuk.

#### Akceptační kritéria Dne 6 (Definition of Done)
- `verify_progression_mp.gd`, `verify_map_landmarks_e4_gpu.gd`, `verify_intro_lobby_3d.gd`, `verify_hearts_3d.gd` a `verify_hero_table_props.gd` projdou bez chyb.
- Screenshot MP Arény ukazuje obsazený 4-player stůl s kartami, teplým světlem a lokalizovaným HUDem.

---

### DEN 7 — Reálný GPU FPS Benchmark, Press Kit v2 (bez „n/a“ mezer), Kompletní QA Matice, Export & GitHub Release
**Cíl dne:** Přinést tvrdá, nezávisle ověřitelná data (GPU FPS, 250-run balance logy, zdrojové ukázky, audio), provést kompletní verifikaci všech 18+ testů a vydat čistý Closed Beta `v0.3.0` build + aktualizovaný GitHub.  
**Odhadovaný rozsah:** ~7 hodin (Dopoledne: GPU FPS benchmark · Odpoledne: Press Kit v2 & čisté screenshoty · Večer: Master test gate, bezztrátový export & GitHub release).

#### Blok 7A — Reálný OpenGL 3.3 GPU FPS Benchmark (`tools/benchmark_gpu_fps.gd`)
- Spouští se s reálným grafickým oknem (ne `--headless`) v `1920×1080` (+ kontrolní průchod ultrawide `3440×1440` pro UI ukotvení) a měří:
  - **Průměrné FPS, 1 % Low (P1), 5 % Low (P5)**, využití video paměti a časy načtení ve 4 reálných scénách:
    1. Hlavní Lobby (3D stůl + světlo + menu)
    2. 3D Světová mapa + 2.5D regionální mapa
    3. Aktivní bitva + Power Card 3D VFX showcase
    4. 4-hráčová Multiplayer Aréna s boty
- Automaticky zapíše přesnou konfiguraci HW (`OS`, `CPU`, `RenderingServer.get_video_adapter_name()`, rozlišení) a naměřené hodnoty do `docs/press_kit/BENCHMARK_GPU_REPORT.md`.

#### Blok 7B — Press Kit v2 & Čistá sada QA screenshotů (`tools/build_critics_press_kit.py`, `tools/capture_visual_overhaul_qa.gd`)
- **Oprava chyb Press Kitu z `v0.2.0`:**
  - Opravit regex v `parse_seals()`, aby byla tabulka **The Five Seals** v Dossieru plně vyplněná.
  - Vložit reálné výsledky **250-run balance simulátoru**, tabulku **reálného GPU FPS benchmarku**, vybrané **ukázky kódu** (`CARD_CLASSES`, `scoring_engine.gd`, `InputMap`), **ukázky scénáře & dialogů komiksů** (napříč jazyky) a **3 přiložené audio ukázky** → odstranění všech `"n/a / nelze ověřit"` výtek kritiků.
- **Vylepšený generátor screenshotů (`capture_visual_overhaul_qa.gd`):**
  - Skryté `DEV` panely, realistických `200 Fl` v Obchodníkovi (místo syntetických `850 Fl`), plná 4-hráčová MP aréna s boty a kartami, čistý 2-vrstvý HUD bez kolizí, centrovaný komiks a navíc **10-jazykový UI showcase arch** (`CZ/EN/DE/RU/ZH-CN/JA/KO`).
  - Export 4–5 ostrých reprezentativních obrázků do `docs/media/` pro nový `README.md` na GitHubu.

#### Blok 7C — Závěrečná verifikační brána, Bezztrátový export & GitHub Publish
- Spuštění všech **18+ automatizovaných sad** (všech 14+ existujících sad + `verify_save_migration.gd`, `verify_i18n.py`, `verify_i18n_ui.gd`, `verify_hud_and_controls.gd`, `sim_balance_telemetry.gd`, `benchmark_gpu_fps.gd`) → cíl **100 % PASS, 0 script errors, 0 orphan nodes, 0 ObjectDB leaks**.
- Export Windows 64-bit release `build/windows/LIALO.exe` (při zachování bezztrátové kvality `~478 MB`), tvorba `build/windows/LIALO_ClosedBeta_v0.3.0_Win64.zip` a regenerace `LIALO_Critics_Review_SingleFile.html` + `LIALO_AI_Critic_Upload_Pack`.
- Doplnit v Poznámkách k vydání informaci o nepodepsaném `.exe` (SmartScreen instrukce pro beta testery) a naplánovat code-signing před veřejným Steam Next Fest demem.
- Čistý commit na `main`, push na `origin/main` a označení milestone tagem **`v0.3.0-beta`**.

---

## 3. Navazující Roadmapa (Až PO uzavření Closed Beta `v0.3.0`)

- **`v0.4.0` — 4-Hour Campaign Expansion:** Rozšíření kampaně z 20 lineárních duelů na 30 uzlů (6 uzlů / éra), větvené cesty na mapě, Elitní souboje, náhodné hospodské události a 2. fáze bossů — stavěné na již vybalancované ekonomice a 10-jazykovém systému `LialoI18n`.
- **`v0.5.0` — Playtest ladění & Veřejný demo milestone:** Sběr reálných `telemetry_runs.json` dat od 10–20 testerů z uzavřené bety, vyhodnocení případného Steamworks / relay online matchmakingu podle zájmu komunity a digitální podpis `.exe` certifikátem před veřejným demem.

---

## 4. Registr rizik, Guardrails a Kontrolní Checklist

| Riziko | Dopad | Ochranné opatření (Guardrail) |
| :--- | :---: | :--- |
| Přejmenování `config/name` (`Fujara` → `Fujira`) skryje staré savy | Vysoký | `SaveStore.migrate_legacy_user_dir()` při startu před načtením savů + ponechání zálohy + `verify_save_migration.gd`. |
| Chybějící glyfy (`□`) u `ru` / `zh_CN` / `ja` / `ko` | Vysoký | SIL OFL serif fallbacky v `LialoTheme._get_font()` + automatická kontrola glyfů ve skriptu `verify_i18n.py`. |
| Oříznutí dlouhých textů v `de` / `ru` (+35 % délka) | Střední | `AUTOWRAP_WORD_SMART`, flexibilní min. velikosti v UI + screenshot audit `verify_i18n_ui.gd`. |
| Přehnaný nerf ekonomiky udělá 4.–5. éru nehratelnou | Střední | Povinný 250-run simulátor `sim_balance_telemetry.gd` hlídající KPI pásma win-rate pro každý archetyp. |
| Zamrznutí headless testů v Godotu (`frame_post_draw`) | Střední | Striktní dodržení `GEMINI.md`: žádný `frame_post_draw` pod `--headless`, interní `60s` fail-safe timer, `NotificationTimeoutSeconds <= 120`. |

### Týdenní postupový checklist
- [x] **Den 1:** Značka `Fujira Studios`, migrace savů, skrytí `DEV` mimo `--dev`, plný úklid GitHubu (`alpha_showcase/`, PDF, `docs/archive/`, nový `README.md`)
- [x] **Den 2:** Single-Source-of-Truth čísla, oprava `SPEC_MIDAS` / `TRELIC_GOLD_SCALES` / `REL_ERA_LEDGER` / tříd, 5 nových boss modifikátorů, 250-run simulátor
- [x] **Den 3:** 2-vrstvý bitevní HUD, mutex overlayů, čitelné siluety tříd, progresivní odhalování + „Jak hrát Prší“, `InputMap` remapping UI + „Bez limitu tahu“
- [x] **Den 4:** `LialoI18n` engine, 10-jazykový přepínač, font fallbacky (`ru`/`zh_CN`/`ja`/`ko`), extrakce 1 580+ stringů + `peddler_stall_3d.gd` + `mp_battle_table_3d.gd` (`cs` + `en` 100 %)
- [x] **Den 5:** Překlady zbylých 8 jazyků (`zh_CN`, `es`, `de`, `fr`, `pt_BR`, `ru`, `ja`, `ko`), UI overflow QA, centrování a pacing komiksů
- [x] **Den 6:** Poctivý LAN/VPN + Bot multiplayer, plná 4P MP aréna, doladění Pirátského moře & 3D Světové mapy, audio audit & MP3 ukázky
- [ ] **Den 7:** Reálný GPU FPS benchmark, opravený Press Kit v2 bez `n/a`, 18+ testů 100 % PASS, bezztrátový export `v0.3.0` + `git tag v0.3.0-beta`
