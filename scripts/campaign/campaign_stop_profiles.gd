class_name CampaignStopProfiles
extends RefCounted
## LIALO v0.4.2 — Per-Stop Campaign World Identity Profiles.
## Gives every main campaign stop (5 Eras x 4 Stages = 20 Stops) distinct rule twists,
## tactical hints, atmospheric palettes, and post-victory rewards without breaking
## legacy Catalog.ERA_STAGES backward compatibility.

const STOP_PROFILES := {
	# ERA 1: ANTIKA (Ancient Egypt)
	"antika:0": {
		"subtitle_en": "Rock-Cut Threshold of the Nile",
		"subtitle_cs": "Skalní práh na břehu Nilu",
		"encounter_rule": "NILE_FLOOD_CYCLE",
		"npc_personality": "NEARSIGHTED_SCRIBE",
		"env_preset": "antika_sandstone",
		"hint_en": "Time Hearts/Leaves on odd rounds and Bells on even rounds for Nile wealth.",
		"hint_cs": "Hraj Srdce/Zelené v lichých kolech a Kule v sudých pro dar Nilu.",
	},
	"antika:1": {
		"subtitle_en": "Pillared Hypostyle Ledger Hall",
		"subtitle_cs": "Sloupová síň chrámových počtů",
		"encounter_rule": "PAPYRUS_AUCTION",
		"npc_personality": "UNINVITED_TAXMAN",
		"env_preset": "antika_karnak",
		"hint_en": "Bells mint extra Florins; avoid unnecessary deck draws under the 4 Fl scroll toll.",
		"hint_cs": "Kule sypou zlaťáky; šetři lízáním kvůli dani 4 Fl za svitek.",
	},
	"antika:2": {
		"subtitle_en": "Pharos Sunken Scriptorium",
		"subtitle_cs": "Zatopené skriptorium u Faru",
		"encounter_rule": "SCRIBES_MARGINALIA",
		"npc_personality": "ALCHEMIST_SAVANT",
		"env_preset": "antika_alexandria",
		"hint_en": "Strike with each round's Illuminated Rank (7/9/10/D/K) for x1.35 ink surge.",
		"hint_cs": "Udeř zlacenou hodnotou kola (7/9/10/D/K) pro sílu x1,35.",
	},
	"antika:3": {
		"subtitle_en": "First Seal Sanctum — Pharaoh's Vault",
		"subtitle_cs": "Svatyně První pečeti — Faraonova hrobka",
		"encounter_rule": "",
		"npc_personality": "",
		"env_preset": "antika_vault",
		"hint_en": "Solar Monarch: brace for double penalty chains and Gilded Seals.",
		"hint_cs": "Sluneční král: připrav se na dvojité tresty a zlaté pečetě.",
	},

	# ERA 2: RIM (Imperial Rome)
	"rim:0": {
		"subtitle_en": "Golden Horn Harbor Customs",
		"subtitle_cs": "Celní přístav Zlatého rohu",
		"encounter_rule": "BOSPORUS_TOLL",
		"npc_personality": "BUREAUCRAT_FILIBUSTER",
		"env_preset": "rim_bosporus",
		"hint_en": "Rotate suits every turn to collect +6 Fl & +18 pts customs rebates.",
		"hint_cs": "Střídej barvy každý tah a inkasuj slevu +6 Fl a +18 bodů.",
	},
	"rim:1": {
		"subtitle_en": "Ludus Training Pit",
		"subtitle_cs": "Gladiátorská aréna v Capui",
		"encounter_rule": "",
		"npc_personality": "",
		"env_preset": "rim_arena",
		"hint_en": "Blood-sand attrition: Gladiator Bleed burns 1 HP whenever Hearts strike.",
		"hint_cs": "Aréna krve: gladiátorské krvácení ubírá 1 HP při zásahu.",
	},
	"rim:2": {
		"subtitle_en": "Trembling Ash Terrace of Vesuvius",
		"subtitle_cs": "Chvějící se terasa pod Vesuvem",
		"encounter_rule": "ASH_COUNTDOWN",
		"npc_personality": "BUREAUCRAT_FILIBUSTER",
		"env_preset": "rim_pompeii",
		"hint_en": "Break Senator Vexillus's shields fast—Round 5+ erupts with 2 HP hearth damage!",
		"hint_cs": "Proraz Vexillovy štíty rychle — od 5. kola pálí popel oba stoly za 2 HP!",
	},
	"rim:3": {
		"subtitle_en": "Second Seal Forum — Curia Alba",
		"subtitle_cs": "Fórum Druhé pečeti — Curia Alba",
		"encounter_rule": "",
		"npc_personality": "",
		"env_preset": "rim_curia",
		"hint_en": "Julius Caesar seals wild Queens in Phase 2—carry multi-suit combos.",
		"hint_cs": "Caesar v 2. fázi zablokuje svrchnice — měj připravené kombinace.",
	},

	# ERA 3: STREDOVEK (Medieval Europe)
	"stredovek:0": {
		"subtitle_en": "Lists of the Seine Pavilion",
		"subtitle_cs": "Rytířské kolbiště nad Seinou",
		"encounter_rule": "TOURNEY_CHIVALRY",
		"npc_personality": "",
		"env_preset": "stredovek_paris",
		"hint_en": "Court cards shine (+14 Honor pts) and Jacks build Shields; avoid solo 7s.",
		"hint_cs": "Dvorní karty září (+14 b.) a spodci kujou štíty; nehraj samotné sedmičky.",
	},
	"stredovek:1": {
		"subtitle_en": "Grand Canal Counting House",
		"subtitle_cs": "Směnárna u Velkého kanálu",
		"encounter_rule": "FLORIN_BUYOUT",
		"npc_personality": "WEALTHY_BARON",
		"env_preset": "stredovek_venice",
		"hint_en": "Outspend or starve Lord Barnabáš—watch his velvet shield hires every 3rd round!",
		"hint_cs": "Přelsti lorda Barnabáše — každé 3. kolo si za peníze najímá štít!",
	},
	"stredovek:2": {
		"subtitle_en": "Charles Bridge Alembic Cellar",
		"subtitle_cs": "Alchymistický sklep u Karlova mostu",
		"encounter_rule": "ALCHEMIST_TRANSMUTE",
		"npc_personality": "ALCHEMIST_SAVANT",
		"env_preset": "stredovek_prague",
		"hint_en": "Table suit shifts clockwise every even round; align your hand beforehand.",
		"hint_cs": "Barva se každé sudé kolo otočí po směru hodin — připrav si karty.",
	},
	"stredovek:3": {
		"subtitle_en": "Third Seal Assay — Kutná Hora Silver Vault",
		"subtitle_cs": "Mincovní komora Třetí pečeti — Kutná Hora",
		"encounter_rule": "",
		"npc_personality": "",
		"env_preset": "stredovek_kutna",
		"hint_en": "King Sigismund shields every 3 turns; heavy Knight strikes break iron.",
		"hint_cs": "Král Zikmund každé 3 tahy posiluje obranu — drť ji Rytíři.",
	},

	# ERA 4: OBJAVY (Age of Piracy)
	"objavy:0": {
		"subtitle_en": "Gun-Deck of the Queen Anne's Revenge",
		"subtitle_cs": "Dělová paluba Pomsty královny Anny",
		"encounter_rule": "POWDER_KEG_FUSE",
		"npc_personality": "SMUGGLER_RACER",
		"env_preset": "objavy_ship",
		"hint_en": "Count every card played—land Card #5 to trigger the Powder Keg detonation!",
		"hint_cs": "Počítej odehrané karty — 5. karta odpálí soudek prachu!",
	},
	"objavy:1": {
		"subtitle_en": "Nassau Smuggler's Shoal",
		"subtitle_cs": "Pašerácká mělčina v Nassau",
		"encounter_rule": "",
		"npc_personality": "",
		"env_preset": "objavy_nassau",
		"hint_en": "High Tide shifts draw pressure; race clean multi-card slams.",
		"hint_cs": "Příliv zvyšuje tahovou zátěž — tlač agresivní kombinace.",
	},
	"objavy:2": {
		"subtitle_en": "Port Royal Cyclone Pier",
		"subtitle_cs": "Bouřné molo v Port Royal",
		"encounter_rule": "TEMPEST_COMBO_CONTRACT",
		"npc_personality": "SMUGGLER_RACER",
		"env_preset": "objavy_portroyal",
		"hint_en": "Multi-card volleys hit with x1.35 gale multiplier.",
		"hint_cs": "Vícekartové salvy drtí stůl násobitelem bouře x1,35.",
	},
	"objavy:3": {
		"subtitle_en": "Fourth Seal Reef — Davy Jones's Locker",
		"subtitle_cs": "Útes Čtvrté pečeti — Truhla Davyho Jonese",
		"encounter_rule": "",
		"npc_personality": "",
		"env_preset": "objavy_locker",
		"hint_en": "Cursed tide raises combo target pressure; bring Siren-breaking Aces.",
		"hint_cs": "Prokletý příliv zvedá laťku — vezmi si průrazná esa.",
	},

	# ERA 5: PROHIBICIA (1929 Speakeasy)
	"prohibicia:0": {
		"subtitle_en": "Dockside Speak-Low Basement",
		"subtitle_cs": "Přístavní tajný bar v Brooklynu",
		"encounter_rule": "SPEAKEASY_CONTRABAND",
		"npc_personality": "CLUMSY_HIGHROLLER",
		"env_preset": "prohibicia_brooklyn",
		"hint_en": "Smuggle with 8s and Thieves (+8 Fl/+20 pts); keep purse <= 120 Fl to dodge T-Man raids.",
		"hint_cs": "Osmičky a Zloději pašují zlaťáky; nad 120 Fl hrozí policejní razie.",
	},
	"prohibicia:1": {
		"subtitle_en": "Chicago South Neon Alley",
		"subtitle_cs": "Neonová ulička jižního Chicaga",
		"encounter_rule": "",
		"npc_personality": "",
		"env_preset": "prohibicia_chicago",
		"hint_en": "Submachine tempo raises turn pressure; Thief steals tip the pot.",
		"hint_cs": "Rychlé chicagské tempo trestá pomalé ruce — kráděz bodů rozhoduje.",
	},
	"prohibicia:2": {
		"subtitle_en": "Manhattan Velvet Penthouse",
		"subtitle_cs": "Manhattanský sametový apartmán",
		"encounter_rule": "DOUBLE_WAGER_STAKES",
		"npc_personality": "CLUMSY_HIGHROLLER",
		"env_preset": "prohibicia_manhattan",
		"hint_en": "Aces & 8s rain +15 Fl windfalls while Tommy spills poker chips!",
		"hint_cs": "Esa a osmičky sypou +15 Fl pokaždé, když Tommy upustí žetony!",
	},
	"prohibicia:3": {
		"subtitle_en": "Fifth Seal Grate — Alcatraz Federal Cellar",
		"subtitle_cs": "Mříž Páté pečeti — Federální kobka Alcatrazu",
		"encounter_rule": "AUDITOR_INTEREST_TAX",
		"npc_personality": "UNINVITED_TAXMAN",
		"env_preset": "prohibicia_alcatraz",
		"hint_en": "Keep <= 5 cards at round end or pay the Eternal Ledger's compounding tax.",
		"hint_cs": "Udrž <= 5 karet na konci kola, jinak Auditor vyměří úrok.",
	},
}

