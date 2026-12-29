class_name EncounterRulesEngine
extends RefCounted
## Data-driven Encounter Rules Engine & NPC Personality System for LIALO v0.4.2.
## Powers 17 rule-bending duel modifiers (11 expansion + 6 v0.4.2 location identities),
## 8 eccentric/tactical NPC personalities, live mid-duel bribery/offers, 5 victory objectives,
## and round-by-round rule mutations.

const NORMAL_CHIP_VALUES := {
	"7": 7, "8": 8, "9": 9, "10": 10,
	"D": 12, "H": 16, "K": 18, "E": 20,
}

const INVERTED_CHIP_VALUES := {
	"7": 20, "8": 18, "9": 16, "10": 12,
	"D": 10, "H": 9, "K": 8, "E": 7,
}

const SUIT_CYCLE := ["CERVEN", "ZELEN", "GULA", "ZALUD"]
const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")

const MOMENTUM_EVENTS := ["big_combo", "king_block", "queen_pivot", "phase_two", "lethal_turn"]
const MOMENTUM_COOLDOWN_TURNS: int = 2
const MOMENTUM_BYPASS_COOLDOWN := ["lethal_turn", "phase_two"]
const MOMENTUM_DURATION_SEC: float = 2.0

## Maps high-signal momentum events to CharacterMotionProfiles gesture cues & FSM reaction hints.
const MOMENTUM_GESTURE_CUES := {
	"big_combo": {"gesture_cue": "weight_shift", "reaction_kind": "shock", "fsm_state": "REACT"},
	"king_block": {"gesture_cue": "adjust_prop", "reaction_kind": "acknowledge", "fsm_state": "PARRY"},
	"queen_pivot": {"gesture_cue": "glance_player", "reaction_kind": "acknowledge", "fsm_state": "REACT"},
	"phase_two": {"gesture_cue": "knuckle_roll", "reaction_kind": "resolve", "fsm_state": "GESTURE"},
	"lethal_turn": {"gesture_cue": "chin_think", "reaction_kind": "shock", "fsm_state": "REACT"},
}

## Short, lore-canonical momentum barks keyed by CharacterMotionProfiles archetype (EN/CS).
const MOMENTUM_BARKS_BY_ARCHETYPE := {
	"spectral_sage": {
		"big_combo": {"en": "A bold stroke—the ink remembers.", "cs": "Smělý tah — inkoust si pamatuje."},
		"king_block": {"en": "Held fast against the crown.", "cs": "Pevně zastaveno před korunou."},
		"queen_pivot": {"en": "The margin shifts. Tread carefully.", "cs": "Okraj se mění. Našlapuj opatrně."},
		"phase_two": {"en": "Enough warm-up. Turn the page.", "cs": "Dost rozehřívání. Obrať stranu."},
		"lethal_turn": {"en": "One slip seals this entry.", "cs": "Jedna chyba zpečetí tento zápis."},
	},
	"scholar_mystic": {
		"big_combo": {"en": "Clean sequence! Check that tally!", "cs": "Čistá řada! Zkontroluj ten součet!"},
		"king_block": {"en": "Countered—by the old ledger!", "cs": "Odraženo — podle starého zápisu!"},
		"queen_pivot": {"en": "A clever suit shift. Noted.", "cs": "Chytrá změna barvy. Zapsáno."},
		"phase_two": {"en": "Now the real ink runs warm.", "cs": "Teď teče pravý teplý inkoust."},
		"lethal_turn": {"en": "Hold—this next card decides it!", "cs": "Počkej — tahle další karta rozhodne!"},
	},
	"imperial_sovereign": {
		"big_combo": {"en": "Insolent volley! Hold the line!", "cs": "Drzá salva! Držte linii!"},
		"king_block": {"en": "Denied by sovereign seal.", "cs": "Zamítnuto vladařskou pečetí."},
		"queen_pivot": {"en": "You bend the court's colors?", "cs": "Ohýbáš barvy dvora?"},
		"phase_two": {"en": "Enough patience. Face my full hand.", "cs": "Dost trpělivosti. Čel celé mé ruce."},
		"lethal_turn": {"en": "Stand firm—one card remains.", "cs": "Stůj pevně — zbývá jediná karta."},
	},
	"martial_vanguard": {
		"big_combo": {"en": "Hard strike! Ready for mine?", "cs": "Tvrdý zásah! Připraven na můj?"},
		"king_block": {"en": "Shield held. Try again.", "cs": "Štít vydržel. Zkus to znovu."},
		"queen_pivot": {"en": "Quick flank. Good footing.", "cs": "Rychlý úkrok. Dobrý postoj."},
		"phase_two": {"en": "Gloves off. Now we duel.", "cs": "Dost oťukávání. Teď je to duel."},
		"lethal_turn": {"en": "One clean blow ends this.", "cs": "Jedna čistá rána to ukončí."},
	},
	"corsair_trickster": {
		"big_combo": {"en": "Ha! Fast wrists—I like that!", "cs": "Ha! Rychlé ruce — to se mi líbí!"},
		"king_block": {"en": "Ha! Not past this sleeve.", "cs": "Ha! Přes tenhle rukáv ne."},
		"queen_pivot": {"en": "Ooh, sneaky pivot! Watch mine.", "cs": "Ó, šikovná otočka! Sleduj moji."},
		"phase_two": {"en": "My turn to tip the table!", "cs": "Teď nakloním stůl já!"},
		"lethal_turn": {"en": "All in—last flicker of the lamp!", "cs": "Všechno do hry — poslední jiskra!"},
	},
	"syndicate_fixer": {
		"big_combo": {"en": "Nice combo. Raises the stake.", "cs": "Pěkné kombo. Zvyšuje to sázku."},
		"king_block": {"en": "Blocked clean. House rules.", "cs": "Čistě zastaveno. Pravidla stolu."},
		"queen_pivot": {"en": "Smart switch. Changes the odds.", "cs": "Chytrá změna. Mění to kurzy."},
		"phase_two": {"en": "Time to play for keeps.", "cs": "Čas hrát naostro."},
		"lethal_turn": {"en": "Last card on the felt. Make it count.", "cs": "Poslední karta na plátně. Rozhodni."},
	},
}

