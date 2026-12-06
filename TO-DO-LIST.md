# LIALO — Aktivní To-Do List (`v0.4.2 Interní Build → v0.4.3 Player Experience Roadmap`)

Aktivní pracovní plán v repozitáři `c:\kody-testing\lialo` (sloučený `main` commit `73d162f`, tag `v0.4.2`).  
> **Kompletní 7denní produkční plán (`v0.3.0`):** [docs/MASTER_PLAN_V030_CLOSED_BETA.md](docs/MASTER_PLAN_V030_CLOSED_BETA.md)  
> **Archiv dokončených historických plánů (Wave D–H, V0.198–V0.200):** [docs/archive/](docs/archive/)

---

## 🎯 Fáze 1 — Dokončení `v0.4.2` (Interní build pro nás)

> **Co už je hotové a sloučené v `main` (`73d162f`, tag `v0.4.2`):**  
> - **v0.4.0 Chronicles:** 25 lore fragmentů, 5 frakcí, 20 profilů postav, 10 vedlejších kontraktů (včetně Act VI bosse), 10 tavern eventů, MP módy (2v2, King of the Table, Co-op Raid), 28 achievementů, 10 jazyků.  
> - **v0.4.1 Integrity:** opravy alternativních cílů, daní a úplatků, perky za reputaci frakcí, toasty, post-match rozpis, volba konce Act VI, odlišné chování bossů, 3 fáze Raid bosse, optimalizace FPS.  
> - **v0.4.2 World Identity (kamarádova část):** 6 nových pravidel soubojů, unikátní identita všech 20 zastávek, další kontrakty/eventy + auto-trigger po výhře, paměť NPC (patron sleva 25 % / zášť rivalů), 8 bespoke 4vrstvých 2.5D portrétů, osvětlení a rekvizity podle ér, oprava překrývání MP jmenovek, `LIALO://` invite linky, `ResourceStreamer` a rychlejší loading / nižší RAM.  
> - **Naše sloučené Vlny 1–3 (`ee40882`):** MP Triple/Mega Draft (`MpDraftEngine`), 4 pasivky postav, Ranked žebříček & sdílené Floriny, `MpSteamBridge`, Map Synergy Pill a vyhledávání/filtry v Codexu.

### Co zbývá dodělat jako `v0.4.2` (před začátkem `v0.4.3`):
- [ ] **Sjednocený Windows export (`v0.4.2\LIALO.exe`):** Exportovat aktuální sloučený `main` (`73d162f`+, obsahuje jak *World Identity*, tak *MP Draft, pasivky a Ranked*) jako interní build pro nás a testery.
- [ ] **Skutečný lidský playthrough Era 1 → Act VI:** Projít kampaň od 1. éry až po VI. akt lidským hráčem (dosavadní `v0.4.2` route v `tools/run_v042_playtest_route_gpu.gd` byl jen automatizovaný skript) a sepsat reálné poznatky a bugy (P0–P3).
- [ ] **Reálný funkční Steam multiplayer:** Napojit skutečný GodotSteam GDExtension + Steam AppID pro ostré online 1v1 / lobby přes Steam (zatím je v kódu jen capability check + `MpSteamBridge` + `LIALO://` invite linky; reálně běží LAN/VPN/ENet + boti).

---

## 🛠️ Fáze 2 — `v0.4.3`: Player Experience, Interactive Onboarding & Gameplay Polish

> *Spustit až po dokončení Fáze 1 (`v0.4.2`). Cílem není přidávat další velké herní systémy, ale udělat hru srozumitelnou, klidnější, konzistentně animovanou a příjemnou pro úplně nového hráče na základě reálného playthrough feedbacku.*

### M0 — Baseline
- [ ] Vytvořit vývojovou větev pro `v0.4.3`, zachovat `v0.4.2` release a naměřený výkon (`ResourceStreamer`, FPS z `v0.4.1/v0.4.2`), projít všechny hlavní obrazovky.

