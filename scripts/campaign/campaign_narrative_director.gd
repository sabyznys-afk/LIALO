class_name CampaignNarrativeDirector
extends RefCounted
## Phase 6 & 7: Connected 5-Era Narrative Continuity, Per-Encounter Environmental Whispers,
## Codex Archive Sync, and Redesigned Comic Chapter Pilot specifications.
## Preserves 100% compatibility with CampaignEncounterAtlas (50 encounters) and SaveStore v3.

const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")

const ERA_ARC_BEATS := {
	"pravek_ua": {
		"era_id": "pravek_ua",
		"order": 0,
		"next_era": "antika",
		"seal_id": "SEAL_0",
		"seal_name_en": "First Carved Bone Mark (Mezin)",
		"seal_name_cs": "První vyrytá kostěná značka (Mezin)",
		"date_en": "c. 15,000 BC",
		"date_cs": "cca 15 000 př. n. l.",
		"arc_title_en": "Campaign I — Mammoth Steppe of Ukraine",
		"arc_title_cs": "Kampaň I — Mamutí step Ukrajiny",
		"ouroboros_thread_en": "A temporal glitch from the distant mountain observatory-temple drifts down onto prehistoric Ukraine, changing a local steppe card-player where the Elder Bone-Carver guards the first ivory deck.",
		"ouroboros_thread_cs": "Časová anomálie ze vzdálené horské observatoře-chrámu dopadá na pravěkou Ukrajinu a změní místního hráče karet tam, kde Stařešina Řezbář kostí střeží první slonovinový balíček.",
		"transition_hook_en": "The pale motes drift south over the dark sea toward the sun-temples of Egypt.",
		"transition_hook_cs": "Bledé částice odplynou na jih přes temné moře ke slunečním chrámům Egypta.",
	},
	"antika": {
		"era_id": "antika",
		"order": 1,
		"next_era": "rim",
		"seal_id": "SEAL_I",
		"seal_name_en": "First Seal of Karnak",
		"seal_name_cs": "První pečeť z Karnaku",
		"date_en": "c. 1279–1213 BC",
		"date_cs": "cca 1279–1213 př. n. l.",
		"arc_title_en": "Act I — Sun-Carved Ledger of the Nile",
		"arc_title_cs": "Akt I — Sluneční kniha Nilu",
		"ouroboros_thread_en": "The Hearth of Five Fires opens in Karnak: Ramesses II binds the First Seal into cedar smoke, unaware that the same Ouroboros ink already stains Roman bronze.",
		"ouroboros_thread_cs": "Krb pěti ohňů se otevírá v Karnaku: Ramesse II. vtiskne První pečeť do cedrového dýmu, netuše, že tentýž inkoust Úroboru už barví římský bronz.",
		"transition_hook_en": "With the First Seal broken, the Ouroboros door swings toward the Rubicon's iron ballots.",
		"transition_hook_cs": "Po prolomení První pečeti se dveře Úroboru otevírají k železným hlasovacím deskám u Rubikonu.",
	},
	"rim": {
		"era_id": "rim",
		"order": 2,
		"next_era": "stredovek",
		"seal_id": "SEAL_II",
		"seal_name_en": "Second Seal of Rubicon",
		"seal_name_cs": "Druhá pečeť od Rubikonu",
		"date_en": "49–44 BC",
		"date_cs": "49–44 př. n. l.",
		"arc_title_en": "Act II — Iron Curia & Legion Oaths",
		"arc_title_cs": "Akt II — Železná kurie a přísahy legií",
		"ouroboros_thread_en": "Roman pine crackles inside the Tavern hearth as Julius Caesar stakes the Second Seal against procedural filibusters and scorched Pompeian ashes.",
		"ouroboros_thread_cs": "Římská borovice praská v krbu krčmy, zatímco Julius Caesar sází Druhou pečeť proti senátním obstrukcím a popelu Pompejí.",
		"transition_hook_en": "Caesar's fallen oak-leaf seal drifts north into 14th-century Bohemian silver vaults.",
		"transition_hook_cs": "Caesarova padlá žaludová pečeť putuje na sever do českých stříbrných kleneb 14. století.",
	},
	"stredovek": {
		"era_id": "stredovek",
		"order": 3,
		"next_era": "objavy",
		"seal_id": "SEAL_III",
		"seal_name_en": "Third Seal of Karlštejn",
		"seal_name_cs": "Třetí pečeť z Karlštejna",
		"date_en": "1357 AD",
		"date_cs": "1357 n. l.",
		"arc_title_en": "Act III — Crown Road & Alchemical Silver",
		"arc_title_cs": "Akt III — Královská cesta a alchymistické stříbro",
		"ouroboros_thread_en": "Bohemian oak feeds the third flame: Charles IV and Magister Theodoric bind the Ouroboros Ledger behind golden chapel doors before the ink leaks out to sea.",
		"ouroboros_thread_cs": "Český dub živí třetí plamen: Karel IV. s Mistrem Theodorikem svážou Knihu Úroboru za zlaté dveře kaple dřív, než inkoust unikne na moře.",
		"transition_hook_en": "A torn folio from Karlštejn washes ashore in Tortuga, nailed to a privateer's bulkhead.",
		"transition_hook_cs": "Vytržený list z Karlštejna vyplaví moře na Tortuze, přibitý na korzárskou přepážku.",
	},
	"objavy": {
		"era_id": "objavy",
		"order": 4,
		"next_era": "prohibicia",
		"seal_id": "SEAL_IV",
		"seal_name_en": "Fourth Seal of Port Royal",
		"seal_name_cs": "Čtvrtá pečeť z Port Royal",
		"date_en": "1718–1720 AD",
		"date_cs": "1718–1720 n. l.",
		"arc_title_en": "Act IV — Storm Accord of the Brethren",
		"arc_title_cs": "Akt IV — Bouřná dohoda bratrstva",
		"ouroboros_thread_en": "Salted Tortuga driftwood hisses in the Tavern grate while the Brethren wager the Fourth Seal on hurricane tides and compasses that point toward 1929.",
		"ouroboros_thread_cs": "Slané dřevo z Tortugy syčí v roštu krčmy, zatímco bratrstvo sází Čtvrtou pečeť na hurikány a kompasy ukazující k roku 1929.",
		"transition_hook_en": "Smuggled inside a rum cask, the Fourth Seal surfaces beneath a Chicago speakeasy trapdoor.",
		"transition_hook_cs": "Propašovaná v sudu rumu se Čtvrtá pečeť vynoří pod padacími dveřmi chicagského tajného baru.",
	},
	"prohibicia": {
		"era_id": "prohibicia",
		"order": 5,
		"next_era": "act_vi",
		"seal_id": "SEAL_V",
		"seal_name_en": "Fifth Seal of Chicago",
		"seal_name_cs": "Pátá pečeť z Chicaga",
		"date_en": "1929 AD",
		"date_cs": "1929 n. l.",
		"arc_title_en": "Act V — The Black Ledger Crash",
		"arc_title_cs": "Akt V — Krach Černé knihy",
		"ouroboros_thread_en": "Chicago coal roars in the final burner: Capone locks the Fifth Seal inside a brass vault, yet every debt settled there echoes back to the Unnamed Scribe.",
		"ouroboros_thread_cs": "Chicagské uhlí hučí v posledním ohništi: Capone uzamkne Pátou pečeť v mosazném trezoru, ale každý splacený dluh zazní až k Bezejmennému písaři.",
		"transition_hook_en": "Five Seals lie open. Beneath the Tavern oak table, the Sixth Locked Door unbolts.",
		"transition_hook_cs": "Pět pečetí je zlomeno. Pod dubovým stolem krčmy se odemykají Šesté zamčené dveře.",
	},
	"act_vi": {
		"era_id": "act_vi",
		"order": 6,
		"next_era": "",
		"seal_id": "SEAL_VI",
		"seal_name_en": "The Sixth Locked Door",
		"seal_name_cs": "Šesté zamčené dveře",
		"date_en": "Outside Time",
		"date_cs": "Mimo čas",
		"arc_title_en": "Act VI — Page Zero of the Ouroboros",
		"arc_title_cs": "Akt VI — Nultá strana Úroboru",
		"ouroboros_thread_en": "All five fires converge into white-gold ink where the Unnamed Scribe awaits the final hand.",
		"ouroboros_thread_cs": "Všech pět ohňů se slévá v bělozlatý inkoust tam, kde Bezejmenný písař čeká na poslední hru.",
		"transition_hook_en": "Write the closing colophon of the Ouroboros Chronicle.",
		"transition_hook_cs": "Napiš závěrečný kolofon Kroniky Úroboru.",
	},
}

