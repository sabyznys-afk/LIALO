class_name TutorialDirector
extends RefCounted
## Reusable Interactive Onboarding & Tutorial Framework for LIALO v0.4.3.
## Splits onboarding into 4 focused interactive lessons + Practice Duel:
##   1. TUT_1_FIRST_HAND      — Basics: hand, suit match, rank match, drawing, opponent state, Chalice goal.
##   2. TUT_2_POWER_SPECIALS  — Specials: 7 (+2 draw), Queen suit control, 2-card tactical choice, Power Cards.
##   3. TUT_3_COMBOS_SCORING  — Combos & Tempo: staging multi-card slams, multiplier vs solo, Ace heart strike.
##   4. TUT_4_FIRST_DECK      — Guided Deck Builder walkthrough + immediate Practice Duel test.
## Also provides PRACTICE_DUEL for Deck Builder 1-click deck testing.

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
			"title": LialoI18n.tr_text("1. The First Hand", "1. První rozdání", lang),
			"subtitle": LialoI18n.tr_text("Hand, turns, matching suit or rank, drawing, and winning your first duel.", "Karty v ruce, tahy, barva či hodnota, lízání a základní cíl souboje.", lang),
			"duration": "~2 min",
		},
		{
			"id": "TUT_2_POWER_SPECIALS",
			"num": 2,
			"kind": "battle",
			"reward_gold": LESSON_REWARD_GOLD,
			"title": LialoI18n.tr_text("2. Power Cards & Specials", "2. Speciální a Mocné karty", lang),
			"subtitle": LialoI18n.tr_text("Seven (+2 penalty), Queen suit control, tactical choices, and Power Cards.", "Sedma (+2 karty), Svršek (změna barvy), taktická volba a Mocné karty.", lang),
			"duration": "~2 min",
		},
		{
			"id": "TUT_3_COMBOS_SCORING",
			"num": 3,
			"kind": "battle",
			"reward_gold": LESSON_REWARD_GOLD,
			"title": LialoI18n.tr_text("3. Combos, Slams & Scoring", "3. Komba, Údery a Skóre", lang),
			"subtitle": LialoI18n.tr_text("Stage multiple matching cards, slam score multipliers, and strike rival Hearts.", "Spoj více karet do komba, znásob body a zaútoč na soupeřova Srdce.", lang),
			"duration": "~2 min",
		},
		{
			"id": "TUT_4_FIRST_DECK",
			"num": 4,
			"kind": "deck_builder",
			"reward_gold": LESSON_REWARD_GOLD,
			"title": LialoI18n.tr_text("4. Build Your First Deck", "4. Sestav svůj první balíček", lang),
			"subtitle": LialoI18n.tr_text("Learn card categories, pick a strategy, build a valid deck, and test it live.", "Poznej druhy karet, vyber strategii, sestav balíček a rovnou ho vyzkoušej.", lang),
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
			"subtitle": LialoI18n.tr_text("Short 1-round skirmish against Theodoric to test your custom deck.", "Krátký cvičný duel proti Theodorikovi na vyzkoušení tvého balíčku.", lang),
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
			return 3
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
						"badge": LialoI18n.tr_text("LESSON 1 • STEP 1/4", "LEKCE 1 • KROK 1/4", lang),
						"title": LialoI18n.tr_text("Play a Card Matching the Table Suit", "Zahraj kartu stejné barvy", lang),
						"prompt": LialoI18n.tr_text("The discard pile shows ♥ Nine. Click or press [W] on ♥ Ten to match the Hearts suit and fill your Chalice.", "Na stole leží ♥ Devítka. Klikni na ♥ Desítku nebo stiskni [W] — shoda barvy ti přidá body do Kalicha.", lang),
						"hint": LialoI18n.tr_text("Look for the glowing green-bordered ♥ Ten in your hand and click it to throw it onto the center pile.", "Najdi v ruce zeleně zářící ♥ Desítku a klikni na ni pro vyložení doprostřed stolu.", lang),
						"consequence_title": LialoI18n.tr_text("Suit Matched! +10 pts to Your Chalice", "Barva sedí! +10 bodů do Kalicha", lang),
						"consequence_body": LialoI18n.tr_text("Every card you play pours its point value toward the Chalice goal. Watch Theodoric's hand and response next!", "Každá zahraná karta plní tvůj Kalich k cíli souboje. Sleduj, jak soupeř odpoví!", lang),
					}
				1:
					return {
						"expected_action": "play_rank_match",
						"target_kind": "card_rank",
						"target_rank": "K",
						"badge": LialoI18n.tr_text("LESSON 1 • STEP 2/4", "LEKCE 1 • KROK 2/4", lang),
						"title": LialoI18n.tr_text("Match by Rank When You Lack the Suit", "Přebij stejnou hodnotou, když nemáš barvu", lang),
						"prompt": LialoI18n.tr_text("Theodoric played ♥ King! You have no Hearts left — play your ♣ Acorn King instead to match its Rank.", "Theodorik zahrál ♥ Krále! Nemáš žádné Srdce — zahraj ♣ Žaludového Krále stejné hodnoty.", lang),
						"hint": LialoI18n.tr_text("Even if suits differ, matching the rank (King on King) is always legal and changes the active suit to ♣ Acorns.", "I když se barvy liší, stejná hodnota (Král na Krále) vždy platí a změní aktivní barvu na ♣ Žaludy.", lang),
						"consequence_title": LialoI18n.tr_text("Rank Matched & Suit Shifted to ♣ Acorns!", "Hodnota sedí a barva změněna na ♣ Žaludy!", lang),
						"consequence_body": LialoI18n.tr_text("Matching ranks lets you escape bad suits and steer the table in your favor.", "Shoda hodnoty tě vysvobodí ze špatné barvy a převezme kontrolu nad stolem.", lang),
					}
				2:
					return {
						"expected_action": "draw_card",
						"target_kind": "draw_deck",
						"badge": LialoI18n.tr_text("LESSON 1 • STEP 3/4", "LEKCE 1 • KROK 3/4", lang),
						"title": LialoI18n.tr_text("Draw From the Deck When Blocked", "Lízni kartu, když nemůžeš hrát", lang),
						"prompt": LialoI18n.tr_text("No card in hand matches ♦ Nine or Bells. Click the glowing Draw Deck (or press [S]) to draw a fresh card.", "Žádná karta v ruce nesedí na ♦ Kule ani Devítku. Klikni na dobírací balíček (nebo stiskni [S]).", lang),
						"hint": LialoI18n.tr_text("Notice the top bar: you can always see the active suit, your Chalice progress, and the opponent's remaining cards.", "Všimni si horní lišty: vždy vidíš aktivní barvu, skóre Kalicha i počet karet soupeře.", lang),
						"consequence_title": LialoI18n.tr_text("Drawn ♦ Ten — Now You Have a Play!", "Lízl jsi ♦ Desítku — můžeš hrát!", lang),
						"consequence_body": LialoI18n.tr_text("Drawing ends your turn, but the card you picked up now matches ♦ Bells for your finishing blow.", "Lízání ukončí tah, ale nová karta ti rovnou sedí do barvy pro další úder.", lang),
					}
				_:
					return {
						"expected_action": "play_finish_hand",
						"target_kind": "any_playable",
						"badge": LialoI18n.tr_text("LESSON 1 • STEP 4/4", "LEKCE 1 • KROK 4/4", lang),
						"title": LialoI18n.tr_text("Win the Duel — Reach the Chalice Goal", "Vyhraj první souboj — naplň Kalich", lang),
						"prompt": LialoI18n.tr_text("Play your matching ♦ card to reach the 40-point Chalice goal and claim your first Tavern Victory!", "Zahraj svou ♦ kartu, dosáhni cíle 40 bodů v Kalichu a vyhraj svůj první duel!", lang),
						"hint": LialoI18n.tr_text("Click your glowing ♦ Ten in hand (or press [W]) to complete Lesson 1.", "Klikni na svítící ♦ Desítku v ruce (nebo stiskni [W]) a dokonči Lekci 1.", lang),
						"consequence_title": LialoI18n.tr_text("Lesson 1 Mastered! (+25 Florins)", "Lekce 1 splněna! (+25 zlaťáků)", lang),
						"consequence_body": LialoI18n.tr_text("You now know hands, suit & rank matching, drawing, and Chalice victory. Next: Special & Power Cards!", "Ovládáš ruku, shodu barvy i hodnoty, lízání a cíl Kalicha. Dále: Speciální a Mocné karty!", lang),
					}
		"TUT_2_POWER_SPECIALS":
			match s:
				0:
					return {
						"expected_action": "play_seven",
						"target_kind": "card_rank",
						"target_rank": "7",
						"badge": LialoI18n.tr_text("LESSON 2 • STEP 1/4", "LEKCE 2 • KROK 1/4", lang),
						"title": LialoI18n.tr_text("Attack With a Seven (+2 Forced Draw)", "Zaútoč Sedmou (soupeř líže +2)", lang),
						"prompt": LialoI18n.tr_text("Sevens force the rival to draw +2 cards and skip their play unless they counter with a 7. Play ♥ Seven now!", "Sedmy nutí soupeře líznout +2 karty, pokud nemá vlastní Sedmu. Zahraj ♥ Sedmičku!", lang),
						"hint": LialoI18n.tr_text("Look for the 7 marked in cyan in your hand and play it onto ♥ Hearts.", "Najdi azurově zvýrazněnou Sedmičku (7) a vylož ji na ♥ Srdce.", lang),
						"consequence_title": LialoI18n.tr_text("Seven Trap Triggered! Rival Drew +2!", "Past Sedma sklapla! Soupeř lízl +2!", lang),
						"consequence_body": LialoI18n.tr_text("When an opponent cannot counter a Seven, they gain extra cards AND you earn a bonus Seven Trap score!", "Když soupeř nemá Sedmu na přebití, přibudou mu karty a ty získáš bonusové body navíc!", lang),
					}
				1:
					return {
						"expected_action": "play_queen_suit",
						"target_kind": "card_rank",
						"target_rank": "H",
						"badge": LialoI18n.tr_text("LESSON 2 • STEP 2/4", "LEKCE 2 • KROK 2/4", lang),
						"title": LialoI18n.tr_text("Play a Wild Queen to Change the Suit", "Zahraj Svrška a vyber barvu", lang),
						"prompt": LialoI18n.tr_text("Queens (H) can be played on any card and let you pick the new suit. Play your Queen and pick ♣ Acorns to match your hand!", "Svršek (H) jde zahrát na cokoliv a mění barvu. Vylož Svrška a zvol ♣ Žaludy!", lang),
						"hint": LialoI18n.tr_text("Play the glowing Queen (H), then click the ♣ Acorn seal in the suit picker because you hold ♣ cards.", "Vylož zářícího Svrška (H) a ve výběru barvy klikni na ♣ Žaludy, které držíš v ruce.", lang),
						"consequence_title": LialoI18n.tr_text("Wild Queen Controlled the Suit!", "Svršek ovládl barvu stolu!", lang),
						"consequence_body": LialoI18n.tr_text("Picking the suit that matches your remaining hand guarantees strong follow-ups next turn.", "Výběrem barvy, kterou máš v ruce, si zajistíš silný tah v dalším kole.", lang),
					}
				2:
					return {
						"expected_action": "choose_tactical_card",
						"target_kind": "tactical_pair",
						"badge": LialoI18n.tr_text("LESSON 2 • STEP 3/4", "LEKCE 2 • KROK 3/4", lang),
						"title": LialoI18n.tr_text("Tactical Choice: Defense vs Points", "Taktická volba: Štít vs Body", lang),
						"prompt": LialoI18n.tr_text("Compare your two playable cards: Knight ♣ 8 builds Defense toward blocking enemy attacks, while Merchant ♣ 10 pays high points & +6g. Pick either!", "Porovnej dvě karty: Rytíř ♣ 8 buduje Štít proti útokům, Kupec ♣ 10 dává body a +6g. Zvol jednu!", lang),
						"hint": LialoI18n.tr_text("Both ♣ 8 and ♣ 10 are valid here! Hover to inspect them and choose whether you want defense or immediate score.", "Obě karty (♣ 8 i ♣ 10) jsou platné! Vyber si mezi obranou a okamžitým ziskem bodů.", lang),
						"consequence_title": LialoI18n.tr_text("Choice Resolved — Consequences Explained!", "Volba vyhodnocena!", lang),
						"consequence_body": LialoI18n.tr_text("Every card class shapes your turn differently: Knights defend, Merchants enrich, Thieves disrupt, and Mages surge.", "Každá třída karty mění hru: Rytíři brání, Kupci vydělávají, Zloději kradou a Mágové nabíjejí sílu.", lang),
					}
				_:
					return {
						"expected_action": "play_power_card",
						"target_kind": "power_card",
						"badge": LialoI18n.tr_text("LESSON 2 • STEP 4/4", "LEKCE 2 • KROK 4/4", lang),
						"title": LialoI18n.tr_text("Unleash Your Arcane Power Card", "Sešli svou Mocnou kartu", lang),
						"prompt": LialoI18n.tr_text("Power Cards carry unique deckbuilding abilities and ignore suit lock when Wild. Play Seer's Oracle now to close out Lesson 2!", "Mocné karty mají unikátní efekty balíčku. Vylož Věštcovo oko (Oracle) a zakonči Lekci 2!", lang),
						"hint": LialoI18n.tr_text("Click the gold-medallion Power Card in your hand to trigger its spell effect and score big!", "Klikni na Mocnou kartu se zlatým medailonem v ruce a spusť její kouzlo!", lang),
						"consequence_title": LialoI18n.tr_text("Lesson 2 Mastered! (+25 Florins)", "Lekce 2 splněna! (+25 zlaťáků)", lang),
						"consequence_body": LialoI18n.tr_text("You now command Sevens, Wild Queens, card classes, and Power Cards. Next: Combo-Slams & Heart Strikes!", "Ovládáš Sedmy, Svršky, třídy karet i Mocné karty. Dále: Kombo údery a zásahy srdcí!", lang),
					}
		"TUT_3_COMBOS_SCORING":
			match s:
				0:
					return {
						"expected_action": "slam_eight_combo",
						"target_kind": "combo_rank",
						"target_rank": "8",
						"badge": LialoI18n.tr_text("LESSON 3 • STEP 1/3", "LEKCE 3 • KROK 1/3", lang),
						"title": LialoI18n.tr_text("Stage & Slam a Multi-Card Combo", "Spoj karty a odpal Kombo-Úder", lang),
						"prompt": LialoI18n.tr_text("You hold two Eights (♥8 & ♠8). Right-click (or [E] / Shift-Click) BOTH Eights to stage them together, then click SLAM COMBO!", "Máš dvě Osmičky (♥8 a ♠8). Pravým klikem (nebo [E]) označ OBĚ naráz a pak klikni na HRÁT KOMBO!", lang),
						"hint": LialoI18n.tr_text("Playing one 8 gives only ~8 pts. Staging 2 matching ranks together multiplies your score AND sheds two cards in one turn!", "Jedna 8 dá jen ~8 bodů. Spojením 2 karet stejné hodnoty získáš násobič skóre a zbavíš se 2 karet v jednom tahu!", lang),
						"consequence_title": LialoI18n.tr_text("Combo-Slam Multiplier Unleashed!", "Kombo násobič odpálen!", lang),
						"consequence_body": LialoI18n.tr_text("Combo-Slams crush solo plays in points AND tempo. Always look for pairs of 8s, Queens, or Aces!", "Kombo údery drtí jednotlivé karty v bodech i tempu. Vždy hledej dvojice osmiček, svršků či es!", lang),
					}
				1:
					return {
						"expected_action": "slam_ace_combo",
						"target_kind": "combo_rank",
						"target_rank": "E",
						"badge": LialoI18n.tr_text("LESSON 3 • STEP 2/3", "LEKCE 3 • KROK 2/3", lang),
						"title": LialoI18n.tr_text("Strike Rival Hearts With Paired Aces", "Udeř do soupeřova srdce dvojicí Es", lang),
						"prompt": LialoI18n.tr_text("Theodoric has only 2 ♥ Hearts left! Stage BOTH Aces (♥E & ♣E) together and SLAM them to win by Heart Knockout!", "Theodorikovi zbývají už jen 2 ♥ Srdce! Označ OBĚ Esa (♥E a ♣E) a odpal kombo pro přímý zásah!", lang),
						"hint": LialoI18n.tr_text("Right-click or press [E] on both Aces in hand, then press [W] or click SLAM COMBO. Each Ace deals direct Heart damage & stuns!", "Pravým klikem nebo [E] označ obě Esa, pak stiskni [W] nebo klikni na HRÁT KOMBO. Každé Eso zasáhne srdce a omráčí soupeře!", lang),
						"consequence_title": LialoI18n.tr_text("Double Ace Strike — Rival Knocked Out!", "Dvojité Eso — Soupeř padl!", lang),
						"consequence_body": LialoI18n.tr_text("Aces win duels even when you trail in Chalice score by shattering rival Hearts and freezing their turn!", "Esa dokážou vyhrát souboj i při nižším skóre tím, že rozdrtí srdce soupeře a zmrazí mu tah!", lang),
					}
				_:
					return {
						"expected_action": "complete",
						"target_kind": "none",
						"badge": LialoI18n.tr_text("LESSON 3 • STEP 3/3", "LEKCE 3 • KROK 3/3", lang),
						"title": LialoI18n.tr_text("Lesson 3 Mastered!", "Lekce 3 splněna!", lang),
						"prompt": LialoI18n.tr_text("You have mastered Combos, Tempo, and Heart Knockouts (+25 Florins earned!). Ready for Lesson 4: Building Your First Deck!", "Ovládáš Komba, Tempo i zásahy Srdcí (+25 zlaťáků!). Dále Lekce 4: Stavba prvního balíčku!", lang),
						"hint": "",
						"consequence_title": "",
						"consequence_body": "",
					}
		"TUT_4_FIRST_DECK":
			match s:
				0:
					return {
						"expected_action": "deck_select_preset_or_class",
						"target_kind": "deck_base",
						"badge": LialoI18n.tr_text("LESSON 4 • STEP 1/4", "LEKCE 4 • KROK 1/4", lang),
						"title": LialoI18n.tr_text("Choose a Strategy Preset or Assign a Card Class", "Zvol strategii nebo nastav třídu karty", lang),
						"prompt": LialoI18n.tr_text("Pick a Beginner Strategy Preset at the top OR click any Royal/Ace card (D–E) to cycle its Class (Knight / Mage / Thief / Merchant).", "Vyber nahoře začátečnickou šablonu NEBO klikni na libovolnou kartu (D–E) a nastav její třídu.", lang),
						"hint": LialoI18n.tr_text("Notice the Deck Strategy panel on the right explaining why matching classes work together!", "Sleduj panel Strategie balíčku vpravo — vysvětluje, proč k sobě stejné třídy pasují!", lang),
						"consequence_title": LialoI18n.tr_text("Strategy Selected — Synergy Updating Live!", "Strategie zvolena — Synergie aktualizovány!", lang),
						"consequence_body": LialoI18n.tr_text("Now let's add a Power Card that supports your strategy.", "Nyní přidejme Mocnou kartu, která tvoji strategii posílí.", lang),
					}
				1:
					return {
						"expected_action": "deck_equip_power",
						"target_kind": "deck_power",
						"badge": LialoI18n.tr_text("LESSON 4 • STEP 2/4", "LEKCE 4 • KROK 2/4", lang),
						"title": LialoI18n.tr_text("Inspect & Equip a Power Card", "Prohlédni a nasaď Mocnou kartu", lang),
						"prompt": LialoI18n.tr_text("Click Step 2 (Power Cards) and equip one of your unlocked Power Cards. Watch the Current Deck & Strategy panels update!", "Přejdi na Krok 2 (Mocné karty) a nasaď jednu ze svých odemčených karet. Sleduj panel vpravo!", lang),
						"hint": LialoI18n.tr_text("Click any unlocked Power Card (like Seer's Oracle or Hex Weaver) to toggle it into your active 3-slot loadout.", "Klikni na odemčenou Mocnou kartu (např. Věštcovo oko nebo Čarodějnou kletbu) a vlož ji do balíčku.", lang),
						"consequence_title": LialoI18n.tr_text("Power Card Added to Current Deck!", "Mocná karta přidána do balíčku!", lang),
						"consequence_body": LialoI18n.tr_text("Every duel seeds your equipped Power Cards into your draw pool.", "V každém souboji dostaneš své Mocné karty rovnou do hry.", lang),
					}
				2:
					return {
						"expected_action": "deck_check_relic_or_seal",
						"target_kind": "deck_relic",
						"badge": LialoI18n.tr_text("LESSON 4 • STEP 3/4", "LEKCE 4 • KROK 3/4", lang),
						"title": LialoI18n.tr_text("Verify Deck Validity & Test Live", "Ověř platnost balíčku a otestuj ho v praxi", lang),
						"prompt": LialoI18n.tr_text("Check the Current Deck validity badge on the right, then click 'Test Deck in Practice Duel' to play with what you built!", "Zkontroluj stav platnosti balíčku vpravo a klikni na 'Vyzkoušet v cvičném duelu'!", lang),
						"hint": LialoI18n.tr_text("The bright green 'Test Deck in Practice Duel' button launches a quick risk-free 1-round skirmish using your exact build.", "Zelené tlačítko 'Vyzkoušet v cvičném duelu' spustí krátký bezrizikový souboj přímo s tvým balíčkem.", lang),
						"consequence_title": LialoI18n.tr_text("Launching Practice Duel With Your Custom Deck!", "Spouštím cvičný duel s tvým balíčkem!", lang),
						"consequence_body": LialoI18n.tr_text("Win or finish the practice hand to claim Lesson 4 mastery (+25 Florins)!", "Dohraj cvičnou partii a získej odměnu za Lekci 4 (+25 zlaťáků)!", lang),
					}
				_:
					return {
						"expected_action": "complete",
						"target_kind": "none",
						"badge": LialoI18n.tr_text("LESSON 4 • COMPLETE", "LEKCE 4 • DOKONČENO", lang),
						"title": LialoI18n.tr_text("Practice Duel Ready", "Cvičný duel připraven", lang),
						"prompt": LialoI18n.tr_text("Your custom deck is ready for the Campaign!", "Tvůj balíček je připraven na Kampaň!", lang),
						"hint": "",
						"consequence_title": "",
						"consequence_body": "",
					}
		"PRACTICE_DUEL":
			return {
				"expected_action": "practice_freeplay",
				"target_kind": "none",
				"badge": LialoI18n.tr_text("PRACTICE DUEL", "CVIČNÝ DUEL", lang),
				"title": LialoI18n.tr_text("Test Your Custom Deck", "Otestuj svůj balíček", lang),
				"prompt": LialoI18n.tr_text("All rules are active! Reach 45 Chalice points or knock Theodoric out to test your synergies risk-free.", "Všechna pravidla jsou aktivní! Dosáhni 45 bodů v Kalichu nebo poraz Theodorika bez rizika ztráty.", lang),
				"hint": LialoI18n.tr_text("Use your Power Cards, Class synergies, and right-click combos just like in Campaign duels.", "Využij své Mocné karty, třídní synergie a komba pravým tlačítkem stejně jako v Kampani.", lang),
				"consequence_title": LialoI18n.tr_text("Deck Tested & Verified!", "Balíček úspěšně otestován!", lang),
				"consequence_body": LialoI18n.tr_text("You can adjust your deck anytime from the Tavern Lobby or before any Campaign duel.", "Balíček můžeš kdykoliv upravit z hlavního menu nebo z mapy před soubojem.", lang),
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
					nudge = LialoI18n.tr_text("No need to draw yet — you have a playable ♥ Ten matching Hearts in your hand!", "Ještě nemusíš lízat — v ruce máš hratelnou ♥ Desítku, která pasuje na ♥ Srdce!", lang)
				else:
					nudge = LialoI18n.tr_text("That card doesn't match ♥ Nine on the table. Click the glowing ♥ Ten in your hand!", "Tato karta nesedí na ♥ Devítku na stole. Klikni na zářící ♥ Desítku!", lang)
		"play_rank_match":
			ok = (act_type == "play_card") and bool(attempt.get("playable", false)) and str(attempt.get("rank", "")) == "K"
			if not ok:
				if act_type == "draw_card":
					nudge = LialoI18n.tr_text("Wait — you don't need to draw! Matching the King's rank (♣ King on ♥ King) is legal.", "Počkej — nemusíš lízat! Můžeš zahrát ♣ Krále na ♥ Krále podle stejné hodnoty.", lang)
				else:
					nudge = LialoI18n.tr_text("That card cannot be played on ♥ King. Select your highlighted ♣ Acorn King!", "Tato karta na ♥ Krále nepasuje. Vyber zvýrazněného ♣ Žaludového Krále!", lang)
		"draw_card":
			ok = (act_type == "draw_card")
			if not ok:
				nudge = LialoI18n.tr_text("None of your cards match ♦ Bells or Rank 9! Click the glowing Draw Deck (or press [S]).", "Žádná z tvých karet nepasuje na ♦ Kule ani Devítku! Klikni na dobírací balíček (nebo [S]).", lang)
		"play_finish_hand":
			ok = (act_type == "play_card") and bool(attempt.get("playable", false))
			if not ok:
				nudge = LialoI18n.tr_text("Play a card matching ♦ Bells (like your newly drawn ♦ Ten) to win the duel!", "Zahraj kartu pasující na ♦ Kule (např. nově dobranou ♦ Desítku) a vyhraj duel!", lang)
		"play_seven":
			ok = (act_type == "play_card") and bool(attempt.get("playable", false)) and str(attempt.get("rank", "")) == "7"
			if not ok:
				nudge = LialoI18n.tr_text("Try the Seven attack! Click your highlighted ♥ Seven (7) to force Theodoric to draw +2.", "Vyzkoušej útok Sedmou! Klikni na zvýrazněnou ♥ Sedmičku (7) — soupeř lízne +2 karty.", lang)
		"play_queen_suit":
			if act_type == "play_card":
				ok = str(attempt.get("rank", "")) == "H"
				if not ok:
					nudge = LialoI18n.tr_text("Click your Wild Queen (H) so you can shift the table suit!", "Klikni na svého Svrška (H), ať můžeš změnit barvu na stole!", lang)
			elif act_type == "choose_suit":
				ok = str(attempt.get("suit", "")) == "ZALUD"
				if not ok:
					nudge = LialoI18n.tr_text("Pick ♣ Acorns! Choosing the suit you already hold in hand gives you guaranteed playable cards next turn.", "Zvol ♣ Žaludy! Výběrem barvy, kterou máš v ruce, získáš jistý tah v dalším kole.", lang)
		"choose_tactical_card":
			var rk := str(attempt.get("rank", ""))
			ok = (act_type == "play_card") and bool(attempt.get("playable", false)) and (rk in ["8", "10"])
			if ok:
				last_tactical_choice_card = attempt.duplicate(true)
			else:
				nudge = LialoI18n.tr_text("Choose either ♣ 8 (Defense Shield) or ♣ 10 (Merchant Gold & Points) to see how their consequences differ!", "Vyber buď ♣ 8 (Štít na obranu) nebo ♣ 10 (Kupec pro zlato a body) a podívej se na rozdíl!", lang)
		"play_power_card":
			ok = (act_type == "play_card") and str(attempt.get("power_id", "")) != ""
			if not ok:
				nudge = LialoI18n.tr_text("Select your gold-medallion Power Card in hand to unleash its spell!", "Vyber z ruky Mocnou kartu se zlatým medailonem a sešli její kouzlo!", lang)
		"slam_eight_combo":
			var srks: Array = attempt.get("ranks", [])
			ok = (act_type == "slam_combo") and srks.size() >= 2 and str(srks[0]) == "8"
			if not ok:
				if act_type == "play_card" and str(attempt.get("rank", "")) == "8":
					nudge = LialoI18n.tr_text("Don't play a single 8 alone! Right-click (or [E]) BOTH Eights first so they multiply together as a Combo-Slam!", "Nehraj Osmičku samotnou! Pravým klikem (nebo [E]) označ OBĚ Osmičky dohromady pro silnější Kombo!", lang)
				else:
					nudge = LialoI18n.tr_text("Stage BOTH Eights (Right-click or [E]), then click SLAM COMBO!", "Označ OBĚ Osmičky (pravým klikem nebo [E]) a poté klikni na HRÁT KOMBO!", lang)
		"slam_ace_combo":
			var arks: Array = attempt.get("ranks", [])
			ok = (act_type == "slam_combo") and arks.size() >= 2 and str(arks[0]) == "E"
			if not ok:
				if act_type == "play_card" and str(attempt.get("rank", "")) == "E":
					nudge = LialoI18n.tr_text("Stage BOTH Aces together (Right-click or [E]) to shatter both of Theodoric's remaining Hearts at once!", "Označ OBĚ Esa dohromady (pravým klikem nebo [E]), ať Theodorikovi prorazíš obě zbývající Srdce najednou!", lang)
				else:
					nudge = LialoI18n.tr_text("Stage BOTH Aces (E) together and SLAM them to win by Knockout!", "Označ OBĚ Esa (E) dohromady a odpal je pro výhru vyřazením!", lang)
		"deck_select_preset_or_class":
			ok = (act_type in ["preset_applied", "class_changed"])
		"deck_equip_power":
			ok = (act_type == "power_equipped")
		"deck_check_relic_or_seal":
			ok = (act_type in ["practice_duel", "deck_saved"])

	if not ok:
		mistake_count += 1
		if mistake_count >= 2:
			hint_shown = true
		return {
			"accepted": false,
			"nudge_title": LialoI18n.tr_text("Almost! Let's try the highlighted move", "Skoro! Zkus zvýrazněný tah", lang),
			"nudge_body": nudge,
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
			"title": LialoI18n.tr_text("Defensive Choice: Knight ♣ 8 (+1/3 Shield + Stays Safe)", "Obranná volba: Rytíř ♣ 8 (+1/3 Štítu)", lang),
			"body": LialoI18n.tr_text("You chose defense! 3 Knight plays build a full Shield barrier that blocks and reflects rival attacks, whereas ♣ 10 would have paid more gold and points up front.", "Zvolil jsi obranu! 3 karty Rytíře vytvoří Štít, který blokuje a vrací útoky soupeře. ♣ 10 by naopak přinesla více zlata a bodů hned.", lang),
		}
	return {
		"title": LialoI18n.tr_text("Aggressive Economy Choice: Merchant ♣ 10 (+16 pts & +6g)", "Ekonomická volba: Kupec ♣ 10 (+16 b. a +6g)", lang),
		"body": LialoI18n.tr_text("You cashed in immediate Chalice points and extra Florins! In contrast, ♣ 8 would have charged your Knight Shield for later defense.", "Získal jsi okamžité body do Kalicha a zlaťáky! Naproti tomu ♣ 8 by nabila tvůj Rytířský štít na obranu.", lang),
	}