### M1 — Interaktivní Tutorial & Onboarding *(Priorita #1)*
- *Stav v `v0.4.2`:* V `scripts/battle_table_3d.gd` existuje **1 skriptovaný tutoriálový zápas** (Era 1 s duchem, šipkou `tutorial_arrow_overlay`, majákem a calloutem), základní mikro-tutoriály (`_check_campaign_micro_tutorial`), tlačítko *Replay Tutorial* v `scripts/lobby_options_3d.gd` a jednoduchý průvodce Špirko v `scripts/ui/deck_builder_panel.gd`.
- [ ] **4 samostatné progresivní interaktivní tutoriálové bitvy:**
  1. *Tutorial 1: The First Hand* (základy rozhraní, ruka, tahy, barva/hodnota, lízání, cíl duelu — s highlightingem a čekáním na reálnou akci hráče).
  2. *Tutorial 2: Power Cards & Special Actions* (speciální karty, power karty, změna barvy, útok/obrana, skip, interaktivní volba mezi kartami s vysvětlením následku).
  3. *Tutorial 3: Combos, Slams & Scoring* (Combo-Slam, více-karetní interakce, skórování, damage, tempo, sekvencování).
  4. *Tutorial 4: Build Your First Deck* (kategorie karet, složení, synergie, relikvie, postavení prvního decku a okamžitý cvičný zápas).
- [ ] **Znovupoužitelný Interactive Tutorial Framework:** zvýraznění UI prvků, šipky, validace správné vs. chybné akce (retry bez trestu), volitelné nápovědy, ukládání postupu po lekcích, výběr konkrétní lekce, odměny za dokončení, pause/resume a skip.
- [ ] **Kontextové učení v kampani & MP:** krátké vysvětlení až ve chvíli prvního setkání (první relikvie, speciální pravidlo kampaně, reputace frakce, vedlejší kontrakt, MP mechaniky).

### M2 — Redesign Deck Builderu *(Priorita #2)*
- *Stav v `v0.4.2`:* `scripts/ui/deck_builder_panel.gd` funguje jako 5krokový wizard (Base karty → Power karty → Grand Seal → Relikvie/kosmetika → Uložení) s mini vysvětlivkami a základními hover animacemi; na mapě je náš *Map Synergy Pill*.
- [ ] **Přehledná hierarchie rozhraní:** jasně oddělené sekce **Dostupné karty** (kolekce, kategorie, hledání, filtry, jasné popisy bez žargonu), **Aktuální deck** (vybrané karty, počty, validita, chybějící požadavky) a **Strategie decku** (synergie, specializace, interakce s relikviemi — bez vymyšleného numerického power skóre).
- [ ] **Lepší informace o kartách & vedení nováčka:** doporučené začátečnické presety / šablony, porovnání karet, okamžitá validace a tlačítko **Vyzkoušet deck v cvičném zápase**.
- [ ] **Zpětná kompatibilita:** 100% zachovat stávající uložené decky a kompetitivní balanc.

### M3 — Tempo hry & Hustota informací *(Priorita #3)*
- *Stav v `v0.4.2`:* V `scripts/lobby_options_3d.gd` už je volba *Turn Timer: No Limit (Relaxed)* a od `v0.3.0` dvouvrstvý Battle HUD.
- [ ] **Pacing & ovládání tempa:** přidat nastavení rychlosti animací (`animation_speed`), oddělit klidnější začátečnické tempo od svižného tempa pro zkušené hráče, hold-to-continue / volitelný auto-advance v tutoriálech, srozumitelnější vizuální vysvětlení tahů soupeře.
- [ ] **Odlehčení informační hustoty:** audit a vyčištění vizuální hierarchie/rozestupů/tooltipů na hlavních obrazovkách (Battle HUD, Deck Builder, mapy kampaně, Codex, profily postav, výběr misí, post-match souhrn, MP rozhraní) bez odstranění strategicky důležitých dat.