const ENCOUNTER_WHISPERS := {
	# ERA 1 — ANTIQUITY (10)
	"ANT_01_ABU_SIMBEL": {
		"en": "Colossal sandstone kings watch the Nile current carry your first wager.",
		"cs": "Obří pískovcoví králové sledují, jak nilský proud unáší tvou první sázku.",
	},
	"ANT_02_CATARACT": {
		"en": "Granite rapids hiss beneath reed barges while river clerks tally every draw.",
		"cs": "Žulové peřeje syčí pod rákosovými čluny, zatímco písaři účtují každé líznutí.",
	},
	"ANT_03_PTOLEMOS": {
		"en": "Papyrus dust hangs in amber shafts; Jar IV rattles with misplaced brass rims.",
		"cs": "Prach z papyrů visí v jantarovém světle; džbán IV chrastí ztracenými obroučkami.",
	},
	"ANT_04_LUXOR": {
		"en": "Hundred-columned shadows stretch across Karnak's inlaid limestone tally-table.",
		"cs": "Stíny sta sloupů se táhnou přes vykládaný vápencový stůl v Karnaku.",
	},
	"ANT_05_SIWA_OASIS": {
		"en": "Salt-spring palms rustle as hot desert gusts turn the ruling suit clockwise.",
		"cs": "Palmy u solných pramenů šumí, když pouštní vítr otáčí vládnoucí barvu.",
	},
	"ANT_06_SUNDIAL_VAELEN": {
		"en": "The courtyard gnomon casts two shadows at once—Vaelen's ledger bends time.",
		"cs": "Sluneční hodiny vrhají dva stíny najednou — Vaelenova kniha ohýbá čas.",
	},
	"ANT_07_ALEXANDRIA": {
		"en": "Salt spray from the Pharos beacon dampens ciphered scrolls in the sunken hall.",
		"cs": "Mořská tříšť od majáku Faros vlhčí šifrované svitky v zatopené síni.",
	},
	"ANT_08_SERAPEUM": {
		"en": "Chalk theorems line marble alcoves where only chained combos pierce the proof.",
		"cs": "Křídové věty pokrývají mramorové výklenky, kde jen řetězené kombinace prorazí důkaz.",
	},
	"ANT_09_SPHINX_GATE": {
		"en": "Limestone paws frame the western dunes; a riddle carved in soot demands an answer.",
		"cs": "Vápencové tlapy rámují západní duny; hádanka vyrytá sazemi žádá odpověď.",
	},
	"ANT_10_GIZA_BOSS": {
		"en": "Torchlight gleams off the First Seal as Ramesses II lays down the solar decree.",
		"cs": "Světlo pochodní se odráží od První pečeti, když Ramesse II. vynáší sluneční dekret.",
	},
	# ERA 2 — ROME (10)
	"RIM_01_KONSTANTINOPLE": {
		"en": "Bosphorus mist curls past bronze mile-markers where frontier scouts trade rumors.",
		"cs": "Mlha z Bosporu se ovíjí kolem bronzových milníků, kde zvědové směňují zvěsti.",
	},
	"RIM_02_OSTIA": {
		"en": "Grain sacks and amphora wax perfume the Tiber docks as port guards count silver.",
		"cs": "Pytle obilí a pečetní vosk provoněly tiberské doky, kde stráže počítají stříbro.",
	},
	"RIM_03_VEXILLUS": {
		"en": "Forty-two wax tablets stack beside a brass hourglass—red tape sharpened to a blade.",
		"cs": "Dvaačtyřicet voskových tabulek leží u mosazných hodin — byrokracie nabroušená jako čepel.",
	},
	"RIM_04_CARTHAGO": {
		"en": "Punic ash still lingers beneath new marble piers along the crescent harbor.",
		"cs": "Punský popel dosud ulpívá pod novými mramorovými moly půlměsíčního přístavu.",
	},
	"RIM_05_POMPEII": {
		"en": "Warm volcanic cinders drift through atrium frescoes while the ash clock ticks down.",
		"cs": "Teplý sopečný popel sněží do fresek atria, zatímco popelavé hodiny odměřují čas.",
	},
	"RIM_06_HYPOCAUST": {
		"en": "Subterranean furnace tiles radiate dry heat; iron sand pours faster every round.",
		"cs": "Podlahové topeniště sálá suchým žárem; železný písek se sype každým kolem rychleji.",
	},
	"RIM_07_LONDINIUM": {
		"en": "Thames rain drums on Legion shields while northern veterans test your nerve.",
		"cs": "Temžský déšť bubnuje na štíty legií, zatímco severní veteráni zkoušejí tvou odvahu.",
	},
	"RIM_08_HADRIAN": {
		"en": "North-wind sleet rattles mortar along the stone rampart at the edge of empire.",
		"cs": "Severní plískanice bičuje kamenný val na samém okraji říše.",
	},
	"RIM_09_RUBICON": {
		"en": "Red clay swirls in the shallow ford—once this card hits felt, no retreat remains.",
		"cs": "Rudý jíl víří v mělkém brodu — jakmile tato karta dopadne na sukno, není návratu.",
	},
	"RIM_10_ROMA_BOSS": {
		"en": "Laurel smoke fills the Curia floor; Caesar stakes the Second Seal on cold iron.",
		"cs": "Vavřínový dým plní podlahu kurie; Caesar sází Druhou pečeť na chladné železo.",
	},
	# ERA 3 — MEDIEVAL BOHEMIA (10)
	"STR_01_PARIS": {
		"en": "Gargoyle rainspouts spill onto cobblestone lanterns outside the scholars' tavern.",
		"cs": "Chrliče lijí déšť na dlážděné lucerny před krčmou pařížských učenců.",
	},
	"STR_02_NUREMBERG": {
		"en": "Woodcutters' ink and brass clockwork tick in unison inside the guildhall loft.",
		"cs": "Dřevořezbářský inkoust a mosazné stroje tikají svorně v podkroví cechovní síně.",
	},
	"STR_03_BARNABAS": {
		"en": "Velvet cloaks smell of cinnamon and minted silver; every shield has its price.",
		"cs": "Sametové pláště voní skořicí a raženým stříbrem; každý štít má svou cenu.",
	},
	"STR_04_VENICE": {
		"en": "Lagoon bells echo off gilded masques where merchants trade silent wagers.",
		"cs": "Zvony laguny se odrážejí od zlacených masek, kde kupci uzavírají tiché sázky.",
	},
	"STR_05_DANUBE": {
		"en": "Lantern-lit toll barges rock on dark river swells between oak-beamed forts.",
		"cs": "Mýtné čluny s lucernami se houpou na temných vlnách mezi dubovými pevnůstkami.",
	},
	"STR_06_ZDISLAVA": {
		"en": "Glass alembics hiss with mercury vapor as silver ink shifts suit before your eyes.",
		"cs": "Skleněné křivule syčí rtuťovými parami a stříbrný inkoust mění barvu před očima.",
	},
	"STR_07_VIENNA": {
		"en": "Spiced wine and cathedral chimes steady the table before the Crown Road climb.",
		"cs": "Kořeněné víno a chrámové zvony ztiší stůl před výstupem na Královskou cestu.",
	},
	"STR_08_KARLSTEJN": {
		"en": "Semi-precious stones stud the chapel walls, guarding the Third Seal in silent gold.",
		"cs": "Polodrahokamy zdobí stěny kaple a střeží Třetí pečeť v tichém zlatě.",
	},
	"STR_09_VYSEHRAD": {
		"en": "Vltava fog rises past ancient ramparts where old Bohemian chroniclers keep watch.",
		"cs": "Vltavská mlha stoupá kolem prastarých hradeb, kde bdí staří čeští kronikáři.",
	},
	"STR_10_PRAGUE_BOSS": {
		"en": "Charles IV's astronomical candles flicker; the Third Seal rests on the oak crown.",
		"cs": "Orlojní svíce Karla IV. mihotají; Třetí pečeť spočívá na dubové koruně.",
	},
	# ERA 4 — AGE OF EXPLORATION (10)
	"OBJ_01_QUEEN_ANNE": {
		"en": "Tarred rigging creaks above black-powder kegs as the flagship clears the reef.",
		"cs": "Dehtované lanoví skřípe nad soudky prachu, když vlajková loď míjí útes.",
	},
	"OBJ_02_NASSAU": {
		"en": "Torn letters of marque flutter over coral shallows in the Brethren's cove.",
		"cs": "Roztrhané kaperské listy vlají nad korálovou mělčinou v zátoce bratrstva.",
	},
	"OBJ_03_BARNACLE_BOB": {
		"en": "Salt-crusted planks hide a nailed tavern door—Bob swears the ocean owes him rent.",
		"cs": "Solí obalená prkna skrývají přibité dveře krčmy — Bob přísahá, že mu oceán dluží nájem.",
	},
	"OBJ_04_WHYDAH": {
		"en": "Lanterns swing in gale-force gusts while silver bullion shifts beneath the deck.",
		"cs": "Lucerny se houpou v vichřici, zatímco stříbrné pruty kloužou pod palubou.",
	},
	"OBJ_05_TORTUGA": {
		"en": "Rum-soaked charts pin down the tavern table; every boast carries a hidden blade.",
		"cs": "Mapy nasáklé rumem pokrývají krčmářský stůl; každá chlouba skrývá čepel.",
	},
	"OBJ_06_SQUALL": {
		"en": "Lightning splits the masthead as swirling squalls swap rules mid-voyage.",
		"cs": "Blesk rozčísl stěžeň a vířící bouře převracejí pravidla uprostřed plavby.",
	},
	"OBJ_07_HMS_PEARL": {
		"en": "Polished naval brass reflects broadside smoke across the contested strait.",
		"cs": "Leštěná námořní mosaz odráží kouř z bočních salv napříč spornou úžinou.",
	},
	"OBJ_08_SARGASSO": {
		"en": "Golden kelp tangles the rudder in eerie calm where sunken hulls whisper.",
		"cs": "Zlaté chaluhy pletou kormidlo v tichém bezvětří, kde šepotají potopené trupy.",
	},
	"OBJ_09_FORT_CHARLES": {
		"en": "Sea-salt crusted bastions aim iron culverins straight at the approaching sloop.",
		"cs": "Solí ošlehané bašty míří železnými kulverinami přímo na blížící se šalupu.",
	},
	"OBJ_10_PORT_ROYAL_BOSS": {
		"en": "Hurricane surf batters the seawall while Anne Bonny guards the Fourth Seal.",
		"cs": "Příboj hurikánu bije do hráze, zatímco Anne Bonny střeží Čtvrtou pečeť.",
	},
	# ERA 5 — 1929 PROHIBITION (10)
	"PRO_01_BROOKLYN": {
		"en": "Rain slicks the elevated tracks above a cellar door that only knocks three times.",
		"cs": "Déšť leskne nadzemní koleje nad sklepními dveřmi, na které se klepe jen třikrát.",
	},
	"PRO_02_EAST_RIVER": {
		"en": "Tugboat horns groan through river fog as crate manifests vanish into the tide.",
		"cs": "Remorkéry troubí v říční mlze, zatímco nákladní listy mizí v přílivu.",
	},
	"PRO_03_TOMMY_TWOHATS": {
		"en": "Two fedoras, three vault deeds, and a saxophone solo masking the safe's click.",
		"cs": "Dva klobouky, tři listiny k trezoru a saxofonové sólo maskující cvaknutí sejfu.",
	},
	"PRO_04_CHICAGO": {
		"en": "Neon and amber speakeasy glass hum above velvet-lined syndicate ledgers.",
		"cs": "Neon a jantarové sklo tajného baru hučí nad sametovými knihami syndikátu.",
	},
	"PRO_05_UNION_STATION": {
		"en": "Steam locomotives hiss under marble arches while couriers swap sealed briefcases.",
		"cs": "Parní lokomotivy syčí pod mramorovými oblouky, když kurýři mění zapečetěné kufříky.",
	},
	"PRO_06_VAELEN_VAULT": {
		"en": "Ticker-tape snows through a timeless cellar—Vaelen audits the crash before it hits.",
		"cs": "Telegrafní páska sněží bezčasým sklepem — Vaelen účtuje krach dřív, než udeří.",
	},
	"PRO_07_ALCATRAZ": {
		"en": "Bay swells slap cold concrete while searchlights sweep the fog-bound cellblock.",
		"cs": "Vlny zálivu pleskají o studený beton a světlomety pročesávají mlhavou věznici.",
	},
	"PRO_08_SOLITARY_D": {
		"en": "Iron bars hum with radiator steam; only disciplined chains break the lockdown.",
		"cs": "Železné mříže hučí párou z trubek; jen ukázněné řetězy prolomí samovazbu.",
	},
	"PRO_09_BISCAYNE": {
		"en": "Palm shadows cross veranda wicker while speedboats idle past the harbor buoy.",
		"cs": "Stíny palem křižují proutěnou verandu, zatímco čluny tiše vrčí za bójí.",
	},
	"PRO_10_PALM_ISLAND_BOSS": {
		"en": "Brass vault bolts groan open; Alfonso Capone bets the Fifth Seal on the crash.",
		"cs": "Mosazné závory trezoru skřípají; Alfonso Capone sází Pátou pečeť na velký krach.",
	},
}


