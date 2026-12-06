class_name LoreCodexData
extends RefCounted
## Canonical Lore Bible registry for LIALO v0.4.0:
## 5 Factions + Reputation tiers, 6 Timeline anchors, 25 Collectible Lore Fragments,
## 20 Character Dossiers, and Act VI (Sixth Locked Door) unlock logic.

const ACT_VI_LORE_THRESHOLD := 15
const ALL_ERAS := ["antika", "rim", "stredovek", "objavy", "prohibicia"]

const FACTIONS := {
	"FAC_SOLAR_SCRIBES": {
		"id": "FAC_SOLAR_SCRIBES",
		"era_id": "antika",
		"suit": "GULA",
		"name_en": "The Solar Scribes of Karnak",
		"name_cs": "Sluneční písaři z Karnaku",
		"motto_en": "Nothing endures unless carved in weight.",
		"motto_cs": "Nic nepřetrvá, není-li vytesáno s váhou.",
		"summary_en": "Keepers of papyrus tallies, draw-taxes, and solar prophecy bound to Ramesses II.",
		"summary_cs": "Strážci papyrových soupisů, dobíracích daní a slunečních věšteb vázaných na Ramesse II.",
		"rival_id": "FAC_IRON_CURIA",
		"accent": Color("#E0A938"),
	},
	"FAC_IRON_CURIA": {
		"id": "FAC_IRON_CURIA",
		"era_id": "rim",
		"suit": "ZALUD",
		"name_en": "The Iron Curia",
		"name_cs": "Železná kurie",
		"motto_en": "Procedure outlives the sword.",
		"motto_cs": "Procedura přežije i meč.",
		"summary_en": "Roman constitutional jurists weaponizing legion oaths, filibusters, and oak-leaf shields.",
		"summary_cs": "Římští právníci používající přísahy legií, obstrukce a štíty ze žaludových listů jako zbraň.",
		"rival_id": "FAC_TEMPEST_BRETHREN",
		"accent": Color("#B85042"),
	},
	"FAC_BOHEMIAN_GUILD": {
		"id": "FAC_BOHEMIAN_GUILD",
		"era_id": "stredovek",
		"suit": "CERVEN",
		"name_en": "Bohemian Alchemists' & Minters' Guild",
		"name_cs": "Český cech alchymistů a mincířů",
		"motto_en": "Transmute lead, audit the crown.",
		"motto_cs": "Proměň olovo, zkontroluj korunu.",
		"summary_en": "Masters of Kutná Hora silver grosz, infused cards, and the 1357 Karlštejn Pact.",
		"summary_cs": "Mistři kutnohorského stříbrného groše, infuzí karet a Karlštejnské úmluvy z roku 1357.",
		"rival_id": "FAC_BLACK_LEDGER",
		"accent": Color("#D84C5C"),
	},
	"FAC_TEMPEST_BRETHREN": {
		"id": "FAC_TEMPEST_BRETHREN",
		"era_id": "objavy",
		"suit": "ZELEN",
		"name_en": "Brethren of the Compass",
		"name_cs": "Bratrstvo kompasu",
		"motto_en": "No king owns the tide.",
		"motto_cs": "Žádný král nevlastní příliv.",
		"summary_en": "Privateer navigators and rum-soaked chart thieves who trade in storm-swapped rules.",
		"summary_cs": "Korzáři a zloději map, kteří obchodují s pravidly převrácenými bouří.",
		"rival_id": "FAC_IRON_CURIA",
		"accent": Color("#48A878"),
	},
	"FAC_BLACK_LEDGER": {
		"id": "FAC_BLACK_LEDGER",
		"era_id": "prohibicia",
		"suit": "TIME",
		"name_en": "The Black Ledger Syndicate",
		"name_cs": "Syndikát Černé knihy",
		"motto_en": "Every favor accrues interest.",
		"motto_cs": "Každá laskavost nese úrok.",
		"summary_en": "1929 speakeasy financiers controlling hidden cellar debts, compounding taxes, and stacked sevens.",
		"summary_cs": "Finančníci tajných barů z roku 1929 ovládající sklepní dluhy, úroky a řetězené sedmičky.",
		"rival_id": "FAC_BOHEMIAN_GUILD",
		"accent": Color("#7B88D8"),
	},
}

const TIMELINE_ANCHORS := [
	{
		"id": "TL_ANTIKA",
		"era_id": "antika",
		"date_en": "c. 1279–1213 BC",
		"date_cs": "cca 1279–1213 př. n. l.",
		"title_en": "The Solar Vault of Karnak",
		"title_cs": "Sluneční trezor v Karnaku",
		"summary_en": "Ramesses II inks the First Seal with the Solar Scribes. Ptolemos misfiles his spectacles inside the Eternity Drawer.",
		"summary_cs": "Ramesse II. podepisuje První pečeť u Slunečních písařů. Ptolemos omylem zařadí své brýle do zásuvky věčnosti.",
	},
	{
		"id": "TL_RIM",
		"era_id": "rim",
		"date_en": "49–44 BC",
		"date_cs": "49–44 př. n. l.",
		"title_en": "The Rubicon Decree",
		"title_cs": "Výnos od Rubikonu",
		"summary_en": "Julius Caesar stakes the Second Seal on legion tallies while Senator Vexillus drafts forty-two zoning clauses.",
		"summary_cs": "Julius Caesar vsadí Druhou pečeť na legijní účty a senátor Vexillus sepíše dvaačtyřicet paragrafů o nájmu.",
	},
	{
		"id": "TL_STREDOVEK",
		"era_id": "stredovek",
		"date_en": "1357 AD",
		"date_cs": "1357 n. l.",
		"title_en": "The Karlštejn Confession",
		"title_cs": "Karlštejnská zpověď",
		"summary_en": "King Charles IV commissions Magister Theodoric to bind the Ouroboros Ledger; Lord Barnabáš offers cash for the chapel mortgage.",
		"summary_cs": "Karel IV. pověří Mistra Theodorika vazbou Knihy Úroboru; pan Barnabáš nabídne za hypotéku kaple hotovost.",
	},
	{
		"id": "TL_OBJAVY",
		"era_id": "objavy",
		"date_en": "1718–1720 AD",
		"date_cs": "1718–1720 n. l.",
		"title_en": "The Storm Accord of Port Royal",
		"title_cs": "Bouřná dohoda z Port Royal",
		"summary_en": "Anne Bonny lifts the Fourth Seal inside a rum chest; Barnacle Bob nails the Tavern's spare door to a Caribbean sloop.",
		"summary_cs": "Anne Bonny ukradne Čtvrtou pečeť v truhle s rumem; Barnacle Bob přibije náhradní dveře krčmy na karibskou šalupu.",
	},
	{
		"id": "TL_PROHIBICIA",
		"era_id": "prohibicia",
		"date_en": "1929 AD",
		"date_cs": "1929 n. l.",
		"title_en": "The Midnight Mint Crash",
		"title_cs": "Krach Půlnoční mincovny",
		"summary_en": "Alfonso Capone bolts the Fifth Seal inside a brass speakeasy while Tommy McGinty wins three vault deeds by accident.",
		"summary_cs": "Alfonso Capone zamkne Pátou pečeť v tajném baru a Tommy McGinty omylem vyhraje tři listiny k trezoru.",
	},
	{
		"id": "TL_ACT_VI",
		"era_id": "act_vi",
		"date_en": "Outside Time",
		"date_cs": "Mimo čas",
		"title_en": "The Sixth Locked Door",
		"title_cs": "Šesté zamčené dveře",
		"summary_en": "Beneath the oak table awaits The Unnamed Scribe and the unburned ink of Page Zero.",
		"summary_cs": "Pod dubovým stolem čeká Bezejmenný písař a nespálený inkoust Nulté strany.",
	},
]