const RULES_META := {
	"PAPYRUS_AUCTION": {
		"id": "PAPYRUS_AUCTION",
		"name_en": "Papyrus Auction",
		"name_cs": "Dražba papyrů",
		"summary_en": "Gula (Bells) plays mint +12 Fl and +20 Score; draw piles charge a 4 Fl scroll tax.",
		"summary_cs": "Kulové karty nesou +12 Fl a +20 bodů; lízání stojí daň 4 Fl.",
		"objective_default": "SCORE_RACE",
	},
	"RANK_INVERSION_TIDE": {
		"id": "RANK_INVERSION_TIDE",
		"name_en": "Topsy-Turvy Tide",
		"name_cs": "Obrácená hodnota",
		"summary_en": "Ranks invert! 7s score 20 base chips while Aces score only 7.",
		"summary_cs": "Hodnoty karet se obracejí! Sedmička dává 20 bodů, Eso jen 7.",
		"objective_default": "SCORE_RACE",
	},
	"SENATE_FILIBUSTER": {
		"id": "SENATE_FILIBUSTER",
		"name_en": "Senate Filibuster",
		"name_cs": "Senátní obstrukce",
		"summary_en": "Solo numbered cards suffer a -35% filing tariff; 2+ card combos gain +30 bonus chips.",
		"summary_cs": "Samostatné číselné karty platí -35 % daň; kombinace 2+ karet získají +30 bodů.",
		"objective_default": "COMBO_CONTRACT",
	},
	"ASH_COUNTDOWN": {
		"id": "ASH_COUNTDOWN",
		"name_en": "Ash Hourglass",
		"name_cs": "Popelavé přesýpací hodiny",
		"summary_en": "Each round amplifies all score by +15%, but the Ash Hearth burns 2 HP from both tables past Round 5.",
		"summary_cs": "Každé kolo zvyšuje skóre o +15 %, od 5. kola však ohniště pálí oba hráče za 2 HP.",
		"objective_default": "SURVIVE_ROUNDS",
	},
	"FLORIN_BUYOUT": {
		"id": "FLORIN_BUYOUT",
		"name_en": "Golden Goose Buyout",
		"name_cs": "Výkup Zlaté husy",
		"summary_en": "Florins buy direct Score and break rival shields via the Live Bribe button.",
		"summary_cs": "Zlaťáky kupují přímé skóre a rozbíjejí štíty soupeře přes tlačítko Úplatek.",
		"objective_default": "GOLD_WAGER",
	},
	"ALCHEMIST_TRANSMUTE": {
		"id": "ALCHEMIST_TRANSMUTE",
		"name_en": "Shifting Flask Ink",
		"name_cs": "Proměnlivý inkoust",
		"summary_en": "Every 2 rounds the ruling suit transmutes clockwise along Hearts -> Leaves -> Bells -> Acorns.",
		"summary_cs": "Každá 2 kola se vládnoucí barva promění po směru Srdce -> Zelené -> Kule -> Žaludy.",
		"objective_default": "SCORE_RACE",
	},
	"SHED_FIRST": {
		"id": "SHED_FIRST",
		"name_en": "True Prší Dash",
		"name_cs": "Závod o prázdnou ruku",
		"summary_en": "Empty your hand cleanly before your rival escapes to claim instant victory.",
		"summary_cs": "Zbavte se všech karet z ruky dřív než soupeř a okamžitě zvítězte.",
		"objective_default": "EMPTY_HAND_FIRST",
	},
	"TEMPEST_COMBO_CONTRACT": {
		"id": "TEMPEST_COMBO_CONTRACT",
		"name_en": "Tempest Volley Pact",
		"name_cs": "Bouřná smlouva salvy",
		"summary_en": "Playing 2+ matching cards in one volley strikes with x1.35 gale multiplier.",
		"summary_cs": "Zahrání 2+ karet najednou udeří násobitelem bouře x1,35.",
		"objective_default": "COMBO_CONTRACT",
	},
	"DOUBLE_WAGER_STAKES": {
		"id": "DOUBLE_WAGER_STAKES",
		"name_en": "Two-Hats Double Pot",
		"name_cs": "Dvojitý bank Dvou klobouků",
		"summary_en": "High stakes! Aces and Eights grant +15 Fl windfalls; stunning Tommy drops bonus gold.",
		"summary_cs": "Vysoké sázky! Esa a osmičky nesou +15 Fl; omráčení Tommyho sype bonusové zlaťáky.",
		"objective_default": "GOLD_WAGER",
	},
	"AUDITOR_INTEREST_TAX": {
		"id": "AUDITOR_INTEREST_TAX",
		"name_en": "Auditor's Compounding Tax",
		"name_cs": "Složená daň auditora",
		"summary_en": "Holding more than 5 cards into a new round triggers Vaelen's -6 Fl interest fee.",
		"summary_cs": "Držení více než 5 karet na začátku kola spouští Vaelenův úrok -6 Fl.",
		"objective_default": "SCORE_RACE",
	},
	"ACT_VI_CAROUSEL": {
		"id": "ACT_VI_CAROUSEL",
		"name_en": "Carousel of Page Zero",
		"name_cs": "Kolotoč Nulté strany",
		"summary_en": "The Unnamed Scribe cycles laws every round: Inverted Ranks -> Tempest Combo -> Ash Countdown.",
		"summary_cs": "Bezejmenný písař každé kolo střídá zákony: Obrácené hodnoty -> Bouřná salva -> Popelavé hodiny.",
		"objective_default": "SCORE_RACE",
	},
	"NILE_FLOOD_CYCLE": {
		"id": "NILE_FLOOD_CYCLE",
		"name_en": "Nile Flood Cycle",
		"name_cs": "Záplavový cyklus Nilu",
		"summary_en": "Odd rounds soak Hearts & Leaves (+14 chips each); even rounds mint +5 Fl per Bells card played.",
		"summary_cs": "Lichá kola sytí Srdce a Zelené (+14 bodů); sudá kola vynáší +5 Fl za každou Kulovou kartu.",
		"objective_default": "SCORE_RACE",
	},
	"BOSPORUS_TOLL": {
		"id": "BOSPORUS_TOLL",
		"name_en": "Bosporus Strait Toll",
		"name_cs": "Bosporské mýtné",
		"summary_en": "Rotating active suit rebates +6 Fl & +18 chips; repeating the same suit 3 times pays -4 Fl duty.",
		"summary_cs": "Změna barvy vynáší +6 Fl a +18 bodů; opakování téže barvy 3× v řadě strhává clo -4 Fl.",
		"objective_default": "SCORE_RACE",
	},
	"TOURNEY_CHIVALRY": {
		"id": "TOURNEY_CHIVALRY",
		"name_en": "Tournament Chivalry",
		"name_cs": "Rytířské turnajové právo",
		"summary_en": "Court cards (D/H/K/E) gain +14 Honor chips and Jacks forge +1 Shield; unchained solo 7s lose -12 chips.",
		"summary_cs": "Dvorní karty (D/H/K/E) mají +14 b. a Spodci kujou +1 štít; samotná 7 ztrácí -12 b.",
		"objective_default": "SCORE_RACE",
	},
	"POWDER_KEG_FUSE": {
		"id": "POWDER_KEG_FUSE",
		"name_en": "Black Powder Fuse",
		"name_cs": "Rozbuška soudku prachu",
		"summary_en": "Every 5th card slammed detonates the powder keg (+28 Score & shatters 1 rival Shield or deals 1 HP).",
		"summary_cs": "Každá 5. zahraná karta odpálí soudek prachu (+28 bodů a zničí 1 štít soupeře či ubere 1 HP).",
		"objective_default": "SCORE_RACE",
	},
	"SPEAKEASY_CONTRABAND": {
		"id": "SPEAKEASY_CONTRABAND",
		"name_en": "Speakeasy Contraband",
		"name_cs": "Pašerácký bar",
		"summary_en": "8s and Thief cards smuggle +8 Fl & +20 chips; starting a round above 120 Fl alerts +1 T-Man Shield.",
		"summary_cs": "Osmičky a Zloději pašují +8 Fl a +20 b.; začátek kola nad 120 Fl spustí razii (+1 štít soupeře).",
		"objective_default": "SCORE_RACE",
	},
	"SCRIBES_MARGINALIA": {
		"id": "SCRIBES_MARGINALIA",
		"name_en": "Illuminated Marginalia",
		"name_cs": "Zlacená marginalie",
		"summary_en": "Each round highlights an Illuminated Rank (7/9/10/D/K) that strikes with x1.35 surge & +12 chips.",
		"summary_cs": "Každé kolo zvýrazní vybranou hodnotu (7/9/10/D/K), která udeří silou x1,35 a +12 bodů.",
		"objective_default": "SCORE_RACE",
	},
	"FJORD_RAID_TIDE": {
		"id": "FJORD_RAID_TIDE",
		"name_en": "Longship Raid Tide",
		"name_cs": "Příliv nájezdu drakkaru",
		"summary_en": "2+ card raid combos surge +22 chips & +5 Fl; lone plays under 12 pts suffer -4 frost drag.",
		"summary_cs": "Komba ze 2+ karet přidají +22 b. a +5 Fl; samotné karty pod 12 b. ztrácí -4 b.",
		"objective_default": "COMBO_CONTRACT",
	},
	"RUNESTONE_OATH": {
		"id": "RUNESTONE_OATH",
		"name_en": "Oath of the Runestone",
		"name_cs": "Přísaha runového kamene",
		"summary_en": "Odd rounds empower Leaves/7s (+16 chips & +1 Shield); even rounds charge Aces (x1.25).",
		"summary_cs": "Lichá kola posílí Zelené/7 (+16 b. a +1 štít); sudá kola nabijí Esa (x1,25).",
		"objective_default": "SCORE_RACE",
	},
	"SOLAR_TERRACES": {
		"id": "SOLAR_TERRACES",
		"name_en": "Solar Terraces",
		"name_cs": "Sluneční terasy",
		"summary_en": "Matching-suit chains escalate combo multiplier +0.15x per step (up to +0.60x).",
		"summary_cs": "Řetězení stejné barvy zvyšuje násobitel komb o +0,15x (až +0,60x).",
		"objective_default": "COMBO_CONTRACT",
	},
	"IAIDO_COUNTER": {
		"id": "IAIDO_COUNTER",
		"name_en": "Iaido Counter",
		"name_cs": "Protiúder Iaidó",
		"summary_en": "Crisp single plays matching the active suit earn +18 precision chips and block draw drag.",
		"summary_cs": "Čistá sólo karta stejné barvy získá +18 bodů přesnosti a brání postihu.",
		"objective_default": "SCORE_RACE",
	},
	"STARLIGHT_CURRENT": {
		"id": "STARLIGHT_CURRENT",
		"name_en": "Starlight Current",
		"name_cs": "Proud hvězdného světla",
		"summary_en": "Low hands (<=3 cards) gain x1.25 wayfinding surge and +1 redraw bonus.",
		"summary_cs": "Malá ruka (<=3 karty) získá násobitel x1,25 a +1 bonusovou výměnu.",
		"objective_default": "EMPTY_HAND_FIRST",
	},
	"STEAM_PRESSURE": {
		"id": "STEAM_PRESSURE",
		"name_en": "Steam Pressure",
		"name_cs": "Tlak páry",
		"summary_en": "Every play builds boiler pressure; 2+ combos vent +24 burst chips & +6 Fl.",
		"summary_cs": "Každý tah zvyšuje tlak; komba 2+ uvolní +24 bodů a +6 Fl.",
		"objective_default": "GOLD_WAGER",
	},
	"STILL_WATER": {
		"id": "STILL_WATER",
		"name_en": "Still Water Vow",
		"name_cs": "Přísaha tiché vody",
		"summary_en": "Deliberate solo plays protect HP and grant +14 calm discipline chips.",
		"summary_cs": "Rozvážné sólo tahy chrání HP a přidávají +14 bodů kázně.",
		"objective_default": "SURVIVE_ROUNDS",
	},
	"TEMPORAL_ECHO": {
		"id": "TEMPORAL_ECHO",
		"name_en": "Temporal Echo",
		"name_cs": "Časová ozvěna",
		"summary_en": "Alternates echoing bonuses every 2 rounds across high ranks and multi-card combos.",
		"summary_cs": "Každá 2 kola střídá ozvěnu bonusů mezi vysokými kartami a komby.",
		"objective_default": "SCORE_RACE",
	},
}

