# LIALO — Sdílený To-Do List

Aktivní pracovní plán v repozitáři `d:\downpour-godot`.
- **Dokončené úkoly po ověření mažeme**, aby byl seznam vždy přehledný a čistý.
- Historické plány zůstávají v archivu dokumentace (`docs/WAVE_D_EXTREME_PUSH_PLAN.md`, `docs/WAVE_E_MASTER_FOCUS_PLAN.md`).

---

## 👤 Úkol pro Kámoše — Manuální QA všech 15 Power Karet & animací

> **Zadání:** Ručně si v souboji i přes Dev Tool `[F9]` postupně spusť a ohodnoť **všech 15 Power Karet**. Sleduj: (1) kvalitu a detail 3D objektu z blízka, (2) tempo & kameru bez záseků, (3) návrat kamery do ruky a souhru se skóre, (4) hlasitost a timing ElevenLabs SFX/hudby, (5) jestli neproběhne žádný zbytečný blesk/duplicitní efekt. Ke každé napiš krátký verdikt (`OK` nebo co doladit):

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

---

## 🔥 Aktuální Vlna F (`v0.216+`) — Radikální Polish, Nulové Mikrolagy, Fullscreen Výhra & Příběh
> **Master Blueprint:** [docs/WAVE_F_RADICAL_POLISH_PLAN.md](docs/WAVE_F_RADICAL_POLISH_PLAN.md)

### ⚡ Podvlna F1 — Výkon, Theodorik, Zarovnání HUDu & `DRAW CARD [S]`
- [ ] **F1.1 Nulové mikrolagy při pokládání karet (`battle_table_3d.gd`, `fx_lib.gd`, `sword_card_animator.gd`):** Pre-warm všech shaderů a VFX během loading screenu, material/particle pooling a náhrada redundantních volání `_rebuild_all_3d_hands()` za 1× per-frame dirty-flag + in-place update ruky bez destrukce 3D meshů.
- [ ] **F1.2 Usazený Theodorik & temné krčmové nasvícení (`battle_table_3d.gd`, `character_rig_3d.gd`, `character_3d_woodcut_gouache.gdshader`):** Snížit Theodorika níž za obrubu stolu (aby seděl a nelevitoval nad stolem) a stáhnout přesvícení (`tutorial_ghost_light` + `opp_key_light`) do výrazného šerosvitu lucerny.
- [ ] **F1.3 Zarovnání `LAST PLAY` v Scoreboardu (`battle_table_3d.gd`):** Posunout `combo_hud_grp` + `score_calc_bg_anim_rect` i zlaté rohové závorky `combo_dial_ctrl` výše a přesně dovnitř břidlicového výřezu `ScoreBoardBg3D`, aby spodní rohy nepřečnívaly pod panel.
- [ ] **F1.4 Třetí spodní tlačítko `DRAW CARD [S]` + klávesa `S` (`battle_table_3d.gd`):** Rozšířit `quick_action_bar` na 3 vyvážená tlačítka (`PLAY CARD [W]` | `DRAW CARD [S]` | `VIEW TABLE [SPACE]`) a napojit `KEY_S` na `_player_draw_from_3d_deck()` s vizuální výzvou, když hráč nemá co hrát.

### 🏆 Podvlna F2 — Fullscreen Výhra s Zoomem na Kalich & Radikální `BATTLE MIST`
- [ ] **F2.1 Zoom-In na Zlatý Kalich při Výhře na Body (`battle_table_3d.gd`):** Oddělit bodovou výhru od popravčí sekvence mečem a vytvořit filmový **2.6s Zoom-In na Zlatý Kalich** (ohňový shader na `100%`, exploze tekutého zlata, tlakové prstence a jiskry), ze kterého plynule vzejde fullscreen vítězství bez prosvítajících bannerů vzadu.
- [ ] **F2.2 Fullscreen Animovaná Obrazovka Výhry (`battle_table_3d.gd`):** Přestavět `victory_summary_overlay` na `PRESET_FULL_RECT` s živým animovaným pozadím (zlaté paprsky, plující karty, uhlíky), rytým kovaným erbem/kalichem místo ploché žluté korunky, postupným count-upem kořisti a dominantním tlačítkem pokračování.
- [ ] **F2.3 Radikální Rework `BATTLE MIST` (`battle_table_3d.gd`):** Stáhnout texty na ikonové štítky (`✓ +10` / `✕ +1🃏 +15`), přidat živý shader vířící mlhy na pozadí, staggered flip 4 tarotových karet z mlhy, hover levitaci se zlatým odleskem, rudý urgency pulse pod `4s` a efektní rozprsk mlhy po volbě.

### 📖 Podvlna F3 — Příběh v Celé Kampani, Deck v Tutoriálu & Živý Animovaný Bazar
- [ ] **F3.1 Příběhové komiksy napříč celou kampaní (`downpour_root.gd`, `lialo_catalog.gd`):** Napojit všechny existující scény (`COMIC_ERA1..5_INTRO` v Stage 0, `COMIC_ERA1..5_MICRO` v Stage 1, `COMIC_FLASHBACK_1..3` & `COMIC_FLASHBACK_TWIST` před Bossy, `COMIC_ERA1..4_WIN` + 3 Epilogy), zvednout migraci `story_comic_version = 216` a přidat pečetní story odznak na uzly mapy.
- [ ] **F3.2 Interaktivní Deck & Deck Builder v Tutoriálu (`battle_table_3d.gd`, `downpour_root.gd`):** Přidat přímý interaktivní krok Balíčku (`[S]` / 3D balíček) do Tutoriálu 1 + odemknout krátkou prohlídku Deck Builderu hned po Tutoriálu (místo čekání až po 2. bitvě).
- [ ] **F3.3 Živý Animovaný Bazar / Kovář (`downpour_root.gd`, `battle_table_3d.gd`):** Živé mihotavé svíčkové/výhňové pozadí, staggered pružinové rozdání karet nabídek, hover zdvih se světelným odleskem, exploze letících zlaťáků & razítko při nákupu, sweep animace Rerollu a kovářské jiskry při opravě relikvií.

---

## 📱 Sociální sítě (TikTok & Instagram — Human-Edited Pipeline)
> **Master Strategie:** [docs/SOCIAL_MEDIA_CONTENT_PLAN.md](docs/SOCIAL_MEDIA_CONTENT_PLAN.md) | **Audio Prompty:** [docs/SFX_GENERATION_LIST.md](docs/SFX_GENERATION_LIST.md)

- [ ] **1. Odsouhlasení stylu Pilotní dávky #1:** Potvrdit jazyk videí (`EN` vs. `CZ + EN` verze), typ komentáře/titulků (SFX + rytmické titulky vs. hlas) a přesné koncové CTA (`Steam Wishlist` / `Discord` / název hry).
- [ ] **2. Lokální Capture + FFmpeg Human-Edited Pipeline:** Vytvořit automatickou RTX 4060 `9:16` / `4:5` záznamovou cestu ze hry (bez HUD šumu) + šablonový Python/FFmpeg střihací nástroj (bezešvé zoomy, J-cuty, screen shake na beat, dynamické titulky a lidská nepravidelnost střihu).
- [ ] **3. Pilotní dávka #1 (5× `9:16` Video + 2× `4:5` Karusel):** Vygenerovat finální `.mp4` a karuselové PNG balíky připravené pro ruční publikaci na TikTok a Instagram.
