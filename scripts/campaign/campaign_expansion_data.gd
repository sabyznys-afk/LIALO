class_name CampaignExpansionData
extends RefCounted
## Milestone 3 Creative Campaign Expansion Registry for LIALO v0.4.0+.
## Defines 10 core + 2 v0.4.2 optional Side Contracts, Act VI: The Sixth Locked Door,
## and 10 core + 4 contextual v0.4.2 Tavern Events with Faction Reputation, Lore, Gold,
## Infusion, Achievement, and NPC Memory outcomes.

const CharacterRelationshipSystem := preload("res://scripts/campaign/character_relationship_system.gd")

const SIDE_CONTRACTS := [
	# ERA 1 — ANTIQUITY
	{
		"id": "SIDE_ANTIKA_PTOLEMOS",
		"era_id": "antika",
		"visual_era_id": "antika",
		"city_en": "Archive Annex IV",
		"city_cs": "Archivní přístavba IV",
		"title_en": "Jar IV & The Missing Lenses",
		"title_cs": "Džbán IV a ztracené brýle",
		"opponent_en": "Scribe Ptolemos",
		"opponent_cs": "Písař Ptolemos",
		"desc_en": "Ptolemos insists your Gula coins are ceremonial radishes. Bells mint extra Florins under Papyrus Auction!",
		"desc_cs": "Ptolemos tvrdí, že vaše kulové karty jsou ředkvičky. Kule nesou zlaťáky v dražbě papyrů!",
		"npc_personality": "NEARSIGHTED_SCRIBE",
		"encounter_rule": "PAPYRUS_AUCTION",
		"objective_type": "SCORE_RACE",
		"target_mult": 0.95,
		"gold": 65,
		"lore_id": "LORE_03",
		"faction_id": "FAC_SOLAR_SCRIBES",
		"rep": 18,
		"achievement_id": "ACH_SPECTACLES_FOUND",
	},
	{
		"id": "SIDE_ANTIKA_TIDE",
		"era_id": "antika",
		"visual_era_id": "antika",
		"city_en": "Sundial Courtyard",
		"city_cs": "Nádvoří slunečních hodin",
		"title_en": "Solar Ledger Inversion",
		"title_cs": "Sluneční převrácení účtů",
		"opponent_en": "Auditor Vaelen",
		"opponent_cs": "Auditor Vaelen",
		"desc_en": "Topsy-Turvy Tide flips card weights upside down: 7s strike for 20 base chips while Aces score only 7!",
		"desc_cs": "Obrácená hodnota otočí hodnoty karet: sedmičky dávají 20 bodů, esa jen 7!",
		"npc_personality": "UNINVITED_TAXMAN",
		"encounter_rule": "RANK_INVERSION_TIDE",
		"objective_type": "SCORE_RACE",
		"target_mult": 1.05,
		"gold": 70,
		"lore_id": "LORE_05",
		"faction_id": "FAC_SOLAR_SCRIBES",
		"rep": 14,
		"achievement_id": "",
	},
	# ERA 2 — ROME
	{
		"id": "SIDE_RIM_VEXILLUS",
		"era_id": "rim",
		"visual_era_id": "rim",
		"city_en": "Subcommittee Rotunda",
		"city_cs": "Rotunda podvýboru",
		"title_en": "The Forty-Second Zoning Writ",
		"title_cs": "Dvaačtyřicátý výnos o zónách",
		"opponent_en": "Senator Marcus Vexillus",
		"opponent_cs": "Senátor Marcus Vexillus",
		"desc_en": "Solo number cards trigger a Senate Filibuster tariff; chain 2+ card combos to shatter procedural red tape.",
		"desc_cs": "Samotné číselné karty platí senátní daň; prolomte obstrukci kombinací 2+ karet.",
		"npc_personality": "BUREAUCRAT_FILIBUSTER",
		"encounter_rule": "SENATE_FILIBUSTER",
		"objective_type": "COMBO_CONTRACT",
		"target_combos": 2,
		"target_mult": 1.0,
		"gold": 80,
		"lore_id": "LORE_06",
		"faction_id": "FAC_IRON_CURIA",
		"rep": 18,
		"achievement_id": "",
	},
	{
		"id": "SIDE_RIM_ASH",
		"era_id": "rim",
		"visual_era_id": "rim",
		"city_en": "Ember Hypocaust",
		"city_cs": "Žhavé hypokaustum",
		"title_en": "Outlast the Iron Hourglass",
		"title_cs": "Přežít železné hodiny",
		"opponent_en": "Ash Praetorian",
		"opponent_cs": "Popelavý pretorián",
		"desc_en": "Ash Hourglass amplifies score each round (+15%/round) but scorches both sides past Round 5. Survive 4 rounds!",
		"desc_cs": "Popelavé hodiny násobí skóre každé kolo (+15 %), od 5. kola však pálí oba hráče. Přežijte 4 kola!",
		"npc_personality": "BUREAUCRAT_FILIBUSTER",
		"encounter_rule": "ASH_COUNTDOWN",
		"objective_type": "SURVIVE_ROUNDS",
		"target_rounds": 4,
		"target_mult": 1.1,
		"gold": 85,
		"lore_id": "LORE_09",
		"faction_id": "FAC_IRON_CURIA",
		"rep": 15,
		"achievement_id": "",
	},
	# ERA 3 — MEDIEVAL BOHEMIA
	{
		"id": "SIDE_STREDOVEK_BARNABAS",
		"era_id": "stredovek",
		"visual_era_id": "stredovek",
		"city_en": "Golden Goose Counting House",
		"city_cs": "Účtárna Zlaté husy",
		"title_en": "Seven Cloaks & Velvet Cash",
		"title_cs": "Sedm plášťů a sametová hotovost",
		"opponent_en": "Lord Barnabáš of the Golden Goose",
		"opponent_cs": "Pan Barnabáš ze Zlaté husy",
		"desc_en": "Outrageously wealthy baron! Use the Live Bribe button to strip his shields — or defeat him bribe-free for Velvet Refusal!",
		"desc_cs": "Pohádkově bohatý magnát! Uplaťte ho tlačítkem Úplatek — nebo vyhrajete čestně bez úplatku pro zvláštní titul!",
		"npc_personality": "WEALTHY_BARON",
		"encounter_rule": "FLORIN_BUYOUT",
		"objective_type": "GOLD_WAGER",
		"target_gold": 60,
		"target_mult": 1.15,
		"gold": 120,
		"lore_id": "LORE_12",
		"faction_id": "FAC_BOHEMIAN_GUILD",
		"rep": 20,
		"achievement_id": "",
		"no_bribe_achievement_id": "ACH_NO_BRIBE_BARON",
	},
	{
		"id": "SIDE_STREDOVEK_ZDISLAVA",
		"era_id": "stredovek",
		"visual_era_id": "stredovek",
		"city_en": "Kutná Hora Alembic Loft",
		"city_cs": "Laboratoř v Kutné Hoře",
		"title_en": "Alembic of Shifting Ink",
		"title_cs": "Křivule proměnlivého inkoustu",
		"opponent_en": "Lady Zdislava of Kutná Hora",
		"opponent_cs": "Paní Zdislava z Kutné Hory",
		"desc_en": "Every 2 rounds the ruling suit rotates clockwise automatically. Adapt your hand to Zdislava's catalyst.",
		"desc_cs": "Každá 2 kola se vládnoucí barva sama protočí po směru ručiček. Přizpůsobte se katalyzátoru.",
		"npc_personality": "ALCHEMIST_SAVANT",
		"encounter_rule": "ALCHEMIST_TRANSMUTE",
		"objective_type": "SCORE_RACE",
		"target_mult": 1.12,
		"gold": 95,
		"lore_id": "LORE_13",
		"faction_id": "FAC_BOHEMIAN_GUILD",
		"rep": 20,
		"achievement_id": "",
	},
	# ERA 4 — AGE OF DISCOVERY
	{
		"id": "SIDE_OBJAVY_BOB",
		"era_id": "objavy",
		"visual_era_id": "objavy",
		"city_en": "Herring Hold Cove",
		"city_cs": "Zátoka slanečků",
		"title_en": "True Prší Contraband Dash",
		"title_cs": "Pašerácký závod Prší",
		"opponent_en": "First Mate Barnacle Bob",
		"opponent_cs": "První důstojník Barnacle Bob",
		"desc_en": "Forget score! Empty your hand cleanly before Barnacle Bob dumps his pickled herring barrel!",
		"desc_cs": "Zapomeňte na body! Odhoďte všechny karty z ruky dřív než Barnacle Bob vysype sud sleďů!",
		"npc_personality": "SMUGGLER_RACER",
		"encounter_rule": "SHED_FIRST",
		"objective_type": "EMPTY_HAND_FIRST",
		"target_mult": 1.0,
		"gold": 105,
		"lore_id": "LORE_17",
		"faction_id": "FAC_TEMPEST_BRETHREN",
		"rep": 20,
		"achievement_id": "ACH_SURVIVE_SHED",
	},
	{
		"id": "SIDE_OBJAVY_TEMPEST",
		"era_id": "objavy",
		"visual_era_id": "objavy",
		"city_en": "Squall's Crow's Nest",
		"city_cs": "Vraní hnízdo bouře",
		"title_en": "Gale-Force Volley Pact",
		"title_cs": "Bouřná smlouva salvy",
		"opponent_en": "Quartermaster Squall",
		"opponent_cs": "Kormidelník Bouře",
		"desc_en": "Multi-card volleys gain x1.35 gale multiplier. Land 3 combos and crush the Tempest gauge!",
		"desc_cs": "Vícekartové salvy získávají násobitel bouře x1,35. Zahrajte 3 kombinace a zvítězte!",
		"npc_personality": "SMUGGLER_RACER",
		"encounter_rule": "TEMPEST_COMBO_CONTRACT",
		"objective_type": "COMBO_CONTRACT",
		"target_combos": 3,
		"target_mult": 1.18,
		"gold": 110,
		"lore_id": "LORE_16",
		"faction_id": "FAC_TEMPEST_BRETHREN",
		"rep": 16,
		"achievement_id": "",
	},
	# ERA 5 — PROHIBITION 1929
	{
		"id": "SIDE_PROHIBICIA_TOMMY",
		"era_id": "prohibicia",
		"visual_era_id": "prohibicia",
		"city_en": "Two-Hat Speakeasy Backroom",
		"city_cs": "Zákulisí Dvou klobouků",
		"title_en": "Tommy's Double-Hat Jackpot",
		"title_cs": "Dvojitý jackpot Dvou klobouků",
		"opponent_en": "Tommy 'Two-Hats' McGinty",
		"opponent_cs": "Tommy ‚Dva klobouky‘ McGinty",
		"desc_en": "Eights and Aces shower +15 Fl! Play an Ace to startle Tommy into spilling his spare hat jackpot.",
		"desc_cs": "Osmičky a esa sypou +15 Fl! Zahrajte eso a vyklepněte Tommymu jackpot z druhého klobouku.",
		"npc_personality": "CLUMSY_HIGHROLLER",
		"encounter_rule": "DOUBLE_WAGER_STAKES",
		"objective_type": "GOLD_WAGER",
		"target_gold": 80,
		"target_mult": 1.15,
		"gold": 130,
		"lore_id": "LORE_19",
		"faction_id": "FAC_BLACK_LEDGER",
		"rep": 18,
		"achievement_id": "",
	},
	{
		"id": "SIDE_PROHIBICIA_VAELEN",
		"era_id": "prohibicia",
		"visual_era_id": "prohibicia",
		"city_en": "Vault Accounting Cellar",
		"city_cs": "Účetní sklep trezoru",
		"title_en": "Foreclosure at Midnight",
		"title_cs": "Půlnoční exekuce",
		"opponent_en": "Auditor Vaelen",
		"opponent_cs": "Auditor Vaelen",
		"desc_en": "Auditor Vaelen taxes every bloated hand (> 5 cards costs -6 Fl/round). Trim your hand and settle the arrears.",
		"desc_cs": "Auditor Vaelen daní přeplněnou ruku (> 5 karet stojí -6 Fl/kolo). Ztenčete ruku a vyrovnejte dluh.",
		"npc_personality": "UNINVITED_TAXMAN",
		"encounter_rule": "AUDITOR_INTEREST_TAX",
		"objective_type": "SCORE_RACE",
		"target_mult": 1.25,
		"gold": 140,
		"lore_id": "LORE_22",
		"faction_id": "FAC_BLACK_LEDGER",
		"rep": 22,
		"achievement_id": "",
	},
]