### M4 — Konzistentní animace napříč celou hrou *(Priorita #4)*
- *Stav v `v0.4.2`:* Animace jsou jen místy a rozházeně (lokální tweeny v `deck_builder_panel.gd`, razítka/přesýpací hodiny v `lobby_options_3d.gd`, `lobby_card_choreographer.gd`, `sword_card_animator.gd`).
- [ ] **Inventura pokrytí animacemi:** projít všech 6 oblastí (Main Lobby, Kampaň, Bitva, Deck Builder, Codex, Multiplayer).
- [ ] **Centrální znovupoužitelný animační helper:** jednotný easing, délky, přechody panelů a feedback tlačítek/karet bez blokování vstupu a bez regresí FPS.
- [ ] **Přístupnost:** přidat přepínač **Reduced Motion**.

### M5 — Audit audia & kvality soundtracku *(Priorita #5)*
- *Stav v `v0.4.2`:* Funkční 5-bus architektura `GameAudio` (`Master, Music, SFX, Ambience, UI`) a v `assets/audio/` je 12 BGM skladeb + `amb_tavern.wav`.
- [ ] **Kompletní inventura a poslechový audit (`SOUNDTRACK_AUDIT.md`):** tabulka všech skladeb a klasifikace `KEEP` / `REWORK` / `REPLACE` / `REMOVE` (zachovat kvalitní ElevenLabs tracky, odstranit či nahradit slabé z Antigravity).
- [ ] **Hudební směr & kvalita:** definovat identitu pro všechny éry a chybějící situace (Act VI, MP, Victory, Standard/Boss battle), zkontrolovat loop pointy, hlasitostní konzistenci a clipping.

### M6 — Art Direction & Úklid nejhorších AI artefaktů *(Priorita #6)*
- *Stav v `v0.4.2`:* Existuje jen `docs/ART_DIRECTION_V042.md` (zaměřený hlavně na 8 nových bossů z `v0.4.2`) a 29 4vrstvých 2.5D postav.
- [ ] **Celkový Art Audit & Master Guide (`ART_DIRECTION_MASTER.md`):** projít portréty, 2.5D rigy, rekvizity, pozadí, komiksy i UI a sjednotit palety, tloušťku linek, stínování, proporce a materiály.
- [ ] **Oprava jen nejhorších assetů:** seřadit podle dopadu na hráče a opravit nejviditelnější AI nekonzistence (plný grafický overhaul ponechat na samostatný budoucí milník).

### M7 — Bug Registr, New-Player Test, Reporty & Release
- [ ] **Bug Register (P0–P3):** sepsat a okamžitě vyřešit všechny P0/P1 chyby při zachování `v0.4.2` výkonu.
- [ ] **Real New-Player Testing (`NEW_PLAYER_TESTING_GUIDE.md`):** otestovat hru na čistě novém profilu očima nováčka + připravit testovací list pro reálné lidské testery.
- [ ] **Finální dokumentace & Windows Release:** sepsat `LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md`, spustit kompletní regresní testy a exportovat `v0.4.3` Windows build.

---

## 🚀 Archivní plán `v0.3.0 Closed Beta` (hotovo)

