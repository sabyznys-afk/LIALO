# LIALO — VLNA D: EXTREME PUSH MASTER PLAN (v0.210+)

> **Mise:** Posunout vizuální identitu LIALO z prototypových „plovoucích PNG výřezů“ a `[KONCEPT]` komiksových placeholdrů na plnohodnotnou AAA indie úroveň ve stylu *Darkest Dungeon × Inscryption × Persona 5 / Bleach Bankai* — tak, aby celá hra působila jednotně jako Prolog #1 a první tutoriál.

---

## 1. Diagnóza současného stavu (Proč musíme zítra udělat extrémní skok)

Na základě přímých QA screenshotů ze hry i Dev Toolu 2 `[F10]`:

1. **Postavy u stolu vypadají jako „floating PNG samolepky“:**
   - U **Theodorika** i **Khaemwaseta** je vidět ostrý horizontální ořez spodku trupu vznášející se ve vzduchu nad okrajem stolu — postavy nejsou fyzicky usazené na židli za stolem.
   - Celá postava je jediná plochá deska (`QuadMesh`) bez oddělených vrstev (záda/židle vs. trup vs. nezávisle naklánějící se hlava vs. pohybující se ruka se zbraní/lucernou) a bez reaktivního krčmového osvětlení (svíce, rim-light, vržený stín).
   - U `antika_khaemwaset` navíc zůstala nevyčištěná krémová kapsa v mezeře mezi paží a hrudníkem.
2. **Komiksový Lore v Dev Toolu 2 (`[F10]`):**
   - Pouze **1/22 scén** (`COMIC_PROLOGUE_INTRO`) má status **`[VRSTVY]`**.
   - Všech **21 zbývajících scén** svítí jako **`[KONCEPT]` (0/3)** s procedurálním žlutým kruhem místo vrstveného ručně kresleného komiksu.
3. **Power Karty (všech 15):**
   - Po `C4`/`C5` mají lepší rekvizity i pozadí, ale stále jim chybí **10× filmový režijní náboj**: full-screen černobílé *impact-frame* záblesky, *hitstop*, dramatická kamera, roztržení krčmové reality do kapesní dimenze a stovky částic letících z obrazovky.

---

## 2. PILÍŘ D1 — Živé Multi-Layer 2.5D-v-3D Postavy usazené v krčmě (Konec „floating PNG“)

Cílem je nahradit jednotlivou plochou PNG desku **5vrstvým 2.5D loutkovým rigem (`Character25DPuppetRig`)** integrovaným přímo do prostoru krčmy a jejího osvětlení:

### A) 5 nezávislých prostorových vrstev (`tools/build_character_multilayer_25d.py` + `scripts/battle_table_3d.gd`)
1. **`L0_back` (`Z = -0.14`):**
   - 3D/2.5D vyřezávaná opěrka dobové židle nebo trůnu přímo za postavou + hloubkový vržený stín na zeď/stůl + zadní cíp pláště/vlasů s nezávislým šumovým vlněním.
2. **`L1_torso` (`Z = -0.04`):**
   - Trup a ramena **spuštěné fyzicky hluboko ZA polstrovaný okraj stolu** (dostatečné překrytí bez jediného uříznutého spodního okraje ve vzduchu!).
   - Kontaktní ambient-occlusion ztmavení na styku se stolem + pomalý asymetrický dech (`scale.y` & jemný náklon ramen).
3. **`L2_head` (`Z = +0.03` — `HeadLayer25D`):**
   - Samostatně vyříznutá hlava s měkkým límcovým přechodem: plynulý `look-at` náklon směrem k hraným kartám na stole, gestikulující kývání při zobrazení komiksové bubliny, žhnoucí/mrkající oči v kápi a tvrdý záklon (*hit-recoil*) při zásahu.
4. **`L3_prop` (`Z = +0.08` — `PropLayer25D`):**
   - Samostatně vyříznutá podpisová ruka / zbraň / lucerna:
     - *Theodorik:* houpající se lucerna na řetízku + ruka s brkem.
     - *Khaemwaset:* zdvižený chopeš s vlastním nápřahem před útokem.
     - *Ramesse II. / Caesar / Karel IV. / Anne Bonny / Al Capone:* královská berla, meč, říšské jablko, šavle, Tommy-gun/doutník s vlastní idle animací a bouchnutím při vyložení karty!
5. **`L4_atmosphere` (`Z = +0.12` + `shaders/character_25d_lit_puppet.gdshader`):**
   - Přechod z neosvětleného `unshaded` plakátu na **reaktivní woodcut-lit shader**:
     - Odvozená reliéfní *normal/height* mapa z inkoustových linek šrafování.
     - Reakce na mihotavé teplé světlo svící z krčmy, odrazy od plamene IGNISu nebo blesku ze stolu a dynamický *rim-light* podle Éry/Power karty.
     - Lehká krčmová hloubková mlha u ramen a částice prachu/jisker prolétající **ZA i PŘED** vrstvami postavy.