static func get_stop_profile(era_id: String, stage_idx: int) -> Dictionary:
	return STOP_PROFILES.get("%s:%d" % [era_id, stage_idx], {})

static func enrich_stage_data(era_id: String, stage_idx: int, raw_stage: Dictionary, lang: String = "en") -> Dictionary:
	var out := raw_stage.duplicate(true)
	var prof := get_stop_profile(era_id, stage_idx)
	if prof.is_empty():
		return out
	out["subtitle_en"] = String(prof.get("subtitle_en", ""))
	out["subtitle_cs"] = String(prof.get("subtitle_cs", ""))
	out["env_preset"] = String(prof.get("env_preset", ""))
	out["stop_hint_en"] = String(prof.get("hint_en", ""))
	out["stop_hint_cs"] = String(prof.get("hint_cs", ""))
	var rule_id := String(prof.get("encounter_rule", ""))
	if rule_id != "" and String(out.get("encounter_rule", "")) == "":
		out["encounter_rule"] = rule_id
		if String(out.get("boss_mod", "")) == "":
			out["boss_mod"] = rule_id
		var rmeta := EncounterRulesEngine.get_rule_meta(rule_id)
		var rdesc_en := String(rmeta.get("summary_en", ""))
		var rdesc_cs := String(rmeta.get("summary_cs", ""))
		if String(out.get("boss_desc", "")) == "":
			out["boss_desc"] = LialoI18n.tr_field(rmeta, "summary_en", "summary_cs", lang)
		if String(out.get("boss_desc_cs", "")) == "":
			out["boss_desc_cs"] = rdesc_cs
	var pers_id := String(prof.get("npc_personality", ""))
	if pers_id != "" and String(out.get("npc_personality", "")) == "":
		out["npc_personality"] = pers_id
	return out

