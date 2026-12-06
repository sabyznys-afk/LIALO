class_name AchievementManager
extends RefCounted
## Achievement & Cosmetic Title Manager for LIALO v0.4.0.
## 28 achievements across Campaign, Lore, Combat, Creative/Secret, and Multiplayer.
## Grants cosmetic identity Titles only (strictly zero Pay-to-Win gameplay power).

const ACHIEVEMENTS := [
	# Campaign (6)
	{"id": "ACH_FIRST_SEAL", "category": "campaign", "secret": false, "title_en": "Sun Scarab Claimed", "title_cs": "Sluneční skarabeus získán", "desc_en": "Defeat Pharaoh Ramesses II and break the First Seal.", "desc_cs": "Porazte faraona Ramesse II. a prolomte První pečeť.", "reward_title_en": "Scribe of Karnak", "reward_title_cs": "Písař z Karnaku"},
	{"id": "ACH_SECOND_SEAL", "category": "campaign", "secret": false, "title_en": "Rubicon Outplayed", "title_cs": "Rubikon přehrán", "desc_en": "Defeat Julius Caesar and claim the Iron Laurel.", "desc_cs": "Porazte Julia Caesara a získejte Železný vavřín.", "reward_title_en": "Tribune of Acorns", "reward_title_cs": "Tribun žaludů"},
	{"id": "ACH_THIRD_SEAL", "category": "campaign", "secret": false, "title_en": "Crown of Karlštejn", "title_cs": "Koruna Karlštejna", "desc_en": "Defeat King Charles IV in Medieval Bohemia.", "desc_cs": "Porazte krále Karla IV. ve Středověkých Čechách.", "reward_title_en": "Prague Lampsmith", "reward_title_cs": "Pražský lampář"},
	{"id": "ACH_FOURTH_SEAL", "category": "campaign", "secret": false, "title_en": "Mistress of the Gale", "title_cs": "Vládkyně bouře", "desc_en": "Defeat Pirate Queen Anne Bonny at sea.", "desc_cs": "Porazte pirátskou královnu Anne Bonny na moři.", "reward_title_en": "Storm Corsair", "reward_title_cs": "Korzár bouře"},
	{"id": "ACH_FIFTH_SEAL", "category": "campaign", "secret": false, "title_en": "Speakeasy Foreclosed", "title_cs": "Exekuce na tajný bar", "desc_en": "Defeat Alfonso Capone in 1929 Chicago.", "desc_cs": "Porazte Alfonsa Caponeho v Chicagu roku 1929.", "reward_title_en": "Ledger Auditor", "reward_title_cs": "Auditor knihy"},
	{"id": "ACH_SIXTH_DOOR", "category": "campaign", "secret": true, "title_en": "Page Zero Settled", "title_cs": "Nultá strana vyrovnána", "desc_en": "Unlock Act VI and defeat The Unnamed Scribe beyond the Sixth Door.", "desc_cs": "Odemkněte VI. akt a porazte Bezejmenného písaře za Šestými dveřmi.", "reward_title_en": "Breaker of Page Zero", "reward_title_cs": "Rozbíječ Nulté strany"},
	# Lore & Factions (6)
	{"id": "ACH_LORE_5", "category": "lore", "secret": false, "title_en": "Candlelight Reader", "title_cs": "Čtenář při svíčce", "desc_en": "Unlock 5 Lore Fragments in the Chronicle Codex.", "desc_cs": "Odemkněte 5 útržků tradice v Kronice.", "reward_title_en": "Tavern Chronicler", "reward_title_cs": "Kronikář krčmy"},
	{"id": "ACH_LORE_15", "category": "lore", "secret": false, "title_en": "Key to the Cellar", "title_cs": "Klíč od sklepení", "desc_en": "Unlock 15 Lore Fragments to expose the Sixth Locked Door.", "desc_cs": "Odemkněte 15 útržků tradice a odhalte Šesté dveře.", "reward_title_en": "Keeper of Secrets", "reward_title_cs": "Strážce tajemství"},
	{"id": "ACH_LORE_ALL", "category": "lore", "secret": false, "title_en": "Walking Ouroboros Archive", "title_cs": "Chodící archiv Úroboru", "desc_en": "Collect all 25 canonical Lore Fragments.", "desc_cs": "Nasbírejte všech 25 útržků kánonu.", "reward_title_en": "Grand Archivist", "reward_title_cs": "Velký archivář"},
	{"id": "ACH_FAC_FAVORED", "category": "lore", "secret": false, "title_en": "Signed In Favor", "title_cs": "Podepsán přízní", "desc_en": "Reach Favored (+25) reputation with any historical Faction.", "desc_cs": "Dosáhněte náklonnosti (+25) u libovolné frakce.", "reward_title_en": "Sworn Envoy", "reward_title_cs": "Přísežný vyslanec"},
	{"id": "ACH_FAC_EXALTED", "category": "lore", "secret": false, "title_en": "Exalted Patron", "title_cs": "Vznešený mecenáš", "desc_en": "Reach Exalted (+65) reputation with any Faction.", "desc_cs": "Dosáhněte vznešené reputace (+65) u libovolné frakce.", "reward_title_en": "Guildluminary", "reward_title_cs": "Ozdoba cechu"},
	{"id": "ACH_CONTRACT_HERO", "category": "lore", "secret": false, "title_en": "Moonlighter of the Table", "title_cs": "Brigádník Věčného stolu", "desc_en": "Complete 5 optional Side Contracts across the eras.", "desc_cs": "Dokončete 5 vedlejších zakázek napříč érami.", "reward_title_en": "Errant Contractor", "reward_title_cs": "Potulný smluvník"},
	# Combat & Tactical (6)
	{"id": "ACH_TRIPLE_ACE", "category": "combat", "secret": false, "title_en": "Executioner's Verdict", "title_cs": "Rozsudek kata", "desc_en": "Unleash a 3-Ace combo in a single play.", "desc_cs": "Zahrajte kombinaci 3 es v jediném tahu.", "reward_title_en": "Ace Marksman", "reward_title_cs": "Střelec es"},
	{"id": "ACH_EIGHT_CHAIN", "category": "combat", "secret": false, "title_en": "Serpent's Tail", "title_cs": "Hadí ocas", "desc_en": "Chain 3+ matching Eights in one turn.", "desc_cs": "Zřetězte 3+ osmičky v jednom kole.", "reward_title_en": "Infinity Weaver", "reward_title_cs": "Tkadlec nekonečna"},
	{"id": "ACH_SURVIVE_SHED", "category": "combat", "secret": false, "title_en": "Clean Table", "title_cs": "Čistý stůl", "desc_en": "Win a True Prší Dash contract by emptying your hand first.", "desc_cs": "Vyhrajte závod o prázdnou ruku odhozením všech karet.", "reward_title_en": "Quick-Draw Ghost", "reward_title_cs": "Duch rychlé ruky"},
	{"id": "ACH_INVERSION_MASTER", "category": "combat", "secret": false, "title_en": "Seven Is King", "title_cs": "Sedmička je král", "desc_en": "Score 250+ points under Topsy-Turvy Rank Inversion.", "desc_cs": "Dosáhněte 250+ bodů v pravidle Obrácená hodnota.", "reward_title_en": "Upside-Down Ace", "reward_title_cs": "Obrácený mistr"},
	{"id": "ACH_NO_BRIBE_BARON", "category": "combat", "secret": false, "title_en": "Velvet Refusal", "title_cs": "Odmítnutí sametu", "desc_en": "Defeat Lord Barnabáš cleanly without bribing him.", "desc_cs": "Porazte pana Barnabáše čestně bez jediného úplatku.", "reward_title_en": "Unbribable Duelist", "reward_title_cs": "Neúplatný duelant"},
	{"id": "ACH_RELIC_COLLECTOR", "category": "combat", "secret": false, "title_en": "Peddler's Best Customer", "title_cs": "Nejlepší zákazník kramáře", "desc_en": "Own 10+ distinct Relics in your campaign vault.", "desc_cs": "Vlastněte alespoň 10 různých relikvií v truhle.", "reward_title_en": "Curio Hoarder", "reward_title_cs": "Sběratel kuriozit"},
	# Creative, Funny & Secret (5)
	{"id": "ACH_BRIBE_BARNABAS", "category": "secret", "secret": true, "title_en": "Goosefeather Greed", "title_cs": "Hamtivost Zlaté husy", "desc_en": "Bribe Lord Barnabáš mid-duel to make his shield bearers fall asleep.", "desc_cs": "Uplaťte pana Barnabáše během souboje a uspěte mu štítonoše.", "reward_title_en": "Velvet Briber", "reward_title_cs": "Sametový úplatkář"},
	{"id": "ACH_VAELEN_AUDIT", "category": "secret", "secret": true, "title_en": "Every Coin Counted", "title_cs": "Každá mince spočítána", "desc_en": "Meet Auditor Vaelen while holding 200+ Florins.", "desc_cs": "Potkejte auditora Vaelena s více než 200 zlaťáky v kapse.", "reward_title_en": "Audited Tycoon", "reward_title_cs": "Prověřený magnát"},
	{"id": "ACH_TWO_HATS_JACKPOT", "category": "secret", "secret": true, "title_en": "Spared the Second Hat", "title_cs": "Druhý klobouk přežil", "desc_en": "Trigger Tommy 'Two-Hats' McGinty's stun jackpot windfall.", "desc_cs": "Spusťte bonusovou výhru při omráčení Tommyho ‚Dva klobouky‘.", "reward_title_en": "Two-Hat Lucky", "reward_title_cs": "Dvojkloboukový šťastlivec"},
	{"id": "ACH_SPECTACLES_FOUND", "category": "secret", "secret": true, "title_en": "Not A Radish", "title_cs": "To není ředkvička", "desc_en": "Help Scribe Ptolemos locate his spectacles in Jar IV.", "desc_cs": "Pomozte písaři Ptolemovi najít brýle ve džbánu IV.", "reward_title_en": "Finder of Lenses", "reward_title_cs": "Nálezce brýlí"},
	{"id": "ACH_TEN_EVENTS", "category": "secret", "secret": false, "title_en": "Regular at the Bar", "title_cs": "Štamgast u baru", "desc_en": "Resolve 8 interactive Tavern Events across your journeys.", "desc_cs": "Vyřešte 8 událostí krčmy během svých cest.", "reward_title_en": "Eternal Patron", "reward_title_cs": "Věčný host"},
	# Multiplayer (5)
	{"id": "ACH_MP_FIRST_WIN", "category": "mp", "secret": false, "title_en": "Blooded at the Table", "title_cs": "Křest u stolu", "desc_en": "Win your first live ENet Multiplayer match.", "desc_cs": "Vyhrajte svůj první síťový multiplayerový zápas.", "reward_title_en": "Arena Challenger", "reward_title_cs": "Vyzyvatel arény"},
	{"id": "ACH_MP_2V2_WIN", "category": "mp", "secret": false, "title_en": "Sworn Partner", "title_cs": "Přísežný partner", "desc_en": "Win a 2v2 Team Match in Multiplayer.", "desc_cs": "Vyhrajte týmový zápas 2v2 v multiplayeru.", "reward_title_en": "Pact Partner", "reward_title_cs": "Partner úmluvy"},
	{"id": "ACH_MP_KING_SLAYER", "category": "mp", "secret": false, "title_en": "Crown Toppler", "title_cs": "Svrhávač koruny", "desc_en": "Dethrone the reigning King in King of the Table.", "desc_cs": "Sesazte vládnoucího krále v režimu Král stolu.", "reward_title_en": "Regicide", "reward_title_cs": "Královrah"},
	{"id": "ACH_MP_RAID_CLEAR", "category": "mp", "secret": false, "title_en": "Keeper Raiders", "title_cs": "Nájezdníci na Strážce", "desc_en": "Clear a Co-op Boss Raid together.", "desc_cs": "Porazte společně bosse v kooperativním nájezdu.", "reward_title_en": "Raid Vanguard", "reward_title_cs": "Předvoj nájezdu"},
	{"id": "ACH_MP_BOUNTY", "category": "mp", "secret": false, "title_en": "Daily Bounty Settled", "title_cs": "Denní odměna vybrána", "desc_en": "Complete a Multiplayer Bounty Contract.", "desc_cs": "Splňte multiplayerovou smluvní odměnu.", "reward_title_en": "Bounty Broker", "reward_title_cs": "Lovec odměn"},
]