static func get_era_arc_beat(era_id: String, lang: String = "en") -> Dictionary:
	var key := era_id.strip_edges().to_lower()
	if not ERA_ARC_BEATS.has(key):
		return {}
	var raw: Dictionary = ERA_ARC_BEATS[key]
	return {
		"era_id": String(raw.get("era_id", key)),
		"order": int(raw.get("order", 1)),
		"next_era": String(raw.get("next_era", "")),
		"seal_id": String(raw.get("seal_id", "")),
		"seal_name": LialoI18n.tr_field(raw, "seal_name_en", "seal_name_cs", lang),
		"date": LialoI18n.tr_field(raw, "date_en", "date_cs", lang),
		"arc_title": LialoI18n.tr_field(raw, "arc_title_en", "arc_title_cs", lang),
		"ouroboros_thread": LialoI18n.tr_field(raw, "ouroboros_thread_en", "ouroboros_thread_cs", lang),
		"transition_hook": LialoI18n.tr_field(raw, "transition_hook_en", "transition_hook_cs", lang),
	}


static func get_all_era_arc_beats(lang: String = "en") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for eid in ["antika", "rim", "stredovek", "objavy", "prohibicia", "act_vi"]:
		var beat := get_era_arc_beat(eid, lang)
		if not beat.is_empty():
			out.append(beat)
	return out