const ACT_VI_CONTRACT := {
	"id": "SIDE_ACT_VI_SCRIBES_DOOR",
	"era_id": "act_vi",
	"visual_era_id": "stredovek",
	"city_en": "The Cellar Below Page Zero",
	"city_cs": "Sklepení pod Nultou stranou",
	"title_en": "ACT VI — The Sixth Locked Door",
	"title_cs": "VI. AKT — Šesté zamčené dveře",
	"opponent_en": "The Unnamed Scribe",
	"opponent_cs": "Bezejmenný písař",
	"desc_en": "Reality rotates every round through Inverted Ranks -> Tempest Volley -> Ash Countdown. Settle Page Zero!",
	"desc_cs": "Zákony se každé kolo otáčejí: Obrácené hodnoty -> Bouřná salva -> Popelavé hodiny. Vyrovnejte Nultou stranu!",
	"npc_personality": "UNNAMED_SCRIBE",
	"encounter_rule": "ACT_VI_CAROUSEL",
	"objective_type": "SCORE_RACE",
	"target_mult": 1.50,
	"gold": 250,
	"lore_id": "LORE_25",
	"faction_id": "FAC_BOHEMIAN_GUILD",
	"rep": 30,
	"achievement_id": "ACH_SIXTH_DOOR",
}

