# LIALO — Aktivní To-Do List (`v0.3.0 Closed Beta Roadmap`)

Aktivní pracovní plán v repozitáři `d:\downpour-godot`.  
> **Kompletní 7denní produkční plán:** [docs/MASTER_PLAN_V030_CLOSED_BETA.md](docs/MASTER_PLAN_V030_CLOSED_BETA.md)  
> **Archiv dokončených historických plánů (Wave D–H, V0.198–V0.200):** [docs/archive/](docs/archive/)

---

## 🚀 Týdenní plán `v0.3.0 Closed Beta` (podle recenzí 3 kritiků + 10 jazyků)

- [x] **GitHub Repository Refresh (Příprava):** Smazání zastaralých médií (`alpha_showcase/`, `LIALO_Alpha_Review_Pack.pdf`), archivace 11 historických dokumentů do `docs/archive/`, přidání čistých screenshotů do `docs/media/` a kompletní přepis `README.md`.
- [ ] **Den 1 — Značka & Save Migrace:** Sjednocení `Fujara` → `Fujira Studios` (`project.godot`), `SaveStore.migrate_legacy_user_dir()`, `--dev` gating pro DEV tlačítka, oprava `Rádce Theodorit → Theodorik`, úklid `tools/`.
- [ ] **Den 2 — Ekonomika & 20 Unikátních Bossů:** Single-Source-of-Truth čísla (`lialo_catalog.gd` → `scoring_engine.gd` + karty + Press Kit), oprava `SPEC_MIDAS`, `TRELIC_GOLD_SCALES`, `REL_ERA_LEDGER` a `CARD_CLASSES`, 5 nových boss modifikátorů + **250-run balance simulátor (`sim_balance_telemetry.gd`)**.
- [ ] **Den 3 — Bitevní HUD, Onboarding & Ovládání:** 2-vrstvý HUD + mutex overlayů, čitelné siluety tříd karet, progresivní odhalování v 1. éře, mini-průvodce „Jak hrát Prší“, First-Launch Quick Setup, `InputMap` remapping UI + **Bez limitu tahu (`0 s`)**.
- [ ] **Den 4 — `LialoI18n` & Font Fallbacks:** Centrální JSON i18n engine, 10-jazykový přepínač, SIL OFL serif font fallbacky pro azbuku & CJK a extrakce ~1 580+ stringů (`cs` + `en` 100 %).
- [ ] **Den 5 — 8 dalších světových jazyků & Komiksy:** Překlady `zh_CN`, `es`, `de`, `fr`, `pt_BR`, `ru`, `ja`, `ko` (bez ukrajinštiny), overflow QA (`de`/`ru`/CJK) a vycentrování 1. panelu komiksů.
- [ ] **Den 6 — LAN/VPN Multiplayer, 3D Mapy & Audio:** Poctivé označení **LAN / Soukromý stůl (s přáteli) + Trénink proti botům** bez `QUICK PLAY`/`Offline`, zabydlená 4P MP aréna, doladění Pirátského moře & 3D Světové mapy + 3 MP3 review vzorky.
- [ ] **Den 7 — GPU FPS Benchmark, Press Kit v2 & Release `v0.3.0-beta`:** Reálný OpenGL 3.3 GPU benchmark (`1920×1080` Avg + 1%/5% Low FPS), opravený Press Kit (`parse_seals()`, sim data, audio), 18+ testů PASS, bezztrátový `LIALO.exe` (`~478 MB`) + tag `v0.3.0-beta`.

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
- Hotovo: `objavy_norrington`, `prohibicia_warden` (4vrstvé 2.5D loutky) a úvodní panely `p1` pro `COMIC_CITY_ALEXANDRIA`, `COMIC_CITY_LONDINIUM`, `COMIC_CITY_VENICE`.
- [ ] Zbývá po kvótě: úvodní panely `p1` pro `COMIC_CITY_HMS_PEARL` a `COMIC_CITY_ALCATRAZ`.

---

## 📱 Sociální sítě (TikTok & Instagram — Human-Edited Pipeline)
> **Master Strategie:** [docs/SOCIAL_MEDIA_CONTENT_PLAN.md](docs/SOCIAL_MEDIA_CONTENT_PLAN.md) | **Audio Prompty:** [docs/SFX_GENERATION_LIST.md](docs/SFX_GENERATION_LIST.md)

- [ ] **1. Odsouhlasení stylu Pilotní dávky #1:** Potvrdit jazyk videí (`EN` vs. `CZ + EN` verze), typ komentáře/titulků (SFX + rytmické titulky vs. hlas) a přesné koncové CTA (`Steam Wishlist` / `Discord` / název hry).
- [x] **2. Lokální Capture + FFmpeg Human-Edited Pipeline (`tools/capture_social_clips.gd`, `tools/build_social_videos.py`):** Vytvořena automatická záznamová cesta (`9:16` i `16:9`) + dávkový Python/FFmpeg export do MP4 (`libx264`) a GIF.
- [ ] **3. Pilotní dávka #1 (5× `9:16` Video + 2× `4:5` Karusel):** Vygenerovat finální `.mp4` a karuselové PNG balíky připravené pro ruční publikaci na TikTok a Instagram.