const LORE_FRAGMENTS := [
	{
		"id": "LORE_01", "era_id": "antika", "category": "cosmology", "faction_id": "FAC_SOLAR_SCRIBES",
		"title_en": "The Hearth of Five Fires", "title_cs": "Krb pěti ohňů",
		"body_en": "The Ouroboros Tavern burns Karnak cedar, Roman pine, Bohemian oak, Tortuga driftwood, and Chicago coal simultaneously without ever choking the chimney.",
		"body_cs": "V Krčmě Úroboru hoří současně karnacký cedr, římská borovice, český dub, naplavené dřevo z Tortugy i chicagské uhlí, aniž by se komín kdy zadusil.",
		"source_hint_en": "Unlocked by entering Antiquity.", "source_hint_cs": "Odemčeno vstupem do Starověku.",
	},
	{
		"id": "LORE_02", "era_id": "antika", "category": "law", "faction_id": "FAC_SOLAR_SCRIBES",
		"title_en": "Law of Matching Marks", "title_cs": "Zákon shodných znaků",
		"body_en": "Inside the Tavern, fate refuses wild leaps: every played card must echo the reigning Suit (Barva) or Rank (Hodnota), binding kings to ordinary Prší rules.",
		"body_cs": "V krčmě se osud nedá přeskočit: každá zahraná karta musí navázat na barvu nebo hodnotu a spoutat i krále obyčejnými pravidly Prší.",
		"source_hint_en": "Unlocked in Antiquity tutorial or first duel.", "source_hint_cs": "Odemčeno v tutoriálu nebo prvním duelu.",
	},
	{
		"id": "LORE_03", "era_id": "antika", "category": "person", "faction_id": "FAC_SOLAR_SCRIBES",
		"title_en": "Ptolemos' Misplaced Spectacles", "title_cs": "Ztracené brýle písaře Ptolema",
		"body_en": "Archivist Ptolemos accidentally sealed his rock-crystal lenses inside Jar IV. Since 1254 BC he has been squinting at Sevens and swearing they are Kings.",
		"body_cs": "Archivář Ptolemos omylem zapečetil své křišťálové brýle do džbánu IV. Od roku 1254 př. n. l. mžourá na sedmičky a přísahá, že jsou to králové.",
		"source_hint_en": "Encounter Scribe Ptolemos or Antiquities Contract.", "source_hint_cs": "Setkání s Ptolemem nebo vedlejší zakázka Starověku.",
	},
	{
		"id": "LORE_04", "era_id": "antika", "category": "relic", "faction_id": "FAC_SOLAR_SCRIBES",
		"title_en": "The Sun Scarab Stamp", "title_cs": "Pečetidlo Slunečního skarabea",
		"body_en": "Ramesses II traded three obelisks' worth of shadow-hours so his name could outshine dust. The First Seal hums warmest during Gula Belly-chains.",
		"body_cs": "Ramesse II. vyměnil stín tří obelisků, aby jeho jméno přezářilo prach. První pečeť nejvíce hřeje při řetězení kulových karet.",
		"source_hint_en": "Defeat Pharaoh Ramesses II.", "source_hint_cs": "Porazte faraona Ramesse II.",
	},
	{
		"id": "LORE_05", "era_id": "antika", "category": "mystery", "faction_id": "FAC_BLACK_LEDGER",
		"title_en": "The Watermark on Ancient Copper", "title_cs": "Vodoznak na starověké mědi",
		"body_en": "Even Karnak temple tokens excavated below the Nile bear a microscopic coiled serpent — identical to Florins struck in Bohemia three millennia later.",
		"body_cs": "Dokonce i měděné známky z Karnaku nesou mikroskopického svinutého hada — shodného se zlaťáky raženými v Čechách o tři tisíciletí později.",
		"source_hint_en": "Meet Auditor Vaelen in Antiquity.", "source_hint_cs": "Potkejte auditora Vaelena ve Starověku.",
	},
	{
		"id": "LORE_06", "era_id": "rim", "category": "history", "faction_id": "FAC_IRON_CURIA",
		"title_en": "The Forty-Two Zoning Clauses", "title_cs": "Dvaačtyřicet územních paragrafů",
		"body_en": "Senator Marcus Vexillus spent eleven years proving the Ouroboros Tavern lacks a municipal hearth permit. The Tavern moved itself three inches left to invalidate his map.",
		"body_cs": "Senátor Marcus Vexillus strávil jedenáct let dokazováním, že krčma nemá stavební povolení. Krčma se posunula o tři palce doleva a zneplatnila mu mapu.",
		"source_hint_en": "Face Senator Vexillus or Roman Filibuster.", "source_hint_cs": "Čelte senátoru Vexillovi nebo římské obstrukci.",
	},
	{
		"id": "LORE_07", "era_id": "rim", "category": "law", "faction_id": "FAC_IRON_CURIA",
		"title_en": "The Acorn Shield Oath", "title_cs": "Přísaha žaludového štítu",
		"body_en": "Roman knights carve tiny acorns inside their bucklers. A solo card against the Curia pays tribute; only bold multi-card volleys crack the phalanx.",
		"body_cs": "Římští rytíři vyřezávají do štítů drobné žaludy. Osamělá karta platí kurii daň; pouze smělé kombinace prolomí falangu.",
		"source_hint_en": "Complete Roman Forum stage 2+.", "source_hint_cs": "Dokončete 2. fázi Říma.",
	},
	{
		"id": "LORE_08", "era_id": "rim", "category": "relic", "faction_id": "FAC_IRON_CURIA",
		"title_en": "Caesar's Ash-Stamped Die", "title_cs": "Caesarova kostka popela",
		"body_en": "Before crossing the Rubicon, Caesar tossed an acorn die at the Peddler's feet: 'If fate is scripted, let us argue over the footnote.'",
		"body_cs": "Před překročením Rubikonu hodil Caesar k nohám Kramáře žaludovou kostku: ‚Je-li osud psaný, pohádejme se aspoň o poznámku pod čarou.‘",
		"source_hint_en": "Defeat Julius Caesar.", "source_hint_cs": "Porazte Julia Caesara.",
	},
	{
		"id": "LORE_09", "era_id": "rim", "category": "faction", "faction_id": "FAC_IRON_CURIA",
		"title_en": "Curia vs. Compass", "title_cs": "Kurie proti Kompasu",
		"body_en": "Nothing infuriates the Iron Curia more than Brethren sailors ignoring maritime injunctions by turning the table sideways mid-hand.",
		"body_cs": "Nic nerozzuří Železnou kurii víc než námořníci Bratrstva, kteří ignorují soudní příkazy tím, že uprostřed kola otočí stůl bokem.",
		"source_hint_en": "Reach Favored or Hostile with Iron Curia.", "source_hint_cs": "Získejte náklonnost či nepřátelství Železné kurie.",
	},
	{
		"id": "LORE_10", "era_id": "rim", "category": "character", "faction_id": "FAC_BOHEMIAN_GUILD",
		"title_en": "Spirko's First Apron", "title_cs": "Spirkova první zástěra",
		"body_en": "Spirko claims he lost his body arguing whether a Roman Ace beats a Senator's veto. Now he keeps score with bone knuckles and dark humor.",
		"body_cs": "Spirko tvrdí, že o tělo přišel při hádce, zda římské eso přebije senátorské veto. Dnes počítá body klouby prstů a černým humorem.",
		"source_hint_en": "Unlock via Chronicle Codex or Spirko duel dialogue.", "source_hint_cs": "Odemčeno přes Kroniku nebo Spirkův dialog.",
	},
	{
		"id": "LORE_11", "era_id": "stredovek", "category": "history", "faction_id": "FAC_BOHEMIAN_GUILD",
		"title_en": "The 1357 Karlštejn Pact", "title_cs": "Karlštejnská úmluva 1357",
		"body_en": "On the day Charles Bridge's cornerstone was laid, Magister Theodoric bound three drops of lantern oil into the Ouroboros Ledger to anchor Bohemia's peace.",
		"body_cs": "V den položení základního kamene Karlova mostu vázal Mistr Theodorik tři kapky lampového oleje do Knihy Úroboru, aby ukotvil mír v Čechách.",
		"source_hint_en": "Enter Medieval Bohemia.", "source_hint_cs": "Vstupte do Středověkých Čech.",
	},
	{
		"id": "LORE_12", "era_id": "stredovek", "category": "character", "faction_id": "FAC_BOHEMIAN_GUILD",
		"title_en": "Lord Barnabáš' Seven Cloaks", "title_cs": "Sedm plášťů pana Barnabáše",
		"body_en": "Kutná Hora magnate Barnabáš wears seven velvet cloaks, hires a trumpet soloist to announce his draws, and genuinely thinks bribery is basic courtesy.",
		"body_cs": "Kutnohorský boháč Barnabáš nosí sedm sametových plášťů, najímá trubače pro každé tažení karty a úplatek považuje za základní slušnost.",
		"source_hint_en": "Meet Lord Barnabáš of the Golden Goose.", "source_hint_cs": "Setkejte se s panem Barnabášem ze Zlaté husy.",
	},
	{
		"id": "LORE_13", "era_id": "stredovek", "category": "alchemy", "faction_id": "FAC_BOHEMIAN_GUILD",
		"title_en": "Zdislava's Shifting Ink", "title_cs": "Proměnlivý inkoust paní Zdislavy",
		"body_en": "Distilled from silver slag and wormwood, Zdislava's ink refuses to dry in one suit — shifting Hearts into Leaves whenever a candle flickers.",
		"body_cs": "Destilovaný ze stříbrné strusky a pelyňku, Zdislavin inkoust odmítá zaschnout v jedné barvě — mění Srdce v Zelené při každém záchvěvu svíce.",
		"source_hint_en": "Complete Zdislava's Alchemist Side Contract.", "source_hint_cs": "Dokončete vedlejší zakázku paní Zdislavy.",
	},
	{
		"id": "LORE_14", "era_id": "stredovek", "category": "relic", "faction_id": "FAC_BOHEMIAN_GUILD",
		"title_en": "The Prague Crown Accord", "title_cs": "Dohoda Pražské koruny",
		"body_en": "Charles IV never sought immortality for himself; he hoped a mortal scholar would someday outplay the Ledger and set Theodoric free.",
		"body_cs": "Karel IV. nikdy nechtěl nesmrtelnost pro sebe; doufal, že smrtelný učenec jednou Knihu porazí a osvobodí Theodorika.",
		"source_hint_en": "Defeat King Charles IV.", "source_hint_cs": "Porazte krále Karla IV.",
	},
	{
		"id": "LORE_15", "era_id": "stredovek", "category": "mystery", "faction_id": "FAC_BOHEMIAN_GUILD",
		"title_en": "The Unburned Paintbrush", "title_cs": "Nespálený štětec",
		"body_en": "Even in the Dawn ending's blaze, Theodoric's finest sable brush refuses to char — leaving gold leaf flecks along the charred binding.",
		"body_cs": "Dokonce ani v plamenech Úsvitu neshoří Theodorikův nejjemnější štětec — na ohořelé vazbě po něm zůstávají zlaté šupinky.",
		"source_hint_en": "Unlock through Medieval event or Interlude.", "source_hint_cs": "Odemčeno středověkou událostí či mezihrou.",
	},
	{
		"id": "LORE_16", "era_id": "objavy", "category": "history", "faction_id": "FAC_TEMPEST_BRETHREN",
		"title_en": "The Spare Sloop Door", "title_cs": "Náhradní dveře na šalupě",
		"body_en": "Barnacle Bob bolted a mahogany tavern pantry door onto the quarterdeck of Anne Bonny's sloop, letting salty wind howl straight past the bar stools.",
		"body_cs": "Barnacle Bob přibil mahagonové dveře ze spíže přímo na záď šalupy Anne Bonny, takže slaný vítr fičí rovnou kolem barových stoliček.",
		"source_hint_en": "Enter the Age of Discovery.", "source_hint_cs": "Vstupte do Věku objevů.",
	},
	{
		"id": "LORE_17", "era_id": "objavy", "category": "character", "faction_id": "FAC_TEMPEST_BRETHREN",
		"title_en": "Herring Barrels & Seagull Spies", "title_cs": "Sudy se sledi a špehové rackové",
		"body_en": "Barnacle Bob swears every white gull outside the window works for Roman clerks, and therefore deals Queens out of pickled herring brine.",
		"body_cs": "Barnacle Bob přísahá, že každý racek za oknem pracuje pro římské úředníky, a proto rozdává svršky ze sudu s naloženými sledi.",
		"source_hint_en": "Challenge Barnacle Bob's Contraband Run.", "source_hint_cs": "Vyzvěte Barnacle Boba v pašeráckém běhu.",
	},
	{
		"id": "LORE_18", "era_id": "objavy", "category": "relic", "faction_id": "FAC_TEMPEST_BRETHREN",
		"title_en": "Anne Bonny's Wager", "title_cs": "Sázka Anne Bonny",
		"body_en": "Bonny didn't steal the Fourth Seal for treasure — she stole it so nobody on Earth or Sea could ever call her crew 'accounted for'.",
		"body_cs": "Anne Bonny neukradla Čtvrtou pečeť kvůli zlatu — ukradla ji, aby její posádku nikdo na zemi ani na moři nemohl ‚zaúčtovat‘.",
		"source_hint_en": "Defeat Pirate Queen Anne Bonny.", "source_hint_cs": "Porazte pirátskou královnu Anne Bonny.",
	},
	{
		"id": "LORE_19", "era_id": "prohibicia", "category": "character", "faction_id": "FAC_BLACK_LEDGER",
		"title_en": "The Spare Fedora Doctrine", "title_cs": "Doktrína záložního klobouku",
		"body_en": "Tommy 'Two-Hats' McGinty survived seventeen Syndicate raids simply because confiscators always stopped after taking his outer hat.",
		"body_cs": "Tommy ‚Dva klobouky‘ McGinty přežil sedmnáct razií Syndikátu jen proto, že zabavovatelé vždy skončili u prvního klobouku.",
		"source_hint_en": "Meet Tommy 'Two-Hats' McGinty.", "source_hint_cs": "Potkejte Tommyho ‚Dva klobouky‘ McGintyho.",
	},
	{
		"id": "LORE_20", "era_id": "prohibicia", "category": "law", "faction_id": "FAC_BLACK_LEDGER",
		"title_en": "Compounding 1929 Interest", "title_cs": "Složený úrok roku 1929",
		"body_en": "Under Black Ledger bylaws, every card left unplayed past Round 4 accrues a silent tariff — proof that Auditor Vaelen helped draft Syndicate contracts.",
		"body_cs": "Podle stanov Černé knihy nese každá karta držená po 4. kole tichou přirážku — důkaz, že smlouvy Syndikátu pomáhal psát auditor Vaelen.",
		"source_hint_en": "Reach Prohibition stage 2+ or Syndikát Tax event.", "source_hint_cs": "Dostaňte se do 2. fáze Prohibice.",
	},
	{
		"id": "LORE_21", "era_id": "prohibicia", "category": "relic", "faction_id": "FAC_BLACK_LEDGER",
		"title_en": "Capone's Brass Latch", "title_cs": "Caponeho mosazná závora",
		"body_en": "Behind the Fifth Seal lies not whiskey, but an iron floor grate leading downward. Capone kept it locked because he didn't like how quietly it breathed.",
		"body_cs": "Za Pátou pečetí nestojí whisky, ale železná mříž vedoucí do sklepení. Capone ji zamykal, protože se mu nelíbilo, jak tiše dýchá.",
		"source_hint_en": "Defeat Alfonso Capone.", "source_hint_cs": "Porazte Alfonsa Caponeho.",
	},
	{
		"id": "LORE_22", "era_id": "act_vi", "category": "mystery", "faction_id": "FAC_BLACK_LEDGER",
		"title_en": "Why Vaelen Counts Your Coins", "title_cs": "Proč Vaelen počítá vaše mince",
		"body_en": "Auditor Vaelen wears the same tarnished cufflinks in Luxor and Chicago because he isn't a man — he is the Ledger's walking interest column.",
		"body_cs": "Auditor Vaelen nosí stejné zašlé manžety v Luxoru i v Chicagu, protože není člověk — je kráčejícím sloupcem úroků Knihy.",
		"source_hint_en": "Resolve 2+ Auditor Vaelen encounters.", "source_hint_cs": "Vyřešte alespoň 2 setkání s auditorem Vaelenem.",
	},
	{
		"id": "LORE_23", "era_id": "act_vi", "category": "mystery", "faction_id": "FAC_SOLAR_SCRIBES",
		"title_en": "Page Zero's Scorched Signature", "title_cs": "Ohořelý podpis na Nulté straně",
		"body_en": "Under magnifier light, the half-charred invoice line inside the Wandering Peddler's wagon matches the handwriting of Page Zero — before any Pharaoh signed.",
		"body_cs": "Pod lupou se napůl ohořelý řádek v účetní knize Potulného kramáře shoduje s písmem Nulté strany — ještě před podpisem faraona.",
		"source_hint_en": "Reach 10+ unlocked Lore Fragments or Peddler event.", "source_hint_cs": "Odemkněte 10+ útržků tradice nebo událost Kramáře.",
	},
	{
		"id": "LORE_24", "era_id": "act_vi", "category": "mystery", "faction_id": "FAC_BOHEMIAN_GUILD",
		"title_en": "The Cellar Shelter Hypothesis", "title_cs": "Hypotéza sklepního úkrytu",
		"body_en": "Magister Theodoric built the Ouroboros Tavern not as a prison for Keepers, but as an eddy outside time to keep Page Zero out of living kings' hands.",
		"body_cs": "Mistr Theodorik nepostavil Krčmu Úroboru jako vězení pro Strážce, ale jako vír mimo čas, aby se Nultá strana nikdy nedostala do rukou živých králů.",
		"source_hint_en": "Unlock Act VI or collect 15 Lore Fragments.", "source_hint_cs": "Odemkněte VI. akt nebo nasbírejte 15 útržků tradice.",
	},
	{
		"id": "LORE_25", "era_id": "act_vi", "category": "endgame", "faction_id": "FAC_BOHEMIAN_GUILD",
		"title_en": "The Ink of the Eternal Table", "title_cs": "Inkoust Věčného stolu",
		"body_en": "Only after facing the Unnamed Scribe beyond the Sixth Door can a wanderer settle Page Zero cleanly — turning eternal debt back into ordinary rain.",
		"body_cs": "Teprve po střetu s Bezejmenným písařem za Šestými dveřmi lze Nultou stranu urovnat — a proměnit věčný dluh zpět v obyčejný déšť.",
		"source_hint_en": "Victory beyond the Sixth Locked Door.", "source_hint_cs": "Vítězství za Šestými zamčenými dveřmi.",
	},
]