const EXTRA_CONTRACTS := [
	{
		"id": "SIDE_STREDOVEK_KARLSTEJN_HONOR",
		"era_id": "stredovek",
		"visual_era_id": "stredovek",
		"city_en": "Karlštejn Painted Scaffolding",
		"city_cs": "Lešení kaple na Karlštejně",
		"title_en": "Lists Beneath the Gold-Leaf Vault",
		"title_cs": "Rytířská čest pod zlatou klenbou",
		"opponent_en": "Lady Zdislava (Lists Patron)",
		"opponent_cs": "Paní Zdislava (Patronka turnaje)",
		"desc_en": "Tournament Chivalry: Court cards earn +14 Honor pts and Jacks build Shields; complete 2 Combos & hit Target!",
		"desc_cs": "Rytířské turnajové právo: Dvorní karty mají +14 b. a Spodci kujou štít; zahraj 2 kombinace!",
		"npc_personality": "ALCHEMIST_SAVANT",
		"encounter_rule": "TOURNEY_CHIVALRY",
		"objective_type": "COMBO_CONTRACT",
		"target_combos": 2,
		"target_mult": 1.15,
		"gold": 115,
		"lore_id": "LORE_14",
		"faction_id": "FAC_BOHEMIAN_GUILD",
		"rep": 22,
		"achievement_id": "",
	},
	{
		"id": "SIDE_OBJAVY_POWDER_FUSE_WAGER",
		"era_id": "objavy",
		"visual_era_id": "objavy",
		"city_en": "Tortuga Powder Wharf",
		"city_cs": "Prachové molo v Tortuze",
		"title_en": "Five-Card Fuse & Cutlass Stake",
		"title_cs": "Pětikartová rozbuška a sázka",
		"opponent_en": "First Mate Barnacle Bob",
		"opponent_cs": "První důstojník Barnacle Bob",
		"desc_en": "Black Powder Fuse: Every 5th card slammed blasts for +28 pts & shatters shields; finish holding >= 95 Fl!",
		"desc_cs": "Rozbuška soudku prachu: Každá 5. karta vybuchne za +28 b.; vyhraj s alespoň 95 Fl!",
		"npc_personality": "SMUGGLER_RACER",
		"encounter_rule": "POWDER_KEG_FUSE",
		"objective_type": "GOLD_WAGER",
		"target_gold": 95,
		"target_mult": 1.15,
		"gold": 125,
		"lore_id": "LORE_17",
		"faction_id": "FAC_TEMPEST_BRETHREN",
		"rep": 24,
		"achievement_id": "",
	},
]

const EXTRA_EVENTS := [
	{
		"id": "EVT_REP_CURIA_SUBPOENA",
		"era_id": "rim",
		"speaker_en": "Iron Curia Bailiff",
		"speaker_cs": "Soudní vykonavatel Železné kurie",
		"title_en": "Curia Writ of Distraint",
		"title_cs": "Předvolání Železné kurie",
		"body_en": "Word of your defiance toward the Iron Curia reached their bailiffs. One nails a scarlet tax seal to your tavern door before dawn.",
		"body_cs": "Zprávy o vašem vzdoru proti Železné kurii dolehly až k jejím vykonavatelům. Jeden přibije na dveře krčmy rudou pečeť.",
		"choices": [
			{
				"label_en": "Contest the writ with Guild parchment (+14 Bohemian Rep, +10 Fl, LORE_09)",
				"label_cs": "Napadnout předvolání cechovním pergamenem (+14 rep Cechu, +10 Fl, LORE_09)",
				"cost_gold": 0, "gold_delta": 10, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": 14,
				"lore_id": "LORE_09", "achievement_id": "", "memory_key": "vexillus_subpoena", "memory_val": "contested",
				"outcome_en": "The bailiff stalls helplessly on cross-jurisdiction citations while your tavern patrons cheer (+10 Fl).",
				"outcome_cs": "Vykonavatel se zamotá do vlastních paragrafů a hosté krčmy vám zatleskají (+10 Fl).",
			},
			{
				"label_en": "Pay nominal bail to ease tension (25 Fl -> +20 Iron Curia Rep)",
				"label_cs": "Zaplatit kauci na usmíření (25 Fl -> +20 rep Železné kurie)",
				"cost_gold": 25, "gold_delta": 0, "rep_faction": "FAC_IRON_CURIA", "rep_delta": 20,
				"lore_id": "LORE_09", "achievement_id": "", "memory_key": "vexillus_subpoena", "memory_val": "settled",
				"outcome_en": "The crimson stamp lifts immediately. Senator Vexillus notes your sudden civic obedience.",
				"outcome_cs": "Rudé razítko mizí. Senátor Vexillus si pochvalně poznamená vaši občanskou poslušnost.",
			},
		],
	},
	{
		"id": "EVT_REP_BRETHREN_SHANTY",
		"era_id": "objavy",
		"speaker_en": "Quartermaster Barnacle Bob",
		"speaker_cs": "Kormidelník Barnacle Bob",
		"title_en": "Night Watch Rum Shanty",
		"title_cs": "Noční pirátský zpěv u rumu",
		"body_en": "Respect across the Tempest Brethren earned you a seat behind the powder keg where Bob's oldest charts never see daylight.",
		"body_cs": "Úcta Bouřného bratrstva vám vynesla místo za soudkem prachu, kde Bob ukazuje své nejtajnější námořní mapy.",
		"choices": [
			{
				"label_en": "Share a spiced toast & fire-etch King of Acorns (INF_EMBER on ZALUD_K, +15 Fl)",
				"label_cs": "Připít si a žhnout Žaludového krále (Infuze Žár na ZALUD_K, +15 Fl)",
				"cost_gold": 0, "gold_delta": 15, "rep_faction": "FAC_TEMPEST_BRETHREN", "rep_delta": 10,
				"lore_id": "LORE_17", "infusion_card": "ZALUD_K", "infusion_id": "INF_EMBER", "memory_key": "bob_shanty", "memory_val": "toasted",
				"outcome_en": "Captain's amber rum blisters crimson runes right across your King of Acorns (+15 Fl).",
				"outcome_cs": "Kapitánův rum vypálí žhavé runy přímo do vašeho Žaludového krále (+15 Fl).",
			},
			{
				"label_en": "Press Bob about Davy's sunken Seal bell (+15 Brethren Rep, LORE_18)",
				"label_cs": "Vyzpovídat Boba ohledně potopeného zvonu (+15 rep, LORE_18)",
				"cost_gold": 0, "gold_delta": 0, "rep_faction": "FAC_TEMPEST_BRETHREN", "rep_delta": 15,
				"lore_id": "LORE_18", "achievement_id": "", "memory_key": "bob_shanty", "memory_val": "questioned",
				"outcome_en": "Bob lowers his voice to a rasp: 'He rings it twice before wild Queens rot into weeds.'",
				"outcome_cs": "Bob ztiší hlas na šepot: ‚Zazvoní dvakrát, než se svrchnice rozpadnou v mořskou trávu.‘",
			},
		],
	},
	{
		"id": "EVT_STREDOVEK_THEODORIC_SKETCH",
		"era_id": "stredovek",
		"speaker_en": "Magister Theodoric (Echo)",
		"speaker_cs": "Mistr Theodorik (Ozvěna)",
		"title_en": "Charcoal Blueprint Behind the Altar",
		"title_cs": "Uhlová skica za oltářem",
		"body_en": "Behind Prague's chapel wainscot lies an unfinished panel signed 'Th. 1357'—the exact geometry of the Eternal Table painted in gold leaf.",
		"body_cs": "Za prkny pražské kaple leží nedokončená deska s podpisem ‚Th. 1357‘ — přesný nákres Věčného stolu.",
		"choices": [
			{
				"label_en": "Preserve the sketch into your Chronicle (+18 Bohemian Rep, +10 Fl, LORE_14)",
				"label_cs": "Uložit skicu do Kroniky (+18 rep Cechu, +10 Fl, LORE_14)",
				"cost_gold": 0, "gold_delta": 10, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": 18,
				"lore_id": "LORE_14", "achievement_id": "", "memory_key": "zdislava_sketch", "memory_val": "preserved",
				"outcome_en": "Golden dust clings to your sleeves. The guild scribes whisper Theodoric's name with awe.",
				"outcome_cs": "Zlatý prach ulpí na vašem rukávu. Cechovní písaři šeptají Theodorikovo jméno s úctou.",
			},
			{
				"label_en": "Scrape spare gold leaf foil for road funds (+35 Fl, -8 Bohemian Rep)",
				"label_cs": "Seškrábat volné zlato na cestu (+35 Fl, -8 rep)",
				"cost_gold": 0, "gold_delta": 35, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": -8,
				"lore_id": "LORE_14", "achievement_id": "", "memory_key": "zdislava_sketch", "memory_val": "scraped",
				"outcome_en": "Practicality outweighs piety; 35 crisp Florins clink into your coin belt.",
				"outcome_cs": "Pragmatismus vítězí nad úctou; do měšce cinkne 35 čistých zlaťáků.",
			},
		],
	},
	{
		"id": "EVT_VAELEN_MARGIN_CALL",
		"era_id": "stredovek",
		"speaker_en": "Auditor Vaelen",
		"speaker_cs": "Auditor Vaelen",
		"title_en": "Midnight Pocket Audit",
		"title_cs": "Půlnoční revize měšce",
		"body_en": "Rattling coins draw Auditor Vaelen straight from the lantern shadows. 'Over 180 Florins in circulating brass—time for a margin tally!'",
		"body_cs": "Cinkot mincí přivolá auditora Vaelena ze stínů lucerny. ‚Přes 180 zlaťáků v oběhu — čas na kontrolu!‘",
		"choices": [
			{
				"label_en": "Open your coin purse for stamping (+20 Black Ledger Rep, LORE_22)",
				"label_cs": "Ukázat měšec k opečetění (+20 rep Černé knihy, LORE_22)",
				"cost_gold": 0, "gold_delta": 0, "rep_faction": "FAC_BLACK_LEDGER", "rep_delta": 20,
				"lore_id": "LORE_22", "achievement_id": "", "memory_key": "vaelen_margin", "memory_val": "disclosed",
				"outcome_en": "Vaelen tips his quill respectfully. 'Exemplary liquidity. No surcharges tonight.'",
				"outcome_cs": "Vaelen uctivě smekne brkem. ‚Vzorová likvidita. Dnes bez přirážky.‘",
			},
			{
				"label_en": "Slip Vaelen a weighted copper tare (+20 Fl, -15 Black Ledger Rep)",
				"label_cs": "Podstrčit Vaelenovi cinknuté závaží (+20 Fl, -15 rep)",
				"cost_gold": 0, "gold_delta": 20, "rep_faction": "FAC_BLACK_LEDGER", "rep_delta": -15,
				"lore_id": "LORE_22", "achievement_id": "", "memory_key": "vaelen_margin", "memory_val": "cheated",
				"outcome_en": "His abacus clicks furiously seconds after you step out the door—expect steeper scrutiny next time!",
				"outcome_cs": "Jeho počítadlo zběsile zaklape těsně poté, co zavřete dveře — příště si na vás posvítí!",
			},
		],
	},
]