const PERSONALITIES := {
	"VIKING_JARL": {
		"id": "VIKING_JARL",
		"name_en": "Jarl Astrid Storm-Cleaver",
		"name_cs": "Jarl Astrid Bouřná",
		"ai_style": "RAID_AGGRESSIVE",
		"starting_shield": 1,
		"bribe_cost": 0,
		"barks": {
			"intro": {
				"en": "The sea road is carved in iron and matching marks. Show me your storm!",
				"cs": "Cesta po moři se píše železem a shodou znaků. Ukaž mi svou bouři!",
			},
			"player_combo": {
				"en": "Ha! A proper longship volley! Bring more steel!",
				"cs": "Ha! Pořádná nájezdní salva! Přidej víc oceli!",
			},
			"bribe_accepted": {
				"en": "Silver buys cargo, not the Sunstone.",
				"cs": "Stříbro koupí náklad, ne Sluneční kámen.",
			},
			"low_hp": {
				"en": "Hold the mast — the north wind hasn't broken yet!",
				"cs": "Držte stěžeň — severní vítr ještě nepolevil!",
			},
		},
	},
	"WEALTHY_BARON": {
		"id": "WEALTHY_BARON",
		"name_en": "Lord Barnabáš of the Golden Goose",
		"name_cs": "Pan Barnabáš ze Zlaté husy",
		"ai_style": "GOLD_BRIBABLE",
		"starting_shield": 2,
		"bribe_cost": 35,
		"barks": {
			"intro": {
				"en": "Seven velvet cloaks! Do try not to bleed ink on the Kutná Hora trim.",
				"cs": "Sedm sametových plášťů! Prosím, nekapejte mi inkoust na kutnohorské lemování.",
			},
			"player_combo": {
				"en": "Charming riffraff arithmetic! I shall purchase two fresh shields at once!",
				"cs": "Roztomilá počtářská drzost! Okamžitě si přikoupím dva čerstvé štíty!",
			},
			"bribe_accepted": {
				"en": "Ah, crisp silver! My shield bearers suddenly feel terribly sleepy.",
				"cs": "Á, cinkající stříbro! Moji štítonoši náhle dostali hroznou chuť si zdřímnout.",
			},
			"low_hp": {
				"en": "Wait—my swan barge wasn't insured against Aces!",
				"cs": "Počkat — moje labutí bárka není pojištěná proti esům!",
			},
		},
	},
	"UNINVITED_TAXMAN": {
		"id": "UNINVITED_TAXMAN",
		"name_en": "Auditor Vaelen",
		"name_cs": "Auditor Vaelen",
		"ai_style": "TAX_PRESSURE",
		"starting_shield": 1,
		"bribe_cost": 25,
		"barks": {
			"intro": {
				"en": "Your Florins carry the Ouroboros watermark. Let us tally the arrears.",
				"cs": "Vaše zlaťáky nesou vodoznak Úroboru. Pojďme sečíst nedoplatky.",
			},
			"player_combo": {
				"en": "Impressive throughput. Noted under taxable extravagance.",
				"cs": "Působivý obrat. Zapsáno do kolonky zdanitelného přepychu.",
			},
			"bribe_accepted": {
				"en": "Settlement stamped and notarized. Carry on, creditor.",
				"cs": "Vyrovnání opečetěno a ověřeno. Pokračujte, věřiteli.",
			},
			"low_hp": {
				"en": "Margin call... approaching insolvency...",
				"cs": "Výzva k doplacení... blížící se úpadek...",
			},
		},
	},
	"NEARSIGHTED_SCRIBE": {
		"id": "NEARSIGHTED_SCRIBE",
		"name_en": "Scribe Ptolemos",
		"name_cs": "Písař Ptolemos",
		"ai_style": "CHAOS_MISREAD",
		"starting_shield": 0,
		"bribe_cost": 20,
		"barks": {
			"intro": {
				"en": "Hold still! Are you playing Bells or holding three shiny radishes?",
				"cs": "Nehýbejte se! Hrajete kule, nebo držíte tři lesklé ředkvičky?",
			},
			"player_combo": {
				"en": "By Thoth's spectacles—was that four Kings or a smudge on Jar IV?!",
				"cs": "Při Thovtových brýlích — to byli čtyři králové, nebo kaňka na džbánu?!",
			},
			"bribe_accepted": {
				"en": "Oh bless your bright torch! Wait—I just dropped my own Queen face-up!",
				"cs": "Sláva za tu jasnou pochodeň! Počkat — upadla mi vlastní svrchnice!",
			},
			"low_hp": {
				"en": "Someone please check which column the score is written in!",
				"cs": "Ať prosím někdo zkontroluje, ve kterém sloupci je zapsané skóre!",
			},
		},
	},
	"BUREAUCRAT_FILIBUSTER": {
		"id": "BUREAUCRAT_FILIBUSTER",
		"name_en": "Senator Marcus Vexillus",
		"name_cs": "Senátor Marcus Vexillus",
		"ai_style": "LEGAL_DEFENSE",
		"starting_shield": 2,
		"bribe_cost": 30,
		"barks": {
			"intro": {
				"en": "Pursuant to Clause 19-B, no duel commences without stamped parchment!",
				"cs": "Podle paragrafu 19-B nesmí začít žádný souboj bez kolkovaného pergamenu!",
			},
			"player_combo": {
				"en": "Order! Multiple cards constitute an unauthorized assembly!",
				"cs": "Klid v sále! Více karet najednou je nepovolené shromáždění!",
			},
			"bribe_accepted": {
				"en": "Expedited municipal stamp approved. You may strike once.",
				"cs": "Zrychlené městské razítko schváleno. Smíte udeřit.",
			},
			"low_hp": {
				"en": "I motion to adjourn—motion tabled—ow!",
				"cs": "Navrhuji přerušení schůze — návrh zamítnut — au!",
			},
		},
	},
	"SMUGGLER_RACER": {
		"id": "SMUGGLER_RACER",
		"name_en": "First Mate Barnacle Bob",
		"name_cs": "První důstojník Barnacle Bob",
		"ai_style": "AGGRO_SHEDDER",
		"starting_shield": 0,
		"bribe_cost": 22,
		"barks": {
			"intro": {
				"en": "Keep yer voice down! That seagull outside is wearing a Roman toga!",
				"cs": "Mluv tišeji! Tamten racek za oknem má na sobě římskou tógu!",
			},
			"player_combo": {
				"en": "Blimey, faster than tossing salted herring overboard!",
				"cs": "Hrom do toho, rychlejší než vyhodit sud slanečků přes palubu!",
			},
			"bribe_accepted": {
				"en": "Fresh pickled brine?! Aye, I'll look the other way till next tide.",
				"cs": "Čerstvý lák ze sleďů?! Dobrá, do přílivu přimhouřím oko.",
			},
			"low_hp": {
				"en": "Man the bilge pumps! The herring barrel's sprung a leak!",
				"cs": "K pumpám! Sud se sledi začal téct!",
			},
		},
	},
	"CLUMSY_HIGHROLLER": {
		"id": "CLUMSY_HIGHROLLER",
		"name_en": "Tommy 'Two-Hats' McGinty",
		"name_cs": "Tommy ‚Dva klobouky‘ McGinty",
		"ai_style": "HIGH_VARIANCE",
		"starting_shield": 1,
		"bribe_cost": 15,
		"barks": {
			"intro": {
				"en": "Good thing I wore my Tuesday hat under my Sunday hat—watch this deal!",
				"cs": "Ještě že mám úterní klobouk pod nedělním — sleduj tohle rozdání!",
			},
			"player_combo": {
				"en": "Whoa! Did my pocket just spill twenty Florins onto the felt?!",
				"cs": "Páni! To se mi právě vysypalo dvacet zlaťáků na plátno?!",
			},
			"bribe_accepted": {
				"en": "Double or nothing?! Wait, which hat did I put my Aces under?",
				"cs": "Dvojnásobek nebo nic?! Počkat, pod který klobouk jsem dal esa?",
			},
			"low_hp": {
				"en": "Hey, you knocked off hat number one! Good luck with hat number two!",
				"cs": "Hej, shodil jsi první klobouk! Hodně štěstí s tím druhým!",
			},
		},
	},
	"ALCHEMIST_SAVANT": {
		"id": "ALCHEMIST_SAVANT",
		"name_en": "Lady Zdislava of Kutná Hora",
		"name_cs": "Paní Zdislava z Kutné Hory",
		"ai_style": "SUIT_SHIFTER",
		"starting_shield": 1,
		"bribe_cost": 28,
		"barks": {
			"intro": {
				"en": "Watch the alembic: Hearts boil into Leaves before your wrist settles.",
				"cs": "Sleduj křivuli: Srdce se v zelené změní dřív, než položíš kartu.",
			},
			"player_combo": {
				"en": "Clean catalysis! That reaction hums like purified mercury.",
				"cs": "Čistá katalýza! Ta reakce zní jako přečištěná rtuť.",
			},
			"bribe_accepted": {
				"en": "Rare argentum reagent accepted. Stabilizing your suit reaction.",
				"cs": "Vzácné stříbrné činidlo přijato. Stabilizuji ti barvu tahu.",
			},
			"low_hp": {
				"en": "Flask cracked—volatility exceeding threshold!",
				"cs": "Baňka praskla — těkavost překročila mez!",
			},
		},
	},
	"UNNAMED_SCRIBE": {
		"id": "UNNAMED_SCRIBE",
		"name_en": "The Unnamed Scribe",
		"name_cs": "Bezejmenný písař",
		"ai_style": "ADAPTIVE_BOSS",
		"starting_shield": 3,
		"bribe_cost": 999,
		"barks": {
			"intro": {
				"en": "You unlocked the Sixth Door. Only one name belongs on Page Zero.",
				"cs": "Odemkl jsi Šesté dveře. Na Nultou stranu patří jediné jméno.",
			},
			"player_combo": {
				"en": "A bold stroke—yet the ink already remembers every duel before yours.",
				"cs": "Smělý tah — ale inkoust si už pamatuje všechny duely před tebou.",
			},
			"bribe_accepted": {
				"en": "Coin cannot erase an oath etched outside time.",
				"cs": "Mince nesmaže přísahu vyrytou mimo čas.",
			},
			"low_hp": {
				"en": "The brass nib splinters... Theodoric's lamp is finally brightening!",
				"cs": "Mosazný hrot puká... Theodorikova lucerna konečně září!",
			},
		},
	},
	"pravek_scout": {
		"id": "pravek_scout",
		"name_en": "Steppe Scout",
		"name_cs": "Stopař stepi",
		"ai_style": "LEARNER_BALANCED",
		"starting_shield": 0,
		"bribe_cost": 999,
		"barks": {
			"intro": {
				"en": "Read the marks on the bone, stranger. The wind only forgives calm hands.",
				"cs": "Čti značky na kosti, cizinče. Vítr odpouští jen klidným rukám.",
			},
			"player_combo": {
				"en": "Two marks as one! Good eyes for a traveler.",
				"cs": "Dvě značky jako jedna! Na poutníka máš bystré oči.",
			},
			"bribe_accepted": {
				"en": "Shinies do not keep the frost out of camp.",
				"cs": "Třpytky mráz z tábora neodeženou.",
			},
			"low_hp": {
				"en": "My fire fades... step onward to the clearing.",
				"cs": "Můj oheň pohasíná... pokračuj dál na mýtinu.",
			},
		},
	},
	"pravek_spear": {
		"id": "pravek_spear",
		"name_en": "Young Spear-Bearer",
		"name_cs": "Mladý nosič kopí",
		"ai_style": "AGGRESSIVE_HUNTER",
		"starting_shield": 0,
		"bribe_cost": 999,
		"barks": {
			"intro": {
				"en": "Fast hands win the hunt! Match my pairs if you can keep up!",
				"cs": "Rychlé ruce vyhrávají lov! Zkus stíhat moje páry!",
			},
			"player_combo": {
				"en": "Hah! A worthy strike—now watch my spear!",
				"cs": "Ha! Pěkný zásah — teď sleduj moje kopí!",
			},
			"bribe_accepted": {
				"en": "Keep your metal—I hunt with flint!",
				"cs": "Nech si kov — já lovím s pazourkem!",
			},
			"low_hp": {
				"en": "Fast... too fast! The Elder will test you next!",
				"cs": "Rychlý... moc rychlý! Další tě prověří Stařešina!",
			},
		},
	},
	"pravek_elder": {
		"id": "pravek_elder",
		"name_en": "Elder Bone-Carver",
		"name_cs": "Stařešina řezbář",
		"ai_style": "BOSS_CARVER",
		"starting_shield": 1,
		"bribe_cost": 999,
		"barks": {
			"intro": {
				"en": "Before empires and gold, we carved these ranks in mammoth ivory. Show me you earn the deck.",
				"cs": "Dřív než říše a zlato jsme tyhle znaky vyryli do mamutí kosti. Ukaž, že si balíček zasloužíš.",
			},
			"player_combo": {
				"en": "Yes—pairs carve deeper than lone blows! That is the old law.",
				"cs": "Ano — páry ryjí hlouběji než samotné údery! To je starý zákon.",
			},
			"bribe_accepted": {
				"en": "No coin buys the first notch in the bone.",
				"cs": "Žádná mince nekoupí první vrub v kosti.",
			},
			"low_hp": {
				"en": "The hearth bows to a steadier hand... go south to the river of sun.",
				"cs": "Ohniště se sklání před jistější rukou... jdi na jih k řece slunce.",
			},
		},
	},
}