static func get_era_date_label(era_id: String, lang: String = "en") -> String:
	var key := era_id.strip_edges().to_lower()
	if ERA_ARC_BEATS.has(key):
		var raw: Dictionary = ERA_ARC_BEATS[key]
		return LialoI18n.tr_field(raw, "date_en", "date_cs", lang)
	return ""


static func get_encounter_whisper(era_id: String, enc_id: String, lang: String = "en") -> String:
	var clean_id := enc_id.strip_edges()
	if ENCOUNTER_WHISPERS.has(clean_id):
		var w: Dictionary = ENCOUNTER_WHISPERS[clean_id]
		return LialoI18n.tr_field(w, "en", "cs", lang)
	for enc in CampaignEncounterAtlas.get_era_encounters(era_id):
		if String(enc.get("id", "")) == clean_id:
			var fallback_line := LialoI18n.tr_field(enc, "narrative_en", "narrative_cs", lang)
			if not fallback_line.is_empty():
				return fallback_line
	var beat := get_era_arc_beat(era_id, lang)
	return String(beat.get("ouroboros_thread", ""))


static func sync_codex_discoveries(prof: Dictionary) -> Dictionary:
	## Computes discovered Seals, unlocked era lore counts, and Act VI readiness
	## without mutating or breaking SaveStore v3 schema keys.
	var discovered_seals := LoreCodexData.get_cleared_eras(prof)

	var raw_unlocked = prof.get("unlocked_lore", [])
	var unlocked_ids: Array = raw_unlocked if raw_unlocked is Array else []
	var era_lore_counts: Dictionary = {}
	for eid in LoreCodexData.ALL_ERAS:
		era_lore_counts[eid] = 0
	era_lore_counts["act_vi"] = 0

	for frag in LoreCodexData.LORE_FRAGMENTS:
		var fid := String(frag.get("id", ""))
		if fid in unlocked_ids:
			var fera := String(frag.get("era_id", "antika"))
			era_lore_counts[fera] = int(era_lore_counts.get(fera, 0)) + 1

	var unlocked_count := LoreCodexData.get_unlocked_lore_count(prof)
	var total_count := LoreCodexData.LORE_FRAGMENTS.size()
	var act_vi_ready := LoreCodexData.is_act_vi_unlocked(prof)

	return {
		"discovered_seals": discovered_seals,
		"seal_count": discovered_seals.size(),
		"total_seals": LoreCodexData.ALL_ERAS.size(),
		"unlocked_lore_count": unlocked_count,
		"total_lore_count": total_count,
		"act_vi_threshold": LoreCodexData.ACT_VI_LORE_THRESHOLD,
		"act_vi_ready": act_vi_ready,
		"era_lore_counts": era_lore_counts,
		"active_era_id": String(prof.get("current_era", "antika")),
	}