const TAVERN_EVENTS := [
	# ERA 1
	{
		"id": "EVT_ANTIKA_SPECTACLES",
		"era_id": "antika",
		"speaker_en": "Scribe Ptolemos",
		"speaker_cs": "Písař Ptolemos",
		"title_en": "The Misfiled Crystal Lenses",
		"title_cs": "Založené křišťálové brýle",
		"body_en": "Archivist Ptolemos is squinting at an alabaster jar labeled 'SPARE ROYAL RADISHES'. Inside glints his rock-crystal spectacles.",
		"body_cs": "Archivář Ptolemos mžourá na alabastrový džbán s nápisem ‚NÁHRADNÍ ŘEDKVIČKY‘. Uvnitř se lesknou jeho křišťálové brýle.",
		"choices": [
			{
				"label_en": "Return his spectacles gently (+15 Solar Scribes Rep, LORE_03)",
				"label_cs": "Vrátit mu brýle (+15 rep Slunečních písařů, LORE_03)",
				"cost_gold": 0, "gold_delta": 10, "rep_faction": "FAC_SOLAR_SCRIBES", "rep_delta": 15,
				"lore_id": "LORE_03", "achievement_id": "ACH_SPECTACLES_FOUND", "memory_key": "ptolemos_helped", "memory_val": "kind",
				"outcome_en": "Ptolemos gasps: 'They WERE Bells, not radishes!' He presses a silver-trimmed stylus and 10 Fl into your palm.",
				"outcome_cs": "Ptolemos vydechne: ‚Ony to BYLY kule, ne ředkvičky!‘ Vtisne vám do dlaně stříbrné rydlo a 10 Fl.",
			},
			{
				"label_en": "Charge a 'Retrieval Archival Fee' (+35 Fl, -10 Solar Scribes Rep)",
				"label_cs": "Vyměřit ‚nálezné za archiv‘ (+35 Fl, -10 rep)",
				"cost_gold": 0, "gold_delta": 35, "rep_faction": "FAC_SOLAR_SCRIBES", "rep_delta": -10,
				"lore_id": "LORE_03", "achievement_id": "ACH_SPECTACLES_FOUND", "memory_key": "ptolemos_helped", "memory_val": "taxed",
				"outcome_en": "Ptolemos begrudgingly pays 35 Fl out of temple petty cash while muttering about Curia habits.",
				"outcome_cs": "Ptolemos neochotně vyplatí 35 Fl z chrámové pokladny a brblá cosi o římských mravech.",
			},
		],
	},
	{
		"id": "EVT_ANTIKA_VAELEN",
		"era_id": "antika",
		"speaker_en": "Auditor Vaelen",
		"speaker_cs": "Auditor Vaelen",
		"title_en": "An Uninvited Bead-Count in Karnak",
		"title_cs": "Nezvaný soupis v Karnaku",
		"body_en": "A gaunt clerk in brass-cuffed linen taps a sandstone pillar. 'How curious—every coin in your satchel bears our coiled serpent watermark.'",
		"body_cs": "Vychrtlý úředník v lněném plášti poklepe na pískovcový sloup. ‚Zajímavé — každá mince ve vašem měšci nese náš hadí vodoznak.‘",
		"choices": [
			{
				"label_en": "Pay voluntary Audit Stamp (25 Fl -> +20 Black Ledger Rep, LORE_05)",
				"label_cs": "Zaplatit dobrovolný kolek (25 Fl -> +20 rep Černé knihy, LORE_05)",
				"cost_gold": 25, "gold_delta": 0, "rep_faction": "FAC_BLACK_LEDGER", "rep_delta": 20,
				"lore_id": "LORE_05", "achievement_id": "", "memory_key": "vaelen_met", "memory_val": "compliant",
				"outcome_en": "Vaelen clicks his brass abacus once. 'Pre-approved through 1929, honored creditor.'",
				"outcome_cs": "Vaelen jednou cvakne počítadlem. ‚Předschváleno až do roku 1929, ctěný věřiteli.‘",
			},
			{
				"label_en": "Show him an empty palm & walk past (+10 Tempest Rep, LORE_05)",
				"label_cs": "Ukázat prázdnou dlaň a odejít (+10 rep Bratrstva, LORE_05)",
				"cost_gold": 0, "gold_delta": 0, "rep_faction": "FAC_TEMPEST_BRETHREN", "rep_delta": 10,
				"lore_id": "LORE_05", "achievement_id": "", "memory_key": "vaelen_met", "memory_val": "defiant",
				"outcome_en": "Vaelen watches coldly as you slip away into the cedar smoke. 'We shall meet again in Chicago.'",
				"outcome_cs": "Vaelen vás chladně sleduje v cedrovém dýmu. ‚Uvidíme se v Chicagu.‘",
			},
		],
	},
	# ERA 2
	{
		"id": "EVT_RIM_ZONING",
		"era_id": "rim",
		"speaker_en": "Senator Marcus Vexillus",
		"speaker_cs": "Senátor Marcus Vexillus",
		"title_en": "Zoning Clause 19-B Dispute",
		"title_cs": "Spor o stavební paragraf 19-B",
		"body_en": "Senator Vexillus waves forty-two wax tablets demanding the Ouroboros Tavern relocate outside Rome's sacred boundary.",
		"body_cs": "Senátor Vexillus mává dvaačtyřiceti voskovými tabulkami a žádá vystěhování krčmy za posvátnou hranici Říma.",
		"choices": [
			{
				"label_en": "Notarize his Annex Charter (+18 Iron Curia Rep, LORE_06)",
				"label_cs": "Ověřit jeho dodatek listiny (+18 rep Železné kurie, LORE_06)",
				"cost_gold": 0, "gold_delta": 15, "rep_faction": "FAC_IRON_CURIA", "rep_delta": 18,
				"lore_id": "LORE_06", "achievement_id": "", "memory_key": "vexillus_stance", "memory_val": "legal",
				"outcome_en": "Vexillus beams with bureaucratic joy and hands you a stamped consular stipend of 15 Fl.",
				"outcome_cs": "Vexillus září úřednickým blahem a vyplatí vám konzulární odměnu 15 Fl.",
			},
			{
				"label_en": "Shift the Tavern stool 3 inches left (+15 Brethren Rep, Infuse ZALUD_K Echo)",
				"label_cs": "Posunout stoličku o 3 palce vlevo (+15 rep Bratrstva, Infuze ZALUD_K Echo)",
				"cost_gold": 0, "gold_delta": 0, "rep_faction": "FAC_TEMPEST_BRETHREN", "rep_delta": 15,
				"lore_id": "LORE_06", "infusion_card": "ZALUD_K", "infusion_id": "INF_ECHO", "memory_key": "vexillus_stance", "memory_val": "pranked",
				"outcome_en": "The Tavern glides silently past his survey string! Spirko howls laughing while echoing ink settles onto your King of Acorns.",
				"outcome_cs": "Krčma tiše ujede mimo senátorův provázek! Spirko se směje a na Žaludového krále dopadne inkoust Ozvěny.",
			},
		],
	},
	{
		"id": "EVT_RIM_SPIRKO_APRON",
		"era_id": "rim",
		"speaker_en": "Spirko, Tavern Spirit",
		"speaker_cs": "Spirko, duch krčmy",
		"title_en": "The Legend of the Missing Body",
		"title_cs": "Pověst o ztraceném těle",
		"body_en": "Over lukewarm wine, Spirko polishes his bone jaw and offers to share how he lost his torso arguing with a Roman magistrate.",
		"body_cs": "U vlažného vína si Spirko leští čelist a nabízí, že poví, jak přišel o tělo při hádce s římským soudcem.",
		"choices": [
			{
				"label_en": "Buy the floating skull a pint of Falernian (15 Fl -> LORE_10 & Gilded Infusion on CERVEN_E)",
				"label_cs": "Koupit lebce džbán falérnského (15 Fl -> LORE_10 a Zlatá infuze CERVEN_E)",
				"cost_gold": 15, "gold_delta": 0, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": 12,
				"lore_id": "LORE_10", "infusion_card": "CERVEN_E", "infusion_id": "INF_GILDED", "memory_key": "spirko_friend", "memory_val": "trusted",
				"outcome_en": "The wine splashes harmlessly through his ribs onto the floor, yet Spirko cheers and gilds your Ace of Hearts!",
				"outcome_cs": "Víno sice proteče žebry na podlahu, ale Spirko zajásá a pozlatí vaše Srdcové eso!",
			},
			{
				"label_en": "Ask for tactical Ace drills instead (LORE_10, +10 Iron Curia Rep)",
				"label_cs": "Požádat raději o taktické rady k esům (LORE_10, +10 rep)",
				"cost_gold": 0, "gold_delta": 12, "rep_faction": "FAC_IRON_CURIA", "rep_delta": 10,
				"lore_id": "LORE_10", "achievement_id": "", "memory_key": "spirko_friend", "memory_val": "practical",
				"outcome_en": "Spirko drills your timing cleanly and flips a stray Roman coin onto your lap (+12 Fl).",
				"outcome_cs": "Spirko vám předvede načasování es a hodí vám do klína zbloudilou minci (+12 Fl).",
			},
		],
	},
	# ERA 3
	{
		"id": "EVT_STREDOVEK_SWAN_BARGE",
		"era_id": "stredovek",
		"speaker_en": "Lord Barnabáš of the Golden Goose",
		"speaker_cs": "Pan Barnabáš ze Zlaté husy",
		"title_en": "Seven Velvet Cloaks & A Swan Mortgage",
		"title_cs": "Sedm sametových plášťů a labutí hypotéka",
		"body_en": "Barnabáš sweeps into the tavern trailing peacock feathers and six chest-bearers. 'My dear fellow! Care to co-sign a gilded swan barge on the Vltava?'",
		"body_cs": "Barnabáš vrazí do krčmy obklopen pávím peřím a šesti nosiči truhel. ‚Milý pane! Nechcete se spolupodílet na pozlacené labutí bárce?‘",
		"choices": [
			{
				"label_en": "Invest 30 Fl in his absurd Swan Barge (30 Fl -> +22 Bohemian Rep, +65 Fl dividend later? Immediate LORE_12 + INF_EMBER)",
				"label_cs": "Investovat 30 Fl do labutí bárky (30 Fl -> +22 rep, LORE_12 a Ohnivá infuze)",
				"cost_gold": 30, "gold_delta": 45, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": 22,
				"lore_id": "LORE_12", "infusion_card": "CERVEN_H", "infusion_id": "INF_EMBER", "memory_key": "barnabas_deal", "memory_val": "partner",
				"outcome_en": "Hilariously, three rival merchants instantly overbid the barge! Barnabáš hands back 45 Fl net and embers onto your Heart Queen!",
				"outcome_cs": "Kupodivu bárku okamžitě přeplatili tři rivalové! Barnabáš vám vyplatí 45 Fl a žhavý podpis na Srdcovou dámu!",
			},
			{
				"label_en": "Decline politely & quiz him on Karlštejn (LORE_12, +10 Rep)",
				"label_cs": "Zdvořile odmítnout a vyptat se na Karlštejn (LORE_12, +10 rep)",
				"cost_gold": 0, "gold_delta": 15, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": 10,
				"lore_id": "LORE_12", "achievement_id": "", "memory_key": "barnabas_deal", "memory_val": "cautious",
				"outcome_en": "Barnabáš tips you 15 Fl simply for listening to his ten-minute aria about goose-down pillows.",
				"outcome_cs": "Barnabáš vám dá spropitné 15 Fl už jen za to, že jste vyslechli jeho ódu na husí prachové peří.",
			},
		],
	},
	{
		"id": "EVT_STREDOVEK_BRUSH",
		"era_id": "stredovek",
		"speaker_en": "Magister Theodoric & Lady Zdislava",
		"speaker_cs": "Mistr Theodorik a paní Zdislava",
		"title_en": "The Unburned Sable Brush",
		"title_cs": "Nespálený sobolí štětec",
		"body_en": "Beside the oak hearth, Lady Zdislava tests luminous mercury ink upon Theodoric's uncharred paintbrush.",
		"body_cs": "U dubového krbu zkouší paní Zdislava světélkující rtuťový inkoust na Theodorikově neohořelém štětci.",
		"choices": [
			{
				"label_en": "Preserve the brush inside the Chronicle Archive (LORE_15, +15 Bohemian Rep)",
				"label_cs": "Uložit štětec do archivu Kroniky (LORE_15, +15 rep)",
				"cost_gold": 0, "gold_delta": 20, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": 15,
				"lore_id": "LORE_15", "achievement_id": "", "memory_key": "theodoric_brush", "memory_val": "archived",
				"outcome_en": "Theodoric nods quietly as gold flecks settle beside your Ledger seal (+20 Fl, LORE_15).",
				"outcome_cs": "Theodorik tiše přikývne a zlaté šupinky dosednou na stránku Kroniky (+20 Fl, LORE_15).",
			},
			{
				"label_en": "Dip your Gula 8 in Shifting Ink (Infuse GULA_8 Swift, LORE_13)",
				"label_cs": "Namočit Kulovou osmičku do inkoustu (Infuze GULA_8 Swift, LORE_13)",
				"cost_gold": 0, "gold_delta": 0, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": 12,
				"lore_id": "LORE_13", "infusion_card": "GULA_8", "infusion_id": "INF_SWIFT", "memory_key": "theodoric_brush", "memory_val": "alchemized",
				"outcome_en": "The silver-inked Eight hums cleanly across the felt, cutting future draws.",
				"outcome_cs": "Stříbrem napuštěná Osmička tiše zazpívá přes plátno.",
			},
		],
	},
	# ERA 4
	{
		"id": "EVT_OBJAVY_SEAGULL_COURT",
		"era_id": "objavy",
		"speaker_en": "First Mate Barnacle Bob",
		"speaker_cs": "První důstojník Barnacle Bob",
		"title_en": "Trial of the Toga Seagull",
		"title_cs": "Soud s rackem v tóze",
		"body_en": "Barnacle Bob has tied a bewildered white gull to a rum cask, accusing it of carrying Roman Curia subpoenas.",
		"body_cs": "Barnacle Bob přivázal zmateného racka k soudku rumu a obviňuje ho z doručování římských předvolání.",
		"choices": [
			{
				"label_en": "Play along & cross-examine the seagull (+20 Brethren Rep, LORE_17, +25 Fl)",
				"label_cs": "Přidat se a vyslechnout racka (+20 rep Bratrstva, LORE_17, +25 Fl)",
				"cost_gold": 0, "gold_delta": 25, "rep_faction": "FAC_TEMPEST_BRETHREN", "rep_delta": 20,
				"lore_id": "LORE_17", "achievement_id": "", "memory_key": "bob_seagull", "memory_val": "acquitted",
				"outcome_en": "Delighted by your seriousness, Bob tosses you a brass sovereign from his herring crate (+25 Fl).",
				"outcome_cs": "Nadšený vaší vážností vám Bob hodí mosazný dukát ze své bedny (+25 Fl).",
			},
			{
				"label_en": "Untie the bird cleanly (+12 Iron Curia Rep, LORE_16)",
				"label_cs": "Odvázat ptáka (+12 rep Železné kurie, LORE_16)",
				"cost_gold": 0, "gold_delta": 10, "rep_faction": "FAC_IRON_CURIA", "rep_delta": 12,
				"lore_id": "LORE_16", "achievement_id": "", "memory_key": "bob_seagull", "memory_val": "freed",
				"outcome_en": "The gull drops a shiny silver cuffbutton before flying off through the sloop's pantry door.",
				"outcome_cs": "Racek upustí lesklý knoflík a vyletí dveřmi ze spíže zpět na moře.",
			},
		],
	},
	{
		"id": "EVT_OBJAVY_PEDDLER_INVOICE",
		"era_id": "objavy",
		"speaker_en": "The Wandering Peddler",
		"speaker_cs": "Potulný kramář",
		"title_en": "Scorched Handwriting on the Wagon Invoice",
		"title_cs": "Ohořelé písmo na voze kramáře",
		"body_en": "While sorting storm-wet ledgers on his oak wagon, the Peddler drops an ash-rimmed receipt whose flourish matches Page Zero.",
		"body_cs": "Při třídění zmoklých knih upustí Kramář ohořelý účet, jehož podpis přesně odpovídá Nulté straně.",
		"choices": [
			{
				"label_en": "Ask quietly about Page Zero (LORE_23, +15 Bohemian Rep)",
				"label_cs": "Tiše se zeptat na Nultou stranu (LORE_23, +15 rep)",
				"cost_gold": 0, "gold_delta": 0, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": 15,
				"lore_id": "LORE_23", "achievement_id": "", "memory_key": "peddler_secret", "memory_val": "asked",
				"outcome_en": "For once the Peddler doesn't joke. 'Settle the Sixth Door first, honored creditor, and the ink will dry.'",
				"outcome_cs": "Poprvé Kramář nežertuje. ‚Nejprve vyrovnejte Šesté dveře, ctěný věřiteli, pak inkoust zaschne.‘",
			},
			{
				"label_en": "Buy a sealed Ward Charm (20 Fl -> Infuse ZELEN_D Ward, LORE_23)",
				"label_cs": "Koupit pečetní amulet (20 Fl -> Infuze ZELEN_D Ward, LORE_23)",
				"cost_gold": 20, "gold_delta": 0, "rep_faction": "FAC_TEMPEST_BRETHREN", "rep_delta": 10,
				"lore_id": "LORE_23", "infusion_card": "ZELEN_D", "infusion_id": "INF_WARD", "memory_key": "peddler_secret", "memory_val": "bought",
				"outcome_en": "The charm dissolves straight into your Jack of Leaves, toughening your defensive line.",
				"outcome_cs": "Amulet se vsákne přímo do Zeleného spodka a posílí vaši obranu.",
			},
		],
	},
	# ERA 5
	{
		"id": "EVT_PROHIBICIA_SOUP_DEED",
		"era_id": "prohibicia",
		"speaker_en": "Tommy 'Two-Hats' McGinty",
		"speaker_cs": "Tommy ‚Dva klobouky‘ McGinty",
		"title_en": "The Clam Chowder Deed Accident",
		"title_cs": "Omyl se smlouvou na polévku",
		"body_en": "Tommy accidentally won another downtown basement deed while ordering clam chowder and keeps pulling stray Ace cards out of his inner hat.",
		"body_cs": "Tommy omylem vyhrál další listinu ke sklepu, když si objednával polévku, a ze spodního klobouku mu padají esa.",
		"choices": [
			{
				"label_en": "Split the spare hat's pocket windfall (+40 Fl, LORE_19, -5 Black Ledger Rep)",
				"label_cs": "Rozdělit si nález z klobouku (+40 Fl, LORE_19, -5 rep)",
				"cost_gold": 0, "gold_delta": 40, "rep_faction": "FAC_BLACK_LEDGER", "rep_delta": -5,
				"lore_id": "LORE_19", "achievement_id": "", "memory_key": "tommy_soup", "memory_val": "split",
				"outcome_en": "Tommy tips both hats at once and cheers as crisp bills tumble across the mahogany bar (+40 Fl).",
				"outcome_cs": "Tommy smekne oba klobouky najednou a raduje se, jak se bankovky sypou po baru (+40 Fl).",
			},
			{
				"label_en": "Teach Tommy to lock the vault door (+20 Black Ledger Rep, LORE_19)",
				"label_cs": "Naučit Tommyho zamykat trezor (+20 rep Černé knihy, LORE_19)",
				"cost_gold": 0, "gold_delta": 15, "rep_faction": "FAC_BLACK_LEDGER", "rep_delta": 20,
				"lore_id": "LORE_19", "achievement_id": "", "memory_key": "tommy_soup", "memory_val": "mentored",
				"outcome_en": "Even Capone's enforcers nod appreciatively at Tommy's sudden competence (+20 Black Ledger Rep, +15 Fl).",
				"outcome_cs": "Dokonce i Caponeho strážci uznale pokývnou nad Tommyho novou opatrností (+20 rep, +15 Fl).",
			},
		],
	},
	{
		"id": "EVT_PROHIBICIA_VAELEN_FINAL",
		"era_id": "prohibicia",
		"speaker_en": "Auditor Vaelen",
		"speaker_cs": "Auditor Vaelen",
		"title_en": "3,200 Years of Accrued Interest",
		"title_cs": "3200 let naběhlých úroků",
		"body_en": "Beneath the neon speakeasy grate, Auditor Vaelen opens the same brass abacus from Karnak. 'One last tally before the Sixth Door unbolts.'",
		"body_cs": "Pod mříží tajného baru otevírá auditor Vaelen totéž mosazné počítadlo z Karnaku. ‚Poslední součet před otevřením Šestých dveří.‘",
		"choices": [
			{
				"label_en": "Present your full satchel for Final Audit (LORE_22, +18 Black Ledger Rep, +ACH if >= 200 Fl)",
				"label_cs": "Předložit měšec k závěrečnému auditu (LORE_22, +18 rep, +úspěch při >= 200 Fl)",
				"cost_gold": 0, "gold_delta": 25, "rep_faction": "FAC_BLACK_LEDGER", "rep_delta": 18,
				"lore_id": "LORE_22", "achievement_id": "", "check_gold_audit": true, "memory_key": "vaelen_final", "memory_val": "audited",
				"outcome_en": "Vaelen snaps his abacus shut. 'Balance verified across three millennia. The floor grate awaits.'",
				"outcome_cs": "Vaelen zaklapne počítadlo. ‚Rozvaha ověřena napříč třemi tisíciletími. Podlahová mříž čeká.‘",
			},
			{
				"label_en": "Bribe Vaelen's inkwell shut (35 Fl -> LORE_24 & +15 Bohemian Rep)",
				"label_cs": "Zalepit Vaelenovi kalamář (35 Fl -> LORE_24 a +15 rep)",
				"cost_gold": 35, "gold_delta": 0, "rep_faction": "FAC_BOHEMIAN_GUILD", "rep_delta": 15,
				"lore_id": "LORE_24", "achievement_id": "", "memory_key": "vaelen_final", "memory_val": "sealed",
				"outcome_en": "With Vaelen's ledger glued shut, Theodoric's cellar lantern blazes brightly beneath the floorboards!",
				"outcome_cs": "Když se Vaelenova kniha zalepí, Theodorikova sklepní lucerna pod prkny jasně zazáří!",
			},
		],
	},
]