const CHARACTER_DOSSIERS := [
	# Core Tavern Figures (3)
	{"id": "theodoric", "era_id": "stredovek", "faction_id": "FAC_BOHEMIAN_GUILD", "name_en": "Magister Theodoric", "name_cs": "Mistr Theodorik", "role_en": "Tavern Binder & Mentor", "role_cs": "Vazač krčmy a mentor", "personality_tag": "GUILT_BOUND", "bio_en": "Court painter of Karlštejn (1357) whose half-soul burns inside the brass Lantern.", "bio_cs": "Dvorní malíř Karlštejna (1357), jehož půlka duše hoří v mosazné Lucerně.", "secret_en": "Built the Tavern intentionally to quarantine Page Zero.", "secret_cs": "Postavil krčmu záměrně jako karanténu Nulté strany."},
	{"id": "spirko", "era_id": "antika", "faction_id": "FAC_SOLAR_SCRIBES", "name_en": "Spirko, Tavern Spirit", "name_cs": "Spirko, duch krčmy", "role_en": "Eternal Pit Boss", "role_cs": "Věčný krupiér", "personality_tag": "DRY_WIT", "bio_en": "Sarcastic floating skull in an apron who teaches every newcomer how Matching Marks strike.", "bio_cs": "Ironická vznášející se lebka v zástěře, která nováčky učí zákonu shodných znaků.", "secret_en": "Was once an ordinary bailiff who argued over an Ace.", "secret_cs": "Kdysi byl obyčejným soudním sluhou, který se pohádal o eso."},
	{"id": "peddler", "era_id": "act_vi", "faction_id": "FAC_BOHEMIAN_GUILD", "name_en": "The Wandering Peddler", "name_cs": "Potulný kramář", "role_en": "Keeper of Relics & Infusions", "role_cs": "Správce relikvií a infuzí", "personality_tag": "CRYPTIC_BROKER", "bio_en": "Drives an oak wagon across 3,200 years, greeting players as 'honored creditor'.", "bio_cs": "Brázdí 3200 let v dubovém voze a hráče zdraví jako ‚ctěného věřitele‘.", "secret_en": "His scorched invoice matches Page Zero.", "secret_cs": "Jeho ohořelý účet se shoduje s Nultou stranou."},
	# Five Seal Keepers (5)
	{"id": "ramesses", "era_id": "antika", "faction_id": "FAC_SOLAR_SCRIBES", "name_en": "Pharaoh Ramesses II", "name_cs": "Faraon Ramesse II.", "role_en": "Keeper of the Sun Scarab", "role_cs": "Strážce Slunečního skarabea", "personality_tag": "IMPERIOUS", "bio_en": "Monumental sovereign of Karnak who treats score deficits as treason against stone.", "bio_cs": "Vládce Karnaku, který považuje ztrátu bodů za zradu kamene.", "secret_en": "Fears oblivion more than defeat.", "secret_cs": "Bojí se zapomnění víc než porážky."},
	{"id": "caesar", "era_id": "rim", "faction_id": "FAC_IRON_CURIA", "name_en": "Gaius Julius Caesar", "name_cs": "Gaius Julius Caesar", "role_en": "Keeper of the Iron Laurel", "role_cs": "Strážce Železného vavřínu", "personality_tag": "TACTICAL_LAW", "bio_en": "Tactical dictator who levies tribute on hesitant solo plays.", "bio_cs": "Taktický diktátor vybírající daň z váhavých samostatných tahů.", "secret_en": "Staked the Second Seal strictly to spite Pompey's augurs.", "secret_cs": "Vsadil Druhou pečeť jen na truc Pompeiovým věštcům."},
	{"id": "charles_iv", "era_id": "stredovek", "faction_id": "FAC_BOHEMIAN_GUILD", "name_en": "King Charles IV", "name_cs": "Král Karel IV.", "role_en": "Keeper of the Prague Crown", "role_cs": "Strážce Pražské koruny", "personality_tag": "MELANCHOLIC_KING", "bio_en": "Father of Bohemia's Golden Age torn between eternal order and freeing Theodoric.", "bio_cs": "Otec vlasti rozpolcený mezi věčným řádem a osvobozením Theodorika.", "secret_en": "Quietly slipped hints into every guild apprentice primer.", "secret_cs": "Nenápadně ukryl nápovědy do učebnic cechovních učňů."},
	{"id": "anne_bonny", "era_id": "objavy", "faction_id": "FAC_TEMPEST_BRETHREN", "name_en": "Pirate Queen Anne Bonny", "name_cs": "Pirátská královna Anne Bonny", "role_en": "Keeper of the Tempest Compass", "role_cs": "Strážkyně Kompasu bouře", "personality_tag": "TEMPEST_MUTINY", "bio_en": "Caribbean corsair who raids poorly defended hands under shifting gale rules.", "bio_cs": "Karibská korzárka přepadávající nechráněné ruce v proměnlivé bouři.", "secret_en": "Loathes every ledger line written ashore.", "secret_cs": "Nenávidí každý zápis napsaný na souši."},
	{"id": "capone", "era_id": "prohibicia", "faction_id": "FAC_BLACK_LEDGER", "name_en": "Alfonso Capone", "name_cs": "Alfonso Capone", "role_en": "Keeper of the Brass Vault", "role_cs": "Strážce Mosazného trezoru", "personality_tag": "RACKETEER", "bio_en": "Chicago syndicate boss opening duels with stacked Seven threats and cellar interest.", "bio_cs": "Šéf chicagského syndikátu zahajující souboje řetězem sedmiček a sklepním úrokem.", "secret_en": "Kept the cellar grate locked out of superstition.", "secret_cs": "Zamykal sklepní mříž z pověrčivosti."},
	# Four Multiplayer Champions (4)
	{"id": "CHAR_GUILLOTINE", "era_id": "stredovek", "faction_id": "FAC_IRON_CURIA", "name_en": "The Executioner", "name_cs": "Kat (Popravčí)", "role_en": "Arena Champion — Triple Ace", "role_cs": "Šampion arény — Trojité eso", "personality_tag": "VERDICT_EXECUTIONER", "bio_en": "Former bailiff obsessed with crisp three-Ace verdicts and clean ledger cuts.", "bio_cs": "Bývalý soudní vykonavatel posedlý čistými rozsudky tří es.", "secret_en": "Once spared Spirko's cousin on a technicality.", "secret_cs": "Kdysi ušetřil Spirkova bratrance kvůli formální chybě."},
	{"id": "CHAR_MONARCH", "era_id": "stredovek", "faction_id": "FAC_BOHEMIAN_GUILD", "name_en": "The Parry Monarch", "name_cs": "Monarcha krytí", "role_en": "Arena Champion — Counter Shield", "role_cs": "Šampion arény — Odvetný štít", "personality_tag": "IRON_DEFENDER", "bio_en": "Disgraced fencing master who hoards shield stacks and turns aggression into armor.", "bio_cs": "Zneuctěný mistr šermu hromadící štíty a měnící útok v zbroj.", "secret_en": "Refuses to strike first unless insulted.", "secret_cs": "Odmítá udeřit první, dokud není uražen."},
	{"id": "CHAR_JESTER", "era_id": "objavy", "faction_id": "FAC_TEMPEST_BRETHREN", "name_en": "The Chaos Jester", "name_cs": "Šašek chaosu", "role_en": "Arena Champion — Hand Swapper", "role_cs": "Šampion arény — Měnič rukou", "personality_tag": "CHAOS_TRICKSTER", "bio_en": "Court fool who plays upside-down rules just to watch dignified rivals sweat.", "bio_cs": "Dvorní šašek hrající naruby jen proto, aby viděl důstojné soupeře se potit.", "secret_en": "Stole the Jester's bells directly from Vaelen's luggage.", "secret_cs": "Rolničky ukradl přímo z Vaelenova kufru."},
	{"id": "CHAR_MISTBLADE", "era_id": "prohibicia", "faction_id": "FAC_BLACK_LEDGER", "name_en": "The Mistblade Shadow", "name_cs": "Stín Mlžné čepele", "role_en": "Arena Champion — Veiled Strikes", "role_cs": "Šampion arény — Skryté údery", "personality_tag": "SHADOW_COURIER", "bio_en": "Silent Syndicate courier treating every Queen wild as a concealed stiletto.", "bio_cs": "Tichý kurýr Syndikátu měnící každého svrška ve skrytou dýku.", "secret_en": "Delivers unsigned letters between Capone and Anne Bonny.", "secret_cs": "Doručuje nepodepsané dopisy mezi Caponem a Anne Bonny."},
	# Eight Creative Expansion Characters (8)
	{"id": "auditor_vaelen", "era_id": "act_vi", "faction_id": "FAC_BLACK_LEDGER", "name_en": "Auditor Vaelen", "name_cs": "Auditor Vaelen", "role_en": "The Uninvited Taxman", "role_cs": "Nezvaný výběrčí daní", "personality_tag": "UNINVITED_TAXMAN", "bio_en": "Appears uninvited across all five eras with a brass abacus, auditing your Florin hoard.", "bio_cs": "Zjevuje se nezván napříč pěti érami s mosazným počítadlem a kontroluje vaše zlaťáky.", "secret_en": "Compounding interest given a coat and monocle.", "secret_cs": "Složený úrok v kabátě a s monoklem."},
	{"id": "scribe_ptolemos", "era_id": "antika", "faction_id": "FAC_SOLAR_SCRIBES", "name_en": "Scribe Ptolemos", "name_cs": "Písař Ptolemos", "role_en": "Nearsighted Royal Archivist", "role_cs": "Krátkozraký archivář", "personality_tag": "NEARSIGHTED_SCRIBE", "bio_en": "Brilliant scholar without his spectacles; misreads cards under torchlight and tips off rivals.", "bio_cs": "Geniální učenec bez brýlí; při světle loučí plete karty a nevědomky radí soupeři.", "secret_en": "Filed his lenses next to Pharaoh's spare sandal.", "secret_cs": "Zařadil brýle vedle faraonova náhradního sandálu."},
	{"id": "senator_vexillus", "era_id": "rim", "faction_id": "FAC_IRON_CURIA", "name_en": "Senator Marcus Vexillus", "name_cs": "Senátor Marcus Vexillus", "role_en": "Pedantic Zoning Magistrate", "role_cs": "Pedantský úředník pro zóny", "personality_tag": "BUREAUCRAT_FILIBUSTER", "bio_en": "Enforces procedural filibusters and zoning permits in the middle of lethal duels.", "bio_cs": "Uprostřed smrtelného duelu vymáhá procesní obstrukce a stavební povolení.", "secret_en": "Secretly loves Prší but hides the cards inside Senate minutes.", "secret_cs": "Tajně miluje Prší, ale karty schovává do senátních zápisů."},
	{"id": "lord_barnabas", "era_id": "stredovek", "faction_id": "FAC_BOHEMIAN_GUILD", "name_en": "Lord Barnabáš of the Golden Goose", "name_cs": "Pan Barnabáš ze Zlaté husy", "role_en": "Eccentric Kutná Hora Magnate", "role_cs": "Výstřední kutnohorský magnát", "personality_tag": "WEALTHY_BARON", "bio_en": "Outrageously rich theatrical nobleman in seven velvet cloaks who buys shields with cash and accepts bribes mid-duel.", "bio_cs": "Nebetyčně bohatý a komický šlechtic v sedmi pláštích, který si kupuje štíty hotovostí a v duelu přijímá úplatky.", "secret_en": "Wants the Chapel mortgage purely to hang his portrait beside Charles IV.", "secret_cs": "Chce hypotéku kaple jen proto, aby si pověsil portrét vedle Karla IV."},
	{"id": "barnacle_bob", "era_id": "objavy", "faction_id": "FAC_TEMPEST_BRETHREN", "name_en": "First Mate Barnacle Bob", "name_cs": "První důstojník Barnacle Bob", "role_en": "Paranoid Contraband Quartermaster", "role_cs": "Paranoidní proviantní mistr", "personality_tag": "SMUGGLER_RACER", "bio_en": "Races to empty his pickled-herring hand before imaginary seagull spies report him.", "bio_cs": "Závodí v odhození ruky dřív, než ho udají imaginární špehové rackové.", "secret_en": "Has never actually eaten a herring.", "secret_cs": "Ve skutečnosti nikdy žádného sledě nejedl."},
	{"id": "tommy_twohats", "era_id": "prohibicia", "faction_id": "FAC_BLACK_LEDGER", "name_en": "Tommy 'Two-Hats' McGinty", "name_cs": "Tommy ‚Dva klobouky‘ McGinty", "role_en": "Accidentally Lucky High-Roller", "role_cs": "Nečekaně šťastný hazardér", "personality_tag": "CLUMSY_HIGHROLLER", "bio_en": "Bumbling underdog who wears a spare fedora underneath and spills bonus Florins when stunned.", "bio_cs": "Nešikovný smolař se záložním kloboukem pod kabátem, z něhož při omráčení padají zlaťáky.", "secret_en": "Won three speakeasy deeds while trying to order soup.", "secret_cs": "Vyhrál tři listiny barů, když si chtěl jen objednat polévku."},
	{"id": "lady_zdislava", "era_id": "stredovek", "faction_id": "FAC_BOHEMIAN_GUILD", "name_en": "Lady Zdislava of Kutná Hora", "name_cs": "Paní Zdislava z Kutné Hory", "role_en": "Alchemist of Shifting Ink", "role_cs": "Alchymistka proměnlivého inkoustu", "personality_tag": "ALCHEMIST_SAVANT", "bio_en": "Brilliant apothecary whose shifting flasks transmute suits and double infusion potency.", "bio_cs": "Brilantní lékárnice, jejíž baňky mění barvy karet a zdvojnásobují sílu infuzí.", "secret_en": "Brewed the luminous ink Theodoric refused to sign with.", "secret_cs": "Uvařila světélkující inkoust, kterým Theodorik odmítl psát."},
	{"id": "unnamed_scribe", "era_id": "act_vi", "faction_id": "FAC_SOLAR_SCRIBES", "name_en": "The Unnamed Scribe", "name_cs": "Bezejmenný písař", "role_en": "Keeper of Page Zero", "role_cs": "Strážce Nulté strany", "personality_tag": "UNNAMED_SCRIBE", "bio_en": "Waits beyond the Sixth Locked Door in an ink-flooded cellar with the original 1357 quill.", "bio_cs": "Čeká za Šestými zamčenými dveřmi v zaplaveném sklepě s původním brkem z roku 1357.", "secret_en": "The echo of Theodoric's severed oath before any Seal was forged.", "secret_cs": "Ozvěna Theodorikovy rozpolcené přísahy před ukováním všech pečetí."},
]

