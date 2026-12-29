extends RefCounted
class_name LialoCatalog
## LIALO Master Roguelite Deckbuilder Registry & Progression Save Engine
## Obsahuje:
## - 15 originálnych Špeciálnych Power Kariet (automaticky načítava `res://assets/cards/SPEC_<ID>.png`, ak existuje)
## - 5 Edícií kariet (Standard, Foil +50 Chips, Holographic +10 Mult, Polychrome ×1.5 X-Mult, Storm Charged)
## - 23 zberateľských Relikvií (13 pôvodných + 10 nových Scaling/X-Mult/Prší Relikvií)
## - 6 Alchymistických Elixírov na Deck Sculpting (Remove, Duplicate, Suit Transmute, Foil/Holo/Poly Infusion)
## - 5 historických ér × 3 eskalované štádiá (Ascension 1–10 + Endless Mode Epoch 6+)

const SaveStore := preload("res://scripts/core/save_store.gd")
const CodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const PROFILE_PATH := "user://lialo_profile.cfg"
const PROFILE_BACKUP_PATH := "user://lialo_profile.cfg.bak"
const PROFILE_RESET_BACKUP_PATH := "user://lialo_profile_before_reset.cfg"
const OPTIONS_PATH := "user://lialo_options.cfg"
const OPTIONS_BACKUP_PATH := "user://lialo_options.cfg.bak"
const ALPHA_VERSION := "Visual Renaissance v0.5.0"
const ALPHA_BUILD_DATE := "2026-12-08"
const SAVE_SCHEMA_VERSION := 3
const MAX_ASCENSION := 10
const MAX_ACTIVE_RELICS := 2
const MAX_PASSIVE_RELICS := MAX_ACTIVE_RELICS
const MAX_POWER_CARDS := 3


static func is_dev_tools_enabled() -> bool:
	return OS.get_cmdline_user_args().has("--dev") or OS.get_cmdline_args().has("--dev")


static func show_lobby_tutorial_btn() -> bool:
	var env_val := OS.get_environment("LIALO_HIDE_LOBBY_TUTORIAL").strip_edges().to_lower()
	if env_val in ["1", "true", "yes", "on"]:
		return false
	return bool(ProjectSettings.get_setting("lialo/ui/show_lobby_tutorial_btn", true))

const ARCHIVED_CARD_IDS: Array[String] = ["SPEC_PRISM"]
const ARCHIVED_RELIC_IDS: Array[String] = [
	"REL_PRISM_ORB", "REL_CHAMOIS", "REL_FUJARA", "REL_STORMCAP", "REL_KNUCKLE",
	"REL_PHOENIX_F", "REL_ALEMBIC", "REL_CHRONO_P", "REL_HEX_DOLL", "REL_WOODCUTTER",
	"REL_RED_SEAL", "REL_CRIMSON_CHOIR", "REL_GREEN_CANOPY", "REL_PRSI_PURIST",
	"REL_MERCHANT_LEDGER", "REL_COURT_SOVEREIGN",
]
const TEMPORARILY_HIDDEN_RELICS: Array[String] = []

const LEGACY_RELIC_MIGRATION := {
	"REL_CHAMOIS": "REL_FORGEMASTER",
	"REL_WOODCUTTER": "REL_FORGEMASTER",
	"REL_PHOENIX_F": "REL_FINAL_TOLL",
	"REL_COURT_SOVEREIGN": "REL_ROYAL",
	"REL_PRSI_PURIST": "REL_ROYAL",
	"REL_GREEN_CANOPY": "REL_IRON_BOOT",
	"REL_CHRONO_P": "REL_IRON_BOOT",
	"REL_MERCHANT_LEDGER": "REL_GREED",
	"REL_KNUCKLE": "REL_SEVEN_GRIMOIRE",
	"REL_HEX_DOLL": "REL_SEVEN_GRIMOIRE",
	"REL_FUJARA": "REL_SEVEN_GRIMOIRE",
	"REL_RED_SEAL": "REL_FANG",
	"REL_CRIMSON_CHOIR": "REL_FANG",
	"REL_ALEMBIC": "REL_FANG",
	"REL_STORMCAP": "REL_OVERCHARGE",
}

const DECK_BUILDS := [
	{
		"id": "GUILLOTINE_ACES",
		"name": "Guillotine Aces",
		"name_cs": "Katova poprava (Esa)",
		"icon_key": "sword",
		"col": Color(0.70, 0.76, 0.84),
		"relics": ["REL_FORGEMASTER", "REL_FINAL_TOLL"],
		"default_bankai": ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E"],
		"bankai_name": "GRAND SEAL: SEAL OF EXECUTION",
		"bankai_name_cs": "VELKÁ PEČEŤ: PEČEŤ POPRAVY",
		"bankai_desc": "Aces & Knights surge +40% Score (×1.4), pierce Shields & empower lethal executions!",
		"bankai_desc_cs": "Esa a Rytíři získají ×1.4 skóre, prorážejí štíty a posílí popravu mečem!",
		"desc": "Aggressive Ace & Knight execution build built around multi-card slams.",
		"desc_cs": "Útočný build postavený na Esech, Rytířích a drtivých kombech.",
	},
	{
		"id": "MIRROR_MONARCH",
		"name": "Mirror Monarch",
		"name_cs": "Zrcadlový panovník",
		"icon_key": "crown",
		"col": Color(1.0, 0.78, 0.28),
		"relics": ["REL_ROYAL", "REL_IRON_BOOT"],
		"default_bankai": ["CERVEN_K", "GULA_K", "CERVEN_H", "GULA_D"],
		"bankai_name": "GRAND SEAL: SOVEREIGN SEAL",
		"bankai_name_cs": "VELKÁ PEČEŤ: PANOVNICKÁ PEČEŤ",
		"bankai_desc": "+2 Shields immediately, Court cards gain +18 pts & ×1.35 Mult for the duel!",
		"bankai_desc_cs": "Ihned +2 Štíty, všechny figury (D/H/K/E) mají +18 b. a ×1.35 násobič po zbytek duelu!",
		"desc": "Royal Court control & Shield fortress that reflects rival aggression.",
		"desc_cs": "Královská obrana se štíty a silnými figurami (D/H/K/E).",
	},
	{
		"id": "CHAOS_JESTER",
		"name": "Chaos Jester",
		"name_cs": "Šašek chaosu",
		"icon_key": "dice",
		"col": Color(0.78, 0.34, 0.38),
		"relics": ["REL_GREED", "REL_SEVEN_GRIMOIRE"],
		"default_bankai": ["CERVEN_7", "GULA_7", "ZALUD_7", "ZELEN_H"],
		"bankai_name": "GRAND SEAL: JESTER'S PACT",
		"bankai_name_cs": "VELKÁ PEČEŤ: ŠAŠKOVA SMLOUVA",
		"bankai_desc": "Sevens & Thieves trigger TWICE (+20g & -14 Rival drain on every play)!",
		"bankai_desc_cs": "Sedmy a Zloději se spouštějí DVAKRÁT (+20g a -14 bodů soupeři každý tah)!",
		"desc": "Relentless Seven barrages, Thief heists & golden chaos economy.",
		"desc_cs": "Sedmové salvy, zlodějské krádeže a zlatý chaos.",
	},
	{
		"id": "MISTBLADE_DUELIST",
		"name": "Mistblade Shadow",
		"name_cs": "Rytíř mlhy",
		"icon_key": "mist",
		"col": Color(0.36, 0.64, 0.52),
		"relics": ["REL_FANG", "REL_OVERCHARGE"],
		"default_bankai": ["CERVEN_9", "ZELEN_8", "ZALUD_8", "CERVEN_E"],
		"bankai_name": "GRAND SEAL: MISTBOUND RITE",
		"bankai_name_cs": "VELKÁ PEČEŤ: RITUÁL MLHY",
		"bankai_desc": "Charges all Mages to 2/2, every 2+ Combo drains -15 Rival & gains ×1.45 Mult!",
		"bankai_desc_cs": "Nabije všechny Mágy na 2/2, každé 2+ kombo vysaje -15 soupeři a dá ×1.45 násobič!",
		"desc": "Arcane Mage bursts & lethal shadow combos that drain opponents dry.",
		"desc_cs": "Plně nabití Mágové a stínová komba vysávající soupeře.",
	},
]

const STARTER_POWER_CARDS: Array[String] = ["SPEC_ORACLE", "SPEC_HEX"]
const STARTER_RELICS: Array[String] = ["REL_GREED"]
const STARTER_TABLE_RELICS: Array[String] = ["TRELIC_GOLD_SCALES"]
const ERA_ORDER: Array[String] = ["antika", "rim", "stredovek", "objavy", "prohibicia"]
const ALL_PLAYABLE_ERAS: Array[String] = [
	"pravek_ua", "antika", "rim", "vikings", "stredovek",
	"inca", "objavy", "samurai", "pacific",
	"england_industrial", "prohibicia", "japan_1945", "usa_2027",
]
const DEMO_CAMPAIGN_ORDER: Array[String] = ["pravek_ua", "antika", "rim"]
const CHAPTER_1_TIMELINE_ORDER: Array[String] = [
	"pravek_ua", "antika", "rim", "vikings", "stredovek",
	"inca", "objavy", "samurai", "pacific",
	"england_industrial", "prohibicia", "japan_1945", "usa_2027",
]