static func _get_game_events() -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("GameEvents")
	return null

static func get_contracts_for_era(era_id: String) -> Array:
	var out: Array = []
	for c in SIDE_CONTRACTS:
		if String(c.get("era_id", "")) == era_id:
			out.append(c)
	return out

static func get_all_contracts_for_era(era_id: String) -> Array:
	var out := get_contracts_for_era(era_id)
	for c in EXTRA_CONTRACTS:
		if String(c.get("era_id", "")) == era_id:
			out.append(c)
	return out

static func get_contract(contract_id: String) -> Dictionary:
	if contract_id == String(ACT_VI_CONTRACT["id"]):
		return ACT_VI_CONTRACT
	for c in SIDE_CONTRACTS + EXTRA_CONTRACTS:
		if String(c.get("id", "")) == contract_id:
			return c
	return {}

static func get_events_for_era(era_id: String) -> Array:
	var out: Array = []
	for ev in TAVERN_EVENTS:
		if String(ev.get("era_id", "")) == era_id:
			out.append(ev)
	return out

static func get_event(event_id: String) -> Dictionary:
	for ev in TAVERN_EVENTS + EXTRA_EVENTS:
		if String(ev.get("id", "")) == event_id:
			return ev
	return {}

static func get_next_unseen_event_for_era(era_id: String, profile: Dictionary) -> Dictionary:
	var pool := get_events_for_era(era_id)
	if pool.is_empty():
		return {}
	var seen: Array = profile.get("campaign_events_seen", []) if profile.get("campaign_events_seen", []) is Array else []
	for ev in pool:
		if not (String(ev.get("id", "")) in seen):
			return ev
	return {}

