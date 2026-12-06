class_name TutorialDirector
extends RefCounted
## Minimal, Play-First Interactive Onboarding Framework for LIALO v0.4.3.1.
## Design principle: SHOW -> LET THE PLAYER TRY -> SHORT FEEDBACK -> CONTINUE PLAYING.
##   1. TUT_1_FIRST_HAND      — Learn to Play (suit match, rank switch, draw when blocked, finish hand)
##   2. TUT_2_POWER_SPECIALS  — Special Cards (Seven +2, Wild Queen, Knight vs Merchant, Power Card)
##   3. TUT_3_COMBOS_SCORING  — Combos & Slams (stage matching Eights, paired Aces Knockout)
##   4. TUT_4_FIRST_DECK      — Build Your First Deck inside Deck Builder -> real Practice Duel

const LESSON_ORDER: Array[String] = [
	"TUT_1_FIRST_HAND",
	"TUT_2_POWER_SPECIALS",
	"TUT_3_COMBOS_SCORING",
	"TUT_4_FIRST_DECK",
]

const LESSON_REWARD_GOLD := 25

var active_lesson_id: String = ""
var current_step_idx: int = 0
var paused: bool = false
var hint_shown: bool = false
var mistake_count: int = 0
var last_tactical_choice_card: Dictionary = {}


static func get_lesson_catalog(lang: String = "en") -> Array[Dictionary]:
	return [
		{
			"id": "TUT_1_FIRST_HAND",
			"num": 1,
			"kind": "battle",
			"reward_gold": LESSON_REWARD_GOLD,
			"title": LialoI18n.tr_text("1. Learn to Play", "1. Základy Prší", lang),
			"subtitle": LialoI18n.tr_text("Match suit or rank, draw when stuck, and win the hand.", "Barva, hodnota, lízání a výhra prvního duelu.", lang),
			"duration": "~1 min",
		},
		{
			"id": "TUT_2_POWER_SPECIALS",
			"num": 2,
			"kind": "battle",
			"reward_gold": LESSON_REWARD_GOLD,
			"title": LialoI18n.tr_text("2. Special Cards", "2. Speciální karty", lang),
			"subtitle": LialoI18n.tr_text("Seven (+2), Wild Queen, Knight vs. Merchant, and Power Cards.", "Sedma (+2), Svršek, Rytíř vs. Kupec a Mocné karty.", lang),
			"duration": "~2 min",
		},
		{
			"id": "TUT_3_COMBOS_SCORING",
			"num": 3,
			"kind": "battle",
			"reward_gold": LESSON_REWARD_GOLD,
			"title": LialoI18n.tr_text("3. Combos and Slams", "3. Komba a údery", lang),
			"subtitle": LialoI18n.tr_text("Pair matching cards for Combo-Slams and Heart Knockouts.", "Spoj stejné karty do komba a vyřaď soupeře.", lang),
			"duration": "~1 min",
		},
		{
			"id": "TUT_4_FIRST_DECK",
			"num": 4,
			"kind": "deck_builder",
			"reward_gold": LESSON_REWARD_GOLD,
			"title": LialoI18n.tr_text("4. Build Your First Deck", "4. První balíček", lang),
			"subtitle": LialoI18n.tr_text("Inspect cards, pick a starter preset, tweak one choice, and play it.", "Prohlédni karty, zvol šablonu, uprav detail a otestuj balíček.", lang),
			"duration": "~2 min",
		},
	]


static func get_lesson_meta(lesson_id: String, lang: String = "en") -> Dictionary:
	for item in get_lesson_catalog(lang):
		if str(item["id"]) == lesson_id:
			return item
	if lesson_id == "PRACTICE_DUEL":
		return {
			"id": "PRACTICE_DUEL",
			"num": 0,
			"kind": "battle",
			"reward_gold": 0,
			"title": LialoI18n.tr_text("Practice Duel — Deck Test", "Cvičný souboj — Test balíčku", lang),
			"subtitle": LialoI18n.tr_text("Quick 1-round skirmish against Theodoric using your custom build.", "Krátký souboj proti Theodorikovi s tvým vlastním balíčkem.", lang),
			"duration": "~2 min",
		}
	return get_lesson_catalog(lang)[0]