const CAMPAIGN_UNLOCK_LADDER := {
	"pravek_ua": [
		{"power_cards": ["SPEC_SHIELD"], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_FORGEMASTER"], "table_relics": []},
		{"power_cards": ["SPEC_VAMPIRE", "SPEC_ERA_IVORY"], "relics": ["REL_ERA_BONE_TOTEM"], "table_relics": ["TRELIC_WAR_HORN"]},
	],
	"antika": [
		{"power_cards": ["SPEC_SHIELD"], "relics": ["REL_FORGEMASTER"], "table_relics": []},
		{"power_cards": [], "relics": ["REL_FANG"], "table_relics": ["TRELIC_WAR_HORN"]},
		{"power_cards": ["SPEC_VAMPIRE"], "relics": ["REL_ERA_SCARAB"], "table_relics": ["TRELIC_BLOOD_SEAL"]},
		{"power_cards": ["SPEC_MIDAS", "SPEC_ERA_RA"], "relics": ["REL_IRON_BOOT"], "table_relics": ["TRELIC_SOUL_BELL"]},
	],
	"rim": [
		{"power_cards": ["SPEC_ALCHEMIST"], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_ERA_LAUREL"], "table_relics": ["TRELIC_IRON_CHAIN"]},
		{"power_cards": ["SPEC_MAGNET"], "relics": ["REL_ROYAL"], "table_relics": ["TRELIC_STAR_BOW"]},
		{"power_cards": ["SPEC_PLAGUE", "SPEC_ERA_AQUILA"], "relics": [], "table_relics": []},
	],
	"vikings": [
		{"power_cards": ["SPEC_SHIELD"], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_ERA_SUNSTONE"], "table_relics": ["TRELIC_WAR_HORN"]},
		{"power_cards": ["SPEC_STORM"], "relics": [], "table_relics": []},
		{"power_cards": ["SPEC_ERA_RUNE"], "relics": [], "table_relics": []},
	],
	"stredovek": [
		{"power_cards": ["SPEC_GAMBLER"], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_SEVEN_GRIMOIRE", "REL_ERA_ASTRONOMICAL"], "table_relics": ["TRELIC_CENSER"]},
		{"power_cards": ["SPEC_MIRROR"], "relics": [], "table_relics": ["TRELIC_HOLLOW_MASK"]},
		{"power_cards": ["SPEC_CROWN", "SPEC_ERA_GOLEM"], "relics": [], "table_relics": []},
	],
	"objavy": [
		{"power_cards": ["SPEC_STORM"], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_OVERCHARGE", "REL_ERA_COMPASS"], "table_relics": ["TRELIC_ASH_GLASS"]},
		{"power_cards": ["SPEC_PHOENIX"], "relics": [], "table_relics": ["TRELIC_PHOENIX_BOX"]},
		{"power_cards": ["SPEC_JESTER", "SPEC_ERA_KRAKEN"], "relics": ["REL_FINAL_TOLL"], "table_relics": []},
	],
	"prohibicia": [
		{"power_cards": [], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_ERA_LEDGER"], "table_relics": []},
		{"power_cards": [], "relics": [], "table_relics": []},
		{"power_cards": ["SPEC_CHRONOS", "SPEC_ERA_TOMMY"], "relics": [], "table_relics": []},
	],
	"inca": [
		{"power_cards": [], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_ROYAL"], "table_relics": []},
		{"power_cards": ["SPEC_ALCHEMIST"], "relics": [], "table_relics": []},
		{"power_cards": ["SPEC_CROWN"], "relics": [], "table_relics": []},
	],
	"samurai": [
		{"power_cards": [], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_IRON_BOOT"], "table_relics": []},
		{"power_cards": ["SPEC_SHIELD"], "relics": [], "table_relics": []},
		{"power_cards": ["SPEC_STORM"], "relics": [], "table_relics": []},
	],
	"pacific": [
		{"power_cards": [], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_OVERCHARGE"], "table_relics": []},
		{"power_cards": ["SPEC_MIRROR"], "relics": [], "table_relics": []},
		{"power_cards": ["SPEC_PHOENIX"], "relics": [], "table_relics": []},
	],
	"england_industrial": [
		{"power_cards": [], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_SEVEN_GRIMOIRE"], "table_relics": []},
		{"power_cards": ["SPEC_MAGNET"], "relics": [], "table_relics": []},
		{"power_cards": ["SPEC_GAMBLER"], "relics": [], "table_relics": []},
	],
	"japan_1945": [
		{"power_cards": [], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_FINAL_TOLL"], "table_relics": []},
		{"power_cards": ["SPEC_ORACLE"], "relics": [], "table_relics": []},
		{"power_cards": ["SPEC_PLAGUE"], "relics": [], "table_relics": []},
	],
	"usa_2027": [
		{"power_cards": [], "relics": [], "table_relics": []},
		{"power_cards": [], "relics": ["REL_CHRONO_P"], "table_relics": []},
		{"power_cards": ["SPEC_CHRONOS"], "relics": [], "table_relics": []},
		{"power_cards": ["SPEC_JESTER"], "relics": [], "table_relics": []},
	],
}

const DEFAULT_UNLOCKED_CARDS := [
	"CERVEN_7", "CERVEN_8", "CERVEN_9", "CERVEN_10", "CERVEN_D", "CERVEN_E",
	"ZELEN_7", "ZELEN_8", "ZELEN_9", "ZELEN_10", "ZELEN_H",
	"ZALUD_7", "ZALUD_8", "ZALUD_9", "ZALUD_D", "ZALUD_H",
	"GULA_7", "GULA_8", "GULA_9", "GULA_10", "GULA_E",
	"SPEC_ORACLE", "SPEC_HEX"
]

const ERA_BASE_TARGETS := {
	"pravek_ua": 56,
	"antika": 72,
	"rim": 105,
	"vikings": 135,
	"stredovek": 165,
	"inca": 195,
	"objavy": 240,
	"samurai": 255,
	"pacific": 270,
	"england_industrial": 285,
	"prohibicia": 300,
	"japan_1945": 330,
	"usa_2027": 360,
}

const CLASSIC_BASE_TARGETS := {
	"pravek_ua": 72,
	"antika": 92,
	"rim": 135,
	"vikings": 175,
	"stredovek": 215,
	"inca": 255,
	"objavy": 315,
	"samurai": 335,
	"pacific": 355,
	"england_industrial": 375,
	"prohibicia": 395,
	"japan_1945": 435,
	"usa_2027": 475,
}

const CLASSIC_STAGE_MULTS := {
	"pravek_ua": [0.74, 0.90, 1.08, 1.24],
	"antika": [0.78, 0.94, 1.12, 1.35],
	"rim": [0.80, 0.96, 1.14, 1.38],
	"vikings": [0.80, 0.96, 1.15, 1.40],
	"stredovek": [0.82, 0.98, 1.16, 1.40],
	"inca": [0.83, 0.99, 1.18, 1.42],
	"objavy": [0.85, 1.00, 1.20, 1.44],
	"samurai": [0.86, 1.02, 1.22, 1.46],
	"pacific": [0.86, 1.02, 1.22, 1.46],
	"england_industrial": [0.87, 1.04, 1.23, 1.48],
	"prohibicia": [0.88, 1.05, 1.24, 1.50],
	"japan_1945": [0.90, 1.06, 1.26, 1.52],
	"usa_2027": [0.92, 1.08, 1.28, 1.56],
}

const DIFFICULTY_PRESETS := {
	"traveler": {"id": "traveler", "target_mult": 1.00, "ai_pace": 0.90, "name": "Traveler (Relaxed)", "name_cs": "Poutník (Lehčí)"},
	"classic":  {"id": "classic",  "target_mult": 1.28, "ai_pace": 1.00, "name": "Strategist (Normal)", "name_cs": "Stratég (Normální)"},
	"master":   {"id": "master",   "target_mult": 1.59, "ai_pace": 1.15, "name": "Master (Hard)", "name_cs": "Mistr (Těžší)"},
}

const CARD_CLASSES := {
	"NORMAL": {
		"id": "NORMAL", "name": "Ironborne", "name_cs": "Obyčejná", "short_cls": "Normal", "short_cls_cs": "Klasika", "badge": "", "badge_cs": "", "shader_id": 0,
		"gold_bonus": 2, "max_charge": 0,
		"col": Color(0.84, 0.76, 0.56), "cost": 0,
		"desc": "Classic tavern card. Steady points and +2 bonus Florins on every play!",
		"desc_cs": "Klasická krčmová karta. Základní body a +2 Zlaté navíc při každém zahrání!"
	},
	"MAGE": {
		"id": "MAGE", "name": "Runecaster", "name_cs": "Mág", "short_cls": "Mage", "short_cls_cs": "Mág", "badge": "MAGE", "badge_cs": "MÁG", "shader_id": 1,
		"gold_bonus": 2, "max_charge": 2,
		"col": Color(0.56, 0.54, 0.86), "cost": 26,
		"desc": "Charges in hand (+1/round to 2/2). At 2/2: +15 pts, ×1.55 Mult, -10 Rival & +1 Card! (+5 pts uncharged).",
		"desc_cs": "Nabíjí se v ruce (+1/kolo do 2/2). Plná (2/2): +15 b., ×1.55, -10 soupeři a +1 karta! (+5 b. nenabitá)."
	},
	"KNIGHT": {
		"id": "KNIGHT", "name": "Mistblade", "name_cs": "Rytíř", "short_cls": "Knight", "short_cls_cs": "Rytíř", "badge": "KNIGHT", "badge_cs": "RYTÍŘ", "shader_id": 2,
		"gold_bonus": 2, "max_charge": 3,
		"col": Color(0.68, 0.76, 0.84), "cost": 24,
		"desc": "Stealth strike (+10 pts, ×1.5) & +1/3 Aegis Shield! 3 Knights (3/3) forge +1 Full Shield (blocks 1 HP DMG).",
		"desc_cs": "Rychlý úder (+10 b., ×1.5) v mlze a +1/3 Štítu! 3 Rytíři (3/3) ukovou +1 celý Štít (blokuje 1 HP DMG)."
	},
	"MERCHANT": {
		"id": "MERCHANT", "name": "Guildsman", "name_cs": "Kupec", "short_cls": "Merchant", "short_cls_cs": "Kupec", "badge": "GUILD", "badge_cs": "KUPEC", "shader_id": 3,
		"gold_bonus": 10, "max_charge": 0,
		"col": Color(0.88, 0.70, 0.28), "cost": 26,
		"desc": "Skips card power, but grants +8 pts & +10 Florins on play! Easy target for Thieves.",
		"desc_cs": "Nemá bojovou schopnost, ale dá +8 b. a +10 Zlatých! Snadný cíl pro Zloděje."
	},
	"THIEF": {
		"id": "THIEF", "name": "Cutpurse", "name_cs": "Zloděj", "short_cls": "Thief", "short_cls_cs": "Zloděj", "badge": "THIEF", "badge_cs": "ZLODĚJ", "shader_id": 4,
		"gold_bonus": 4, "max_charge": 0,
		"col": Color(0.32, 0.64, 0.48), "cost": 28,
		"desc": "Shadow Cut (+12 pts, -8 Rival; ×1.25 on 2+ combo, 7, or Power). Guess 2+ matching non-Mages: steal 1 card!",
		"desc_cs": "Stínový řez (+12 b., -8 soupeři; ×1.25 v kombu, na 7 či Mocné kartě). Tipni 2+ karty: ukradneš 1 kartu!"
	},
}

const EDITIONS := CARD_CLASSES

## 15 ORIGINÁLNYCH POWER KARIET
## Poznámka pre výtvarníka (vlastné assety): stačí uložiť PNG do `res://assets/cards/` s presným názvom
## v poli `art_file` (napr. `SPEC_VAMPIRE.png`, `SPEC_STORM.png`, ...). Hra ho automaticky načíta!
const POWER_CARDS := [
	{
		"id": "SPEC_VAMPIRE", "edition": "THIEF", "name": "Vampire Leech", "name_cs": "Upíří pijavice", "short": "LEECH", "short_cs": "UPÍR", "suit": "CERVEN",
		"pts": 22, "bonus_chips": 15, "rival_drain": 15, "x_mult": 1.5, "cost": 18, "rarity": "Uncommon", "rarity_cs": "Neobvyklá", "wild": false,
		"accent": Color(0.92, 0.16, 0.26), "art_file": "SPEC_VAMPIRE.png",
		"power_line": "Drain 15 pts from Rival", "power_line_cs": "Vysaje 15 b. soupeři",
		"desc": "Steals 15 pts from Rival (×1.5 Mult if Hearts active).",
		"desc_cs": "Sebere soupeři 15 bodů (×1.5 násobitel, pokud jedou Srdce)."
	},
	{
		"id": "SPEC_STORM", "edition": "MAGE", "name": "Thunder Strike", "name_cs": "Úder blesku", "short": "STORM", "short_cs": "BOUŘE", "suit": "ZELEN",
		"pts": 25, "extra_draw": 3, "x_mult": 1.5, "cost": 20, "rarity": "Rare", "rarity_cs": "Vzácná", "wild": false,
		"accent": Color(0.32, 0.88, 1.0), "art_file": "SPEC_STORM.png",
		"power_line": "+3 Draw & ×1.5 Surge", "power_line_cs": "+3 lízání a ×1.5 výboj",
		"desc": "Rival draws +3 cards & next Combo gains ×1.5 Surge!",
		"desc_cs": "Soupeř líže +3 karty a příští kombo získá ×1.5 výboj!"
	},
	{
		"id": "SPEC_MIRROR", "edition": "MAGE", "name": "Twin Mirror", "name_cs": "Zrcadlo ozvěn", "short": "MIRROR", "short_cs": "ZRCADLO", "suit": "CERVEN",
		"pts": 18, "cost": 19, "rarity": "Rare", "rarity_cs": "Vzácná", "wild": true,
		"accent": Color(0.76, 0.84, 1.0), "art_file": "SPEC_MIRROR.png",
		"power_line": "Echo Last Played Card", "power_line_cs": "Zopakuje minulou kartu",
		"desc": "WILD: Copies the last played card and triggers its power again!",
		"desc_cs": "DIVOKÁ: Zopakuje poslední hranou kartu včetně její síly!"
	},
	{
		"id": "SPEC_ALCHEMIST", "edition": "MERCHANT", "name": "Gold Transmuter", "name_cs": "Alchymista", "short": "ALCH", "short_cs": "ALCHYM.", "suit": "ZALUD",
		"pts": 20, "cost": 17, "rarity": "Uncommon", "rarity_cs": "Neobvyklá", "wild": false,
		"accent": Color(1.0, 0.78, 0.24), "art_file": "SPEC_ALCHEMIST.png",
		"power_line": "Upgrade Hand +1 Phial", "power_line_cs": "Povýší kartu +1 Ohněm",
		"desc": "Turns 1 Normal card in hand into Mage/Knight/Thief & adds +1 Fire Phial!",
		"desc_cs": "Promění 1 obyčejnou kartu v ruce na Mága/Rytíře a přidá +1 Baňku!"
	},
	{
		"id": "SPEC_ORACLE", "edition": "MAGE", "name": "Seer's Eye", "name_cs": "Oko věštce", "short": "SEER", "short_cs": "VĚŠTEC", "suit": "ZELEN",
		"pts": 18, "threat_bonus_pts": 10, "cost": 14, "rarity": "Common", "rarity_cs": "Běžná", "wild": false,
		"accent": Color(0.50, 0.96, 0.82), "art_file": "SPEC_ORACLE.png",
		"power_line": "Reveal +1 (+10 vs Threat)", "power_line_cs": "Odhalí +1 (+10 proti hrozbě)",
		"desc": "Flips Rival's cards face-up for 2 turns, draws +1 card & gains +10 pts if Rival holds a 7/E/K threat.",
		"desc_cs": "Na 2 kola odkryje soupeře, lízne +1 kartu a přidá +10 b., pokud soupeř drží 7/E/K."
	},
	{
		"id": "SPEC_PHOENIX", "edition": "MAGE", "name": "Ash Phoenix", "name_cs": "Fénix z popela", "short": "PHOENIX", "short_cs": "FÉNIX", "suit": "CERVEN",
		"pts": 30, "bonus_chips": 30, "cost": 22, "rarity": "Rare", "rarity_cs": "Vzácná", "wild": false,
		"accent": Color(1.0, 0.48, 0.16), "art_file": "SPEC_PHOENIX.png",
		"power_line": "Clear Curse +30 Burn", "power_line_cs": "Zruší útok +30 b.",
		"desc": "Cancels pending Draw curses, adds +30 pts & returns to Deck!",
		"desc_cs": "Spálí hrozbu lízání (+2), přidá +30 b. a vrátí se do balíčku!"
	},
	{
		"id": "SPEC_MIDAS", "edition": "MERCHANT", "name": "Midas Touch", "name_cs": "Midasův dotek", "short": "MIDAS", "short_cs": "MIDAS", "suit": "GULA",
		"pts": 20, "bonus_chips": 20, "bonus_gold": 10, "bells_gold_bonus": 6, "cost": 26, "rarity": "Uncommon", "rarity_cs": "Neobvyklá", "wild": false,
		"accent": Color(1.0, 0.86, 0.22), "art_file": "SPEC_MIDAS.png",
		"power_line": "+20 pts & +10g (+6g Bells/Combo)", "power_line_cs": "+20 b. & +10g (+6g Kule/Kombo)",
		"desc": "Grants +20 bonus pts & +10 Florins (+6 extra Florins with Bells or in a Combo)!",
		"desc_cs": "Přidá +20 bonusových bodů a +10 Zlatých (+6 Zlatých navíc s Kulemi nebo v kombu)!"
	},
	{
		"id": "SPEC_CHRONOS", "edition": "MAGE", "name": "Chronos Glass", "name_cs": "Presýpací hodiny", "short": "TIME", "short_cs": "ČAS", "suit": "GULA",
		"pts": 25, "cost": 24, "rarity": "Mythic", "rarity_cs": "Mýtická", "wild": true,
		"accent": Color(0.96, 0.88, 0.44), "art_file": "SPEC_CHRONOS.png",
		"power_line": "Extra Turn Immediately!", "power_line_cs": "Hraješ ihned znovu!",
		"desc": "WILD: Freezes time — you take another turn immediately!",
		"desc_cs": "DIVOKÁ: Zastaví čas — soupeř nehraje a ty jdeš hned znovu!"
	},
	{
		"id": "SPEC_JESTER", "edition": "THIEF", "name": "Tavern Jester", "name_cs": "Krčmový šašek", "short": "JESTER", "short_cs": "ŠAŠEK", "suit": "GULA",
		"pts": 20, "cost": 20, "rarity": "Rare", "rarity_cs": "Vzácná", "wild": true,
		"accent": Color(0.96, 0.34, 0.82), "art_file": "SPEC_JESTER.png",
		"power_line": "Trigger Relics Twice!", "power_line_cs": "Relikvie 2× za tah!",
		"desc": "WILD: Fires all your equipped Relics twice in this Slam!",
		"desc_cs": "DIVOKÁ: Spustí všechny tvé Relikvie v tomto tahu dvakrát!"
	},
	{
		"id": "SPEC_HEX", "edition": "THIEF", "name": "Shadow Hex", "name_cs": "Kletba stínu", "short": "HEX", "short_cs": "KLETBA", "suit": "ZALUD",
		"pts": 15, "bonus_chips": 12, "rival_drain": 12, "rival_weaken": true, "cost": 16, "rarity": "Common", "rarity_cs": "Běžná", "wild": false,
		"accent": Color(0.66, 0.28, 0.94), "art_file": "SPEC_HEX.png",
		"power_line": "-12 Rival & -30% Next Play", "power_line_cs": "Soupeř -12 b. & -30 % tah",
		"desc": "15 base + 12 bonus, drains 12 Rival pts & weakens Rival's next play by 30%.",
		"desc_cs": "15 základ + 12 bonus, vysaje soupeři 12 b. a oslabí jeho další tah o 30 %."
	},
	{
		"id": "SPEC_MAGNET", "edition": "MAGE", "name": "Rune Magnet", "name_cs": "Runový magnet", "short": "MAGNET", "short_cs": "MAGNET", "suit": "GULA",
		"pts": 18, "cost": 16, "rarity": "Uncommon", "rarity_cs": "Neobvyklá", "wild": false,
		"accent": Color(0.45, 0.78, 1.0), "art_file": "SPEC_MAGNET.png",
		"power_line": "Pull 2 Matching Cards", "power_line_cs": "Přitáhne 2 stejné karty",
		"desc": "Pulls up to 2 matching-rank cards from Deck into your hand!",
		"desc_cs": "Vytáhne z balíčku až 2 stejné hodnoty přímo do tvé ruky!"
	},
	{
		"id": "SPEC_SHIELD", "edition": "KNIGHT", "name": "Iron Bastion", "name_cs": "Železná bašta", "short": "SHIELD", "short_cs": "ŠTÍT", "suit": "ZALUD",
		"pts": 22, "cost": 15, "rarity": "Common", "rarity_cs": "Běžná", "wild": false,
		"accent": Color(0.68, 0.78, 0.88), "art_file": "SPEC_SHIELD.png",
		"power_line": "+2 Reflect Shields", "power_line_cs": "+2 Odrazové štíty",
		"desc": "Grants 2 Shields: blocks & rebounds Rival attacks!",
		"desc_cs": "Přidá 2 Štíty: vykryjí a odrazí příští útoky soupeře!"
	},
	{
		"id": "SPEC_GAMBLER", "edition": "MERCHANT", "name": "Loaded Dice", "name_cs": "Cinknuté kostky", "short": "DICE", "short_cs": "KOSTKY", "suit": "ZALUD",
		"pts": 15, "x_mult": 1.75, "x_mult_combo": 2.50, "cost": 22, "rarity": "Uncommon", "rarity_cs": "Neobvyklá", "wild": true,
		"accent": Color(0.98, 0.62, 0.20), "art_file": "SPEC_GAMBLER.png",
		"power_line": "×1.75 Solo / ×2.5 Combo", "power_line_cs": "×1.75 Sólo / ×2.5 Kombo",
		"desc": "WILD: Deterministic ×1.75 Mult solo, or ×2.5 Mult when played in a Combo!",
		"desc_cs": "DIVOKÁ: Dává ×1.75 násobič sólo, nebo ×2.5 násobič v kombu!"
	},
	{
		"id": "SPEC_PLAGUE", "edition": "THIEF", "name": "Frost Blight", "name_cs": "Mrazivá zhouba", "short": "FROST", "short_cs": "MRÁZ", "suit": "ZELEN",
		"pts": 24, "rival_drain": 15, "cost": 20, "rarity": "Uncommon", "rarity_cs": "Neobvyklá", "wild": false,
		"accent": Color(0.42, 0.92, 0.98), "art_file": "SPEC_PLAGUE.png",
		"power_line": "Stun Rival & -15 pts", "power_line_cs": "Omráčí soupeře a -15 b.",
		"desc": "Chills Rival (-15 pts) & stuns them for 1 turn!",
		"desc_cs": "Zmrazí soupeře (-15 b.) a vynechá mu 1 tah!"
	},
	{
		"id": "SPEC_CROWN", "edition": "KNIGHT", "name": "Royal Decree", "name_cs": "Královský glejt", "short": "CROWN", "short_cs": "KORUNA", "suit": "GULA",
		"pts": 26, "per_court_chips": 20, "cost": 24, "rarity": "Rare", "rarity_cs": "Vzácná", "wild": false,
		"accent": Color(1.0, 0.86, 0.30), "art_file": "SPEC_CROWN.png",
		"power_line": "+20/Court Card Held", "power_line_cs": "+20 b. za figuru v ruce",
		"desc": "Adds +20 pts for every Court Card (D/H/K/E) in your hand!",
		"desc_cs": "Přidá +20 bodů za každého Spodka, Svrška, Krále či Eso v ruce!"
	},
	# --- 5 MYTHIC ERA POWER CARDS (Unlocked by clearing each Era Boss) ---
	{
		"id": "SPEC_ERA_RA", "edition": "MAGE", "era_id": "antika", "is_era_mythic": true,
		"name": "Solar Eye of Ra", "name_cs": "Sluneční oko Ra", "short": "RA", "short_cs": "RA", "suit": "GULA",
		"pts": 35, "bonus_chips": 35, "x_mult": 1.40, "cost": 34, "rarity": "Mythic Era", "rarity_cs": "Mýtická (Éra)", "wild": true,
		"accent": Color(1.0, 0.84, 0.22), "art_file": "SPEC_ERA_RA.png",
		"power_line": "WILD: +35 Burn, ×1.4 & +1 HP", "power_line_cs": "DIVOKÁ: +35 b., ×1.4 a +1 HP",
		"desc": "MYTHIC ERA: WILD card. Deals +35 Solar Burn, ×1.4 Combo Mult & heals +1 HP!",
		"desc_cs": "MÝTICKÁ ÉRA: Divoká karta. Dá +35 slunečních bodů, ×1.4 kombo a vyléčí +1 HP!"
	},
	{
		"id": "SPEC_ERA_AQUILA", "edition": "KNIGHT", "era_id": "rim", "is_era_mythic": true,
		"name": "Legion's Golden Aquila", "name_cs": "Zlatý orel legie", "short": "AQUILA", "short_cs": "OREL", "suit": "ZALUD",
		"pts": 28, "bonus_chips": 28, "x_mult": 1.35, "cost": 34, "rarity": "Mythic Era", "rarity_cs": "Mýtická (Éra)", "wild": false,
		"accent": Color(0.98, 0.28, 0.22), "art_file": "SPEC_ERA_AQUILA.png",
		"power_line": "+3 Shields, +28 & ×1.35", "power_line_cs": "+3 Štíty, +28 b. a ×1.35",
		"desc": "MYTHIC ERA: Raises +3 Shields, +28 Score & ×1.35 Legion Mult!",
		"desc_cs": "MÝTICKÁ ÉRA: Přidá +3 Štíty, +28 bodů a ×1.35 legionářský násobič!"
	},
	{
		"id": "SPEC_ERA_GOLEM", "edition": "KNIGHT", "era_id": "stredovek", "is_era_mythic": true,
		"name": "Clay Golem of Prague", "name_cs": "Pražský Golem", "short": "GOLEM", "short_cs": "GOLEM", "suit": "CERVEN",
		"pts": 24, "bonus_chips": 24, "rival_drain": 24, "cost": 34, "rarity": "Mythic Era", "rarity_cs": "Mýtická (Éra)", "wild": false,
		"accent": Color(0.96, 0.56, 0.18), "art_file": "SPEC_ERA_GOLEM.png",
		"power_line": "+24, -24 Rival & Stun", "power_line_cs": "+24 b., -24 soupeři a Omráčení",
		"desc": "MYTHIC ERA: Strikes +24 Score, crushes -24 Rival pts & stuns Rival for 1 turn!",
		"desc_cs": "MÝTICKÁ ÉRA: Udeří za +24 bodů, srazí soupeři -24 b. a omráčí ho na 1 tah!"
	},
	{
		"id": "SPEC_ERA_KRAKEN", "edition": "KNIGHT", "era_id": "objavy", "is_era_mythic": true,
		"name": "Abyssal Kraken", "name_cs": "Hlubinný Kraken", "short": "KRAKEN", "short_cs": "KRAKEN", "suit": "ZELEN",
		"pts": 26, "bonus_chips": 0, "rival_drain": 15, "x_mult": 1.50, "extra_draw": 4, "cost": 36, "rarity": "Mythic Era", "rarity_cs": "Mýtická (Éra)", "wild": true,
		"accent": Color(0.18, 0.88, 0.78), "art_file": "SPEC_ERA_KRAKEN.png",
		"power_line": "WILD: +4 Draw, -15 & ×1.5", "power_line_cs": "DIVOKÁ: +4 lízání, -15 b. a ×1.5",
		"desc": "MYTHIC ERA: WILD card. Forces Rival +4 Draw, drains -15 pts & ×1.5 Surge!",
		"desc_cs": "MÝTICKÁ ÉRA: Divoká karta. Soupeř líže +4 karty, ztratí -15 b. a ×1.5 výboj!"
	},
	{
		"id": "SPEC_ERA_TOMMY", "edition": "THIEF", "era_id": "prohibicia", "is_era_mythic": true,
		"name": "Syndicate Overdrive", "name_cs": "Převrat Syndikátu", "short": "TOMMY", "short_cs": "SYNDIKÁT", "suit": "GULA",
		"pts": 30, "bonus_chips": 30, "bonus_gold": 18, "cost": 38, "rarity": "Mythic Era", "rarity_cs": "Mýtická (Éra)", "wild": true,
		"accent": Color(1.0, 0.34, 0.28), "art_file": "SPEC_ERA_TOMMY.png",
		"power_line": "WILD: +30, +18g, +1 Phial & Turn", "power_line_cs": "DIVOKÁ: +30 b., +18g, +1 Baňka, Tah",
		"desc": "MYTHIC ERA: WILD card. +30 Score, +18 Florins, +1 Fire Phial & Extra Turn!",
		"desc_cs": "MÝTICKÁ ÉRA: Divoká karta. +30 bodů, +18 Zlaťáků, +1 Ohnivá baňka a Tah navíc!"
	},
	{
		"id": "SPEC_ERA_RUNE", "edition": "KNIGHT", "era_id": "vikings", "is_era_mythic": true,
		"name": "Runic Longship", "name_cs": "Runový drakkar", "short": "RUNE", "short_cs": "RUNA", "suit": "ZELEN",
		"pts": 28, "bonus_chips": 28, "extra_draw": 2, "x_mult": 1.45, "cost": 34, "rarity": "Mythic Era", "rarity_cs": "Mýtická (Éra)", "wild": true,
		"accent": Color(0.46, 0.86, 1.0), "art_file": "SPEC_ERA_RUNE.png",
		"power_line": "WILD: +28, ×1.45, +2 Draw & Shield", "power_line_cs": "DIVOKÁ: +28 b., ×1.45, +2 lízání & Štít",
		"desc": "MYTHIC ERA: WILD card. +28 Score, ×1.45 Storm Surge, Rival +2 Draw & +1 Shield!",
		"desc_cs": "MÝTICKÁ ÉRA: Divoká karta. +28 b., ×1.45 bouře, soupeř +2 karty a +1 Štít!"
	},
	{
		"id": "SPEC_ERA_IVORY", "edition": "KNIGHT", "era_id": "pravek_ua", "is_era_mythic": true,
		"name": "Mammoth Ivory Totem", "name_cs": "Mamutí slonovinový totem", "short": "IVORY", "short_cs": "TOTEM", "suit": "ZALUD",
		"pts": 26, "bonus_chips": 26, "x_mult": 1.35, "cost": 32, "rarity": "Mythic Era", "rarity_cs": "Mýtická (Éra)", "wild": false,
		"accent": Color(0.96, 0.74, 0.36), "art_file": "SPEC_ERA_IVORY.png",
		"power_line": "+26, ×1.35 Combo & +2 Shields", "power_line_cs": "+26 b., ×1.35 kombo & +2 Štíty",
		"desc": "MYTHIC ERA: +26 Score, ×1.35 Mult in Combos & +2 Hearth Shields!",
		"desc_cs": "MÝTICKÁ ÉRA: +26 bodů, ×1.35 v kombu a +2 Štíty ohniště!"
	},
]

# ============================================================================
# 8 CORE BUILD RELICS (4 Deck Builds × 2 Signature Relics each — v0.192 Overhaul)
# ============================================================================
const RELICS := [
	# --- Build 1: GUILLOTINE ACES ---
	{
		"id": "REL_FORGEMASTER", "build_id": "GUILLOTINE_ACES",
		"name": "Executioner's Anvil", "name_cs": "Katova kovadlina", "icon": "Anvil", "icon_key": "sword",
		"glb": "res://assets/models/relics/TRELIC_IRON_CHAIN.glb", "cost": 22,
		"category": "Guillotine Build", "category_cs": "Build: Kat (Esa)", "col": Color(0.32, 0.88, 1.0),
		"desc": "GUILLOTINE RELIC: +15 pts on every Ace (E) or Knight card & +20 pts on 2+ card Combos.",
		"desc_cs": "RELIKVIE KATA: +15 b. za každé Eso (E) nebo Rytíře a +20 b. za každé kombo (2+)."
	},
	{
		"id": "REL_FINAL_TOLL", "build_id": "GUILLOTINE_ACES",
		"name": "Executioner's Oath", "name_cs": "Katova přísaha", "icon": "Blade", "icon_key": "dagger",
		"glb": "res://assets/models/relics/REL_PHOENIX_F.glb", "cost": 34,
		"x_mult_combo": 1.40, "x_mult_finish": 1.85,
		"category": "Guillotine Build", "category_cs": "Build: Kat (Esa)", "col": Color(1.0, 0.28, 0.34),
		"desc": "GUILLOTINE RELIC: ×1.4 X-Mult on 2+ card Combos (×1.85 when finishing with ≤1 card left)!",
		"desc_cs": "RELIKVIE KATA: ×1.4 násobič u 2+ komba (×1.85, když zbývá ≤1 karta v ruce)!"
	},
	# --- Build 2: MIRROR MONARCH ---
	{
		"id": "REL_ROYAL", "build_id": "MIRROR_MONARCH",
		"name": "Monarch's Signet", "name_cs": "Královská pečeť", "icon": "Ring", "icon_key": "crown",
		"glb": "res://assets/models/relics/TRELIC_BLOOD_SEAL.glb", "cost": 24,
		"category": "Monarch Build", "category_cs": "Build: Panovník", "col": Color(1.0, 0.84, 0.34),
		"desc": "MONARCH RELIC: Court Cards (D/H/K/E) score +12 extra pts & Kings grant +1 Shield.",
		"desc_cs": "RELIKVIE PANOVNÍKA: Figury (D/H/K/E) dávají +12 b. a Králové přidají +1 Štít."
	},
	{
		"id": "REL_IRON_BOOT", "build_id": "MIRROR_MONARCH",
		"name": "Aegis Greaves", "name_cs": "Královské holeně", "icon": "Armor", "icon_key": "shield",
		"glb": "res://assets/models/relics/REL_KNUCKLE.glb", "cost": 22,
		"category": "Monarch Build", "category_cs": "Build: Panovník", "col": Color(0.74, 0.82, 0.92),
		"desc": "MONARCH RELIC: Start every match with +1 Shield & +25 Score; Queens/Jacks gain ×1.25 Mult.",
		"desc_cs": "RELIKVIE PANOVNÍKA: Start s +1 Štítem a +25 b.; Spodci a Svršci mají ×1.25 násobič."
	},
	# --- Build 3: CHAOS JESTER ---
	{
		"id": "REL_GREED", "build_id": "CHAOS_JESTER",
		"name": "Trickster's Scale", "name_cs": "Šaškovy váhy", "icon": "Coin", "icon_key": "coin",
		"glb": "res://assets/models/relics/TRELIC_GOLD_SCALES.glb", "cost": 20,
		"category": "Jester Build", "category_cs": "Build: Šašek", "col": Color(1.0, 0.82, 0.24),
		"desc": "JESTER RELIC: +8 Florins on Bells or Power plays & +12 pts on Wild Queens (H).",
		"desc_cs": "RELIKVIE ŠAŠKA: +8 Zlatých za Koule či Mocné karty a +12 b. za Svršky (H)."
	},
	{
		"id": "REL_SEVEN_GRIMOIRE", "build_id": "CHAOS_JESTER",
		"name": "Grimoire of Sevens", "name_cs": "Grimoár sedmiček", "icon": "Grim", "icon_key": "scroll",
		"glb": "res://assets/models/relics/REL_CHAMOIS.glb", "cost": 26,
		"category": "Jester Build", "category_cs": "Build: Šašek", "col": Color(0.94, 0.40, 0.84),
		"desc": "JESTER RELIC: Every Seven (7) or Thief play adds +12 pts & drains -10 pts from Rival!",
		"desc_cs": "RELIKVIE ŠAŠKA: Každá Sedma (7) či Zloděj přidá +12 b. a vysaje -10 b. ze soupeře!"
	},
	# --- Build 4: MISTBLADE SHADOW ---
	{
		"id": "REL_FANG", "build_id": "MISTBLADE_DUELIST",
		"name": "Phantom Fang", "name_cs": "Stínový tesák", "icon": "Fang", "icon_key": "blood",
		"glb": "res://assets/models/relics/REL_FANG.glb", "cost": 22,
		"category": "Mistblade Build", "category_cs": "Build: Rytíř mlhy", "col": Color(0.92, 0.20, 0.34),
		"desc": "MISTBLADE RELIC: Hearts & Shadow combos drain -12 pts from Rival & add +8 pts.",
		"desc_cs": "RELIKVIE MLHY: Srdce a stínová komba vysají -12 b. soupeři a přidají +8 b."
	},
	{
		"id": "REL_OVERCHARGE", "build_id": "MISTBLADE_DUELIST",
		"name": "Mistborn Conduit", "name_cs": "Mlžný reaktor", "icon": "Tower", "icon_key": "mist",
		"glb": "res://assets/models/relics/TRELIC_CENSER.glb", "cost": 34,
		"category": "Mistblade Build", "category_cs": "Build: Rytíř mlhy", "col": Color(0.38, 0.96, 0.78),
		"desc": "MISTBLADE RELIC: 2+ Combos grant +1 Mage Charge & ×1.45 Mult on Mage/Power bursts!",
		"desc_cs": "RELIKVIE MLHY: 2+ komba přidají +1 Mage Charge a ×1.45 násobič na Mágy a Mocné karty!"
	},
	# --- 5 ERA PASSIVE RELICS (Campaign Overhaul G3) ---
	{
		"id": "REL_ERA_SCARAB", "build_id": "ERA_ANTIKA", "era_id": "antika",
		"name": "Sun Scarab", "name_cs": "Sluneční skarabeus", "icon": "Scarab", "icon_key": "coin",
		"glb": "res://assets/models/relics/TRELIC_GOLD_SCALES.glb", "cost": 32,
		"category": "Egypt Era Relic", "category_cs": "Relikvie: Egypt", "col": Color(1.0, 0.82, 0.24),
		"desc": "ERA RELIC: Bells & Power Cards add +14 Score & +4 Florins!",
		"desc_cs": "ÉROVÁ RELIKVIE: Koule a Mocné karty přidají +14 bodů a +4 Zlaťáky!"
	},
	{
		"id": "REL_ERA_LAUREL", "build_id": "ERA_RIM", "era_id": "rim",
		"name": "Imperial Laurel", "name_cs": "Císařský vavřín", "icon": "Laurel", "icon_key": "shield",
		"glb": "res://assets/models/relics/TRELIC_WAR_HORN.glb", "cost": 34,
		"category": "Rome Era Relic", "category_cs": "Relikvie: Řím", "col": Color(0.96, 0.34, 0.26),
		"desc": "ERA RELIC: 2+ Card Combos grant +18 Score & +1 Shield!",
		"desc_cs": "ÉROVÁ RELIKVIE: Komba ze 2+ karet přidají +18 bodů a +1 Štít!"
	},
	{
		"id": "REL_ERA_ASTRONOMICAL", "build_id": "ERA_STREDOVEK", "era_id": "stredovek",
		"name": "Orloj Gear", "name_cs": "Kolo Orloje", "icon": "Orloj", "icon_key": "crown",
		"glb": "res://assets/models/relics/TRELIC_ASH_GLASS.glb", "cost": 36,
		"category": "Europe Era Relic", "category_cs": "Relikvie: Evropa", "col": Color(0.98, 0.78, 0.32),
		"desc": "ERA RELIC: Tens (10), Kings (K) & Aces (E) gain ×1.30 X-Mult & +10 Score!",
		"desc_cs": "ÉROVÁ RELIKVIE: Desítky (10), Králové (K) a Esa (E) mají ×1.30 násobič a +10 bodů!"
	},
	{
		"id": "REL_ERA_COMPASS", "build_id": "ERA_OBJAVY", "era_id": "objavy",
		"name": "Corsair's Astrolabe", "name_cs": "Korzárský astroláb", "icon": "Compass", "icon_key": "dagger",
		"glb": "res://assets/models/relics/TRELIC_STAR_BOW.glb", "cost": 38,
		"category": "Pirate Era Relic", "category_cs": "Relikvie: Piráti", "col": Color(0.24, 0.90, 0.82),
		"desc": "ERA RELIC: Leaves & Wild cards drain -14 Rival pts & add +12 Score!",
		"desc_cs": "ÉROVÁ RELIKVIE: Listy a Divoké karty vysají soupeři -14 b. a přidají +12 b.!"
	},
	{
		"id": "REL_ERA_LEDGER", "build_id": "ERA_PROHIBICIA", "era_id": "prohibicia",
		"name": "Black Ledger", "name_cs": "Černá kniha dluhů", "icon": "Ledger", "icon_key": "scroll",
		"glb": "res://assets/models/relics/TRELIC_SOUL_BELL.glb", "cost": 48,
		"bonus_chips": 15, "x_mult": 1.20, "requires_combo": true,
		"category": "Prohibition Relic", "category_cs": "Relikvie: Prohibice", "col": Color(1.0, 0.42, 0.32),
		"desc": "ERA RELIC: Power Cards played in a 2+ Combo gain +15 Score & ×1.20 X-Mult!",
		"desc_cs": "ÉROVÁ RELIKVIE: Mocné karty zahrané v 2+ kombu získají +15 bodů a ×1.20 násobič!"
	},
	{
		"id": "REL_ERA_SUNSTONE", "build_id": "ERA_VIKINGS", "era_id": "vikings",
		"name": "Viking Sunstone", "name_cs": "Vikingský sluneční kámen", "icon": "Sunstone", "icon_key": "shield",
		"glb": "res://assets/models/relics/TRELIC_STAR_BOW.glb", "cost": 34,
		"category": "Viking Era Relic", "category_cs": "Relikvie: Vikingové", "col": Color(0.46, 0.86, 1.0),
		"desc": "ERA RELIC: 2+ Combos or 7/E plays grant +14 Score (+1 Shield on 7/E plays)!",
		"desc_cs": "ÉROVÁ RELIKVIE: 2+ komba či 7/E karty přidají +14 b. (+1 Štít za 7/E)!"
	},
	{
		"id": "REL_ERA_BONE_TOTEM", "build_id": "ERA_PRAVEK", "era_id": "pravek_ua",
		"name": "Carved Bone Totem", "name_cs": "Vyřezaný kostěný totem", "icon": "Totem", "icon_key": "coin",
		"glb": "res://assets/models/relics/TRELIC_HOLLOW_MASK.glb", "cost": 30,
		"category": "Prehistory Relic", "category_cs": "Relikvie: Pravěk", "col": Color(0.92, 0.74, 0.38),
		"desc": "ERA RELIC: Acorn plays & 2+ Combos grant +12 Score & +4 Florins!",
		"desc_cs": "ÉROVÁ RELIKVIE: Žaludové karty a 2+ komba přidají +12 bodů a +4 Zlaťáky!"
	},
]

static func get_relic_glb_path(relic_id: String) -> String:
	var r := get_relic(relic_id)
	if not r.is_empty():
		return str(r.get("glb", ""))
	var tr := get_table_relic(relic_id)
	if not tr.is_empty():
		var tid := str(tr.get("id", ""))
		return "res://assets/models/relics/%s.glb" % tid
	return ""

const ALCHEMY_ITEMS := [
	{
		"id": "ALC_REMOVE", "name": "Acid of Oblivion", "name_cs": "Kyselina zapomnění", "action": "remove", "cost": 15,
		"col": Color(0.68, 0.94, 0.38), "sub": "Remove 1 Card", "sub_cs": "Odebrat 1 kartu",
		"desc": "Dissolve 1 chosen card from your deck (min 12 cards).",
		"desc_cs": "Navždy rozpustí 1 vybranou kartu z tvého balíčku (min. 12 karet)."
	},
	{
		"id": "ALC_CLONE", "name": "Doppelganger Phial", "name_cs": "Klonovací lektvar", "action": "clone", "cost": 20,
		"col": Color(0.54, 0.86, 1.0), "sub": "Clone 1 Card (+1)", "sub_cs": "Zdvojit 1 kartu (+1)",
		"desc": "Clone 1 chosen card in your deck (keeps Suit & Class)!",
		"desc_cs": "Navždy zdvojí vybranou kartu v balíčku včetně její třídy!"
	},
	{
		"id": "ALC_CONVERT_SUIT", "name": "Prismatic Suit Ink", "name_cs": "Měnič barvy", "action": "convert_suit", "cost": 14,
		"col": Color(0.96, 0.44, 0.56), "sub": "Change Card Suit", "sub_cs": "Změnit barvu karty",
		"desc": "Convert 1 card's Suit to Hearts, Leaves, Acorns, or Bells!",
		"desc_cs": "Změní barvu vybrané karty na Srdce, Listí, Žaludy nebo Koule!"
	},
	{
		"id": "ALC_INFUSE_MAGE", "name": "Runecaster Tome", "name_cs": "Kniha Mága", "action": "infuse", "edition": "MAGE", "cost": 16,
		"col": Color(0.64, 0.44, 1.0), "sub": "Class: Mage", "sub_cs": "Třída: Mág",
		"desc": "Make 1 card MAGE: charges in hand (2/2) for +20 pts & ×2.0!",
		"desc_cs": "Udělá z karty Mága: nabíjí se v ruce (2/2) na +20 b. a ×2.0!"
	},
	{
		"id": "ALC_INFUSE_KNIGHT", "name": "Mistblade Banner", "name_cs": "Prapor Rytíře", "action": "infuse", "edition": "KNIGHT", "cost": 18,
		"col": Color(0.60, 0.88, 0.98), "sub": "Class: Knight", "sub_cs": "Třída: Rytíř",
		"desc": "Make 1 card KNIGHT: +10 pts, ×1.5 & Battle Mist trap!",
		"desc_cs": "Udělá z karty Rytíře: +10 b., ×1.5 a mlžná past!"
	},
	{
		"id": "ALC_INFUSE_MERCHANT", "name": "Guildsman Charter", "name_cs": "Listina Kupce", "action": "infuse", "edition": "MERCHANT", "cost": 24,
		"col": Color(1.0, 0.82, 0.24), "sub": "Class: Merchant", "sub_cs": "Třída: Kupec",
		"desc": "Make 1 card MERCHANT: skips ability for +8 pts & +10 Florins on play!",
		"desc_cs": "Udělá z karty Kupce: bez schopnosti, ale dá +8 b. a +10 Zlatých!"
	},
	{
		"id": "ALC_INFUSE_THIEF", "name": "Cutpurse Dagger", "name_cs": "Dýka Zloděje", "action": "infuse", "edition": "THIEF", "cost": 22,
		"col": Color(0.28, 0.90, 0.56), "sub": "Class: Thief", "sub_cs": "Třída: Zloděj",
		"desc": "Make 1 card THIEF: guess Rival pairs to steal cards & +2 Draw!",
		"desc_cs": "Udělá z karty Zloděje: tipni pár soupeře, ukradneš kartu +2 lízání!"
	},
]

const ERA_STAGES := {
	"antika": [
		{
			"stage_idx": 0, "city_id": "abu_simbel", "city_name": "Abu Simbel", "city_name_cs": "Abú Simbel",
			"char_id": "khaemwaset", "stage_name": "Khaemwaset, Sun-Gate Warden", "stage_name_cs": "Khaemwaset, Strážce sluneční brány",
			"boss_mod": "", "boss_desc": "", "boss_desc_cs": "",
			"target_mult": 0.78, "gold": 18, "map_uv": Vector2(0.53, 0.84), "is_ship": false,
		},
		{
			"stage_idx": 1, "city_id": "luxor", "city_name": "Luxor", "city_name_cs": "Luxor",
			"char_id": "amenhotep", "stage_name": "Amenhotep, High Scribe of Karnak", "stage_name_cs": "Amenhotep, Vrchní písař z Karnaku",
			"boss_mod": "SCROLL_TAX", "boss_desc": "Deck draws cost 2 pts; same suit grants Flow bonus!", "boss_desc_cs": "Lízání z balíčku stojí 2 b.; stejná barva dává bonus!",
			"target_mult": 0.94, "gold": 22, "map_uv": Vector2(0.58, 0.62), "is_ship": false,
		},
		{
			"stage_idx": 2, "city_id": "alexandria", "city_name": "Alexandria", "city_name_cs": "Alexandrie",
			"char_id": "ptolemy_scholar", "stage_name": "Hypatia, Oracle of the Lighthouse", "stage_name_cs": "Hypatia, Věštkyně z Majáku",
			"boss_mod": "PHAROS_BEACON", "boss_desc": "Even turns: Hearts/Bells +12 pts; off-suit solo plays grant Rival +4!", "boss_desc_cs": "Sudá kola: Srdce/Koule +12 b.; sólo jiná barva dá soupeři +4 b.!",
			"target_mult": 1.12, "gold": 28, "map_uv": Vector2(0.42, 0.22), "is_ship": false,
		},
		{
			"stage_idx": 3, "city_id": "giza", "city_name": "Giza", "city_name_cs": "Gíza",
			"char_id": "ramesses_ii", "stage_name": "Pharaoh Ramesses II (BOSS)", "stage_name_cs": "Faraon Ramesse II. (BOSS)",
			"boss_mod": "PHARAOH_SEAL", "boss_desc": "Solo plays <20 pts pay -2 tax; Power Cards & Combos gain +15!", "boss_desc_cs": "Slabé karty (<20 b.) mají daň -2 b.; komba a Mocné karty +15!",
			"target_mult": 1.35, "gold": 40, "map_uv": Vector2(0.49, 0.34), "is_ship": false,
		},
	],
	"rim": [
		{
			"stage_idx": 0, "city_id": "konstantinople", "city_name": "Constantinople", "city_name_cs": "Konstantinopol",
			"char_id": "belisarius_guard", "stage_name": "Flavius, Bosporus Prefect", "stage_name_cs": "Flavius, Prefekt Bosporu",
			"boss_mod": "", "boss_desc": "", "boss_desc_cs": "",
			"target_mult": 0.78, "gold": 22, "map_uv": Vector2(0.74, 0.47), "is_ship": false,
		},
		{
			"stage_idx": 1, "city_id": "carthago", "city_name": "Carthago", "city_name_cs": "Kartágo",
			"char_id": "crixus", "stage_name": "Crixus, Arena Champion", "stage_name_cs": "Crixus, Šampion arény",
			"boss_mod": "IRON_WALL", "boss_desc": "Rival opens with +15 Score skirmish lead.", "boss_desc_cs": "Soupeř začíná s lehkým náskokem +15 bodů.",
			"target_mult": 0.94, "gold": 28, "map_uv": Vector2(0.44, 0.80), "is_ship": false,
		},
		{
			"stage_idx": 2, "city_id": "londinium", "city_name": "Londinium", "city_name_cs": "Londinium",
			"char_id": "cassius", "stage_name": "Centurion Cassius, Thames Wall", "stage_name_cs": "Centurion Cassius, Strážce Temže",
			"boss_mod": "TESTUDO_PHALANX", "boss_desc": "Shield Wall: solo plays -20%; 3+ Combos or Knights strike +25!", "boss_desc_cs": "Želví formace: sólo tahy -20 %; 3+ komba či Rytíři udeří +25 b.!",
			"target_mult": 1.12, "gold": 34, "map_uv": Vector2(0.265, 0.13), "is_ship": false,
		},
		{
			"stage_idx": 3, "city_id": "roma", "city_name": "Roma", "city_name_cs": "Řím",
			"char_id": "julius_caesar", "stage_name": "Gaius Julius Caesar (BOSS)", "stage_name_cs": "Gaius Julius Caesar (BOSS)",
			"boss_mod": "CAESAR_TRIBUTE", "boss_desc": "Solo plays grant Rival +4 pts; Combos strike +25!", "boss_desc_cs": "Samostatná karta dá soupeři +4 b.; komba udeří +25 b.!",
			"target_mult": 1.35, "gold": 48, "map_uv": Vector2(0.47, 0.52), "is_ship": false,
		},
	],
	"vikings": [
		{
			"stage_idx": 0, "city_id": "bergen_fjord", "city_name": "Bergen Fjord", "city_name_cs": "Bergenský fjord",
			"char_id": "vikings_bjorn", "stage_name": "Bjorn the Ice-Oar", "stage_name_cs": "Bjorn Ledové veslo",
			"boss_mod": "FJORD_RAID_TIDE", "boss_desc": "2+ combo raids grant +22 pts & +5 Fl!", "boss_desc_cs": "Nájezdy z 2+ karet přidají +22 b. a +5 Fl!",
			"target_mult": 0.80, "gold": 26, "map_uv": Vector2(0.14, 0.58), "is_ship": true,
		},
		{
			"stage_idx": 1, "city_id": "kattegat", "city_name": "Kattegat Strait", "city_name_cs": "Úžina Kattegat",
			"char_id": "vikings_ulf_berserker", "stage_name": "Ulf Iron-Hide", "stage_name_cs": "Ulf Železná kůže",
			"boss_mod": "RUNESTONE_OATH", "boss_desc": "Odd rounds buff Leaves/7s; even rounds surge Aces!", "boss_desc_cs": "Lichá kola posílí Zelené/7; sudá Esa!",
			"target_mult": 0.96, "gold": 32, "map_uv": Vector2(0.38, 0.44), "is_ship": true,
		},
		{
			"stage_idx": 2, "city_id": "lindisfarne", "city_name": "Lindisfarne", "city_name_cs": "Lindisfarne",
			"char_id": "vikings_skald_erik", "stage_name": "Skald Erik the Boastful", "stage_name_cs": "Skald Erik Chlubný",
			"boss_mod": "TEMPEST_COMBO_CONTRACT", "boss_desc": "Multi-card volleys strike x1.35 gale multiplier!", "boss_desc_cs": "Vícekartové salvy mají násobitel x1,35!",
			"target_mult": 1.15, "gold": 38, "map_uv": Vector2(0.68, 0.52), "is_ship": false,
		},
		{
			"stage_idx": 3, "city_id": "nidaros", "city_name": "Nidaros Hall", "city_name_cs": "Síň Nidaros",
			"char_id": "vikings_astrid_jarl", "stage_name": "Jarl Astrid Storm-Cleaver (BOSS)", "stage_name_cs": "Jarl Astrid Bouřná (BOSS)",
			"boss_mod": "RUNESTONE_OATH", "boss_desc": "Guardian of the northern sea lanes & Sunstone!", "boss_desc_cs": "Strážkyně severních cest a Slunečního kamene!",
			"target_mult": 1.40, "gold": 54, "map_uv": Vector2(0.88, 0.34), "is_ship": false,
		},
	],
	"stredovek": [
		{
			"stage_idx": 0, "city_id": "paris", "city_name": "Paris", "city_name_cs": "Paříž",
			"char_id": "bohus", "stage_name": "Chevalier d'Orléans, Duelist", "stage_name_cs": "Rytíř z Orléansu, Šermíř",
			"boss_mod": "", "boss_desc": "", "boss_desc_cs": "",
			"target_mult": 0.78, "gold": 26, "map_uv": Vector2(0.27, 0.42), "is_ship": false,
		},
		{
			"stage_idx": 1, "city_id": "venice", "city_name": "Venice", "city_name_cs": "Benátky",
			"char_id": "venetian_doge", "stage_name": "Enrico, Masked Merchant of Venice", "stage_name_cs": "Enrico, Maskovaný kupec benátský",
			"boss_mod": "IRON_JOUST", "boss_desc": "Sevens, Combos & Power Cards get +20 Bonus (-1 solo).", "boss_desc_cs": "Sedmy, komba a Mocné karty mají +20 b. (ostatní sólo -1 b.).",
			"target_mult": 0.94, "gold": 32, "map_uv": Vector2(0.61, 0.78), "is_ship": false,
		},
		{
			"stage_idx": 2, "city_id": "vienna", "city_name": "Vienna", "city_name_cs": "Vídeň",
			"char_id": "jindrich", "stage_name": "Sir Henry of Lipá, Imperial Marshal", "stage_name_cs": "Pan Jindřich z Lipé, Maršálek",
			"boss_mod": "GUILD_CHARTER", "boss_desc": "Class cards or Combos +14 pts & +4g; repeating same suit solo costs -6!", "boss_desc_cs": "Třídní karty a komba +14 b. & +4g; opakování stejné barvy sólo -6 b.!",
			"target_mult": 1.12, "gold": 40, "map_uv": Vector2(0.84, 0.53), "is_ship": false,
		},
		{
			"stage_idx": 3, "city_id": "prague", "city_name": "Prague", "city_name_cs": "Praha",
			"char_id": "charles_iv", "stage_name": "King Charles IV (BOSS)", "stage_name_cs": "Král Karel IV. (BOSS)",
			"boss_mod": "CROWN_DECREE", "boss_desc": "Rival Court cards gain +4 pts unless blocked by Shields!", "boss_desc_cs": "Soupeřovy figury berou +4 b., pokud nemáš Štít!",
			"target_mult": 1.35, "gold": 56, "map_uv": Vector2(0.73, 0.31), "is_ship": false,
		},
	],
	"objavy": [
		{
			"stage_idx": 0, "city_id": "queen_annes_revenge", "city_name": "Queen Anne's Revenge", "city_name_cs": "Pomsta královny Anny",
			"char_id": "calico_jack", "stage_name": "Calico Jack, Quartermaster", "stage_name_cs": "Calico Jack, Kormidelník",
			"boss_mod": "", "boss_desc": "", "boss_desc_cs": "",
			"target_mult": 0.78, "gold": 30, "map_uv": Vector2(0.22, 0.56), "is_ship": true,
		},
		{
			"stage_idx": 1, "city_id": "whydah_gally", "city_name": "Whydah Gally", "city_name_cs": "Whydah Gally",
			"char_id": "bartholomew", "stage_name": "Captain Black Sam, Gale Navigator", "stage_name_cs": "Kapitán Black Sam, Navigátor bouří",
			"boss_mod": "SHIFTING_WINDS", "boss_desc": "Winds rotate the Active Suit every 3 turns!", "boss_desc_cs": "Mořský vítr každé 3 tahy změní barvu na stole!",
			"target_mult": 0.94, "gold": 38, "map_uv": Vector2(0.46, 0.34), "is_ship": true,
		},
		{
			"stage_idx": 2, "city_id": "hms_pearl", "city_name": "HMS Pearl", "city_name_cs": "HMS Pearl",
			"char_id": "royal_admiral", "stage_name": "Commodore Norrington, Royal Navy", "stage_name_cs": "Komodor Norrington, Královské loďstvo",
			"boss_mod": "BROADSIDE_SALVO", "boss_desc": "Sevens & Power Cards fire +16/-8 broadside; lone 8/9 cards take -4!", "boss_desc_cs": "Sedmy a Mocné karty pálí salvu +16/-8 b.; sólo 8/9 utrpí -4 b.!",
			"target_mult": 1.12, "gold": 46, "map_uv": Vector2(0.58, 0.66), "is_ship": true,
		},
		{
			"stage_idx": 3, "city_id": "port_royal", "city_name": "Port Royal", "city_name_cs": "Port Royal",
			"char_id": "anne_bonny", "stage_name": "Pirate Queen Anne Bonny (BOSS)", "stage_name_cs": "Anne Bonny, Královna bouří (BOSS)",
			"boss_mod": "PLUNDER", "boss_desc": "Rival Aces or 7s raid 4 pts unless blocked by Shields!", "boss_desc_cs": "Soupeřova Esa a 7 berou 4 b., pokud nemáš Štít!",
			"target_mult": 1.35, "gold": 64, "map_uv": Vector2(0.80, 0.42), "is_ship": false,
		},
	],
	"prohibicia": [
		{
			"stage_idx": 0, "city_id": "brooklyn", "city_name": "Brooklyn", "city_name_cs": "Brooklyn",
			"char_id": "frank_nitti", "stage_name": "Frank Nitti, Five Points Enforcer", "stage_name_cs": "Frank Nitti, Vymahač z Five Points",
			"boss_mod": "", "boss_desc": "", "boss_desc_cs": "",
			"target_mult": 0.78, "gold": 34, "map_uv": Vector2(0.84, 0.34), "is_ship": false,
		},
		{
			"stage_idx": 1, "city_id": "chicago", "city_name": "Chicago", "city_name_cs": "Chicago",
			"char_id": "jake_guzik", "stage_name": "Jake Guzik, Outfit Accountant", "stage_name_cs": "Jake Guzik, Účetní syndikátu",
			"boss_mod": "SYNDICATE_CUT", "boss_desc": "Solo plays pay 5% fee; 2×+ Combos earn +30 bonus!", "boss_desc_cs": "Sólo tah platí 5% výpalné; kombo 2+ získá +30 b.!",
			"target_mult": 0.94, "gold": 42, "map_uv": Vector2(0.62, 0.33), "is_ship": false,
		},
		{
			"stage_idx": 2, "city_id": "alcatraz", "city_name": "Alcatraz", "city_name_cs": "Alcatraz",
			"char_id": "warden_rock", "stage_name": "Warden Johnston, The Rock", "stage_name_cs": "Dozorce Johnston, Skála",
			"boss_mod": "CELLBLOCK_LOCKDOWN", "boss_desc": "Solo non-Power plays lose -5 pts; 3+ Combos or Wilds break out ×1.35!", "boss_desc_cs": "Sólo běžné karty ztrácí -5 b.; 3+ komba či Divoké prorazí ×1.35!",
			"target_mult": 1.12, "gold": 52, "map_uv": Vector2(0.13, 0.46), "is_ship": false,
		},
		{
			"stage_idx": 3, "city_id": "palm_island", "city_name": "Palm Island", "city_name_cs": "Palm Island",
			"char_id": "al_capone", "stage_name": "Alfonso Capone (FINAL BOSS)", "stage_name_cs": "Al Capone (HLAVNÍ BOSS)",
			"boss_mod": "DON_RACKETEER", "boss_desc": "Starts at +20 pts & +3 Seven Threat!", "boss_desc_cs": "Začíná s +20 body a silným útokem Sedmami!",
			"target_mult": 1.35, "gold": 75, "map_uv": Vector2(0.79, 0.80), "is_ship": false,
		},
	],
	"inca": [
		{"stage_idx": 0, "city_id": "sacred_valley", "city_name": "Sacred Valley", "city_name_cs": "Posvátné údolí", "char_id": "inca_yupanqui", "stage_name": "Terrace Warden", "stage_name_cs": "Strážce teras", "boss_mod": "SOLAR_TERRACES", "boss_desc": "Suit chains escalate combo multipliers.", "boss_desc_cs": "Stejné barvy zvyšují násobitel komb.", "target_mult": 0.82, "gold": 32, "map_uv": Vector2(0.14, 0.56), "is_ship": false},
		{"stage_idx": 1, "city_id": "quipu_archive", "city_name": "Quipu Archive", "city_name_cs": "Archiv quipu", "char_id": "inca_yupanqui", "stage_name": "Quipu Keeper", "stage_name_cs": "Strážce uzlů", "boss_mod": "RANK_INVERSION_TIDE", "boss_desc": "Low ranks outscore high cards.", "boss_desc_cs": "Nízké karty přebíjejí vysoké.", "target_mult": 0.98, "gold": 40, "map_uv": Vector2(0.38, 0.44), "is_ship": false},
		{"stage_idx": 2, "city_id": "cusco_court", "city_name": "Cusco Courtyard", "city_name_cs": "Nádvoří Cuzca", "char_id": "inca_yupanqui", "stage_name": "High Condor Priest", "stage_name_cs": "Kněz kondora", "boss_mod": "SOLAR_TERRACES", "boss_desc": "High-altitude solar surge on combos.", "boss_desc_cs": "Sluneční výboj na kombách.", "target_mult": 1.18, "gold": 48, "map_uv": Vector2(0.66, 0.52), "is_ship": false},
		{"stage_idx": 3, "city_id": "machu_picchu", "city_name": "Machu Picchu", "city_name_cs": "Machu Picchu", "char_id": "inca_yupanqui", "stage_name": "Sapa Capac Yupanqui (BOSS)", "stage_name_cs": "Sapa Capac Yupanqui (BOSS)", "boss_mod": "SOLAR_TERRACES", "boss_desc": "Guardian of the Andean Sun Temple.", "boss_desc_cs": "Strážce Slunečního chrámu v Andách.", "target_mult": 1.42, "gold": 62, "map_uv": Vector2(0.90, 0.34), "is_ship": false},
	],
	"samurai": [
		{"stage_idx": 0, "city_id": "biwa_ferry", "city_name": "Lake Biwa Ferry", "city_name_cs": "Přívoz na Biwě", "char_id": "samurai_kageyama", "stage_name": "Shrine Guard", "stage_name_cs": "Strážce svatyně", "boss_mod": "IAIDO_COUNTER", "boss_desc": "Crisp matching-suit plays deal precision bonus.", "boss_desc_cs": "Čistá shoda barvy dává přesný bonus.", "target_mult": 0.84, "gold": 34, "map_uv": Vector2(0.14, 0.56), "is_ship": false},
		{"stage_idx": 1, "city_id": "vermilion_gate", "city_name": "Vermilion Gate", "city_name_cs": "Rumělková brána", "char_id": "samurai_kageyama", "stage_name": "Tea Master", "stage_name_cs": "Mistr čaje", "boss_mod": "SHED_FIRST", "boss_desc": "Empty your hand cleanly with calm timing.", "boss_desc_cs": "Vyprázdni ruku s klidným načasováním.", "target_mult": 1.00, "gold": 42, "map_uv": Vector2(0.38, 0.44), "is_ship": false},
		{"stage_idx": 2, "city_id": "moon_bridge", "city_name": "Moonlight Bridge", "city_name_cs": "Měsíční most", "char_id": "samurai_kageyama", "stage_name": "Ronin Blade", "stage_name_cs": "Róninův meč", "boss_mod": "TEMPEST_COMBO_CONTRACT", "boss_desc": "Precise 2+ strikes shatter rival tempo.", "boss_desc_cs": "Přesné kombo 2+ zlomí tempo soupeře.", "target_mult": 1.22, "gold": 52, "map_uv": Vector2(0.68, 0.50), "is_ship": false},
		{"stage_idx": 3, "city_id": "kyoto_sanctum", "city_name": "Kyoto Sanctum", "city_name_cs": "Kjótská svatyně", "char_id": "samurai_kageyama", "stage_name": "Daimyo Kageyama (BOSS)", "stage_name_cs": "Daimjó Kagejama (BOSS)", "boss_mod": "IAIDO_COUNTER", "boss_desc": "Master of the mountain dojo.", "boss_desc_cs": "Mistr horského dódžó.", "target_mult": 1.46, "gold": 68, "map_uv": Vector2(0.90, 0.34), "is_ship": false},
	],
	"pacific": [
		{"stage_idx": 0, "city_id": "outer_atoll", "city_name": "Outer Atoll", "city_name_cs": "Vnější atol", "char_id": "pacific_tama", "stage_name": "Reef Fisher", "stage_name_cs": "Rybář z útesu", "boss_mod": "STARLIGHT_CURRENT", "boss_desc": "Low hands surge under starlight.", "boss_desc_cs": "Malá ruka sílí pod hvězdami.", "target_mult": 0.84, "gold": 36, "map_uv": Vector2(0.14, 0.56), "is_ship": true},
		{"stage_idx": 1, "city_id": "canoe_pier", "city_name": "Carved Canoe Pier", "city_name_cs": "Molo kánoí", "char_id": "pacific_tama", "stage_name": "Canoe Carver", "stage_name_cs": "Řezbář kánoí", "boss_mod": "SHIFTING_WINDS", "boss_desc": "Trade winds rotate active suit.", "boss_desc_cs": "Pasáty otáčejí vládnoucí barvu.", "target_mult": 1.00, "gold": 44, "map_uv": Vector2(0.38, 0.44), "is_ship": true},
		{"stage_idx": 2, "city_id": "southern_strait", "city_name": "Southern Strait", "city_name_cs": "Jižní průliv", "char_id": "pacific_tama", "stage_name": "Star Apprentice", "stage_name_cs": "Učedník hvězd", "boss_mod": "STARLIGHT_CURRENT", "boss_desc": "Chart currents to empty hand first.", "boss_desc_cs": "Sleduj proudy a vyprázdni ruku.", "target_mult": 1.22, "gold": 54, "map_uv": Vector2(0.68, 0.50), "is_ship": true},
		{"stage_idx": 3, "city_id": "aotearoa_sanctuary", "city_name": "Aotearoa Sanctuary", "city_name_cs": "Svatyně Aotearoa", "char_id": "pacific_tama", "stage_name": "Navigator Tama-te-Rangi (BOSS)", "stage_name_cs": "Navigátor Tama-te-Rangi (BOSS)", "boss_mod": "STARLIGHT_CURRENT", "boss_desc": "Master wayfinder of the southern seas.", "boss_desc_cs": "Mistr hvězdné navigace jižních moří.", "target_mult": 1.46, "gold": 72, "map_uv": Vector2(0.90, 0.34), "is_ship": true},
	],
	"england_industrial": [
		{"stage_idx": 0, "city_id": "thames_dock", "city_name": "Thames Dock", "city_name_cs": "Dok na Temži", "char_id": "england_engineer", "stage_name": "Boiler Foreman", "stage_name_cs": "Předák kotelny", "boss_mod": "STEAM_PRESSURE", "boss_desc": "Combos vent boiler pressure for burst score.", "boss_desc_cs": "Komba uvolňují tlak páry pro bonus.", "target_mult": 0.86, "gold": 38, "map_uv": Vector2(0.14, 0.56), "is_ship": false},
		{"stage_idx": 1, "city_id": "rail_viaduct", "city_name": "Rail Viaduct", "city_name_cs": "Železniční viadukt", "char_id": "england_engineer", "stage_name": "Telegraph Clerk", "stage_name_cs": "Telegrafista", "boss_mod": "FLORIN_BUYOUT", "boss_desc": "Spend Florins to crack rival timing.", "boss_desc_cs": "Zlaťáky rozbíjejí rytmus soupeře.", "target_mult": 1.04, "gold": 46, "map_uv": Vector2(0.38, 0.44), "is_ship": false},
		{"stage_idx": 2, "city_id": "gearhouse", "city_name": "Clocktower Gearhouse", "city_name_cs": "Strojovna věže", "char_id": "england_engineer", "stage_name": "Railway Baron", "stage_name_cs": "Železniční baron", "boss_mod": "STEAM_PRESSURE", "boss_desc": "Heavy brass stakes reward crisp combos.", "boss_desc_cs": "Vysoké sázky odměňují přesná komba.", "target_mult": 1.24, "gold": 56, "map_uv": Vector2(0.68, 0.50), "is_ship": false},
		{"stage_idx": 3, "city_id": "chronometer_hall", "city_name": "Grand Chronometer Hall", "city_name_cs": "Síň chronometru", "char_id": "england_engineer", "stage_name": "Chief Chronometer Engineer (BOSS)", "stage_name_cs": "Hlavní inženýr chronometrů (BOSS)", "boss_mod": "STEAM_PRESSURE", "boss_desc": "Architect of steam-driven precision.", "boss_desc_cs": "Architekt parní přesnosti.", "target_mult": 1.48, "gold": 76, "map_uv": Vector2(0.90, 0.34), "is_ship": false},
	],
	"japan_1945": [
		{"stage_idx": 0, "city_id": "inland_ferry", "city_name": "Inland Sea Ferry", "city_name_cs": "Přívoz Vnitřního moře", "char_id": "japan_1945_keeper", "stage_name": "Harbor Pilot", "stage_name_cs": "Přístavní lodivod", "boss_mod": "STILL_WATER", "boss_desc": "Calm deliberate plays guard HP.", "boss_desc_cs": "Rozvážné tahy chrání HP.", "target_mult": 0.88, "gold": 40, "map_uv": Vector2(0.14, 0.56), "is_ship": true},
		{"stage_idx": 1, "city_id": "lantern_shrine", "city_name": "Lantern Shrine", "city_name_cs": "Svatyně luceren", "char_id": "japan_1945_keeper", "stage_name": "Lantern Scribe", "stage_name_cs": "Písař luceren", "boss_mod": "STILL_WATER", "boss_desc": "Honor suit vows for discipline points.", "boss_desc_cs": "Dodržuj přísahu barvy pro bonusy.", "target_mult": 1.06, "gold": 48, "map_uv": Vector2(0.38, 0.44), "is_ship": false},
		{"stage_idx": 2, "city_id": "old_archive", "city_name": "Old Archive", "city_name_cs": "Starý archiv", "char_id": "japan_1945_keeper", "stage_name": "Archive Elder", "stage_name_cs": "Stařešina archivu", "boss_mod": "RANK_INVERSION_TIDE", "boss_desc": "Quiet low ranks hold hidden weight.", "boss_desc_cs": "Tiché nízké karty nesou skrytou váhu.", "target_mult": 1.26, "gold": 58, "map_uv": Vector2(0.68, 0.50), "is_ship": false},
		{"stage_idx": 3, "city_id": "eastern_line_shrine", "city_name": "Cliffside Tea Room", "city_name_cs": "Útesová čajovna", "char_id": "japan_1945_keeper", "stage_name": "Shrine Keeper of the Eastern Line (BOSS)", "stage_name_cs": "Strážce východní svatyně (BOSS)", "boss_mod": "STILL_WATER", "boss_desc": "Keeper of calm records along the Seto Sea.", "boss_desc_cs": "Strážce tichých záznamů nad mořem Seto.", "target_mult": 1.52, "gold": 82, "map_uv": Vector2(0.90, 0.34), "is_ship": false},
	],
	"usa_2027": [
		{"stage_idx": 0, "city_id": "terraced_stairway", "city_name": "Terraced Stairway", "city_name_cs": "Terasové schodiště", "char_id": "usa_2027_horologist", "stage_name": "Lens Grinder", "stage_name_cs": "Brusič čoček", "boss_mod": "TEMPORAL_ECHO", "boss_desc": "Echoing rules alternate every 2 rounds.", "boss_desc_cs": "Pravidla ozvěny se střídají každá 2 kola.", "target_mult": 0.90, "gold": 44, "map_uv": Vector2(0.14, 0.56), "is_ship": false},
		{"stage_idx": 1, "city_id": "lens_workshop", "city_name": "Lens Workshop", "city_name_cs": "Dílna čoček", "char_id": "usa_2027_horologist", "stage_name": "Gear Keeper", "stage_name_cs": "Strážce ozubení", "boss_mod": "TEMPORAL_ECHO", "boss_desc": "Align high ranks and multi-card combos.", "boss_desc_cs": "Slaď vysoké karty a vícenásobná komba.", "target_mult": 1.08, "gold": 54, "map_uv": Vector2(0.38, 0.44), "is_ship": false},
		{"stage_idx": 2, "city_id": "pendulum_hall", "city_name": "Pendulum Hall", "city_name_cs": "Síň kyvadla", "char_id": "usa_2027_horologist", "stage_name": "Chronometer Steward", "stage_name_cs": "Správce chronometru", "boss_mod": "STEAM_PRESSURE", "boss_desc": "Final mechanical resonance before the console.", "boss_desc_cs": "Poslední mechanická rezonance před konzolí.", "target_mult": 1.28, "gold": 64, "map_uv": Vector2(0.68, 0.50), "is_ship": false},
		{"stage_idx": 3, "city_id": "chronometer_console", "city_name": "Observatory-Temple Console", "city_name_cs": "Konzole Observatoře-chrámu", "char_id": "usa_2027_horologist", "stage_name": "The Horologist (CHAPTER 1 FINALE)", "stage_name_cs": "Hodinář času (FINÁLE KAPITOLY 1)", "boss_mod": "TEMPORAL_ECHO", "boss_desc": "Master rival beside the upright chronometer console.", "boss_desc_cs": "Poslední soupeř u svislé konzole chronometru.", "target_mult": 1.56, "gold": 120, "map_uv": Vector2(0.90, 0.34), "is_ship": false},
	],
}

const SWORD_SKINS := [
	{
		"id": "SWORD_IRON", "name": "Tavern Falchion", "name_cs": "Krčmový tesák", "cost": 0,
		"blade_col": Color(0.68, 0.72, 0.78), "guard_col": Color(0.62, 0.46, 0.18),
		"grip_col": Color(0.32, 0.19, 0.11), "glow_col": Color(0.0, 0.0, 0.0),
		"trail_col": Color(0.85, 0.90, 0.98), "metallic": 0.72,
		"desc": "Starter steel blade resting beside your mat.",
		"desc_cs": "Základní duelantský meč ležící vedle tvých karet."
	},
	{
		"id": "SWORD_GILDED", "name": "Royal Claymore", "name_cs": "Královský meč", "cost": 30,
		"blade_col": Color(0.90, 0.90, 0.96), "guard_col": Color(0.96, 0.78, 0.24),
		"grip_col": Color(0.45, 0.10, 0.12), "glow_col": Color(0.28, 0.20, 0.04),
		"trail_col": Color(1.0, 0.86, 0.34), "metallic": 0.86,
		"desc": "Damascus blade with gilded royal crossguard.",
		"desc_cs": "Damašková čepel se zlacenou královskou záštitou."
	},
	{
		"id": "SWORD_CRIMSON", "name": "Vampire Saber", "name_cs": "Krvavá šavle", "cost": 40,
		"blade_col": Color(0.30, 0.24, 0.26), "guard_col": Color(0.76, 0.52, 0.18),
		"grip_col": Color(0.18, 0.05, 0.06), "glow_col": Color(0.88, 0.10, 0.16),
		"trail_col": Color(1.0, 0.18, 0.24), "metallic": 0.78,
		"desc": "Smoked iron saber glowing with crimson fire.",
		"desc_cs": "Temná šavle žhnoucí rudým upířím ohněm."
	},
	{
		"id": "SWORD_RUNE", "name": "Tempest Runeblade", "name_cs": "Runová čepel bouře", "cost": 48,
		"blade_col": Color(0.56, 0.78, 0.96), "guard_col": Color(0.52, 0.64, 0.78),
		"grip_col": Color(0.12, 0.18, 0.28), "glow_col": Color(0.26, 0.84, 1.0),
		"trail_col": Color(0.36, 0.92, 1.0), "metallic": 0.84,
		"desc": "Sky-forged steel crackling with storm runes.",
		"desc_cs": "Modrá ocel jiskřící prastarými bouřkovými runami."
	},
	{
		"id": "SWORD_DRAGON", "name": "Dragonfire Greatsword", "name_cs": "Meč dračího ohně", "cost": 62,
		"blade_col": Color(0.22, 0.15, 0.13), "guard_col": Color(0.88, 0.62, 0.20),
		"grip_col": Color(0.24, 0.08, 0.05), "glow_col": Color(1.0, 0.42, 0.08),
		"trail_col": Color(1.0, 0.48, 0.12), "metallic": 0.82,
		"desc": "Volcanic black steel burning with ember veins.",
		"desc_cs": "Černá sopečná čepel planoucí žhavými jiskrami."
	},
]

# ============================================================================
# 10 BUYABLE & ACQUIRABLE HAND-DRAWN 3D TABLETOP RELICS (Usable on Table in Duel!)
# ============================================================================
const TABLE_RELICS := [
	{
		"id": "TRELIC_SOUL_BELL",
		"name": "Graveyard Toll Bell",
		"name_cs": "Hřbitovní zvonec",
		"short": "RIVAL +2 & BREAK",
		"short_cs": "SOUPEŘ +2 & PRŮRAZ",
		"cost": 22,
		"charges": 1,
		"col": Color(0.24, 0.90, 1.0),
		"glb": "res://assets/models/relics/TRELIC_SOUL_BELL.glb",
		"desc": "TABLE RELIC (1×/duel): Cracked bronze bell — shatters Rival Shields & drains -18 Rival pts!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Prasklý bronzový zvonec — rozbije soupeřovy štíty a sebere mu -18 bodů!"
	},
	{
		"id": "TRELIC_BLOOD_SEAL",
		"name": "Crimson Blood Goblet",
		"name_cs": "Krvavý kalich",
		"short": "SIPHON -18 & ×2",
		"short_cs": "VYSAJE -18 & ×2",
		"cost": 26,
		"charges": 1,
		"col": Color(0.96, 0.14, 0.24),
		"glb": "res://assets/models/relics/TRELIC_BLOOD_SEAL.glb",
		"desc": "TABLE RELIC (1×/duel): Ornate ruby goblet — stamps next play ×2.0 Score & drains -10 Rival pts!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Zdobený rudý kalich — příští tah má ×2.0 body a vysaje -10 bodů!"
	},
	{
		"id": "TRELIC_STAR_BOW",
		"name": "Arcane Slate Rune",
		"name_cs": "Ohnivá runa",
		"short": "RUNE REVEAL +1♥",
		"short_cs": "ODHALENÍ +1♥ DMG",
		"cost": 24,
		"charges": 1,
		"col": Color(1.0, 0.44, 0.14),
		"glb": "res://assets/models/relics/TRELIC_STAR_BOW.glb",
		"desc": "TABLE RELIC (1×/duel): Carved fiery slate stone — reveals Rival hand for 2t & deals 1 ♥ HP strike!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Položený břidlicový kámen s ohnivou runou — odhalí soupeřovy karty a ubere 1 ♥ HP!"
	},
	{
		"id": "TRELIC_ASH_GLASS",
		"name": "Fate Hourglass",
		"name_cs": "Přesýpací hodiny",
		"short": "MAGE 2/2 +2 DRAW",
		"short_cs": "MÁG 2/2 +2 VÝMĚNY",
		"cost": 24,
		"charges": 1,
		"col": Color(0.74, 0.44, 1.0),
		"glb": "res://assets/models/relics/TRELIC_ASH_GLASS.glb",
		"desc": "TABLE RELIC (1×/duel): Brass hourglass of fate — +2 free Redraws & charges all Mages to 2/2!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Mosazné přesýpací hodiny — +2 výměny zdarma a nabije všechny Mágy na 2/2!"
	},
	{
		"id": "TRELIC_WAR_HORN",
		"name": "Tavern Ale Tankard",
		"name_cs": "Krčmový korbel piva",
		"short": "+2♥ ALE & SHIELD",
		"short_cs": "+2♥ PIVO & ŠTÍTY",
		"cost": 22,
		"charges": 1,
		"col": Color(0.96, 0.72, 0.24),
		"glb": "res://assets/models/relics/TRELIC_WAR_HORN.glb",
		"desc": "TABLE RELIC (1×/duel): Foaming oak ale mug — grants +2 Iron Shields & fortifies a Knight card!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Zpěněný dubový korbel piva — přidá +2 Štíty a posílí kartu na Rytíře!"
	},
	{
		"id": "TRELIC_HOLLOW_MASK",
		"name": "Loaded Bone Dice",
		"name_cs": "Cinknuté kostky",
		"short": "HIGH MULT ×2.0",
		"short_cs": "KOSTKY WILD ×2.0",
		"cost": 30,
		"charges": 1,
		"col": Color(1.0, 0.22, 0.30),
		"glb": "res://assets/models/relics/TRELIC_HOLLOW_MASK.glb",
		"desc": "TABLE RELIC (1×/duel): Carved ivory dice (-1 ♥ HP) — next play becomes WILD on any suit at ×2.0 Mult!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Vyřezávané kostky (-1 ♥ HP) — příští tah je DIVOKÝ na vše s ×2.0 násobičem!"
	},
	{
		"id": "TRELIC_CENSER",
		"name": "Alchemist's Ember Censer",
		"name_cs": "Alchymistická kadidelnice",
		"short": "MAGE 2/2 + IGNIS",
		"short_cs": "MÁG 2/2 + BAŇKA",
		"cost": 25,
		"charges": 1,
		"col": Color(0.28, 0.96, 0.68),
		"glb": "res://assets/models/relics/TRELIC_CENSER.glb",
		"desc": "TABLE RELIC (1×/duel): Hanging brass censer — turns 1 card into full-charge Mage (2/2) & +1 Hellfire Phial!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Mosazná kadidelnice — nabije kartu na Mága (2/2) a doplní +1 Ohnivou baňku!"
	},
	{
		"id": "TRELIC_GOLD_SCALES",
		"name": "Guild Coin Purse",
		"name_cs": "Měšec kupce",
		"short": "+14g & +1 CARD",
		"short_cs": "+14g & +1 KARTA",
		"cost": 32,
		"gold_yield": 14,
		"charges": 1,
		"col": Color(1.0, 0.84, 0.22),
		"glb": "res://assets/models/relics/TRELIC_GOLD_SCALES.glb",
		"desc": "TABLE RELIC (1×/duel): Heavy merchant pouch — mints +14 Florins & draws +1 card immediately!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Naditý měšec zlaťáků — vyrazí +14 Zlatých a ihned lízne +1 kartu!"
	},
	{
		"id": "TRELIC_IRON_CHAIN",
		"name": "Executioner's Whetstone",
		"name_cs": "Brousek na čepel",
		"short": "SHARP +2 DRAW",
		"short_cs": "OSTŘÍ +14 & +2",
		"cost": 28,
		"charges": 1,
		"col": Color(0.46, 0.84, 1.0),
		"glb": "res://assets/models/relics/TRELIC_IRON_CHAIN.glb",
		"desc": "TABLE RELIC (1×/duel): Iron whetstone — sharpens your strike (+14 pts) & forces Rival +2 Draw!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Katovský brousek — nabrousí úder (+14 b.) a donutí soupeře líznout +2!"
	},
	{
		"id": "TRELIC_PHOENIX_BOX",
		"name": "Phoenix Ember Reliquary",
		"name_cs": "Fénixův relikviář",
		"short": "+2♥ HEAL & PURGE",
		"short_cs": "+2♥ LÉČENÍ + ČISTKA",
		"cost": 28,
		"charges": 1,
		"col": Color(1.0, 0.52, 0.16),
		"glb": "res://assets/models/relics/TRELIC_PHOENIX_BOX.glb",
		"desc": "TABLE RELIC (1×/duel): Blazing phoenix chest — restores +2 ♥ HP, clears curses & adds +16 pts!",
		"desc_cs": "RELIKVIE NA STŮL (1×/duel): Ohnivý relikviář Fénixe — vyléčí +2 ♥ HP, zruší kletby a přidá +16 bodů!"
	},
]

static func get_table_relic(tid: String) -> Dictionary:
	for tr in TABLE_RELICS:
		if str(tr.get("id", "")) == tid:
			return tr
	return {}

static func get_table_relic_loc(tid: String, lang: String = "en") -> Dictionary:
	var tr: Dictionary = get_table_relic(tid).duplicate(true)
	if tr.is_empty():
		return tr
	tr["name"] = LialoI18n.tr_field(tr, "name", "name_cs", lang)
	tr["short"] = LialoI18n.tr_field(tr, "short", "short_cs", lang)
	tr["desc"] = LialoI18n.tr_field(tr, "desc", "desc_cs", lang)
	return tr

static func grant_table_relic(prof: Dictionary, tid: String) -> bool:
	if get_table_relic(tid).is_empty():
		return false
	var owned: Array = prof.get("table_relics", [])
	if not (tid in owned):
		owned.append(tid)
		prof["table_relics"] = owned
		return true
	return false

# ============================================================================
# 10 MYSTERIOUS MEDIEVAL FANTASY CROSSROADS UPGRADES & ITEMS (Every 3 Rounds)
# ============================================================================
const MEDIEVAL_MYSTIC_ITEMS := [
	{
		"id": "MYS_LANTERN_ASH",
		"name": "Cinder of Saint Vitus",
		"name_cs": "Popel svatého Víta",
		"category": "KNIGHT RELIC",
		"emblem": "urn",
		"cost": 10,
		"col": Color(0.95, 0.58, 0.24),
		"desc": "Sits on your table: +1 Redraw right now, and turns your leftmost card into a Mistblade Knight (+0.75× Mult & fog trap).",
		"desc_cs": "Položí se na stůl: Ihned +1 výměna karet a promění tvou první kartu v Rytíře mlhy (+0.75× násobitel)."
	},
	{
		"id": "MYS_BLOOD_CHALICE",
		"name": "Gilded Plague Chalice",
		"name_cs": "Zlacený morový kalich",
		"category": "TABLE ARTIFACT",
		"emblem": "chalice",
		"cost": 12,
		"col": Color(0.92, 0.24, 0.28),
		"desc": "Placed on the table: Permanently adds +0.4× Flat Mult to every hand you play this duel and gives +12 points right away.",
		"desc_cs": "Stojí na stole: Trvale přidává +0.4× násobitel ke každému tahu v tomto duelu a ihned přidá +12 bodů."
	},
	{
		"id": "MYS_IRON_GAUNTLET",
		"name": "Templar Iron Gauntlet",
		"name_cs": "Templářská železná rukavice",
		"category": "ARMOR ARTIFACT",
		"emblem": "gauntlet",
		"cost": 10,
		"col": Color(0.68, 0.78, 0.90),
		"desc": "Heavy steel on the felt: Grants +2 Iron Shields (blocks curses) and smashes -15 points off the Rival's score.",
		"desc_cs": "Těžká ocel na stole: Přidá +2 Železné štíty proti kletbám a okamžitě sebere soupeři 15 bodů."
	},
	{
		"id": "MYS_ALCHEMIST_PHIAL",
		"name": "Quicksilver Fire Flask",
		"name_cs": "Baňka rtuťového ohně",
		"category": "ALCHEMY ITEM",
		"emblem": "phial",
		"cost": 11,
		"col": Color(0.96, 0.46, 0.20),
		"desc": "Refills +2 Hellfire Phials on your table and boosts your next play with +1.2× Storm Surge multiplier.",
		"desc_cs": "Doplní +2 Ohnivé lahvičky na tvůj stůl a nabije příští tah +1.2× bouřkovým násobitelem."
	},
	{
		"id": "MYS_RAVENS_EYE",
		"name": "Seer's Raven Monocle",
		"name_cs": "Havraní monokl věštce",
		"category": "TABLE CURIO",
		"emblem": "eye",
		"cost": 9,
		"col": Color(0.42, 0.88, 0.96),
		"desc": "Watches from the table: Flips all of the Rival's cards face-up for 3 turns and draws +1 card into your hand.",
		"desc_cs": "Sleduje hru ze stolu: Na 3 tahy otočí všechny soupeřovy karty lícem nahoru a lízne ti +1 kartu."
	},
	{
		"id": "MYS_HERMIT_SCROLL",
		"name": "Blind Monk's Scroll",
		"name_cs": "Svitek slepého mnicha",
		"category": "DECK SCROLL",
		"emblem": "scroll",
		"cost": 14,
		"col": Color(0.96, 0.84, 0.40),
		"desc": "Permanent ink blessing: Every 7 and 8 in your hand gains +15 base points, and 1 Mage card charges to full (2/2)!",
		"desc_cs": "Požehnání pergamenu: Každá 7 a 8 v ruce získá +15 bodů a 1 karta Mága se okamžitě plně nabije (2/2)!"
	},
	{
		"id": "MYS_WITCH_MIRROR",
		"name": "Belladonna Witch-Mirror",
		"name_cs": "Čarodějné zrcátko",
		"category": "TABLE MIRROR",
		"emblem": "mirror",
		"cost": 15,
		"col": Color(0.64, 0.44, 1.0),
		"desc": "Rests on the table (click it anytime!): Multiplies your next play by ×1.5 X-Mult and conjures a Wild Mirror Card.",
		"desc_cs": "Leží na stole (můžeš na něj kliknout!): Vynásobí tvůj příští tah ×1.5 a vyčaruje divokou kartu!"
	},
	{
		"id": "MYS_CROWBAR_KEY",
		"name": "Vyšehrad Skeleton Key",
		"name_cs": "Vyšehradský paklíč",
		"category": "TABLE RELIC",
		"emblem": "key",
		"cost": 10,
		"col": Color(0.86, 0.70, 0.36),
		"desc": "Unlocks tight spots: Cancels any active Seven/Ace penalty against you, draws +2 cards, and adds +15 points.",
		"desc_cs": "Odemkne každou past: Zruší proti tobě aktivní Sedmu či Eso, lízne +2 karty a přidá +15 bodů."
	},
	{
		"id": "MYS_RUNE_WHETSTONE",
		"name": "Executioner's Whetstone",
		"name_cs": "Katovský brousek",
		"category": "BLADE ARTIFACT",
		"emblem": "whetstone",
		"cost": 13,
		"col": Color(1.0, 0.38, 0.28),
		"desc": "Sharpens your table sword: Every Court card (J, Q, K, A) gets ×1.35 X-Mult, plus +35g on Sword victory.",
		"desc_cs": "Nabrousí tvůj meč na stole: Každá figurová karta (D, H, K, Eso) získá ×1.35 násobitel a +35g při výhře."
	},
	{
		"id": "MYS_BELL_TOLL",
		"name": "Plague-Bell Clapper",
		"name_cs": "Srdce morového zvonu",
		"category": "DREAD ARTIFACT",
		"emblem": "bell",
		"cost": 16,
		"col": Color(0.98, 0.74, 0.24),
		"desc": "Rings across the tavern: Freezes the Rival for 1 full turn, strikes for +45 points, and adds +1 Fire Flask.",
		"desc_cs": "Rozezní celou krčmu: Zmrazí soupeře na 1 celé kolo, udeří za +45 bodů a přidá +1 Ohnivou lahvičku."
	},
]

static func get_medieval_mystic_item(item_id: String) -> Dictionary:
	for it in MEDIEVAL_MYSTIC_ITEMS:
		if str(it.get("id", "")) == item_id:
			return it
	return {}

static func tr_loc(lang: String, en_text: String, cs_text: String) -> String:
	return LialoI18n.tr_text(en_text, cs_text, lang)

static func get_shop_item_art(emblem: String) -> String:
	var p := "res://assets/shop/%s.png" % emblem
	return p if ResourceLoader.exists(p) else ""

static func roll_medieval_peddler_offers(count: int = 3, owned_table_relics: Array = []) -> Array[Dictionary]:
	var pool := MEDIEVAL_MYSTIC_ITEMS.duplicate()
	pool.shuffle()
	var res: Array[Dictionary] = []
	for i in range(mini(count, pool.size())):
		# Slot 1: offer an unowned 3D Active Tabletop Relic from the 10 TABLE_RELICS so players can buy & place them mid-duel!
		if i == 1 and count >= 3:
			var tr_pool: Array[Dictionary] = []
			for tr_raw in TABLE_RELICS:
				if not (str(tr_raw["id"]) in owned_table_relics):
					tr_pool.append(tr_raw)
			if not tr_pool.is_empty():
				tr_pool.shuffle()
				var tr_pick: Dictionary = (tr_pool[0] as Dictionary).duplicate()
				res.append({
					"id": str(tr_pick["id"]),
					"name": str(tr_pick["name"]),
					"name_cs": str(tr_pick.get("name_cs", tr_pick["name"])),
					"category": "3D TABLE RELIC",
					"category_cs": "3D RELIKVIE NA STŮL",
					"emblem": str(tr_pick["id"]),
					"cost": int(tr_pick.get("cost", 24)),
					"col": tr_pick.get("col", Color(0.96, 0.24, 0.34)),
					"desc": str(tr_pick.get("desc", "")),
					"desc_cs": str(tr_pick.get("desc_cs", tr_pick.get("desc", ""))),
					"bought": false,
					"is_table_relic": true,
				})
				continue
		var entry: Dictionary = (pool[i] as Dictionary).duplicate()
		entry["bought"] = false
		entry["shop_art"] = get_shop_item_art(str(entry.get("emblem", "urn")))
		# Slot 2 (3rd crossroads offer) is a Free Traveler Blessing so players always gain a medieval gift!
		if i == 2:
			entry["cost"] = 0
			entry["category"] = "FREE BLESSING"
			entry["category_cs"] = "DÁREK ZDARMA"
		else:
			var cat_en := str(entry.get("category", "TABLE ARTIFACT"))
			var cat_cs_map := {
				"KNIGHT RELIC": "RYTÍŘSKÁ RELIKVIE",
				"TABLE ARTIFACT": "ARTEFAKT NA STŮL",
				"ARMOR ARTIFACT": "OBRANA NA STŮL",
				"ALCHEMY ITEM": "ALCHYMIE",
				"TABLE CURIO": "ZÁZRAK NA STŮL",
				"DECK SCROLL": "SVITEK BALÍČKU",
				"TABLE MIRROR": "ZRCADLO NA STŮL",
				"TABLE RELIC": "RELIKVIE NA STŮL",
				"BLADE ARTIFACT": "OSTŘÍ MEČE",
				"DREAD ARTIFACT": "ZVON ZKÁZY",
			}
			entry["category_cs"] = str(cat_cs_map.get(cat_en, "ARTEFAKT"))
		res.append(entry)
	return res

static func get_power_card_loc(card_id: String, lang: String = "en") -> Dictionary:
	var pc := get_power_card(card_id).duplicate()
	if pc.is_empty():
		return pc
	pc["name"] = LialoI18n.tr_field(pc, "name", "name_cs", lang)
	pc["short"] = LialoI18n.tr_field(pc, "short", "short_cs", lang)
	pc["rarity"] = LialoI18n.tr_field(pc, "rarity", "rarity_cs", lang)
	pc["power_line"] = LialoI18n.tr_field(pc, "power_line", "power_line_cs", lang)
	pc["desc"] = LialoI18n.tr_field(pc, "desc", "desc_cs", lang)
	return pc

static func get_relic_loc(rel_id: String, lang: String = "en") -> Dictionary:
	var r := get_relic(rel_id).duplicate()
	if r.is_empty():
		return r
	r["name"] = LialoI18n.tr_field(r, "name", "name_cs", lang)
	r["category"] = LialoI18n.tr_field(r, "category", "category_cs", lang)
	r["desc"] = LialoI18n.tr_field(r, "desc", "desc_cs", lang)
	return r

static func get_card_class_loc(cls_id: String, lang: String = "en") -> Dictionary:
	var c := get_card_class(cls_id).duplicate()
	c["name"] = LialoI18n.tr_field(c, "name", "name_cs", lang)
	c["short_cls"] = LialoI18n.tr_field(c, "short_cls", "short_cls_cs", lang)
	c["badge"] = LialoI18n.tr_field(c, "badge", "badge_cs", lang)
	c["desc"] = LialoI18n.tr_field(c, "desc", "desc_cs", lang)
	return c

static func get_sword_skin_loc(skin_id: String, lang: String = "en") -> Dictionary:
	var s := get_sword_skin(skin_id).duplicate()
	s["name"] = LialoI18n.tr_field(s, "name", "name_cs", lang)
	s["desc"] = LialoI18n.tr_field(s, "desc", "desc_cs", lang)
	return s

static func get_alchemy_item_loc(alc_id: String, lang: String = "en") -> Dictionary:
	var a := get_alchemy_item(alc_id).duplicate()
	if not a.is_empty():
		a["name"] = LialoI18n.tr_field(a, "name", "name_cs", lang)
		a["sub"] = LialoI18n.tr_field(a, "sub", "sub_cs", lang)
		a["desc"] = LialoI18n.tr_field(a, "desc", "desc_cs", lang)
	return a

static func get_power_card(card_id: String) -> Dictionary:
	for pc in POWER_CARDS:
		if pc["id"] == card_id:
			return pc
	return {}

static func get_relic_art_path(rel_id: String) -> String:
	return "res://assets/relics/%s.png" % rel_id

static func get_sword_art_path(sid: String) -> String:
	return "res://assets/relics/%s.png" % sid

static func get_table_relic_art_path(tid: String) -> String:
	return "res://assets/relics/%s.png" % tid

static func get_relic(rel_id: String) -> Dictionary:
	for r in RELICS:
		if r["id"] == rel_id:
			return r
	return {}

static func get_deck_build(build_id: String) -> Dictionary:
	for b in DECK_BUILDS:
		if str(b.get("id", "")) == build_id:
			return b
	return DECK_BUILDS[0]

static func get_deck_build_loc(build_id: String, lang: String = "en") -> Dictionary:
	var b := get_deck_build(build_id).duplicate(true)
	b["name"] = LialoI18n.tr_field(b, "name", "name_cs", lang)
	b["desc"] = LialoI18n.tr_field(b, "desc", "desc_cs", lang)
	b["bankai_name"] = LialoI18n.tr_field(b, "bankai_name", "bankai_name_cs", lang)
	b["bankai_desc"] = LialoI18n.tr_field(b, "bankai_desc", "bankai_desc_cs", lang)
	return b

static func get_relics_for_build(build_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in RELICS:
		if str(r.get("build_id", "")) == build_id:
			out.append(r)
	return out

static func migrate_relic_id(rid: String) -> String:
	if LEGACY_RELIC_MIGRATION.has(rid):
		return str(LEGACY_RELIC_MIGRATION[rid])
	return rid

static func is_relic_hidden(rel_id: String) -> bool:
	return rel_id in TEMPORARILY_HIDDEN_RELICS

static func get_visible_relics() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in RELICS:
		if not is_relic_hidden(str(r.get("id", ""))):
			out.append(r)
	return out

static func normalize_card_class(cls_id: String) -> String:
	match cls_id:
		"NORMAL", "STD", "":
			return "NORMAL"
		"MAGE", "FOIL":
			return "MAGE"
		"KNIGHT", "HOLO":
			return "KNIGHT"
		"MERCHANT", "POLY":
			return "MERCHANT"
		"THIEF", "STORM":
			return "THIEF"
		_:
			return cls_id if CARD_CLASSES.has(cls_id) else "NORMAL"

static func get_card_class(cls_id: String) -> Dictionary:
	var n_id := normalize_card_class(cls_id)
	return CARD_CLASSES.get(n_id, CARD_CLASSES["NORMAL"])

static func get_edition(ed_id: String) -> Dictionary:
	return get_card_class(ed_id)

static func get_sword_skin(skin_id: String) -> Dictionary:
	for s in SWORD_SKINS:
		if s["id"] == skin_id:
			return s
	return SWORD_SKINS[0]

static func get_alchemy_item(alc_id: String) -> Dictionary:
	for a in ALCHEMY_ITEMS:
		if a["id"] == alc_id:
			return a
	return {}

static func get_ascension_mult(ascension: int) -> float:
	var a := clampi(ascension, 1, MAX_ASCENSION)
	return pow(1.38, float(a - 1))

static func compute_target_score(era_id: String, stage_idx: int, ascension: int, endless_ante: int = 0, difficulty: String = "traveler") -> int:
	var asc_mult := get_ascension_mult(ascension)
	if endless_ante >= 1 or era_id == "endless":
		var ante := maxi(1, endless_ante)
		return int(round(145.0 * pow(1.42, float(ante - 1)) * asc_mult))
	if difficulty == "classic":
		var c_base := float(CLASSIC_BASE_TARGETS.get(era_id, 300))
		var c_mults: Array = CLASSIC_STAGE_MULTS.get(era_id, [])
		var c_st := float(c_mults[stage_idx]) if (stage_idx >= 0 and stage_idx < c_mults.size()) else 1.0
		return int(round(c_base * c_st * asc_mult))
	if difficulty == "master":
		var m_base := float(CLASSIC_BASE_TARGETS.get(era_id, 300))
		var m_mults: Array = CLASSIC_STAGE_MULTS.get(era_id, [])
		var m_st := float(m_mults[stage_idx]) if (stage_idx >= 0 and stage_idx < m_mults.size()) else 1.0
		return int(round(m_base * m_st * 1.24 * asc_mult))
	var base_target := float(ERA_BASE_TARGETS.get(era_id, 120))
	var stages: Array = ERA_STAGES.get(era_id, [])
	var st_mult := 1.0
	if stage_idx >= 0 and stage_idx < stages.size():
		st_mult = float(stages[stage_idx].get("target_mult", 1.0))
	return int(round(base_target * st_mult * asc_mult))


static func export_balance_table() -> Dictionary:
	return {
		"card_classes": CARD_CLASSES,
		"power_cards": POWER_CARDS,
		"relics": RELICS,
		"table_relics": TABLE_RELICS,
		"difficulty_presets": DIFFICULTY_PRESETS,
		"era_stages": ERA_STAGES,
	}

static func get_endless_stage_data(endless_ante: int, ascension: int = 1, lang: String = "en") -> Dictionary:
	var ante := maxi(1, endless_ante)
	var bosses := [
		{"name": "Temporal Archon", "name_cs": "Archont času", "mod": "ENDLESS_TITAN", "desc": "Rival accelerates (+40% score) & demands big Combos!", "desc_cs": "Soupeř zrychluje (+40% bodů) — použij velká komba!"},
		{"name": "Syndicate Phantasm", "name_cs": "Přízrak syndikátu", "mod": "DON_RACKETEER", "desc": "Starts ahead & deals double penalty on Sevens!", "desc_cs": "Začíná s náskokem a dává dvojitý trest za Sedmy!"},
		{"name": "Corsair Spectralis", "name_cs": "Přízrak korzárů", "mod": "PLUNDER", "desc": "Rival Aces/7s steal 12 pts unless blocked by Shields!", "desc_cs": "Soupeřovo Eso či 7 ukradne 12 b., pokud nemáš Štít!"},
		{"name": "Highland Sovereign", "name_cs": "Vládce hor", "mod": "SYNDICATE_CUT", "desc": "Solo plays pay 15% tax; Combos evade all taxes!", "desc_cs": "Sólo tah platí 15% daň; komba jsou bez daně!"},
	]
	var b: Dictionary = bosses[(ante - 1) % bosses.size()]
	var goal := compute_target_score("endless", 0, ascension, ante)
	var b_name := LialoI18n.tr_field(b, "name", "name_cs", lang)
	var b_desc := LialoI18n.tr_field(b, "desc", "desc_cs", lang)
	return {
		"stage_idx": ante - 1,
		"endless_ante": ante,
		"stage_name": tr_loc(lang, "Epoch 6 • Ante %d: %s", "Epocha 6 • Ante %d: %s") % [ante, b_name],
		"boss_mod": str(b["mod"]),
		"boss_desc": b_desc,
		"target_score": goal,
		"gold": 140 + ante * 35,
	}

static func get_default_profile() -> Dictionary:
	return {
		"gold": 80,
		"campaign_difficulty": "traveler",
		"retry_blessing": 0,
		"ascension": 1,
		"highest_ascension": 1,
		"total_wins": 0,
		"best_slam": 0,
		"shop_rerolls": 0,
		"endless_unlocked": false,
		"endless_ante": 0,
		"era_stage": {"pravek_ua": 0, "antika": 0, "rim": 0, "stredovek": 0, "objavy": 0, "prohibicia": 0},
		"era_cleared": {"pravek_ua": false, "antika": false, "rim": false, "stredovek": false, "objavy": false, "prohibicia": false},
		"city_stars": {},
		"card_infusions": {},
		"hand_sort_mode": "rank",
		"battle_speed_mult": 1.0,
		"large_text_mode": false,
		"colorblind_suits": false,
		"shop_discount_pct": 0,
		"endless_best_ante": 0,
		"endless_best_combo": 1,
		"custom_cards": STARTER_POWER_CARDS.duplicate(),
		"active_relics": [],
		"table_relics": STARTER_TABLE_RELICS.duplicate(),
		"card_editions": {
			"CERVEN_E": "MAGE",
			"ZELEN_7": "MAGE",
			"ZELEN_8": "KNIGHT",
			"GULA_8": "MERCHANT",
			"CERVEN_7": "THIEF",
		},
		"removed_cards": [],
		"added_cards": [],
		"suit_overrides": {},
		"relic_scales": {"REL_SEVEN_GRIMOIRE": 0.0, "REL_MERCHANT_LEDGER": 0},
		"broken_relics": [],
		"unlocked_swords": ["SWORD_IRON"],
		"equipped_sword": "SWORD_IRON",
		"unlocked_cards": DEFAULT_UNLOCKED_CARDS.duplicate(),
		"unlocked_power_cards": STARTER_POWER_CARDS.duplicate(),
		"unlocked_relics": STARTER_RELICS.duplicate(),
		"unlocked_table_relics": STARTER_TABLE_RELICS.duplicate(),
		"selected_build_id": "GUILLOTINE_ACES",
		"bankai_combo": ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E"],
		"mp_loadout": {
			"archetype_id": "GUILLOTINE_ACES",
			"power_cards": STARTER_POWER_CARDS.duplicate(),
			"table_relics": STARTER_TABLE_RELICS.duplicate(),
			"passive_relics": [],
			"bankai_combo": ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E"],
			"sword_skin": "SWORD_IRON",
		},
		"seen_unlock_tips": [],
		"seen_comics": [],
		"story_comic_version": 216,
		"campaign_overhaul_version": 220,
		"campaign_atlas_version": 250,
		"era_encounter_idx": {"pravek_ua": 0, "antika": 0, "rim": 0, "stredovek": 0, "objavy": 0, "prohibicia": 0},
		"completed_encounters": {"pravek_ua": [], "antika": [], "rim": [], "stredovek": [], "objavy": [], "prohibicia": []},
		"encounter_stars": {},
		"revealed_routes": [],
		"visited_eras": ["antika"],
		"deck_builder_tutorial_done": false,
		"completed_tutorial_lessons": [],
		"tutorial_skipped_by_user": false,
		"completed_micro_tutorials": [],
		"story_choices": {},
		"story_dawn_pts": 0,
		"story_throne_pts": 0,
		"act_vi_epilogue_done": false,
		"act_vi_epilogue_choice": "",
		"codex_unlocked": [],
		"ending_unlocked": [],
		"secret_pages_found": [],
		"secret_agartha_revealed": false,
		"unlocked_lore": [],
		"faction_reputation": {
			"FAC_SOLAR_SCRIBES": 0,
			"FAC_IRON_CURIA": 0,
			"FAC_BOHEMIAN_GUILD": 0,
			"FAC_TEMPEST_BRETHREN": 0,
			"FAC_BLACK_LEDGER": 0,
		},
		"achievements": [],
		"unlocked_titles": ["TITLE_WANDERER"],
		"equipped_title": "TITLE_WANDERER",
		"campaign_events_seen": [],
		"completed_side_missions": [],
		"campaign_act_vi_unlocked": false,
		"npc_relations": {},
		"pending_contextual_events": [],
		"battles_since_tavern_event": 0,
		"mp_friends": [],
		"mp_bounties": {},
		"mp_wins": 0,
		"npc_memory": {},
		"player_uid": "",
	}

static func has_seen_comic(prof: Dictionary, comic_id: String) -> bool:
	if comic_id == "":
		return true
	var arr = prof.get("seen_comics", [])
	return (arr is Array) and (comic_id in (arr as Array))

static func mark_comic_seen(prof: Dictionary, comic_id: String) -> void:
	if comic_id == "":
		return
	var arr: Array = prof.get("seen_comics", []) if (prof.get("seen_comics", []) is Array) else []
	if not (comic_id in arr):
		arr.append(comic_id)
	prof["seen_comics"] = arr

static func reset_seen_comics(prof: Dictionary) -> void:
	prof["seen_comics"] = []
	prof["story_comic_version"] = 216
	prof["deck_builder_tutorial_done"] = false
	save_profile(prof)

static func is_deck_builder_tutorial_done(prof: Dictionary) -> bool:
	return bool(prof.get("deck_builder_tutorial_done", false))

static func mark_deck_builder_tutorial_done(prof: Dictionary) -> void:
	prof["deck_builder_tutorial_done"] = true

static func reset_deck_builder_tutorial(prof: Dictionary) -> void:
	prof["deck_builder_tutorial_done"] = false
	save_profile(prof)

static func has_completed_micro_tutorial(prof: Dictionary, era_id: String) -> bool:
	if era_id == "":
		return true
	var arr = prof.get("completed_micro_tutorials", [])
	return (arr is Array) and (era_id in (arr as Array))

static func mark_micro_tutorial_completed(prof: Dictionary, era_id: String) -> void:
	if era_id == "":
		return
	var arr: Array = prof.get("completed_micro_tutorials", []) if (prof.get("completed_micro_tutorials", []) is Array) else []
	if not (era_id in arr):
		arr.append(era_id)
	prof["completed_micro_tutorials"] = arr

static func record_story_choice(prof: Dictionary, choice_id: String, option_id: String) -> void:
	if choice_id == "":
		return
	var sc_map: Dictionary = prof.get("story_choices", {}) if (prof.get("story_choices", {}) is Dictionary) else {}
	sc_map[choice_id] = option_id
	prof["story_choices"] = sc_map

static func unlock_codex_entry(prof: Dictionary, entry_id: String) -> void:
	if entry_id == "":
		return
	var arr: Array = prof.get("codex_unlocked", []) if (prof.get("codex_unlocked", []) is Array) else []
	if not (entry_id in arr):
		arr.append(entry_id)
	prof["codex_unlocked"] = arr

static func unlock_ending(prof: Dictionary, ending_id: String) -> void:
	if ending_id == "":
		return
	var arr: Array = prof.get("ending_unlocked", []) if (prof.get("ending_unlocked", []) is Array) else []
	if not (ending_id in arr):
		arr.append(ending_id)
	prof["ending_unlocked"] = arr

static func has_seen_unlock_tip(prof: Dictionary, tip_id: String) -> bool:
	if tip_id == "":
		return true
	var tips = prof.get("seen_unlock_tips", [])
	if tips is Array:
		return tip_id in tips
	return false

static func mark_unlock_tip_seen(prof: Dictionary, tip_id: String) -> void:
	if tip_id == "":
		return
	var raw_tips = prof.get("seen_unlock_tips", [])
	var tips: Array = raw_tips if raw_tips is Array else []
	if not (tip_id in tips):
		tips.append(tip_id)
		prof["seen_unlock_tips"] = tips
		save_profile(prof)

static func unlock_card(prof: Dictionary, card_key: String) -> bool:
	var ul: Array = prof.get("unlocked_cards", DEFAULT_UNLOCKED_CARDS.duplicate())
	if card_key != "" and not (card_key in ul):
		ul.append(card_key)
		prof["unlocked_cards"] = ul
		return true
	return false

static func unlock_power_card(prof: Dictionary, card_id: String) -> bool:
	if card_id == "" or (card_id in ARCHIVED_CARD_IDS) or get_power_card(card_id).is_empty():
		return false
	unlock_card(prof, card_id)
	var raw = prof.get("unlocked_power_cards", STARTER_POWER_CARDS.duplicate())
	var arr: Array = raw if raw is Array else STARTER_POWER_CARDS.duplicate()
	if not (card_id in arr):
		arr.append(card_id)
		prof["unlocked_power_cards"] = arr
		return true
	return false

static func unlock_relic(prof: Dictionary, rel_id: String) -> bool:
	if rel_id == "" or (rel_id in ARCHIVED_RELIC_IDS) or is_relic_hidden(rel_id) or get_relic(rel_id).is_empty():
		return false
	var raw = prof.get("unlocked_relics", STARTER_RELICS.duplicate())
	var arr: Array = raw if raw is Array else STARTER_RELICS.duplicate()
	if not (rel_id in arr):
		arr.append(rel_id)
		prof["unlocked_relics"] = arr
		return true
	return false

static func unlock_table_relic(prof: Dictionary, tid: String) -> bool:
	if tid == "" or get_table_relic(tid).is_empty():
		return false
	var raw = prof.get("unlocked_table_relics", STARTER_TABLE_RELICS.duplicate())
	var arr: Array = raw if raw is Array else STARTER_TABLE_RELICS.duplicate()
	if not (tid in arr):
		arr.append(tid)
		prof["unlocked_table_relics"] = arr
		return true
	return false

static func is_power_card_unlocked(prof: Dictionary, card_id: String) -> bool:
	var arr = prof.get("unlocked_power_cards", STARTER_POWER_CARDS)
	return (arr is Array) and (card_id in arr)

static func is_relic_unlocked(prof: Dictionary, rel_id: String) -> bool:
	var arr = prof.get("unlocked_relics", STARTER_RELICS)
	return (arr is Array) and (rel_id in arr)

static func is_table_relic_unlocked(prof: Dictionary, tid: String) -> bool:
	var arr = prof.get("unlocked_table_relics", STARTER_TABLE_RELICS)
	return (arr is Array) and (tid in arr)

static func _max_encounter_idx_for_era(eid: String) -> int:
	return 4 if eid == "pravek_ua" else 9

## Developer-only bypass enabling immediate access to all playable campaigns
## (Prehistoric Ukraine, Ancient Egypt, Imperial Rome, Medieval Bohemia,
## Caribbean Exploration, 1929 Chicago) without mutating saves.
## Active in editor and dev builds when lialo/dev/unlock_all_campaigns is true;
## disable explicitly with --no-dev-unlock or LIALO_DEV_UNLOCK_CAMPAIGNS=0.
static func get_dev_unlock_source() -> String:
	var all_args := OS.get_cmdline_args()
	all_args.append_array(OS.get_cmdline_user_args())
	for a in all_args:
		var tok := String(a).strip_edges().to_lower()
		if tok == "--no-dev-unlock" or tok == "--no-dev-unlock-campaigns":
			return "none"
	var env_val := OS.get_environment("LIALO_DEV_UNLOCK_CAMPAIGNS").strip_edges().to_lower()
	if env_val in ["0", "false", "no", "off"]:
		return "none"
	for a in all_args:
		var tok := String(a).strip_edges().to_lower()
		if tok == "--dev-unlock-campaigns" or tok == "dev-unlock-campaigns" or tok == "--dev-unlock":
			return "cmdline:%s" % tok
	if env_val in ["1", "true", "yes", "on"]:
		return "env:LIALO_DEV_UNLOCK_CAMPAIGNS=%s" % env_val
	var is_headless_or_script := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	var is_dev_runtime := OS.has_feature("editor") or OS.is_debug_build()
	if is_dev_runtime and not is_headless_or_script and ProjectSettings.has_setting("lialo/dev/unlock_all_campaigns"):
		if bool(ProjectSettings.get_setting("lialo/dev/unlock_all_campaigns", false)):
			return "project_setting:lialo/dev/unlock_all_campaigns"
	return "none"

static func is_dev_unlock_all_campaigns_enabled() -> bool:
	return get_dev_unlock_source() != "none"

static var _demo_build_override: int = -1

static func is_demo_build() -> bool:
	if _demo_build_override >= 0:
		return _demo_build_override == 1
	return OS.has_feature("demo")

static func is_demo_era_unlocked(prof: Dictionary, era_id: String) -> bool:
	var idx := DEMO_CAMPAIGN_ORDER.find(era_id)
	if idx < 0:
		return false
	if is_dev_unlock_all_campaigns_enabled():
		return true
	if idx == 0:
		return true
	# Phase 8 P8-01: All implemented Demo campaign eras (pravek_ua, antika, rim) are
	# immediately accessible in the Demo build without mutating player save progression.
	if is_demo_build():
		return true
	var ec: Dictionary = prof.get("era_cleared", {})
	var prev_id: String = DEMO_CAMPAIGN_ORDER[idx - 1]
	return bool(ec.get(prev_id, false))

static func is_era_unlocked(prof: Dictionary, era_id: String) -> bool:
	if is_dev_unlock_all_campaigns_enabled() and (era_id in ALL_PLAYABLE_ERAS):
		return true
	var idx := ERA_ORDER.find(era_id)
	var ec: Dictionary = prof.get("era_cleared", {})
	if idx >= 0:
		if idx == 0:
			return true
		var prev_id: String = ERA_ORDER[idx - 1]
		if era_id == "stredovek":
			return bool(ec.get("vikings", false)) or bool(ec.get("rim", false))
		return bool(ec.get(prev_id, false))
	match era_id:
		"pravek_ua":
			return true
		"vikings":
			return bool(ec.get("rim", false))
		"inca", "samurai":
			return bool(ec.get("stredovek", false))
		"pacific":
			return bool(ec.get("samurai", false)) or bool(ec.get("stredovek", false))
		"england_industrial":
			return bool(ec.get("objavy", false))
		"japan_1945":
			return bool(ec.get("prohibicia", false))
		"usa_2027":
			return bool(ec.get("japan_1945", false)) or bool(ec.get("prohibicia", false))
		_:
			return false

static func get_reached_era_index(prof: Dictionary) -> int:
	var ec: Dictionary = prof.get("era_cleared", {})
	var es: Dictionary = prof.get("era_stage", {})
	var highest := 0
	for i in range(ALL_PLAYABLE_ERAS.size()):
		var eid := ALL_PLAYABLE_ERAS[i]
		if bool(ec.get(eid, false)):
			highest = maxi(highest, mini(ALL_PLAYABLE_ERAS.size() - 1, i + 1))
		elif int(es.get(eid, 0)) > 0:
			highest = maxi(highest, i)
	return highest

static func get_item_era_index(item_id: String) -> int:
	if (item_id in STARTER_POWER_CARDS) or (item_id in STARTER_RELICS) or (item_id in STARTER_TABLE_RELICS):
		return 0
	for i in range(ALL_PLAYABLE_ERAS.size()):
		var eid := ALL_PLAYABLE_ERAS[i]
		var stages: Array = CAMPAIGN_UNLOCK_LADDER.get(eid, [])
		for st in stages:
			if (item_id in st.get("power_cards", [])) or (item_id in st.get("relics", [])) or (item_id in st.get("table_relics", [])):
				return i
	return 0

static func get_unlock_source_label(item_id: String, lang: String = "en") -> String:
	if (item_id in STARTER_POWER_CARDS) or (item_id in STARTER_RELICS) or (item_id in STARTER_TABLE_RELICS):
		return tr_loc(lang, "Starter Vault", "Startovní výbava")
	var is_mythic_era := bool(get_power_card(item_id).get("is_era_mythic", false))
	var era_names_en := {
		"pravek_ua": "Prehistoric Ukraine", "antika": "Antiquity", "rim": "Rome",
		"vikings": "Vikings • North Sea", "stredovek": "Middle Ages", "inca": "Inca Empire • Andes",
		"objavy": "Age of Sail", "samurai": "Samurai • Feudal Japan", "pacific": "Maori & Pacific",
		"england_industrial": "Industrial England", "prohibicia": "Prohibition",
		"japan_1945": "Japan 1945", "usa_2027": "Observatory-Temple 2027",
	}
	var era_names_cs := {
		"pravek_ua": "Pravěk Ukrajiny", "antika": "Antika", "rim": "Řím",
		"vikings": "Vikingové • Severní moře", "stredovek": "Středověk", "inca": "Incká říše • Andy",
		"objavy": "Zámořské objevy", "samurai": "Samurajové • Japonsko", "pacific": "Maorové & Pacifik",
		"england_industrial": "Průmyslová Anglie", "prohibicia": "Prohibice",
		"japan_1945": "Japonsko 1945", "usa_2027": "Observatoř-chrám 2027",
	}
	for eid in ALL_PLAYABLE_ERAS:
		var stages: Array = CAMPAIGN_UNLOCK_LADDER.get(eid, [])
		for st_idx in range(stages.size()):
			var st: Dictionary = stages[st_idx]
			if (item_id in st.get("power_cards", [])) or (item_id in st.get("relics", [])) or (item_id in st.get("table_relics", [])):
				var era_stages: Array = ERA_STAGES.get(eid, [])
				var boss_name := ""
				var city_name := ""
				if st_idx >= 0 and st_idx < era_stages.size():
					boss_name = LialoI18n.tr_field(era_stages[st_idx], "stage_name", "stage_name_cs", lang)
					city_name = LialoI18n.tr_field(era_stages[st_idx], "city_name", "city_name_cs", lang)
				var e_lbl := tr_loc(lang, str(era_names_en.get(eid, eid)), str(era_names_cs.get(eid, eid)))
				var loc_lbl := ("%s (%s)" % [city_name, boss_name]) if (city_name != "" and boss_name != "") else boss_name
				if loc_lbl != "":
					if is_mythic_era:
						return tr_loc(lang, "%s • %s (Era Boss Reward)", "%s • %s (Odměna za Bosse éry)") % [e_lbl, loc_lbl]
					return tr_loc(lang, "%s • %s (or Shop)", "%s • %s (nebo Obchod)") % [e_lbl, loc_lbl]
				return tr_loc(lang, "%s • Stage %d", "%s • Stádium %d") % [e_lbl, st_idx + 1]
	return tr_loc(lang, "Tavern Shop", "Krčmový obchod")

static func claim_stage_unlocks(prof: Dictionary, era_id: String, stage_idx: int, allow_discovery_roll: bool = true) -> Array[Dictionary]:
	var unlocked_now: Array[Dictionary] = []
	var stages: Array = CAMPAIGN_UNLOCK_LADDER.get(era_id, [])
	if stage_idx >= 0 and stage_idx < stages.size():
		var entry: Dictionary = stages[stage_idx]
		for pid in entry.get("power_cards", []):
			var pid_s := str(pid)
			if unlock_power_card(prof, pid_s):
				var pinfo := get_power_card(pid_s)
				unlocked_now.append({"kind": "power_card", "id": pid_s, "name": str(pinfo.get("name", pid_s)), "name_cs": str(pinfo.get("name_cs", pid_s)), "col": pinfo.get("accent", Color(1.0, 0.84, 0.34))})
		for rid in entry.get("relics", []):
			var rid_s := str(rid)
			if unlock_relic(prof, rid_s):
				var rinfo := get_relic(rid_s)
				unlocked_now.append({"kind": "relic", "id": rid_s, "name": str(rinfo.get("name", rid_s)), "name_cs": str(rinfo.get("name_cs", rid_s)), "col": rinfo.get("col", Color(1.0, 0.84, 0.34))})
		for tid in entry.get("table_relics", []):
			var tid_s := str(tid)
			if unlock_table_relic(prof, tid_s):
				var tinfo := get_table_relic(tid_s)
				unlocked_now.append({"kind": "table_relic", "id": tid_s, "name": str(tinfo.get("name", tid_s)), "name_cs": str(tinfo.get("name_cs", tid_s)), "col": tinfo.get("col", Color(0.36, 0.90, 1.0))})

	if unlocked_now.is_empty() and allow_discovery_roll:
		var max_era := mini(ALL_PLAYABLE_ERAS.size() - 1, get_reached_era_index(prof) + 1)
		var candidates: Array[Dictionary] = []
		for pc in POWER_CARDS:
			var pid_s := str(pc.get("id", ""))
			if bool(pc.get("is_era_mythic", false)):
				continue
			if not (pid_s in ARCHIVED_CARD_IDS) and not is_power_card_unlocked(prof, pid_s) and get_item_era_index(pid_s) <= max_era:
				candidates.append({"kind": "power_card", "id": pid_s, "name": str(pc.get("name", pid_s)), "name_cs": str(pc.get("name_cs", pid_s)), "col": pc.get("accent", Color(1.0, 0.84, 0.34))})
		for r in get_visible_relics():
			var rid_s := str(r.get("id", ""))
			if not is_relic_unlocked(prof, rid_s) and get_item_era_index(rid_s) <= max_era:
				candidates.append({"kind": "relic", "id": rid_s, "name": str(r.get("name", rid_s)), "name_cs": str(r.get("name_cs", rid_s)), "col": r.get("col", Color(1.0, 0.84, 0.34))})
		for tr in TABLE_RELICS:
			var tid_s := str(tr.get("id", ""))
			if not is_table_relic_unlocked(prof, tid_s) and get_item_era_index(tid_s) <= max_era:
				candidates.append({"kind": "table_relic", "id": tid_s, "name": str(tr.get("name", tid_s)), "name_cs": str(tr.get("name_cs", tid_s)), "col": tr.get("col", Color(0.36, 0.90, 1.0))})
		if not candidates.is_empty():
			candidates.shuffle()
			var pick: Dictionary = candidates[0]
			match str(pick["kind"]):
				"power_card":
					unlock_power_card(prof, str(pick["id"]))
				"relic":
					unlock_relic(prof, str(pick["id"]))
				"table_relic":
					unlock_table_relic(prof, str(pick["id"]))
			unlocked_now.append(pick)
	return unlocked_now

static func get_default_options() -> Dictionary:
	return {
		"language": "en" if OS.has_feature("demo") else "cs",
		"sfx_volume": 85,
		"music_volume": 75,
		"ambient_volume": 70,
		"muted": false,
		"visual_mode": 3, # Locked to Ultra Detailed
		"graphics_preset": "auto",
		"render_scale": 1.0,
		"high_fx": true,
		"shadow_quality": 2, # 0=Off, 1=Soft, 2=Sharp, 3=Ultra Sharp
		"vsync": true,
		"fps_cap": 60, # 0=Uncapped, 60, 120
		"camera_shake": true,
		"screen_vfx": true,
		"cam_sensitivity": 1.0,
		"mp_freelook_enabled": true,
		"mp_freelook_sensitivity": 1.0,
		"game_pace": "relaxed", # "relaxed" (default), "normal", "fast"
		"turn_timer_sec": 35, # 0 = No Limit, or 30..60s per turn
		"fullscreen": false,
		"reduced_motion": false,
		"tutorial_auto_advance": false,
		"tutorial_done": false,
		"alpha_welcome_seen_v02": false,
		"veteran_unlock_all": false,
		"playtest_mode": false,
		"keybindings": {},
	}


const REMAPPABLE_ACTIONS: Array[String] = [
	"lialo_play",
	"lialo_stage",
	"lialo_draw",
	"lialo_sort",
	"lialo_veto",
	"lialo_view_toggle",
	"lialo_deck_inspect",
	"lialo_combat_log",
	"lialo_confirm",
	"lialo_help",
]


static func normalize_turn_timer(val: int) -> int:
	if val <= 0:
		return 0
	return clampi(val, 30, 60)


static func get_default_keybindings() -> Dictionary:
	return {
		"lialo_play": KEY_W,
		"lialo_stage": KEY_E,
		"lialo_draw": KEY_D,
		"lialo_sort": KEY_R,
		"lialo_veto": KEY_V,
		"lialo_view_toggle": KEY_TAB,
		"lialo_deck_inspect": KEY_I,
		"lialo_combat_log": KEY_L,
		"lialo_confirm": KEY_SPACE,
		"lialo_help": KEY_F1,
	}


static func apply_keybindings(opts: Dictionary) -> void:
	var kb_raw = opts.get("keybindings", {})
	var kb: Dictionary = kb_raw if (kb_raw is Dictionary) else {}
	var defs := get_default_keybindings()
	for act in REMAPPABLE_ACTIONS:
		if not InputMap.has_action(act):
			continue
		var target_kc := int(kb.get(act, defs.get(act, 0)))
		if target_kc <= 0:
			continue
		var preserved_non_keys: Array[InputEvent] = []
		for ev in InputMap.action_get_events(act):
			if not (ev is InputEventKey):
				preserved_non_keys.append(ev)
		InputMap.action_erase_events(act)
		var kev := InputEventKey.new()
		kev.keycode = target_kc as Key
		InputMap.action_add_event(act, kev)
		# Keep secondary draw key [S] if using default [D] draw
		if act == "lialo_draw" and target_kc == KEY_D:
			var kev_s := InputEventKey.new()
			kev_s.keycode = KEY_S
			InputMap.action_add_event(act, kev_s)
		# Keep [ENTER] secondary confirm if using default [SPACE] confirm
		elif act == "lialo_confirm" and target_kc == KEY_SPACE:
			var kev_ent := InputEventKey.new()
			kev_ent.keycode = KEY_ENTER
			InputMap.action_add_event(act, kev_ent)
		for pe in preserved_non_keys:
			InputMap.action_add_event(act, pe)


static func get_action_key_label(action: String) -> String:
	if InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				var kc := (ev as InputEventKey).keycode
				if kc != 0:
					return OS.get_keycode_string(kc)
	var defs := get_default_keybindings()
	if defs.has(action):
		return OS.get_keycode_string(int(defs[action]))
	return "?"

static func load_options() -> Dictionary:
	var opts := get_default_options()
	var cfg := SaveStore.load_config_safe(OPTIONS_PATH, OPTIONS_BACKUP_PATH, "general")
	if cfg == null or cfg.get_sections().is_empty():
		return opts
	var l := str(cfg.get_value("general", "language", "en" if OS.has_feature("demo") else "cs"))
	opts["language"] = LialoI18n.normalize_language(l)
	opts["sfx_volume"] = clampi(int(cfg.get_value("audio", "sfx_volume", 85)), 0, 100)
	opts["music_volume"] = clampi(int(cfg.get_value("audio", "music_volume", 75)), 0, 100)
	opts["ambient_volume"] = clampi(int(cfg.get_value("audio", "ambient_volume", 70)), 0, 100)
	opts["muted"] = bool(cfg.get_value("audio", "muted", false))
	opts["visual_mode"] = 3
	opts["graphics_preset"] = str(cfg.get_value("video", "graphics_preset", "auto")).strip_edges().to_lower()
	opts["render_scale"] = clampf(float(cfg.get_value("video", "render_scale", 1.0)), 0.50, 1.00)
	opts["high_fx"] = bool(cfg.get_value("video", "high_fx", true))
	opts["shadow_quality"] = clampi(int(cfg.get_value("video", "shadow_quality", 2)), 0, 3)
	opts["vsync"] = bool(cfg.get_value("video", "vsync", true))
	opts["fps_cap"] = int(cfg.get_value("video", "fps_cap", 60))
	opts["camera_shake"] = bool(cfg.get_value("video", "camera_shake", true))
	opts["screen_vfx"] = bool(cfg.get_value("video", "screen_vfx", true))
	opts["cam_sensitivity"] = clampf(float(cfg.get_value("controls", "cam_sensitivity", 1.0)), 0.4, 2.2)
	opts["mp_freelook_enabled"] = bool(cfg.get_value("controls", "mp_freelook_enabled", true))
	opts["mp_freelook_sensitivity"] = clampf(float(cfg.get_value("controls", "mp_freelook_sensitivity", 1.0)), 0.4, 2.0)
	var gp := str(cfg.get_value("general", "game_pace", "relaxed"))
	opts["game_pace"] = gp if (gp in ["relaxed", "normal", "fast"]) else "relaxed"
	opts["turn_timer_sec"] = normalize_turn_timer(int(cfg.get_value("general", "turn_timer_sec", 35)))
	opts["fullscreen"] = bool(cfg.get_value("video", "fullscreen", false))
	opts["reduced_motion"] = bool(cfg.get_value("general", "reduced_motion", false))
	opts["tutorial_auto_advance"] = bool(cfg.get_value("general", "tutorial_auto_advance", false))
	opts["large_text_mode"] = bool(cfg.get_value("general", "large_text_mode", false))
	opts["colorblind_suits"] = bool(cfg.get_value("general", "colorblind_suits", false))
	opts["tutorial_done"] = bool(cfg.get_value("general", "tutorial_done", false))
	opts["alpha_welcome_seen_v02"] = bool(cfg.get_value("general", "alpha_welcome_seen_v02", false))
	opts["veteran_unlock_all"] = bool(cfg.get_value("general", "veteran_unlock_all", false))
	opts["playtest_mode"] = bool(cfg.get_value("general", "playtest_mode", false))
	var saved_kb := {}
	for act in REMAPPABLE_ACTIONS:
		if cfg.has_section_key("controls", "key_" + act):
			saved_kb[act] = int(cfg.get_value("controls", "key_" + act, 0))
	opts["keybindings"] = saved_kb
	return opts

static func save_options(opts: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("general", "language", LialoI18n.normalize_language(str(opts.get("language", "en" if OS.has_feature("demo") else "cs"))))
	cfg.set_value("general", "game_pace", str(opts.get("game_pace", "relaxed")))
	cfg.set_value("general", "turn_timer_sec", normalize_turn_timer(int(opts.get("turn_timer_sec", 35))))
	cfg.set_value("general", "reduced_motion", bool(opts.get("reduced_motion", false)))
	cfg.set_value("general", "tutorial_auto_advance", bool(opts.get("tutorial_auto_advance", false)))
	cfg.set_value("general", "tutorial_done", bool(opts.get("tutorial_done", false)))
	cfg.set_value("general", "alpha_welcome_seen_v02", bool(opts.get("alpha_welcome_seen_v02", false)))
	cfg.set_value("general", "veteran_unlock_all", bool(opts.get("veteran_unlock_all", false)))
	cfg.set_value("general", "playtest_mode", bool(opts.get("playtest_mode", false)))
	cfg.set_value("general", "large_text_mode", bool(opts.get("large_text_mode", false)))
	cfg.set_value("general", "colorblind_suits", bool(opts.get("colorblind_suits", false)))
	cfg.set_value("audio", "sfx_volume", clampi(int(opts.get("sfx_volume", 85)), 0, 100))
	cfg.set_value("audio", "music_volume", clampi(int(opts.get("music_volume", 75)), 0, 100))
	cfg.set_value("audio", "ambient_volume", clampi(int(opts.get("ambient_volume", 70)), 0, 100))
	cfg.set_value("audio", "muted", bool(opts.get("muted", false)))
	cfg.set_value("video", "visual_mode", 3)
	cfg.set_value("video", "graphics_preset", str(opts.get("graphics_preset", "auto")).strip_edges().to_lower())
	cfg.set_value("video", "render_scale", clampf(float(opts.get("render_scale", 1.0)), 0.50, 1.00))
	cfg.set_value("video", "high_fx", bool(opts.get("high_fx", true)))
	cfg.set_value("video", "shadow_quality", clampi(int(opts.get("shadow_quality", 2)), 0, 3))
	cfg.set_value("video", "vsync", bool(opts.get("vsync", true)))
	cfg.set_value("video", "fps_cap", int(opts.get("fps_cap", 0)))
	cfg.set_value("video", "camera_shake", bool(opts.get("camera_shake", true)))
	cfg.set_value("video", "screen_vfx", bool(opts.get("screen_vfx", true)))
	cfg.set_value("video", "fullscreen", bool(opts.get("fullscreen", false)))
	cfg.set_value("controls", "cam_sensitivity", clampf(float(opts.get("cam_sensitivity", 1.0)), 0.4, 2.2))
	cfg.set_value("controls", "mp_freelook_enabled", bool(opts.get("mp_freelook_enabled", true)))
	cfg.set_value("controls", "mp_freelook_sensitivity", clampf(float(opts.get("mp_freelook_sensitivity", 1.0)), 0.4, 2.0))
	var kb_save: Dictionary = opts.get("keybindings", {}) if (opts.get("keybindings", {}) is Dictionary) else {}
	for act in REMAPPABLE_ACTIONS:
		if kb_save.has(act) and int(kb_save[act]) > 0:
			cfg.set_value("controls", "key_" + act, int(kb_save[act]))
	SaveStore.save_config_atomic(OPTIONS_PATH, cfg, OPTIONS_BACKUP_PATH)

static func sanitize_profile(prof: Dictionary) -> Dictionary:
	# Strip archived Power Cards (e.g. SPEC_PRISM) and unknown power card IDs from custom_cards & unlocked_cards
	var raw_cc = prof.get("custom_cards", [])
	var clean_cc: Array = []
	if raw_cc is Array:
		for cid_v in raw_cc:
			var cid := str(cid_v)
			if not (cid in ARCHIVED_CARD_IDS) and not get_power_card(cid).is_empty():
				if clean_cc.size() < MAX_POWER_CARDS:
					clean_cc.append(cid)
	prof["custom_cards"] = clean_cc

	var raw_uc = prof.get("unlocked_cards", DEFAULT_UNLOCKED_CARDS.duplicate())
	var clean_uc: Array = []
	if raw_uc is Array:
		for ucid_v in raw_uc:
			var ucid := str(ucid_v)
			if ucid in ARCHIVED_CARD_IDS:
				continue
			if ucid.begins_with("SPEC_") and get_power_card(ucid).is_empty():
				continue
			clean_uc.append(ucid)
	if clean_uc.is_empty():
		clean_uc = DEFAULT_UNLOCKED_CARDS.duplicate()
	prof["unlocked_cards"] = clean_uc

	# Migrate legacy Relics to the 8 Core Build Relics and strip invalid IDs (cap to MAX_ACTIVE_RELICS = 2)
	var raw_ar = prof.get("active_relics", [])
	var clean_ar: Array = []
	if raw_ar is Array:
		for rid_v in raw_ar:
			var rid := migrate_relic_id(str(rid_v))
			if (rid in ARCHIVED_RELIC_IDS) or is_relic_hidden(rid) or get_relic(rid).is_empty():
				continue
			if not (rid in clean_ar) and clean_ar.size() < MAX_ACTIVE_RELICS:
				clean_ar.append(rid)
	prof["active_relics"] = clean_ar

	# Sanitize owned active Tabletop Relics (TRELIC_*)
	var raw_tr = prof.get("table_relics", ["TRELIC_BLOOD_SEAL", "TRELIC_STAR_BOW"])
	var clean_tr: Array = []
	if raw_tr is Array:
		for tid_v in raw_tr:
			var tid := str(tid_v)
			if not get_table_relic(tid).is_empty() and not (tid in clean_tr):
				clean_tr.append(tid)
	prof["table_relics"] = clean_tr

	# Strip archived card keys from card_editions
	var raw_ce = prof.get("card_editions", {})
	if raw_ce is Dictionary:
		var clean_ce: Dictionary = {}
		for ck_v in raw_ce.keys():
			var ck := str(ck_v)
			if ck in ARCHIVED_CARD_IDS:
				continue
			clean_ce[ck] = normalize_card_class(str(raw_ce[ck_v]))
		prof["card_editions"] = clean_ce

	# Migrate removed/legacy deck IDs to valid 5-deck set ("klasic", "antika", "rim", "stredovek", "objavy")
	const VALID_DECK_IDS := ["klasic", "antika", "rim", "stredovek", "objavy"]
	var sel_deck := str(prof.get("selected_deck", "klasic"))
	if not (sel_deck in VALID_DECK_IDS):
		prof["selected_deck"] = "klasic"
	var raw_ud = prof.get("unlocked_decks", [])
	if raw_ud is Array:
		var clean_ud: Array = []
		for did_v in raw_ud:
			var did := str(did_v)
			if (did in VALID_DECK_IDS) and not (did in clean_ud):
				clean_ud.append(did)
		if clean_ud.is_empty():
			clean_ud = VALID_DECK_IDS.duplicate()
		prof["unlocked_decks"] = clean_ud

	# Sanitize meta-collection unlock arrays (ensure starters + valid non-archived IDs)
	var clean_upc: Array = STARTER_POWER_CARDS.duplicate()
	var raw_upc = prof.get("unlocked_power_cards", [])
	if raw_upc is Array:
		for pid_v in raw_upc:
			var pid := str(pid_v)
			if not (pid in ARCHIVED_CARD_IDS) and not get_power_card(pid).is_empty() and not (pid in clean_upc):
				clean_upc.append(pid)
	prof["unlocked_power_cards"] = clean_upc

	var clean_ur: Array = STARTER_RELICS.duplicate()
	var raw_ur = prof.get("unlocked_relics", [])
	if raw_ur is Array:
		for rid_v in raw_ur:
			var rid := migrate_relic_id(str(rid_v))
			if not (rid in ARCHIVED_RELIC_IDS) and not is_relic_hidden(rid) and not get_relic(rid).is_empty() and not (rid in clean_ur):
				clean_ur.append(rid)
	prof["unlocked_relics"] = clean_ur

	var clean_utr: Array = STARTER_TABLE_RELICS.duplicate()
	var raw_utr = prof.get("unlocked_table_relics", [])
	if raw_utr is Array:
		for tid_v in raw_utr:
			var tid := str(tid_v)
			if not get_table_relic(tid).is_empty() and not (tid in clean_utr):
				clean_utr.append(tid)
	prof["unlocked_table_relics"] = clean_utr

	# Sanitize broken_relics
	var clean_br: Array = []
	var raw_br = prof.get("broken_relics", [])
	if raw_br is Array:
		for br_v in raw_br:
			var bid := str(br_v)
			if bid != "" and not (bid in clean_br):
				clean_br.append(bid)
	prof["broken_relics"] = clean_br

	# Sanitize seen_comics & completed_micro_tutorials
	var clean_sc: Array = []
	var raw_sc = prof.get("seen_comics", [])
	if raw_sc is Array:
		for sv in raw_sc:
			var sc_id := str(sv)
			if sc_id != "" and not (sc_id in clean_sc):
				clean_sc.append(sc_id)
	prof["seen_comics"] = clean_sc

	var clean_mt: Array = []
	var raw_mt = prof.get("completed_micro_tutorials", [])
	if raw_mt is Array:
		for mv in raw_mt:
			var mt_id := str(mv)
			if mt_id != "" and not (mt_id in clean_mt):
				clean_mt.append(mt_id)
	prof["completed_micro_tutorials"] = clean_mt

	var raw_st_ch = prof.get("story_choices", {})
	var clean_st_ch: Dictionary = {}
	if raw_st_ch is Dictionary:
		for k_v in raw_st_ch.keys():
			var ks := str(k_v)
			if ks != "":
				clean_st_ch[ks] = str(raw_st_ch[k_v])
	prof["story_choices"] = clean_st_ch

	for arr_k in ["codex_unlocked", "ending_unlocked", "secret_pages_found"]:
		var clean_sarr: Array = []
		var raw_sarr = prof.get(arr_k, [])
		if raw_sarr is Array:
			for sv in raw_sarr:
				var ss := str(sv)
				if ss != "" and not (ss in clean_sarr):
					clean_sarr.append(ss)
		prof[arr_k] = clean_sarr
	prof["battles_since_tavern_event"] = maxi(0, int(prof.get("battles_since_tavern_event", 0)))

	# Preserve all playable eras (including pravek_ua) in era_stage / era_cleared
	var clean_es: Dictionary = prof.get("era_stage", {}).duplicate() if prof.get("era_stage", {}) is Dictionary else {}
	var clean_ec: Dictionary = prof.get("era_cleared", {}).duplicate() if prof.get("era_cleared", {}) is Dictionary else {}
	for eid in ALL_PLAYABLE_ERAS:
		if not clean_es.has(eid):
			clean_es[eid] = 0
		if not clean_ec.has(eid):
			clean_ec[eid] = false
	prof["era_stage"] = clean_es
	prof["era_cleared"] = clean_ec

	# Sanitize 50-encounter campaign atlas fields without breaking legacy era_stage / era_cleared
	if int(prof.get("campaign_atlas_version", 250)) < 250:
		var s_ec: Dictionary = prof.get("era_cleared", {}) if prof.get("era_cleared", {}) is Dictionary else {}
		var s_es: Dictionary = prof.get("era_stage", {}) if prof.get("era_stage", {}) is Dictionary else {}
		var s_eei := {}
		var s_comp := {}
		for eid in ALL_PLAYABLE_ERAS:
			var max_idx := _max_encounter_idx_for_era(eid)
			if bool(s_ec.get(eid, false)):
				s_eei[eid] = max_idx
				var full_arr: Array = []
				for fi in range(max_idx + 1):
					full_arr.append(fi)
				s_comp[eid] = full_arr
			else:
				var st_v := clampi(int(s_es.get(eid, 0)), 0, 3)
				var enc_cur := mini(max_idx, st_v * 3)
				s_eei[eid] = enc_cur
				var c_arr: Array = []
				for ci in range(enc_cur):
					c_arr.append(ci)
				s_comp[eid] = c_arr
		prof["era_encounter_idx"] = s_eei
		prof["completed_encounters"] = s_comp
	prof["campaign_atlas_version"] = maxi(250, int(prof.get("campaign_atlas_version", 250)))
	var clean_eei := {"pravek_ua": 0, "antika": 0, "rim": 0, "vikings": 0, "stredovek": 0, "objavy": 0, "prohibicia": 0}
	var raw_eei = prof.get("era_encounter_idx", {})
	if raw_eei is Dictionary:
		for eid in ALL_PLAYABLE_ERAS:
			clean_eei[eid] = clampi(int((raw_eei as Dictionary).get(eid, 0)), 0, _max_encounter_idx_for_era(eid))
	prof["era_encounter_idx"] = clean_eei

	var clean_comp := {"pravek_ua": [], "antika": [], "rim": [], "vikings": [], "stredovek": [], "objavy": [], "prohibicia": []}
	var raw_comp = prof.get("completed_encounters", {})
	if raw_comp is Dictionary:
		for eid in ALL_PLAYABLE_ERAS:
			var max_idx := _max_encounter_idx_for_era(eid)
			var arr: Array = []
			var rlist = (raw_comp as Dictionary).get(eid, [])
			if rlist is Array:
				for v in rlist:
					var vi := clampi(int(v), 0, max_idx)
					if not (vi in arr):
						arr.append(vi)
				arr.sort()
			clean_comp[eid] = arr
	# Lossless Mammoth Steppe / cross-era progression recovery:
	# If city_stars recorded a win (e.g. "pravek_ua_0") while an older save schema lacked that era
	# in era_encounter_idx / completed_encounters, mark the encounter complete and unlock the next stop.
	var cs_rec: Variant = prof.get("city_stars", {})
	if cs_rec is Dictionary:
		for ckey_v in (cs_rec as Dictionary).keys():
			var ckey := str(ckey_v)
			for eid_r in ALL_PLAYABLE_ERAS:
				var pfx := eid_r + "_"
				if ckey.begins_with(pfx):
					var idx_str := ckey.substr(pfx.length())
					if idx_str.is_valid_int():
						var s_arr: Variant = (cs_rec as Dictionary)[ckey_v]
						if s_arr is Array and not (s_arr as Array).is_empty() and bool((s_arr as Array)[0]):
							var max_r := _max_encounter_idx_for_era(eid_r)
							var done_idx := clampi(int(idx_str), 0, max_r)
							var r_list: Array = clean_comp[eid_r]
							if not (done_idx in r_list):
								r_list.append(done_idx)
								r_list.sort()
								clean_comp[eid_r] = r_list
							if not bool((prof.get("era_cleared", {}) as Dictionary).get(eid_r, false)):
								clean_eei[eid_r] = maxi(int(clean_eei.get(eid_r, 0)), mini(max_r, done_idx + 1))
	prof["era_encounter_idx"] = clean_eei
	prof["completed_encounters"] = clean_comp
	if not (prof.get("encounter_stars", {}) is Dictionary):
		prof["encounter_stars"] = {}
	var clean_rr: Array = []
	var raw_rr = prof.get("revealed_routes", [])
	if raw_rr is Array:
		for rv in raw_rr:
			var rs := str(rv).strip_edges()
			if rs != "" and not (rs in clean_rr):
				clean_rr.append(rs)
	prof["revealed_routes"] = clean_rr
	var clean_ve: Array = ["antika"]
	var raw_ve = prof.get("visited_eras", ["antika"])
	if raw_ve is Array:
		for vv in raw_ve:
			var vs := str(vv).strip_edges()
			if vs in ALL_PLAYABLE_ERAS and not (vs in clean_ve):
				clean_ve.append(vs)
	prof["visited_eras"] = clean_ve

	# Sanitize mp_loadout against unlocked meta-collection & slot caps
	var raw_mp = prof.get("mp_loadout", {})
	var mp_in: Dictionary = raw_mp if raw_mp is Dictionary else {}
	var mp_pc: Array = []
	var mythic_cnt := 0
	for pv in mp_in.get("power_cards", STARTER_POWER_CARDS):
		var ps := str(pv)
		if (ps in clean_upc) and mp_pc.size() < 3:
			var pdata := get_power_card(ps)
			if str(pdata.get("rarity", "")) == "Mythic":
				if mythic_cnt >= 1:
					continue
				mythic_cnt += 1
			mp_pc.append(ps)
	if mp_pc.is_empty():
		mp_pc = STARTER_POWER_CARDS.duplicate()
	var mp_tr: Array = []
	for tv in mp_in.get("table_relics", STARTER_TABLE_RELICS):
		var ts := str(tv)
		if (ts in clean_utr) and not (ts in mp_tr) and mp_tr.size() < 2:
			mp_tr.append(ts)
	var mp_pr: Array = []
	for rv in mp_in.get("passive_relics", STARTER_RELICS):
		var rs := migrate_relic_id(str(rv))
		if (rs in clean_ur) and not (rs in mp_pr) and mp_pr.size() < 2:
			mp_pr.append(rs)
	var sel_build_id := str(prof.get("selected_build_id", mp_in.get("archetype_id", "GUILLOTINE_ACES")))
	var build_def := get_deck_build(sel_build_id)
	sel_build_id = str(build_def.get("id", "GUILLOTINE_ACES"))
	prof["selected_build_id"] = sel_build_id
	var clean_bankai: Array = []
	var raw_bc = prof.get("bankai_combo", build_def.get("default_bankai", []))
	if raw_bc is Array:
		for bk in raw_bc:
			var bks := str(bk).strip_edges()
			if bks != "" and not (bks in clean_bankai) and clean_bankai.size() < 4:
				clean_bankai.append(bks)
	if clean_bankai.size() < 4:
		for fb in build_def.get("default_bankai", ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E"]):
			var fbs := str(fb)
			if not (fbs in clean_bankai) and clean_bankai.size() < 4:
				clean_bankai.append(fbs)
	prof["bankai_combo"] = clean_bankai
	var mp_sw := str(mp_in.get("sword_skin", prof.get("equipped_sword", "SWORD_IRON")))
	if not (mp_sw in prof.get("unlocked_swords", ["SWORD_IRON"])):
		mp_sw = str(prof.get("equipped_sword", "SWORD_IRON"))
	prof["mp_loadout"] = {
		"archetype_id": sel_build_id,
		"power_cards": mp_pc,
		"table_relics": mp_tr,
		"passive_relics": mp_pr,
		"bankai_combo": clean_bankai.duplicate(),
		"sword_skin": mp_sw,
	}

	# Sanitize seen_unlock_tips as Array of unique non-empty Strings
	var raw_sut = prof.get("seen_unlock_tips", [])
	var clean_sut: Array = []
	if raw_sut is Array:
		for tip_v in raw_sut:
			var tid_s := str(tip_v).strip_edges()
			if tid_s != "" and not (tid_s in clean_sut):
				clean_sut.append(tid_s)
	prof["seen_unlock_tips"] = clean_sut

	# Sanitize saved_decks (up to 8 named deck presets for 1-click SP/MP switching)
	var raw_sd = prof.get("saved_decks", [])
	var clean_sd: Array = []
	if raw_sd is Array:
		for sd_v in raw_sd:
			if sd_v is Dictionary and clean_sd.size() < 8:
				var d := (sd_v as Dictionary).duplicate(true)
				var d_name := str(d.get("name", "Deck")).strip_edges()
				if d_name == "":
					d_name = "Custom Deck"
				d["name"] = d_name.substr(0, 28)
				if str(d.get("id", "")) == "":
					d["id"] = "DECK_%d" % (clean_sd.size() + 1)
				clean_sd.append(d)
	prof["saved_decks"] = clean_sd

	for exp_arr_k in ["unlocked_lore", "achievements", "campaign_events_seen", "completed_side_missions"]:
		var clean_earr: Array = []
		var raw_earr = prof.get(exp_arr_k, [])
		if raw_earr is Array:
			for ev_item in raw_earr:
				var es := str(ev_item).strip_edges()
				if es != "" and not (es in clean_earr):
					clean_earr.append(es)
		prof[exp_arr_k] = clean_earr

	var clean_titles: Array = ["TITLE_WANDERER"]
	var raw_titles = prof.get("unlocked_titles", [])
	if raw_titles is Array:
		for tv in raw_titles:
			var ts := str(tv).strip_edges()
			if ts != "" and not (ts in clean_titles):
				clean_titles.append(ts)
	prof["unlocked_titles"] = clean_titles
	var eq_title := str(prof.get("equipped_title", "TITLE_WANDERER")).strip_edges()
	if not (eq_title in clean_titles):
		eq_title = "TITLE_WANDERER"
	prof["equipped_title"] = eq_title

	var clean_rep := {
		"FAC_SOLAR_SCRIBES": 0,
		"FAC_IRON_CURIA": 0,
		"FAC_BOHEMIAN_GUILD": 0,
		"FAC_TEMPEST_BRETHREN": 0,
		"FAC_BLACK_LEDGER": 0,
	}
	var raw_rep = prof.get("faction_reputation", {})
	if raw_rep is Dictionary:
		for fk in clean_rep.keys():
			clean_rep[fk] = clampi(int(raw_rep.get(fk, 0)), -100, 100)
	prof["faction_reputation"] = clean_rep
	prof["campaign_act_vi_unlocked"] = bool(prof.get("campaign_act_vi_unlocked", false))
	prof["act_vi_epilogue_done"] = bool(prof.get("act_vi_epilogue_done", false))
	prof["act_vi_epilogue_choice"] = str(prof.get("act_vi_epilogue_choice", "")).strip_edges()
	prof["story_dawn_pts"] = maxi(0, int(prof.get("story_dawn_pts", 0)))
	prof["story_throne_pts"] = maxi(0, int(prof.get("story_throne_pts", 0)))
	prof["tutorial_skipped_by_user"] = bool(prof.get("tutorial_skipped_by_user", false))
	var clean_tl: Array = []
	var raw_tl = prof.get("completed_tutorial_lessons", [])
	if raw_tl is Array:
		for tlv in raw_tl:
			var tls := str(tlv).strip_edges()
			if tls != "" and not (tls in clean_tl):
				clean_tl.append(tls)
	prof["completed_tutorial_lessons"] = clean_tl
	if not (prof.get("npc_relations", {}) is Dictionary):
		prof["npc_relations"] = {}
	if not (prof.get("pending_contextual_events", []) is Array):
		prof["pending_contextual_events"] = []
	prof["mp_wins"] = maxi(0, int(prof.get("mp_wins", 0)))
	if not (prof.get("mp_friends", []) is Array):
		prof["mp_friends"] = []
	if not (prof.get("mp_bounties", {}) is Dictionary):
		prof["mp_bounties"] = {}
	if not (prof.get("npc_memory", {}) is Dictionary):
		prof["npc_memory"] = {}
	prof["player_uid"] = str(prof.get("player_uid", "")).strip_edges()

	prof.erase("prism_pts_bonus")
	return prof


static func save_named_deck(prof: Dictionary, deck_name: String, deck_id: String = "") -> Dictionary:
	sanitize_profile(prof)
	var decks: Array = prof.get("saved_decks", []).duplicate(true)
	var clean_name := deck_name.strip_edges()
	if clean_name == "":
		clean_name = "Tavern Build %d" % (decks.size() + 1)
	clean_name = clean_name.substr(0, 28)
	var mp_l: Dictionary = prof.get("mp_loadout", {})
	var target_id := deck_id.strip_edges()
	if target_id == "":
		target_id = "DECK_%d_%d" % [Time.get_unix_time_from_system(), decks.size() + 1]
	var entry := {
		"id": target_id,
		"name": clean_name,
		"build_id": str(prof.get("selected_build_id", "GUILLOTINE_ACES")),
		"power_cards": mp_l.get("power_cards", prof.get("custom_cards", [])).duplicate(),
		"active_relics": prof.get("active_relics", []).duplicate(),
		"table_relics": mp_l.get("table_relics", prof.get("table_relics", [])).duplicate(),
		"bankai_combo": prof.get("bankai_combo", []).duplicate(),
		"selected_deck": str(prof.get("selected_deck", "klasic")),
		"sword_skin": str(prof.get("equipped_sword", "SWORD_IRON")),
	}
	var replaced := false
	for i in range(decks.size()):
		if str((decks[i] as Dictionary).get("id", "")) == target_id:
			decks[i] = entry
			replaced = true
			break
	if not replaced:
		if decks.size() >= 8:
			decks.pop_front()
		decks.append(entry)
	prof["saved_decks"] = decks
	return entry


static func apply_saved_deck(prof: Dictionary, deck_id: String) -> bool:
	var decks: Array = prof.get("saved_decks", [])
	for d_v in decks:
		if d_v is Dictionary and str(d_v.get("id", "")) == deck_id:
			var d := d_v as Dictionary
			prof["selected_build_id"] = str(d.get("build_id", "GUILLOTINE_ACES"))
			prof["custom_cards"] = d.get("power_cards", []).duplicate()
			prof["active_relics"] = d.get("active_relics", []).duplicate()
			prof["table_relics"] = d.get("table_relics", []).duplicate()
			prof["bankai_combo"] = d.get("bankai_combo", []).duplicate()
			prof["selected_deck"] = str(d.get("selected_deck", "klasic"))
			prof["equipped_sword"] = str(d.get("sword_skin", "SWORD_IRON"))
			var mp_l: Dictionary = prof.get("mp_loadout", {}).duplicate(true)
			mp_l["archetype_id"] = prof["selected_build_id"]
			mp_l["power_cards"] = prof["custom_cards"].duplicate()
			mp_l["passive_relics"] = prof["active_relics"].duplicate()
			mp_l["table_relics"] = prof["table_relics"].duplicate()
			mp_l["bankai_combo"] = prof["bankai_combo"].duplicate()
			mp_l["sword_skin"] = prof["equipped_sword"]
			prof["mp_loadout"] = mp_l
			sanitize_profile(prof)
			return true
	return false


static func delete_saved_deck(prof: Dictionary, deck_id: String) -> void:
	var decks: Array = prof.get("saved_decks", [])
	var next_decks: Array = []
	for d_v in decks:
		if d_v is Dictionary and str(d_v.get("id", "")) != deck_id:
			next_decks.append(d_v)
	prof["saved_decks"] = next_decks

static func load_profile() -> Dictionary:
	var prof := get_default_profile()
	var cfg := SaveStore.load_config_safe(PROFILE_PATH, PROFILE_BACKUP_PATH, "run")
	if cfg == null or not cfg.has_section("run"):
		return sanitize_profile(prof)
	prof["save_schema_version"] = int(cfg.get_value("run", "save_schema_version", 1))
	prof["gold"] = int(cfg.get_value("run", "gold", prof["gold"]))
	var diff_v := str(cfg.get_value("run", "campaign_difficulty", prof["campaign_difficulty"]))
	prof["campaign_difficulty"] = diff_v if (diff_v in ["traveler", "classic", "master"]) else "traveler"
	prof["retry_blessing"] = clampi(int(cfg.get_value("run", "retry_blessing", 0)), 0, 3)
	prof["ascension"] = clampi(int(cfg.get_value("run", "ascension", 1)), 1, MAX_ASCENSION)
	prof["highest_ascension"] = clampi(int(cfg.get_value("run", "highest_ascension", prof["ascension"])), 1, MAX_ASCENSION)
	prof["total_wins"] = int(cfg.get_value("run", "total_wins", 0))
	prof["best_slam"] = int(cfg.get_value("run", "best_slam", 0))
	prof["shop_rerolls"] = int(cfg.get_value("run", "shop_rerolls", 0))
	prof["endless_unlocked"] = bool(cfg.get_value("run", "endless_unlocked", false))
	prof["endless_ante"] = maxi(0, int(cfg.get_value("run", "endless_ante", 0)))
	prof["endless_best_ante"] = maxi(0, int(cfg.get_value("run", "endless_best_ante", 0)))
	prof["endless_best_combo"] = maxi(1, int(cfg.get_value("run", "endless_best_combo", 1)))
	prof["shop_discount_pct"] = clampi(int(cfg.get_value("run", "shop_discount_pct", 0)), 0, 50)
	prof["hand_sort_mode"] = str(cfg.get_value("run", "hand_sort_mode", "rank"))
	prof["battle_speed_mult"] = clampf(float(cfg.get_value("run", "battle_speed_mult", 1.0)), 1.0, 2.0)
	prof["large_text_mode"] = bool(cfg.get_value("run", "large_text_mode", false))
	prof["colorblind_suits"] = bool(cfg.get_value("run", "colorblind_suits", false))
	var cs_map = cfg.get_value("run", "city_stars", {})
	if cs_map is Dictionary:
		prof["city_stars"] = cs_map
	var inf_map = cfg.get_value("deck", "card_infusions", {})
	if inf_map is Dictionary:
		prof["card_infusions"] = inf_map
	prof["endless_ante"] = maxi(0, int(cfg.get_value("run", "endless_ante", 0)))
	var es = cfg.get_value("run", "era_stage", prof["era_stage"])
	if es is Dictionary:
		prof["era_stage"] = es
	var ec = cfg.get_value("run", "era_cleared", prof["era_cleared"])
	if ec is Dictionary:
		prof["era_cleared"] = ec
	var cc = cfg.get_value("deck", "custom_cards", prof["custom_cards"])
	if cc is Array:
		prof["custom_cards"] = cc
	var ar = cfg.get_value("deck", "active_relics", prof["active_relics"])
	if ar is Array:
		prof["active_relics"] = ar
	var tr_saved = cfg.get_value("deck", "table_relics", prof["table_relics"])
	if tr_saved is Array:
		prof["table_relics"] = tr_saved
	var ce = cfg.get_value("deck", "card_editions", prof["card_editions"])
	if ce is Dictionary:
		var norm_ce: Dictionary = {}
		for ck in ce.keys():
			norm_ce[ck] = normalize_card_class(str(ce[ck]))
		prof["card_editions"] = norm_ce
	var rc = cfg.get_value("sculpt", "removed_cards", prof["removed_cards"])
	if rc is Array:
		prof["removed_cards"] = rc
	var ac = cfg.get_value("sculpt", "added_cards", prof["added_cards"])
	if ac is Array:
		prof["added_cards"] = ac
	var so = cfg.get_value("sculpt", "suit_overrides", prof["suit_overrides"])
	if so is Dictionary:
		prof["suit_overrides"] = so
	var rs = cfg.get_value("sculpt", "relic_scales", prof["relic_scales"])
	if rs is Dictionary:
		var merged_rs: Dictionary = prof["relic_scales"].duplicate()
		for k in rs.keys():
			merged_rs[k] = rs[k]
		prof["relic_scales"] = merged_rs
	var us = cfg.get_value("gear", "unlocked_swords", prof["unlocked_swords"])
	if us is Array and not us.is_empty():
		prof["unlocked_swords"] = us
	var eqs = cfg.get_value("gear", "equipped_sword", prof["equipped_sword"])
	if eqs is String and str(eqs) != "":
		prof["equipped_sword"] = eqs
	var uc = cfg.get_value("collection", "unlocked_cards", prof["unlocked_cards"])
	if uc is Array and not uc.is_empty():
		prof["unlocked_cards"] = uc
	var sut = cfg.get_value("collection", "seen_unlock_tips", prof["seen_unlock_tips"])
	if sut is Array:
		prof["seen_unlock_tips"] = sut
	var br_saved = cfg.get_value("run", "broken_relics", prof["broken_relics"])
	if br_saved is Array:
		prof["broken_relics"] = br_saved

	var has_meta_pc := cfg.has_section_key("meta", "unlocked_power_cards")
	var has_meta_rel := cfg.has_section_key("meta", "unlocked_relics")
	var has_meta_trel := cfg.has_section_key("meta", "unlocked_table_relics")
	if has_meta_pc:
		var mpc = cfg.get_value("meta", "unlocked_power_cards", prof["unlocked_power_cards"])
		if mpc is Array:
			prof["unlocked_power_cards"] = mpc
	if has_meta_rel:
		var mr = cfg.get_value("meta", "unlocked_relics", prof["unlocked_relics"])
		if mr is Array:
			prof["unlocked_relics"] = mr
	if has_meta_trel:
		var mtr = cfg.get_value("meta", "unlocked_table_relics", prof["unlocked_table_relics"])
		if mtr is Array:
			prof["unlocked_table_relics"] = mtr
	if cfg.has_section_key("meta", "mp_loadout"):
		var mpl = cfg.get_value("meta", "mp_loadout", prof["mp_loadout"])
		if mpl is Dictionary:
			prof["mp_loadout"] = mpl
	if cfg.has_section_key("deck", "selected_build_id"):
		prof["selected_build_id"] = str(cfg.get_value("deck", "selected_build_id", "GUILLOTINE_ACES"))
	if cfg.has_section_key("deck", "bankai_combo"):
		var bc_saved = cfg.get_value("deck", "bankai_combo", prof["bankai_combo"])
		if bc_saved is Array:
			prof["bankai_combo"] = bc_saved
	if cfg.has_section_key("deck", "saved_decks"):
		var sd_saved = cfg.get_value("deck", "saved_decks", [])
		if sd_saved is Array:
			prof["saved_decks"] = sd_saved
	if cfg.has_section("story"):
		for sk in ["seen_comics", "completed_micro_tutorials", "codex_unlocked", "ending_unlocked", "secret_pages_found"]:
			var sv_arr = cfg.get_value("story", sk, prof[sk])
			if sv_arr is Array:
				prof[sk] = sv_arr
		if cfg.has_section_key("story", "secret_agartha_revealed"):
			prof["secret_agartha_revealed"] = bool(cfg.get_value("story", "secret_agartha_revealed", false))
		var sv_ch = cfg.get_value("story", "story_choices", prof["story_choices"])
		if sv_ch is Dictionary:
			prof["story_choices"] = sv_ch
		var sc_ver := int(cfg.get_value("story", "story_comic_version", 0))
		if sc_ver < 216:
			# Recover once from pre-v0.216 profiles so all campaign story comics play cleanly
			prof["seen_comics"] = []
		prof["story_comic_version"] = 216
		var co_ver := int(cfg.get_value("story", "campaign_overhaul_version", 0))
		if co_ver < 220:
			var es_clamp: Dictionary = prof.get("era_stage", {})
			for eid in ALL_PLAYABLE_ERAS:
				es_clamp[eid] = clampi(int(es_clamp.get(eid, 0)), 0, 3)
			prof["era_stage"] = es_clamp
		prof["campaign_overhaul_version"] = 220
		var ca_ver := int(cfg.get_value("story", "campaign_atlas_version", 0))
		if cfg.has_section("campaign_atlas"):
			ca_ver = maxi(ca_ver, int(cfg.get_value("campaign_atlas", "version", 0)))
			var raw_eei_cfg = cfg.get_value("campaign_atlas", "era_encounter_idx", prof["era_encounter_idx"])
			if raw_eei_cfg is Dictionary:
				prof["era_encounter_idx"] = raw_eei_cfg
			var raw_comp_cfg = cfg.get_value("campaign_atlas", "completed_encounters", prof["completed_encounters"])
			if raw_comp_cfg is Dictionary:
				prof["completed_encounters"] = raw_comp_cfg
			var raw_estars_cfg = cfg.get_value("campaign_atlas", "encounter_stars", prof["encounter_stars"])
			if raw_estars_cfg is Dictionary:
				prof["encounter_stars"] = raw_estars_cfg
			var raw_rr_cfg = cfg.get_value("campaign_atlas", "revealed_routes", prof["revealed_routes"])
			if raw_rr_cfg is Array:
				prof["revealed_routes"] = raw_rr_cfg
			var raw_ve_cfg = cfg.get_value("campaign_atlas", "visited_eras", prof["visited_eras"])
			if raw_ve_cfg is Array:
				prof["visited_eras"] = raw_ve_cfg
		if ca_ver < 250:
			# Lossless migration from legacy 4-stop era_stage / era_cleared into 50-encounter atlas
			var leg_ec: Dictionary = prof.get("era_cleared", {}) if prof.get("era_cleared", {}) is Dictionary else {}
			var leg_es: Dictionary = prof.get("era_stage", {}) if prof.get("era_stage", {}) is Dictionary else {}
			var mig_eei := {}
			var mig_comp := {}
			for eid in ALL_PLAYABLE_ERAS:
				var max_idx := _max_encounter_idx_for_era(eid)
				if bool(leg_ec.get(eid, false)):
					mig_eei[eid] = max_idx
					var full_arr: Array = []
					for fi in range(max_idx + 1):
						full_arr.append(fi)
					mig_comp[eid] = full_arr
				else:
					var st_v := clampi(int(leg_es.get(eid, 0)), 0, 3)
					var enc_cur := mini(max_idx, st_v * 3)
					mig_eei[eid] = enc_cur
					var comp_arr: Array = []
					for ci in range(enc_cur):
						comp_arr.append(ci)
					mig_comp[eid] = comp_arr
			prof["era_encounter_idx"] = mig_eei
			prof["completed_encounters"] = mig_comp
		prof["campaign_atlas_version"] = 250
		prof["deck_builder_tutorial_done"] = bool(cfg.get_value("story", "deck_builder_tutorial_done", false))
		var tl_saved = cfg.get_value("story", "completed_tutorial_lessons", prof["completed_tutorial_lessons"])
		if tl_saved is Array:
			prof["completed_tutorial_lessons"] = tl_saved
		prof["tutorial_skipped_by_user"] = bool(cfg.get_value("story", "tutorial_skipped_by_user", false))
		prof["story_dawn_pts"] = int(cfg.get_value("story", "story_dawn_pts", 0))
		prof["story_throne_pts"] = int(cfg.get_value("story", "story_throne_pts", 0))
		prof["act_vi_epilogue_done"] = bool(cfg.get_value("story", "act_vi_epilogue_done", false))
		prof["act_vi_epilogue_choice"] = str(cfg.get_value("story", "act_vi_epilogue_choice", ""))
	else:
		prof["story_comic_version"] = 216
		prof["campaign_overhaul_version"] = 220
		prof["deck_builder_tutorial_done"] = false
		prof["completed_tutorial_lessons"] = []
		prof["tutorial_skipped_by_user"] = false
		prof["story_dawn_pts"] = 0
		prof["story_throne_pts"] = 0
		prof["act_vi_epilogue_done"] = false
		prof["act_vi_epilogue_choice"] = ""

	# Legacy save migration: preserve existing owned cards/relics & grant ladder unlocks for already-cleared eras
	if not has_meta_pc or not has_meta_rel or not has_meta_trel:
		for pid_v in prof.get("custom_cards", []):
			unlock_power_card(prof, str(pid_v))
		for ucid_v in prof.get("unlocked_cards", []):
			var ucid := str(ucid_v)
			if ucid.begins_with("SPEC_"):
				unlock_power_card(prof, ucid)
		for rid_v in prof.get("active_relics", []):
			unlock_relic(prof, str(rid_v))
		for tid_v in prof.get("table_relics", []):
			unlock_table_relic(prof, str(tid_v))
		var ec_map: Dictionary = prof.get("era_cleared", {})
		var es_map: Dictionary = prof.get("era_stage", {})
		for eid in ALL_PLAYABLE_ERAS:
			var cleared_cnt := 4 if bool(ec_map.get(eid, false)) else clampi(int(es_map.get(eid, 0)), 0, 4)
			for st_i in range(cleared_cnt):
				claim_stage_unlocks(prof, eid, st_i, false)

	if cfg.has_section("expansion"):
		for exp_k in ["unlocked_lore", "achievements", "unlocked_titles", "campaign_events_seen", "completed_side_missions", "mp_friends"]:
			var ev_val = cfg.get_value("expansion", exp_k, prof[exp_k])
			if ev_val is Array:
				prof[exp_k] = ev_val
		var rep_val = cfg.get_value("expansion", "faction_reputation", prof["faction_reputation"])
		if rep_val is Dictionary:
			prof["faction_reputation"] = rep_val
		var bnt_val = cfg.get_value("expansion", "mp_bounties", prof["mp_bounties"])
		if bnt_val is Dictionary:
			prof["mp_bounties"] = bnt_val
		var mem_val = cfg.get_value("expansion", "npc_memory", prof["npc_memory"])
		if mem_val is Dictionary:
			prof["npc_memory"] = mem_val
		var rels_val = cfg.get_value("expansion", "npc_relations", prof["npc_relations"])
		if rels_val is Dictionary:
			prof["npc_relations"] = rels_val
		var pend_ev_val = cfg.get_value("expansion", "pending_contextual_events", prof["pending_contextual_events"])
		if pend_ev_val is Array:
			prof["pending_contextual_events"] = pend_ev_val
		prof["equipped_title"] = str(cfg.get_value("expansion", "equipped_title", "TITLE_WANDERER"))
		prof["campaign_act_vi_unlocked"] = bool(cfg.get_value("expansion", "campaign_act_vi_unlocked", false))
		prof["mp_wins"] = int(cfg.get_value("expansion", "mp_wins", 0))
		prof["battles_since_tavern_event"] = maxi(0, int(cfg.get_value("expansion", "battles_since_tavern_event", 0)))
		prof["player_uid"] = str(cfg.get_value("expansion", "player_uid", ""))

	return sanitize_profile(prof)

static func reset_profile() -> Dictionary:
	if SaveStore.file_exists(PROFILE_PATH):
		SaveStore.copy_file(PROFILE_PATH, PROFILE_RESET_BACKUP_PATH)
		SaveStore.remove_file(PROFILE_PATH)
	SaveStore.remove_file(PROFILE_BACKUP_PATH)
	var mid_p := "user://lialo_mid_battle.json"
	SaveStore.remove_file(mid_p)
	SaveStore.remove_file(mid_p + ".bak")
	var fresh := get_default_profile()
	save_profile(fresh)
	return fresh


static func save_profile(prof: Dictionary) -> void:
	sanitize_profile(prof)
	var cfg := ConfigFile.new()
	cfg.set_value("run", "save_schema_version", SAVE_SCHEMA_VERSION)
	cfg.set_value("run", "gold", int(prof.get("gold", 200)))
	cfg.set_value("run", "campaign_difficulty", str(prof.get("campaign_difficulty", "traveler")))
	cfg.set_value("run", "retry_blessing", clampi(int(prof.get("retry_blessing", 0)), 0, 3))
	cfg.set_value("run", "ascension", clampi(int(prof.get("ascension", 1)), 1, MAX_ASCENSION))
	cfg.set_value("run", "highest_ascension", clampi(int(prof.get("highest_ascension", prof.get("ascension", 1))), 1, MAX_ASCENSION))
	cfg.set_value("run", "total_wins", int(prof.get("total_wins", 0)))
	cfg.set_value("run", "best_slam", int(prof.get("best_slam", 0)))
	cfg.set_value("run", "shop_rerolls", int(prof.get("shop_rerolls", 0)))
	cfg.set_value("run", "endless_unlocked", bool(prof.get("endless_unlocked", false)))
	cfg.set_value("run", "endless_ante", maxi(0, int(prof.get("endless_ante", 0))))
	cfg.set_value("run", "endless_best_ante", maxi(0, int(prof.get("endless_best_ante", 0))))
	cfg.set_value("run", "endless_best_combo", maxi(1, int(prof.get("endless_best_combo", 1))))
	cfg.set_value("run", "shop_discount_pct", clampi(int(prof.get("shop_discount_pct", 0)), 0, 50))
	cfg.set_value("run", "hand_sort_mode", str(prof.get("hand_sort_mode", "rank")))
	cfg.set_value("run", "battle_speed_mult", clampf(float(prof.get("battle_speed_mult", 1.0)), 1.0, 2.0))
	cfg.set_value("run", "large_text_mode", bool(prof.get("large_text_mode", false)))
	cfg.set_value("run", "colorblind_suits", bool(prof.get("colorblind_suits", false)))
	cfg.set_value("run", "city_stars", prof.get("city_stars", {}))
	cfg.set_value("run", "era_stage", prof.get("era_stage", {}))
	cfg.set_value("run", "era_cleared", prof.get("era_cleared", {}))
	cfg.set_value("run", "broken_relics", prof.get("broken_relics", []))
	cfg.set_value("deck", "custom_cards", prof.get("custom_cards", []))
	cfg.set_value("deck", "active_relics", prof.get("active_relics", []))
	cfg.set_value("deck", "table_relics", prof.get("table_relics", []))
	cfg.set_value("deck", "card_editions", prof.get("card_editions", {}))
	cfg.set_value("deck", "card_infusions", prof.get("card_infusions", {}))
	cfg.set_value("deck", "selected_build_id", str(prof.get("selected_build_id", "GUILLOTINE_ACES")))
	cfg.set_value("deck", "bankai_combo", prof.get("bankai_combo", []))
	cfg.set_value("deck", "saved_decks", prof.get("saved_decks", []))
	cfg.set_value("sculpt", "removed_cards", prof.get("removed_cards", []))
	cfg.set_value("sculpt", "added_cards", prof.get("added_cards", []))
	cfg.set_value("sculpt", "suit_overrides", prof.get("suit_overrides", {}))
	cfg.set_value("sculpt", "relic_scales", prof.get("relic_scales", {}))
	cfg.set_value("gear", "unlocked_swords", prof.get("unlocked_swords", ["SWORD_IRON"]))
	cfg.set_value("gear", "equipped_sword", str(prof.get("equipped_sword", "SWORD_IRON")))
	cfg.set_value("collection", "unlocked_cards", prof.get("unlocked_cards", DEFAULT_UNLOCKED_CARDS))
	cfg.set_value("collection", "seen_unlock_tips", prof.get("seen_unlock_tips", []))
	cfg.set_value("meta", "unlocked_power_cards", prof.get("unlocked_power_cards", STARTER_POWER_CARDS))
	cfg.set_value("meta", "unlocked_relics", prof.get("unlocked_relics", STARTER_RELICS))
	cfg.set_value("meta", "unlocked_table_relics", prof.get("unlocked_table_relics", STARTER_TABLE_RELICS))
	cfg.set_value("meta", "mp_loadout", prof.get("mp_loadout", {}))
	cfg.set_value("story", "seen_comics", prof.get("seen_comics", []))
	cfg.set_value("story", "story_comic_version", int(prof.get("story_comic_version", 216)))
	cfg.set_value("story", "campaign_overhaul_version", int(prof.get("campaign_overhaul_version", 220)))
	cfg.set_value("story", "campaign_atlas_version", int(prof.get("campaign_atlas_version", 250)))
	cfg.set_value("campaign_atlas", "version", 250)
	cfg.set_value("campaign_atlas", "era_encounter_idx", prof.get("era_encounter_idx", {}))
	cfg.set_value("campaign_atlas", "completed_encounters", prof.get("completed_encounters", {}))
	cfg.set_value("campaign_atlas", "encounter_stars", prof.get("encounter_stars", {}))
	cfg.set_value("campaign_atlas", "revealed_routes", prof.get("revealed_routes", []))
	cfg.set_value("campaign_atlas", "visited_eras", prof.get("visited_eras", ["antika"]))
	cfg.set_value("story", "deck_builder_tutorial_done", bool(prof.get("deck_builder_tutorial_done", false)))
	cfg.set_value("story", "completed_tutorial_lessons", prof.get("completed_tutorial_lessons", []))
	cfg.set_value("story", "tutorial_skipped_by_user", bool(prof.get("tutorial_skipped_by_user", false)))
	cfg.set_value("story", "story_dawn_pts", int(prof.get("story_dawn_pts", 0)))
	cfg.set_value("story", "story_throne_pts", int(prof.get("story_throne_pts", 0)))
	cfg.set_value("story", "act_vi_epilogue_done", bool(prof.get("act_vi_epilogue_done", false)))
	cfg.set_value("story", "act_vi_epilogue_choice", str(prof.get("act_vi_epilogue_choice", "")))
	cfg.set_value("story", "completed_micro_tutorials", prof.get("completed_micro_tutorials", []))
	cfg.set_value("story", "story_choices", prof.get("story_choices", {}))
	cfg.set_value("story", "codex_unlocked", prof.get("codex_unlocked", []))
	cfg.set_value("story", "ending_unlocked", prof.get("ending_unlocked", []))
	cfg.set_value("story", "secret_pages_found", prof.get("secret_pages_found", []))
	cfg.set_value("story", "secret_agartha_revealed", bool(prof.get("secret_agartha_revealed", false)))
	cfg.set_value("expansion", "unlocked_lore", prof.get("unlocked_lore", []))
	cfg.set_value("expansion", "faction_reputation", prof.get("faction_reputation", {}))
	cfg.set_value("expansion", "achievements", prof.get("achievements", []))
	cfg.set_value("expansion", "unlocked_titles", prof.get("unlocked_titles", ["TITLE_WANDERER"]))
	cfg.set_value("expansion", "equipped_title", str(prof.get("equipped_title", "TITLE_WANDERER")))
	cfg.set_value("expansion", "campaign_events_seen", prof.get("campaign_events_seen", []))
	cfg.set_value("expansion", "completed_side_missions", prof.get("completed_side_missions", []))
	cfg.set_value("expansion", "campaign_act_vi_unlocked", bool(prof.get("campaign_act_vi_unlocked", false)))
	cfg.set_value("expansion", "mp_friends", prof.get("mp_friends", []))
	cfg.set_value("expansion", "mp_bounties", prof.get("mp_bounties", {}))
	cfg.set_value("expansion", "mp_wins", int(prof.get("mp_wins", 0)))
	cfg.set_value("expansion", "battles_since_tavern_event", maxi(0, int(prof.get("battles_since_tavern_event", 0))))
	cfg.set_value("expansion", "npc_memory", prof.get("npc_memory", {}))
	cfg.set_value("expansion", "npc_relations", prof.get("npc_relations", {}))
	cfg.set_value("expansion", "pending_contextual_events", prof.get("pending_contextual_events", []))
	cfg.set_value("expansion", "player_uid", str(prof.get("player_uid", "")))
	SaveStore.save_config_atomic(PROFILE_PATH, cfg, PROFILE_BACKUP_PATH)

static func generate_shop_offers(_prof: Dictionary, lang: String = "en") -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var max_era := mini(ERA_ORDER.size() - 1, get_reached_era_index(_prof) + 1)

	# 1 Power Card gated by reached_era + 1 (Mythic Era cards only appear in shop once Boss-unlocked)
	var pool_pc: Array[Dictionary] = []
	for pc_raw in POWER_CARDS:
		var pid := str(pc_raw.get("id", ""))
		if bool(pc_raw.get("is_era_mythic", false)) and not is_power_card_unlocked(_prof, pid):
			continue
		if not (pid in ARCHIVED_CARD_IDS) and get_item_era_index(pid) <= max_era:
			pool_pc.append(pc_raw)
	if pool_pc.is_empty():
		for pc_raw in POWER_CARDS:
			var pid_fb := str(pc_raw.get("id", ""))
			if bool(pc_raw.get("is_era_mythic", false)) and not is_power_card_unlocked(_prof, pid_fb):
				continue
			if not (pid_fb in ARCHIVED_CARD_IDS):
				pool_pc.append(pc_raw)
	pool_pc.shuffle()
	var pc0 := get_power_card_loc(str(pool_pc[0]["id"]), lang)
	offers.append({
		"kind": "power_card",
		"id": pc0["id"],
		"title": pc0["name"],
		"sub": pc0["power_line"],
		"desc": pc0["desc"],
		"cost": int(pc0["cost"]),
		"col": pc0["accent"],
		"bought": false,
	})

	# 1 Buyable Active Tabletop Relic (prioritize unowned relics up to reached_era + 1)
	var owned_tr: Array = _prof.get("table_relics", [])
	var pool_tr: Array[Dictionary] = []
	for tr_raw in TABLE_RELICS:
		var tid := str(tr_raw["id"])
		if not (tid in owned_tr) and get_item_era_index(tid) <= max_era:
			pool_tr.append(tr_raw)
	if pool_tr.is_empty():
		for tr_raw in TABLE_RELICS:
			if get_item_era_index(str(tr_raw["id"])) <= max_era:
				pool_tr.append(tr_raw)
	if pool_tr.is_empty():
		for tr_raw in TABLE_RELICS:
			pool_tr.append(tr_raw)
	pool_tr.shuffle()
	var tr0 := get_table_relic_loc(str(pool_tr[0]["id"]), lang)
	offers.append({
		"kind": "table_relic",
		"id": tr0["id"],
		"title": tr_loc(lang, "Tabletop Relic: ", "Relikvie na stůl: ") + str(tr0["name"]),
		"sub": tr0["short"],
		"desc": tr0["desc"],
		"cost": int(tr0["cost"]),
		"col": tr0["col"],
		"bought": false,
	})

	# 1 Passive Relic offer gated by reached_era + 1 (or Blacksmith Repair if any relic is broken!)
	var broken_arr: Array = _prof.get("broken_relics", [])
	if not broken_arr.is_empty():
		var rep_cost := mini(45, 16 * broken_arr.size())
		offers.append({
			"kind": "repair_relic",
			"id": "BLACKSMITH_REPAIR",
			"title": tr_loc(lang, "Blacksmith: Repair Relics (%d)", "Kovář: Opravit relikvie (%d)") % broken_arr.size(),
			"sub": tr_loc(lang, "Restores Shattered Relics", "Obnoví rozbité relikvie"),
			"desc": tr_loc(lang, "Reforges all %d shattered relic(s) to full 3/3 durability and restores passive effects.", "Opraví všechny rozbité relikvie (%d) na plnou výdrž 3/3 a obnoví jejich pasivní efekty.") % broken_arr.size(),
			"cost": rep_cost,
			"col": Color(1.0, 0.56, 0.22),
			"bought": false,
		})
	else:
		var owned_rel: Array = _prof.get("active_relics", [])
		var pool_rel: Array[Dictionary] = []
		for rel_raw in get_visible_relics():
			var rid := str(rel_raw.get("id", ""))
			if not (rid in owned_rel) and get_item_era_index(rid) <= max_era:
				pool_rel.append(rel_raw)
		if not pool_rel.is_empty():
			pool_rel.shuffle()
			var r0 := get_relic_loc(str(pool_rel[0]["id"]), lang)
			offers.append({
				"kind": "relic",
				"id": r0["id"],
				"title": tr_loc(lang, "Passive Relic: ", "Relikvie: ") + str(r0["name"]),
				"sub": r0["category"],
				"desc": r0["desc"],
				"cost": int(r0["cost"]),
				"col": r0["col"],
				"bought": false,
			})

	var sculpt_infusions: Array[Dictionary] = []
	var sculpt_utils: Array[Dictionary] = []
	for alc in ALCHEMY_ITEMS:
		if str(alc["action"]) == "infuse":
			sculpt_infusions.append(alc)
		else:
			sculpt_utils.append(alc)
	sculpt_infusions.shuffle()
	sculpt_utils.shuffle()
	for alc_raw in [sculpt_infusions[0], sculpt_utils[0]]:
		var alc := get_alchemy_item_loc(str(alc_raw["id"]), lang)
		offers.append({
			"kind": "alchemy",
			"id": alc["id"],
			"action": alc["action"],
			"edition": str(alc.get("edition", "")),
			"title": tr_loc(lang, "Card Upgrade: ", "Vylepšení: ") + str(alc["name"]),
			"sub": alc["sub"],
			"desc": alc["desc"],
			"cost": int(alc["cost"]),
			"col": alc["col"],
			"bought": false,
		})
	var disc_pct := clampi(int(_prof.get("shop_discount_pct", 0)), 0, 50)
	var fac_mods := CodexData.get_faction_gameplay_modifiers(_prof, str(_prof.get("current_era", "stredovek")))
	var fac_mult := float(fac_mods.get("shop_cost_mult", 1.0))
	var visible_offers: Array[Dictionary] = []
	for off in offers:
		var oid := str(off.get("id", ""))
		if (oid in ARCHIVED_CARD_IDS) or (oid in ARCHIVED_RELIC_IDS) or is_relic_hidden(oid):
			continue
		if off.has("cost"):
			var raw_cost := float(off["cost"])
			var adj_cost := raw_cost * (1.0 - float(disc_pct) / 100.0) * fac_mult
			if disc_pct > 0 or not is_equal_approx(fac_mult, 1.0):
				off["cost"] = maxi(5, int(round(adj_cost)))
			if disc_pct > 0:
				off["discount_pct"] = disc_pct
			if not is_equal_approx(fac_mult, 1.0):
				off["faction_price_mult"] = fac_mult
		visible_offers.append(off)
	return visible_offers


const ASCENSION_SEALS := [
	{"level": 1, "name": "Seal I — Apprentice", "name_cs": "Pečeť I — Učedník", "desc": "Standard Campaign balance.", "desc_cs": "Standardní rovnováha kampaně."},
	{"level": 2, "name": "Seal II — Iron Tithe", "name_cs": "Pečeť II — Železný desátek", "desc": "Higher target scores & +20% Gold rewards.", "desc_cs": "Vyšší bodové cíle & +20 % zlaťáků."},
	{"level": 3, "name": "Seal III — Dark Ink", "name_cs": "Pečeť III — Temný inkoust", "desc": "Bosses strike harder; +40% Gold & Rune drop boost.", "desc_cs": "Bosové útočí tvrději; +40 % zlata a run."},
	{"level": 4, "name": "Seal IV — Blood Oath", "name_cs": "Pečeť IV — Krvavá přísaha", "desc": "Extreme tactical duels & +60% rewards.", "desc_cs": "Extrémní taktické duely a +60 % odměn."},
	{"level": 5, "name": "Seal V — Eternal Downpour", "name_cs": "Pečeť V — Věčný liják", "desc": "Supreme difficulty for built decks (+80% Gold).", "desc_cs": "Nejvyšší zkouška pro vyladěné balíčky (+80 % zlata)."},
]


static func get_ascension_seal_info(level: int, lang: String = "en") -> Dictionary:
	var idx := clampi(level - 1, 0, ASCENSION_SEALS.size() - 1)
	var d: Dictionary = ASCENSION_SEALS[idx].duplicate()
	d["name"] = LialoI18n.tr_field(d, "name", "name_cs", lang)
	d["desc"] = LialoI18n.tr_field(d, "desc", "desc_cs", lang)
	return d


static func get_card_infusion(prof: Dictionary, card_key: String) -> String:
	var m = prof.get("card_infusions", {})
	if m is Dictionary:
		return str((m as Dictionary).get(card_key, ""))
	return ""


static func set_card_infusion(prof: Dictionary, card_key: String, inf_id: String) -> void:
	var m: Dictionary = prof.get("card_infusions", {}) if (prof.get("card_infusions", {}) is Dictionary) else {}
	if inf_id == "":
		m.erase(card_key)
	else:
		m[card_key] = inf_id
	prof["card_infusions"] = m
