# LIALO — Zoznam Zvukových Efektov (SFX) na Vygenerovanie (v0.201)

Všetky už existujúce súbory v `assets/audio/` majú `power_vampire_*` a `power_storm_*` hotové. Pre **ostatných 13 Power kariet**, **10 stolných relikvií**, **bojový štít / edície** a **počasie krčmy** stačí vygenerovať nižšie uvedené `.mp3` súbory do priečinka `d:\downpour-godot\assets\audio\`. Kód v `cinematic_director.gd` a `downpour_root.gd` je už pripravený a po pridaní súborov ich automaticky načíta a prehrá!

> **Odporúčanie pre ElevenLabs / Stable Audio:** Ku každej Power karte stačia **2–4 krátke čisté SFX vrstvy bez hudobnej melódie** (`No music, pure foley/SFX, stereo, clean tail`).

---

## Priorita A — Zostávajúcich 13 Power Kariet (`SPEC_*`) — ✅ HOTOVO (52/52 integrovaných v `assets/audio/`)

*(`SPEC_VAMPIRE`, `SPEC_STORM` aj všetkých 13 zvyšných Power kariet sú už vygenerované a integrované!)*

| Karta | Súbory na vloženie do `assets/audio/` | Dĺžka | Prompt (EN) pre generátor |
| :--- | :--- | :--- | :--- |
| **SPEC_PHOENIX** | `sfx_power_phoenix_cast.mp3` | 1.2s | *Sudden dry charcoal ignition with rising embers and warm air rush, no music* |
| | `sfx_power_phoenix_shift.mp3` | 1.5s | *Massive feathered firebird wings beating twice with roaring flames, no music* |
| | `sfx_power_phoenix_impact.mp3` | 1.8s | *Explosive solar fireball burst with metallic chimes and crackling fireblast, no music* |
| | `sfx_power_phoenix_tail.mp3` | 1.4s | *Gentle floating ash sparkles and dying hearth fire crackle fading out, no music* |
| **SPEC_MIRROR** | `sfx_power_mirror_cast.mp3` | 1.0s | *Eerie resonant crystal glass hum with delicate chime shimmer, no music* |
| | `sfx_power_mirror_shift.mp3` | 1.4s | *Liquid mercury mirror rippling open with ethereal glassy whoosh, no music* |
| | `sfx_power_mirror_impact.mp3` | 1.6s | *Huge cathedral stained glass shattering into hundreds of musical crystal shards, no music* |
| | `sfx_power_mirror_tail.mp3` | 1.2s | *Tiny glass splinters tinkling across a wooden tavern table, no music* |
| **SPEC_ALCHEMIST** | `sfx_power_alchemist_cast.mp3` | 1.1s | *Cork popping off a glass alembic flask and bubbling green liquid boil, no music* |
| | `sfx_power_alchemist_shift.mp3` | 1.5s | *Brass astrolabe gears whirring and pressurized alchemy steam hiss, no music* |
| | `sfx_power_alchemist_impact.mp3` | 1.6s | *Volatile potion transmutation flash fizzing boom with clinking copper tubes, no music* |
| | `sfx_power_alchemist_tail.mp3` | 1.2s | *Acidic elixir droplets sizzling softly on wood, no music* |
| **SPEC_MIDAS** | `sfx_power_midas_cast.mp3` | 1.0s | *Heavy gilded iron gauntlet clenching with warm metallic ring, no music* |
| | `sfx_power_midas_shift.mp3` | 1.4s | *Molten liquid gold surging outward turning stone into chiming metal, no music* |
| | `sfx_power_midas_impact.mp3` | 1.8s | *Massive heavy golden hammer anvil strike followed by cascade of falling gold coins, no music* |
| | `sfx_power_midas_tail.mp3` | 1.5s | *Dozens of heavy antique gold florin coins bouncing and settling on oak table, no music* |
| **SPEC_CHRONOS** | `sfx_power_chronos_cast.mp3` | 1.0s | *Giant brass pocket watch winding up with sharp clockwork ratchet clicks, no music* |
| | `sfx_power_chronos_shift.mp3` | 1.5s | *Reverse mechanical tape-stop time warp boom tapering into silence, no music* |
| | `sfx_power_chronos_impact.mp3` | 1.6s | *Deep bronze grandfather clock bell toll with crystalline time freeze snap, no music* |
| | `sfx_power_chronos_tail.mp3` | 1.3s | *Fast backwards clock ticks slowing back to normal pulse, no music* |
| **SPEC_ORACLE** | `sfx_power_oracle_cast.mp3` | 1.0s | *Ethereal whisper swoosh and stone rune eyelid grinding open, no music* |
| | `sfx_power_oracle_shift.mp3` | 1.4s | *Mystic harmonic singing bowl resonance sweep in dark hall, no music* |
| | `sfx_power_oracle_impact.mp3` | 1.6s | *Piercing crystalline third-eye beam pulse with booming deep gong, no music* |
| | `sfx_power_oracle_tail.mp3` | 1.2s | *Soft celestial wind chime stars shimmering away, no music* |
| **SPEC_JESTER** | `sfx_power_jester_cast.mp3` | 0.9s | *Sharp jester brass cap bells jingling with snappy card riffle, no music* |
| | `sfx_power_jester_shift.mp3` | 1.3s | *Whirlwind of spinning playing cards flapping fast through air with mischievous rattle, no music* |
| | `sfx_power_jester_impact.mp3` | 1.5s | *Woodblock comedic whip crack plus theatrical cymbal splash and jester bells, no music* |
| | `sfx_power_jester_tail.mp3` | 1.1s | *Single playful brass bell jingle and coins spinning to rest, no music* |
| **SPEC_HEX** | `sfx_power_hex_cast.mp3` | 1.1s | *Heavy iron chains rattling and old leather grimoire slamming open, no music* |
| | `sfx_power_hex_shift.mp3` | 1.5s | *Creeping dark thorny shadow roots slithering across stone with low bass groan, no music* |
| | `sfx_power_hex_impact.mp3` | 1.7s | *Dark obsidian thorn barrage piercing armor with distorted sub-bass sting, no music* |
| | `sfx_power_hex_tail.mp3` | 1.3s | *Fading whispered curse breath and clinking broken iron chain, no music* |
| **SPEC_MAGNET** | `sfx_power_magnet_cast.mp3` | 1.0s | *Deep electromagnetic hum building charge in copper coils, no music* |
| | `sfx_power_magnet_shift.mp3` | 1.4s | *Crackling cyan electrical magnetic arcs snapping between iron poles, no music* |
| | `sfx_power_magnet_impact.mp3` | 1.6s | *Heavy magnetic snap pulling metal weapons together with electric zap boom, no music* |
| | `sfx_power_magnet_tail.mp3` | 1.1s | *Fading electrical static crackle and metallic vibration, no music* |
| **SPEC_SHIELD** | `sfx_power_shield_cast.mp3` | 1.0s | *Heavy medieval steel pavise shields unlatching with metallic scrape, no music* |
| | `sfx_power_shield_shift.mp3` | 1.3s | *Two massive iron fortress doors sliding shut through air, no music* |
| | `sfx_power_shield_impact.mp3` | 1.7s | *Colossal steel bastion slam on oak floor with booming resonant ring, no music* |
| | `sfx_power_shield_tail.mp3` | 1.2s | *Deep metallic armor vibration slowly ringing out, no music* |
| **SPEC_GAMBLER** | `sfx_power_gambler_cast.mp3` | 1.0s | *Bone dice shaking furiously inside a stitched leather dice cup, no music* |
| | `sfx_power_gambler_shift.mp3` | 1.6s | *Wooden roulette fortune wheel spinning fast with rapid wooden peg clicks, no music* |
| | `sfx_power_gambler_impact.mp3` | 1.5s | *Wheel stopper locking hard + jackpot brass bell and gold coins eruption, no music* |
| | `sfx_power_gambler_tail.mp3` | 1.3s | *Two bone dice tumbling and settling crisply on wooden table, no music* |
| **SPEC_PLAGUE** | `sfx_power_plague_cast.mp3` | 1.1s | *Icy winter gale rushing in and frost spreading rapidly over wood, no music* |
| | `sfx_power_plague_shift.mp3` | 1.4s | *Hollow masked breath inhale with creaking glacier ice stress, no music* |
| | `sfx_power_plague_impact.mp3` | 1.7s | *Massive spiky icicles erupting upward through stone with sharp ice shatter boom, no music* |
| | `sfx_power_plague_tail.mp3` | 1.3s | *Brittle frost crystals crackling and cold wind howling softly, no music* |
| **SPEC_CROWN** | `sfx_power_crown_cast.mp3` | 1.0s | *Two golden royal scepters crossing with crisp ceremonial chime, no music* |
| | `sfx_power_crown_shift.mp3` | 1.4s | *Heavy velvet cape billowing with majestic warm golden light swell (sfx riser, no melody)* |
| | `sfx_power_crown_impact.mp3` | 1.8s | *Royal wax seal stamped hard into oak table with authoritative low gong impact, no music* |
| | `sfx_power_crown_tail.mp3` | 1.2s | *Golden coins clinking gently and soft wax sizzle, no music* |

---

## Priorita B — 10 Stolných Relikvií (`TRELIC_*`)

| Relikvia | Súbor (`assets/audio/`) | Dĺžka | Prompt (EN) |
| :--- | :--- | :--- | :--- |
| **Graveyard Toll Bell** | `sfx_relic_soul_bell.mp3` | 1.6s | *Single deep eerie cracked bronze graveyard handbell toll fading into cavern reverb, no music* |
| **Crimson Blood Goblet** | `sfx_relic_blood_seal.mp3` | 1.3s | *Thick crimson liquid splashing inside a heavy gold chalice with glassy sparkle, no music* |
| **Arcane Fire Rune** | `sfx_relic_fire_rune.mp3` | 1.3s | *Stone rune igniting suddenly with molten fire whoosh and stone crackle, no music* |
| **Fate Hourglass** | `sfx_relic_hourglass.mp3` | 1.4s | *Brass hourglass flipping crisp click followed by rapid rushing sand trickle, no music* |
| **Tavern Ale Tankard** | `sfx_relic_tankard.mp3` | 1.2s | *Heavy oak beer mug slammed onto wooden bar table with fizzy ale slosh, no music* |
| **Loaded Bone Dice** | `sfx_relic_bone_dice.mp3` | 1.1s | *Quick ivory dice rattle in leather cup and hard double tap on oak wood, no music* |
| **Alchemist's Censer** | `sfx_relic_censer.mp3` | 1.3s | *Brass chain rattling and smoky ember incense puff ignite, no music* |
| **Guild Coin Purse** | `sfx_relic_coin_purse.mp3` | 1.2s | *Heavy leather pouch pulled open and crisp handful of gold coins spilling, no music* |
| **Executioner's Whetstone** | `sfx_relic_whetstone.mp3` | 1.2s | *Sharp steel executioner blade drawn across coarse granite whetstone metallic scrape, no music* |
| **Phoenix Reliquary** | `sfx_relic_phoenix_box.mp3` | 1.4s | *Small gothic brass chest unlatching open with warm healing ember chime burst, no music* |

---

## Priorita C — Bojový HUD, Rytířský Štít, Edice & Grand Seal

| Udalosť | Súbor (`assets/audio/`) | Dĺžka | Prompt (EN) |
| :--- | :--- | :--- | :--- |
| **Štít +1/3 nabitie** | `sfx_shield_charge_1.mp3` | 0.8s | *Metallic iron buckle lock click with rising soft steel resonance, no music* |
| **Štít +2/3 nabitie** | `sfx_shield_charge_2.mp3` | 0.8s | *Twin steel armor plates locking tighter with brighter anvil chime, no music* |
| **Štít 3/3 FORGED!** | `sfx_shield_charge_3.mp3` | 1.3s | *Blacksmith hammer anvil strike forging complete glowing iron shield aura, no music* |
| **Blok zásahu štítom** | `sfx_shield_block.mp3` | 1.0s | *Heavy sword blow deflected violently off thick knight iron shield, no music* |
| **Odraz zásahu štítom** | `sfx_shield_reflect.mp3` | 1.1s | *Sharp metallic ricochet zing rebounding magic spark off steel shield, no music* |
| **Grand Seal (Bankai)** | `sfx_bankai_ignite.mp3` | 2.0s | *Four arcane locks snapping open in rapid succession then huge spiritual shockwave boom, no music* |
| **Overcharge varovanie** | `sfx_overcharge_warn.mp3` | 0.9s | *Tense crackling unstable crystal overload pulse hum, no music* |
| **Edícia Mage** | `sfx_edition_mage.mp3` | 0.9s | *Crisp arcane wand spark zap and violet magic shimmer, no music* |
| **Edícia Knight** | `sfx_edition_knight.mp3` | 0.9s | *Crisp sword draw ching and iron gauntlet tap, no music* |
| **Edícia Merchant** | `sfx_edition_merchant.mp3` | 0.9s | *Bright silver and gold coin clink double sparkle, no music* |
| **Edícia Thief** | `sfx_edition_thief.mp3` | 0.9s | *Quick shadowy dagger unsheathe whisper swoosh, no music* |

---

## Priorita C+ — IGNIS Cutscéna (Hudební Stinger / Audio)

> **Poznámka:** Hra už nyní pro IGNIS automaticky vrství dramatickou směs `power_phoenix_cast` + `power_phoenix_shift` + `power_phoenix_impact` + `power_phoenix_tail`. Jakmile do `assets/audio/` vložíš vlastní `sfx_ignis_cutscene.mp3`, načte se automaticky místo záložního mixu.

| Udalosť | Súbor (`assets/audio/`) | Dĺžka | Prompt (EN) |
| :--- | :--- | :--- | :--- |
| **IGNIS Phial Cutscéna** | `sfx_ignis_cutscene.mp3` | 4.2s | *Dark medieval alchemy buildup with ominous deep war horn drone, rising glass alchemy hiss and flaming whoosh crescendo, culminating in a colossal firebomb glass shatter detonation and roaring ember tail, fantasy tavern card game, crisp clean mix, short reverb tail* |

---

## Priorita D — Atmosféra & Počasie Krčmy

| Zvuk | Súbor (`assets/audio/`) | Dĺžka | Prompt (EN) |
| :--- | :--- | :--- | :--- |
| **Vzdialený hrom** | `sfx_distant_thunder.mp3` | 3.5s | *Low muffled distant rolling thunder heard from inside a cozy wooden tavern, no music* |
| **Krbový oheň (loop)** | `amb_hearth_crackle.wav` | 12.0s | *Warm stone fireplace oak logs crackling gently indoors, seamless loop, no music* |
| **Dážď na gotické okno** | `amb_window_rain_loop.wav` | 12.0s | *Steady night rain pattering softly against leaded glass tavern windows indoors, seamless loop* |