static func is_lesson_completed(prof: Dictionary, lesson_id: String) -> bool:
	var arr = prof.get("completed_tutorial_lessons", [])
	return (arr is Array) and (lesson_id in (arr as Array))


static func count_completed_lessons(prof: Dictionary) -> int:
	var cnt := 0
	for lid in LESSON_ORDER:
		if is_lesson_completed(prof, lid):
			cnt += 1
	return cnt


static func get_next_recommended_lesson(prof: Dictionary) -> String:
	for lid in LESSON_ORDER:
		if not is_lesson_completed(prof, lid):
			return lid
	return LESSON_ORDER[0]


static func mark_lesson_completed(prof: Dictionary, lesson_id: String) -> int:
	var arr: Array = prof.get("completed_tutorial_lessons", []).duplicate() if (prof.get("completed_tutorial_lessons", []) is Array) else []
	var reward := 0
	if not (lesson_id in arr):
		arr.append(lesson_id)
		prof["completed_tutorial_lessons"] = arr
		if lesson_id in LESSON_ORDER:
			reward = LESSON_REWARD_GOLD
			prof["gold"] = int(prof.get("gold", 80)) + reward
		if lesson_id == "TUT_4_FIRST_DECK":
			prof["deck_builder_tutorial_done"] = true
	return reward


func start_lesson(lesson_id: String) -> void:
	active_lesson_id = lesson_id
	current_step_idx = 0
	paused = false
	hint_shown = false
	mistake_count = 0
	last_tactical_choice_card.clear()


func get_step_count() -> int:
	match active_lesson_id:
		"TUT_1_FIRST_HAND":
			return 4
		"TUT_2_POWER_SPECIALS":
			return 4
		"TUT_3_COMBOS_SCORING":
			return 2
		"TUT_4_FIRST_DECK":
			return 4
		_:
			return 0