static func build_contract_stage_data(contract_id: String, lang: String = "en") -> Dictionary:
	var c := get_contract(contract_id)
	if c.is_empty():
		return {}
	var rule_id := String(c.get("encounter_rule", ""))
	var rule_meta := EncounterRulesEngine.get_rule_meta(rule_id)
	var rule_desc := LialoI18n.tr_field(rule_meta, "summary_en", "summary_cs", lang)
	return {
		"stage_idx": -1,
		"contract_id": contract_id,
		"era_id": String(c.get("era_id", "antika")),
		"visual_era_id": String(c.get("visual_era_id", c.get("era_id", "antika"))),
		"city": String(c.get("city_en", "")),
		"city_cs": String(c.get("city_cs", "")),
		"opponent": String(c.get("opponent_en", "")),
		"opponent_cs": String(c.get("opponent_cs", "")),
		"stage_name": String(c.get("opponent_en", "")),
		"stage_name_cs": String(c.get("opponent_cs", "")),
		"title_en": String(c.get("title_en", "")),
		"title_cs": String(c.get("title_cs", "")),
		"target_mult": float(c.get("target_mult", 1.0)),
		"gold": int(c.get("gold", 80)),
		"encounter_rule": rule_id,
		"npc_personality": String(c.get("npc_personality", "")),
		"objective_type": String(c.get("objective_type", "SCORE_RACE")),
		"target_combos": int(c.get("target_combos", 2)),
		"target_rounds": int(c.get("target_rounds", 4)),
		"target_gold": int(c.get("target_gold", 60)),
		"boss_mod": rule_id,
		"boss_desc": rule_desc,
		"boss_desc_cs": String(rule_meta.get("summary_cs", "")),
		"is_side_contract": true,
	}

