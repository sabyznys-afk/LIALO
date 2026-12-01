# VLNA F — Radikální Polish, Nulové Mikrolagy, Fullscreen Výhra & Živý Příběh (`v0.216+`)

> **Kontext:** Tento plán vznikl ze živého playtestu a 4 QA screenshotů po dokončení Vln E1–E6 (`3c37788`). Místo drobných záplat přináší **radikální zásah od kořene architektury** do výkonu při hraní karet, atmosféry postavy Theodorika, filmového finále souboje, bojové mlhy, přítomnosti příběhu napříč celou kampaní, výuky balíčku v tutoriálu a kompletní animace Bazaru.

---

## 🎯 Hlavní principy Vlny F

1. **Nulové zadrhnutí v jádru hry:** Položení karty je nejčastější akce v LIALO — musí mít **0 ms alokační/shader stutter**.
2. **Méně textu, 3× více pocitu a podívané:** Hráč čte čísla a ikony okamžitě; emoce dělá kamera, světlo, shader a 3D/2D pohyb.
3. **Žádný mrtvý obsah z předchozích vln:** Všech `22/22` komiksových scén už v projektu existuje — hráč je musí reálně zažít v kampani, ne jen ve `[F10]` Dev Toolu.
4. **Každá obrazovka dýchá:** Stůl, Win okno, Bojová mlha i Bazar mají vlastní živé pozadí, vstupní choreografii, hover odezvu a payoff efekt.

---

## ⚡ Vlna F1 — Nulové mikrolagy, Usazený Theodorik, Přesný HUD & `[S]` Táhni kartu

### F1.1 Zero-Microlag Card Pipeline *(Priorita #1 proti zásekům)*
- **Diagnóza příčiny (`battle_table_3d.gd`, `fx_lib.gd`, `sword_card_animator.gd`):**
  1. Funkce `_rebuild_all_3d_hands()` (`L11378`) je volána ~35× napříč souborem (často 2–4× během jediného vyhodnocení tahu!), přičemž pokaždé ničí (`queue_free()`) a znovu staví všechny 3D karty ruky, jejich materiály a popisky.
  2. Při prvním položení karty, hodu baňky nebo spuštění prstenců/sloupů (`Fx`, `SwordCardAnim`) dochází k první OpenGL (`gl_compatibility`) kompilaci shaderů a k per-event alokaci nových `ShaderMaterial.new()` / `CPUParticles3D.new()`.
- **Radikální řešení:**
  - **Pre-warm při vstupu do zápasu (`_prewarm_battle_shaders_and_fx()`):** Ještě pod závojem loading screenu (`snake_loading_screen.gd`) vykreslit 1 skrytý warm-up průchod přes všechny aktivní karetní, prstencové, sloupové, částicové a mlhové shadery (`fx_ring`, `fx_arcane_pillar`, `theodoric_25d_card`, `character_3d_woodcut_gouache`, `chalice_fire`), aby první tah měl 0 kompilací za běhu.
  - **Sloučení & in-place aktualizace ruky (`_request_rebuild_3d_hands()` + `_refresh_hand_visual_states()`):**
    - Změny stavu hratelnosti, hoveru a výběru karty už **nikdy** neničí 3D meshe v ruce — aktualizují pouze cílové pozice, zdvih, záři okraje a viditelnost stávajících uzlů (`player_card_nodes`).
    - Plný rebuild (`_rebuild_all_3d_hands()`) poběží jen přes **1× per-frame coalesced dirty flag** při skutečné změně počtu/složení karet v ruce (tah, dobrání, odhození).
  - **FX Material & Particle Pool (`scripts/fx_lib.gd`, `scripts/sword_card_animator.gd`):** Předvytvořený pool znovupoužitelných `ShaderMaterial`ů a částicových emitterů bez synchronního `Image.load_from_file()` během tahu.