- [x] **GitHub Repository Refresh (Příprava):** Smazání zastaralých médií (`alpha_showcase/`, `LIALO_Alpha_Review_Pack.pdf`), archivace 11 historických dokumentů do `docs/archive/`, přidání čistých screenshotů do `docs/media/` a kompletní přepis `README.md`.
- [x] **Den 1 — Značka & Save Migrace:** Sjednocení `Fujara` → `Fujira Studios` (`project.godot`), `SaveStore.migrate_legacy_user_dir()`, `--dev` gating pro DEV tlačítka, oprava `Rádce Theodorit → Theodorik`, úklid `tools/`.
- [x] **Den 2 — Ekonomika & 20 Unikátních Bossů:** Single-Source-of-Truth čísla (`lialo_catalog.gd` → `scoring_engine.gd` + karty + Press Kit), oprava `SPEC_MIDAS`, `TRELIC_GOLD_SCALES`, `REL_ERA_LEDGER` a `CARD_CLASSES`, 5 nových boss modifikátorů + **250-run balance simulátor (`sim_balance_telemetry.gd`)**.
- [x] **Den 3 — Bitevní HUD, Onboarding & Ovládání:** 2-vrstvý HUD + mutex overlayů, čitelné siluety tříd karet, progresivní odhalování v 1. éře, mini-průvodce „Jak hrát Prší“, First-Launch Quick Setup, `InputMap` remapping UI + **Bez limitu tahu (`0 s`)**.
- [x] **Den 4 — `LialoI18n` & Font Fallbacks:** Centrální JSON i18n engine, 10-jazykový přepínač, SIL OFL serif font fallbacky pro azbuku & CJK a extrakce ~1 580+ stringů (`cs` + `en` 100 %).
- [x] **Den 5 — 8 dalších světových jazyků & Komiksy:** Překlady `zh_CN`, `es`, `de`, `fr`, `pt_BR`, `ru`, `ja`, `ko` (bez ukrajinštiny), overflow QA (`de`/`ru`/CJK) a vycentrování 1. panelu komiksů.
- [x] **Den 6 — LAN/VPN Multiplayer, 3D Mapy & Audio:** Poctivé označení **LAN / Soukromý stůl (s přáteli) + Trénink proti botům** bez `QUICK PLAY`/`Offline`, zabydlená 4P MP aréna, doladění Pirátského moře & 3D Světové mapy + 3 MP3 review vzorky.
- [x] **Den 7 — GPU FPS Benchmark, Press Kit v2 & Release `v0.3.0-beta`:** Reálný OpenGL 3.3 GPU benchmark (`1920×1080` Avg + 1%/5% Low FPS), opravený Press Kit (`parse_seals()`, sim data, audio), 18+ testů PASS, bezztrátový `LIALO.exe` (`~478 MB`) + tag `v0.3.0-beta`.

---

## 👤 Úkol pro Kámoše — Manuální QA všech 20 Power Karet & animací

> **Zadání:** Ručně si v souboji i přes Dev Tool `[F9]` (`--dev`) postupně spusť a ohodnoť **všech 20 Power Karet** (15 základních + 5 Mýtických Érových). Sleduj: (1) kvalitu a detail 3D objektu z blízka, (2) tempo & kameru bez záseků, (3) návrat kamery do ruky a souhru se skóre, (4) hlasitost a timing SFX/hudby, (5) jestli neproběhne žádný zbytečný blesk/duplicitní efekt. Ke každé napiš krátký verdikt (`OK` nebo co doladit):