### B) Dokončení sady postav `15/15` + oprava Khaemwaseta
- Přegenerovat `antika_khaemwaset` přes vylepšený pocket-cleaner v `build_character_25d_layers.py` (konec bílé kapsy pod loktem).
- Po resetu kvóty `generate_image` dogenerovat poslední **3 postavy Éry V (Chicago)**: `prohibicia_nitti`, `prohibicia_guzik`, `prohibicia_capone` (+ `sheet_capone.png`).
- Vyexportovat všech **15 soupeřů/bossů + Magistra Theodorika** do 5vrstvého multi-layer formátu `assets/characters/25d_multi/<id>/`.

---

## 3. PILÍŘ D2 — 100 % `[VRSTVY]` Ručně Kreslené Komiksy Kampaně (22/22 scén, 0 `[KONCEPT]`)

Každá z **21 zbývajících komiksových scén (61 panelů)** musí v `assets/story/comics/<SCENE_ID>/` obsahovat plnou 2.5D vrstvenou sadu ve stylu Prologu #1 (`COMIC_PROLOGUE_INTRO`):
- `p{i}_L0_bg.png` — hloubkové architektonické/krajinné pozadí v jednotném dark-woodcut & gouache stylu,
- `p{i}_L1_mid.png` — samostatná střední vrstva s postavami (reálné výřezy bossů & Theodorika v dramatických úhlech, `p{i}_L1_mid`),
- `p{i}_L2_fx.png` — švihy čepelí, kouř, runové kruhy, tříštící se pečetě a světelné šrámy,
- `p{i}_emissive.png` — aditivní záře zlata, lucerny a očí,
- `p{i}_L3_fg.png` — inkoustové rámy a animovatelné počasí (déšť, písečná bouře, žhavé uhlíky, blesky, dým, roztrhaný pergamen flashbacků).

**Výrobní postup:**
1. Vygenerovat 12–16 špičkových ručně kreslených klíčových pláten napříč všemi 5 Érami, Boss Phase 2/3, Flashbacky a Epilogy.
2. Zkomponovat všech 61 panelů přes `tools/build_comic_layers.py --batch`.
3. **Tvrdá QA brána:** V Dev Toolu 2 `[F10]` a `verify_story_comics.gd` má všech **22/22 scén status `[VRSTVY]`** a **0 scén `[KONCEPT]`**.

---

## 4. PILÍŘ D3 — 10× Epické Power Card Cutscény (Všech 15 Power Karet — Režijní 4-Aktový Systém)

Zavést dedikovaný **full-screen post-process (`shaders/power_cutscene_post.gdshader`)**, režijní 3D/2.5D kameru s *Dutch-angle* nájezdy, `75–85 ms` *hitstop* pauzami a zvýšit hustotu efektů **10×** u všech 15 Power karet:

