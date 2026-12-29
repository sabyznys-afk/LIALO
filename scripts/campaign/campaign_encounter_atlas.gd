class_name CampaignEncounterAtlas
extends RefCounted
## LIALO Visual Renaissance — 50-Encounter Campaign Atlas (5 Eras x 10 Encounters).
## Preserves 100% compatibility with legacy LialoCatalog.ERA_STAGES (0..3) and
## CampaignStopProfiles (20 core stops) while driving the Two-Level Campaign Map.

const LegacyCatalog := preload("res://scripts/lialo_catalog.gd")

const ENCOUNTER_TYPE_META := {
	"DUEL": {"badge_en": "DUEL", "badge_cs": "DUEL", "col": Color(0.92, 0.78, 0.42)},
	"TACTICAL_TRIAL": {"badge_en": "TRIAL", "badge_cs": "ZKOUŠKA", "col": Color(0.56, 0.80, 0.94)},
	"SIDE_CONTRACT": {"badge_en": "CONTRACT", "badge_cs": "ZAKÁZKA", "col": Color(0.46, 0.88, 0.62)},
	"EVENT_PACT": {"badge_en": "PACT", "badge_cs": "PAKT", "col": Color(0.96, 0.66, 0.36)},
	"ELITE": {"badge_en": "ELITE", "badge_cs": "ELITA", "col": Color(0.94, 0.44, 0.28)},
	"BOSS": {"badge_en": "SEAL BOSS", "badge_cs": "BOSS PEČETI", "col": Color(0.98, 0.28, 0.24)},
}

const DEMO_ENCOUNTERS_BY_ERA := {
	"pravek_ua": [
		{
			"encounter_idx": 0, "id": "PRV_01_STEPPE_THRESHOLD", "era_id": "pravek_ua",
			"city_id": "desna_steppe", "city_name": "Mammoth Steppe", "city_name_cs": "Mamutí step",
			"char_id": "prv_steppe_scout", "char_25d_id": "prv_steppe_scout",
			"stage_name": "Steppe Scout", "stage_name_cs": "Stopař stepi",
			"subtitle_en": "Frozen Threshold of Mezin", "subtitle_cs": "Zamrzlý práh Mezin",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "era",
			"encounter_rule": "", "boss_mod": "",
			"npc_personality": "pravek_scout", "ai_strategy": "learner",
			"boss_desc": "Classic matching-mark duel against a seasoned Mammoth Steppe hunter.",
			"boss_desc_cs": "Klasický duel shody znaků proti zkušenému lovci mamutí stepi.",
			"objective_type": "SCORE_RACE", "target_mult": 0.72, "gold": 16,
			"reward_en": "16 Fl + Unlock Shield Card", "reward_cs": "16 Fl + Odemčení Štítu",
			"narrative_en": "Learn the earliest bone-and-hide version of the Law of Matching Marks.",
			"narrative_cs": "Poznej nejstarší podobu Zákona shodných znaků vyřezanou do kosti.",
			"map_uv": Vector2(0.10, 0.58), "env_preset": "pravek_steppe",
		},
		{
			"encounter_idx": 1, "id": "PRV_02_RIVER_CROSSING", "era_id": "pravek_ua",
			"city_id": "desna_bridge", "city_name": "Desna Timber Crossing", "city_name_cs": "Dřevěný přechod Desny",
			"char_id": "prv_steppe_scout", "char_25d_id": "prv_steppe_scout",
			"stage_name": "River Ford Tracker", "stage_name_cs": "Stopař říčního brodu",
			"subtitle_en": "Wager at the Timber Trestle", "subtitle_cs": "Sázka u dřevěného mostu",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "era",
			"encounter_rule": "", "boss_mod": "",
			"npc_personality": "pravek_scout", "ai_strategy": "defensive",
			"boss_desc": "Empty your hand before the tracker blocks the timber river crossing.",
			"boss_desc_cs": "Vyprázdni ruku dřív, než stopař uzavře přechod přes dřevěný most.",
			"objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.80, "gold": 22,
			"reward_en": "22 Fl + Crossing Toll", "reward_cs": "22 Fl + Mýtné brodu",
			"narrative_en": "Cross the Desna River by matching marks faster than the cautious ford watcher.",
			"narrative_cs": "Přejdi řeku Desnu rychlejší shodou znaků než opatrný strážce brodu.",
			"map_uv": Vector2(0.30, 0.54), "env_preset": "pravek_steppe",
		},
		{
			"encounter_idx": 2, "id": "PRV_03_IVORY_TRIAL", "era_id": "pravek_ua",
			"city_id": "ivory_clearing", "city_name": "Cracked Tusk Clearing", "city_name_cs": "Mýtina prasklého klu",
			"char_id": "prv_young_spear_bearer", "char_25d_id": "prv_young_spear_bearer",
			"stage_name": "Young Spear-Bearer", "stage_name_cs": "Mladý nosič kopí",
			"subtitle_en": "First Bone-Card Combo Trial", "subtitle_cs": "Zkouška prvních kostěných komb",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "trial",
			"encounter_rule": "TEMPEST_COMBO_CONTRACT", "boss_mod": "TEMPEST_COMBO_CONTRACT",
			"npc_personality": "pravek_spear", "ai_strategy": "aggressive",
			"boss_desc": "Play 2+ matching-mark combos to outpace the tribe's challenger.",
			"boss_desc_cs": "Zahraj 2+ karetní komba a předsti vyzyvatele kmene.",
			"objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 0.88, "gold": 28,
			"reward_en": "28 Fl + Forgemaster Relic", "reward_cs": "28 Fl + Relikvie Kovář",
			"narrative_en": "Strange sparks linger in a split mammoth tusk while the tribe tests your wits.",
			"narrative_cs": "V rozštípnutém mamutím klu jiskří podivné částice a kmen zkouší tvůj důvtip.",
			"map_uv": Vector2(0.52, 0.50), "env_preset": "pravek_clearing",
		},
		{
			"encounter_idx": 3, "id": "PRV_04_FOREST_EDGE", "era_id": "pravek_ua",
			"city_id": "birch_ridge", "city_name": "Birch Ridge Outpost", "city_name_cs": "Březový hřeben",
			"char_id": "prv_young_spear_bearer", "char_25d_id": "prv_young_spear_bearer",
			"stage_name": "Timberline Spear-Bearer", "stage_name_cs": "Strážce březového lesa",
			"subtitle_en": "Ambush at the Pine Border", "subtitle_cs": "Záloha na hranici borového lesa",
			"encounter_type": "ELITE", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "elite",
			"encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE",
			"npc_personality": "pravek_spear", "ai_strategy": "strategic",
			"boss_desc": "Low marks hit harder along the pine border — 7s outscore Aces!",
			"boss_desc_cs": "U borového lesa bijí nízké karty silněji — sedmy přebíjejí esa!",
			"objective_type": "SCORE_RACE", "target_mult": 0.98, "gold": 36,
			"reward_en": "36 Fl + Ridge Trophy", "reward_cs": "36 Fl + Hřebenová trofej",
			"narrative_en": "The tribe's sharpest challenger waits where open steppe yields to tall birch and pine.",
			"narrative_cs": "Nejbystřejší vyzyvatel kmene čeká tam, kde otevřená step přechází v březový a borový les.",
			"map_uv": Vector2(0.72, 0.44), "env_preset": "pravek_clearing",
		},
		{
			"encounter_idx": 4, "id": "PRV_05_ELDER_BOSS", "era_id": "pravek_ua",
			"city_id": "mezin_camp", "city_name": "Mezin Bone-Shelter", "city_name_cs": "Mezinské kostěné tábořiště",
			"char_id": "prv_elder_bone_carver", "char_25d_id": "prv_elder_bone_carver",
			"stage_name": "Elder Bone-Carver (BOSS)", "stage_name_cs": "Stařešina řezbář (BOSS)",
			"subtitle_en": "Guardian of the First Carved Deck", "subtitle_cs": "Strážce prvního vyřezaného balíčku",
			"encounter_type": "BOSS", "is_boss": true, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "boss",
			"encounter_rule": "ASH_COUNTDOWN", "boss_mod": "ASH_COUNTDOWN",
			"npc_personality": "pravek_elder", "ai_strategy": "boss",
			"boss_desc": "The Elder's hearth surges +15% per round and sears 2 HP past Round 5. Defeat him to unlock Ancient Egypt.",
			"boss_desc_cs": "Stařešinovo ohniště přidává +15 % za kolo a po 5. kole pálí 2 HP. Poražením odemkneš Starověký Egypt.",
			"objective_type": "SCORE_RACE", "target_mult": 1.08, "gold": 52,
			"reward_en": "52 Fl + Unlock Ancient Egypt", "reward_cs": "52 Fl + Odemčení Starověkého Egypta",
			"narrative_en": "Face the elder who carved the very first deck of bone and hide.",
			"narrative_cs": "Postav se stařešinovi, který vyřezal vůbec první balíček z kosti a kůže.",
			"map_uv": Vector2(0.89, 0.38), "env_preset": "pravek_mezin",
		},
	],
}