## Metadata for legacy campaign boss_mod identifiers (13 boss_mods + CROWN_DECREE) so
## get_rule_meta() serves all 55 Atlas encounters cleanly without splitting registries.
const LEGACY_BOSS_MOD_META := {
	"SCROLL_TAX": {
		"id": "SCROLL_TAX", "source": "boss_mod",
		"name_en": "Scroll Tax", "name_cs": "Daň svitku",
		"summary_en": "Same-suit flow earns +8 bonus pts; deck draws cost 2 pts.",
		"summary_cs": "Navázání barvy přidává +8 b.; lízání stojí 2 b.",
		"objective_default": "SCORE_RACE",
	},
	"PHARAOH_SEAL": {
		"id": "PHARAOH_SEAL", "source": "boss_mod",
		"name_en": "Pharaoh's Seal", "name_cs": "Faraonova pečeť",
		"summary_en": "Combos & Power Cards earn +15 pts; solo plays under 20 pts pay -2 tax.",
		"summary_cs": "Komba a Mocné karty +15 b.; slabé sólo (<20 b.) -2 b.",
		"objective_default": "SCORE_RACE",
	},
	"IRON_WALL": {
		"id": "IRON_WALL", "source": "boss_mod",
		"name_en": "Iron Wall", "name_cs": "Železná hradba",
		"summary_en": "Rival opens with +15 Score lead behind fortified defense.",
		"summary_cs": "Soupeř začíná s náskokem +15 b. za opevněnou obranou.",
		"objective_default": "SCORE_RACE",
	},
	"TESTUDO_PHALANX": {
		"id": "TESTUDO_PHALANX", "source": "boss_mod",
		"name_en": "Testudo Phalanx", "name_cs": "Želví formace",
		"summary_en": "Solo non-power plays suffer x0.8; 3+ Combos or Knights breach for +25 pts.",
		"summary_cs": "Sólo bez mocné karty x0,8; 3+ komba či Rytíři prorazí za +25 b.",
		"objective_default": "SCORE_RACE",
	},
	"CAESAR_TRIBUTE": {
		"id": "CAESAR_TRIBUTE", "source": "boss_mod",
		"name_en": "Caesar's Tribute", "name_cs": "Caesarův tribut",
		"summary_en": "Solo plays grant Rival +4 pts; 2+ Combos claim +25 spoils.",
		"summary_cs": "Sólo tah dá soupeři +4 b.; komba 2+ získají +25 b.",
		"objective_default": "SCORE_RACE",
	},
	"IRON_JOUST": {
		"id": "IRON_JOUST", "source": "boss_mod",
		"name_en": "Iron Joust", "name_cs": "Železný turnaj",
		"summary_en": "Sevens, Combos & Power Cards earn +20 pts; lone plays lose -2 pts.",
		"summary_cs": "Sedmy, komba a Mocné karty +20 b.; sólo tah ztratí -2 b.",
		"objective_default": "SCORE_RACE",
	},
	"GUILD_CHARTER": {
		"id": "GUILD_CHARTER", "source": "boss_mod",
		"name_en": "Guild Charter", "name_cs": "Cechovní listina",
		"summary_en": "Class cards & Combos gain +14 pts & +4 Fl; repeating suit solo loses -6 pts.",
		"summary_cs": "Třídní karty a komba +14 b. & +4 Fl; opakování barvy sólo -6 b.",
		"objective_default": "SCORE_RACE",
	},
	"SHIFTING_WINDS": {
		"id": "SHIFTING_WINDS", "source": "boss_mod",
		"name_en": "Shifting Winds", "name_cs": "Proměnlivý vítr",
		"summary_en": "Squalls rotate the active suit every 3 turns.",
		"summary_cs": "Vichřice změní aktivní barvu každé 3 tahy.",
		"objective_default": "SCORE_RACE",
	},
	"BROADSIDE_SALVO": {
		"id": "BROADSIDE_SALVO", "source": "boss_mod",
		"name_en": "Broadside Salvo", "name_cs": "Boční salva",
		"summary_en": "Sevens & Power Cards fire +16/-8 broadside; lone 8/9 cards lose -4 pts.",
		"summary_cs": "Sedmy a Mocné karty pálí +16/-8 b.; samotná 8/9 ztratí -4 b.",
		"objective_default": "SCORE_RACE",
	},
	"PLUNDER": {
		"id": "PLUNDER", "source": "boss_mod",
		"name_en": "Corsair Plunder", "name_cs": "Korzárské drancování",
		"summary_en": "Unshielded rival 7s & Aces raid 4 pts directly from your tally.",
		"summary_cs": "Nevykryté soupeřovy 7 a Esa uloupí 4 b. z tvého skóre.",
		"objective_default": "SCORE_RACE",
	},
	"SYNDICATE_CUT": {
		"id": "SYNDICATE_CUT", "source": "boss_mod",
		"name_en": "Syndicate Cut", "name_cs": "Výpalné syndikátu",
		"summary_en": "Solo plays take x0.9 cut; 2+ Combos score +28 Syndicate Heist bonus.",
		"summary_cs": "Sólo tah platí x0,9; kombo 2+ získá +28 b.",
		"objective_default": "SCORE_RACE",
	},
	"CELLBLOCK_LOCKDOWN": {
		"id": "CELLBLOCK_LOCKDOWN", "source": "boss_mod",
		"name_en": "Cellblock Lockdown", "name_cs": "Uzávěra cel",
		"summary_en": "Solo non-power plays lose -5 pts; 3+ Combos or Wilds break out at x1.35.",
		"summary_cs": "Sólo bez mocné karty -5 b.; 3+ komba či Divoké prorazí s x1,35.",
		"objective_default": "SCORE_RACE",
	},
	"DON_RACKETEER": {
		"id": "DON_RACKETEER", "source": "boss_mod",
		"name_en": "Don Racketeer", "name_cs": "Kmotr syndikátu",
		"summary_en": "Rival opens at +20 pts with relentless Seven pressure.",
		"summary_cs": "Soupeř začíná s +20 b. a vytrvalým tlakem Sedem.",
		"objective_default": "SCORE_RACE",
	},
	"CROWN_DECREE": {
		"id": "CROWN_DECREE", "source": "boss_mod",
		"name_en": "Crown Decree", "name_cs": "Královský dekret",
		"summary_en": "Unshielded rival Court cards (D/H/K/E) gain +4 to +6 extra pts.",
		"summary_cs": "Nevykryté soupeřovy figury (D/H/K/E) získají +4 až +6 b.",
		"objective_default": "SCORE_RACE",
	},
}