### Společná 4-Aktová Režijní Struktura (`cinematic_director.gd` + `power_card_vfx_showcase.gd`)
- **AKT 0 (0.0–0.4 s) — *Reality Shatter & Impact Frame*:** `75 ms` černobílý woodcut *impact-invert* záblesk, agresivní nájezd kamery k vyložené kartě, ztemnění a roztržení krčmového pozadí do tematické kapesní dimenze + kaligrafický title banner.
- **AKT 1 (0.4–1.3 s) — *Monumentální 2.5D/3D Summon*:** Vícevrstvé protiběžné runové mandaly, objemové světelné šachty (*god-rays*), inkoustové kapky a **150–400 GPU částic** (`GPUParticles3D` / `MultiMeshInstance3D`), dynamické přepnutí světel krčmy i obrysu soupeře do barev karty.
- **AKT 2 (1.3–2.4 s) — *Kataklyzmatický Dopad, Hitstop & Mutace Stolu*:** Screen-space radiální blur + chromatická aberace + *speed-lines*, `80 ms` *hitstop* před samotným úderem, těžký *trauma camera shake* a unikátní vizuální vyvrcholení pro každou kartu:
  1. **`SPEC_VAMPIRE`:** Krevní vír vysávající rudé stuhy životní síly přímo z hrudi soupeře do kalichu hráče + gotické vitrážové okno + hejno netopýrů.
  2. **`SPEC_STORM`:** Strop krčmy mizí v bouřkových mracích, trojitý větvící se megablesk rozetne stůl s bílým woodcut impact framem a jiskřícími oblouky po obvodu stolu.
  3. **`SPEC_MIRROR`:** Starožitné 2.5D obsidiánovo-stříbrné zrcadlo se rozlomí do 12 plujících střepů odrážejících duplicitní stůl a vyletující zrcadlovou kartu.
  4. **`SPEC_ALCHEMIST`:** Obří měděný kotel a soustava baňek vybuchne v tekutý zlatý vír se vznášejícími se alchymistickými symboly a deštěm žhavé rtuťovo-zlaté mlhy.
  5. **`SPEC_ORACLE`:** Rotující 3D mosazný astroláb otevře nad stolem obří prorocké oko, jehož paprsky proskenují soupeřovu ruku a promítnou odhalené karty do vzduchu.
  6. **`SPEC_PHOENIX`:** Mnohovrstvý dřevorytový Fénix (tělo + 2× nezávislá křídla + ohnivý chvost) vyletí z exploze 300+ žhavých uhlíků, obkrouží kameru a majestátně **odletí do temné výšky pryč**.
  7. **`SPEC_MIDAS`:** Obří zlacená rukavice udeří do stolu vlnou tekutého zlata, **soupeř ztuhne jako lesklá praskající zlatá socha** (dočasný gold statue override na celý multi-layer rig) a z nebe prší 80+ 3D zlaťáků s odskoky.
  8. **`SPEC_CHRONOS`:** Stůl pohltí obří gotický orloj se 6 protiběžnými koly, svět zamrzne do sépiového negativa, déšť a písek tečou pozpátku vzhůru, načež úder zvonu rozbije čas zpět.
  9. **`SPEC_JESTER`:** Divadelní opona se roztrhne, nad stolem visí obří loutkový kříž na nitích, 60+ tarotových karet se roztočí v inkoustovém tornádu s šaškovskými maskami a konfetami.
  10. **`SPEC_HEX`:** Okovaný prokletý grimoár roztříští železné řetězy, ze stránek vystřelí desítky dřevorytových černofialových trnových chapadel a obmotají soupeřovu stranu stolu.
  11. **`SPEC_MAGNET`:** Monumentální runový magnetovec s měděnými cívkami spustí plazmové oblouky, gravitační vír fyzicky vytrhne kovové mince, jiskry a karty z ruky soupeře přímo ke hráči.
  12. **`SPEC_SHIELD`:** Z hlubin stolu vyletí kovářská výheň, za deště jisker vyková obří okovanou pavézu — štít pak sletí ke hráči a **zůstane viditelně stát/vznášet se na obranu**.
  13. **`SPEC_GAMBLER`:** Obloha se roztrhne a **60+ kostek prší z nebe všude po stole** s fyzikálními odskoky, blesky jackpotu a uprostřed před hráčem zůstane **zářící zlatá kostka na stole**.
  14. **`SPEC_PLAGUE`:** **Plný Bleach Captain Hitsugaya (*Daiguren Hyōrinmaru*) moment** — ledová křídla mrazu obletí stůl, z nebe padají krystalické ledové lotosy, obří zubaté sloupy ledu prorazí stůl a **celý soupeř na několik tahů obroste průsvitným krystalickým ledem**.
  15. **`SPEC_CROWN`:** Z nebe se rozvine obří iluminovaný královský dekret, zlatá koruna a prapory lemují arénu a masivní rudá pečeť udeří do stolu s tlakovou vlnou zlatých run.
- **AKT 3 (2.4–3.4 s) — *Doznívání & Audio*:** Plynulý návrat osvětlení a kamery, synchronizace se 4 SFX vrstvami + `bgm_power_<slug>.mp3` (`Priorita E`) a nulový leak uzlů/materiálů.

---

## 5. Zítřejší Fázování & Tvrdé QA Brány

1. **Podvlna D1a:** Postavit 5vrstvý `Character25DPuppetRig` + shader `character_25d_lit_puppet.gdshader`, přegenerovat čistě `antika_khaemwaset` bez kapsy pod loktem a předělat Theodorika + Khaemwaseta na živé vrstvené loutky za okrajem stolu. Ověření: headless + RTX GPU screenshot srovnání.
2. **Podvlna D1b:** Po resetu kvóty dogenerovat zbývající **3 postavy Éry V (Chicago)** (`prohibicia_nitti`, `prohibicia_guzik`, `prohibicia_capone` + `sheet_capone.png`) a nasadit 5vrstvý rig na všech **15/15 soupeřů/bossů**.
3. **Podvlna D2:** Vygenerovat všechny chybějící vrstvy (`L0_bg`, `L1_mid`, `L2_fx`, `emissive`, `L3_fg`) pro zbývajících **21 komiksových scén** tak, aby v `[F10]` Dev Toolu 2 svítilo **`22/22 [VRSTVY]`** a **`0 [KONCEPT]`**.
4. **Podvlna D3:** Implementovat `power_cutscene_post.gdshader`, 4-aktovou režii a 10× VFX hustotu pro všech 15 Power karet; ověřit v Power Card Showcase, že každá z 15 karet vypadá epicky a bez leaků (`0 ObjectDB / 0 Resource leaks`).
5. **Finální QA:** Všechny aktivní headless sady (`--headless`, `NotificationTimeoutSeconds <= 120`) + RTX GPU galerie screenshotů + čistý `git push origin main`.