const ENCOUNTERS_BY_ERA := {
	"antika": [
		{
			"encounter_idx": 0, "id": "ANT_01_ABU_SIMBEL", "era_id": "antika",
			"city_id": "abu_simbel", "city_name": "Abu Simbel", "city_name_cs": "Abú Simbel",
			"char_id": "khaemwaset", "char_25d_id": "antika_khaemwaset",
			"stage_name": "Khaemwaset, Sun-Gate Warden", "stage_name_cs": "Khaemwaset, Strážce sluneční brány",
			"subtitle_en": "Rock-Cut Threshold of the Nile", "subtitle_cs": "Skalní práh na břehu Nilu",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "era",
			"encounter_rule": "NILE_FLOOD_CYCLE", "boss_mod": "NILE_FLOOD_CYCLE", "ai_strategy": "learner",
			"boss_desc": "Odd rounds soak Hearts/Leaves (+14 pts); even rounds mint +5 Fl on Bells.",
			"boss_desc_cs": "Lichá kola posilují Srdce/Zelené (+14 b.); sudá Kule (+5 Fl).",
			"objective_type": "SCORE_RACE", "target_mult": 0.78, "gold": 18,
			"reward_en": "18 Fl + Unlock Shield Card", "reward_cs": "18 Fl + Odemčení Štítu",
			"narrative_en": "Cross the sun-carved border of Nubia where the first Nile sentinel tests your hand.",
			"narrative_cs": "Překroč skalní bránu Núbie, kde první strážce Nilu zkouší tvou ruku.",
			"map_uv": Vector2(0.08, 0.58), "env_preset": "antika_sandstone",
		},
		{
			"encounter_idx": 1, "id": "ANT_02_CATARACT", "era_id": "antika",
			"city_id": "cataract_ferry", "city_name": "First Cataract", "city_name_cs": "První katarakt",
			"char_id": "khaemwaset", "char_25d_id": "antika_khaemwaset",
			"stage_name": "Khaemwaset, River Warden", "stage_name_cs": "Khaemwaset, Říční správce",
			"subtitle_en": "Ferry Toll Below Aswan", "subtitle_cs": "Přístavní mýto pod Asuánem",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "trial",
			"encounter_rule": "PAPYRUS_AUCTION", "boss_mod": "PAPYRUS_AUCTION", "ai_strategy": "defensive",
			"boss_desc": "Bells mint +12 Fl & +20 Score; unnecessary draws pay 4 Fl ferry toll.",
			"boss_desc_cs": "Kule nesou +12 Fl a +20 b.; lízání stojí daň 4 Fl.",
			"objective_type": "GOLD_WAGER", "target_gold": 55, "target_mult": 0.85, "gold": 26,
			"reward_en": "26 Fl + Caravan Favor", "reward_cs": "26 Fl + Přízeň karavany",
			"narrative_en": "Conserve draws against river barge tariffs along the rocky Nile rapids.",
			"narrative_cs": "Šetři lízáním proti říčnímu clu na peřejích prvního kataraktu.",
			"map_uv": Vector2(0.18, 0.76), "env_preset": "antika_sandstone",
		},
		{
			"encounter_idx": 2, "id": "ANT_03_PTOLEMOS", "era_id": "antika",
			"city_id": "archive_annex", "city_name": "Archive Annex IV", "city_name_cs": "Archivní přístavba IV",
			"char_id": "exp_ptolemos", "char_25d_id": "exp_ptolemos",
			"stage_name": "Scribe Ptolemos", "stage_name_cs": "Písař Ptolemos",
			"subtitle_en": "Jar IV & The Missing Lenses", "subtitle_cs": "Džbán IV a ztracené brýle",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_ANTIKA_PTOLEMOS", "npc_personality": "NEARSIGHTED_SCRIBE", "ai_strategy": "unpredictable",
			"legacy_stage_idx": 0, "music_tier": "pact",
			"encounter_rule": "PAPYRUS_AUCTION", "boss_mod": "PAPYRUS_AUCTION",
			"boss_desc": "Ptolemos mistakes Bells for ceremonial radishes; Bells mint extra Florins.",
			"boss_desc_cs": "Ptolemos si plete Kule s ředkvičkami — Kule sypou zlaťáky.",
			"objective_type": "SCORE_RACE", "target_mult": 0.92, "gold": 65,
			"reward_en": "65 Fl + Solar Rep + Lore 03", "reward_cs": "65 Fl + Rep. Slunce + Tradice 03",
			"narrative_en": "Locate the nearsighted archivist's spectacles amidst dusty temple jars.",
			"narrative_cs": "Najdi krátkozrakému písaři jeho brýle mezi chrámovými džbány.",
			"map_uv": Vector2(0.26, 0.54), "env_preset": "antika_karnak",
		},
		{
			"encounter_idx": 3, "id": "ANT_04_LUXOR", "era_id": "antika",
			"city_id": "luxor", "city_name": "Luxor", "city_name_cs": "Luxor",
			"char_id": "amenhotep", "char_25d_id": "antika_amenhotep",
			"stage_name": "Amenhotep, High Scribe", "stage_name_cs": "Amenhotep, Vrchní písař",
			"subtitle_en": "Pillared Hypostyle Ledger Hall", "subtitle_cs": "Sloupová síň chrámových počtů",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "era",
			"encounter_rule": "SCROLL_TAX", "boss_mod": "SCROLL_TAX", "ai_strategy": "defensive",
			"boss_desc": "Deck draws cost 2 pts; same-suit sequences earn Solar Flow.",
			"boss_desc_cs": "Lízání stojí 2 b.; stejná barva přidává bonus.",
			"objective_type": "SCORE_RACE", "target_mult": 0.94, "gold": 28,
			"reward_en": "28 Fl + Fang Relic + War Horn", "reward_cs": "28 Fl + Relikvie Tesák + Roh",
			"narrative_en": "Enter Karnak's towering hypostyle where Amenhotep audits every played card.",
			"narrative_cs": "Vstup do sloupové síně v Karnaku, kde Amenhotep účtuje každý tah.",
			"map_uv": Vector2(0.36, 0.60), "env_preset": "antika_karnak",
		},
		{
			"encounter_idx": 4, "id": "ANT_05_SIWA_OASIS", "era_id": "antika",
			"city_id": "siwa_oasis", "city_name": "Siwa Oasis", "city_name_cs": "Oáza Síwa",
			"char_id": "amenhotep", "char_25d_id": "antika_amenhotep",
			"stage_name": "Amenhotep, Oasis Adjudicator", "stage_name_cs": "Amenhotep, Soudce oázy",
			"subtitle_en": "Oracle Palms & Shifting Winds", "subtitle_cs": "Palmy věštírny a proměnlivý vítr",
			"encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "pact",
			"encounter_rule": "ALCHEMIST_TRANSMUTE", "boss_mod": "ALCHEMIST_TRANSMUTE", "ai_strategy": "unpredictable",
			"boss_desc": "Desert gusts rotate the Active Suit clockwise every 2 rounds.",
			"boss_desc_cs": "Pouštní vítr otočí každá 2 kola aktivní barvu.",
			"objective_type": "EMPTY_HAND_FIRST", "target_mult": 1.00, "gold": 48,
			"reward_en": "48 Fl + Solar Rep +12", "reward_cs": "48 Fl + Reputace +12",
			"narrative_en": "An oracle pact among salt springs where shifting winds rewrite the suit.",
			"narrative_cs": "Dohoda u solných pramenů oázy, kde vítr přepisuje barvy na stole.",
			"map_uv": Vector2(0.40, 0.40), "env_preset": "antika_sandstone",
		},
		{
			"encounter_idx": 5, "id": "ANT_06_SUNDIAL_VAELEN", "era_id": "antika",
			"city_id": "sundial_court", "city_name": "Sundial Courtyard", "city_name_cs": "Nádvoří hodin",
			"char_id": "exp_vaelen", "char_25d_id": "exp_vaelen",
			"stage_name": "Auditor Vaelen", "stage_name_cs": "Auditor Vaelen",
			"subtitle_en": "Solar Ledger Inversion", "subtitle_cs": "Sluneční převrácení účtů",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_ANTIKA_TIDE", "npc_personality": "UNINVITED_TAXMAN", "ai_strategy": "strategic",
			"legacy_stage_idx": 1, "music_tier": "trial",
			"encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE",
			"boss_desc": "Inverted ranks: 7s score 20 chips while Aces score only 7!",
			"boss_desc_cs": "Obrácené hodnoty: sedmičky dávají 20 b., esa jen 7!",
			"objective_type": "SCORE_RACE", "target_mult": 1.05, "gold": 70,
			"reward_en": "70 Fl + Solar Rep + Lore 05", "reward_cs": "70 Fl + Rep. Slunce + Tradice 05",
			"narrative_en": "A mysterious collector from outside time flips low cards into heavy hitters.",
			"narrative_cs": "Tajemný účetní mimo čas otočí sedmičky v nejsilnější údery.",
			"map_uv": Vector2(0.55, 0.52), "env_preset": "antika_karnak",
		},
		{
			"encounter_idx": 6, "id": "ANT_07_ALEXANDRIA", "era_id": "antika",
			"city_id": "alexandria", "city_name": "Alexandria", "city_name_cs": "Alexandrie",
			"char_id": "ptolemy_scholar", "char_25d_id": "antika_hypatia",
			"stage_name": "Hypatia, Oracle of Pharos", "stage_name_cs": "Hypatia, Věštkyně z Majáku",
			"subtitle_en": "Pharos Sunken Scriptorium", "subtitle_cs": "Zatopené skriptorium u Faru",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "era",
			"encounter_rule": "SCRIBES_MARGINALIA", "boss_mod": "SCRIBES_MARGINALIA", "ai_strategy": "strategic",
			"boss_desc": "Strike with each round's Illuminated Rank for x1.35 scholar surge.",
			"boss_desc_cs": "Zasaď zlacenou hodnotu kola pro sílu x1,35.",
			"objective_type": "SCORE_RACE", "target_mult": 1.12, "gold": 36,
			"reward_en": "36 Fl + Vampire Card + Scarab", "reward_cs": "36 Fl + Upír + Skarabeus",
			"narrative_en": "Greco-Egyptian scholars guard ciphered scrolls beneath the glowing Pharos beam.",
			"narrative_cs": "Řecko-egyptští učenci střeží šifrované svitky pod světlem Majáku.",
			"map_uv": Vector2(0.64, 0.30), "env_preset": "antika_alexandria",
		},
		{
			"encounter_idx": 7, "id": "ANT_08_SERAPEUM", "era_id": "antika",
			"city_id": "serapeum", "city_name": "Serapeum Library", "city_name_cs": "Knihovna Serapea",
			"char_id": "ptolemy_scholar", "char_25d_id": "antika_hypatia",
			"stage_name": "Hypatia, Dialectic Sage", "stage_name_cs": "Hypatia, Mistryně dialektiky",
			"subtitle_en": "Combo Theorem Trial", "subtitle_cs": "Zkouška vět o kombinacích",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "trial",
			"encounter_rule": "TEMPEST_COMBO_CONTRACT", "boss_mod": "TEMPEST_COMBO_CONTRACT", "ai_strategy": "strategic",
			"boss_desc": "Land 2+ matching card combos to pierce Hypatia's geometric theorem.",
			"boss_desc_cs": "Zahraj 2+ karetní komba s násobitelem x1,35.",
			"objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.16, "gold": 45,
			"reward_en": "45 Fl + Combo Mastery", "reward_cs": "45 Fl + Mistrovství komb",
			"narrative_en": "Prove multi-card harmonic logic before the Great Library's remaining wing.",
			"narrative_cs": "Prokaž mistrovství kombinací před slavnou alexandrijskou knihovnou.",
			"map_uv": Vector2(0.74, 0.36), "env_preset": "antika_alexandria",
		},
		{
			"encounter_idx": 8, "id": "ANT_09_SPHINX_GATE", "era_id": "antika",
			"city_id": "sphinx_gate", "city_name": "Sphinx Causeway", "city_name_cs": "Cesta Sfingy",
			"char_id": "khaemwaset", "char_25d_id": "antika_khaemwaset",
			"stage_name": "Khaemwaset, Scarab Guard", "stage_name_cs": "Khaemwaset, Strážce Sfingy",
			"subtitle_en": "Scorching Noon Threshold", "subtitle_cs": "Žhavé polední nádvoří",
			"encounter_type": "ELITE", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "elite",
			"encounter_rule": "ASH_COUNTDOWN", "boss_mod": "ASH_COUNTDOWN", "ai_strategy": "aggressive",
			"boss_desc": "Solar heat amplifies scores +15%/round but burns 2 HP past Round 5!",
			"boss_desc_cs": "Žár zvyšuje skóre o +15 % za kolo, po 5. kole však pálí 2 HP!",
			"objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.24, "gold": 58,
			"reward_en": "58 Fl + First Seal Key", "reward_cs": "58 Fl + Klíč k První pečeti",
			"narrative_en": "Defeat the elite guard of the Giza causeway under blistering hourglass pressure.",
			"narrative_cs": "Proraz elitní stráž cesty Sfingy pod žárem přesýpacích hodin.",
			"map_uv": Vector2(0.82, 0.48), "env_preset": "antika_vault",
		},
		{
			"encounter_idx": 9, "id": "ANT_10_GIZA_BOSS", "era_id": "antika",
			"city_id": "giza", "city_name": "Great Pyramid of Giza", "city_name_cs": "Velká pyramida v Gíze",
			"char_id": "ramesses_ii", "char_25d_id": "antika_ramesses",
			"stage_name": "Pharaoh Ramesses II (BOSS)", "stage_name_cs": "Faraon Ramesse II. (BOSS)",
			"subtitle_en": "First Seal Sanctum — Pharaoh's Vault", "subtitle_cs": "Svatyně První pečeti — Faraonova hrobka",
			"encounter_type": "BOSS", "is_boss": true, "is_optional": false,
			"legacy_stage_idx": 3, "music_tier": "boss",
			"encounter_rule": "PHARAOH_SEAL", "boss_mod": "PHARAOH_SEAL", "ai_strategy": "boss",
			"boss_desc": "Solo plays <20 pts pay -2 tax; Combos & Power Cards gain +15! Phase II locks a suit.",
			"boss_desc_cs": "Slabé sólo (<20 b.) platí daň -2 b.; komba +15! Fáze II uzamkne barvu.",
			"objective_type": "SCORE_RACE", "target_mult": 1.35, "gold": 90,
			"reward_en": "90 Fl + Ra Card + First Seal", "reward_cs": "90 Fl + Karta Ra + První pečeť",
			"narrative_en": "Claim the First Seal of Eternity atop the bronze scales of Pharaoh Ramesses II.",
			"narrative_cs": "Zlom První pečeť věčnosti nad bronzovými vahami faraona Ramesse II.",
			"map_uv": Vector2(0.91, 0.32), "env_preset": "antika_vault",
		},
	],

	"rim": [
		{
			"encounter_idx": 0, "id": "RIM_01_KONSTANTINOPLE", "era_id": "rim",
			"city_id": "konstantinople", "city_name": "Bosporus Harbor", "city_name_cs": "Přístav Bosporu",
			"char_id": "belisarius_guard", "char_25d_id": "rim_flavius",
			"stage_name": "Flavius, Bosporus Prefect", "stage_name_cs": "Flavius, Prefekt Bosporu",
			"subtitle_en": "Golden Horn Sea Customs", "subtitle_cs": "Celní brána Zlatého rohu",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "era",
			"encounter_rule": "BOSPORUS_TOLL", "boss_mod": "BOSPORUS_TOLL", "ai_strategy": "strategic",
			"boss_desc": "Rotate suits every turn to collect +6 Fl & +18 pts customs rebates.",
			"boss_desc_cs": "Střídej barvy každý tah pro slevu +6 Fl a +18 bodů.",
			"objective_type": "SCORE_RACE", "target_mult": 0.78, "gold": 22,
			"reward_en": "22 Fl + Alchemist Card", "reward_cs": "22 Fl + Karta Alchymista",
			"narrative_en": "Secure eastern passage past Prefect Flavius's maritime customs chains.",
			"narrative_cs": "Propluj východní branou kolem celních řetězů prefekta Flavia.",
			"map_uv": Vector2(0.08, 0.56), "env_preset": "rim_bosporus",
		},
		{
			"encounter_idx": 1, "id": "RIM_02_OSTIA", "era_id": "rim",
			"city_id": "ostia_port", "city_name": "Ostia Antica", "city_name_cs": "Ostia Antica",
			"char_id": "belisarius_guard", "char_25d_id": "rim_flavius",
			"stage_name": "Flavius, Grain Quartermaster", "stage_name_cs": "Flavius, Správce sýpek",
			"subtitle_en": "Imperial Grain Tariff", "subtitle_cs": "Císařská obilná daň",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "trial",
			"encounter_rule": "AUDITOR_INTEREST_TAX", "boss_mod": "AUDITOR_INTEREST_TAX", "ai_strategy": "defensive",
			"boss_desc": "Holding >5 cards at round end incurs a -6 Fl port storage fee.",
			"boss_desc_cs": "Více než 5 karet na konci kola stojí přístavní daň -6 Fl.",
			"objective_type": "GOLD_WAGER", "target_gold": 65, "target_mult": 0.86, "gold": 34,
			"reward_en": "34 Fl + Port Rebate", "reward_cs": "34 Fl + Přístavní sleva",
			"narrative_en": "Keep your hand lean inside Ostia's bustling Mediterranean grain warehouses.",
			"narrative_cs": "Udrž štíhlou ruku mezi sýpkami římského přístavu Ostia.",
			"map_uv": Vector2(0.17, 0.68), "env_preset": "rim_bosporus",
		},
		{
			"encounter_idx": 2, "id": "RIM_03_VEXILLUS", "era_id": "rim",
			"city_id": "rotunda", "city_name": "Subcommittee Rotunda", "city_name_cs": "Rotunda podvýboru",
			"char_id": "exp_vexillus", "char_25d_id": "exp_vexillus",
			"stage_name": "Senator Marcus Vexillus", "stage_name_cs": "Senátor Marcus Vexillus",
			"subtitle_en": "Forty-Second Zoning Writ", "subtitle_cs": "Dvaačtyřicátý výnos o zónách",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_RIM_VEXILLUS", "npc_personality": "BUREAUCRAT_FILIBUSTER", "ai_strategy": "defensive",
			"legacy_stage_idx": 0, "music_tier": "pact",
			"encounter_rule": "SENATE_FILIBUSTER", "boss_mod": "SENATE_FILIBUSTER",
			"boss_desc": "Solo number cards trigger -35% filing tariff; 2+ card combos shatter red tape.",
			"boss_desc_cs": "Sólo číselné karty platí daň -35 %; komba 2+ karet prorazí obstrukci.",
			"objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.00, "gold": 80,
			"reward_en": "80 Fl + Curia Rep + Lore 06", "reward_cs": "80 Fl + Rep. Kurie + Tradice 06",
			"narrative_en": "Defeat the endless procedural filibuster of Senator Marcus Vexillus.",
			"narrative_cs": "Přelsti nekonečnou senátní obstrukci senátora Marka Vexilla.",
			"map_uv": Vector2(0.26, 0.44), "env_preset": "rim_curia",
		},
		{
			"encounter_idx": 3, "id": "RIM_04_CARTHAGO", "era_id": "rim",
			"city_id": "carthago", "city_name": "Ludus of Capua", "city_name_cs": "Aréna v Capui",
			"char_id": "crixus", "char_25d_id": "rim_crixus",
			"stage_name": "Crixus, Arena Champion", "stage_name_cs": "Crixus, Šampion arény",
			"subtitle_en": "Blood-Sand Training Pit", "subtitle_cs": "Gladiátorská aréna",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "era",
			"encounter_rule": "IRON_WALL", "boss_mod": "IRON_WALL", "ai_strategy": "aggressive",
			"boss_desc": "Crixus opens with +15 Score lead; strike hard with Hearts & Shields.",
			"boss_desc_cs": "Crixus začíná s náskokem +15 b.; udeř Srdci a Štíty.",
			"objective_type": "SCORE_RACE", "target_mult": 0.94, "gold": 32,
			"reward_en": "32 Fl + Laurel + Iron Chain", "reward_cs": "32 Fl + Vavřín + Řetěz",
			"narrative_en": "Step onto scarred amphitheater sands against undefeated champion Crixus.",
			"narrative_cs": "Vstup na zkrvavený písek amfiteátru proti neporaženému Crixovi.",
			"map_uv": Vector2(0.36, 0.66), "env_preset": "rim_arena",
		},
		{
			"encounter_idx": 4, "id": "RIM_05_POMPEII", "era_id": "rim",
			"city_id": "pompeii_villa", "city_name": "Pompeii Villa", "city_name_cs": "Vila v Pompejích",
			"char_id": "crixus", "char_25d_id": "rim_crixus",
			"stage_name": "Crixus, Ember Challenger", "stage_name_cs": "Crixus, Vyzývatel popela",
			"subtitle_en": "Shadow of Vesuvius", "subtitle_cs": "Ve stínu Vesuvu",
			"encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "pact",
			"encounter_rule": "ASH_COUNTDOWN", "boss_mod": "ASH_COUNTDOWN", "ai_strategy": "aggressive",
			"boss_desc": "Volcanic ash empowers +15%/round before scorching HP in late rounds.",
			"boss_desc_cs": "Sopečný popel přidává +15 % za kolo, od 5. kola pálí oba hráče.",
			"objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.04, "gold": 55,
			"reward_en": "55 Fl + Ash Temper", "reward_cs": "55 Fl + Popelavá kalba",
			"narrative_en": "Outlast volcanic ashfall across marble peristyle gardens at Pompeii.",
			"narrative_cs": "Přečkej spád popela v mramorovém peristylu pompejské vily.",
			"map_uv": Vector2(0.42, 0.72), "env_preset": "rim_pompeii",
		},
		{
			"encounter_idx": 5, "id": "RIM_06_HYPOCAUST", "era_id": "rim",
			"city_id": "hypocaust", "city_name": "Ember Hypocaust", "city_name_cs": "Žhavé hypokaustum",
			"char_id": "exp_vexillus", "char_25d_id": "exp_vexillus",
			"stage_name": "Ash Praetorian", "stage_name_cs": "Popelavý pretorián",
			"subtitle_en": "Steam-Inversion Vault Trial", "subtitle_cs": "Zkouška obrácené páry",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_RIM_ASH", "npc_personality": "BUREAUCRAT_FILIBUSTER", "ai_strategy": "strategic",
			"legacy_stage_idx": 1, "music_tier": "trial",
			"encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE",
			"boss_desc": "Steam pressure inverts ranks (7s score 20, Aces score 7)! Land 2+ combos under the bath vaults.",
			"boss_desc_cs": "Pára v hypokaustu obrací hodnoty (7 dává 20 b., Eso jen 7)! Zahraj 2+ komba pod klenbami lázní.",
			"objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.10, "gold": 85,
			"reward_en": "85 Fl + Curia Rep + Lore 09", "reward_cs": "85 Fl + Rep. Kurie + Tradice 09",
			"narrative_en": "Accept an Iron Curia endurance trial beneath heated bath vaults.",
			"narrative_cs": "Přijmi zkoušku vytrvalosti pod vyhřátými klenbami římských lázní.",
			"map_uv": Vector2(0.60, 0.56), "env_preset": "rim_pompeii",
		},
		{
			"encounter_idx": 6, "id": "RIM_07_LONDINIUM", "era_id": "rim",
			"city_id": "londinium", "city_name": "Londinium", "city_name_cs": "Londinium",
			"char_id": "cassius", "char_25d_id": "rim_cassius",
			"stage_name": "Centurion Cassius", "stage_name_cs": "Centurion Cassius",
			"subtitle_en": "Thames Shield Wall", "subtitle_cs": "Štítová hradba nad Temží",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "era",
			"encounter_rule": "TESTUDO_PHALANX", "boss_mod": "TESTUDO_PHALANX", "ai_strategy": "defensive",
			"boss_desc": "Shield Wall penalizes solo plays (-20%); break Testudo with 3+ Combos or Knights (+25)!",
			"boss_desc_cs": "Želví formace oslabuje sólo (-20 %); proraz 3+ komby nebo Rytíři (+25)!",
			"objective_type": "SCORE_RACE", "target_mult": 1.12, "gold": 42,
			"reward_en": "42 Fl + Magnet + Royal Relic", "reward_cs": "42 Fl + Magnet + Královská relikvie",
			"narrative_en": "Break the interlocked iron shields guarding Rome's northern foggy garrison.",
			"narrative_cs": "Prolom železnou želví formaci severní římské posádky.",
			"map_uv": Vector2(0.66, 0.30), "env_preset": "rim_pompeii",
		},
		{
			"encounter_idx": 7, "id": "RIM_08_HADRIAN", "era_id": "rim",
			"city_id": "hadrians_wall", "city_name": "Hadrian's Wall", "city_name_cs": "Hadriánův val",
			"char_id": "cassius", "char_25d_id": "rim_cassius",
			"stage_name": "Cassius, Frontier Tribune", "stage_name_cs": "Cassius, Tribun hranic",
			"subtitle_en": "Rain-Swept Stone Rampart", "subtitle_cs": "Deštěm smáčený hraniční val",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "trial",
			"encounter_rule": "BOSPORUS_TOLL", "boss_mod": "BOSPORUS_TOLL", "ai_strategy": "defensive",
			"boss_desc": "Frontier Sprint: rotate suits to slip past Cassius and empty your hand first.",
			"boss_desc_cs": "Hraniční závod: střídej barvy a vyprázdni ruku dřív než Cassius.",
			"objective_type": "EMPTY_HAND_FIRST", "target_mult": 1.15, "gold": 52,
			"reward_en": "52 Fl + Frontier Token", "reward_cs": "52 Fl + Pohraniční pečeť",
			"narrative_en": "Race pure shedding speed along the misty northern watchtowers.",
			"narrative_cs": "Závod čistého Prší na mlhavých strážních věžích severu.",
			"map_uv": Vector2(0.74, 0.24), "env_preset": "rim_pompeii",
		},
		{
			"encounter_idx": 8, "id": "RIM_09_RUBICON", "era_id": "rim",
			"city_id": "rubicon_ford", "city_name": "Rubicon Ford", "city_name_cs": "Brod Rubikonu",
			"char_id": "belisarius_guard", "char_25d_id": "rim_flavius",
			"stage_name": "Flavius, Tenth Legion Envoy", "stage_name_cs": "Flavius, Vyslanec X. legie",
			"subtitle_en": "Alea Iacta Est", "subtitle_cs": "Kostky jsou vrženy",
			"encounter_type": "ELITE", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "elite",
			"encounter_rule": "SENATE_FILIBUSTER", "boss_mod": "SENATE_FILIBUSTER", "ai_strategy": "aggressive",
			"boss_desc": "Die is cast: execute 3 combos to ford the river in defiance of the Senate.",
			"boss_desc_cs": "Kostky jsou vrženy: zahraj 3 komba pro přechod Rubikonu.",
			"objective_type": "COMBO_CONTRACT", "target_combos": 3, "target_mult": 1.24, "gold": 68,
			"reward_en": "68 Fl + Legionary Standard", "reward_cs": "68 Fl + Standarta legie",
			"narrative_en": "Cross the fateful shallow river standing between the frontier and Rome itself.",
			"narrative_cs": "Překroč osudový brod, za nímž už nelze couvnout před samotným Římem.",
			"map_uv": Vector2(0.81, 0.44), "env_preset": "rim_curia",
		},
		{
			"encounter_idx": 9, "id": "RIM_10_ROMA_BOSS", "era_id": "rim",
			"city_id": "roma", "city_name": "Curia Alba — Roma", "city_name_cs": "Curia Alba — Řím",
			"char_id": "julius_caesar", "char_25d_id": "rim_caesar",
			"stage_name": "Gaius Julius Caesar (BOSS)", "stage_name_cs": "Gaius Julius Caesar (BOSS)",
			"subtitle_en": "Second Seal Forum", "subtitle_cs": "Fórum Druhé pečeti",
			"encounter_type": "BOSS", "is_boss": true, "is_optional": false,
			"legacy_stage_idx": 3, "music_tier": "boss",
			"encounter_rule": "CAESAR_TRIBUTE", "boss_mod": "CAESAR_TRIBUTE", "ai_strategy": "boss",
			"boss_desc": "Solo plays grant Caesar +4 pts; Combos strike +25! Phase II seals wild Queens.",
			"boss_desc_cs": "Sólo karta dá Caesarovi +4 b.; komba +25 b.! Fáze II blokuje Svršky.",
			"objective_type": "SCORE_RACE", "target_mult": 1.25, "gold": 110,
			"reward_en": "110 Fl + Aquila + Second Seal", "reward_cs": "110 Fl + Orel + Druhá pečeť",
			"narrative_en": "Confront Julius Caesar inside the marble Curia Alba and break the Second Seal.",
			"narrative_cs": "Utkej se s Juliem Caesarem v mramorové kurii a zlom Druhou pečeť.",
			"map_uv": Vector2(0.88, 0.48), "env_preset": "rim_curia",
		},
	],

	"stredovek": [
		{
			"encounter_idx": 0, "id": "STR_01_PARIS", "era_id": "stredovek",
			"city_id": "paris", "city_name": "Paris", "city_name_cs": "Paříž",
			"char_id": "bohus", "char_25d_id": "stredovek_bohus",
			"stage_name": "Chevalier d'Orléans", "stage_name_cs": "Rytíř z Orléansu",
			"subtitle_en": "Lists of the Seine Pavilion", "subtitle_cs": "Kolbiště nad Seinou",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "era",
			"encounter_rule": "TOURNEY_CHIVALRY", "boss_mod": "TOURNEY_CHIVALRY", "ai_strategy": "strategic",
			"boss_desc": "Court cards shine (+14 Honor pts) and Jacks build Shields; avoid solo 7s.",
			"boss_desc_cs": "Dvorní karty září (+14 b.) a Spodci kujou štíty; nehraj sólo sedmy.",
			"objective_type": "SCORE_RACE", "target_mult": 0.78, "gold": 26,
			"reward_en": "26 Fl + Gambler Card", "reward_cs": "26 Fl + Karta Hazardér",
			"narrative_en": "Open the Crown Road beneath silk pavilion banners on the banks of the Seine.",
			"narrative_cs": "Zahaj Královskou cestu pod turnajovými korouhvemi nad Seinou.",
			"map_uv": Vector2(0.18, 0.44), "env_preset": "stredovek_paris",
		},
		{
			"encounter_idx": 1, "id": "STR_02_NUREMBERG", "era_id": "stredovek",
			"city_id": "nuremberg", "city_name": "Nuremberg Road", "city_name_cs": "Norimberská brána",
			"char_id": "bohus", "char_25d_id": "stredovek_bohus",
			"stage_name": "Bohus, Imperial Tollmaster", "stage_name_cs": "Bohuš, Celní rytíř",
			"subtitle_en": "Free City Caravan Gate", "subtitle_cs": "Říšská celnice kupců",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "trial",
			"encounter_rule": "BOSPORUS_TOLL", "boss_mod": "BOSPORUS_TOLL", "ai_strategy": "strategic",
			"boss_desc": "Rotate suits each turn along the Free City road for +6 Fl & +18 pts rebates.",
			"boss_desc_cs": "Střídej barvy na říšské cestě pro bonus +6 Fl a +18 bodů.",
			"objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.88, "gold": 40,
			"reward_en": "40 Fl + Bohemian Rep +10", "reward_cs": "40 Fl + Reputace +10",
			"narrative_en": "Escort Bohemian silver wagons past imperial knights demanding tribute.",
			"narrative_cs": "Proveď české kupecké vozy přes říšské celní brány k východu.",
			"map_uv": Vector2(0.38, 0.34), "env_preset": "stredovek_paris",
		},
		{
			"encounter_idx": 2, "id": "STR_03_BARNABAS", "era_id": "stredovek",
			"city_id": "golden_goose", "city_name": "Golden Goose House", "city_name_cs": "Dům Zlaté husy",
			"char_id": "exp_barnabas", "char_25d_id": "exp_barnabas",
			"stage_name": "Lord Barnabáš", "stage_name_cs": "Pan Barnabáš",
			"subtitle_en": "Seven Cloaks & Velvet Cash", "subtitle_cs": "Sedm plášťů a sametová hotovost",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_STREDOVEK_BARNABAS", "npc_personality": "WEALTHY_BARON",
			"legacy_stage_idx": 0, "music_tier": "pact",
			"encounter_rule": "FLORIN_BUYOUT", "boss_mod": "FLORIN_BUYOUT", "ai_strategy": "defensive",
			"boss_desc": "Use Live Bribe to strip Barnabáš's velvet shields—or win cleanly without bribery!",
			"boss_desc_cs": "Uplať jeho stráž nebo vyhraj čestně bez úplatku pro zvláštní titul!",
			"objective_type": "GOLD_WAGER", "target_gold": 60, "target_mult": 1.15, "gold": 120,
			"reward_en": "120 Fl + Guild Rep + Lore 12", "reward_cs": "120 Fl + Cech + Tradice 12",
			"narrative_en": "A velvet-cloaked magnate turns every hand into a lavish test of Florins vs honor.",
			"narrative_cs": "Rozmařilý magnát zkouší, zda si vítězství koupíš nebo vydobudeš mečem.",
			"map_uv": Vector2(0.30, 0.62), "env_preset": "stredovek_venice",
		},
		{
			"encounter_idx": 3, "id": "STR_04_VENICE", "era_id": "stredovek",
			"city_id": "venice", "city_name": "Venice", "city_name_cs": "Benátky",
			"char_id": "venetian_doge", "char_25d_id": "stredovek_enrico",
			"stage_name": "Enrico, Masked Doge", "stage_name_cs": "Enrico, Maskovaný kupec",
			"subtitle_en": "Grand Canal Counting House", "subtitle_cs": "Směnárna u Velkého kanálu",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "era",
			"encounter_rule": "IRON_JOUST", "boss_mod": "IRON_JOUST", "ai_strategy": "defensive",
			"boss_desc": "Sevens, Combos & Power Cards earn +20 Bonus (-1 on weak solo plays).",
			"boss_desc_cs": "Sedmy, komba a Mocné karty +20 b. (slabé sólo -1 b.).",
			"objective_type": "SCORE_RACE", "target_mult": 0.94, "gold": 36,
			"reward_en": "36 Fl + Seven Grimoire + Censer", "reward_cs": "36 Fl + Grimoár + Kadidelnice",
			"narrative_en": "Beneath gilded plague masks and canal lanterns, Enrico weighs secrets for gold.",
			"narrative_cs": "Pod pozlacenou benátskou maskou váží Enrico tajemství a zlaťáky.",
			"map_uv": Vector2(0.56, 0.80), "env_preset": "stredovek_venice",
		},
		{
			"encounter_idx": 4, "id": "STR_05_DANUBE", "era_id": "stredovek",
			"city_id": "danube_inn", "city_name": "Danube Hospice", "city_name_cs": "Dunajský hostinec",
			"char_id": "venetian_doge", "char_25d_id": "stredovek_enrico",
			"stage_name": "Enrico, Pilgrim Apothecary", "stage_name_cs": "Enrico, Poutní lékárník",
			"subtitle_en": "Moonlit Fog Crossing", "subtitle_cs": "Mlžný přívoz přes Dunaj",
			"encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "pact",
			"encounter_rule": "DOUBLE_WAGER_STAKES", "boss_mod": "DOUBLE_WAGER_STAKES", "ai_strategy": "unpredictable",
			"boss_desc": "Aces and Eights mint +15 Fl windfalls at the wayside pilgrim tavern.",
			"boss_desc_cs": "Esa a osmičky sypou +15 Fl za dunajským stolem.",
			"objective_type": "GOLD_WAGER", "target_gold": 75, "target_mult": 1.06, "gold": 62,
			"reward_en": "62 Fl + Guild Infusion", "reward_cs": "62 Fl + Cechovní infuze",
			"narrative_en": "Share salted trout and high-stakes deals with masked travelers heading north.",
			"narrative_cs": "Poděl se o sázky s maskovanými poutníky na cestě ke Zlaté Praze.",
			"map_uv": Vector2(0.76, 0.72), "env_preset": "stredovek_prague",
		},
		{
			"encounter_idx": 5, "id": "STR_06_ZDISLAVA", "era_id": "stredovek",
			"city_id": "kutna_alembic", "city_name": "Kutná Hora Loft", "city_name_cs": "Křivule Kutné Hory",
			"char_id": "exp_zdislava", "char_25d_id": "exp_zdislava",
			"stage_name": "Lady Zdislava", "stage_name_cs": "Paní Zdislava",
			"subtitle_en": "Alembic of Shifting Ink", "subtitle_cs": "Křivule proměnlivého inkoustu",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_STREDOVEK_ZDISLAVA", "npc_personality": "ALCHEMIST_SAVANT",
			"legacy_stage_idx": 1, "music_tier": "pact",
			"encounter_rule": "ALCHEMIST_TRANSMUTE", "boss_mod": "ALCHEMIST_TRANSMUTE", "ai_strategy": "unpredictable",
			"boss_desc": "Every 2 rounds the table suit transmutes clockwise along Zdislava's catalyst.",
			"boss_desc_cs": "Každá 2 kola se barva protočí podle Zdislavina katalyzátoru.",
			"objective_type": "SCORE_RACE", "target_mult": 1.12, "gold": 95,
			"reward_en": "95 Fl + Guild Rep + Lore 13", "reward_cs": "95 Fl + Cech + Tradice 13",
			"narrative_en": "An alchemist patron tests shifting pigment formulas in silver-rich Kutná Hora.",
			"narrative_cs": "Vzdělaná alchymistka zkouší proměnlivý inkoust v hornické Kutné Hoře.",
			"map_uv": Vector2(0.84, 0.44), "env_preset": "stredovek_kutna",
		},
		{
			"encounter_idx": 6, "id": "STR_07_VIENNA", "era_id": "stredovek",
			"city_id": "vienna", "city_name": "Vienna", "city_name_cs": "Vídeň",
			"char_id": "jindrich", "char_25d_id": "stredovek_jindrich",
			"stage_name": "Sir Henry of Lipá", "stage_name_cs": "Pan Jindřich z Lipé",
			"subtitle_en": "Imperial Marshal's Hall", "subtitle_cs": "Sněmovní síň maršálka",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "era",
			"encounter_rule": "GUILD_CHARTER", "boss_mod": "GUILD_CHARTER", "ai_strategy": "strategic",
			"boss_desc": "Class cards & Combos gain +14 pts & +4g; repeating same suit solo costs -6!",
			"boss_desc_cs": "Třídní karty & komba +14 b. & +4g; stejná barva sólo -6 b.!",
			"objective_type": "SCORE_RACE", "target_mult": 1.12, "gold": 48,
			"reward_en": "48 Fl + Mirror + Hollow Mask", "reward_cs": "48 Fl + Zrcadlo + Maska",
			"narrative_en": "Outmaneuver Bohemia's sharpest political strategist across the Danube.",
			"narrative_cs": "Přelsti nejobratnějšího českého diplomata v císařské Vídni.",
			"map_uv": Vector2(0.84, 0.58), "env_preset": "stredovek_kutna",
		},
		{
			"encounter_idx": 7, "id": "STR_08_KARLSTEJN", "era_id": "stredovek",
			"city_id": "karlstejn", "city_name": "Karlštejn Chapel", "city_name_cs": "Kaple Karlštejna",
			"char_id": "exp_zdislava", "char_25d_id": "exp_zdislava",
			"stage_name": "Lady Zdislava (Lists Patron)", "stage_name_cs": "Paní Zdislava (Patronka)",
			"subtitle_en": "Painted Scaffolding of 1357", "subtitle_cs": "Lešení kaple sv. Kříže",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"contract_id": "SIDE_STREDOVEK_KARLSTEJN_HONOR", "npc_personality": "ALCHEMIST_SAVANT",
			"legacy_stage_idx": 2, "music_tier": "trial",
			"encounter_rule": "TOURNEY_CHIVALRY", "boss_mod": "TOURNEY_CHIVALRY", "ai_strategy": "strategic",
			"boss_desc": "Court Honor (+14) + Jack Shields; complete 2 Combos beneath Theodoric's scaffolding.",
			"boss_desc_cs": "Dvorní čest (+14) + štíty Spodků; zahraj 2 komba pod klenbou kaple.",
			"objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.15, "gold": 115,
			"reward_en": "115 Fl + Guild Rep + Lore 14", "reward_cs": "115 Fl + Cech + Tradice 14",
			"narrative_en": "Discover Magister Theodoric's earliest panel sketches high on Karlštejn's planks.",
			"narrative_cs": "Objev nejstarší Theodorikovy skici vysoko na dřevěném lešení Karlštejna.",
			"map_uv": Vector2(0.56, 0.22), "env_preset": "stredovek_prague",
		},
		{
			"encounter_idx": 8, "id": "STR_09_VYSEHRAD", "era_id": "stredovek",
			"city_id": "vysehrad", "city_name": "Vyšehrad Gate", "city_name_cs": "Brána Vyšehradu",
			"char_id": "jindrich", "char_25d_id": "stredovek_jindrich",
			"stage_name": "Marshal Jindřich, Gatekeeper", "stage_name_cs": "Maršálek Jindřich",
			"subtitle_en": "Vltava Rock Bastion", "subtitle_cs": "Skála nad Vltavou",
			"encounter_type": "ELITE", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "elite",
			"encounter_rule": "IRON_WALL", "boss_mod": "IRON_WALL", "ai_strategy": "aggressive",
			"boss_desc": "Marshal starts +15 ahead behind royal shields—shatter his lead with multi-card chains.",
			"boss_desc_cs": "Maršálek má náskok +15 b. a královské štíty — proraz je komby.",
			"objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.24, "gold": 78,
			"reward_en": "78 Fl + Royal Assay Seal", "reward_cs": "78 Fl + Královská pečeť",
			"narrative_en": "Clear the final bridgehead guarding Prague Castle and the Bohemian Crown.",
			"narrative_cs": "Prolom poslední hlídku na cestě ke Královskému hradu v Praze.",
			"map_uv": Vector2(0.56, 0.48), "env_preset": "stredovek_prague",
		},
		{
			"encounter_idx": 9, "id": "STR_10_PRAGUE_BOSS", "era_id": "stredovek",
			"city_id": "prague", "city_name": "Prague Royal Vault", "city_name_cs": "Praha — Královská komora",
			"char_id": "charles_iv", "char_25d_id": "stredovek_karel",
			"stage_name": "King Charles IV (BOSS)", "stage_name_cs": "Král Karel IV. (BOSS)",
			"subtitle_en": "Third Seal Assay — Golden Prague", "subtitle_cs": "Mincovní komora Třetí pečeti",
			"encounter_type": "BOSS", "is_boss": true, "is_optional": false,
			"legacy_stage_idx": 3, "music_tier": "boss",
			"encounter_rule": "CROWN_DECREE", "boss_mod": "CROWN_DECREE", "ai_strategy": "boss",
			"boss_desc": "Royal Court cards earn +4 unless shielded; Charles fortifies every 3 turns.",
			"boss_desc_cs": "Královy figury berou +4 b., pokud nemáš Štít; posiluje obranu.",
			"objective_type": "SCORE_RACE", "target_mult": 1.35, "gold": 120,
			"reward_en": "120 Fl + Crown & Golem + 3rd Seal", "reward_cs": "120 Fl + Koruna & Golem + 3. pečeť",
			"narrative_en": "Match wits with the Emperor beneath Charles Bridge lanterns to claim the Third Seal.",
			"narrative_cs": "Postav se císaři Karlu IV. o Třetí pečeť a klíč k Theodorikově dílně.",
			"map_uv": Vector2(0.71, 0.28), "env_preset": "stredovek_prague",
		},
	],

	"objavy": [
		{
			"encounter_idx": 0, "id": "OBJ_01_QUEEN_ANNE", "era_id": "objavy",
			"city_id": "queen_annes_revenge", "city_name": "Queen Anne's Revenge", "city_name_cs": "Pomsta královny Anny",
			"char_id": "calico_jack", "char_25d_id": "objavy_calico",
			"stage_name": "Calico Jack, Quartermaster", "stage_name_cs": "Calico Jack, Kormidelník",
			"subtitle_en": "Gun-Deck Broadside", "subtitle_cs": "Dělová paluba",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "era",
			"encounter_rule": "POWDER_KEG_FUSE", "boss_mod": "POWDER_KEG_FUSE", "ai_strategy": "aggressive",
			"boss_desc": "Count played cards: every 5th card detonates the Powder Keg (+28 pts & break shield).",
			"boss_desc_cs": "Každá 5. odehraná karta odpálí soudek prachu (+28 b. & zničí štít).",
			"objective_type": "SCORE_RACE", "target_mult": 0.78, "gold": 30,
			"reward_en": "30 Fl + Thunder Strike Card", "reward_cs": "30 Fl + Úder blesku",
			"narrative_en": "Board Calico Jack's flagship amidst smoking cannon barrels and salt spray.",
			"narrative_cs": "Vstup na palubu Pomsty královny Anny mezi kouřem z děl.",
			"map_uv": Vector2(0.16, 0.56), "is_ship": true,
		},
		{
			"encounter_idx": 1, "id": "OBJ_02_NASSAU", "era_id": "objavy",
			"city_id": "nassau_shoal", "city_name": "Nassau Shoal", "city_name_cs": "Mělčina Nassau",
			"char_id": "calico_jack", "char_25d_id": "objavy_calico",
			"stage_name": "Calico Jack, Reef Pilot", "stage_name_cs": "Calico Jack, Lodivod útesů",
			"subtitle_en": "Reef Smuggler Sprint", "subtitle_cs": "Pašerácký závod na mělčině",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "trial",
			"encounter_rule": "SHED_FIRST", "boss_mod": "SHED_FIRST", "ai_strategy": "unpredictable",
			"boss_desc": "Forget high points—empty your hand first across coral reefs to slip past!",
			"boss_desc_cs": "Zbav se všech karet z ruky dřív než pirátský lodivod!",
			"objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.90, "gold": 46,
			"reward_en": "46 Fl + Brethren Rep +14", "reward_cs": "46 Fl + Reputace +14",
			"narrative_en": "Out-shed the Bahamian reef pilot before shallow tides pin your hull.",
			"narrative_cs": "Vysyp ruku na korálovém prahu dřív, než opadne příliv.",
			"map_uv": Vector2(0.26, 0.30), "is_ship": true,
		},
		{
			"encounter_idx": 2, "id": "OBJ_03_BARNACLE_BOB", "era_id": "objavy",
			"city_id": "herring_cove", "city_name": "Herring Hold Cove", "city_name_cs": "Zátoka slanečků",
			"char_id": "exp_barnacle_bob", "char_25d_id": "exp_barnacle_bob",
			"stage_name": "First Mate Barnacle Bob", "stage_name_cs": "První důstojník Barnacle Bob",
			"subtitle_en": "Pickled Herring Contraband Dash", "subtitle_cs": "Pašerácký závod Prší",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_OBJAVY_BOB", "npc_personality": "SMUGGLER_RACER",
			"legacy_stage_idx": 0, "music_tier": "pact",
			"encounter_rule": "SHED_FIRST", "boss_mod": "SHED_FIRST", "ai_strategy": "unpredictable",
			"boss_desc": "Pure Prší dash: dump your last card before Barnacle Bob unloads his herring!",
			"boss_desc_cs": "Čisté Prší: odhoď poslední kartu dřív než Bob vysype sud sleďů!",
			"objective_type": "EMPTY_HAND_FIRST", "target_mult": 1.00, "gold": 105,
			"reward_en": "105 Fl + Brethren Rep + Lore 17", "reward_cs": "105 Fl + Bratrstvo + Tradice 17",
			"narrative_en": "Race grumpy Quartermaster Barnacle Bob in a zero-frills shedding duel.",
			"narrative_cs": "Poraz morousého kormidelníka Boba v poctivém závodě o prázdnou ruku.",
			"map_uv": Vector2(0.32, 0.78), "is_ship": false,
		},
		{
			"encounter_idx": 3, "id": "OBJ_04_WHYDAH", "era_id": "objavy",
			"city_id": "whydah_gally", "city_name": "Whydah Gally", "city_name_cs": "Whydah Gally",
			"char_id": "bartholomew", "char_25d_id": "objavy_bartholomew",
			"stage_name": "Captain Black Sam", "stage_name_cs": "Kapitán Black Sam",
			"subtitle_en": "Gale Navigator's Quarterdeck", "subtitle_cs": "Paluba navigátora bouří",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "era",
			"encounter_rule": "SHIFTING_WINDS", "boss_mod": "SHIFTING_WINDS", "ai_strategy": "unpredictable",
			"boss_desc": "Squalls rotate the Active Suit every 3 turns on Black Sam's tempest helm.",
			"boss_desc_cs": "Mořská vichřice každé 3 tahy změní barvu na stole.",
			"objective_type": "SCORE_RACE", "target_mult": 0.94, "gold": 42,
			"reward_en": "42 Fl + Compass + Ash Glass", "reward_cs": "42 Fl + Kompas + Hodiny popela",
			"narrative_en": "Hold your nerve on the pitching deck of Captain Black Sam's treasure galley.",
			"narrative_cs": "Udrž balanc na houpající se palubě pokladové galéry Black Sama.",
			"map_uv": Vector2(0.45, 0.36), "is_ship": true,
		},
		{
			"encounter_idx": 4, "id": "OBJ_05_TORTUGA", "era_id": "objavy",
			"city_id": "tortuga_wharf", "city_name": "Tortuga Powder Wharf", "city_name_cs": "Molo v Tortuze",
			"char_id": "exp_barnacle_bob", "char_25d_id": "exp_barnacle_bob",
			"stage_name": "Barnacle Bob, Fuse Master", "stage_name_cs": "Barnacle Bob, Mistr rozbušek",
			"subtitle_en": "Five-Card Fuse & Cutlass Stake", "subtitle_cs": "Pětikartová rozbuška",
			"encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false,
			"contract_id": "SIDE_OBJAVY_POWDER_FUSE_WAGER", "npc_personality": "SMUGGLER_RACER",
			"legacy_stage_idx": 1, "music_tier": "pact",
			"encounter_rule": "POWDER_KEG_FUSE", "boss_mod": "POWDER_KEG_FUSE", "ai_strategy": "aggressive",
			"boss_desc": "Every 5th card detonates +28 pts; finish holding >= 95 Fl.",
			"boss_desc_cs": "Každá 5. karta vybuchne za +28 b.; vyhraj s alespoň 95 Fl.",
			"objective_type": "GOLD_WAGER", "target_gold": 95, "target_mult": 1.15, "gold": 125,
			"reward_en": "125 Fl + Brethren Rep +24", "reward_cs": "125 Fl + Bratrstvo +24",
			"narrative_en": "Stake Caribbean silver on Tortuga's lantern-lit powder quay.",
			"narrative_cs": "Vsaď karibské stříbro na prachovém molu přístavu Tortuga.",
			"map_uv": Vector2(0.44, 0.64), "is_ship": false,
		},
		{
			"encounter_idx": 5, "id": "OBJ_06_SQUALL", "era_id": "objavy",
			"city_id": "squall_nest", "city_name": "Hurricane Atoll", "city_name_cs": "Atol bouře",
			"char_id": "calico_jack", "char_25d_id": "objavy_calico",
			"stage_name": "Quartermaster Squall", "stage_name_cs": "Kormidelník Bouře",
			"subtitle_en": "Gale-Force Volley Pact", "subtitle_cs": "Bouřná smlouva salvy",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_OBJAVY_TEMPEST", "npc_personality": "SMUGGLER_RACER", "ai_strategy": "aggressive",
			"legacy_stage_idx": 1, "music_tier": "trial",
			"encounter_rule": "TEMPEST_COMBO_CONTRACT", "boss_mod": "TEMPEST_COMBO_CONTRACT",
			"boss_desc": "Multi-card volleys strike x1.35! Land 3 Combos to claim the Tempest Pact.",
			"boss_desc_cs": "Vícekartové salvy mají x1,35! Zahraj 3 komba a zvítěz.",
			"objective_type": "COMBO_CONTRACT", "target_combos": 3, "target_mult": 1.18, "gold": 110,
			"reward_en": "110 Fl + Brethren Rep + Lore 16", "reward_cs": "110 Fl + Bratrstvo + Tradice 16",
			"narrative_en": "Weather the eye of the Caribbean gale with synchronized card volleys.",
			"narrative_cs": "Propluj okem karibské vichřice s přesnými vícekartovými salvami.",
			"map_uv": Vector2(0.58, 0.22), "is_ship": false,
		},
		{
			"encounter_idx": 6, "id": "OBJ_07_HMS_PEARL", "era_id": "objavy",
			"city_id": "hms_pearl", "city_name": "HMS Pearl", "city_name_cs": "HMS Pearl",
			"char_id": "royal_admiral", "char_25d_id": "objavy_norrington",
			"stage_name": "Commodore Norrington", "stage_name_cs": "Komodor Norrington",
			"subtitle_en": "Royal Navy Man-o'-War", "subtitle_cs": "Křižník Královského loďstva",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "era",
			"encounter_rule": "BROADSIDE_SALVO", "boss_mod": "BROADSIDE_SALVO", "ai_strategy": "defensive",
			"boss_desc": "7s & Power Cards fire +16/-8 broadside; lone 8/9 cards suffer -4!",
			"boss_desc_cs": "Sedmy a Mocné karty pálí salvu +16/-8 b.; sólo 8/9 ztrácí -4 b.!",
			"objective_type": "SCORE_RACE", "target_mult": 1.12, "gold": 54,
			"reward_en": "54 Fl + Phoenix Card & Box", "reward_cs": "54 Fl + Karta a Truhla Fénixe",
			"narrative_en": "Exchange disciplined broadsides with the Admiralty's pride off Port Royal.",
			"narrative_cs": "Odvrať dělovou salvu vlajkové lodi britské admirality.",
			"map_uv": Vector2(0.62, 0.66), "is_ship": true,
		},
		{
			"encounter_idx": 7, "id": "OBJ_08_SARGASSO", "era_id": "objavy",
			"city_id": "sargasso_wreck", "city_name": "Sargasso Reef", "city_name_cs": "Útes Sargas",
			"char_id": "bartholomew", "char_25d_id": "objavy_bartholomew",
			"stage_name": "Black Sam, Ghost Pilot", "stage_name_cs": "Black Sam, Lodivod vraků",
			"subtitle_en": "Devil's Triangle Compass", "subtitle_cs": "Kompas Ďáblova trojúhelníku",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "trial",
			"encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE", "ai_strategy": "strategic",
			"boss_desc": "Reversed magnetic needle: 7s hit for 20 base chips while Aces score 7.",
			"boss_desc_cs": "Střelka je obrácená: sedmičky dávají 20 bodů, esa jen 7.",
			"objective_type": "SCORE_RACE", "target_mult": 1.18, "gold": 68,
			"reward_en": "68 Fl + Navigator Bounty", "reward_cs": "68 Fl + Odměna navigátora",
			"narrative_en": "Escape the Sargasso graveyard where spinning compass needles invert rank values.",
			"narrative_cs": "Vyvaž bláznivý kompas v pohřebišti vraků, kde se obracejí hodnoty.",
			"map_uv": Vector2(0.76, 0.78), "is_ship": false,
		},
		{
			"encounter_idx": 8, "id": "OBJ_09_FORT_CHARLES", "era_id": "objavy",
			"city_id": "fort_charles", "city_name": "Fort Charles", "city_name_cs": "Pevnost Charles",
			"char_id": "royal_admiral", "char_25d_id": "objavy_norrington",
			"stage_name": "Commodore Norrington, Admiral", "stage_name_cs": "Admirál Norrington",
			"subtitle_en": "Harbor Sea-Wall Blockade", "subtitle_cs": "Námořní blokáda pevnosti",
			"encounter_type": "ELITE", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "elite",
			"encounter_rule": "TESTUDO_PHALANX", "boss_mod": "TESTUDO_PHALANX", "ai_strategy": "defensive",
			"boss_desc": "Sea-wall guns cut solo cards by -20%; smash through with 3+ Combos or Knights!",
			"boss_desc_cs": "Děla pevnosti sráží sólo tahy o -20 %; proraz je Rytíři nebo 3+ komby!",
			"objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.26, "gold": 88,
			"reward_en": "88 Fl + Harbor Key", "reward_cs": "88 Fl + Klíč k přístavu",
			"narrative_en": "Breach Port Royal's coastal cannon bastion guarding the Fourth Seal.",
			"narrative_cs": "Proraz pobřežní baterii chránící vjezd do prokletého Port Royal.",
			"map_uv": Vector2(0.75, 0.25), "is_ship": false,
		},
		{
			"encounter_idx": 9, "id": "OBJ_10_PORT_ROYAL_BOSS", "era_id": "objavy",
			"city_id": "port_royal", "city_name": "Port Royal Citadel", "city_name_cs": "Citadela Port Royal",
			"char_id": "anne_bonny", "char_25d_id": "objavy_anne_bonny",
			"stage_name": "Pirate Queen Anne Bonny (BOSS)", "stage_name_cs": "Anne Bonny, Královna bouří (BOSS)",
			"subtitle_en": "Fourth Seal Reef — Davy's Locker", "subtitle_cs": "Útes Čtvrté pečeti",
			"encounter_type": "BOSS", "is_boss": true, "is_optional": false,
			"legacy_stage_idx": 3, "music_tier": "boss",
			"encounter_rule": "PLUNDER", "boss_mod": "PLUNDER", "ai_strategy": "boss",
			"boss_desc": "Anne's Aces and 7s raid 4 pts unless blocked by Shields! Phase II unleashes storm pressure.",
			"boss_desc_cs": "Annina Esa a 7 berou 4 b., pokud nemáš Štít! Fáze II zesílí bouři.",
			"objective_type": "SCORE_RACE", "target_mult": 1.35, "gold": 135,
			"reward_en": "135 Fl + Jester & Kraken + 4th Seal", "reward_cs": "135 Fl + Šašek & Kraken + 4. pečeť",
			"narrative_en": "Outduel the Tempest Queen atop Port Royal's lantern citadel for the Fourth Seal.",
			"narrative_cs": "Přemůžeš královnu bouří Anne Bonny a vyrveš jí Čtvrtou pečeť.",
			"map_uv": Vector2(0.84, 0.46), "is_ship": false,
		},
	],

	"vikings": [
		{
			"encounter_idx": 0, "id": "VIK_01_BERGEN_FJORD", "era_id": "vikings",
			"city_id": "bergen_fjord", "city_name": "Bergen Fjord", "city_name_cs": "Bergenský fjord",
			"char_id": "vikings_bjorn", "char_25d_id": "vikings_bjorn",
			"stage_name": "Bjorn the Ice-Oar", "stage_name_cs": "Bjorn Ledové veslo",
			"subtitle_en": "Frost-Bound Timber Quay", "subtitle_cs": "Mrazivé dřevěné molo",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "era",
			"encounter_rule": "FJORD_RAID_TIDE", "boss_mod": "FJORD_RAID_TIDE", "ai_strategy": "aggressive",
			"boss_desc": "2+ combo raids grant +22 pts & +5 Fl; lone low cards suffer -4 chill.",
			"boss_desc_cs": "Komba ze 2+ karet přidají +22 b. a +5 Fl; slabé sólo karty -4 b.",
			"objective_type": "SCORE_RACE", "target_mult": 0.80, "gold": 26,
			"reward_en": "26 Fl + Unlock Shield Card", "reward_cs": "26 Fl + Odemčení Štítu",
			"narrative_en": "Row through mist-choked granite cliffs where Bergen's watchman tests your combos.",
			"narrative_cs": "Propluj mlžným fjordem, kde strážce Bergenu prověří tvá komba.",
			"map_uv": Vector2(0.08, 0.56), "env_preset": "vikings_fjord",
		},
		{
			"encounter_idx": 1, "id": "VIK_02_SOGNE_CROSSING", "era_id": "vikings",
			"city_id": "sogne_crossing", "city_name": "Sogne Crossing", "city_name_cs": "Přechod Sogne",
			"char_id": "vikings_bjorn", "char_25d_id": "vikings_bjorn",
			"stage_name": "Bjorn, Fjord Ferryman", "stage_name_cs": "Bjorn, Převozník fjordu",
			"subtitle_en": "Steep Slate Channel", "subtitle_cs": "Strmá břidlicová úžina",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "trial",
			"encounter_rule": "SHED_FIRST", "boss_mod": "SHED_FIRST", "ai_strategy": "defensive",
			"boss_desc": "Empty your hand cleanly before the ice-oar closes the narrow strait.",
			"boss_desc_cs": "Vyprázdni ruku dřív, než převozník uzavře úžinu.",
			"objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.86, "gold": 32,
			"reward_en": "32 Fl + Fjord Passage", "reward_cs": "32 Fl + Průplav fjordem",
			"narrative_en": "Out-shed the veteran rower across glassy black northern water.",
			"narrative_cs": "Vyprázdni ruku rychleji než zkušený veslař nad temnou vodou.",
			"map_uv": Vector2(0.18, 0.50), "env_preset": "vikings_fjord",
		},
		{
			"encounter_idx": 2, "id": "VIK_03_SKALD_ERIK", "era_id": "vikings",
			"city_id": "skald_hall", "city_name": "Skald's Timber Hall", "city_name_cs": "Skaldova síň",
			"char_id": "vikings_skald_erik", "char_25d_id": "vikings_skald_erik",
			"stage_name": "Skald Erik the Boastful", "stage_name_cs": "Skald Erik Chlubný",
			"subtitle_en": "Double Pot Saga Wager", "subtitle_cs": "Sázka dvojité ságy",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"legacy_stage_idx": 0, "music_tier": "pact",
			"encounter_rule": "DOUBLE_WAGER_STAKES", "boss_mod": "DOUBLE_WAGER_STAKES", "ai_strategy": "unpredictable",
			"boss_desc": "Aces & Eights shower +15 Fl as Erik bets his bragging rights!",
			"boss_desc_cs": "Esa a osmičky nesou +15 Fl za každou chlubivou sloku!",
			"objective_type": "GOLD_WAGER", "target_gold": 60, "target_mult": 0.94, "gold": 68,
			"reward_en": "68 Fl + Skalds' Favor", "reward_cs": "68 Fl + Přízeň skaldů",
			"narrative_en": "Challenge a boasting hearth-poet who insists his rhymes beat iron Aces.",
			"narrative_cs": "Vyzvi chlubivého pěvce, který věří, že rým přebije železné eso.",
			"map_uv": Vector2(0.28, 0.62), "env_preset": "vikings_hall",
		},
		{
			"encounter_idx": 3, "id": "VIK_04_KATTEGAT_STRAIT", "era_id": "vikings",
			"city_id": "kattegat", "city_name": "Kattegat Strait", "city_name_cs": "Úžina Kattegat",
			"char_id": "vikings_ulf_berserker", "char_25d_id": "vikings_ulf_berserker",
			"stage_name": "Ulf Iron-Hide", "stage_name_cs": "Ulf Železná kůže",
			"subtitle_en": "Sea-Wolf Crossing", "subtitle_cs": "Průplav mořských vlků",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "era",
			"encounter_rule": "RUNESTONE_OATH", "boss_mod": "RUNESTONE_OATH", "ai_strategy": "aggressive",
			"boss_desc": "Odd rounds buff Leaves/7s (+16 & +1 Shield); even rounds surge Aces x1.25!",
			"boss_desc_cs": "Lichá kola posílí Zelené/7 (+16 a +1 Štít); sudá Esa x1,25!",
			"objective_type": "SCORE_RACE", "target_mult": 0.96, "gold": 36,
			"reward_en": "36 Fl + Viking Sunstone Relic", "reward_cs": "36 Fl + Sluneční kámen",
			"narrative_en": "Clash against the shield-wall raider guarding the Danish narrows.",
			"narrative_cs": "Střetni se s nájezdníkem střežícím dánskou úžinu.",
			"map_uv": Vector2(0.38, 0.44), "env_preset": "vikings_fjord",
		},
		{
			"encounter_idx": 4, "id": "VIK_05_RUNESTONE_THING", "era_id": "vikings",
			"city_id": "runestone_thing", "city_name": "Runestone Thing", "city_name_cs": "Sněm u runového kamene",
			"char_id": "vikings_skald_erik", "char_25d_id": "vikings_skald_erik",
			"stage_name": "Erik, Law-Speaker", "stage_name_cs": "Erik, Řečník práva",
			"subtitle_en": "Shifting Winds of the Althing", "subtitle_cs": "Proměnlivý vítr sněmu",
			"encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "pact",
			"encounter_rule": "ALCHEMIST_TRANSMUTE", "boss_mod": "ALCHEMIST_TRANSMUTE", "ai_strategy": "unpredictable",
			"boss_desc": "Northern squalls rotate the ruling suit clockwise every 2 rounds.",
			"boss_desc_cs": "Severní vítr otočí vládnoucí barvu každá 2 kola.",
			"objective_type": "SCORE_RACE", "target_mult": 1.04, "gold": 48,
			"reward_en": "48 Fl + Law-Ring Token", "reward_cs": "48 Fl + Pečeť sněmu",
			"narrative_en": "Respect the standing stone oath as winds rewrite the active suit.",
			"narrative_cs": "Cti přísahu u stojících kamenů, zatímco vítr mění barvu stolu.",
			"map_uv": Vector2(0.48, 0.54), "env_preset": "vikings_hall",
		},
		{
			"encounter_idx": 5, "id": "VIK_06_VAELEN_FOG", "era_id": "vikings",
			"city_id": "fog_anchorage", "city_name": "Salt-Fog Anchorage", "city_name_cs": "Mlžné kotviště",
			"char_id": "exp_vaelen", "char_25d_id": "exp_vaelen",
			"stage_name": "Auditor Vaelen", "stage_name_cs": "Auditor Vaelen",
			"subtitle_en": "North Sea Debt Tariff", "subtitle_cs": "Daň z dluhu Severního moře",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"npc_personality": "UNINVITED_TAXMAN", "ai_strategy": "strategic",
			"legacy_stage_idx": 1, "music_tier": "trial",
			"encounter_rule": "AUDITOR_INTEREST_TAX", "boss_mod": "AUDITOR_INTEREST_TAX",
			"boss_desc": "Holding >5 cards incurs -6 Fl compounding interest every round!",
			"boss_desc_cs": "Více než 5 karet na ruce spouští úrok -6 Fl za kolo!",
			"objective_type": "SCORE_RACE", "target_mult": 1.12, "gold": 80,
			"reward_en": "80 Fl + Ledger Margin Note", "reward_cs": "80 Fl + Poznámka z Knihy",
			"narrative_en": "Even through sleet and longship spray, Auditor Vaelen finds your table.",
			"narrative_cs": "I skrz déšť a tříšť vln si auditor Vaelen najde tvůj stůl.",
			"map_uv": Vector2(0.58, 0.60), "env_preset": "vikings_fjord",
		},
		{
			"encounter_idx": 6, "id": "VIK_07_LINDISFARNE", "era_id": "vikings",
			"city_id": "lindisfarne", "city_name": "Lindisfarne Shore", "city_name_cs": "Břehy Lindisfarne",
			"char_id": "vikings_ulf_berserker", "char_25d_id": "vikings_ulf_berserker",
			"stage_name": "Ulf, Dawn Raider", "stage_name_cs": "Ulf, Nájezdník úsvitu",
			"subtitle_en": "Storm Volley Trial", "subtitle_cs": "Bouřná salva přílivu",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "era",
			"encounter_rule": "TEMPEST_COMBO_CONTRACT", "boss_mod": "TEMPEST_COMBO_CONTRACT", "ai_strategy": "aggressive",
			"boss_desc": "Land 2+ matching cards in one volley for x1.35 gale multiplier!",
			"boss_desc_cs": "Zahraj 2+ karet najednou pro násobitel bouře x1,35!",
			"objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.15, "gold": 44,
			"reward_en": "44 Fl + Storm Card Unlock", "reward_cs": "44 Fl + Odemčení Bouře",
			"narrative_en": "Weather the squall off the tidal abbey with tight multi-card combos.",
			"narrative_cs": "Přestůj bouři u přílivového opatství pomocí přesných komb.",
			"map_uv": Vector2(0.68, 0.42), "env_preset": "vikings_fjord",
		},
		{
			"encounter_idx": 7, "id": "VIK_08_ORKNEY_GALE", "era_id": "vikings",
			"city_id": "orkney_gale", "city_name": "Orkney Standing Stones", "city_name_cs": "Kameny Orkneje",
			"char_id": "vikings_bjorn", "char_25d_id": "vikings_bjorn",
			"stage_name": "Bjorn, Gale-Watcher", "stage_name_cs": "Bjorn, Strážce větrů",
			"subtitle_en": "Inverted Tide Marks", "subtitle_cs": "Obrácená síla znaků",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "trial",
			"encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE", "ai_strategy": "strategic",
			"boss_desc": "Inverted ranks: 7s strike for 20 base chips while Aces score only 7!",
			"boss_desc_cs": "Obrácené hodnoty: 7 dává 20 bodů, Eso jen 7!",
			"objective_type": "SCORE_RACE", "target_mult": 1.22, "gold": 56,
			"reward_en": "56 Fl + Runic Charm", "reward_cs": "56 Fl + Runový amulet",
			"narrative_en": "Beneath wind-carved monoliths, humble marks turn mighty.",
			"narrative_cs": "Pod větrem ošlehanými monolity sílí nízké karty.",
			"map_uv": Vector2(0.76, 0.48), "env_preset": "vikings_hall",
		},
		{
			"encounter_idx": 8, "id": "VIK_09_DRAKKAR_WATCH", "era_id": "vikings",
			"city_id": "drakkar_watch", "city_name": "Drakkar Beacon Cliff", "city_name_cs": "Majákový útes drakkarů",
			"char_id": "vikings_ulf_berserker", "char_25d_id": "vikings_ulf_berserker",
			"stage_name": "Ulf, Hearth-Guard", "stage_name_cs": "Ulf, Strážce krbu",
			"subtitle_en": "Last Watch Before Nidaros", "subtitle_cs": "Poslední hlídka před Nidarosem",
			"encounter_type": "ELITE", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "elite",
			"encounter_rule": "ASH_COUNTDOWN", "boss_mod": "ASH_COUNTDOWN", "ai_strategy": "aggressive",
			"boss_desc": "Each round surges +15%, but past Round 5 the beacon scorches 2 HP!",
			"boss_desc_cs": "Každé kolo +15 %, po 5. kole oheň pálí oba hráče za 2 HP!",
			"objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.28, "gold": 68,
			"reward_en": "68 Fl + Jarl's Signal Horn", "reward_cs": "68 Fl + Jarlův roh",
			"narrative_en": "Break the cliffside bonfire guard to enter Jarl Astrid's timber hall.",
			"narrative_cs": "Proraz stráž u ohňového útesu a vstup do síně Jarla Astrid.",
			"map_uv": Vector2(0.84, 0.40), "env_preset": "vikings_hall",
		},
		{
			"encounter_idx": 9, "id": "VIK_10_NIDAROS_BOSS", "era_id": "vikings",
			"city_id": "nidaros", "city_name": "Nidaros Mead-Hall", "city_name_cs": "Hodovní síň Nidaros",
			"char_id": "vikings_astrid_jarl", "char_25d_id": "vikings_astrid_jarl",
			"stage_name": "Jarl Astrid Storm-Cleaver (BOSS)", "stage_name_cs": "Jarl Astrid Bouřná (BOSS)",
			"subtitle_en": "Keeper of the Sunstone & Sea Lanes", "subtitle_cs": "Strážkyně Slunečního kamene",
			"encounter_type": "BOSS", "is_boss": true, "is_optional": false,
			"legacy_stage_idx": 3, "music_tier": "boss",
			"encounter_rule": "RUNESTONE_OATH", "boss_mod": "RUNESTONE_OATH", "ai_strategy": "boss",
			"npc_personality": "VIKING_JARL",
			"boss_desc": "Odd rounds buff Leaves/7s; even rounds charge Aces! Win Runic Longship.",
			"boss_desc_cs": "Lichá kola posílí Zelené/7; sudá Esa! Odemkni Runový drakkar.",
			"objective_type": "SCORE_RACE", "target_mult": 1.40, "gold": 115,
			"reward_en": "115 Fl + Runic Longship & Sunstone", "reward_cs": "115 Fl + Runový drakkar & Kámen",
			"narrative_en": "Duel Jarl Astrid beneath carved raven beams for the mythic Runic Longship.",
			"narrative_cs": "Utiš severní bouři proti Jarl Astrid a získej Runový drakkar.",
			"map_uv": Vector2(0.92, 0.30), "env_preset": "vikings_hall",
		},
	],

	"inca": [
		{"encounter_idx": 0, "id": "INC_01_SACRED_VALLEY", "era_id": "inca", "city_id": "sacred_valley", "city_name": "Sacred Valley", "city_name_cs": "Posvátné údolí", "char_id": "inca_yupanqui", "char_25d_id": "inca_yupanqui", "stage_name": "Terrace Warden", "stage_name_cs": "Strážce teras", "subtitle_en": "Emerald River Steps", "subtitle_cs": "Smaragdové terasy", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "era", "encounter_rule": "SOLAR_TERRACES", "boss_mod": "SOLAR_TERRACES", "ai_strategy": "learner", "boss_desc": "Matching-suit chains escalate combo multipliers.", "boss_desc_cs": "Stejné barvy zvyšují násobitel komb.", "objective_type": "SCORE_RACE", "target_mult": 0.80, "gold": 30, "reward_en": "30 Fl + Terrace Pass", "reward_cs": "30 Fl + Průchod terasami", "narrative_en": "Enter the mist-draped valley carved in golden ashlar.", "narrative_cs": "Vstup do mlžného údolí vytesaného ze zlatého kamene.", "map_uv": Vector2(0.08, 0.56), "env_preset": "inca_valley"},
		{"encounter_idx": 1, "id": "INC_02_TERRACED_CANAL", "era_id": "inca", "city_id": "terraced_canal", "city_name": "Terraced Canal", "city_name_cs": "Terasový kanál", "char_id": "inca_yupanqui", "char_25d_id": "inca_yupanqui", "stage_name": "Canal Steward", "stage_name_cs": "Správce kanálu", "subtitle_en": "Stone Aqueduct Flow", "subtitle_cs": "Kamenný vodní tok", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "trial", "encounter_rule": "SHED_FIRST", "boss_mod": "SHED_FIRST", "ai_strategy": "defensive", "boss_desc": "Empty your hand cleanly before the aqueduct gate shuts.", "boss_desc_cs": "Vyprázdni ruku dřív, než se uzavře brána.", "objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.86, "gold": 34, "reward_en": "34 Fl + Canal Mark", "reward_cs": "34 Fl + Znak kanálu", "narrative_en": "Clear water cuts straight between precision masonry.", "narrative_cs": "Čistá voda proudí přesným kamenným korytem.", "map_uv": Vector2(0.17, 0.48), "env_preset": "inca_valley"},
		{"encounter_idx": 2, "id": "INC_03_QUIPU_ARCHIVE", "era_id": "inca", "city_id": "quipu_archive", "city_name": "Quipu Archive", "city_name_cs": "Archiv quipu", "char_id": "inca_yupanqui", "char_25d_id": "inca_yupanqui", "stage_name": "Quipu Keeper", "stage_name_cs": "Strážce uzlů", "subtitle_en": "Knotted Ledger Strings", "subtitle_cs": "Uzlové záznamy", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "era", "encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE", "ai_strategy": "strategic", "boss_desc": "Inverted ranks: 7s lead the tally over Aces.", "boss_desc_cs": "Obrácené hodnoty: 7 vede nad Esem.", "objective_type": "SCORE_RACE", "target_mult": 0.92, "gold": 38, "reward_en": "38 Fl + Knot Tally", "reward_cs": "38 Fl + Záznam uzlů", "narrative_en": "Colored cords record every wager across generations.", "narrative_cs": "Barevné šňůry pamatují každou sázku.", "map_uv": Vector2(0.26, 0.60), "env_preset": "inca_temple"},
		{"encounter_idx": 3, "id": "INC_04_ROPE_BRIDGE", "era_id": "inca", "city_id": "rope_bridge", "city_name": "Gorge Rope Bridge", "city_name_cs": "Provazový most", "char_id": "inca_yupanqui", "char_25d_id": "inca_yupanqui", "stage_name": "Bridge Runner", "stage_name_cs": "Běžec přes most", "subtitle_en": "High Wind Crossing", "subtitle_cs": "Přechod ve větru", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "SOLAR_TERRACES", "boss_mod": "SOLAR_TERRACES", "ai_strategy": "aggressive", "boss_desc": "Chain 2+ matching combos across swaying hemp cords.", "boss_desc_cs": "Řetěz 2+ komba na houpajícím se mostě.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 0.98, "gold": 42, "reward_en": "42 Fl + Rope Knot", "reward_cs": "42 Fl + Mostní uzel", "narrative_en": "The chasm hums beneath woven grass cables.", "narrative_cs": "Propast hučí pod spletenými vlákny.", "map_uv": Vector2(0.36, 0.46), "env_preset": "inca_valley"},
		{"encounter_idx": 4, "id": "INC_05_CLOUD_GATE", "era_id": "inca", "city_id": "cloud_gate", "city_name": "Cloud Gate Pact", "city_name_cs": "Oblačná brána", "char_id": "inca_yupanqui", "char_25d_id": "inca_yupanqui", "stage_name": "Gate Herald", "stage_name_cs": "Posel brány", "subtitle_en": "Sunlit Mountain Gold", "subtitle_cs": "Sluneční zlato hor", "encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "pact", "encounter_rule": "DOUBLE_WAGER_STAKES", "boss_mod": "DOUBLE_WAGER_STAKES", "ai_strategy": "unpredictable", "boss_desc": "Wager high Florins at the cloud threshold.", "boss_desc_cs": "Vysoké sázky u brány mraků.", "objective_type": "GOLD_WAGER", "target_gold": 65, "target_mult": 1.04, "gold": 62, "reward_en": "62 Fl + Sun Token", "reward_cs": "62 Fl + Sluneční pečeť", "narrative_en": "Clouds part briefly to reveal stepped golden spires.", "narrative_cs": "Mraky se rozestoupí nad zlatými věžemi.", "map_uv": Vector2(0.46, 0.56), "env_preset": "inca_temple"},
		{"encounter_idx": 5, "id": "INC_06_VAELEN_ANDES", "era_id": "inca", "city_id": "vaelen_andes", "city_name": "High Pass Audit", "city_name_cs": "Průsmyk auditu", "char_id": "exp_vaelen", "char_25d_id": "exp_vaelen", "stage_name": "Auditor Vaelen", "stage_name_cs": "Auditor Vaelen", "subtitle_en": "Altitude Interest Levy", "subtitle_cs": "Vysokohorská daň", "encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true, "npc_personality": "UNINVITED_TAXMAN", "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "AUDITOR_INTEREST_TAX", "boss_mod": "AUDITOR_INTEREST_TAX", "ai_strategy": "strategic", "boss_desc": "Holding >5 cards triggers compounding Florin tax.", "boss_desc_cs": "Nad 5 karet na ruce se účtuje daň.", "objective_type": "SCORE_RACE", "target_mult": 1.10, "gold": 76, "reward_en": "76 Fl + Archive Stamp", "reward_cs": "76 Fl + Razítko archivu", "narrative_en": "Even above the clouds, Vaelen audits your purse.", "narrative_cs": "I nad mraky si Vaelen najde tvůj měšec.", "map_uv": Vector2(0.56, 0.44), "env_preset": "inca_valley"},
		{"encounter_idx": 6, "id": "INC_07_CUSCO_COURT", "era_id": "inca", "city_id": "cusco_court", "city_name": "Cusco Courtyard", "city_name_cs": "Nádvoří Cuzca", "char_id": "inca_yupanqui", "char_25d_id": "inca_yupanqui", "stage_name": "Sun Noble", "stage_name_cs": "Sluneční šlechtic", "subtitle_en": "Golden Ashlar Arena", "subtitle_cs": "Zlaté nádvoří", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "era", "encounter_rule": "SOLAR_TERRACES", "boss_mod": "SOLAR_TERRACES", "ai_strategy": "strategic", "boss_desc": "Sustain solar streaks through four disciplined rounds.", "boss_desc_cs": "Udrž sluneční sérii po čtyři kola.", "objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.16, "gold": 48, "reward_en": "48 Fl + Golden Braid", "reward_cs": "48 Fl + Zlatá stuha", "narrative_en": "Crimson standards ripple beside fitted granite blocks.", "narrative_cs": "Rudé prapory vlají u přesného zdiva.", "map_uv": Vector2(0.66, 0.56), "env_preset": "inca_temple"},
		{"encounter_idx": 7, "id": "INC_08_INTI_OBSERVATORY", "era_id": "inca", "city_id": "inti_observatory", "city_name": "Inti Observatory", "city_name_cs": "Observatoř Inti", "char_id": "inca_yupanqui", "char_25d_id": "inca_yupanqui", "stage_name": "Solar Astronomer", "stage_name_cs": "Sluneční hvězdář", "subtitle_en": "Solstice Shadow Line", "subtitle_cs": "Stín slunovratu", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "trial", "encounter_rule": "ALCHEMIST_TRANSMUTE", "boss_mod": "ALCHEMIST_TRANSMUTE", "ai_strategy": "unpredictable", "boss_desc": "Solstice angles rotate the active suit every 2 rounds.", "boss_desc_cs": "Slunce otáčí aktivní barvu každá 2 kola.", "objective_type": "SCORE_RACE", "target_mult": 1.24, "gold": 54, "reward_en": "54 Fl + Solstice Dial", "reward_cs": "54 Fl + Disk slunovratu", "narrative_en": "Carved granite catches noon shadows to mark the turn.", "narrative_cs": "Kamenný ukazatel měří stínem další tah.", "map_uv": Vector2(0.75, 0.44), "env_preset": "inca_temple"},
		{"encounter_idx": 8, "id": "INC_09_CONDOR_WATCH", "era_id": "inca", "city_id": "condor_watch", "city_name": "High Condor Watch", "city_name_cs": "Stráž kondora", "char_id": "inca_yupanqui", "char_25d_id": "inca_yupanqui", "stage_name": "Elite Condor Priest", "stage_name_cs": "Kněz kondora", "subtitle_en": "Summit Ridge Trial", "subtitle_cs": "Zkouška hřebene", "encounter_type": "ELITE", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "elite", "encounter_rule": "ASH_COUNTDOWN", "boss_mod": "ASH_COUNTDOWN", "ai_strategy": "aggressive", "boss_desc": "Each round escalates rapidly toward the summit duel.", "boss_desc_cs": "Každé kolo prudce zvyšuje sázku vrcholu.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.32, "gold": 64, "reward_en": "64 Fl + Condor Crest", "reward_cs": "64 Fl + Hřeben kondora", "narrative_en": "Thin mountain air rewards decisive multi-card strikes.", "narrative_cs": "Řídký horský vzduch přeje rázným kombům.", "map_uv": Vector2(0.84, 0.48), "env_preset": "inca_temple"},
		{"encounter_idx": 9, "id": "INC_10_MACHU_PICCHU_BOSS", "era_id": "inca", "city_id": "machu_picchu", "city_name": "Machu Picchu Sun Temple", "city_name_cs": "Chrám slunce Machu Picchu", "char_id": "inca_yupanqui", "char_25d_id": "inca_yupanqui", "stage_name": "Sapa Capac Yupanqui (BOSS)", "stage_name_cs": "Sapa Capac Yupanqui (BOSS)", "subtitle_en": "Lord of the Golden Terraces", "subtitle_cs": "Pán zlatých teras", "encounter_type": "BOSS", "is_boss": true, "is_optional": false, "legacy_stage_idx": 3, "music_tier": "boss", "encounter_rule": "SOLAR_TERRACES", "boss_mod": "SOLAR_TERRACES", "ai_strategy": "boss", "boss_desc": "Sapa Yupanqui commands escalating solar suit streaks.", "boss_desc_cs": "Sapa Yupanqui vládne řetězení slunečních barev.", "objective_type": "SCORE_RACE", "target_mult": 1.42, "gold": 120, "reward_en": "120 Fl + Crown of the Andes", "reward_cs": "120 Fl + Koruna And", "narrative_en": "Face the sovereign beneath the Intihuatana stone at dawn.", "narrative_cs": "Střetni se s vládcem pod kamenem Intihuatana.", "map_uv": Vector2(0.92, 0.30), "env_preset": "inca_temple"},
	],

	"samurai": [
		{"encounter_idx": 0, "id": "SAM_01_BIWA_FERRY", "era_id": "samurai", "city_id": "biwa_ferry", "city_name": "Lake Biwa Ferry", "city_name_cs": "Přívoz na Biwě", "char_id": "samurai_kageyama", "char_25d_id": "samurai_kageyama", "stage_name": "Shrine Guard", "stage_name_cs": "Strážce svatyně", "subtitle_en": "Mist on Still Water", "subtitle_cs": "Mlha nad vodou", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "era", "encounter_rule": "IAIDO_COUNTER", "boss_mod": "IAIDO_COUNTER", "ai_strategy": "learner", "boss_desc": "Crisp matching-suit single plays earn +18 precision chips.", "boss_desc_cs": "Čistá shoda barvy dává +18 bodů přesnosti.", "objective_type": "SCORE_RACE", "target_mult": 0.80, "gold": 32, "reward_en": "32 Fl + Ferry Seal", "reward_cs": "32 Fl + Pečeť přívozu", "narrative_en": "Step ashore beneath drifting cherry blossoms at dusk.", "narrative_cs": "Vstup na břeh pod snášejícími se květy sakur.", "map_uv": Vector2(0.08, 0.56), "env_preset": "samurai_dojo"},
		{"encounter_idx": 1, "id": "SAM_02_BAMBOO_PASS", "era_id": "samurai", "city_id": "bamboo_pass", "city_name": "Bamboo Pass", "city_name_cs": "Bambusový průsmyk", "char_id": "samurai_kageyama", "char_25d_id": "samurai_kageyama", "stage_name": "Blade Sentinel", "stage_name_cs": "Strážce čepele", "subtitle_en": "Quiet Wind Cut", "subtitle_cs": "Tichý řez větru", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "trial", "encounter_rule": "SHED_FIRST", "boss_mod": "SHED_FIRST", "ai_strategy": "defensive", "boss_desc": "Empty your hand cleanly before the guard draws again.", "boss_desc_cs": "Vyprázdni ruku dřív, než strážce vytáhne znovu.", "objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.86, "gold": 36, "reward_en": "36 Fl + Bamboo Charm", "reward_cs": "36 Fl + Bambusový amulet", "narrative_en": "Tall green stalks bend silently along the shrine trail.", "narrative_cs": "Vysoké stvoly se tiše sklánějí u stezky.", "map_uv": Vector2(0.17, 0.46), "env_preset": "samurai_dojo"},
		{"encounter_idx": 2, "id": "SAM_03_TEA_HOUSE", "era_id": "samurai", "city_id": "tea_house", "city_name": "Tea House Wager", "city_name_cs": "Čajovna sázek", "char_id": "samurai_kageyama", "char_25d_id": "samurai_kageyama", "stage_name": "Tea Master", "stage_name_cs": "Mistr čaje", "subtitle_en": "Amber Lantern Wager", "subtitle_cs": "Sázka při lucerně", "encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "pact", "encounter_rule": "DOUBLE_WAGER_STAKES", "boss_mod": "DOUBLE_WAGER_STAKES", "ai_strategy": "unpredictable", "boss_desc": "Steady hospitality doubles Florins on Aces and 8s.", "boss_desc_cs": "Klidná sázka zdvojnásobuje zlaťáky.", "objective_type": "GOLD_WAGER", "target_gold": 68, "target_mult": 0.94, "gold": 66, "reward_en": "66 Fl + Lacquer Cup", "reward_cs": "66 Fl + Lakovaný šálek", "narrative_en": "Steam curls quietly over the cedar duel table.", "narrative_cs": "Pára stoupá nad cedrovým stolem.", "map_uv": Vector2(0.26, 0.58), "env_preset": "samurai_dojo"},
		{"encounter_idx": 3, "id": "SAM_04_VERMILION_GATE", "era_id": "samurai", "city_id": "vermilion_gate", "city_name": "Vermilion Gate", "city_name_cs": "Rumělková brána", "char_id": "samurai_kageyama", "char_25d_id": "samurai_kageyama", "stage_name": "Torii Warden", "stage_name_cs": "Strážce torii", "subtitle_en": "Twin Combo Strike", "subtitle_cs": "Dvojitý úder", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "era", "encounter_rule": "IAIDO_COUNTER", "boss_mod": "IAIDO_COUNTER", "ai_strategy": "aggressive", "boss_desc": "Balance single-card precision with crisp 2+ combos.", "boss_desc_cs": "Vyvaž přesné sólo tahy s ostrými komby.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.00, "gold": 44, "reward_en": "44 Fl + Vermilion Cord", "reward_cs": "44 Fl + Rumělková šňůra", "narrative_en": "Lantern light warms lacquered timber columns.", "narrative_cs": "Lucerny hřejí lakované dřevěné sloupy.", "map_uv": Vector2(0.36, 0.44), "env_preset": "samurai_dojo"},
		{"encounter_idx": 4, "id": "SAM_05_SHRINE_GARDEN", "era_id": "samurai", "city_id": "shrine_garden", "city_name": "Shrine Garden", "city_name_cs": "Chrámová zahrada", "char_id": "samurai_kageyama", "char_25d_id": "samurai_kageyama", "stage_name": "Garden Scholar", "stage_name_cs": "Učenec zahrady", "subtitle_en": "Four Calm Rounds", "subtitle_cs": "Čtyři klidná kola", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "STILL_WATER", "boss_mod": "STILL_WATER", "ai_strategy": "defensive", "boss_desc": "Keep composure across four disciplined rounds.", "boss_desc_cs": "Zachovej klid po čtyři disciplinovaná kola.", "objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.08, "gold": 48, "reward_en": "48 Fl + Moss Stone", "reward_cs": "48 Fl + Mechový kámen", "narrative_en": "Raked gravel mirrors the turning sky above Kyoto.", "narrative_cs": "Uhrabaný štěrk zrcadlí večerní oblohu.", "map_uv": Vector2(0.46, 0.56), "env_preset": "samurai_dojo"},
		{"encounter_idx": 5, "id": "SAM_06_VAELEN_KYOTO", "era_id": "samurai", "city_id": "vaelen_kyoto", "city_name": "Kyoto Toll Bridge", "city_name_cs": "Mýtný most Kjóta", "char_id": "exp_vaelen", "char_25d_id": "exp_vaelen", "stage_name": "Auditor Vaelen", "stage_name_cs": "Auditor Vaelen", "subtitle_en": "Silk Road Tariff", "subtitle_cs": "Clo hedvábné cesty", "encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true, "npc_personality": "UNINVITED_TAXMAN", "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "AUDITOR_INTEREST_TAX", "boss_mod": "AUDITOR_INTEREST_TAX", "ai_strategy": "strategic", "boss_desc": "Oversized hands draw compounding tax.", "boss_desc_cs": "Příliš velká ruka platí úrok.", "objective_type": "SCORE_RACE", "target_mult": 1.14, "gold": 82, "reward_en": "82 Fl + Tax Seal", "reward_cs": "82 Fl + Daňová pečeť", "narrative_en": "Vaelen bows politely before stamping your ledger.", "narrative_cs": "Vaelen se uctivě ukloní před razítkem.", "map_uv": Vector2(0.56, 0.44), "env_preset": "samurai_dojo"},
		{"encounter_idx": 6, "id": "SAM_07_CASTLE_KEEP", "era_id": "samurai", "city_id": "castle_keep", "city_name": "Tenshu Castle Keep", "city_name_cs": "Hradní věž tenšu", "char_id": "samurai_kageyama", "char_25d_id": "samurai_kageyama", "stage_name": "Keep Captain", "stage_name_cs": "Velitel věže", "subtitle_en": "Iron Wall Defense", "subtitle_cs": "Železná obrana", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "era", "encounter_rule": "IAIDO_COUNTER", "boss_mod": "IAIDO_COUNTER", "ai_strategy": "strategic", "boss_desc": "Counter every heavy rank cleanly.", "boss_desc_cs": "Odraž každou těžkou kartu čistě.", "objective_type": "SCORE_RACE", "target_mult": 1.22, "gold": 54, "reward_en": "54 Fl + Iron Tsuba", "reward_cs": "54 Fl + Železná cuba", "narrative_en": "Stone ramparts glow under dusk watchfires.", "narrative_cs": "Kamenné hradby září ve světle ohňů.", "map_uv": Vector2(0.66, 0.54), "env_preset": "samurai_dojo"},
		{"encounter_idx": 7, "id": "SAM_08_MOON_BRIDGE", "era_id": "samurai", "city_id": "moon_bridge", "city_name": "Moonlight Bridge", "city_name_cs": "Měsíční most", "char_id": "samurai_kageyama", "char_25d_id": "samurai_kageyama", "stage_name": "Night Courier", "stage_name_cs": "Noční posel", "subtitle_en": "Inverted Reflections", "subtitle_cs": "Obrácený odraz", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "trial", "encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE", "ai_strategy": "unpredictable", "boss_desc": "Low ranks strike strongest under the moonlit arch.", "boss_desc_cs": "Nízké karty útočí nejsilněji pod mostem.", "objective_type": "SCORE_RACE", "target_mult": 1.28, "gold": 60, "reward_en": "60 Fl + Silver Ink", "reward_cs": "60 Fl + Stříbrný inkoust", "narrative_en": "Water beneath the arch reverses heaven and earth.", "narrative_cs": "Voda pod obloukem převrací svět.", "map_uv": Vector2(0.75, 0.42), "env_preset": "samurai_dojo"},
		{"encounter_idx": 8, "id": "SAM_09_RONIN_DUEL", "era_id": "samurai", "city_id": "ronin_duel", "city_name": "Courtyard of Petals", "city_name_cs": "Nádvoří okvětních lístků", "char_id": "samurai_kageyama", "char_25d_id": "samurai_kageyama", "stage_name": "Ronin Blade", "stage_name_cs": "Róninův meč", "subtitle_en": "Tempest Cut", "subtitle_cs": "Bouřný sek", "encounter_type": "ELITE", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "elite", "encounter_rule": "TEMPEST_COMBO_CONTRACT", "boss_mod": "TEMPEST_COMBO_CONTRACT", "ai_strategy": "aggressive", "boss_desc": "Chain multi-card cuts to disarm the wandering blade.", "boss_desc_cs": "Řetěz komba pro odzbrojení tuláka.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.36, "gold": 68, "reward_en": "68 Fl + Ronin Crest", "reward_cs": "68 Fl + Znak rónina", "narrative_en": "Petals spin off the table before every fatal play.", "narrative_cs": "Okvětní lístky víří nad stolem.", "map_uv": Vector2(0.84, 0.48), "env_preset": "samurai_dojo"},
		{"encounter_idx": 9, "id": "SAM_10_KYOTO_BOSS", "era_id": "samurai", "city_id": "kyoto_sanctum", "city_name": "Kyoto Sanctum", "city_name_cs": "Kjótská svatyně", "char_id": "samurai_kageyama", "char_25d_id": "samurai_kageyama", "stage_name": "Daimyo Kageyama (BOSS)", "stage_name_cs": "Daimjó Kagejama (BOSS)", "subtitle_en": "Master of the Shoji Hall", "subtitle_cs": "Mistr síně šódži", "encounter_type": "BOSS", "is_boss": true, "is_optional": false, "legacy_stage_idx": 3, "music_tier": "boss", "encounter_rule": "IAIDO_COUNTER", "boss_mod": "IAIDO_COUNTER", "ai_strategy": "boss", "boss_desc": "Daimyo Kageyama rewards flawless precision timing.", "boss_desc_cs": "Daimjó Kagejama trestá každou chybu.", "objective_type": "SCORE_RACE", "target_mult": 1.46, "gold": 128, "reward_en": "128 Fl + Shogun's Seal", "reward_cs": "128 Fl + Šógunova pečeť", "narrative_en": "Bow inside the vermilion sanctum and draw your final card.", "narrative_cs": "Uklon se v rumělkové svatyni a vytáhni poslední kartu.", "map_uv": Vector2(0.92, 0.30), "env_preset": "samurai_dojo"},
	],

	"pacific": [
		{"encounter_idx": 0, "id": "PAC_01_OUTER_ATOLL", "era_id": "pacific", "city_id": "outer_atoll", "city_name": "Outer Atoll", "city_name_cs": "Vnější atol", "char_id": "pacific_tama", "char_25d_id": "pacific_tama", "stage_name": "Reef Fisher", "stage_name_cs": "Rybář z útesu", "subtitle_en": "Coral Dawn Lagoon", "subtitle_cs": "Korálová laguna", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "era", "encounter_rule": "STARLIGHT_CURRENT", "boss_mod": "STARLIGHT_CURRENT", "ai_strategy": "learner", "boss_desc": "Low hands (<=3) surge x1.25 under starlight.", "boss_desc_cs": "Malá ruka (<=3) sílí x1,25 pod hvězdami.", "objective_type": "SCORE_RACE", "target_mult": 0.80, "gold": 34, "reward_en": "34 Fl + Coral Token", "reward_cs": "34 Fl + Korálový znak", "narrative_en": "Clear lagoon waters shimmer beside volcanic cliffs.", "narrative_cs": "Čistá laguna září u sopečných útesů.", "map_uv": Vector2(0.08, 0.56), "env_preset": "pacific_coast"},
		{"encounter_idx": 1, "id": "PAC_02_STARLIGHT_REEF", "era_id": "pacific", "city_id": "starlight_reef", "city_name": "Starlight Reef", "city_name_cs": "Hvězdný útes", "char_id": "pacific_tama", "char_25d_id": "pacific_tama", "stage_name": "Tide Reader", "stage_name_cs": "Čtenář přílivu", "subtitle_en": "Light Hand Navigation", "subtitle_cs": "Lehká ruka na vlnách", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "trial", "encounter_rule": "SHED_FIRST", "boss_mod": "SHED_FIRST", "ai_strategy": "defensive", "boss_desc": "Empty your hand cleanly before the evening tide turns.", "boss_desc_cs": "Vyprázdni ruku dřív, než se otočí příliv.", "objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.86, "gold": 38, "reward_en": "38 Fl + Star Chart", "reward_cs": "38 Fl + Hvězdná mapa", "narrative_en": "Follow shimmering swells instead of iron compasses.", "narrative_cs": "Sleduj vlny místo železného kompasu.", "map_uv": Vector2(0.17, 0.48), "env_preset": "pacific_coast"},
		{"encounter_idx": 2, "id": "PAC_03_GEOTHERMAL_RIDGE", "era_id": "pacific", "city_id": "geothermal_ridge", "city_name": "Geothermal Ridge", "city_name_cs": "Horké zřídlo", "char_id": "pacific_tama", "char_25d_id": "pacific_tama", "stage_name": "Steam Guide", "stage_name_cs": "Průvodce zřídel", "subtitle_en": "Volcanic Mist Wager", "subtitle_cs": "Sázka v páře", "encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "pact", "encounter_rule": "DOUBLE_WAGER_STAKES", "boss_mod": "DOUBLE_WAGER_STAKES", "ai_strategy": "unpredictable", "boss_desc": "High stakes shimmer through coastal mist.", "boss_desc_cs": "Vysoké sázky v pobřežní mlze.", "objective_type": "GOLD_WAGER", "target_gold": 70, "target_mult": 0.94, "gold": 68, "reward_en": "68 Fl + Obsidian Shard", "reward_cs": "68 Fl + Úlomek obsidiánu", "narrative_en": "Warm volcanic steam drifts over carved basalt.", "narrative_cs": "Teplá pára stoupá nad bazaltem.", "map_uv": Vector2(0.26, 0.58), "env_preset": "pacific_coast"},
		{"encounter_idx": 3, "id": "PAC_04_CANOE_PIER", "era_id": "pacific", "city_id": "canoe_pier", "city_name": "Carved Canoe Pier", "city_name_cs": "Molo kánoí", "char_id": "pacific_tama", "char_25d_id": "pacific_tama", "stage_name": "Canoe Carver", "stage_name_cs": "Řezbář kánoí", "subtitle_en": "Twin Hull Harmony", "subtitle_cs": "Harmonie trupů", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "era", "encounter_rule": "SHIFTING_WINDS", "boss_mod": "SHIFTING_WINDS", "ai_strategy": "strategic", "boss_desc": "Trade winds rotate the active suit every 3 turns.", "boss_desc_cs": "Pasáty mění barvu každé 3 tahy.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.00, "gold": 46, "reward_en": "46 Fl + Koa Paddle", "reward_cs": "46 Fl + Pádlo z koa", "narrative_en": "Double-hulled waka rest beside painted timber beams.", "narrative_cs": "Dvoutrupé kánoe odpočívají u mola.", "map_uv": Vector2(0.36, 0.44), "env_preset": "pacific_coast"},
		{"encounter_idx": 4, "id": "PAC_05_MARAE_COUNSEL", "era_id": "pacific", "city_id": "marae_counsel", "city_name": "Marae Counsel", "city_name_cs": "Sněm marae", "char_id": "pacific_tama", "char_25d_id": "pacific_tama", "stage_name": "Elder Speaker", "stage_name_cs": "Stařešina sněmu", "subtitle_en": "Carved Hall Discipline", "subtitle_cs": "Kázeň vyřezávané síně", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "STARLIGHT_CURRENT", "boss_mod": "STARLIGHT_CURRENT", "ai_strategy": "defensive", "boss_desc": "Endure four steady rounds inside the carved wharenui.", "boss_desc_cs": "Vydrž čtyři klidná kola v síni wharenui.", "objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.08, "gold": 50, "reward_en": "50 Fl + Jade Cord", "reward_cs": "50 Fl + Nefritová šňůra", "narrative_en": "Every beam tells the voyage of ancestors across the sea.", "narrative_cs": "Každý trám vypráví plavbu předků.", "map_uv": Vector2(0.46, 0.56), "env_preset": "pacific_coast"},
		{"encounter_idx": 5, "id": "PAC_06_VAELEN_SEA", "era_id": "pacific", "city_id": "vaelen_sea", "city_name": "Lagoon Toll Reef", "city_name_cs": "Mýtný útes", "char_id": "exp_vaelen", "char_25d_id": "exp_vaelen", "stage_name": "Auditor Vaelen", "stage_name_cs": "Auditor Vaelen", "subtitle_en": "South Sea Debt Tally", "subtitle_cs": "Daň jižních moří", "encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true, "npc_personality": "UNINVITED_TAXMAN", "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "AUDITOR_INTEREST_TAX", "boss_mod": "AUDITOR_INTEREST_TAX", "ai_strategy": "strategic", "boss_desc": "Holding extra cards draws compounding tax.", "boss_desc_cs": "Držení přebytečných karet přináší úrok.", "objective_type": "SCORE_RACE", "target_mult": 1.14, "gold": 84, "reward_en": "84 Fl + Salt Ledger", "reward_cs": "84 Fl + Solný zápis", "narrative_en": "Vaelen arrives in an outrigger with a dry leather ledger.", "narrative_cs": "Vaelen připlouvá se suchou koženou knihou.", "map_uv": Vector2(0.56, 0.44), "env_preset": "pacific_coast"},
		{"encounter_idx": 6, "id": "PAC_07_VOLCANIC_PASS", "era_id": "pacific", "city_id": "volcanic_pass", "city_name": "Volcanic Pass", "city_name_cs": "Sopečný průsmyk", "char_id": "pacific_tama", "char_25d_id": "pacific_tama", "stage_name": "Ridge Scout", "stage_name_cs": "Průzkumník hřebene", "subtitle_en": "Basalt Ridge Duel", "subtitle_cs": "Souboj na čediči", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "era", "encounter_rule": "STARLIGHT_CURRENT", "boss_mod": "STARLIGHT_CURRENT", "ai_strategy": "aggressive", "boss_desc": "Strike hard while holding a lean deck.", "boss_desc_cs": "Udeř tvrdě s lehkou rukou.", "objective_type": "SCORE_RACE", "target_mult": 1.22, "gold": 56, "reward_en": "56 Fl + Shell Trumpet", "reward_cs": "56 Fl + Lasturový roh", "narrative_en": "Twin dark peaks frame the golden western horizon.", "narrative_cs": "Dva sopečné vrcholy rámují obzor.", "map_uv": Vector2(0.66, 0.54), "env_preset": "pacific_coast"},
		{"encounter_idx": 7, "id": "PAC_08_SOUTHERN_STRAIT", "era_id": "pacific", "city_id": "southern_strait", "city_name": "Southern Strait", "city_name_cs": "Jižní průliv", "char_id": "pacific_tama", "char_25d_id": "pacific_tama", "stage_name": "Star Apprentice", "stage_name_cs": "Učedník hvězd", "subtitle_en": "Cross-Current Tide", "subtitle_cs": "Protiproud hvězd", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "trial", "encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE", "ai_strategy": "strategic", "boss_desc": "Humble ranks guide swift currents across the channel.", "boss_desc_cs": "Nízké karty vedou proudy průlivem.", "objective_type": "SCORE_RACE", "target_mult": 1.30, "gold": 62, "reward_en": "62 Fl + Star Compass", "reward_cs": "62 Fl + Hvězdný kompas", "narrative_en": "Southern constellations blaze over deep teal swells.", "narrative_cs": "Jižní souhvězdí září nad hladinou.", "map_uv": Vector2(0.75, 0.42), "env_preset": "pacific_coast"},
		{"encounter_idx": 8, "id": "PAC_09_TRADE_BREEZE", "era_id": "pacific", "city_id": "trade_breeze", "city_name": "Trade Breeze Point", "city_name_cs": "Mys pasátů", "char_id": "pacific_tama", "char_25d_id": "pacific_tama", "stage_name": "Fleet Helmsman", "stage_name_cs": "Kormidelník flotily", "subtitle_en": "Gale Combo Run", "subtitle_cs": "Bouřné kombo", "encounter_type": "ELITE", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "elite", "encounter_rule": "TEMPEST_COMBO_CONTRACT", "boss_mod": "TEMPEST_COMBO_CONTRACT", "ai_strategy": "aggressive", "boss_desc": "Ride trade winds with chained multi-card combos.", "boss_desc_cs": "Svez se po větru díky kombům.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.36, "gold": 70, "reward_en": "70 Fl + Sail Pennant", "reward_cs": "70 Fl + Plachetní vlajka", "narrative_en": "Woven sails billow toward the sacred pounamu shore.", "narrative_cs": "Tkané plachty míří k posvátnému břehu.", "map_uv": Vector2(0.84, 0.48), "env_preset": "pacific_coast"},
		{"encounter_idx": 9, "id": "PAC_10_AOTEAROA_BOSS", "era_id": "pacific", "city_id": "aotearoa_sanctuary", "city_name": "Aotearoa Sanctuary", "city_name_cs": "Svatyně Aotearoa", "char_id": "pacific_tama", "char_25d_id": "pacific_tama", "stage_name": "Navigator Tama-te-Rangi (BOSS)", "stage_name_cs": "Navigátor Tama-te-Rangi (BOSS)", "subtitle_en": "Wayfinder of the Southern Stars", "subtitle_cs": "Mistr jižních hvězd", "encounter_type": "BOSS", "is_boss": true, "is_optional": false, "legacy_stage_idx": 3, "music_tier": "boss", "encounter_rule": "STARLIGHT_CURRENT", "boss_mod": "STARLIGHT_CURRENT", "ai_strategy": "boss", "boss_desc": "Tama masters lean hands and shifting night winds.", "boss_desc_cs": "Tama ovládá malou ruku a noční vítr.", "objective_type": "SCORE_RACE", "target_mult": 1.46, "gold": 134, "reward_en": "134 Fl + Pounamu Compass", "reward_cs": "134 Fl + Nefritový kompas", "narrative_en": "Chart the final starline beside the master wayfinder.", "narrative_cs": "Urči poslední dráhu hvězd s mistrem moří.", "map_uv": Vector2(0.92, 0.30), "env_preset": "pacific_coast"},
	],

	"england_industrial": [
		{"encounter_idx": 0, "id": "ENG_01_THAMES_DOCK", "era_id": "england_industrial", "city_id": "thames_dock", "city_name": "Thames Dock", "city_name_cs": "Dok na Temži", "char_id": "england_engineer", "char_25d_id": "england_engineer", "stage_name": "Boiler Foreman", "stage_name_cs": "Předák kotelny", "subtitle_en": "Coal Smoke Quay", "subtitle_cs": "Uhelné nábřeží", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "era", "encounter_rule": "STEAM_PRESSURE", "boss_mod": "STEAM_PRESSURE", "ai_strategy": "learner", "boss_desc": "2+ combos vent +24 burst chips & +6 Fl.", "boss_desc_cs": "Komba 2+ uvolní +24 bodů a +6 Fl.", "objective_type": "SCORE_RACE", "target_mult": 0.82, "gold": 36, "reward_en": "36 Fl + Brass Valve", "reward_cs": "36 Fl + Mosazný ventil", "narrative_en": "Gas lamps flicker across wet cobblestone wharves.", "narrative_cs": "Plynové lampy blikají nad mokrou dlažbou.", "map_uv": Vector2(0.08, 0.56), "env_preset": "england_clockwork"},
		{"encounter_idx": 1, "id": "ENG_02_FOUNDRY_YARD", "era_id": "england_industrial", "city_id": "foundry_yard", "city_name": "Foundry Yard", "city_name_cs": "Dvůr slévárny", "char_id": "england_engineer", "char_25d_id": "england_engineer", "stage_name": "Iron Molder", "stage_name_cs": "Slévač železa", "subtitle_en": "Hammer & Piston Pace", "subtitle_cs": "Rytmus pístů", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "trial", "encounter_rule": "SHED_FIRST", "boss_mod": "SHED_FIRST", "ai_strategy": "aggressive", "boss_desc": "Clear your hand before the steam whistle sounds.", "boss_desc_cs": "Vyprázdni ruku před zahoukáním píšťaly.", "objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.88, "gold": 40, "reward_en": "40 Fl + Iron Gear", "reward_cs": "40 Fl + Železné kolo", "narrative_en": "Red brick chimneys hum behind iron gantry cranes.", "narrative_cs": "Cihlové komíny hučí za jeřáby.", "map_uv": Vector2(0.17, 0.46), "env_preset": "england_clockwork"},
		{"encounter_idx": 2, "id": "ENG_03_GASLIGHT_ALLEY", "era_id": "england_industrial", "city_id": "gaslight_alley", "city_name": "Gaslight Alley", "city_name_cs": "Plynová ulička", "char_id": "england_engineer", "char_25d_id": "england_engineer", "stage_name": "Telegraph Clerk", "stage_name_cs": "Telegrafista", "subtitle_en": "Ticker Tape Wager", "subtitle_cs": "Sázka telegrafu", "encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "pact", "encounter_rule": "FLORIN_BUYOUT", "boss_mod": "FLORIN_BUYOUT", "ai_strategy": "unpredictable", "boss_desc": "Gold buys direct advantage across the copper wire.", "boss_desc_cs": "Zlaťáky kupují přímou výhodu.", "objective_type": "GOLD_WAGER", "target_gold": 75, "target_mult": 0.96, "gold": 72, "reward_en": "72 Fl + Copper Key", "reward_cs": "72 Fl + Měděný klíč", "narrative_en": "Brass telegraph keys chatter through yellow London fog.", "narrative_cs": "Mosazný klíč klape v žluté mlze.", "map_uv": Vector2(0.26, 0.58), "env_preset": "england_clockwork"},
		{"encounter_idx": 3, "id": "ENG_04_RAIL_VIADUCT", "era_id": "england_industrial", "city_id": "rail_viaduct", "city_name": "Rail Viaduct", "city_name_cs": "Železniční viadukt", "char_id": "england_engineer", "char_25d_id": "england_engineer", "stage_name": "Signal Master", "stage_name_cs": "Návěstník", "subtitle_en": "Steam Burst Trial", "subtitle_cs": "Zkouška páry", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "era", "encounter_rule": "STEAM_PRESSURE", "boss_mod": "STEAM_PRESSURE", "ai_strategy": "strategic", "boss_desc": "Vent combos cleanly to out-pace the midnight express.", "boss_desc_cs": "Uvolni komba před půlnočním expresem.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.02, "gold": 48, "reward_en": "48 Fl + Signal Lamp", "reward_cs": "48 Fl + Signální lampa", "narrative_en": "Iron arches tremble overhead as locomotives roar past.", "narrative_cs": "Železné oblouky duní pod vlaky.", "map_uv": Vector2(0.36, 0.44), "env_preset": "england_clockwork"},
		{"encounter_idx": 4, "id": "ENG_05_GUILD_EXCHANGE", "era_id": "england_industrial", "city_id": "guild_exchange", "city_name": "Guild Exchange", "city_name_cs": "Cechovní burza", "char_id": "england_engineer", "char_25d_id": "england_engineer", "stage_name": "Patent Broker", "stage_name_cs": "Makléř patentů", "subtitle_en": "Clockwork Rounds", "subtitle_cs": "Hodinová kola", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "ASH_COUNTDOWN", "boss_mod": "ASH_COUNTDOWN", "ai_strategy": "defensive", "boss_desc": "Hold steady across four escalating factory shifts.", "boss_desc_cs": "Vydrž čtyři sílící směny.", "objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.10, "gold": 52, "reward_en": "52 Fl + Patent Deed", "reward_cs": "52 Fl + Patentní list", "narrative_en": "Ticking ledgers decide which invention survives.", "narrative_cs": "Tikající knihy rozhodují o budoucnosti.", "map_uv": Vector2(0.46, 0.56), "env_preset": "england_clockwork"},
		{"encounter_idx": 5, "id": "ENG_06_VAELEN_LONDON", "era_id": "england_industrial", "city_id": "vaelen_london", "city_name": "Thames Customs House", "city_name_cs": "Celnice na Temži", "char_id": "exp_vaelen", "char_25d_id": "exp_vaelen", "stage_name": "Auditor Vaelen", "stage_name_cs": "Auditor Vaelen", "subtitle_en": "Industrial Duty Tax", "subtitle_cs": "Průmyslové clo", "encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true, "npc_personality": "UNINVITED_TAXMAN", "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "AUDITOR_INTEREST_TAX", "boss_mod": "AUDITOR_INTEREST_TAX", "ai_strategy": "strategic", "boss_desc": "Compound interest hits bloated hands.", "boss_desc_cs": "Úrok trestá přeplněnou ruku.", "objective_type": "SCORE_RACE", "target_mult": 1.16, "gold": 86, "reward_en": "86 Fl + Customs Stamp", "reward_cs": "86 Fl + Celní razítko", "narrative_en": "Vaelen checks brass tariffs beneath soot-darkened glass.", "narrative_cs": "Vaelen kontroluje sazby pod skleněnou střechou.", "map_uv": Vector2(0.56, 0.44), "env_preset": "england_clockwork"},
		{"encounter_idx": 6, "id": "ENG_07_PATENT_OFFICE", "era_id": "england_industrial", "city_id": "patent_office", "city_name": "Patent Office", "city_name_cs": "Patentní úřad", "char_id": "england_engineer", "char_25d_id": "england_engineer", "stage_name": "Draftsman", "stage_name_cs": "Konstruktér", "subtitle_en": "Blueprints & Verniers", "subtitle_cs": "Výkresy a měřidla", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "era", "encounter_rule": "STEAM_PRESSURE", "boss_mod": "STEAM_PRESSURE", "ai_strategy": "strategic", "boss_desc": "Every blueprint rewards precise combo timing.", "boss_desc_cs": "Přesné kombo odemyká sílu výkresu.", "objective_type": "SCORE_RACE", "target_mult": 1.24, "gold": 58, "reward_en": "58 Fl + Vernier Scale", "reward_cs": "58 Fl + Měřítko", "narrative_en": "Drafting tables hold the earliest designs of the Console.", "narrative_cs": "Rýsovací prkna ukrývají první náčrty Konzole.", "map_uv": Vector2(0.66, 0.54), "env_preset": "england_clockwork"},
		{"encounter_idx": 7, "id": "ENG_08_GEARHOUSE", "era_id": "england_industrial", "city_id": "gearhouse", "city_name": "Clocktower Gearhouse", "city_name_cs": "Strojovna věže", "char_id": "england_engineer", "char_25d_id": "england_engineer", "stage_name": "Railway Baron", "stage_name_cs": "Železniční baron", "subtitle_en": "Reversed Escapement", "subtitle_cs": "Obrácený krok", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "trial", "encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE", "ai_strategy": "unpredictable", "boss_desc": "Small cogs out-score massive flywheels.", "boss_desc_cs": "Malá ozubení porážejí velká kola.", "objective_type": "SCORE_RACE", "target_mult": 1.32, "gold": 64, "reward_en": "64 Fl + Escapement Pin", "reward_cs": "64 Fl + Krokový čep", "narrative_en": "Giant bronze gears groan slowly behind frosted panes.", "narrative_cs": "Obří bronzová kola se pomalu otáčejí.", "map_uv": Vector2(0.75, 0.42), "env_preset": "england_clockwork"},
		{"encounter_idx": 8, "id": "ENG_09_FOGHORN_PIER", "era_id": "england_industrial", "city_id": "foghorn_pier", "city_name": "Foghorn Pier", "city_name_cs": "Mlžné molo", "char_id": "england_engineer", "char_25d_id": "england_engineer", "stage_name": "Harbor Machinist", "stage_name_cs": "Strojník přístavu", "subtitle_en": "Pressure Peak", "subtitle_cs": "Vrchol tlaku", "encounter_type": "ELITE", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "elite", "encounter_rule": "TEMPEST_COMBO_CONTRACT", "boss_mod": "TEMPEST_COMBO_CONTRACT", "ai_strategy": "aggressive", "boss_desc": "Twin combos pierce the heavy river fog.", "boss_desc_cs": "Dvojitá komba prorazí těžkou mlhu.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.40, "gold": 72, "reward_en": "72 Fl + Brass Horn", "reward_cs": "72 Fl + Mosazný roh", "narrative_en": "Steam whistles echo across the dark Thames bend.", "narrative_cs": "Parní píšťaly zní nad temným ohybem Temže.", "map_uv": Vector2(0.84, 0.48), "env_preset": "england_clockwork"},
		{"encounter_idx": 9, "id": "ENG_10_CHRONOMETER_BOSS", "era_id": "england_industrial", "city_id": "chronometer_hall", "city_name": "Grand Chronometer Hall", "city_name_cs": "Síň chronometru", "char_id": "england_engineer", "char_25d_id": "england_engineer", "stage_name": "Chief Chronometer Engineer (BOSS)", "stage_name_cs": "Hlavní inženýr chronometrů (BOSS)", "subtitle_en": "Master of Steam & Gear", "subtitle_cs": "Mistr páry a ozubení", "encounter_type": "BOSS", "is_boss": true, "is_optional": false, "legacy_stage_idx": 3, "music_tier": "boss", "encounter_rule": "STEAM_PRESSURE", "boss_mod": "STEAM_PRESSURE", "ai_strategy": "boss", "boss_desc": "High-pressure combos forge the final brass blueprint.", "boss_desc_cs": "Komba pod tlakem kují finální nákres.", "objective_type": "SCORE_RACE", "target_mult": 1.48, "gold": 140, "reward_en": "140 Fl + Brass Flywheel", "reward_cs": "140 Fl + Mosazný setrvačník", "narrative_en": "Out-calculate the chief engineer beneath the clock face.", "narrative_cs": "Přepočítej hlavního inženýra pod ciferníkem.", "map_uv": Vector2(0.92, 0.30), "env_preset": "england_clockwork"},
	],

	"japan_1945": [
		{"encounter_idx": 0, "id": "J45_01_INLAND_FERRY", "era_id": "japan_1945", "city_id": "inland_ferry", "city_name": "Inland Sea Ferry", "city_name_cs": "Přívoz Vnitřního moře", "char_id": "japan_1945_keeper", "char_25d_id": "japan_1945_keeper", "stage_name": "Harbor Pilot", "stage_name_cs": "Přístavní lodivod", "subtitle_en": "Quiet Evening Crossing", "subtitle_cs": "Tichá večerní plavba", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "era", "encounter_rule": "STILL_WATER", "boss_mod": "STILL_WATER", "ai_strategy": "learner", "boss_desc": "Calm deliberate solo plays grant +14 discipline chips.", "boss_desc_cs": "Rozvážné sólo tahy dávají +14 bodů kázně.", "objective_type": "SCORE_RACE", "target_mult": 0.84, "gold": 38, "reward_en": "38 Fl + Ferry Ticket", "reward_cs": "38 Fl + Lístek z přívozu", "narrative_en": "Amber dusk settles softly across the Seto Inland Sea.", "narrative_cs": "Večerní šero se snáší nad moře Seto.", "map_uv": Vector2(0.08, 0.56), "env_preset": "japan_1945_cove"},
		{"encounter_idx": 1, "id": "J45_02_CEDAR_WATCHTOWER", "era_id": "japan_1945", "city_id": "cedar_watchtower", "city_name": "Cedar Watchtower", "city_name_cs": "Cedrová hláska", "char_id": "japan_1945_keeper", "char_25d_id": "japan_1945_keeper", "stage_name": "Watch Archivist", "stage_name_cs": "Archivář hlásky", "subtitle_en": "Folded Paper Silence", "subtitle_cs": "Ticho skládaného papíru", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "trial", "encounter_rule": "SHED_FIRST", "boss_mod": "SHED_FIRST", "ai_strategy": "defensive", "boss_desc": "Empty your hand cleanly without rushing.", "boss_desc_cs": "Vyprázdni ruku klidně a bez spěchu.", "objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.90, "gold": 42, "reward_en": "42 Fl + Cedar Key", "reward_cs": "42 Fl + Cedrový klíč", "narrative_en": "Wooden eaves hold memories of distant harbor lights.", "narrative_cs": "Dřevěné okapy chrání světla přístavu.", "map_uv": Vector2(0.17, 0.46), "env_preset": "japan_1945_cove"},
		{"encounter_idx": 2, "id": "J45_03_LANTERN_SHRINE", "era_id": "japan_1945", "city_id": "lantern_shrine", "city_name": "Paper Lantern Shrine", "city_name_cs": "Svatyně luceren", "char_id": "japan_1945_keeper", "char_25d_id": "japan_1945_keeper", "stage_name": "Lantern Scribe", "stage_name_cs": "Písař luceren", "subtitle_en": "Measured Wager", "subtitle_cs": "Rozvážná sázka", "encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "pact", "encounter_rule": "STILL_WATER", "boss_mod": "STILL_WATER", "ai_strategy": "defensive", "boss_desc": "Calm wagers steadily fill the shrine purse.", "boss_desc_cs": "Klidné sázky plní chrámový měšec.", "objective_type": "GOLD_WAGER", "target_gold": 76, "target_mult": 0.98, "gold": 74, "reward_en": "74 Fl + Lantern Wick", "reward_cs": "74 Fl + Knot lucerny", "narrative_en": "Warm paper lanterns guide footsteps up wet stone stairs.", "narrative_cs": "Lucerny vedou kroky po mokrých schodech.", "map_uv": Vector2(0.26, 0.58), "env_preset": "japan_1945_cove"},
		{"encounter_idx": 3, "id": "J45_04_DUSK_HARBOR", "era_id": "japan_1945", "city_id": "dusk_harbor", "city_name": "Dusk Harbor", "city_name_cs": "Soumrakový přístav", "char_id": "japan_1945_keeper", "char_25d_id": "japan_1945_keeper", "stage_name": "Signal Keeper", "stage_name_cs": "Strážce signálů", "subtitle_en": "Steady Tide Watch", "subtitle_cs": "Hlídka přílivu", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "era", "encounter_rule": "STILL_WATER", "boss_mod": "STILL_WATER", "ai_strategy": "strategic", "boss_desc": "Endure four solemn rounds of careful play.", "boss_desc_cs": "Vydrž čtyři rozvážná kola.", "objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.06, "gold": 50, "reward_en": "50 Fl + Harbor Log", "reward_cs": "50 Fl + Přístavní deník", "narrative_en": "Quiet ripples tap against moored fishing skiffs.", "narrative_cs": "Tiché vlny narážejí na zakotvené loďky.", "map_uv": Vector2(0.36, 0.44), "env_preset": "japan_1945_cove"},
		{"encounter_idx": 4, "id": "J45_05_OLD_ARCHIVE", "era_id": "japan_1945", "city_id": "old_archive", "city_name": "Old Archive", "city_name_cs": "Starý archiv", "char_id": "japan_1945_keeper", "char_25d_id": "japan_1945_keeper", "stage_name": "Archive Elder", "stage_name_cs": "Stařešina archivu", "subtitle_en": "Ink & Memory", "subtitle_cs": "Inkoust a paměť", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE", "ai_strategy": "strategic", "boss_desc": "Quiet low ranks carry deep archival weight.", "boss_desc_cs": "Nízké karty nesou hlubokou váhu.", "objective_type": "SCORE_RACE", "target_mult": 1.14, "gold": 56, "reward_en": "56 Fl + Crane Seal", "reward_cs": "56 Fl + Pečeť jeřába", "narrative_en": "Folded scrolls preserve records from Kyoto centuries ago.", "narrative_cs": "Svitky uchovávají staré kjótské záznamy.", "map_uv": Vector2(0.46, 0.56), "env_preset": "japan_1945_cove"},
		{"encounter_idx": 5, "id": "J45_06_VAELEN_COVE", "era_id": "japan_1945", "city_id": "vaelen_cove", "city_name": "Quiet Customs Cove", "city_name_cs": "Tichá celní zátoka", "char_id": "exp_vaelen", "char_25d_id": "exp_vaelen", "stage_name": "Auditor Vaelen", "stage_name_cs": "Auditor Vaelen", "subtitle_en": "Final Time Tally", "subtitle_cs": "Poslední účet času", "encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true, "npc_personality": "UNINVITED_TAXMAN", "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "AUDITOR_INTEREST_TAX", "boss_mod": "AUDITOR_INTEREST_TAX", "ai_strategy": "strategic", "boss_desc": "Keep hands lean to avoid Vaelen's tariff.", "boss_desc_cs": "Drž lehkou ruku proti clu.", "objective_type": "SCORE_RACE", "target_mult": 1.20, "gold": 88, "reward_en": "88 Fl + Sealed Note", "reward_cs": "88 Fl + Zapečetěný list", "narrative_en": "Even in quiet twilight, Vaelen counts every Florin.", "narrative_cs": "I v tichém soumraku Vaelen počítá mince.", "map_uv": Vector2(0.56, 0.44), "env_preset": "japan_1945_cove"},
		{"encounter_idx": 6, "id": "J45_07_QUIET_COURTYARD", "era_id": "japan_1945", "city_id": "quiet_courtyard", "city_name": "Quiet Courtyard", "city_name_cs": "Tiché nádvoří", "char_id": "japan_1945_keeper", "char_25d_id": "japan_1945_keeper", "stage_name": "Courtyard Steward", "stage_name_cs": "Správce nádvoří", "subtitle_en": "Stone Lantern Duel", "subtitle_cs": "Souboj u luceren", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "era", "encounter_rule": "STILL_WATER", "boss_mod": "STILL_WATER", "ai_strategy": "defensive", "boss_desc": "Measured pacing outlasts reckless surges.", "boss_desc_cs": "Rozvážné tempo předčí spěch.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.26, "gold": 60, "reward_en": "60 Fl + Paper Vow", "reward_cs": "60 Fl + Papírová přísaha", "narrative_en": "Fireflies drift slowly past stone basins.", "narrative_cs": "Světlušky se tiše vznášejí nad kameny.", "map_uv": Vector2(0.66, 0.54), "env_preset": "japan_1945_cove"},
		{"encounter_idx": 7, "id": "J45_08_PINE_RIDGE", "era_id": "japan_1945", "city_id": "pine_ridge", "city_name": "Pine Ridge Path", "city_name_cs": "Borový hřeben", "char_id": "japan_1945_keeper", "char_25d_id": "japan_1945_keeper", "stage_name": "Ridge Lanternist", "stage_name_cs": "Lucernář hřebene", "subtitle_en": "Shifting Dusk Wind", "subtitle_cs": "Večerní vítr", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "trial", "encounter_rule": "SHIFTING_WINDS", "boss_mod": "SHIFTING_WINDS", "ai_strategy": "unpredictable", "boss_desc": "Mountain breeze turns the active suit calmly.", "boss_desc_cs": "Horský vítr klidně mění barvu.", "objective_type": "SCORE_RACE", "target_mult": 1.34, "gold": 66, "reward_en": "66 Fl + Pine Charm", "reward_cs": "66 Fl + Borový amulet", "narrative_en": "Coastal pines frame the distant violet mountain ridge.", "narrative_cs": "Borovice rámují fialový obzor hor.", "map_uv": Vector2(0.75, 0.42), "env_preset": "japan_1945_cove"},
		{"encounter_idx": 8, "id": "J45_09_OVERLOOK_STEPS", "era_id": "japan_1945", "city_id": "overlook_steps", "city_name": "Stone Overlook Steps", "city_name_cs": "Schody na vyhlídku", "char_id": "japan_1945_keeper", "char_25d_id": "japan_1945_keeper", "stage_name": "Shrine Steward", "stage_name_cs": "Správce svatyně", "subtitle_en": "Last Quiet Trial", "subtitle_cs": "Poslední tichá zkouška", "encounter_type": "ELITE", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "elite", "encounter_rule": "IAIDO_COUNTER", "boss_mod": "IAIDO_COUNTER", "ai_strategy": "strategic", "boss_desc": "Clean suit matching opens the tea room door.", "boss_desc_cs": "Čistá shoda barvy otevírá čajovnu.", "objective_type": "SCORE_RACE", "target_mult": 1.42, "gold": 76, "reward_en": "76 Fl + Brass Stamp", "reward_cs": "76 Fl + Mosazné razítko", "narrative_en": "Dusk bells echo gently across the sheltered cove.", "narrative_cs": "Večerní zvon zní nad tichou zátokou.", "map_uv": Vector2(0.84, 0.48), "env_preset": "japan_1945_cove"},
		{"encounter_idx": 9, "id": "J45_10_EASTERN_LINE_BOSS", "era_id": "japan_1945", "city_id": "eastern_line_shrine", "city_name": "Cliffside Tea Room", "city_name_cs": "Útesová čajovna", "char_id": "japan_1945_keeper", "char_25d_id": "japan_1945_keeper", "stage_name": "Shrine Keeper of the Eastern Line (BOSS)", "stage_name_cs": "Strážce východní svatyně (BOSS)", "subtitle_en": "Guardian of Quiet Records", "subtitle_cs": "Strážce tichých záznamů", "encounter_type": "BOSS", "is_boss": true, "is_optional": false, "legacy_stage_idx": 3, "music_tier": "boss", "encounter_rule": "STILL_WATER", "boss_mod": "STILL_WATER", "ai_strategy": "boss", "boss_desc": "Patience and respect outlast every hurried play.", "boss_desc_cs": "Trpělivost předčí každý spěch.", "objective_type": "SCORE_RACE", "target_mult": 1.52, "gold": 148, "reward_en": "148 Fl + Folded Paper Crane", "reward_cs": "148 Fl + Skládaný papírový jeřáb", "narrative_en": "Share one calm final duel overlooking the silent sea.", "narrative_cs": "Užij si poslední tichý duel nad mořem.", "map_uv": Vector2(0.92, 0.30), "env_preset": "japan_1945_cove"},
	],

	"usa_2027": [
		{"encounter_idx": 0, "id": "USA_01_TERRACED_STAIRWAY", "era_id": "usa_2027", "city_id": "terraced_stairway", "city_name": "Terraced Stairway", "city_name_cs": "Terasové schodiště", "char_id": "usa_2027_horologist", "char_25d_id": "usa_2027_horologist", "stage_name": "Lens Grinder", "stage_name_cs": "Brusič čoček", "subtitle_en": "Alpine Dusk Ascent", "subtitle_cs": "Horský výstup", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "era", "encounter_rule": "TEMPORAL_ECHO", "boss_mod": "TEMPORAL_ECHO", "ai_strategy": "learner", "boss_desc": "Echoing rules alternate every 2 rounds.", "boss_desc_cs": "Pravidla ozvěny se střídají každá 2 kola.", "objective_type": "SCORE_RACE", "target_mult": 0.86, "gold": 42, "reward_en": "42 Fl + Brass Lens", "reward_cs": "42 Fl + Mosazná čočka", "narrative_en": "Climb carved granite steps beneath a starry twilight dome.", "narrative_cs": "Vystoupej po schodech pod hvězdnou kupoli.", "map_uv": Vector2(0.08, 0.56), "env_preset": "usa_2027_observatory"},
		{"encounter_idx": 1, "id": "USA_02_LENS_WORKSHOP", "era_id": "usa_2027", "city_id": "lens_workshop", "city_name": "Lens Workshop", "city_name_cs": "Dílna čoček", "char_id": "usa_2027_horologist", "char_25d_id": "usa_2027_horologist", "stage_name": "Optics Apprentice", "stage_name_cs": "Učedník optiky", "subtitle_en": "Clear Calibration", "subtitle_cs": "Čistá kalibrace", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "trial", "encounter_rule": "SHED_FIRST", "boss_mod": "SHED_FIRST", "ai_strategy": "defensive", "boss_desc": "Clear your hand cleanly before the lens shutter closes.", "boss_desc_cs": "Vyprázdni ruku před zavřením závěrky.", "objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.92, "gold": 46, "reward_en": "46 Fl + Prism Ring", "reward_cs": "46 Fl + Prizmatický kroužek", "narrative_en": "Warm brass lamps glint off hand-ground telescope prisms.", "narrative_cs": "Mosazné lampy září na broušených hranolech.", "map_uv": Vector2(0.17, 0.46), "env_preset": "usa_2027_observatory"},
		{"encounter_idx": 2, "id": "USA_03_PENDULUM_HALL", "era_id": "usa_2027", "city_id": "pendulum_hall", "city_name": "Pendulum Hall", "city_name_cs": "Síň kyvadla", "char_id": "usa_2027_horologist", "char_25d_id": "usa_2027_horologist", "stage_name": "Gear Keeper", "stage_name_cs": "Strážce ozubení", "subtitle_en": "Counterweight Wager", "subtitle_cs": "Sázka protizávaží", "encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false, "legacy_stage_idx": 0, "music_tier": "pact", "encounter_rule": "DOUBLE_WAGER_STAKES", "boss_mod": "DOUBLE_WAGER_STAKES", "ai_strategy": "unpredictable", "boss_desc": "High stakes swing cleanly with the brass pendulum.", "boss_desc_cs": "Vysoké sázky tikají s kyvadlem.", "objective_type": "GOLD_WAGER", "target_gold": 80, "target_mult": 1.00, "gold": 78, "reward_en": "78 Fl + Pendulum Coin", "reward_cs": "78 Fl + Mince kyvadla", "narrative_en": "A monumental brass weight ticks steadily across stone.", "narrative_cs": "Obří mosazné kyvadlo měří čas nad kamenem.", "map_uv": Vector2(0.26, 0.58), "env_preset": "usa_2027_observatory"},
		{"encounter_idx": 3, "id": "USA_04_BRASS_BALCONY", "era_id": "usa_2027", "city_id": "brass_balcony", "city_name": "Brass Balcony", "city_name_cs": "Mosazný balkon", "char_id": "usa_2027_horologist", "char_25d_id": "usa_2027_horologist", "stage_name": "Dome Steward", "stage_name_cs": "Správce kupole", "subtitle_en": "Echo Combo Burst", "subtitle_cs": "Ozvěnové kombo", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "era", "encounter_rule": "TEMPORAL_ECHO", "boss_mod": "TEMPORAL_ECHO", "ai_strategy": "strategic", "boss_desc": "Chain combos in rhythm with alternating echoes.", "boss_desc_cs": "Řetěz komba v rytmu ozvěn.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.08, "gold": 54, "reward_en": "54 Fl + Star Chart", "reward_cs": "54 Fl + Hvězdná mapa", "narrative_en": "Cold alpine stars shine clearly above the stone parapet.", "narrative_cs": "Horské hvězdy září nad kamennou římsou.", "map_uv": Vector2(0.36, 0.44), "env_preset": "usa_2027_observatory"},
		{"encounter_idx": 4, "id": "USA_05_ARCHIVE_RING", "era_id": "usa_2027", "city_id": "archive_ring", "city_name": "Circular Archive Ring", "city_name_cs": "Kruhový archiv", "char_id": "usa_2027_horologist", "char_25d_id": "usa_2027_horologist", "stage_name": "Record Keeper", "stage_name_cs": "Strážce záznamů", "subtitle_en": "Thirteen Eras Echo", "subtitle_cs": "Ozvěna třinácti ér", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "SOLAR_TERRACES", "boss_mod": "SOLAR_TERRACES", "ai_strategy": "strategic", "boss_desc": "Hold matching suit chains for four rhythmic rounds.", "boss_desc_cs": "Drž řetěz barev po čtyři kola.", "objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.16, "gold": 60, "reward_en": "60 Fl + Seal Index", "reward_cs": "60 Fl + Rejstřík pečetí", "narrative_en": "Twelve brass plaques celebrate every era you crossed.", "narrative_cs": "Dvanáct mosazných desek připomíná tvou cestu.", "map_uv": Vector2(0.46, 0.56), "env_preset": "usa_2027_observatory"},
		{"encounter_idx": 5, "id": "USA_06_VAELEN_DOME", "era_id": "usa_2027", "city_id": "vaelen_dome", "city_name": "Observatory Audit Desk", "city_name_cs": "Auditorův stůl", "char_id": "exp_vaelen", "char_25d_id": "exp_vaelen", "stage_name": "Auditor Vaelen", "stage_name_cs": "Auditor Vaelen", "subtitle_en": "Closing Balance Sheet", "subtitle_cs": "Závěrečná rozvaha", "encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true, "npc_personality": "UNINVITED_TAXMAN", "legacy_stage_idx": 1, "music_tier": "trial", "encounter_rule": "AUDITOR_INTEREST_TAX", "boss_mod": "AUDITOR_INTEREST_TAX", "ai_strategy": "strategic", "boss_desc": "One last audit before the chronometer console.", "boss_desc_cs": "Poslední audit před konzolí chronometru.", "objective_type": "SCORE_RACE", "target_mult": 1.24, "gold": 92, "reward_en": "92 Fl + Paid Receipt", "reward_cs": "92 Fl + Zaplacená stvrzenka", "narrative_en": "Vaelen tips his hat and opens the brass ledger one last time.", "narrative_cs": "Vaelen smekne a naposledy otevře knihu.", "map_uv": Vector2(0.56, 0.44), "env_preset": "usa_2027_observatory"},
		{"encounter_idx": 6, "id": "USA_07_STEAM_CONDUIT", "era_id": "usa_2027", "city_id": "steam_conduit", "city_name": "Mechanical Conduit", "city_name_cs": "Mechanické potrubí", "char_id": "usa_2027_horologist", "char_25d_id": "usa_2027_horologist", "stage_name": "Valve Mechanic", "stage_name_cs": "Mechanik ventilů", "subtitle_en": "Victorian Heritage", "subtitle_cs": "Viktoriánský odkaz", "encounter_type": "DUEL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "era", "encounter_rule": "STEAM_PRESSURE", "boss_mod": "STEAM_PRESSURE", "ai_strategy": "aggressive", "boss_desc": "Boiler rhythm charges your final card combos.", "boss_desc_cs": "Rytmus ventilů nabíjí finální komba.", "objective_type": "SCORE_RACE", "target_mult": 1.32, "gold": 68, "reward_en": "68 Fl + Brass Valve", "reward_cs": "68 Fl + Mosazný ventil", "narrative_en": "Riveted brass pipes feed power to the upright console.", "narrative_cs": "Nýtované trubky vedou sílu do konzole.", "map_uv": Vector2(0.66, 0.54), "env_preset": "usa_2027_observatory"},
		{"encounter_idx": 7, "id": "USA_08_DIAL_GALLERY", "era_id": "usa_2027", "city_id": "dial_gallery", "city_name": "Chronometer Dial Gallery", "city_name_cs": "Galerie ciferníků", "char_id": "usa_2027_horologist", "char_25d_id": "usa_2027_horologist", "stage_name": "Dial Calibrationist", "stage_name_cs": "Kalibrátor ciferníků", "subtitle_en": "Backwards Tick", "subtitle_cs": "Obrácený chod", "encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "trial", "encounter_rule": "RANK_INVERSION_TIDE", "boss_mod": "RANK_INVERSION_TIDE", "ai_strategy": "unpredictable", "boss_desc": "Time ticks backward—7s outscore Aces!", "boss_desc_cs": "Čas jde pozpátku — 7 přebíjí Eso!", "objective_type": "SCORE_RACE", "target_mult": 1.40, "gold": 74, "reward_en": "74 Fl + Reversed Hand", "reward_cs": "74 Fl + Obrácená ručička", "narrative_en": "Brass clock dials spin gently in counter-rotation.", "narrative_cs": "Mosazné ciferníky se tiše otáčejí.", "map_uv": Vector2(0.75, 0.42), "env_preset": "usa_2027_observatory"},
		{"encounter_idx": 8, "id": "USA_09_INNER_THRESHOLD", "era_id": "usa_2027", "city_id": "inner_threshold", "city_name": "Inner Dome Threshold", "city_name_cs": "Práh kupole", "char_id": "usa_2027_horologist", "char_25d_id": "usa_2027_horologist", "stage_name": "Chronometer Steward", "stage_name_cs": "Správce chronometru", "subtitle_en": "Last Toggle Switch", "subtitle_cs": "Poslední přepínač", "encounter_type": "ELITE", "is_boss": false, "is_optional": false, "legacy_stage_idx": 2, "music_tier": "elite", "encounter_rule": "TEMPEST_COMBO_CONTRACT", "boss_mod": "TEMPEST_COMBO_CONTRACT", "ai_strategy": "aggressive", "boss_desc": "Masterful combos unlock the manual pull-lever.", "boss_desc_cs": "Mistrovská komba odemknou hlavní páku.", "objective_type": "COMBO_CONTRACT", "target_combos": 2, "target_mult": 1.48, "gold": 84, "reward_en": "84 Fl + Brass Pull-Lever", "reward_cs": "84 Fl + Mosazná páka", "narrative_en": "The upright ~2.8m console hums warmly ahead.", "narrative_cs": "Vysoká mechanická konzole tiše hučí.", "map_uv": Vector2(0.84, 0.48), "env_preset": "usa_2027_observatory"},
		{"encounter_idx": 9, "id": "USA_10_HOROLOGIST_BOSS", "era_id": "usa_2027", "city_id": "chronometer_console", "city_name": "Observatory-Temple Console", "city_name_cs": "Konzole Observatoře-chrámu", "char_id": "usa_2027_horologist", "char_25d_id": "usa_2027_horologist", "stage_name": "The Horologist (CHAPTER 1 FINALE)", "stage_name_cs": "Hodinář času (FINÁLE KAPITOLY 1)", "subtitle_en": "Architect of the Chronometer", "subtitle_cs": "Architekt chronometru", "encounter_type": "BOSS", "is_boss": true, "is_optional": false, "legacy_stage_idx": 3, "music_tier": "boss", "encounter_rule": "TEMPORAL_ECHO", "boss_mod": "TEMPORAL_ECHO", "ai_strategy": "boss", "boss_desc": "Echoes every rule you mastered across 13 eras!", "boss_desc_cs": "Ozvěna všech pravidel ze 13 ér!", "objective_type": "SCORE_RACE", "target_mult": 1.56, "gold": 180, "reward_en": "180 Fl + Chapter 1 Victory", "reward_cs": "180 Fl + Vítězství v Kapitole 1", "narrative_en": "Play one joyful decisive round beside the brass chronometer console.", "narrative_cs": "Zahraj radostné závěrečné kolo u konzole chronometru.", "map_uv": Vector2(0.92, 0.30), "env_preset": "usa_2027_observatory"},
	],

	"prohibicia": [
		{
			"encounter_idx": 0, "id": "PRO_01_BROOKLYN", "era_id": "prohibicia",
			"city_id": "brooklyn", "city_name": "Brooklyn Docks", "city_name_cs": "Doky v Brooklynu",
			"char_id": "frank_nitti", "char_25d_id": "prohibicia_nitti",
			"stage_name": "Frank Nitti", "stage_name_cs": "Frank Nitti",
			"subtitle_en": "Speak-Low Basement", "subtitle_cs": "Tajný bar v suterénu",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "era",
			"encounter_rule": "SPEAKEASY_CONTRABAND", "boss_mod": "SPEAKEASY_CONTRABAND", "ai_strategy": "aggressive",
			"boss_desc": "Smuggle with 8s & Thieves (+8 Fl/+20 pts); keep purse <= 120 Fl to dodge T-Men.",
			"boss_desc_cs": "Osmičky a Zloději pašují zlaťáky; nad 120 Fl hrozí policejní razie.",
			"objective_type": "SCORE_RACE", "target_mult": 0.78, "gold": 34,
			"reward_en": "34 Fl + Syndicate Ledger Entry", "reward_cs": "34 Fl + Záznam syndikátu",
			"narrative_en": "Slip past the elevated rails of 1929 Brooklyn where Nitti controls the basement tables.",
			"narrative_cs": "Proklouzni pod noční nadzemkou v Brooklynu ke stolu Franka Nittiho.",
			"map_uv": Vector2(0.84, 0.28), "env_preset": "prohibicia_brooklyn",
		},
		{
			"encounter_idx": 1, "id": "PRO_02_EAST_RIVER", "era_id": "prohibicia",
			"city_id": "east_river", "city_name": "East River Tunnel", "city_name_cs": "Tunel East River",
			"char_id": "frank_nitti", "char_25d_id": "prohibicia_nitti",
			"stage_name": "Nitti, Bootlegger Boss", "stage_name_cs": "Nitti, Šéf pašeráků",
			"subtitle_en": "Midnight Whiskey Convoy", "subtitle_cs": "Půlnoční konvoj",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 0, "music_tier": "trial",
			"encounter_rule": "SPEAKEASY_CONTRABAND", "boss_mod": "SPEAKEASY_CONTRABAND", "ai_strategy": "aggressive",
			"boss_desc": "Sirens wailing! Smuggle 8s & Thieves and dump your hand first to evade spotlights.",
			"boss_desc_cs": "Houkají sirény! Propašuj 8 a Zloděje a vyprázdni ruku dřív než dorazí razie.",
			"objective_type": "EMPTY_HAND_FIRST", "target_mult": 0.90, "gold": 54,
			"reward_en": "54 Fl + Clean Getaway", "reward_cs": "54 Fl + Čistý únik",
			"narrative_en": "Outrun police headlights through Harlem's rain-slick contraband tunnels.",
			"narrative_cs": "Ujeď reflektorům federálů skrz deštivý pašerácký tunel.",
			"map_uv": Vector2(0.76, 0.48), "env_preset": "prohibicia_brooklyn",
		},
		{
			"encounter_idx": 2, "id": "PRO_03_TOMMY_TWOHATS", "era_id": "prohibicia",
			"city_id": "two_hats_room", "city_name": "Two-Hat Speakeasy", "city_name_cs": "Klub Dvou klobouků",
			"char_id": "exp_tommy_twohats", "char_25d_id": "exp_tommy_twohats",
			"stage_name": "Tommy 'Two-Hats' McGinty", "stage_name_cs": "Tommy ‚Dva klobouky‘",
			"subtitle_en": "Double-Hat Jackpot", "subtitle_cs": "Dvojitý jackpot Dvou klobouků",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_PROHIBICIA_TOMMY", "npc_personality": "CLUMSY_HIGHROLLER",
			"legacy_stage_idx": 0, "music_tier": "pact",
			"encounter_rule": "DOUBLE_WAGER_STAKES", "boss_mod": "DOUBLE_WAGER_STAKES", "ai_strategy": "unpredictable",
			"boss_desc": "Aces & 8s shower +15 Fl! Play an Ace to startle Tommy into spilling his hat pot.",
			"boss_desc_cs": "Esa a osmičky sypou +15 Fl! Eso vyklepne Tommymu jackpot z klobouku.",
			"objective_type": "GOLD_WAGER", "target_gold": 80, "target_mult": 1.15, "gold": 130,
			"reward_en": "130 Fl + Black Ledger + Lore 19", "reward_cs": "130 Fl + Černá kniha + Tradice 19",
			"narrative_en": "Face Chicago's jittery double-fedora high-roller in his neon velvet backroom.",
			"narrative_cs": "Oškubej nervózního hráče se dvěma klobouky v neonovém zákulisí.",
			"map_uv": Vector2(0.58, 0.64), "env_preset": "prohibicia_chicago",
		},
		{
			"encounter_idx": 3, "id": "PRO_04_CHICAGO", "era_id": "prohibicia",
			"city_id": "chicago", "city_name": "Chicago South Loop", "city_name_cs": "Chicago — Jižní smyčka",
			"char_id": "jake_guzik", "char_25d_id": "prohibicia_guzik",
			"stage_name": "Jake Guzik, Accountant", "stage_name_cs": "Jake Guzik, Účetní",
			"subtitle_en": "Lexington Neon Alley", "subtitle_cs": "Neonová ulička Chicaga",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "era",
			"encounter_rule": "SYNDICATE_CUT", "boss_mod": "SYNDICATE_CUT", "ai_strategy": "strategic",
			"boss_desc": "Solo plays pay 5% Outfit fee; 2+ Combos earn +30 Syndicate bonus!",
			"boss_desc_cs": "Sólo tah platí 5 % výpalné; kombo 2+ získá +30 b.!",
			"objective_type": "SCORE_RACE", "target_mult": 0.94, "gold": 46,
			"reward_en": "46 Fl + Outfit Ledger Relic", "reward_cs": "46 Fl + Účetní relikvie",
			"narrative_en": "Settle accounts with the Outfit's sharp-eyed bookkeeper in neon-lit Chicago.",
			"narrative_cs": "Vyrovnej účty s nejchytřejším účetním chicagského syndikátu.",
			"map_uv": Vector2(0.60, 0.28), "env_preset": "prohibicia_chicago",
		},
		{
			"encounter_idx": 4, "id": "PRO_05_UNION_STATION", "era_id": "prohibicia",
			"city_id": "union_station", "city_name": "Union Concourse", "city_name_cs": "Nádraží Union",
			"char_id": "jake_guzik", "char_25d_id": "prohibicia_guzik",
			"stage_name": "Jake Guzik, Syndicate Broker", "stage_name_cs": "Jake Guzik, Makléř",
			"subtitle_en": "Night Train Bribery Deal", "subtitle_cs": "Noční vlak a úplatky",
			"encounter_type": "EVENT_PACT", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 1, "music_tier": "pact",
			"encounter_rule": "FLORIN_BUYOUT", "boss_mod": "FLORIN_BUYOUT", "ai_strategy": "defensive",
			"boss_desc": "High-stakes rail buyout: outspend Guzik or overwhelm his ledger cleanly.",
			"boss_desc_cs": "Vysoká nádražní sázka — přetlač Guzika zlaťáky nebo čistou silou.",
			"objective_type": "GOLD_WAGER", "target_gold": 85, "target_mult": 1.08, "gold": 85,
			"reward_en": "85 Fl + Black Ledger +16", "reward_cs": "85 Fl + Černá kniha +16",
			"narrative_en": "Intercept syndicate couriers boarding the midnight steam express west.",
			"narrative_cs": "Zastav kurýry syndikátu na nástupišti půlnočního rychlíku.",
			"map_uv": Vector2(0.42, 0.42), "env_preset": "prohibicia_chicago",
		},
		{
			"encounter_idx": 5, "id": "PRO_06_VAELEN_VAULT", "era_id": "prohibicia",
			"city_id": "vault_cellar", "city_name": "Vault Accounting Cellar", "city_name_cs": "Účetní sklep trezoru",
			"char_id": "exp_vaelen", "char_25d_id": "exp_vaelen",
			"stage_name": "Auditor Vaelen", "stage_name_cs": "Auditor Vaelen",
			"subtitle_en": "Foreclosure at Midnight", "subtitle_cs": "Půlnoční exekuce",
			"encounter_type": "SIDE_CONTRACT", "is_boss": false, "is_optional": true,
			"contract_id": "SIDE_PROHIBICIA_VAELEN", "npc_personality": "UNINVITED_TAXMAN",
			"legacy_stage_idx": 1, "music_tier": "trial",
			"encounter_rule": "AUDITOR_INTEREST_TAX", "boss_mod": "AUDITOR_INTEREST_TAX", "ai_strategy": "defensive",
			"boss_desc": "Holding >5 cards charges -6 Fl compounding interest each round.",
			"boss_desc_cs": "Více než 5 karet spouští složený úrok -6 Fl za kolo.",
			"objective_type": "SCORE_RACE", "target_mult": 1.25, "gold": 140,
			"reward_en": "140 Fl + Black Ledger + Lore 22", "reward_cs": "140 Fl + Černá kniha + Tradice 22",
			"narrative_en": "Audit the Eternal Ledger's cold-eyed collector inside Chicago's underground vault.",
			"narrative_cs": "Utkej se s nemilosrdným auditorem věčného dluhu v podzemním trezoru.",
			"map_uv": Vector2(0.38, 0.72), "env_preset": "prohibicia_manhattan",
		},
		{
			"encounter_idx": 6, "id": "PRO_07_ALCATRAZ", "era_id": "prohibicia",
			"city_id": "alcatraz", "city_name": "Alcatraz", "city_name_cs": "Alcatraz",
			"char_id": "warden_rock", "char_25d_id": "prohibicia_warden",
			"stage_name": "Warden Johnston", "stage_name_cs": "Dozorce Johnston",
			"subtitle_en": "Cellblock — The Rock", "subtitle_cs": "Cely Skály",
			"encounter_type": "DUEL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "era",
			"encounter_rule": "CELLBLOCK_LOCKDOWN", "boss_mod": "CELLBLOCK_LOCKDOWN", "ai_strategy": "defensive",
			"boss_desc": "Solo normal plays lose -5 pts; break out with 3+ Combos or Wild Power Cards (x1.35)!",
			"boss_desc_cs": "Sólo běžné karty -5 b.; proraz 3+ komby či Divokými (x1,35)!",
			"objective_type": "SCORE_RACE", "target_mult": 1.12, "gold": 58,
			"reward_en": "58 Fl + Warden's Keyring", "reward_cs": "58 Fl + Dozorcův klíč",
			"narrative_en": "Shatter maximum-security lockdown across Alcatraz's iron cellblock gallery.",
			"narrative_cs": "Proraz přísnou uzávěru mezi železnými mřížemi věznice Alcatraz.",
			"map_uv": Vector2(0.14, 0.42), "env_preset": "prohibicia_manhattan",
		},
		{
			"encounter_idx": 7, "id": "PRO_08_SOLITARY_D", "era_id": "prohibicia",
			"city_id": "alcatraz_d", "city_name": "Cellblock D Wing", "city_name_cs": "Křídlo D — Samotka",
			"char_id": "warden_rock", "char_25d_id": "prohibicia_warden",
			"stage_name": "Warden Johnston, Iron Key", "stage_name_cs": "Dozorce Johnston, Železný klíč",
			"subtitle_en": "Blackout Siren Endurance", "subtitle_cs": "Výdrž pod vězeňskými sirénami",
			"encounter_type": "TACTICAL_TRIAL", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "trial",
			"encounter_rule": "ASH_COUNTDOWN", "boss_mod": "ASH_COUNTDOWN", "ai_strategy": "defensive",
			"boss_desc": "Survive 4 escalating lockdown rounds as cellblock pressure scorches both players.",
			"boss_desc_cs": "Přežij 4 stupňující se kola uzávěry v křídle D.",
			"objective_type": "SURVIVE_ROUNDS", "target_rounds": 4, "target_mult": 1.20, "gold": 80,
			"reward_en": "80 Fl + Escape Ferry Pass", "reward_cs": "80 Fl + Lístek přes záliv",
			"narrative_en": "Hold out under flickering searchlights inside Alcatraz's cold solitary wing.",
			"narrative_cs": "Vydrž pod blikajícími světlomety v chladném křídle D.",
			"map_uv": Vector2(0.18, 0.72), "env_preset": "prohibicia_manhattan",
		},
		{
			"encounter_idx": 8, "id": "PRO_09_BISCAYNE", "era_id": "prohibicia",
			"city_id": "biscayne_bay", "city_name": "Biscayne Pier", "city_name_cs": "Molo Biscayne",
			"char_id": "frank_nitti", "char_25d_id": "prohibicia_nitti",
			"stage_name": "Nitti's Velvet Bodyguard", "stage_name_cs": "Nittiho elitní stráž",
			"subtitle_en": "Final Bridge to Palm Island", "subtitle_cs": "Poslední most na Palm Island",
			"encounter_type": "ELITE", "is_boss": false, "is_optional": false,
			"legacy_stage_idx": 2, "music_tier": "elite",
			"encounter_rule": "TEMPEST_COMBO_CONTRACT", "boss_mod": "TEMPEST_COMBO_CONTRACT", "ai_strategy": "aggressive",
			"boss_desc": "Land 3 heavy Combo slams to breach the Syndicate's island limousine gate.",
			"boss_desc_cs": "Zahraj 3 drtivá komba a proraz bránu ostrovního sídla.",
			"objective_type": "COMBO_CONTRACT", "target_combos": 3, "target_mult": 1.28, "gold": 105,
			"reward_en": "105 Fl + Estate Invitation", "reward_cs": "105 Fl + Pozvánka na Palm Island",
			"narrative_en": "Clear the tommy-gun blockade guarding the private bridge to Capone's villa.",
			"narrative_cs": "Prolom poslední ochranku na mostě k sídlu samotného Al Capona.",
			"map_uv": Vector2(0.62, 0.82), "env_preset": "prohibicia_alcatraz",
		},
		{
			"encounter_idx": 9, "id": "PRO_10_PALM_ISLAND_BOSS", "era_id": "prohibicia",
			"city_id": "palm_island", "city_name": "Palm Island Estate", "city_name_cs": "Sídlo Palm Island",
			"char_id": "al_capone", "char_25d_id": "prohibicia_capone",
			"stage_name": "Alfonso Capone (FINAL BOSS)", "stage_name_cs": "Al Capone (HLAVNÍ BOSS)",
			"subtitle_en": "Fifth Seal Vault — Midnight Syndicate", "subtitle_cs": "Trezor Páté pečeti",
			"encounter_type": "BOSS", "is_boss": true, "is_optional": false,
			"legacy_stage_idx": 3, "music_tier": "boss",
			"encounter_rule": "DON_RACKETEER", "boss_mod": "DON_RACKETEER", "ai_strategy": "boss",
			"boss_desc": "Starts at +20 pts & +3 Seven Threat! Shatter the Fifth Seal to unlock Act VI.",
			"boss_desc_cs": "Začíná s +20 b. a útokem Sedmami! Zlomení Páté pečeti odemkne VI. Akt.",
			"objective_type": "SCORE_RACE", "target_mult": 1.35, "gold": 160,
			"reward_en": "160 Fl + Chronos & Tommy + Act VI", "reward_cs": "160 Fl + Chronos & Tommy + VI. Akt",
			"narrative_en": "Break the Fifth and Final Seal across Al Capone's vault table and face the Scribe.",
			"narrative_cs": "Zlom Pátou pečeť u Caponova trezorového stolu a odhal Bezejmenného písaře.",
			"map_uv": Vector2(0.84, 0.78), "env_preset": "prohibicia_alcatraz",
		},
	],
}


static func get_era_encounters(era_id: String) -> Array:
	if ENCOUNTERS_BY_ERA.has(era_id):
		return ENCOUNTERS_BY_ERA[era_id]
	return DEMO_ENCOUNTERS_BY_ERA.get(era_id, [])


static func get_encounter(era_id: String, enc_idx: int) -> Dictionary:
	var list: Array = get_era_encounters(era_id)
	if enc_idx >= 0 and enc_idx < list.size():
		return (list[enc_idx] as Dictionary).duplicate(true)
	return {}


static func get_all_encounters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for eid in LegacyCatalog.ERA_ORDER:
		for enc in get_era_encounters(eid):
			out.append((enc as Dictionary).duplicate(true))
	return out


static func legacy_stage_to_encounter_idx(legacy_stage: int) -> int:
	match clampi(legacy_stage, 0, 3):
		0: return 0
		1: return 3
		2: return 6
		_: return 9


static func encounter_idx_to_legacy_stage(enc_idx: int) -> int:
	if enc_idx >= 9:
		return 3
	if enc_idx >= 6:
		return 2
	if enc_idx >= 3:
		return 1
	return 0


static func get_completed_set(prof: Dictionary, era_id: String) -> Array[int]:
	var raw_map = prof.get("completed_encounters", {})
	var out: Array[int] = []
	if raw_map is Dictionary and raw_map.has(era_id) and raw_map[era_id] is Array:
		for v in raw_map[era_id]:
			var idx := clampi(int(v), 0, 9)
			if not (idx in out):
				out.append(idx)
	out.sort()
	return out


static func is_encounter_completed(prof: Dictionary, era_id: String, enc_idx: int) -> bool:
	var ec_map: Dictionary = prof.get("era_cleared", {}) if prof.get("era_cleared", {}) is Dictionary else {}
	if bool(ec_map.get(era_id, false)):
		return true
	var done := get_completed_set(prof, era_id)
	if enc_idx in done:
		return true
	var cur := int((prof.get("era_encounter_idx", {}) as Dictionary).get(era_id, 0))
	return enc_idx < cur


static func next_main_encounter_idx(era_id: String, cur_enc_idx: int) -> int:
	var max_idx := maxi(0, get_era_encounters(era_id).size() - 1)
	var nx := clampi(cur_enc_idx + 1, 0, max_idx)
	while nx < max_idx and bool(get_encounter(era_id, nx).get("is_optional", false)):
		nx += 1
	return nx


static func is_encounter_unlocked(prof: Dictionary, era_id: String, enc_idx: int) -> bool:
	var total := get_era_encounters(era_id).size()
	var max_idx := maxi(0, total - 1)
	if enc_idx < 0 or enc_idx >= total:
		return false
	if LegacyCatalog.is_dev_unlock_all_campaigns_enabled() and (era_id in LegacyCatalog.ALL_PLAYABLE_ERAS):
		return enc_idx < total
	var era_unlocked := LegacyCatalog.is_demo_era_unlocked(prof, era_id) if (LegacyCatalog.is_demo_build() and (era_id in LegacyCatalog.DEMO_CAMPAIGN_ORDER)) else LegacyCatalog.is_era_unlocked(prof, era_id)
	if not era_unlocked:
		return false
	var ec_map: Dictionary = prof.get("era_cleared", {}) if prof.get("era_cleared", {}) is Dictionary else {}
	if bool(ec_map.get(era_id, false)):
		return true
	var cur := clampi(int((prof.get("era_encounter_idx", {}) as Dictionary).get(era_id, 0)), 0, max_idx)
	# If saved progress sits on an optional stop index (e.g. idx 2 or 5), unlock through the next main road stop
	while cur < max_idx and bool(get_encounter(era_id, cur).get("is_optional", false)):
		cur += 1
	# Optional side contracts at indices 2 & 5 unlock alongside the chapter segment (one step ahead of main road)
	var enc := get_encounter(era_id, enc_idx)
	if bool(enc.get("is_optional", false)):
		return enc_idx <= cur + 1
	return enc_idx <= cur


static func get_active_encounter_idx(prof: Dictionary, era_id: String) -> int:
	var max_idx := maxi(0, get_era_encounters(era_id).size() - 1)
	var ec_map: Dictionary = prof.get("era_cleared", {}) if prof.get("era_cleared", {}) is Dictionary else {}
	if bool(ec_map.get(era_id, false)):
		return max_idx
	var raw_cur := int((prof.get("era_encounter_idx", {}) as Dictionary).get(era_id, -1))
	if raw_cur >= 0:
		return clampi(raw_cur, 0, max_idx)
	var leg := int((prof.get("era_stage", {}) as Dictionary).get(era_id, 0))
	return clampi(legacy_stage_to_encounter_idx(leg), 0, max_idx)


static func get_era_completion_count(prof: Dictionary, era_id: String) -> int:
	var total := get_era_encounters(era_id).size()
	var ec_map: Dictionary = prof.get("era_cleared", {}) if prof.get("era_cleared", {}) is Dictionary else {}
	if bool(ec_map.get(era_id, false)):
		return total
	var done := get_completed_set(prof, era_id)
	var cur := get_active_encounter_idx(prof, era_id)
	var cnt := 0
	for i in range(total):
		if (i in done) or (i < cur):
			cnt += 1
	return cnt


static func compute_encounter_target_score(era_id: String, enc_idx: int, ascension: int, difficulty: String = "traveler") -> int:
	var enc := get_encounter(era_id, enc_idx)
	var leg_idx := int(enc.get("legacy_stage_idx", encounter_idx_to_legacy_stage(enc_idx)))
	var base := LegacyCatalog.compute_target_score(era_id, leg_idx, ascension, 0, difficulty)
	var mult := float(enc.get("target_mult", 1.0))
	var leg_stages: Array = LegacyCatalog.ERA_STAGES.get(era_id, [])
	var leg_mult := float(leg_stages[leg_idx].get("target_mult", 1.0)) if (leg_idx >= 0 and leg_idx < leg_stages.size()) else 1.0
	if leg_mult > 0.01 and not is_equal_approx(mult, leg_mult):
		base = int(round(float(base) * (mult / leg_mult)))
	return maxi(45, base)


static func get_era_route_graph(era_id: String) -> Dictionary:
	var list: Array = get_era_encounters(era_id)
	var nodes: Array[Dictionary] = []
	var edges: Array[Dictionary] = []
	for i in range(list.size()):
		var enc: Dictionary = list[i]
		nodes.append({
			"idx": i,
			"id": str(enc.get("id", "")),
			"city_id": str(enc.get("city_id", "")),
			"map_uv": enc.get("map_uv", Vector2.ZERO),
			"is_optional": bool(enc.get("is_optional", false)),
			"is_boss": bool(enc.get("is_boss", false)),
		})
		if i < list.size() - 1:
			edges.append({"from": i, "to": i + 1})
	return {
		"era_id": era_id,
		"start_idx": 0 if not nodes.is_empty() else -1,
		"end_idx": nodes.size() - 1,
		"nodes": nodes,
		"edges": edges,
	}


static func _seg_ccw(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (c.y - a.y) * (b.x - a.x) - (b.y - a.y) * (c.x - a.x)


static func _segments_intersect(a1: Vector2, a2: Vector2, b1: Vector2, b2: Vector2) -> bool:
	var d1 := _seg_ccw(a1, b1, b2)
	var d2 := _seg_ccw(a2, b1, b2)
	var d3 := _seg_ccw(a1, a2, b1)
	var d4 := _seg_ccw(a1, a2, b2)
	return ((d1 > 0.0 and d2 < 0.0) or (d1 < 0.0 and d2 > 0.0)) and ((d3 > 0.0 and d4 < 0.0) or (d3 < 0.0 and d4 > 0.0))


static func validate_linear_route(era_id: String) -> Dictionary:
	var graph := get_era_route_graph(era_id)
	var nodes: Array = graph.get("nodes", [])
	var edges: Array = graph.get("edges", [])
	var errors: Array[String] = []
	var n := nodes.size()
	if n < 2:
		errors.append("Route has fewer than 2 nodes")
		return {"valid": false, "has_cycle": false, "start_idx": -1, "end_idx": -1, "intersections": 0, "start_to_end_span": 0.0, "errors": errors}

	var in_deg: Array[int] = []
	var out_deg: Array[int] = []
	var adj: Array[Array] = []
	for _i in range(n):
		in_deg.append(0)
		out_deg.append(0)
		adj.append([])

	for e_v in edges:
		var e: Dictionary = e_v
		var u := int(e.get("from", -1))
		var v := int(e.get("to", -1))
		if u < 0 or u >= n or v < 0 or v >= n:
			errors.append("Edge out of bounds: %d -> %d" % [u, v])
			continue
		if u == v:
			errors.append("Self-loop detected at node %d" % u)
		adj[u].append(v)
		out_deg[u] += 1
		in_deg[v] += 1

	var starts: Array[int] = []
	var ends: Array[int] = []
	for i in range(n):
		if in_deg[i] == 0:
			starts.append(i)
		if out_deg[i] == 0:
			ends.append(i)
	if starts.size() != 1 or starts[0] != 0:
		errors.append("Expected unique start node at idx 0, got %s" % str(starts))
	if ends.size() != 1 or ends[0] != n - 1:
		errors.append("Expected unique end node at idx %d, got %s" % [n - 1, str(ends)])

	# Kahn's topological sort cycle detection & reachability
	var in_work := in_deg.duplicate()
	var queue: Array[int] = []
	for s in starts:
		queue.append(s)
	var visited_topo := 0
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		visited_topo += 1
		for nxt in adj[cur]:
			in_work[nxt] -= 1
			if in_work[nxt] == 0:
				queue.append(nxt)
	var has_cycle := (visited_topo != n)
	if has_cycle:
		errors.append("Cycle detected in route graph (topo visited %d / %d)" % [visited_topo, n])

	# 2D non-intersection & non-loop-back geometric check
	var intersections := 0
	for i in range(edges.size()):
		var e1: Dictionary = edges[i]
		var a1 := nodes[int(e1["from"])]["map_uv"] as Vector2
		var a2 := nodes[int(e1["to"])]["map_uv"] as Vector2
		for j in range(i + 2, edges.size()):
			var e2: Dictionary = edges[j]
			var b1 := nodes[int(e2["from"])]["map_uv"] as Vector2
			var b2 := nodes[int(e2["to"])]["map_uv"] as Vector2
			if _segments_intersect(a1, a2, b1, b2):
				intersections += 1
	if intersections > 0:
		errors.append("Route edges intersect %d time(s)" % intersections)

	var p_start := nodes[0]["map_uv"] as Vector2
	var p_end := nodes[n - 1]["map_uv"] as Vector2
	var span_vec := p_end - p_start
	var span := span_vec.length()
	if span < 0.65:
		errors.append("Start-to-end span %.3f < 0.65 (route looks closed/cramped)" % span)
	var forward_dir := span_vec.normalized() if span > 0.001 else Vector2.RIGHT
	for i in range(edges.size()):
		var e: Dictionary = edges[i]
		var u_p := nodes[int(e["from"])]["map_uv"] as Vector2
		var v_p := nodes[int(e["to"])]["map_uv"] as Vector2
		if (v_p - u_p).dot(forward_dir) <= 0.0:
			errors.append("Edge %d->%d reverses away from final destination" % [int(e["from"]), int(e["to"])])

	return {
		"valid": errors.is_empty(),
		"has_cycle": has_cycle,
		"start_idx": starts[0] if not starts.is_empty() else -1,
		"end_idx": ends[0] if not ends.is_empty() else -1,
		"intersections": intersections,
		"start_to_end_span": span,
		"errors": errors,
	}


# ---------------------------------------------------------------------------
# Master Storyline Registry (Chapter 1: 2027 Time-Machine Anomaly, 13 Eras)
# Battle Cats-style chapter progression; Era Guardians guard their era
# without exploiting time anomalies.
# ---------------------------------------------------------------------------
const CHAPTERS := {
	"chapter_1": {
		"id": "chapter_1",
		"order": 1,
		"title_en": "Chapter 1: The Shattered Timeline",
		"title_cs": "Kapitola 1: Rozbitá časová osa",
		"status": "active",
	},
	"chapter_2": {
		"id": "chapter_2",
		"order": 2,
		"title_en": "Chapter 2: Paradox Loop",
		"title_cs": "Kapitola 2: Paradoxní smyčka",
		"status": "planned",
	},
}

const MASTER_TIMELINE_CHAPTER_1: Array[Dictionary] = [
	{"idx": 1, "act": "act_1", "branch": "main", "era_id": "pravek_ua", "status": "playable", "period_en": "~15,000 BC", "period_cs": "cca 15 000 př. n. l.", "title_en": "Prehistory — Ukraine", "title_cs": "Pravěk — Ukrajina"},
	{"idx": 2, "act": "act_1", "branch": "main", "era_id": "antika", "status": "playable", "period_en": "~1279–1213 BC", "period_cs": "~1279–1213 př. n. l.", "title_en": "Ancient Egypt", "title_cs": "Starověký Egypt"},
	{"idx": 3, "act": "act_1", "branch": "main", "era_id": "rim", "status": "playable", "period_en": "49–44 BC", "period_cs": "49–44 př. n. l.", "title_en": "Imperial Rome", "title_cs": "Antický Řím"},
	{"idx": 4, "act": "act_1", "branch": "main", "era_id": "vikings", "status": "playable", "period_en": "~850–1014 AD", "period_cs": "~850–1014 n. l.", "title_en": "Vikings — Scandinavia & North Sea", "title_cs": "Vikingové — Skandinávie & Severní moře"},
	{"idx": 5, "act": "act_2", "branch": "main", "era_id": "stredovek", "status": "playable_expand", "period_en": "1271–1357 AD", "period_cs": "1271–1357 n. l.", "title_en": "Medieval — Marco Polo, Prester John & Bohemia", "title_cs": "Středověk — Marco Polo, Kněz Jan & Čechy"},
	{"idx": 6, "act": "act_2", "branch": "west", "era_id": "inca", "status": "playable", "period_en": "~1438–1490 AD", "period_cs": "~1438–1490 n. l.", "title_en": "Inca Empire — Andes & Machu Picchu", "title_cs": "Incká říše — Andy & Machu Picchu"},
	{"idx": 7, "act": "act_2", "branch": "west", "era_id": "objavy", "status": "playable_expand", "period_en": "1492–1720 AD", "period_cs": "1492–1720 n. l.", "title_en": "Caribbean — Columbus & Piracy", "title_cs": "Karibské ostrovy — Kolumbus & Pirátství"},
	{"idx": 8, "act": "act_2", "branch": "east", "era_id": "samurai", "status": "playable", "period_en": "~1580–1635 AD", "period_cs": "~1580–1635 n. l.", "title_en": "Samurai — Feudal Japan", "title_cs": "Samurajové — Feudální Japonsko"},
	{"idx": 9, "act": "act_2", "branch": "east", "era_id": "pacific", "status": "playable", "period_en": "~1750–1790 AD", "period_cs": "~1750–1790 n. l.", "title_en": "Maori & Pacific — Polynesia / Aotearoa", "title_cs": "Maorové & Pacifik — Polynésie / Aotearoa"},
	{"idx": 10, "act": "act_3", "branch": "main", "era_id": "england_industrial", "status": "playable", "period_en": "~1830–1880 AD", "period_cs": "~1830–1880 n. l.", "title_en": "Industrial Revolution — England", "title_cs": "Průmyslová revoluce — Anglie"},
	{"idx": 11, "act": "act_3", "branch": "main", "era_id": "prohibicia", "status": "playable", "period_en": "1929 AD", "period_cs": "1929 n. l.", "title_en": "Chicago — Prohibition", "title_cs": "Chicago — Prohibice"},
	{"idx": 12, "act": "act_3", "branch": "main", "era_id": "japan_1945", "status": "playable", "period_en": "Summer 1945", "period_cs": "léto 1945", "title_en": "World War II — Japan", "title_cs": "2. světová válka — Japonsko"},
	{"idx": 13, "act": "finale", "branch": "main", "era_id": "usa_2027", "status": "playable", "period_en": "Peak Era", "period_cs": "Vrcholná éra", "title_en": "Mountain Observatory-Temple — Time Machine", "title_cs": "Horská observatoř-chrám — Stroj času"},
]

static func get_master_timeline(chapter_id: String = "chapter_1") -> Array[Dictionary]:
	if chapter_id == "chapter_1":
		return MASTER_TIMELINE_CHAPTER_1
	return []
