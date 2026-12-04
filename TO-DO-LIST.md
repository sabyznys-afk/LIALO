# LIALO — Sdílený To-Do List

Aktivní pracovní plán v repozitáři `d:\downpour-godot`.
- **Dokončené úkoly po ověření mažeme**, aby byl seznam vždy přehledný a čistý.
- Historické plány zůstávají v archivu dokumentace (`docs/WAVE_D_EXTREME_PUSH_PLAN.md`, `docs/WAVE_E_MASTER_FOCUS_PLAN.md`).

---

## 👤 Úkol pro Kámoše — Manuální QA všech 20 Power Karet & animací

> **Zadání:** Ručně si v souboji i přes Dev Tool `[F9]` postupně spusť a ohodnoť **všech 20 Power Karet** (15 základních + 5 Mýtických Érových). Sleduj: (1) kvalitu a detail 3D objektu z blízka, (2) tempo & kameru bez záseků, (3) návrat kamery do ruky a souhru se skóre, (4) hlasitost a timing ElevenLabs SFX/hudby, (5) jestli neproběhne žádný zbytečný blesk/duplicitní efekt. Ke každé napiš krátký verdikt (`OK` nebo co doladit):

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

## 🧪 Alpha v0.2.0 — Vizuální sjednocení & Tester Build (`build/windows/LIALO_Alpha_v0.2_Win64.zip`)

> **Dokumentace pro testery:** [docs/alpha/README_TESTERS_CZ_EN.txt](docs/alpha/README_TESTERS_CZ_EN.txt) | [docs/alpha/ALPHA_TESTER_CHECKLIST.md](docs/alpha/ALPHA_TESTER_CHECKLIST.md)

- [x] **Design System (`LialoTheme`) & sjednocené UI:** Dřevořezová paleta ořech/pergamen/mosaz napříč Deck Builderem (full-rect), Codexem, Inspektorem, Combat Logem, Interlude a MP Lobby; `LialoIcons` namísto raw Unicode emoji a čisté lokalizované názvy karet.
- [x] **4-vrstvé 2.5D dřevořezové loutky (21/21):** Všech 20 bossů/soupeřů + Rádce Theodorik v `assets/characters/25d_multi/` (vč. `antika_hypatia`, `rim_flavius`, `stredovek_enrico`, `objavy_norrington`, `prohibicia_warden`).
- [x] **Vrstvené komiksy (27/27) & sjednocené mapy:** Doplněno 5 městských komiksů (`COMIC_CITY_ALEXANDRIA`, `LONDINIUM`, `VENICE`, `HMS_PEARL`, `ALCATRAZ`), remasterovány `region_rim.png` + `region_stredovek.png` do teplého sépiového pergamenu a přidán `woodcut_storm_cloud.png`.
- [x] **Odstranění neónu ze shaderů:** `card_class_halo.gdshader`, `card_fx.gdshader`, `tavern_wall_shift.gdshader` i `character_25d_lit_puppet.gdshader` převedeny na temně alchymistické fólie a kamenné runové stěny.
- [x] **Alpha Tester UX & Bezpečnost:** Výchozí jazyk `cs` + 1-klik EN přepínač, zamknuté dev nástroje mimo debug/`--dev`, `.bak` záloha profilu + obnova poškozených savů, uvítací dialog Alpha v0.2.0 a `[F12]` `AlphaDiagnostics` (screenshot + log + schránka).
- [ ] **Volitelné post-quota vylepšení AI grafikou (`image-generator`):** Hotovo: `objavy_norrington`, `prohibicia_warden` (4vrstvé 2.5D loutky) a úvodní panely `p1` pro `COMIC_CITY_ALEXANDRIA`, `COMIC_CITY_LONDINIUM`, `COMIC_CITY_VENICE`. Zbývá po obnovení AI kvóty (HTTP 429): úvodní panely `p1` pro `COMIC_CITY_HMS_PEARL`, `COMIC_CITY_ALCATRAZ`.

---

## 📱 Sociální sítě (TikTok & Instagram — Human-Edited Pipeline)
> **Master Strategie:** [docs/SOCIAL_MEDIA_CONTENT_PLAN.md](docs/SOCIAL_MEDIA_CONTENT_PLAN.md) | **Audio Prompty:** [docs/SFX_GENERATION_LIST.md](docs/SFX_GENERATION_LIST.md)

- [ ] **1. Odsouhlasení stylu Pilotní dávky #1:** Potvrdit jazyk videí (`EN` vs. `CZ + EN` verze), typ komentáře/titulků (SFX + rytmické titulky vs. hlas) a přesné koncové CTA (`Steam Wishlist` / `Discord` / název hry).
- [x] **2. Lokální Capture + FFmpeg Human-Edited Pipeline (`tools/capture_social_clips.gd`, `tools/build_social_videos.py`):** Vytvořena automatická záznamová cesta (`9:16` i `16:9`) + dávkový Python/FFmpeg export do MP4 (`libx264`) a GIF.
- [ ] **3. Pilotní dávka #1 (5× `9:16` Video + 2× `4:5` Karusel):** Vygenerovat finální `.mp4` a karuselové PNG balíky připravené pro ruční publikaci na TikTok a Instagram.

---

## 🛠️ Wave H — Dřevořezové karty, sjednocené mapy, bezlagové intro/loading & Out-Zoom Power Karet

> **Plán & Dokumentace:** [docs/WAVE_H_MAJESTIC_CRAFT_PLAN.md](docs/WAVE_H_MAJESTIC_CRAFT_PLAN.md)

- [x] **H1 — Remaster karet & class identita:** Větší čísla a znaky na všech 32 kartách (`540×810`), ručně rytý filigrán, Mage aura + `CardClassHalo`, Knight kovaný damaškový kov + 3D nýty, Thief stínový dým + záblesky.
- [x] **H2 — Jednotný styl map & živá města:** `regional_map_woodcut.gdshader` napříč 2.5D mapami i 3D pirátským oceánem, remaster `region_stredovek.png`, animovaná ručně kreslená města, kompas, vlajky, kouř a maják v Port Royal.
- [x] **H3 — Komiksy:** Zpřesněná Sobel dřevořezová kontura, vícevrstvé šrafování a dvojité rámečky panelů i bublin (`comic_woodcut_post.gdshader`, `comic_cutscene_player.gd`).
- [x] **H4 — Čistý loading screen (Ouroboros + rotující Oko):** Single-pass shader (`ouroboros_eye_loading.gdshader`), odstraněny padající karty a alokace z `_process`.
- [x] **H5 — Bezlagové Fujira Studios intro:** Sluneční paprsky a astroláb přesunuty do GPU shaderu (`fujira_sky_sun.gdshader`), odlehčený 3D viewport a pohlcený shader warmup.
- [x] **H6 — Debug & Out-Zoom všech 15 Power Karet:** Širokoúhlá kamera (`FOV 52°–64°`) bez ořezu, opravy výšky nad stolem a viditelnosti všech 15 `SPEC_*` efektů.
