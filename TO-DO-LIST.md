# LIALO — Aktivní To-Do List (`v0.4.3` Main → `future-update` / `v0.5.0`)

Aktivní pracovní plán v repozitáři `d:\downpour-godot` (hlavní větev `main` = `v0.4.3` Player Experience build; kamarádovy nezačleněné MP/Steam novinky jsou bezpečně uloženy na větvi `future-update`).  
> **Kompletní `v0.4.3` report:** [LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md](LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md)  
> **Testovací návod pro nováčky:** [NEW_PLAYER_TESTING_GUIDE.md](NEW_PLAYER_TESTING_GUIDE.md)  
> **Audio & Art standardy:** [SOUNDTRACK_AUDIT.md](SOUNDTRACK_AUDIT.md) • [ART_DIRECTION_MASTER.md](ART_DIRECTION_MASTER.md)  
> **Archiv dokončených historických plánů:** [docs/archive/](docs/archive/)

---

## ✅ Hotovo v `main` — `v0.4.3` Player Experience, Interactive Onboarding & Polish

- [x] **v0.4.0 Chronicles Expansion:** 25 lore fragmentů, 5 frakcí, 20 profilů postav, 10 vedlejších kontraktů (včetně Act VI bosse), 10 tavern eventů, MP módy (2v2, King of the Table, Co-op Raid), 28 achievementů, 10 jazyků.
- [x] **v0.4.1 Integrity Overhaul:** Opravy alternativních cílů, daní a úplatků, frakční perky, toasty, rozpis skóre, 3 konce Act VI, chování bossů, 3 fáze Raid bosse a optimalizace FPS.
- [x] **v0.4.2 World Identity:** 20 rozlišených zastávek kampaně, 17 pravidel střetnutí, 12 vedlejších kontraktů, 14 tavern eventů, paměť NPC, 8 bespoke 4vrstvých 2.5D portrétů, osvětlení/rekvizity ér a `ResourceStreamer`.
- [x] **v0.4.3 Interaktivní onboarding (`TutorialDirector` + `TutorialAcademyModal`):** 4 samostatné progresivní lekce (`TUT_1_FIRST_HAND`, `TUT_2_POWER_SPECIALS`, `TUT_3_COMBOS_SCORING`, `TUT_4_FIRST_DECK`) + cvičný souboj `PRACTICE_DUEL` s aktivní validací tahů, nápovědou, pauzou a progresivním odhalováním HUD.
- [x] **v0.4.3 Redesign Deck Builderu (`DeckBuilderPanel`):** Přehledné 3-sloupcové rozhraní (Dostupné karty + vyhledávání/filtry, Průvodce vybranou kartou bez žargonu, Aktuální balíček & Strategie bez falešného skóre síly), 3 začátečnické šablony a tlačítko **Vyzkoušet deck v cvičném duelu**.
- [x] **v0.4.3 Animace, Audio & Art čistka:** Jednotný `UiMotion` + přepínač **Reduced Motion**, audit 147 audio souborů + oprava `BUG-006` (obnovení hudby Ér 1–5) + odstranění slabých Nov-24 Suno stop, `ART_DIRECTION_MASTER.md` + vyčištění 7 prioritních vizuálních defektů, 3 087 klíčů v 10 jazycích (`verify_i18n.py` 0 chyb) a export `build/windows/v0.4.3/LIALO.exe`.

---

## 📦 Přesunuto do budoucího updatu — větev `future-update` / `v0.5.0`

Všechny kamarádovy dřívější změny z původního `origin/main` (`5c53667` / `ee40882`) zůstávají čistě uchované na samostatné větvi **`future-update`** pro další vývojovou vlnu, aby byl `main` čistě náš ověřený `v0.4.3` build:

- [ ] **Integrace větve `future-update` (`ee40882` / `5c53667`):** Sloučit a doladit MP Triple/Mega Draft (`MpDraftEngine`, `MpDraftModal`), 4 pasivní schopnosti postav, Ranked žebříček & sdílené Floriny, `MpSteamBridge` + ostré napojení GodotSteam GDExtension / Steam AppID.
- [ ] **Skutečný externí playtest (`NEW_PLAYER_TESTING_GUIDE.md`):** Projít hru s čistým profilem reálnými novými hráči (zapsat nálezy podle 10 otázek v průvodci).
- [ ] **v0.5.0 Plný grafický & hudební overhaul:** Repaint plovoucích fantasy karet v `menu_bg.png`, 4 nové dedikované hudební motivy (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`) a 4K vektorové UI ikony podle [ART_DIRECTION_MASTER.md](ART_DIRECTION_MASTER.md).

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