static func get_rule_meta(rule_id: String) -> Dictionary:
	if RULES_META.has(rule_id):
		return RULES_META[rule_id]
	return LEGACY_BOSS_MOD_META.get(rule_id, {})

static func get_all_rule_ids() -> Array:
	return RULES_META.keys()

static func get_all_known_rule_ids() -> Array:
	var out: Array = RULES_META.keys()
	for k in LEGACY_BOSS_MOD_META.keys():
		if not (k in out):
			out.append(k)
	return out

static func get_personality_meta(personality_id: String) -> Dictionary:
	return PERSONALITIES.get(personality_id, {})

static func get_effective_chip_value(rank: String, active_rule: String, round_num: int = 1) -> int:
	var r := _resolve_effective_rule(active_rule, round_num)
	if r == "RANK_INVERSION_TIDE":
		return int(INVERTED_CHIP_VALUES.get(rank, NORMAL_CHIP_VALUES.get(rank, 7)))
	return int(NORMAL_CHIP_VALUES.get(rank, 7))

static func get_illuminated_rank(round_num: int) -> String:
	const CYCLE := ["7", "9", "10", "D", "K"]
	return CYCLE[int(maxi(0, round_num - 1)) % CYCLE.size()]

static func _resolve_effective_rule(active_rule: String, round_num: int) -> String:
	if active_rule == "ACT_VI_CAROUSEL":
		var cycle := ["RANK_INVERSION_TIDE", "TEMPEST_COMBO_CONTRACT", "ASH_COUNTDOWN"]
		var idx := int(maxi(0, round_num - 1)) % cycle.size()
		return cycle[idx]
	return active_rule

static func get_reactive_bark(personality_id: String, trigger: String, state: Dictionary = {}, lang: String = "en") -> String:
	var p: Dictionary = PERSONALITIES.get(personality_id, {})
	if p.is_empty():
		return ""
	var barks: Dictionary = p.get("barks", {})
	var entry: Dictionary = barks.get(trigger, barks.get("intro", {}))
	var text := LialoI18n.tr_field(entry, "en", "cs", lang)
	if personality_id == "UNINVITED_TAXMAN" and int(state.get("gold", 0)) >= 120 and trigger == "intro":
		text += LialoI18n.tr_text(" (%d Fl audited!)", " (%d Fl pod auditem!)", lang) % int(state.get("gold", 0))
	return text

## Returns a cooldown-gated contextual momentum bark with CharacterPresenter gesture cue metadata.
## Enforces max 1 bark per 2 turns (except "lethal_turn" and "phase_two", which bypass cooldown).
static func get_momentum_bark(char_id: String, event_key: String, turn_num: int, last_bark_turn: int, lang: String = "en") -> Dictionary:
	var key := event_key.strip_edges().to_lower()
	var cue: Dictionary = MOMENTUM_GESTURE_CUES.get(key, {})
	var bypass := key in MOMENTUM_BYPASS_COOLDOWN
	var on_cooldown := (not bypass) and (last_bark_turn >= 0) and ((turn_num - last_bark_turn) < MOMENTUM_COOLDOWN_TURNS)
	var arch_key := _resolve_bark_archetype(char_id)
	var result := {
		"allowed": false,
		"text": "",
		"event_key": key,
		"char_id": char_id,
		"archetype": arch_key,
		"duration_sec": MOMENTUM_DURATION_SEC,
		"gesture_cue": String(cue.get("gesture_cue", "")),
		"reaction_kind": String(cue.get("reaction_kind", "")),
		"fsm_state": String(cue.get("fsm_state", "")),
		"turn_num": turn_num,
		"cooldown_bypassed": bypass,
	}
	if cue.is_empty() or on_cooldown:
		return result
	var arch_table: Dictionary = MOMENTUM_BARKS_BY_ARCHETYPE.get(arch_key, MOMENTUM_BARKS_BY_ARCHETYPE["spectral_sage"])
	var entry: Dictionary = arch_table.get(key, {})
	var text := LialoI18n.tr_field(entry, "en", "cs", lang)
	if text.is_empty():
		return result
	result["allowed"] = true
	result["text"] = text
	return result

static func _resolve_bark_archetype(char_id: String) -> String:
	const PERSONALITY_TO_CHAR := {
		"WEALTHY_BARON": "exp_barnabas",
		"UNINVITED_TAXMAN": "exp_vaelen",
		"NEARSIGHTED_SCRIBE": "exp_ptolemos",
		"BUREAUCRAT_FILIBUSTER": "exp_vexillus",
		"SMUGGLER_RACER": "exp_barnacle_bob",
		"CLUMSY_HIGHROLLER": "exp_tommy_twohats",
		"ALCHEMIST_SAVANT": "exp_zdislava",
		"UNNAMED_SCRIBE": "exp_unnamed_scribe",
		"pravek_scout": "prv_steppe_scout",
		"pravek_spear": "prv_young_spear_bearer",
		"pravek_elder": "prv_elder_bone_carver",
	}
	var resolved_id := String(PERSONALITY_TO_CHAR.get(char_id, char_id)).strip_edges().to_lower()
	return MotionProfiles.get_archetype(resolved_id)