static func _get_game_events() -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("GameEvents")
	return null

static func get_faction(fid: String) -> Dictionary:
	return FACTIONS.get(fid, {})

static func get_all_factions() -> Array:
	return [
		FACTIONS["FAC_SOLAR_SCRIBES"],
		FACTIONS["FAC_IRON_CURIA"],
		FACTIONS["FAC_BOHEMIAN_GUILD"],
		FACTIONS["FAC_TEMPEST_BRETHREN"],
		FACTIONS["FAC_BLACK_LEDGER"],
	]

static func get_faction_rep(profile: Dictionary, fid: String) -> int:
	var reps: Dictionary = profile.get("faction_reputation", {})
	return clampi(int(reps.get(fid, 0)), -100, 100)

static func get_rep_tier(rep: int, lang: String = "en") -> String:
	if rep <= -25:
		return LialoI18n.tr_text("Hostile", "Nepřátelský", lang)
	if rep < 25:
		return LialoI18n.tr_text("Neutral", "Neutrální", lang)
	if rep < 65:
		return LialoI18n.tr_text("Favored", "Nakloněný", lang)
	return LialoI18n.tr_text("Exalted", "Vznešený", lang)

static func adjust_faction_rep(profile: Dictionary, fid: String, delta: int) -> Dictionary:
	if not FACTIONS.has(fid):
		return {"ok": false, "new_value": 0, "delta": 0}
	if not profile.has("faction_reputation") or not (profile["faction_reputation"] is Dictionary):
		profile["faction_reputation"] = {}
	var reps: Dictionary = profile["faction_reputation"]
	var prev := clampi(int(reps.get(fid, 0)), -100, 100)
	var next := clampi(prev + delta, -100, 100)
	reps[fid] = next
	var ge := _get_game_events()
	if ge != null:
		ge.emit_signal("faction_rep_changed", fid, next, next - prev)
	return {"ok": true, "faction_id": fid, "new_value": next, "delta": next - prev}