static func apply_event_choice(profile: Dictionary, event_id: String, choice_idx: int) -> Dictionary:
	var ev := get_event(event_id)
	if ev.is_empty():
		return {"ok": false, "reason": "unknown_event"}
	if not profile.has("campaign_events_seen") or not (profile["campaign_events_seen"] is Array):
		profile["campaign_events_seen"] = []
	if event_id in (profile["campaign_events_seen"] as Array):
		return {"ok": false, "reason": "already_seen"}
	var choices: Array = ev.get("choices", [])
	if choice_idx < 0 or choice_idx >= choices.size():
		return {"ok": false, "reason": "invalid_choice"}
	var ch: Dictionary = choices[choice_idx]
	var cost := int(ch.get("cost_gold", 0))
	var cur_gold := int(profile.get("gold", 0))
	if cur_gold < cost:
		return {"ok": false, "reason": "insufficient_gold", "needed": cost, "have": cur_gold}

	var net_gold := int(ch.get("gold_delta", 0)) - cost
	profile["gold"] = maxi(0, cur_gold + net_gold)

	var rep_fac := String(ch.get("rep_faction", ""))
	var rep_delta := int(ch.get("rep_delta", 0))
	if rep_fac != "" and rep_delta != 0:
		LoreCodexData.adjust_faction_rep(profile, rep_fac, rep_delta)

	var lore_unlocked_now := ""
	var lore_id := String(ch.get("lore_id", ""))
	if lore_id != "":
		if LoreCodexData.unlock_lore(profile, lore_id, "event:" + event_id):
			lore_unlocked_now = lore_id

	var ach_unlocked := ""
	var ach_id := String(ch.get("achievement_id", ""))
	if ach_id != "":
		if AchievementManager.unlock(profile, ach_id):
			ach_unlocked = ach_id

	if bool(ch.get("check_gold_audit", false)) and int(profile.get("gold", 0)) >= 200:
		if AchievementManager.unlock(profile, "ACH_VAELEN_AUDIT"):
			ach_unlocked = "ACH_VAELEN_AUDIT"

	var inf_card := String(ch.get("infusion_card", ""))
	var inf_id := String(ch.get("infusion_id", ""))
	if inf_card != "" and inf_id != "":
		if not profile.has("card_infusions") or not (profile["card_infusions"] is Dictionary):
			profile["card_infusions"] = {}
		profile["card_infusions"][inf_card] = inf_id

	var mem_k := String(ch.get("memory_key", ""))
	if mem_k != "":
		if not profile.has("npc_memory") or not (profile["npc_memory"] is Dictionary):
			profile["npc_memory"] = {}
		profile["npc_memory"][mem_k] = String(ch.get("memory_val", "seen"))
		CharacterRelationshipSystem.record_event_choice(profile, mem_k, rep_delta, net_gold)

	if not profile.has("campaign_events_seen") or not (profile["campaign_events_seen"] is Array):
		profile["campaign_events_seen"] = []
	if not (event_id in profile["campaign_events_seen"]):
		profile["campaign_events_seen"].append(event_id)

	LoreCodexData.sync_progression_lore(profile)
	AchievementManager.evaluate_profile_milestones(profile)

	var outcome := {
		"ok": true,
		"event_id": event_id,
		"choice_idx": choice_idx,
		"net_gold": net_gold,
		"rep_faction": rep_fac,
		"rep_delta": rep_delta,
		"lore_id": lore_unlocked_now,
		"achievement_id": ach_unlocked,
		"infusion_card": inf_card,
		"infusion_id": inf_id,
		"outcome_en": String(ch.get("outcome_en", "")),
		"outcome_cs": String(ch.get("outcome_cs", "")),
	}
	var ge := _get_game_events()
	if ge != null:
		ge.emit_signal("campaign_event_resolved", event_id, choice_idx, outcome)
	return outcome