static func get_mid_duel_offer(personality_id: String, state: Dictionary = {}, lang: String = "en") -> Dictionary:
	var p: Dictionary = PERSONALITIES.get(personality_id, {})
	if p.is_empty():
		return {"available": false}
	var base_cost := int(p.get("bribe_cost", 30))
	var cost_mult := float(state.get("bribe_cost_mult", 1.0))
	var cost := maxi(5, int(round(float(base_cost) * cost_mult))) if base_cost < 500 else base_cost
	var gold := int(state.get("gold", 0))
	var used := int(state.get("bribes_used", 0))
	if personality_id == "UNNAMED_SCRIBE":
		return {"available": false, "cost": cost, "label": LialoI18n.tr_text("Oath Unbribable", "Přísahu nelze uplatit", lang)}
	var max_bribes := 2
	var can_afford := gold >= cost and used < max_bribes
	match personality_id:
		"WEALTHY_BARON":
			return {
				"available": can_afford,
				"effect_id": "BARON_BUY_SCORE",
				"cost": cost,
				"score_gain": 140,
				"shield_strip": 1,
				"achievement_id": "ACH_BRIBE_BARNABAS",
				"label": LialoI18n.tr_text("Bribe Baron (%d Fl -> +140 Score & -1 Shield)", "Uplatit Barnabáše (%d Fl -> +140 bodů & -1 štít)", lang) % cost,
			}
		"UNINVITED_TAXMAN":
			return {
				"available": can_afford,
				"effect_id": "AUDIT_SETTLEMENT",
				"cost": cost,
				"score_gain": 75,
				"rep_faction": "FAC_BLACK_LEDGER",
				"rep_gain": 10,
				"label": LialoI18n.tr_text("Settle Audit (%d Fl -> +75 Score & +10 Rep)", "Urovnat audit (%d Fl -> +75 bodů & +10 rep)", lang) % cost,
			}
		"NEARSIGHTED_SCRIBE":
			return {
				"available": can_afford,
				"effect_id": "TORCH_PEEK",
				"cost": cost,
				"score_gain": 80,
				"reveal_cards": 2,
				"label": LialoI18n.tr_text("Hold Torch (%d Fl -> Reveal 2 AI Cards & +80)", "Posvítit loučí (%d Fl -> Odhalit 2 karty & +80)", lang) % cost,
			}
		"BUREAUCRAT_FILIBUSTER":
			return {
				"available": can_afford,
				"effect_id": "CLERICAL_EXPEDITE",
				"cost": cost,
				"score_gain": 70,
				"shield_strip": 1,
				"rep_faction": "FAC_IRON_CURIA",
				"rep_gain": 8,
				"label": LialoI18n.tr_text("File Expedite Stamp (%d Fl -> +70 Score, -1 Shd & +8 Curia Rep)", "Razítko přednosti (%d Fl -> +70 bodů, -1 štít & +8 rep Kurie)", lang) % cost,
			}
		"SMUGGLER_RACER":
			return {
				"available": can_afford,
				"effect_id": "HERRING_DIVERSION",
				"cost": cost,
				"score_gain": 70,
				"shield_strip": 1,
				"force_ai_draw": 1,
				"label": LialoI18n.tr_text("Bribe Seagulls (%d Fl -> +70 Score, -1 Shd & Rival Draws 1)", "Uplatit racky (%d Fl -> +70 bodů, -1 štít & soupeř lízne 1)", lang) % cost,
			}
		"CLUMSY_HIGHROLLER":
			return {
				"available": can_afford,
				"effect_id": "TOMMY_CONFUSION_WAGER",
				"cost": cost,
				"score_gain": 90,
				"stun_ai": true,
				"jackpot_trigger": true,
				"bonus_gold_on_stun": 10,
				"label": LialoI18n.tr_text("Double-Hat Bet (%d Fl -> +90 Score & Stun Jackpot)", "Sázka na klobouk (%d Fl -> +90 bodů & Jackpot)", lang) % cost,
			}
		"ALCHEMIST_SAVANT":
			return {
				"available": can_afford,
				"effect_id": "ALCHEMIC_STABILIZER",
				"cost": cost,
				"score_gain": 85,
				"shield_strip": 1,
				"shift_suit_to_best": true,
				"label": LialoI18n.tr_text("Buy Catalyst (%d Fl -> +85 Score, -1 Shd & Match Best Suit)", "Koupit katalyzátor (%d Fl -> +85 bodů, -1 štít & nejlepší barva)", lang) % cost,
			}
		_:
			return {
				"available": can_afford,
				"effect_id": "GENERIC_FAVOR",
				"cost": cost,
				"score_gain": 70,
				"shield_strip": 1,
				"label": LialoI18n.tr_text("Tavern Favor (%d Fl -> +70 Score & -1 Shield)", "Laskavost krčmy (%d Fl -> +70 bodů & -1 štít)", lang) % cost,
			}

static func evaluate_objective_status(objective_type: String, state: Dictionary) -> Dictionary:
	var p_score := int(state.get("player_score", 0))
	var target_score := int(state.get("target_score", 300))
	var p_hp := int(state.get("player_hp", 20))
	var ai_hp := int(state.get("ai_hp", 20))
	var round_num := int(state.get("round_num", 1))
	var p_hand := int(state.get("player_hand_size", 4))
	var ai_hand := int(state.get("ai_hand_size", 4))
	var combos_done := int(state.get("combos_played", 0))
	var gold := int(state.get("gold", 0))

	if p_hp <= 0:
		return {"completed": false, "failed": true, "reason": "player_ko", "progress": 0.0}

	match objective_type:
		"EMPTY_HAND_FIRST":
			if p_hand <= 0:
				return {"completed": true, "failed": false, "reason": "shed_first_win", "progress": 1.0}
			if ai_hand <= 0 and bool(state.get("ai_shed_fatal", false)):
				return {"completed": false, "failed": true, "reason": "ai_shed_first", "progress": 0.0}
			return {"completed": false, "failed": false, "reason": "racing_hand", "progress": clampf(1.0 - float(p_hand) / 6.0, 0.0, 0.95)}
		"SURVIVE_ROUNDS":
			var req_rounds := int(state.get("target_rounds", 4))
			var won := round_num >= req_rounds and p_hp > 0
			return {"completed": won, "failed": false, "reason": "survived" if won else "surviving", "progress": clampf(float(round_num) / float(maxi(1, req_rounds)), 0.0, 1.0)}
		"COMBO_CONTRACT":
			var req_combos := int(state.get("target_combos", 2))
			var met := combos_done >= req_combos and (ai_hp <= 0 or p_score >= target_score)
			return {"completed": met, "failed": false, "reason": "combo_contract_met" if met else "need_combos", "progress": clampf(float(combos_done) / float(maxi(1, req_combos)), 0.0, 1.0)}
		"GOLD_WAGER":
			var req_gold := int(state.get("target_gold", 60))
			var won_wager := (ai_hp <= 0 or p_score >= target_score) and gold >= req_gold
			return {"completed": won_wager, "failed": false, "reason": "wager_claimed" if won_wager else "need_gold_and_win", "progress": clampf(float(gold) / float(maxi(1, req_gold)), 0.0, 1.0)}
		_:
			# SCORE_RACE (default classic dual HP/score)
			var won_std := ai_hp <= 0 or p_score >= target_score
			return {"completed": won_std, "failed": false, "reason": "score_or_ko" if won_std else "in_progress", "progress": clampf(float(p_score) / float(maxi(1, target_score)), 0.0, 1.0)}