static func unlock_lore(profile: Dictionary, lore_id: String, source: String = "") -> bool:
	var frag := get_lore_fragment(lore_id)
	if frag.is_empty():
		return false
	if not profile.has("unlocked_lore") or not (profile["unlocked_lore"] is Array):
		profile["unlocked_lore"] = []
	var arr: Array = profile["unlocked_lore"]
	if lore_id in arr:
		return false
	arr.append(lore_id)
	var ge := _get_game_events()
	if ge != null:
		var meta := frag.duplicate()
		meta["source"] = source
		ge.emit_signal("lore_unlocked", lore_id, meta)
	return true

static func get_lore_fragment(lore_id: String) -> Dictionary:
	for f in LORE_FRAGMENTS:
		if String(f.get("id", "")) == lore_id:
			return f
	return {}

static func get_lore_for_era(era_id: String) -> Array:
	var out: Array = []
	for f in LORE_FRAGMENTS:
		if String(f.get("era_id", "")) == era_id:
			out.append(f)
	return out

static func get_unlocked_lore_count(profile: Dictionary) -> int:
	var arr = profile.get("unlocked_lore", [])
	return arr.size() if arr is Array else 0

static func get_cleared_eras(profile: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var ec = profile.get("era_cleared", {})
	if ec is Dictionary:
		for e in ALL_ERAS:
			if bool((ec as Dictionary).get(e, false)) and not (e in out):
				out.append(e)
	var codex = profile.get("codex_unlocked", [])
	if codex is Array:
		for e in ALL_ERAS:
			if ("seal_" + e) in (codex as Array) and not (e in out):
				out.append(e)
	var comp = profile.get("completed_eras", [])
	if comp is Array:
		for e in ALL_ERAS:
			if (e in (comp as Array)) and not (e in out):
				out.append(e)
	return out

static func is_act_vi_unlocked(profile: Dictionary) -> bool:
	if bool(profile.get("campaign_act_vi_unlocked", false)):
		return true
	if get_unlocked_lore_count(profile) >= ACT_VI_LORE_THRESHOLD:
		return true
	var cleared := get_cleared_eras(profile)
	var all_done := true
	for e in ALL_ERAS:
		if not (e in cleared):
			all_done = false
			break
	if all_done:
		return true
	var seals = profile.get("collected_seals", {})
	if seals is Dictionary and seals.size() >= ALL_ERAS.size():
		return true
	return false

static func sync_progression_lore(profile: Dictionary) -> Array:
	var newly: Array = []
	var comp := get_cleared_eras(profile)
	var st_map: Dictionary = profile.get("era_stage", {}) if profile.get("era_stage", {}) is Dictionary else {}
	var cur_era := String(profile.get("current_era", "antika"))
	if cur_era == "antika" or "antika" in comp or int(st_map.get("antika", 0)) >= 0:
		if unlock_lore(profile, "LORE_01", "progression"): newly.append("LORE_01")
		if unlock_lore(profile, "LORE_02", "progression"): newly.append("LORE_02")
	if "antika" in comp:
		if unlock_lore(profile, "LORE_04", "seal"): newly.append("LORE_04")
	if "rim" in comp or int(st_map.get("rim", 0)) >= 1 or cur_era in ["rim", "stredovek", "objavy", "prohibicia"]:
		if unlock_lore(profile, "LORE_07", "progression"): newly.append("LORE_07")
	if "rim" in comp:
		if unlock_lore(profile, "LORE_08", "seal"): newly.append("LORE_08")
	if "stredovek" in comp or int(st_map.get("stredovek", 0)) >= 1 or cur_era in ["stredovek", "objavy", "prohibicia"]:
		if unlock_lore(profile, "LORE_11", "progression"): newly.append("LORE_11")
	if "stredovek" in comp:
		if unlock_lore(profile, "LORE_14", "seal"): newly.append("LORE_14")
	if "objavy" in comp or int(st_map.get("objavy", 0)) >= 1 or cur_era in ["objavy", "prohibicia"]:
		if unlock_lore(profile, "LORE_16", "progression"): newly.append("LORE_16")
	if "objavy" in comp:
		if unlock_lore(profile, "LORE_18", "seal"): newly.append("LORE_18")
	if "prohibicia" in comp or int(st_map.get("prohibicia", 0)) >= 1 or cur_era == "prohibicia":
		if unlock_lore(profile, "LORE_20", "progression"): newly.append("LORE_20")
	if "prohibicia" in comp:
		if unlock_lore(profile, "LORE_21", "seal"): newly.append("LORE_21")
	if get_unlocked_lore_count(profile) >= 10:
		if unlock_lore(profile, "LORE_23", "milestone"): newly.append("LORE_23")
	if is_act_vi_unlocked(profile):
		profile["campaign_act_vi_unlocked"] = true
		if unlock_lore(profile, "LORE_24", "act_vi"): newly.append("LORE_24")
	return newly

static func get_character_dossier(char_id: String) -> Dictionary:
	for c in CHARACTER_DOSSIERS:
		if String(c.get("id", "")) == char_id:
			return c
	return {}

const ERA_TO_FACTION := {
	"antika": "FAC_SOLAR_SCRIBES",
	"rim": "FAC_IRON_CURIA",
	"stredovek": "FAC_BOHEMIAN_GUILD",
	"objavy": "FAC_TEMPEST_BRETHREN",
	"prohibicia": "FAC_BLACK_LEDGER",
	"act_vi": "FAC_SOLAR_SCRIBES",
}

static func get_era_faction_id(era_id: String) -> String:
	return String(ERA_TO_FACTION.get(era_id.to_lower(), "FAC_BOHEMIAN_GUILD"))

static func get_faction_gameplay_modifiers(profile: Dictionary, era_id: String = "") -> Dictionary:
	var r_scribes := get_faction_rep(profile, "FAC_SOLAR_SCRIBES")
	var r_curia := get_faction_rep(profile, "FAC_IRON_CURIA")
	var r_guild := get_faction_rep(profile, "FAC_BOHEMIAN_GUILD")
	var r_brethren := get_faction_rep(profile, "FAC_TEMPEST_BRETHREN")
	var r_ledger := get_faction_rep(profile, "FAC_BLACK_LEDGER")

	var shop_mult := 1.0
	if r_guild >= 65:
		shop_mult -= 0.18
	elif r_guild >= 25:
		shop_mult -= 0.10
	elif r_guild <= -25:
		shop_mult += 0.15

	var local_fid := get_era_faction_id(era_id) if era_id != "" else ""
	var local_rep := get_faction_rep(profile, local_fid) if local_fid != "" else 0
	if local_fid != "" and local_fid != "FAC_BOHEMIAN_GUILD":
		if local_rep >= 65:
			shop_mult -= 0.08
		elif local_rep >= 25:
			shop_mult -= 0.05
		elif local_rep <= -25:
			shop_mult += 0.10
	shop_mult = clampf(shop_mult, 0.72, 1.35)

	var shield_bonus := 2 if r_curia >= 65 else (1 if r_curia >= 25 else 0)
	var redraw_bonus := 2 if r_brethren >= 65 else (1 if r_brethren >= 25 else 0)
	var bribe_mult := 0.50 if r_ledger >= 65 else (0.75 if r_ledger >= 25 else (1.35 if r_ledger <= -25 else 1.0))
	var auditor_waived := (r_ledger >= 25)
	var gold_mult := 1.25 if r_scribes >= 65 else (1.12 if r_scribes >= 25 else (0.88 if r_scribes <= -25 else 1.0))
	var rival_shield := 1 if (local_fid != "" and local_rep <= -25) else 0

	return {
		"shop_cost_mult": shop_mult,
		"player_shield_bonus": shield_bonus,
		"redraw_bonus": redraw_bonus,
		"bribe_cost_mult": bribe_mult,
		"auditor_tax_waived": auditor_waived,
		"gold_reward_mult": gold_mult,
		"rival_shield_bonus": rival_shield,
		"local_faction_id": local_fid,
		"local_rep": local_rep,
	}

static func get_faction_perk_summary(fid: String, rep: int, lang: String = "en") -> String:
	match fid:
		"FAC_SOLAR_SCRIBES":
			if rep >= 65:
				return LialoI18n.tr_text("Active Perk (Exalted): +25% Florin duel spoils.", "Aktivní bonus (Vznešený): +25 % zlaťáků z výher.", lang)
			if rep >= 25:
				return LialoI18n.tr_text("Active Perk (Favored): +12% Florin duel spoils.", "Aktivní bonus (Nakloněný): +12 % zlaťáků z výher.", lang)
			if rep <= -25:
				return LialoI18n.tr_text("Penalty (Hostile): -12% duel spoils & rivals gain +1 Shield in Egypt.", "Postih (Nepřátelský): -12 % zlaťáků z výher a soupeři mají +1 Štít v Egyptě.", lang)
			return LialoI18n.tr_text("At +25 Rep: +12% Florin spoils (+25% at +65).", "Od +25 Rep: +12 % zlaťáků z výher (+25 % od +65).", lang)
		"FAC_IRON_CURIA":
			if rep >= 65:
				return LialoI18n.tr_text("Active Perk (Exalted): Start every campaign duel with +2 Shields.", "Aktivní bonus (Vznešený): Začínáte každý duel s +2 Štíty.", lang)
			if rep >= 25:
				return LialoI18n.tr_text("Active Perk (Favored): Start every campaign duel with +1 Shield.", "Aktivní bonus (Nakloněný): Začínáte každý duel s +1 Štítem.", lang)
			if rep <= -25:
				return LialoI18n.tr_text("Penalty (Hostile): Roman rivals start with +1 Shield.", "Postih (Nepřátelský): Římští soupeři začínají s +1 Štítem.", lang)
			return LialoI18n.tr_text("At +25 Rep: +1 starting Shield (+2 at +65).", "Od +25 Rep: +1 úvodní Štít (+2 od +65).", lang)
		"FAC_BOHEMIAN_GUILD":
			if rep >= 65:
				return LialoI18n.tr_text("Active Perk (Exalted): -18% Merchant Shop prices across all eras.", "Aktivní bonus (Vznešený): -18 % sleva v obchodě napříč érami.", lang)
			if rep >= 25:
				return LialoI18n.tr_text("Active Perk (Favored): -10% Merchant Shop prices across all eras.", "Aktivní bonus (Nakloněný): -10 % sleva v obchodě napříč érami.", lang)
			if rep <= -25:
				return LialoI18n.tr_text("Penalty (Hostile): +15% Guild surcharge in Merchant Shop.", "Postih (Nepřátelský): +15 % cechovní přirážka v obchodě.", lang)
			return LialoI18n.tr_text("At +25 Rep: -10% Shop prices (-18% at +65).", "Od +25 Rep: -10 % ceny v obchodě (-18 % od +65).", lang)
		"FAC_TEMPEST_BRETHREN":
			if rep >= 65:
				return LialoI18n.tr_text("Active Perk (Exalted): +2 extra Redraws in every duel.", "Aktivní bonus (Vznešený): +2 výměny karet navíc v každém duelu.", lang)
			if rep >= 25:
				return LialoI18n.tr_text("Active Perk (Favored): +1 extra Redraw in every duel.", "Aktivní bonus (Nakloněný): +1 výměna karet navíc v každém duelu.", lang)
			if rep <= -25:
				return LialoI18n.tr_text("Penalty (Hostile): Sea rivals gain +1 Shield.", "Postih (Nepřátelský): Námořní soupeři mají +1 Štít.", lang)
			return LialoI18n.tr_text("At +25 Rep: +1 duel Redraw (+2 at +65).", "Od +25 Rep: +1 výměna karet (+2 od +65).", lang)
		"FAC_BLACK_LEDGER":
			if rep >= 65:
				return LialoI18n.tr_text("Active Perk (Exalted): -50% Bribe costs & Auditor Tax waived!", "Aktivní bonus (Vznešený): -50 % cena úplatků a prominutí daně Auditora!", lang)
			if rep >= 25:
				return LialoI18n.tr_text("Active Perk (Favored): -25% Bribe costs & Auditor Tax waived!", "Aktivní bonus (Nakloněný): -25 % cena úplatků a prominutí daně Auditora!", lang)
			if rep <= -25:
				return LialoI18n.tr_text("Penalty (Hostile): +35% Bribe costs & Syndicate rivals gain +1 Shield.", "Postih (Nepřátelský): +35 % cena úplatků a +1 Štít pro Syndikát.", lang)
			return LialoI18n.tr_text("At +25 Rep: -25% Bribe costs & Auditor Tax waived.", "Od +25 Rep: -25 % cena úplatků a odpuštění daně Auditora.", lang)
	return ""