- [ ] **1. `SPEC_VAMPIRE`** *(Upíří pijavice / Vampire Leech)* — temná krčma, 3D Krvavý kalich, sání bodů `-15 / +15`: `___`
- [ ] **2. `SPEC_STORM`** *(Úder blesku / Thunder Strike)* — 3D Bouřkové kopí, blesky a dopad na soupeře: `___`
- [ ] **3. `SPEC_MIRROR`** *(Zrcadlo ozvěn / Twin Mirror)* — barokní oválné zrcadlo (`SHADER_ANTIQUE_MIRROR`), střepy bez levné plochy: `___`
- [ ] **4. `SPEC_ALCHEMIST`** *(Alchymista / Gold Transmuter)* — alchymistický kelímek, smaragdový vír, transmutace: `___`
- [ ] **5. `SPEC_PHOENIX`** *(Fénix z popela / Ash Phoenix)* — 3D Fénix bez 2D křídel, plameny a závěrečný odlet: `___`
- [ ] **6. `SPEC_MIDAS`** *(Midasův dotek / Midas Touch)* — 3D zlatá rukavice + dočasné pozlacení soupeře: `___`
- [ ] **7. `SPEC_CHRONOS`** *(Přesýpací hodiny / Chronos Glass)* — 3D Astroláb, zastavení času, čistý návrat: `___`
- [ ] **8. `SPEC_ORACLE`** *(Oko věštce / Seer's Eye)* — 3D Věštecké oko, souhvězdí, světelný kužel: `___`
- [ ] **9. `SPEC_JESTER`** *(Krčmový šašek / Tavern Jester)* — rozdělená benátská maska s brokátovou čepicí, karty, chaos: `___`
- [ ] **10. `SPEC_HEX`** *(Kletba stínu / Shadow Hex)* — okovaný grimoár s řetězy, zámkem, lebkou a pergamenem: `___`
- [ ] **11. `SPEC_MAGNET`** *(Runový magnet / Rune Magnet)* — kardanový magnetovec s cívkami & elektrickými výboji: `___`
- [ ] **12. `SPEC_SHIELD`** *(Železná bašta / Iron Bastion)* — zakřivené gotické pavézy se nýty + stojící štít u hráče: `___`
- [ ] **13. `SPEC_GAMBLER`** *(Cinknuté kostky / Loaded Dice)* — 3D kostky + MultiMesh déšť kostek + zlatá kostka na stole: `___`
- [ ] **14. `SPEC_PLAGUE`** *(Mrazivá zhouba / Frost Blight)* — Hitsugaya ledová křídla, krystaly + námraza soupeře: `___`
- [ ] **15. `SPEC_CROWN`** *(Královský glejt / Royal Decree)* — 3D koruna, prapory, pečetní vosk a královský verdikt: `___`
- [ ] **16. `SPEC_ERA_RA`** *(Sluneční oko Ra / Solar Eye of Ra)* — Mýtická éra Antika, solární výboj & vyléčení `+1 HP`: `___`
- [ ] **17. `SPEC_ERA_AQUILA`** *(Zlatý orel legie / Legion's Golden Aquila)* — Mýtická éra Řím, legionářský štít + násobič: `___`
- [ ] **18. `SPEC_ERA_GOLEM`** *(Pražský Golem / Clay Golem of Prague)* — Mýtická éra Středověk, úder a omráčení soupeře: `___`
- [ ] **19. `SPEC_ERA_KRAKEN`** *(Hlubinný Kraken / Abyssal Kraken)* — Mýtická éra Piráti, bouřlivý vír `+4` lízání: `___`
- [ ] **20. `SPEC_ERA_TOMMY`** *(Převrat Syndikátu / Syndicate Overdrive)* — Mýtická éra Prohibice, salva + ohnivá baňka + tah navíc: `___`

---

## 🎨 Zbývající volitelná AI grafika (`image-generator`)
- [x] Hotovo všech 5 městských komiksů (`COMIC_CITY_ALEXANDRIA`, `COMIC_CITY_LONDINIUM`, `COMIC_CITY_VENICE`, `COMIC_CITY_HMS_PEARL`, `COMIC_CITY_ALCATRAZ`) + obě 4vrstvé 2.5D loutky (`objavy_norrington`, `prohibicia_warden`).

---

## 📱 Sociální sítě (TikTok & Instagram — Human-Edited Pipeline)
> **Master Strategie:** [docs/SOCIAL_MEDIA_CONTENT_PLAN.md](docs/SOCIAL_MEDIA_CONTENT_PLAN.md) | **Audio Prompty:** [docs/SFX_GENERATION_LIST.md](docs/SFX_GENERATION_LIST.md)

- [ ] **1. Odsouhlasení stylu Pilotní dávky #1:** Potvrdit jazyk videí (`EN` vs. `CZ + EN` verze), typ komentáře/titulků (SFX + rytmické titulky vs. hlas) a přesné koncové CTA (`Steam Wishlist` / `Discord` / název hry).
- [x] **2. Lokální Capture + FFmpeg Human-Edited Pipeline (`tools/capture_social_clips.gd`, `tools/build_social_videos.py`):** Vytvořena automatická záznamová cesta (`9:16` i `16:9`) + dávkový Python/FFmpeg export do MP4 (`libx264`) a GIF.
- [ ] **3. Pilotní dávka #1 (5× `9:16` Video + 2× `4:5` Karusel):** Vygenerovat finální `.mp4` a karuselové PNG balíky připravené pro ruční publikaci na TikTok a Instagram.
