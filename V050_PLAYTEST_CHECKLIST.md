# LIALO `v0.5.0` — Společný Playtest Checklist (pro tebe a kamaráda)

**Build ke spuštění:** [`build/windows/v0.5.0/LIALO.exe`](build/windows/v0.5.0/LIALO.exe) (`384,98 MB`, `GL Compatibility` / OpenGL 3.3)  
**Doporučení před startem:** Pokud chceš testovat úplně čistý profil nováčka bez zásahu do hlavního sejvu, spusť v PowerShellu:
```powershell
$env:LIALO_TEST_PROFILE_DIR = "$env:TEMP\lialo_playtest_v050"
.\build\windows\v0.5.0\LIALO.exe
```

---

## 1. Lobby & Vizuální identita (`title_lialo.png`, UI, Hudba)
- [ ] **Titulní logo `LIALO`:** Ověř, že horní stuhy jsou heraldická vínová (vlevo) + lesní zelená (vpravo) a spodní stuhy tlumená zlatá (žádná neonová azurová ani mátová).
- [ ] **Lobby animace & duely:** Karta v lobby dýchá plynule bez sekání a neruší čitelnost tlačítek (`1366×768` i `1920×1080`).
- [ ] **Reduced Motion (Nastavení):** Přepni *Reduced Motion* ZAP/VYP — zkontroluj, že v Lobby i v bitvě okamžitě ustane chvění kamery a zběsilý pohyb.

## 2. Tutoriál (`Academy`) & Practice Duel
- [ ] **Lekce 1–3:** Hráč může okamžitě hrát karty (žádný input lock), vysvětlivky nemizí dřív, než je stihneš přečíst, tlačítko **Continue ▸** a **Pause** fungují čistě.
- [ ] **Lekce 4 (Deck Builder) → Practice Duel:** Sestavení balíčku plynule přejde do cvičného duelu proti **Theodorikovi** bez kampaně modifikátorů.

## 3. Kampaně, Mapy, Komiksy & 2.5D Postavy
- [ ] **Regionální mapa Antiky (`region_antika.png`):** Teplý pergamen bez studeného šedomodrého nádechu; bouřkové mraky a piny dobře čitelné.
- [ ] **Komiksy (`COMIC_PROLOGUE_INTRO`, `COMIC_ERA2_WIN`):** Detaily ve stínech (prkna, dlažba, střechy) jsou zřetelné i na `1366×768`, textové bubliny nepřetékají.
- [ ] **2.5D Postavy v bitvě (`exp_*`, Antika, Středověk, Objevy):**
  - [ ] U všech 8 postav `exp_*` (`Barnabas`, `Barnacle Bob`, `Ptolemos`, `Tommy`, `Unnamed Scribe`, `Vaelen`, `Vexillus`, `Zdislava`) už **není** pod rukama uříznutá černá linka stolu ani kusy kalamáře/žetonů.
  - [ ] `antika_amenhotep`, `antika_hypatia`, `stredovek_karel` čistě zapadají za stůl; záře kompasu u `objavy_bartholomew` je teplá jantarová.

## 4. Karty, Relikvie & Obchod (`Deck Builder` / `Peddler`)
- [ ] **Figurkové karty (`H`, `K`):** Srdce (vínová), Kule (zlatá), Zelené (lesní zelená), Žaludy (kaštanový bronz) jsou na první pohled barevně odlišené se zachovanou kresbou.
- [ ] **Era Power Karty (`SPEC_ERA_RA` .. `SPEC_ERA_TOMMY`):** Mají unikátní římské číslice **`XVII`–`XXI`** v horní pečeti (místo duplicitního `X`), `SPEC_ORACLE` a `SPEC_ERA_RA` mají čisté rohy.
- [ ] **Relikvie & Shop ikony (`shop/*`, `REL_*`, `TRELIC_*`):** Ikony (zrcadlo, oko, rukavice, kalichy) ladí s dřevořezovou mosazí bez plastového neonu.

## 5. Multiplayer společně s kamarádem (`LAN / VPN`)
- [ ] **Host & Join (`MpLobbyOverlay`):** Zobrazuje *Ready (LAN / VPN)*, připojení druhého hráče do 4-místné arény proběhne bez chyby.
- [ ] **Průběh duelu & Reconnect:** Odehrajte 1–2 kola včetně Combo-Slamu a Power karty; ověřte čitelnost HP, štítů, turn timeru a že při odpojení/znovupřipojení sedí identita hráče (`UID`).
- [ ] **Audio mix & velikost buildu:** Zkontroluj celkový mix hudby/SFX a plynulost načítání z optimalizovaného `384,98 MB` `.exe`.