static func evaluate_play_rules(active_rule: String, played_cards: Array, context: Dictionary = {}) -> Dictionary:
	var round_num := int(context.get("round_num", 1))
	var eff := _resolve_effective_rule(active_rule, round_num)
	var out := {
		"allowed": true,
		"effective_rule": eff,
		"reason_en": "",
		"reason_cs": "",
		"bonus_chips": 0,
		"gold_delta": 0,
		"score_mult": 1.0,
		"forced_suit": "",
		"player_shield_delta": 0,
		"ai_shield_delta": 0,
		"ai_hp_delta": 0,
		"keg_detonated": false,
		"rule_notes_en": "",
		"rule_notes_cs": "",
	}
	if played_cards.is_empty():
		return out

	var n := played_cards.size()
	match eff:
		"PAPYRUS_AUCTION":
			var gula_cnt := 0
			for c in played_cards:
				if String(c.get("suit", "")) == "GULA":
					gula_cnt += 1
			if gula_cnt > 0:
				out["gold_delta"] = 12 * gula_cnt
				out["bonus_chips"] = 20 * gula_cnt
				out["rule_notes_en"] = "Papyrus Auction: +%d Fl & +%d Score from Gula!" % [out["gold_delta"], out["bonus_chips"]]
				out["rule_notes_cs"] = "Dražba papyrů: +%d Fl & +%d bodů za kule!" % [out["gold_delta"], out["bonus_chips"]]
		"RANK_INVERSION_TIDE":
			var inv_delta := 0
			for c in played_cards:
				var rk := String(c.get("rank", "7"))
				inv_delta += int(INVERTED_CHIP_VALUES.get(rk, 7)) - int(NORMAL_CHIP_VALUES.get(rk, 7))
			out["bonus_chips"] = inv_delta
			out["rule_notes_en"] = "Rank Inversion shift (%+d base chips)" % inv_delta
			out["rule_notes_cs"] = "Obrácená hodnota (%+d zákl. bodů)" % inv_delta
		"SENATE_FILIBUSTER":
			var first_rk := String(played_cards[0].get("rank", "7"))
			if n == 1 and first_rk in ["7", "8", "9", "10"]:
				out["score_mult"] = 0.65
				out["rule_notes_en"] = "Curia Filibuster: Solo number card taxed (x0.65)."
				out["rule_notes_cs"] = "Obstrukce kurie: Samostatná číselná karta zdaněna (x0,65)."
			elif n >= 2:
				out["bonus_chips"] = 30
				out["score_mult"] = 1.2
				out["rule_notes_en"] = "Filibuster Shattered! (+30 chips, x1.2)"
				out["rule_notes_cs"] = "Obstrukce prolomena! (+30 bodů, x1,2)"
		"ASH_COUNTDOWN":
			out["score_mult"] = 1.0 + 0.15 * float(maxi(0, round_num - 1))
			out["rule_notes_en"] = "Ash Hourglass Surge (x%.2f)" % out["score_mult"]
			out["rule_notes_cs"] = "Popelavé hodiny (x%.2f)" % out["score_mult"]
		"FLORIN_BUYOUT":
			out["gold_delta"] = n * 4
			out["rule_notes_en"] = "Golden Goose Dividend (+%d Fl)" % (n * 4)
			out["rule_notes_cs"] = "Dividenda Zlaté husy (+%d Fl)" % (n * 4)
		"TEMPEST_COMBO_CONTRACT":
			if n >= 2:
				out["score_mult"] = 1.35
				out["bonus_chips"] = 15 * n
				out["rule_notes_en"] = "Tempest Volley x1.35!"
				out["rule_notes_cs"] = "Bouřná salva x1,35!"
		"DOUBLE_WAGER_STAKES":
			var jackpot_cards := 0
			for c in played_cards:
				if String(c.get("rank", "")) in ["E", "8"]:
					jackpot_cards += 1
			if jackpot_cards > 0:
				out["gold_delta"] = 15 * jackpot_cards
				out["rule_notes_en"] = "Two-Hats Windfall (+%d Fl!)" % out["gold_delta"]
				out["rule_notes_cs"] = "Dvojitá výhra Dvou klobouků (+%d Fl!)" % out["gold_delta"]
		"ALCHEMIST_TRANSMUTE":
			if round_num % 2 == 0:
				out["bonus_chips"] = 18
				out["rule_notes_en"] = "Alchemical Flux (+18 chips)"
				out["rule_notes_cs"] = "Alchymistický tok (+18 bodů)"
		"NILE_FLOOD_CYCLE":
			var flood_chips := 0
			var flood_gold := 0
			for c in played_cards:
				var s_id := String(c.get("suit", ""))
				if round_num % 2 == 1 and s_id in ["CERVEN", "ZELEN"]:
					flood_chips += 14
				elif round_num % 2 == 0 and s_id == "GULA":
					flood_gold += 5
			out["bonus_chips"] = flood_chips
			out["gold_delta"] = flood_gold
			if flood_chips > 0:
				out["rule_notes_en"] = "Nile Flood Silt (+%d chips)" % flood_chips
				out["rule_notes_cs"] = "Záplava Nilu (+%d bodů)" % flood_chips
			elif flood_gold > 0:
				out["rule_notes_en"] = "Nile Harvest (+%d Fl)" % flood_gold
				out["rule_notes_cs"] = "Sklizeň Nilu (+%d Fl)" % flood_gold
		"BOSPORUS_TOLL":
			var prev_suit := String(context.get("last_suit", ""))
			var streak := int(context.get("repeat_suit_streak", 0))
			var play_suit := String(played_cards[played_cards.size() - 1].get("suit", ""))
			if prev_suit != "" and play_suit != "" and play_suit != prev_suit:
				out["gold_delta"] = 6
				out["bonus_chips"] = 18
				out["rule_notes_en"] = "Strait Rotation Rebate (+6 Fl, +18 pts)"
				out["rule_notes_cs"] = "Obrat barvy v úžině (+6 Fl, +18 b.)"
			elif prev_suit != "" and play_suit == prev_suit and streak >= 2:
				out["gold_delta"] = -4
				out["rule_notes_en"] = "Bosporus Customs Duty (-4 Fl)"
				out["rule_notes_cs"] = "Bosporské clo (-4 Fl)"
		"TOURNEY_CHIVALRY":
			var chiv_chips := 0
			var j_shields := 0
			for c in played_cards:
				var rk := String(c.get("rank", ""))
				if rk in ["D", "H", "K", "E"]:
					chiv_chips += 14
				if rk == "D":
					j_shields += 1
			if n == 1 and String(played_cards[0].get("rank", "")) == "7":
				chiv_chips -= 12
				out["rule_notes_en"] = "Unchained Seven Breaches Lists (-12 Honor)"
				out["rule_notes_cs"] = "Osamocená 7 porušila rytířské právo (-12 b.)"
			elif chiv_chips > 0:
				out["rule_notes_en"] = "Chivalry Honor (+%d pts)" % chiv_chips
				out["rule_notes_cs"] = "Rytířská čest (+%d b.)" % chiv_chips
			out["bonus_chips"] = chiv_chips
			out["player_shield_delta"] = mini(1, j_shields)
		"POWDER_KEG_FUSE":
			var total_before := int(context.get("cards_played_total", 0))
			var detonations := 0
			for k in range(1, n + 1):
				if (total_before + k) % 5 == 0:
					detonations += 1
			if detonations > 0:
				out["bonus_chips"] = 28 * detonations
				out["ai_shield_delta"] = -detonations
				out["ai_hp_delta"] = -detonations
				out["keg_detonated"] = true
				out["rule_notes_en"] = "POWDER KEG BLAST! (+%d pts, -1 Shield/HP)" % out["bonus_chips"]
				out["rule_notes_cs"] = "VÝBUCH SOUDKU PRACHU! (+%d b., -1 štít/HP)" % out["bonus_chips"]
		"SPEAKEASY_CONTRABAND":
			var smuggle_fl := 0
			var smuggle_pts := 0
			for c in played_cards:
				var rk := String(c.get("rank", ""))
				var cls := String(c.get("edition", "NORMAL")).to_upper()
				if rk == "8" or cls == "THIEF":
					smuggle_fl += 8
					smuggle_pts += 20
			if smuggle_fl > 0:
				out["gold_delta"] = smuggle_fl
				out["bonus_chips"] = smuggle_pts
				out["rule_notes_en"] = "Speakeasy Contraband (+%d Fl, +%d pts)" % [smuggle_fl, smuggle_pts]
				out["rule_notes_cs"] = "Pašovaný zisk (+%d Fl, +%d b.)" % [smuggle_fl, smuggle_pts]
		"SCRIBES_MARGINALIA":
			var lit_rank := get_illuminated_rank(round_num)
			var lit_hits := 0
			for c in played_cards:
				if String(c.get("rank", "")) == lit_rank:
					lit_hits += 1
			if lit_hits > 0:
				out["score_mult"] = 1.35
				out["bonus_chips"] = 12 * lit_hits
				out["rule_notes_en"] = "Illuminated Rank [%s] Surge x1.35!" % lit_rank
				out["rule_notes_cs"] = "Zlacená hodnota [%s] x1,35!" % lit_rank
		"FJORD_RAID_TIDE":
			if n >= 2:
				out["bonus_chips"] = 22
				out["gold_delta"] = 5
				out["rule_notes_en"] = "Longship Raid (+22 pts, +5 Fl)!"
				out["rule_notes_cs"] = "Nájezd drakkaru (+22 b., +5 Fl)!"
			elif n == 1 and int(played_cards[0].get("pts", 0)) < 12:
				out["bonus_chips"] = -4
				out["rule_notes_en"] = "Fjord Frost Drag (-4 pts)"
				out["rule_notes_cs"] = "Severský mráz (-4 b.)"
		"RUNESTONE_OATH":
			var rune_hits := 0
			var ace_hits := 0
			for c in played_cards:
				if String(c.get("suit", "")) == "ZELEN" or String(c.get("rank", "")) == "7":
					rune_hits += 1
				if String(c.get("rank", "")) == "E":
					ace_hits += 1
			if round_num % 2 == 1 and rune_hits > 0:
				out["bonus_chips"] = 16 * rune_hits
				out["player_shield_delta"] = 1
				out["rule_notes_en"] = "Runestone Oath (+%d pts, +1 Shield)" % out["bonus_chips"]
				out["rule_notes_cs"] = "Přísaha run (+%d b., +1 Štít)" % out["bonus_chips"]
			elif round_num % 2 == 0 and ace_hits > 0:
				out["score_mult"] = 1.25
				out["rule_notes_en"] = "Runestone Ace Surge x1.25!"
				out["rule_notes_cs"] = "Runový úder Esa x1,25!"
	return out