static func _get_game_events() -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("GameEvents")
	return null

static func get_achievement_meta(ach_id: String) -> Dictionary:
	for a in ACHIEVEMENTS:
		if String(a.get("id", "")) == ach_id:
			return a
	return {}

static func is_unlocked(profile: Dictionary, ach_id: String) -> bool:
	var arr = profile.get("achievements", [])
	return (arr is Array) and (ach_id in arr)

static func unlock(profile: Dictionary, ach_id: String) -> bool:
	var meta := get_achievement_meta(ach_id)
	if meta.is_empty():
		return false
	if not profile.has("achievements") or not (profile["achievements"] is Array):
		profile["achievements"] = []
	var arr: Array = profile["achievements"]
	if ach_id in arr:
		return false
	arr.append(ach_id)

	var title_id := "TITLE_%s" % ach_id
	if not profile.has("unlocked_titles") or not (profile["unlocked_titles"] is Array):
		profile["unlocked_titles"] = []
	if not (title_id in profile["unlocked_titles"]):
		profile["unlocked_titles"].append(title_id)

	var ge := _get_game_events()
	if ge != null:
		ge.emit_signal("achievement_unlocked", ach_id, meta)
	return true

static func evaluate_profile_milestones(profile: Dictionary) -> Array:
	var newly: Array = []
	var comp: Array = profile.get("completed_eras", []) if profile.get("completed_eras", []) is Array else []
	if "antika" in comp and unlock(profile, "ACH_FIRST_SEAL"): newly.append("ACH_FIRST_SEAL")
	if "rim" in comp and unlock(profile, "ACH_SECOND_SEAL"): newly.append("ACH_SECOND_SEAL")
	if "stredovek" in comp and unlock(profile, "ACH_THIRD_SEAL"): newly.append("ACH_THIRD_SEAL")
	if "objavy" in comp and unlock(profile, "ACH_FOURTH_SEAL"): newly.append("ACH_FOURTH_SEAL")
	if "prohibicia" in comp and unlock(profile, "ACH_FIFTH_SEAL"): newly.append("ACH_FIFTH_SEAL")

	var lore_cnt := LoreCodexData.get_unlocked_lore_count(profile)
	if lore_cnt >= 5 and unlock(profile, "ACH_LORE_5"): newly.append("ACH_LORE_5")
	if lore_cnt >= 15 and unlock(profile, "ACH_LORE_15"): newly.append("ACH_LORE_15")
	if lore_cnt >= LoreCodexData.LORE_FRAGMENTS.size() and unlock(profile, "ACH_LORE_ALL"): newly.append("ACH_LORE_ALL")

	var reps: Dictionary = profile.get("faction_reputation", {}) if profile.get("faction_reputation", {}) is Dictionary else {}
	for k in reps.keys():
		var val := int(reps[k])
		if val >= 25 and unlock(profile, "ACH_FAC_FAVORED"): newly.append("ACH_FAC_FAVORED")
		if val >= 65 and unlock(profile, "ACH_FAC_EXALTED"): newly.append("ACH_FAC_EXALTED")

	var side_done = profile.get("completed_side_missions", [])
	if side_done is Array and side_done.size() >= 5:
		if unlock(profile, "ACH_CONTRACT_HERO"): newly.append("ACH_CONTRACT_HERO")

	var ev_seen = profile.get("campaign_events_seen", [])
	if ev_seen is Array and ev_seen.size() >= 8:
		if unlock(profile, "ACH_TEN_EVENTS"): newly.append("ACH_TEN_EVENTS")

	var relics = profile.get("unlocked_relics", [])
	if relics is Array and relics.size() >= 10:
		if unlock(profile, "ACH_RELIC_COLLECTOR"): newly.append("ACH_RELIC_COLLECTOR")

	if int(profile.get("gold", 0)) >= 200 and LoreCodexData.unlock_lore(profile, "LORE_05", "audit_gold"):
		pass

	if int(profile.get("mp_wins", 0)) >= 1:
		if unlock(profile, "ACH_MP_FIRST_WIN"): newly.append("ACH_MP_FIRST_WIN")

	return newly

static func get_unlocked_titles(profile: Dictionary, lang: String = "en") -> Array:
	var is_cs := (lang == "cs")
	var out: Array = [{
		"id": "TITLE_WANDERER",
		"label": "Poutník" if is_cs else "Wanderer",
	}]
	var saved_titles: Array = profile.get("unlocked_titles", []) if profile.get("unlocked_titles", []) is Array else []
	for a in ACHIEVEMENTS:
		var aid := String(a.get("id", ""))
		var tid := "TITLE_%s" % aid
		if is_unlocked(profile, aid) or (tid in saved_titles):
			out.append({
				"id": tid,
				"label": String(a.get("reward_title_cs" if is_cs else "reward_title_en", aid)),
			})
	return out

static func get_completion_summary(profile: Dictionary) -> Dictionary:
	var total := ACHIEVEMENTS.size()
	var cnt := 0
	for a in ACHIEVEMENTS:
		if is_unlocked(profile, String(a.get("id", ""))):
			cnt += 1
	var pct := int(round(float(cnt) * 100.0 / float(maxi(1, total))))
	return {"unlocked": cnt, "total": total, "pct": pct}