func get_current_step_spec(lang: String = "en") -> Dictionary:
	var s := current_step_idx
	match active_lesson_id:
		"TUT_1_FIRST_HAND":
			match s:
				0:
					return {
						"expected_action": "play_suit_match",
						"target_kind": "card_rank",
						"target_rank": "10",
						"badge": LialoI18n.tr_text("LESSON 1 • 1/4", "LEKCE 1 • 1/4", lang),
						"title": LialoI18n.tr_text("Match the Suit", "Zahraj stejnou barvu", lang),
						"prompt": LialoI18n.tr_text("Play ♥ 10 onto ♥ 9 to match Hearts.", "Zahraj ♥ 10 na ♥ 9 — barva na barvu.", lang),
						"hint": LialoI18n.tr_text("Click the glowing ♥ 10 in your hand.", "Klikni na zeleně zvýrazněnou ♥ 10 v ruce.", lang),
						"consequence_title": LialoI18n.tr_text("✓ Suit Matched!", "✓ Barva sedí!", lang),
						"consequence_body": LialoI18n.tr_text("Good! ♥ 10 matched Hearts and added +10 pts.", "Skvěle! ♥ 10 sedí na Srdce a přidala +10 bodů.", lang),
					}
				1:
					return {
						"expected_action": "play_rank_match",
						"target_kind": "card_rank",
						"target_rank": "K",
						"badge": LialoI18n.tr_text("LESSON 1 • 2/4", "LEKCE 1 • 2/4", lang),
						"title": LialoI18n.tr_text("Match the Rank", "Přebij stejnou hodnotou", lang),
						"prompt": LialoI18n.tr_text("No Hearts left — play ♣ King onto ♥ King.", "Nemáš Srdce — zahraj ♣ Krále na ♥ Krále.", lang),
						"hint": LialoI18n.tr_text("Click ♣ King to match rank and switch suit to ♣ Acorns.", "Klikni na ♣ Krále — shoda hodnoty změní barvu na ♣ Žaludy.", lang),
						"consequence_title": LialoI18n.tr_text("✓ Rank Matched!", "✓ Hodnota sedí!", lang),
						"consequence_body": LialoI18n.tr_text("Nice! Matching the King shifted the table suit to ♣ Acorns.", "Výborně! Shoda Krále přepnula barvu stolu na ♣ Žaludy.", lang),
					}
				2:
					return {
						"expected_action": "draw_card",
						"target_kind": "draw_deck",
						"target_rank": "",
						"badge": LialoI18n.tr_text("LESSON 1 • 3/4", "LEKCE 1 • 3/4", lang),
						"title": LialoI18n.tr_text("Draw When Blocked", "Lízni kartu", lang),
						"prompt": LialoI18n.tr_text("Nothing matches ♦ 9. Click the Draw Deck or press [S].", "Nic nesedí na ♦ 9. Klikni na balíček nebo stiskni [S].", lang),
						"hint": LialoI18n.tr_text("Click the glowing deck pile on the left (or press [S]).", "Klikni na svítící balíček vlevo (nebo stiskni [S]).", lang),
						"consequence_title": LialoI18n.tr_text("✓ Drawn ♦ 10!", "✓ Dobrána ♦ 10!", lang),
						"consequence_body": LialoI18n.tr_text("Drawing takes your turn, and ♦ 10 now matches ♦ Bells.", "Lízání ukončí tah a nová ♦ 10 už sedí na ♦ Kule.", lang),
					}
				3:
					return {
						"expected_action": "play_finish_hand",
						"target_kind": "any_playable",
						"target_rank": "10",
						"badge": LialoI18n.tr_text("LESSON 1 • 4/4", "LEKCE 1 • 4/4", lang),
						"title": LialoI18n.tr_text("Finish the Hand", "Dokonči hru", lang),
						"prompt": LialoI18n.tr_text("Play ♦ 10 to fill your Chalice and win!", "Zahraj ♦ 10 a vyhraj první duel!", lang),
						"hint": LialoI18n.tr_text("Click the highlighted ♦ 10 in your hand.", "Klikni na zvýrazněnou ♦ 10 v ruce.", lang),
						"consequence_title": LialoI18n.tr_text("✓ First Victory!", "✓ První výhra!", lang),
						"consequence_body": LialoI18n.tr_text("You reached 40 pts — next lesson: Special Cards!", "Dosáhl jsi 40 bodů — další lekce: Speciální karty!", lang),
					}
				_:
					return {
						"expected_action": "complete",
						"target_kind": "none",
						"target_rank": "",
						"badge": LialoI18n.tr_text("LESSON 1 • DONE", "LEKCE 1 • HOTOVO", lang),
						"title": LialoI18n.tr_text("Lesson 1 Complete (+25 Fl)", "Lekce 1 splněna (+25 Fl)", lang),
						"prompt": LialoI18n.tr_text("You learned suit, rank, drawing, and scoring.", "Umíš barvu, hodnotu, lízání i výhru.", lang),
						"hint": "",
						"consequence_title": "",
						"consequence_body": "",
					}
		"TUT_2_POWER_SPECIALS":
			match s:
				0:
					return {
						"expected_action": "play_seven",
						"target_kind": "card_rank",
						"target_rank": "7",
						"badge": LialoI18n.tr_text("LESSON 2 • 1/4", "LEKCE 2 • 1/4", lang),
						"title": LialoI18n.tr_text("Seven Attack", "Sedma (+2)", lang),
						"prompt": LialoI18n.tr_text("7: The next player draws two cards. Play ♥ 7.", "7: Soupeř lízne +2 karty. Zahraj ♥ 7.", lang),
						"hint": LialoI18n.tr_text("Click ♥ 7 in your hand.", "Klikni na ♥ 7 v ruce.", lang),
						"consequence_title": LialoI18n.tr_text("✓ Seven Landed!", "✓ Sedma zahrána!", lang),
						"consequence_body": LialoI18n.tr_text("Theodoric couldn't stack a 7 and had to draw +2.", "Theodorik neměl Sedmu a musel líznout +2.", lang),
					}
				1:
					return {
						"expected_action": "play_queen_suit",
						"target_kind": "card_rank",
						"target_rank": "H",
						"badge": LialoI18n.tr_text("LESSON 2 • 2/4", "LEKCE 2 • 2/4", lang),
						"title": LialoI18n.tr_text("Wild Queen", "Svršek mění barvu", lang),
						"prompt": LialoI18n.tr_text("Queen plays on anything. Play ♥ H and pick ♣ Acorns.", "Svršek jde na vše. Zahraj ho a vyber ♣ Žaludy.", lang),
						"hint": LialoI18n.tr_text("Play Queen (H), then click ♣ Acorns to match your hand.", "Vylož Svrška (H) a klikni na ♣ Žaludy podle své ruky.", lang),
						"consequence_title": LialoI18n.tr_text("✓ Suit Changed!", "✓ Barva změněna!", lang),
						"consequence_body": LialoI18n.tr_text("Wild Queens let you steer the table into suits you hold.", "Svršek ti dovolí nastavit barvu podle karet v ruce.", lang),
					}
				2:
					return {
						"expected_action": "choose_tactical_card",
						"target_kind": "tactical_pair",
						"target_rank": "",
						"badge": LialoI18n.tr_text("LESSON 2 • 3/4", "LEKCE 2 • 3/4", lang),
						"title": LialoI18n.tr_text("Knight vs. Merchant", "Rytíř vs. Kupec", lang),
						"prompt": LialoI18n.tr_text("Both fit: play ♣ 8 (Shield) or ♣ 10 (Gold & Points).", "Obojí platí: zahraj ♣ 8 (Štít) nebo ♣ 10 (Zlato & Body).", lang),
						"hint": LialoI18n.tr_text("Knight guards your Hearts; Merchant pays bonus Florins.", "Rytíř nabíjí Štít; Kupec dává extra zlaťáky.", lang),
						"consequence_title": LialoI18n.tr_text("✓ Choice Played!", "✓ Volba zahrána!", lang),
						"consequence_body": LialoI18n.tr_text("Classes add tactical roles to normal ranks.", "Třídy přidávají běžným kartám vlastní efekty.", lang),
					}
				3:
					return {
						"expected_action": "play_power_card",
						"target_kind": "power_card",
						"target_rank": "PWR",
						"badge": LialoI18n.tr_text("LESSON 2 • 4/4", "LEKCE 2 • 4/4", lang),
						"title": LialoI18n.tr_text("Power Card", "Mocná karta", lang),
						"prompt": LialoI18n.tr_text("Play Seer's Oracle and pick any suit to finish.", "Zahraj Věštcovo oko a vyber barvu.", lang),
						"hint": LialoI18n.tr_text("Click the gold-framed Seer's Oracle card in your hand.", "Klikni na zlatě orámovanou Mocnou kartu v ruce.", lang),
						"consequence_title": LialoI18n.tr_text("✓ Power Card Cast!", "✓ Kouzlo sesláno!", lang),
						"consequence_body": LialoI18n.tr_text("Power Cards swing rounds — next lesson: Combos!", "Mocné karty otáčejí kola — dál: Komba!", lang),
					}
				_:
					return {
						"expected_action": "complete",
						"target_kind": "none",
						"target_rank": "",
						"badge": LialoI18n.tr_text("LESSON 2 • DONE", "LEKCE 2 • HOTOVO", lang),
						"title": LialoI18n.tr_text("Lesson 2 Complete (+25 Fl)", "Lekce 2 splněna (+25 Fl)", lang),
						"prompt": LialoI18n.tr_text("Specials & Power Cards unlocked.", "Speciální a Mocné karty zvládnuty.", lang),
						"hint": "",
						"consequence_title": "",
						"consequence_body": "",
					}
		"TUT_3_COMBOS_SCORING":
			match s:
				0:
					return {
						"expected_action": "slam_eight_combo",
						"target_kind": "combo_rank",
						"target_rank": "8",
						"badge": LialoI18n.tr_text("LESSON 3 • 1/2", "LEKCE 3 • 1/2", lang),
						"title": LialoI18n.tr_text("Stage & Slam a Combo", "Spoj karty do Komba", lang),
						"prompt": LialoI18n.tr_text("Try selecting both 8s (click or [E]), then Slam Combo.", "Označ obě 8 (klikem nebo [E]) a odpal Kombo.", lang),
						"hint": LialoI18n.tr_text("Click ♥ 8, click ♠ 8, then click SLAM or press [W].", "Klikni na ♥ 8, klikni na ♠ 8 a stiskni [W] nebo SLAM.", lang),
						"consequence_title": LialoI18n.tr_text("✓ 2× Combo-Slam!", "✓ 2× Kombo úder!", lang),
						"consequence_body": LialoI18n.tr_text("Pairing two 8s multiplied your score and cleared two cards in one turn!", "Dvojice osmiček znásobila body a ušetřila tah!", lang),
					}
				1:
					return {
						"expected_action": "slam_ace_combo",
						"target_kind": "combo_rank",
						"target_rank": "E",
						"badge": LialoI18n.tr_text("LESSON 3 • 2/2", "LEKCE 3 • 2/2", lang),
						"title": LialoI18n.tr_text("Ace Knockout", "Kombo Es na Srdce", lang),
						"prompt": LialoI18n.tr_text("Select both Aces (E) and Slam to shatter 2 Rival Hearts!", "Označ obě Esa (E) a odpal je do soupeřových Srdcí!", lang),
						"hint": LialoI18n.tr_text("Select ♥ Ace and ♣ Ace together, then Slam to knock Theodoric out.", "Vyber obě Esa (♥E a ♣E) dohromady a odpal je.", lang),
						"consequence_title": LialoI18n.tr_text("✓ Knockout Victory!", "✓ Výhra vyřazením!", lang),
						"consequence_body": LialoI18n.tr_text("Paired Aces win instantly even when behind on Chalice points.", "Dvojice Es dokáže okamžitě vyhrát souboj.", lang),
					}
				_:
					return {
						"expected_action": "complete",
						"target_kind": "none",
						"target_rank": "",
						"badge": LialoI18n.tr_text("LESSON 3 • DONE", "LEKCE 3 • HOTOVO", lang),
						"title": LialoI18n.tr_text("Lesson 3 Complete (+25 Fl)", "Lekce 3 splněna (+25 Fl)", lang),
						"prompt": LialoI18n.tr_text("Next: build your first custom deck.", "Další krok: sestavení vlastního balíčku.", lang),
						"hint": "",
						"consequence_title": "",
						"consequence_body": "",
					}
		"TUT_4_FIRST_DECK":
			match s:
				0:
					return {
						"expected_action": "deck_inspect_card",
						"target_kind": "deck_cards",
						"badge": LialoI18n.tr_text("LESSON 4 • 1/4", "LEKCE 4 • 1/4", lang),
						"title": LialoI18n.tr_text("Inspect Any Card", "Prohlédni si kartu", lang),
						"prompt": LialoI18n.tr_text("Click any card on the left to see its plain guide on the right.", "Klikni na libovolnou kartu vlevo pro její popis vpravo.", lang),
						"hint": LialoI18n.tr_text("Tap any card button or '?' icon in Available Cards.", "Klikni na libovolnou kartu v sekci Dostupné karty.", lang),
						"consequence_title": "",
						"consequence_body": "",
					}
				1:
					return {
						"expected_action": "deck_select_preset",
						"target_kind": "deck_presets",
						"badge": LialoI18n.tr_text("LESSON 4 • 2/4", "LEKCE 4 • 2/4", lang),
						"title": LialoI18n.tr_text("Pick a Beginner Build", "Zvol šablonu balíčku", lang),
						"prompt": LialoI18n.tr_text("Click any Beginner Build above to load a ready strategy.", "Vyber nahoře jednu ze 3 doporučených sestav.", lang),
						"hint": LialoI18n.tr_text("Notice how Current Deck and Strategy update right away.", "Sleduj vpravo okamžitou změnu strategie i platnosti.", lang),
						"consequence_title": "",
						"consequence_body": "",
					}
				2:
					return {
						"expected_action": "deck_customize_one",
						"target_kind": "deck_customize",
						"badge": LialoI18n.tr_text("LESSON 4 • 3/4", "LEKCE 4 • 3/4", lang),
						"title": LialoI18n.tr_text("Tweak One Card", "Uprav jednu kartu", lang),
						"prompt": LialoI18n.tr_text("Change a card's Class (Step 2) or toggle a Power Card (Step 3).", "Změň třídu karty (Krok 2) nebo Mocnou kartu (Krok 3).", lang),
						"hint": LialoI18n.tr_text("Check '✓ Valid' in Current Deck on the right.", "Vpravo vidíš stav platnosti '✓ Platný'.", lang),
						"consequence_title": "",
						"consequence_body": "",
					}
				3:
					return {
						"expected_action": "deck_launch_practice",
						"target_kind": "deck_practice",
						"badge": LialoI18n.tr_text("LESSON 4 • 4/4", "LEKCE 4 • 4/4", lang),
						"title": LialoI18n.tr_text("Play Your Build", "Vyzkoušej svůj balíček", lang),
						"prompt": LialoI18n.tr_text("Click '⚔ Test Deck in Practice Duel' to play with what you built!", "Klikni na '⚔ Vyzkoušet v cvičném duelu' a rovnou si zahraj!", lang),
						"hint": LialoI18n.tr_text("All Class changes and Power Cards carry straight into battle.", "Všechny úpravy i Mocné karty se přenesou přímo do duelu.", lang),
						"consequence_title": "",
						"consequence_body": "",
					}
				_:
					return {
						"expected_action": "complete",
						"target_kind": "none",
						"badge": LialoI18n.tr_text("LESSON 4 • DONE", "LEKCE 4 • HOTOVO", lang),
						"title": LialoI18n.tr_text("Deck Ready", "Balíček připraven", lang),
						"prompt": LialoI18n.tr_text("Jump into Campaign anytime!", "Můžeš vyrazit do Kampaně!", lang),
						"hint": "",
						"consequence_title": "",
						"consequence_body": "",
					}
		"PRACTICE_DUEL":
			return {
				"expected_action": "practice_freeplay",
				"target_kind": "none",
				"badge": LialoI18n.tr_text("PRACTICE DUEL", "CVIČNÝ DUEL", lang),
				"title": LialoI18n.tr_text("Your Custom Deck Live", "Tvůj balíček v akci", lang),
				"prompt": LialoI18n.tr_text("Reach 45 pts or 0 ♥ HP against Theodoric using your build.", "Dosáhni 45 bodů nebo 0 ♥ HP proti Theodorikovi.", lang),
				"hint": LialoI18n.tr_text("All your Power Cards and Class edits are active.", "Všechny Mocné karty i Třídy z Deck Builderu jsou aktivní.", lang),
				"consequence_title": "",
				"consequence_body": "",
			}
		_:
			return {}