static func evaluate_draw_rule(active_rule: String, round_num: int, was_penalty: bool, current_gold: int) -> Dictionary:
	var eff := _resolve_effective_rule(active_rule, round_num)
	var out := {
		"effective_rule": eff,
		"gold_delta": 0,
		"score_delta": 0,
		"banner_en": "",
		"banner_cs": "",
	}
	if was_penalty:
		return out
	if eff == "PAPYRUS_AUCTION":
		if current_gold >= 4:
			out["gold_delta"] = -4
			out["banner_en"] = "-4 Fl Papyrus Scroll Tax!"
			out["banner_cs"] = "-4 Fl Daň z papyrového svitku!"
		else:
			out["gold_delta"] = -current_gold
			out["score_delta"] = -8
			out["banner_en"] = "Scroll Arrears (-8 pts)!"
			out["banner_cs"] = "Nedoplatky svitku (-8 b.)!"
	return out

static func step_round_rule(active_rule: String, round_num: int, state: Dictionary = {}) -> Dictionary:
	var eff := _resolve_effective_rule(active_rule, round_num)
	var out := {
		"effective_rule": eff,
		"rotated_suit": "",
		"player_gold_delta": 0,
		"score_delta": 0,
		"ai_shield_delta": 0,
		"fatigue_damage": 0,
		"banner_en": "",
		"banner_cs": "",
	}
	match eff:
		"ALCHEMIST_TRANSMUTE":
			if round_num > 1 and round_num % 2 == 0:
				var cur_suit := String(state.get("active_suit", "CERVEN"))
				var idx := SUIT_CYCLE.find(cur_suit)
				var next_suit: String = String(SUIT_CYCLE[(idx + 1) % SUIT_CYCLE.size()]) if idx >= 0 else "CERVEN"
				out["rotated_suit"] = next_suit
				out["banner_en"] = "Flask Transmutation -> Suit shifts to %s!" % next_suit
				out["banner_cs"] = "Proměna baňky -> Barva se mění na %s!" % next_suit
		"ASH_COUNTDOWN":
			if round_num >= 5:
				out["fatigue_damage"] = 2
				out["banner_en"] = "Ash Hourglass burns both sides for 2 HP!"
				out["banner_cs"] = "Popelavé hodiny pálí oba hráče za 2 HP!"
		"AUDITOR_INTEREST_TAX":
			var hand_sz := int(state.get("player_hand_size", 0))
			if hand_sz > 5:
				if bool(state.get("auditor_tax_waived", false)):
					out["banner_en"] = "Black Ledger Exalted: Excess hand tariff waived!"
					out["banner_cs"] = "Vznešená Černá kniha: Daň za přebytek karet prominuta!"
				else:
					var cur_gold := int(state.get("gold", 6))
					if cur_gold >= 6:
						out["player_gold_delta"] = -6
						out["banner_en"] = "Auditor Vaelen levies -6 Fl excess hand tariff!"
						out["banner_cs"] = "Auditor Vaelen účtuje -6 Fl daň za přeplněnou ruku!"
					else:
						out["player_gold_delta"] = -cur_gold
						out["score_delta"] = -15
						out["banner_en"] = "Auditor Vaelen garnishes -15 pts for unpaid interest!"
						out["banner_cs"] = "Auditor Vaelen strhává -15 b. za nesplacený úrok!"
		"FLORIN_BUYOUT":
			if round_num % 3 == 0:
				out["ai_shield_delta"] = 1
				out["banner_en"] = "Lord Barnabáš hires a velvet shield-bearer (+1 Shield)!"
				out["banner_cs"] = "Pan Barnabáš si najal štítonoše (+1 štít)!"
		"SPEAKEASY_CONTRABAND":
			if int(state.get("gold", 0)) > 120:
				out["ai_shield_delta"] = 1
				out["banner_en"] = "T-Man Raid Alert! Rival gains +1 Shield vs heavy satchel!"
				out["banner_cs"] = "Razie T-Manů! Soupeř získává +1 štít kvůli naditému měšci!"
		"SCRIBES_MARGINALIA":
			var lit := get_illuminated_rank(round_num)
			out["banner_en"] = "Alexandrian Marginalia highlights Rank [%s] this round!" % lit
			out["banner_cs"] = "Alexandrijská marginalie zvýrazňuje hodnotu [%s]!" % lit
	return out

static func score_ai_card_for_personality(card: Dictionary, ctx: Dictionary) -> float:
	var pers := String(ctx.get("npc_personality", ""))
	var rule := _resolve_effective_rule(String(ctx.get("encounter_rule", "")), int(ctx.get("round_num", 1)))
	var r := String(card.get("rank", ""))
	var cls := String(card.get("edition", "NORMAL")).to_upper()
	var pts := float(card.get("pts", 10))
	var ai_hand_sz := int(ctx.get("ai_hand_size", 4))
	var player_hand_sz := int(ctx.get("player_hand_size", 4))
	var adj := 0.0

	# Rule-aware adjustment (ensures AI adapts to Rank Inversion / Tempest / Act VI rotation)
	if rule == "RANK_INVERSION_TIDE":
		if r in ["7", "8", "9"]:
			adj += 28.0
		elif r in ["K", "E"]:
			adj -= 10.0
	elif rule == "TEMPEST_COMBO_CONTRACT" and cls in ["THIEF", "MAGE"]:
		adj += 14.0
	elif rule == "ASH_COUNTDOWN" and r in ["E", "K", "10"]:
		adj += 16.0
	elif rule == "SCRIBES_MARGINALIA" and r == get_illuminated_rank(int(ctx.get("round_num", 1))):
		adj += 22.0
	elif rule == "TOURNEY_CHIVALRY" and r in ["D", "H", "K", "E"]:
		adj += 18.0
	elif rule == "SPEAKEASY_CONTRABAND" and (r == "8" or cls == "THIEF"):
		adj += 18.0

	match pers:
		"WEALTHY_BARON":
			if r in ["K", "10", "E"] or cls == "MERCHANT":
				adj += 24.0
		"NEARSIGHTED_SCRIBE":
			# Misreads pip marks under torchlight: overvalues mid-low pips, occasional glare error on Aces
			if r in ["7", "8", "9"]:
				adj += 15.0
			elif r == "E":
				adj -= 6.0
		"BUREAUCRAT_FILIBUSTER":
			if r in ["8", "H"] or cls == "KNIGHT":
				adj += 26.0
		"SMUGGLER_RACER":
			# Races to empty hand fast; prefers shedding low-point clutter once under 5 cards
			adj += maxf(0.0, 20.0 - pts) + (18.0 if ai_hand_sz <= 3 else 0.0)
		"CLUMSY_HIGHROLLER":
			if r in ["7", "D", "E", "8"]:
				adj += 20.0
		"ALCHEMIST_SAVANT":
			if cls in ["MAGE", "THIEF"] or r in ["H", "D", "10"]:
				adj += 22.0
		"UNINVITED_TAXMAN":
			if r in ["7", "8", "K"] or (player_hand_sz >= 5 and r == "E"):
				adj += 22.0
		"UNNAMED_SCRIBE":
			if r in ["D", "H", "E"] or cls == "MAGE":
				adj += 18.0
		"pravek_scout":
			if r in ["8", "9", "10"]:
				adj += 10.0
			elif r == "E":
				adj -= 4.0
		"pravek_spear":
			if r in ["7", "E", "D"]:
				adj += 22.0
		"pravek_elder":
			if r in ["10", "K", "E", "H"]:
				adj += 20.0
	return adj