static func get_redesigned_chapter_pilot(chapter_id: String, lang: String = "en") -> Dictionary:
	## Phase 7 Redesigned Comic Chapter Pilot specification for ComicCutscenePlayer.
	var cid := chapter_id.strip_edges().to_lower()
	match cid:
		"antika_intro":
			var beat := get_era_arc_beat("antika", lang)
			return {
				"chapter_id": "antika_intro",
				"linked_story_scene_id": "COMIC_ERA1_INTRO",
				"era_id": "antika",
				"title": LialoI18n.tr_text("Act I: Threshold of the Nile", "Akt I: Práh Nilu", lang),
				"folio_header": {
					"era_badge": LialoI18n.tr_text("ACT I • ANTIQUITY", "AKT I • STAROVĚK", lang),
					"chronicle_date": String(beat.get("date", "c. 1279–1213 BC")),
					"seal_status": LialoI18n.tr_text("FIRST SEAL: UNBROKEN", "PRVNÍ PEČEŤ: NEPORUŠENÁ", lang),
				},
				"env_tie_in": LialoI18n.tr_text(
					"Abu Simbel sandstone dust & Karnak cedar smoke bridge directly from the World Globe into Nile Expedition.",
					"Pískovcový prach Abú Simbelu a cedrový dým Karnaku plynule přecházejí ze Zemského glóbu na výpravu po Nilu.",
					lang
				),
				"ouroboros_thread": String(beat.get("ouroboros_thread", "")),
				"pacing": {
					"panel_cadence_sec": 3.2,
					"reading_safety_min_sec": 1.4,
					"transition_style": "woodcut_ink_wipe",
					"reduced_motion_fallback": "instant_crossfade",
					"layout_mode": "SPLASH_HERO_TO_TRIPTYCH",
				},
			}
		"act_1_transition":
			var beat_ant := get_era_arc_beat("antika", lang)
			var beat_rim := get_era_arc_beat("rim", lang)
			return {
				"chapter_id": "act_1_transition",
				"linked_story_scene_id": "COMIC_ERA1_WIN",
				"era_id": "rim",
				"title": LialoI18n.tr_text("Act I → Act II: From Karnak to Rubicon", "Akt I → Akt II: Z Karnaku k Rubikonu", lang),
				"folio_header": {
					"era_badge": LialoI18n.tr_text("SEAL I BROKEN • ACT II OPENS", "PEČEŤ I ZLOMENA • AKT II SE OTEVÍRÁ", lang),
					"chronicle_date": "%s → %s" % [String(beat_ant.get("date", "")), String(beat_rim.get("date", ""))],
					"seal_status": LialoI18n.tr_text("SECOND SEAL: AWAITING", "DRUHÁ PEČEŤ: ČEKÁ", lang),
				},
				"env_tie_in": LialoI18n.tr_text(
					"Solar embers from Giza cool into Roman bronze ink as the Tavern hearth shifts from cedar to pine.",
					"Sluneční uhlíky z Gízy chladnou v římský bronzový inkoust, jak se oheň krčmy mění z cedru v borovici.",
					lang
				),
				"ouroboros_thread": String(beat_ant.get("transition_hook", "")),
				"pacing": {
					"panel_cadence_sec": 3.0,
					"reading_safety_min_sec": 1.4,
					"transition_style": "folio_page_turn",
					"reduced_motion_fallback": "instant_crossfade",
					"layout_mode": "FLASHBACK_TORN",
				},
			}
		_:
			return {}