static func get_deck_synergy_summary(profile: Dictionary, lang: String = "en") -> Dictionary:
	var ce: Dictionary = profile.get("card_editions", {}) if profile.get("card_editions", {}) is Dictionary else {}
	var counts := {"MAGE": 0, "KNIGHT": 0, "MERCHANT": 0, "THIEF": 0}
	for k in ce.keys():
		var c := String(ce[k]).to_upper()
		if counts.has(c):
			counts[c] = int(counts[c]) + 1
	var top_cls := "MAGE"
	var top_cnt := 0
	for k in counts.keys():
		if int(counts[k]) > top_cnt:
			top_cnt = int(counts[k])
			top_cls = String(k)
	var cls_en := {"MAGE": "Mage", "KNIGHT": "Knight", "MERCHANT": "Merchant", "THIEF": "Thief"}
	var cls_cs := {"MAGE": "Mág", "KNIGHT": "Rytíř", "MERCHANT": "Kupec", "THIEF": "Zloděj"}
	var top_label := LialoI18n.tr_field({"en": cls_en.get(top_cls, top_cls), "cs": cls_cs.get(top_cls, top_cls)}, "en", "cs", lang) if top_cnt > 0 else LialoI18n.tr_text("Balanced", "Vyvážený", lang)

	var deck_name := LialoI18n.tr_text("Active Deck", "Aktivní balíček", lang)
	var build_id := String(profile.get("selected_build_id", "GUILLOTINE_ACES"))
	if profile.has("saved_decks") and profile["saved_decks"] is Array:
		for sd in profile["saved_decks"]:
			if sd is Dictionary and String(sd.get("id", "")) == String(profile.get("active_saved_deck_id", "")):
				deck_name = String(sd.get("name", deck_name))
				break
	if deck_name == LialoI18n.tr_text("Active Deck", "Aktivní balíček", lang):
		deck_name = build_id.replace("_", " ").capitalize().substr(0, 16)

	var pwr_cnt := (profile.get("custom_cards", []) as Array).size() if profile.get("custom_cards", []) is Array else 0
	var rel_cnt := (profile.get("active_relics", []) as Array).size() if profile.get("active_relics", []) is Array else 0
	var short_txt := "%s • %s ×%d • %dR" % [deck_name.substr(0, 12), top_label, top_cnt, rel_cnt]
	if top_cnt == 0:
		short_txt = "%s • %s • %dR" % [deck_name.substr(0, 12), top_label, rel_cnt]
	var tip_txt := LialoI18n.tr_text(
		"Synergy — Mage:%d  Knight:%d  Merchant:%d  Thief:%d | Power:%d  Relics:%d",
		"Synergie — Mág:%d  Rytíř:%d  Kupec:%d  Zloděj:%d | Mocné:%d  Relikvie:%d",
		lang
	) % [int(counts["MAGE"]), int(counts["KNIGHT"]), int(counts["MERCHANT"]), int(counts["THIEF"]), pwr_cnt, rel_cnt]
	return {
		"short_text": short_txt,
		"tooltip": tip_txt,
		"top_class": top_cls,
		"top_count": top_cnt,
		"relic_count": rel_cnt,
		"power_count": pwr_cnt,
	}