func validate_attempt(attempt: Dictionary, lang: String = "en") -> Dictionary:
	var spec := get_current_step_spec(lang)
	var exp_act := str(spec.get("expected_action", ""))
	var act_type := str(attempt.get("action", ""))
	if exp_act == "" or exp_act == "complete" or exp_act == "practice_freeplay":
		return {"accepted": true, "spec": spec}

	var ok := false
	var nudge := ""
	match exp_act:
		"play_suit_match":
			ok = (act_type == "play_card") and bool(attempt.get("playable", false)) and str(attempt.get("rank", "")) == "10"
			if not ok:
				if act_type == "draw_card":
					nudge = LialoI18n.tr_text("No need to draw — ♥ 10 matches Hearts!", "Nemusíš lízat — ♥ 10 sedí na Srdce!", lang)
				else:
					nudge = LialoI18n.tr_text("Play the highlighted ♥ 10 to match Hearts.", "Zahraj zvýrazněnou ♥ 10 na srdcovou barvu.", lang)
		"play_rank_match":
			ok = (act_type == "play_card") and bool(attempt.get("playable", false)) and str(attempt.get("rank", "")) == "K"
			if not ok:
				nudge = LialoI18n.tr_text("Match the King on top — click ♣ King.", "Přebij hodnotou — klikni na ♣ Krále.", lang)
		"draw_card":
			ok = (act_type == "draw_card")
			if not ok:
				nudge = LialoI18n.tr_text("No card fits — click the glowing Draw Deck (or press [S]).", "Žádná karta nesedí — klikni na balíček (nebo [S]).", lang)
		"play_finish_hand":
			ok = (act_type == "play_card") and bool(attempt.get("playable", false))
			if not ok:
				nudge = LialoI18n.tr_text("Play ♦ 10 to match ♦ Bells and win.", "Zahraj ♦ 10 na ♦ Kule pro výhru.", lang)
		"play_seven":
			ok = (act_type == "play_card") and bool(attempt.get("playable", false)) and str(attempt.get("rank", "")) == "7"
			if not ok:
				nudge = LialoI18n.tr_text("Click ♥ 7 to hit Theodoric with a +2 draw.", "Klikni na ♥ 7 pro útok +2 kartami.", lang)
		"play_queen_suit":
			if act_type == "play_card":
				ok = str(attempt.get("rank", "")) == "H"
				if not ok:
					nudge = LialoI18n.tr_text("Click your Wild Queen (H) first.", "Klikni na Svrška (H).", lang)
			elif act_type == "choose_suit":
				# Teach ♣ Acorns on first try, allow exploration on repeat click instead of trapping
				ok = (str(attempt.get("suit", "")) == "ZALUD") or (mistake_count >= 1)
				if not ok:
					nudge = LialoI18n.tr_text("Pick ♣ Acorns to match the cards in your hand (or click again to explore).", "Zvol ♣ Žaludy podle své ruky (nebo klikni znovu).", lang)
		"choose_tactical_card":
			var rk := str(attempt.get("rank", ""))
			ok = (act_type == "play_card") and bool(attempt.get("playable", false)) and (rk in ["8", "10"])
			if ok:
				last_tactical_choice_card = attempt.duplicate(true)
			else:
				nudge = LialoI18n.tr_text("Pick either ♣ 8 (Shield) or ♣ 10 (Gold & Points).", "Zvol ♣ 8 (Štít) nebo ♣ 10 (Zlato & Body).", lang)
		"play_power_card":
			if act_type == "choose_suit":
				ok = true
			else:
				ok = (act_type == "play_card") and str(attempt.get("power_id", "")) != ""
				if not ok:
					nudge = LialoI18n.tr_text("Play the gold-framed Power Card in your hand.", "Zahraj zlatou Mocnou kartu z ruky.", lang)
		"slam_eight_combo":
			var srks: Array = attempt.get("ranks", [])
			ok = (act_type == "slam_combo") and srks.size() >= 2 and str(srks[0]) == "8"
			if not ok:
				nudge = LialoI18n.tr_text("Select BOTH 8s first, then Slam Combo (or press [W]).", "Označ OBĚ Osmičky a pak odpal Kombo (nebo [W]).", lang)
		"slam_ace_combo":
			var arks: Array = attempt.get("ranks", [])
			ok = (act_type == "slam_combo") and arks.size() >= 2 and str(arks[0]) == "E"
			if not ok:
				nudge = LialoI18n.tr_text("Select BOTH Aces (E) first, then Slam!", "Označ OBĚ Esa (E) a pak odpal Kombo!", lang)
		"deck_inspect_card":
			ok = (act_type in ["card_inspected", "preset_applied", "class_changed", "power_equipped"])
		"deck_select_preset", "deck_select_preset_or_class":
			ok = (act_type in ["preset_applied", "class_changed"])
		"deck_customize_one", "deck_equip_power":
			ok = (act_type in ["class_changed", "power_equipped"])
		"deck_launch_practice", "deck_check_relic_or_seal":
			ok = (act_type in ["practice_duel", "deck_saved"])

	if not ok:
		mistake_count += 1
		if mistake_count >= 2:
			hint_shown = true
		var title_txt := LialoI18n.tr_text("Try this move instead", "Zkus tenhle tah", lang)
		var final_body := str(spec.get("hint", "")) if (mistake_count >= 2 and str(spec.get("hint", "")) != "") else nudge
		return {
			"accepted": false,
			"nudge_level": mini(mistake_count, 3),
			"offer_demo": mistake_count >= 3,
			"nudge_title": title_txt,
			"nudge_body": final_body,
			"spec": spec,
		}

	return {
		"accepted": true,
		"spec": spec,
	}


func get_tactical_choice_summary(lang: String = "en") -> Dictionary:
	var rk := str(last_tactical_choice_card.get("rank", "8"))
	if rk == "8":
		return {
			"title": LialoI18n.tr_text("✓ Knight ♣ 8 (+1/3 Shield)", "✓ Rytíř ♣ 8 (+1/3 Štítu)", lang),
			"body": LialoI18n.tr_text("Knight builds Shield defense (3 Knights block rival attacks), while ♣ 10 pays Florins.", "Rytíř nabíjí Štít proti útokům; ♣ 10 by místo toho vydělala zlaťáky.", lang),
		}
	return {
		"title": LialoI18n.tr_text("✓ Merchant ♣ 10 (+6g & Points)", "✓ Kupec ♣ 10 (+6g a body)", lang),
		"body": LialoI18n.tr_text("Merchant cashed in gold and points now, while ♣ 8 builds defense.", "Kupec dal hned zlato a body; ♣ 8 by nabila Štít.", lang),
	}