static func complete_contract(profile: Dictionary, contract_id: String, details: Dictionary = {}) -> Dictionary:
	var c := get_contract(contract_id)
	if c.is_empty():
		return {"ok": false, "reason": "unknown_contract"}
	if not profile.has("completed_side_missions") or not (profile["completed_side_missions"] is Array):
		profile["completed_side_missions"] = []
	var completed: Array = profile["completed_side_missions"]
	var first_clear := not (contract_id in completed)
	if first_clear:
		completed.append(contract_id)

	var lore_id := String(c.get("lore_id", ""))
	if lore_id != "":
		LoreCodexData.unlock_lore(profile, lore_id, "contract:" + contract_id)

	var fac_id := String(c.get("faction_id", ""))
	var rep_gain := int(c.get("rep", 0)) if first_clear else int(round(float(c.get("rep", 0)) * 0.35))
	if fac_id != "" and rep_gain != 0:
		LoreCodexData.adjust_faction_rep(profile, fac_id, rep_gain)

	var ach_id := String(c.get("achievement_id", ""))
	if ach_id != "":
		AchievementManager.unlock(profile, ach_id)

	var no_bribe_ach := String(c.get("no_bribe_achievement_id", ""))
	if no_bribe_ach != "" and int(details.get("bribes_used", 0)) == 0:
		AchievementManager.unlock(profile, no_bribe_ach)

	LoreCodexData.sync_progression_lore(profile)
	AchievementManager.evaluate_profile_milestones(profile)
	return {
		"ok": true,
		"contract_id": contract_id,
		"first_clear": first_clear,
		"lore_id": lore_id,
		"rep_faction": fac_id,
		"rep_gain": rep_gain,
	}