### F1.2 Usazený Magister Theodorik & Temné Chiaroscuro Nasvícení
- **Diagnóza (QA snímek #1):** `tutorial_ghost_light.light_energy = 1.65` + `opp_key_light.light_energy = 1.16` přepalují lebku i plášť tyrkysovo-bílým světlem a `OppWoodcut3D_theodoric` (`L6880` / `CHAR_PROFILES_25D["theodoric"]`) i `tutorial_ghost_3d` (`L1214`, `L3052`) sedí moc vysoko, takže lem pláště levituje nad hranou stolu.
- **Radikální řešení:**
  - Snížit vertikální posun (`y_off`) Theodorika u stolu i v tutoriálu tak, aby hrudník a ruce přirozeně spočívaly **za obrubou dubového stolu** a spodní lem pláště mizel pod deskou (vizuální dojem sedící postavy opřené o židli).
  - Přidat tmavý kontaktní stín mezi trupem a hranou židle/stolu.
  - Stáhnout světelnou intenzitu: `tutorial_ghost_light.light_energy` z `1.65` na `0.78–0.85`, `opp_key_light` u Theodorika na `0.62`, ztlumit světlost albedo/specular parametrů v `character_rig_3d.gd` / `character_3d_woodcut_gouache.gdshader`, aby vynikl kontrast temné kápě a teplé lucerny v šeru krčmy.

### F1.3 Přesné zarovnání rámečku `LAST PLAY` v Scoreboardu
- **Diagnóza (QA snímek #2):** `combo_hud_grp` (`L7967–7971`, `position = Vector2(162, 54)`, `size = Vector2(302, 104)`) a `score_calc_bg_anim_rect` (`L7613`, `position = Vector2(164, 56)`, `size = Vector2(298, 100)`) přesahují dolů až za vnitřní břidlicový výřez textury `ui_score_board_3d.png`, takže zlaté rohové závorky i spodní rysky `combo_dial_ctrl` (`L8025–8030`) visí pod dolním rámem panelu.
- **Radikální řešení:**
  - Přesně zaměřit vnitřní výřez `ui_score_board_3d.png` a posunout `combo_hud_grp`, `score_calc_bg_anim_rect` i vnitřní texty (`LAST PLAY`, rovnici `0 × 1 = +0`, historii `Turns:`) o `4–8 px` výš a zúžit výšku na přesný obdélník výřezu, aby všechny 4 zlaté rohy a stupnice seděly **100% uvnitř** tmavé tabule.

### F1.4 Třetí spodní tlačítko `DRAW CARD [S]` + klávesa `S`
- **Cíl:** Hráč musí mít jedním klikem i jednou klávesou po ruce okamžité líznutí karty vedle hraní karty a rozhlédnutí po stole.
- **Implementace (`scripts/battle_table_3d.gd` L9484–9525 & `_unhandled_input`):**
  - Rozšířit `quick_action_bar` (symetricky na střed spodní hrany) na **3 vyvážená tlačítka**:
    1. `PLAY CARD [W]` / `HRÁT KARTU [W]`
    2. **`DRAW CARD [S]` / `LÍZNOUT [S]`** *(nové střední tlačítko se stylizovanou ikonou/ohraničením; automaticky jemně pulzuje, když hráč nemá hratelnou kartu v ruce)*
    3. `VIEW TABLE [SPACE]` / `POHLED STŮL [SPACE]`
  - Napojit `KEY_S` v `_unhandled_input` přímo na `_player_draw_from_3d_deck()` se všemi bezpečnostními guardy (`is_player_turn`, `not busy_animating`, zavřené modály/mlha, `turn_stage != ITEM_REVIEW`, správné kroky tutoriálu).

---

## 🏆 Vlna F2 — Radikální Overhaul: Zoom na Kalich + Fullscreen Výhra & Živá Bojová Mlha

### F2.1 Filmový Zoom-In na Zlatý Kalich při Výhře na Body
- **Diagnóza (QA snímek #4):** Výhra na body dosud spouštěla obecnou popravčí animaci meče (`_play_sword_execution_finisher(true)`) a nechávala vzadu viset banner `VICTORY BY THE BLADE` / `Wager Won` přímo za malým boxem výhry.
- **Radikální řešení (`scripts/battle_table_3d.gd` L17454+):**
  - Rozlišit dva vítězné scénáře:
    - **KO / Sword Oath Výhra:** Epický zásah mečem / poprava soupeře.
    - **Bodová Výhra (`player_score >= target_score` nebo `time_up_win` bez meče):** Nová **2.6s cutscéna `_play_chalice_score_victory_cinematic()`**:
      1. Okamžité ztlumení ostatního HUDu a skrytí konfliktních bannerů (`turn_banner_grp`, `quick_action_bar`).
      2. Ztmavení pozadí krčmy (`dramatic_lighting_dim`), aktivace slavnostního světelného paprsku a **plynulý Zoom-In přímo na Zlatý Kalich** (3D/Hi-Res pódiová replika kalicha plynule vyrůstající z pozice HUD kalicha až do středu obrazovky v měřítku `3.4×`, s živým `CHALICE_FIRE_SHADER` na `progress = 1.0`, `heat_surge = 2.0`).
      3. Ve `1.35s` vyvrcholení: Kalich přeteče vlnou tekutého zlata — odpálí **3 soustředné zlaté shockwave kruhy**, gejzír **80+ zlatých jisker a mincí**, bílý/zlatý záblesk `screen_juice_mat` a orchestrální audio vyvrcholení (`win` + `prop_coins` + `bankai_ignite`).
      4. Z této zlaté záře se bez tvrdého střihu rozvine **Fullscreen Obrazovka Výhry**.

### F2.2 Fullscreen Animovaná Obrazovka Výhry (`PRESET_FULL_RECT`)
- **Diagnóza (QA snímek #4):** Stávající `victory_summary_overlay` je malý 660×390 tmavý obdélník s jednoduchou vektorovou žlutou korunkou a prosvítajícím textem za oknem.
- **Radikální řešení (`scripts/battle_table_3d.gd` L17037–17166):**
  - Přestavět `victory_summary_overlay` na **plnoobrazovkovou (`PRESET_FULL_RECT`) slavnostní scénu**:
    - **Živé animované plátno na pozadí (100 % obrazovky):** Tmavorudé/zlaté krčmové šero, **16 otáčejících se zlatých katedrálních paprsků (*god-rays*)**, plující stylizované karty v hloubce se zlatým leskem, stoupající **40+ zlatých uhlíků a mincí**, jemná dřevorytová viněta.
    - **Středový Hrdinský Erb / Kalich:** Nahradit jednoduchou polygonovou korunku buď **září­cím Zlatým Kalichem vítězů / rytým královským erbem se svatozáří** a obtočenými zlatými vavříny.
    - **Typografie & Statistiky bez šumu:** Velký kaligrafický titulek `YOU WON!` / `VÍTĚZSTVÍ!` s pulzujícím zlatým leskem, pod ním **3 vizuální štítky kořisti** (Skóre vs Cíl, Přežité HP, Zisk Zlaťáků + Sázka) s postupným „count-up“ přičítáním čísel + zvýrazněný štítek `★ Nejlepší tah`, a dole dominantní zlaté tlačítko `CLAIM SPOILS & CONTINUE ›`.
    - Zároveň v pozadí schovat `turn_banner_grp`, aby za oknem nikdy neprosvítal cizí nápis.

### F2.3 Radikální Rework `BATTLE MIST` (Minimální text, Maximální Animace)
- **Diagnóza (QA snímek #3):** Současné okno má dlouhou větu vysvětlující pravidla (`Correct: +10 pts • Wrong / Timeout: +1 card & Rival +15`), statické tmavé obdélníky tlačítek a nulový pohyb mlhy uvnitř okna.
- **Radikální řešení (`scripts/battle_table_3d.gd` L16565–16720):**
  - **Ultra-čistý minimalismus textu:**
    - Nadpis jen: `BATTLE MIST` / `BOJOVÁ MLHA` + velký odpočet vpravo.
    - Místo celé věty **dvě drobné ikonové pilulky**: `✓ +10` *(zelený štítek)* a `✕ +1🃏  +15` *(rudý štítek)*.
  - **Animace na úrovni hlavní mechaniky:**
    - Pozadí okna poháněné vířícím **shaderem tajemné mlhy** a plujícími azurovými runovými částicemi.
    - **4 tarotové vertikální karty** (místo plochých tlačítek) s velkou barevnou ikonou symbolu a hodností: každá vstupuje s postupným zpožděním (`0.06s` stagger) otočením z mlhy a pružinovým dosahem (`scale_x 0.05 → 1.0`).
    - Při najetí myší karta **levituje vzhůru (`-7px`)**, mírně se zvětší a po hraně jí přejede světelný odlesk.
    - Časomíra pod `4.0 s` přechází do **pulzující rudé** s jemným varovným chvěním karty; po kliknutí správná karta zazáří azurově-zlatou explozi prachu a zbylé mlha rozfoukne!

---

## 📖 Vlna F3 — Příběh v Celé Kampani, Deck v Tutoriálu & Živý Animovaný Bazar

### F3.1 Kompletní Příběhová Kadence Napříč Všemi Érami (`downpour_root.gd`, `lialo_catalog.gd`)
- **Diagnóza příčiny:**
  1. V `scripts/downpour_root.gd:1643` se `ERA_INTRO_COMICS` spouští **pouze** když `st_idx == 0` **A zároveň** nebyl komiks dřív označen v `seen_comics` (staré testování znečistilo profily a `story_comic_version` je stále jen `205`).
  2. Komiksy **`COMIC_ERA1_MICRO`..`COMIC_ERA5_MICRO`**, **`COMIC_FLASHBACK_1`..`COMIC_FLASHBACK_3`** a **`COMIC_FLASHBACK_TWIST`** nejsou v `downpour_root.gd` **vůbec nikde napojeny!** Hráč tedy po prologu v celé kampani nevidí téměř žádný příběh!
- **Radikální řešení:**
  - Zaregistrovat plný rytmus příběhu pro **každou Éru (`1..5`)**:
    - **Před Tutoriálem:** `COMIC_PROLOGUE_INTRO`.
    - **Vstup do Stage 0 (1. bitva éry):** `COMIC_ERA1..5_INTRO`.
    - **Vstup do Stage 1 (2. bitva éry):** Krátká 2panelová scénka `COMIC_ERA1..5_MICRO` — stupňuje atmosféru éry!
    - **Vstup do Stage 2 (před Bossem):** Záblesk minulosti / zvrat — `COMIC_FLASHBACK_1` (Éra 2), `COMIC_FLASHBACK_2` (Éra 3), `COMIC_FLASHBACK_3` (Éra 4), `COMIC_FLASHBACK_TWIST` (Éra 5 před Al Caponem).
    - **Po porážce Bosse:** `COMIC_ERA1..4_WIN` → `StoryInterludeModal` (volba Cesta Úsvitu vs. Cesta Trůnu) → v Éře 5 příslušný Epilog (`COMIC_EPILOGUE_FINALE` / `COMIC_EPILOGUE_THRONE` / `COMIC_EPILOGUE_DEATH`).
  - Zvýšit `story_comic_version` z `205` na **`216`** v `scripts/lialo_catalog.gd` (jednorázová čistá migrace vyresetuje starý `seen_comics` profil hráčům ze starších verzí, aby jim příběh ihned fungoval) + přidat možnost znovu přehrát úvodní příběh éry bez nutnosti lézt do Kroniky.
  - Na 3D mapě kampaně zobrazit jemný **zlatý pečetní odznak příběhu** u budovy/uzlu, pokud hráče na daném uzlu čeká neviděná příběhová scéna.

### F3.2 Interaktivní Deck & Deck Builder Onboarding v Tutoriálu (`battle_table_3d.gd`, `downpour_root.gd`)
- **Diagnóza:** Tutoriál 1 učí vyložit kartu, sedmičku, kombo, eso, Power kartu a IGNIS, ale **nikde neřekne ani slovo o Balíčku (Draw Deck)**, z čeho se skládá ani jak si ho hráč buduje/upravuje (`DeckBuilderPanel` se odkrývá až po 2. bitvě na mapě!).
- **Radikální řešení:**
  - **Nový přirozený krok přímo v Tutoriálu 1:** Theodorik rozsvítí 3D balíček na stole zlatým runovým kruhem, vyzve hráče ke stisknutí **`DRAW CARD [S]`** (nebo kliknutí na balíček), hráč si interaktivně lízne kartu a Theodorik přirozeně vysvětlí: *„Tvůj balíček jsou karty, Mocné karty i vylepšené Edice — po souboji si v něm poskládáš vlastní zbraně.“*
  - **Okamžité představení Deck Builderu po Tutoriálu (`downpour_root.gd`):** Nečekat až na `won_stage_idx == 1` — jakmile hráč dokončí Tutoriál 1 a poprvé vstoupí na mapu / před první ostrou bitvou, tlačítko **DECK / BALÍČEK** jemně zasvítí a nabídne rychlou 3krokovou interaktivní prohlídku, kde hráč hned vidí složení svého balíčku a své startovní Power karty (`SPEC_ORACLE`, `SPEC_HEX`).

### F3.3 Živý Animovaný Bazar / Kovář (`downpour_root.gd`, `battle_table_3d.gd`)
- **Diagnóza:** `shop_modal` (`L6310–6430+`) i mezikolový Peddler působí staticky — nabídky se jen objeví v řadě bez vstupní animace, bez živého pozadí, bez hover pohybu a bez hmatatelné reakce při nákupu, rerollu nebo opravě.
- **Radikální řešení:**
  - **Živé kovářské/krčmové plátno na pozadí:** Animovaný `Control` pod nabídkami se mihotavou teplou svíčkou/výhní, pomalu stoupajícími žhavými uhlíky a zlatým prachem.
  - **Postupné rozdání karet nabídek (Staggered Spring Deal):** Každá karta v obchodě vjíždí se zpožděním `0.055s` ze spodku (`offset +28px`, `scale 0.84 → 1.0`, `TRANS_BACK`) s lehkým cinknutím při rozdání.
  - **Juicy Hover na kartě nabídky:** Plynulé nadzvednutí (`-6px`), mírné zvětšení (`1.035×`), rozsvícený zlatý okraj, diagonální přejíždějící světelný odlesk (*foil sheen*) a zvuk `ui_hover`.
  - **Exploze mincí & Pečeť při Nákupu:** Po kliknutí `Koupit` karta vyskočí, v místě tlačítka vylétne **16–20 zlatých mincí** letících směrem k počítadlu florinů, počítadlo zlaťáků se s „count-down“ animací otřese a karta se uzamkne zlatým razítkem `✓ KOUPENO` (nebo se při upgradu přetaví v jiskrách).
  - **Animovaný Reroll & Oprava Relikvií:** Reroll plynule odsune staré karty doleva (`0.14s`) a rozdá novou sadu zprava; oprava rozbité stolní relikvie odpálí oranžové kovářské jiskry + úder kladiva a celá ikona relikvie se zlatě rozzáří.

---

## 👤 Úkol pro Kámoše — Manuální QA všech 15 Power Karet & jejich animací

Než Vlnu F prohlásíme za finální pro veřejné demo/videa, **každá z 15 Power karet musí projít poctivou lidskou kontrolou** přímo v reálném souboji i v Dev Toolu `[F9]` (tempo 3D objektu, čitelnost efektu, kamera při nájezdu/návratu, hlasitost a synchronizace ElevenLabs SFX/BGM, žádné dvojité efekty ani grafické artefakty):

| # | ID Karty | Název (CZ / EN) | Na co se při testu zaměřit |
|---|---|---|---|
| 1 | `SPEC_VAMPIRE` | Upíří pijavice / Vampire Leech | Návrat staré temné atmosféry, 3D Krvavý kalich (`14k` troj.), sání krve & sync skóre `-15` / `+15` |
| 2 | `SPEC_STORM` | Úder blesku / Thunder Strike | 3D Bouřkové kopí, zásahy blesků pouze pro bouřkovou kartu, dopad na ruce/stůl |
| 3 | `SPEC_MIRROR` | Zrcadlo ozvěn / Twin Mirror | Nové barokní oválné zrcadlo (`SHADER_ANTIQUE_MIRROR`), střepy a odlesky bez levné modré plochy |
| 4 | `SPEC_ALCHEMIST` | Alchymista / Gold Transmuter | Detail alchymistického kelímku, smaragdovo-zlatý vír, transmutace ruky |
| 5 | `SPEC_PHOENIX` | Fénix z popela / Ash Phoenix | Čistý 3D Fénix bez 2D křídel, vzplanutí & finální odlet na konci animace |
| 6 | `SPEC_MIDAS` | Midasův dotek / Midas Touch | Anatomická 3D zlatá rukavice + dočasné pozlacení 3D postavy soupeře |
| 7 | `SPEC_CHRONOS` | Přesýpací hodiny / Chronos Glass | 3D Astroláb & hodiny, zastavení času, návrat kamery bez cuknutí |
| 8 | `SPEC_ORACLE` | Oko věštce / Seer's Eye | Zářící 3D oko v obroučce, odhalení karet/efektů, souhvězdí v pozadí |
| 9 | `SPEC_JESTER` | Krčmový šašek / Tavern Jester | Nová benátská půl-maska s brokátovou čepicí a loutkovým křížem, vír karet |
| 10 | `SPEC_HEX` | Kletba stínu / Shadow Hex | Nový okovaný grimoár s řetězy, zámkem, lebkou a kroutícím se pergamenem |
| 11 | `SPEC_MAGNET` | Runový magnet / Rune Magnet | Kardanový magnetovec s cívkami & elektrickými výboji, stržení karet |
| 12 | `SPEC_SHIELD` | Železná bašta / Iron Bastion | Zakřivené gotické pavézy se 40 nýty + viditelný ochranný štít po seslání |
| 13 | `SPEC_GAMBLER` | Cinknuté kostky / Loaded Dice | 3D kostky + MultiMesh déšť kostek po stole + ponechání zlaté kostky |
| 14 | `SPEC_PLAGUE` | Mrazivá zhouba / Frost Blight | Hitsugaya ledová křídla & krystalové pilíře + námraza soupeře (`frost_ice`) |
| 15 | `SPEC_CROWN` | Královský glejt / Royal Decree | Královská koruna + prapory + pečetní vosk a bodový násobič |

---

## 🧪 Verifikační plán pro každou podvlnu (`F1`, `F2`, `F3`)

1. **Headless Testy (Godot 4.7.2 Console, `NotificationTimeoutSeconds <= 120`):**
   - Všech **7/7** stávajících sad (`verify_battle_redesign`, `verify_era_opponents`, `verify_story_comics`, `verify_cinematic_system`, `verify_power_25d_p2b`, `verify_master_overhaul`, `verify_wave_e5_e6_m5`) musí projít s `exit 0` a `0` ObjectDB/Resource leaky.
   - Nový cílený test pro Vlnu F ověřující: `story_comic_version == 216` a triggery všech `COMIC_*`, existenci tlačítka `DRAW CARD [S]` + funkčnost `KEY_S`, oddělenou bodovou výhru (Kalich) vs. popravu mečem, nulové zdvojené `_rebuild_all_3d_hands()` v rámci jednoho kroku.
2. **RTX 4060 GPU Vizuální QA (bez `--headless`):**
   - Snímky pro **F1:** Theodorik v Tutoriálu 1 (výška za stolem & tlumené světlo), detail `ScoreBoardBg3D` (`LAST PLAY` zarovnaný v rámečku), spodní lišta se 3 tlačítky včetně `DRAW CARD [S]`.
   - Snímky pro **F2:** Vrchol zoom-in animace Zlatého Kalicha, Fullscreen animovaná obrazovka `YOU WON!` (0 průsvitných textů vzadu), nová minimalistická animovaná `BATTLE MIST`.
   - Snímky pro **F3:** První spuštění `COMIC_ERA1_INTRO` i `COMIC_ERA1_MICRO` po Tutoriálu, Tutoriálový krok Balíčku, Živý Bazar s mincemi a odlesky.
