# LIALO — Canonical Internal Lore Bible (`v0.4.0: Chronicles of the Eternal Table`)

> **Canon Anchor:** Builds directly upon [campaign_story_data.gd](file:///d:/downpour-godot/scripts/campaign/campaign_story_data.gd), [lialo_catalog.gd](file:///d:/downpour-godot/scripts/lialo_catalog.gd), [mp_config.gd](file:///d:/downpour-godot/scripts/mp/mp_config.gd), and [TUTORIAL_DESIGN.md](file:///d:/downpour-godot/docs/TUTORIAL_DESIGN.md).  
> **Rule of Canon:** Zero contradictions with existing characters, eras, Five Seals, 3 endings, or card/relic terminology.

---

## 1. Cosmology & Metaphysical Rules of the Ouroboros Tavern

### 1.1 The Tavern Outside Time
The **Ouroboros Tavern** (*Krčma Úroboru*) does not stand on any earthly road. It exists inside an eddy of folded centuries — a rain-lashed timber hall where five hearths burn simultaneously with cedarwood from Karnak, Roman pine, Bohemian oak, driftwood from Tortuga, and coal from 1929 Chicago. Outside its shuttered windows, cold rain falls without ever filling a river. Inside, time is measured only in **deals, vows, and settled debts**.

### 1.2 The Debt Ledger & The Five Seals
At the center of the tavern's unseen vault lies the **Ouroboros Ledger** (*Kniha duší Úroboru*). Whenever a mortal, sovereign, or pirate signs a bargain to cheat fate, their ink dries into the brass binding and generates a **Seal** — locking both their victory and their table outside normal history:
1. **First Seal — The Sun Scarab (`♦` / `GULA`, Bells):** Bound to Pharaoh **Ramesses II** (`antika`). Governs solar contracts, gold weight, and monumental vanity.
2. **Second Seal — The Iron Laurel (`♣` / `ZALUD`, Acorns):** Bound to **Gaius Julius Caesar** (`rim`). Governs civic law, legion oaths, and tribute.
3. **Third Seal — The Prague Crown (`♥` / `CERVEN`, Hearts):** Bound to **King Charles IV** (`stredovek`). Governs vitality, royal stewardship, and the **1357 Karlštejn Pact**.
4. **Fourth Seal — The Tempest Compass (`♠` / `ZELEN`, Leaves):** Bound to Pirate Queen **Anne Bonny** (`objavy`). Governs freedom, shifting winds, and mutiny.
5. **Fifth Seal — The Ouroboros Ledger (`TIME`, Ink):** Bound to **Alfonso Capone** (`prohibicia`). Governs the final balance of accounts — and hides the latch to **The Sixth Locked Door**.

### 1.3 Why *Prší* Governs Cosmic Bargains (*The Law of Matching Marks*)
In ordinary inns, *Prší* (the Central European ancestor of shedding games) is played to pass an evening. Under the rafters of the Ouroboros Tavern, **The Law of Matching Marks** bends reality:
- **Matching Suit or Rank (`Barva / Hodnota`):** You may only alter fate along an existing seam — either continuing an era's ruling suit (`Barva`) or echoing a deed of equal rank (`Hodnota`).
- **Seven Barrage (`7` = `+2 Draw`):** An unanswered threat forces the debtor to pull more unknown pages from the shared Fate Deck (`+2`, stacking across chained Sevens).
- **Eight Infinity (`8 ∞`):** Endless mirroring chains echo the serpent biting its own tail — allowing any number of matching Eights to strike together.
- **Queen Wild (`H` / *Svršek*):** Sovereignty over direction — the only court card permitted to declare a new ruling suit mid-storm.
- **Ace Execution (`E` = Stun & Direct Heart Damage):** Striking directly at the opponent's living vessel (`HeartbeatHpDisplay`). Playing four Aces at once is forbidden by the Karlštejn Accord; three Aces breach any lesser mortal's pact outright.

### 1.4 The Four Tavern Card Classes
Every forged deck channels four archetypal vocations practiced by patrons of the Eternal Table:
- **Mage (`MAGE`, ✦):** Arcane ink conductors; double-charging spells and cascading score tremors.
- **Knight (`KNIGHT`, ⚔):** Oathbound iron guardians; raising parry shields and reflecting reckless violence.
- **Thief (`THIEF`, ☽):** Ledger-pickpockets and informers; siphoning opponent momentum and exposing hidden cards.
- **Merchant (`MERCHANT`, ◈):** Coin-brokers of Florins; converting tactical tempo directly into economic dominance.

---

## 2. Complete Canonical Timeline (`1279 BC → Eternal Night`)

| Historical Anchor | Era ID | Key Event in Canon |
| :--- | :--- | :--- |
| **~1279–1213 BC** | `antika` | **The Solar Vault of Karnak:** Ramesses II signs the First Ledger Page with the Solar Scribes so his monuments outlast mortality. Scribe **Ptolemos** copies the wrong column of the tax scroll, accidentally indexing his own spectacles into the Eternity Drawer. |
| **49–44 BC** | `rim` | **The Rubicon Decree:** Julius Caesar stakes the Second Seal upon a deck of acorn-stamped legion tallies. **Senator Marcus Vexillus** notarizes forty-two clauses claiming the Tavern owes Rome back-rent in salt and Florins. |
| **1357 AD** | `stredovek` | **The Karlštejn Confession:** **King Charles IV** summons **Magister Theodoric**, court painter of Karlštejn Chapel, to illuminate a golden Ledger capable of preserving the Kingdom of Bohemia. When the ink touches vellum, Theodoric discovers the Ledger demands a living keeper — trapping half his own soul inside a brass lantern (**The Lamp of Dawn**) while **Lord Barnabáš of the Golden Goose** attempts to buy the chapel mortgage in cash. |
| **1718–1720 AD** | `objavy` | **The Storm Accord of Port Royal:** **Anne Bonny**, **Calico Jack**, and **Black Sam** steal the Fourth Seal inside a rum-soaked chart chest. First Mate **Barnacle Bob** nails the Tavern's spare side door onto the hull of a sloop — opening a floating portal directly to the Caribbean dusk. |
| **1929 AD** | `prohibicia` | **The Midnight Mint & Palm Island Crash:** As Prohibition totters toward the 1929 crash, **Alfonso Capone** locks the Fifth Seal behind a brass speakeasy door while **Tommy "Two-Hats" McGinty** accidentally wins three vault deeds without knowing how to shuffle. |
| **Outside Time** | `act_vi` | **The Eternal Night / The Sixth Door:** Once all Five Seals break (or 15+ Lore Fragments reveal the smudged Ink of Page Zero), the rusty cellar latch below the Ouroboros oak table unbolts — revealing **The Unnamed Scribe** and the truth of **Auditor Vaelen** and **The Wandering Peddler**. |

---

## 3. The Five Historical Factions

| Faction ID | Name | Era | Suit Affinity | Motto & Method | Political Rival |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `FAC_SOLAR_SCRIBES` | **The Solar Scribes of Karnak** | `antika` | `GULA` (♦ Bells) | *"Nothing endures unless carved in weight."* Monopoly over papyrus tallies, draw-taxes, and solar prophecy. | The Iron Curia |
| `FAC_IRON_CURIA` | **The Iron Curia** | `rim` | `ZALUD` (♣ Acorns) | *"Procedure outlives the sword."* Weaponizes legal filibusters, shields, and legion tributes. | Brethren of the Compass |
| `FAC_BOHEMIAN_GUILD` | **Bohemian Alchemists' & Minters' Guild** | `stredovek` | `CERVEN` (♥ Hearts) | *"Transmute lead, audit the crown."* Masters of Kutná Hora silver grosz, infusions, and royal court favors. | Black Ledger Syndicate |
| `FAC_TEMPEST_BRETHREN` | **Brethren of the Compass** | `objavy` | `ZELEN` (♠ Leaves) | *"No king owns the tide."* Contraband decks, storm navigation, and mutinous rule-swaps. | The Iron Curia |
| `FAC_BLACK_LEDGER` | **The Black Ledger Syndicate** | `prohibicia` | `TIME` (Ink) | *"Every favor accrues interest."* Loan sharks, speakeasy vaults, and weaponized hand penalties. | Bohemian Guild |

---

## 4. Canonical Terminology Glossary (Mandatory Consistency)

- **Game Studio:** `Fujira Studios` (never *Fujara*).
- **Mentor / Narrator:** **Magister Theodoric** (*Mistr Theodorik*, never *Theodorit*).
- **Tutorial Spirit:** **Spirko** (`tutorial_ghost_3d`) — scarred tavern skull-and-lantern spirit teaching combat step by step.
- **Currency:** **Florins** (`Fl` / `g` / *Zlaťáky*).
- **Tabletop Hub:** **The Ouroboros Tavern** (*Krčma Úroboru*); **The Wandering Peddler's Wagon**; **Deck Forge** (*Kovárna balíčku*).
- **Endings:** `ending_dawn` (*Lantern's Dawn — Burn the Ledger*), `ending_throne` (*Eternal Keeper — Claim the Five Seals*), `ending_death` (*Ash Ferryman — Fall at the Final Gauntlet*).
- **No Unfounded Real-World Stereotypes:** Every newly created comedic or eccentric NPC is an original individual defined by absurd trade bureaucracy, vanity, bad luck, or theatrical obsession — never ethnic or religious caricature.

---

## 5. Canonical Character Profiles, Personalities & Relationships

### 5.1 Core Tavern Figures
1. **Magister Theodoric (*Mistr Theodorik*):** Cynical, fiercely observant 14th-century Bohemian master painter bound by the 1357 Karlštejn Pact. Carries guilt over forging the Ledger; wants the wanderer either to burn his name free (**Dawn**) or take up the burden with eyes open (**Throne**).
2. **Spirko, The Tavern Spirit:** Crisp, impatient, dry-humored floating skull in an apron (`tutorial_ghost_3d`). Respects bold Ace combos and loathes hesitant passes; serves as the eternal pit boss for newcomers.
3. **The Wandering Peddler:** Ageless merchant driving an impossible oak wagon stocked with Egyptian alabaster, Roman steel, and Prohibition vials. Calls everyone *"honored creditor"* and refuses to answer why Page Zero of his own invoice book is scorched out.

### 5.2 The Five Seal Keepers (Main Bosses)
4. **Pharaoh Ramesses II (`antika`):** Imperious builder who equates score deficits with treason against stone. Weak to multi-card combos (`PHARAOH_SEAL`).
5. **Gaius Julius Caesar (`rim`):** Cold calculator who levies tribute on hesitant solo plays (`CAESAR_TRIBUTE`).
6. **King Charles IV (`stredovek`):** Sovereign scholar and Theodoric's former patron (`CROWN_DECREE`). Torn between preserving Bohemia's golden age and releasing his friend.
7. **Pirate Queen Anne Bonny (`objavy`):** Reckless gale-rider who raids poorly defended hands (`PLUNDER`). Respects nerve over etiquette.
8. **Alfonso Capone (`prohibicia`):** Quietly brutal Syndicate boss starting fights with stacked Seven threats (`DON_RACKETEER`).

### 5.3 The Four Multiplayer Champions
9. **The Executioner (`CHAR_GUILLOTINE`):** Former medieval bailiff obsessed with three-Ace verdicts.
10. **The Parry Monarch (`CHAR_MONARCH`):** Disgraced duel master who hoards shields and mirrors insults.
11. **The Chaos Jester (`CHAR_JESTER`):** Ex-court fool who swaps hands just to hear the room groan.
12. **The Mistblade Shadow (`CHAR_MISTBLADE`):** Syndicate courier who treats every concealed Queen as a stiletto.

### 5.4 Creative Expansion Characters (`v0.4.0`)
13. **Auditor Vaelen — The Uninvited Taxman *(Recurring Across All 5 Eras)*:** Carries a brass abacus, monocle, and ink-stained cuffs. Appears uninvited in Luxor, Rome, Kutná Hora, Tortuga, and Chicago, remembering how many Florins the player hoards and whether they bribed or defied him earlier. *Secret:* He is the living personification of the Ledger's compounding interest.
14. **Scribe Ptolemos the Nearsighted (`antika` Side Boss / Event):** Brilliant archivist who misplaced his rock-crystal lenses inside an alabaster jar. Reads sevens as kings, forgets whose turn it is when blinded by light, and accidentally tips the player off when squinting at his own hand.
15. **Senator Marcus Vexillus (`rim` Side Boss):** Pompous constitutional pedant convinced the Ouroboros Tavern violates zoning statutes. Forces *"Filibuster Decrees"* onto players unless interrupted by Court/Combo cards.
16. **Lord Barnabáš of the Golden Goose (`stredovek` Side Boss & Event):** Exceptionally wealthy, hilariously theatrical Kutná Hora silver baron wearing seven velvet cloaks simultaneously. Treats *Prší* as an insultingly cheap hobby unless played for absurd Florin stakes — and literally lets players **pay Florins to convert cash directly into Duel Score** (or bribe away his shields) while bragging about his gilded swan barge!
17. **First Mate Barnacle Bob (`objavy` Side Boss):** Deeply suspicious quartermaster who hides illicit Queen cards inside pickled herring barrels and mutters that seagulls are spies for the Iron Curia.
18. **Tommy "Two-Hats" McGinty (`prohibicia` Side Boss):** Astonishingly incompetent yet absurdly lucky high-roller who wears a second fedora beneath his coat in case Syndicate enforcers confiscate the first one. Drops bonus Florins when confused or stunned.
19. **Lady Zdislava the Poisoned Alchemist (`stredovek` Side Contract):** Former Kutná Hora apothecary experimenting with shifting ink distillations; plays wild suit transmutations every second turn.
20. **The Unnamed Scribe (`act_vi` Final Secret Boss):** Seated in an ink-flooded cellar room beyond the Sixth Door, clutching the original unburned quill from 1357 — waiting for someone strong enough to settle Page Zero.

---

## 6. Three Core Unanswered Mysteries

1. **The Smudged Name on Page Zero:** Who actually signed the *very first* line of the Ouroboros Ledger before Ramesses II? *(Hints point to the Wandering Peddler himself — trading his own mortality for an endless wagon route so he could search the eras for a worthy buyer of his debt.)*
2. **The Sixth Locked Door:** Below the main oak bar sits an unnumbered iron latch. Only breaking all Five Seals or assembling 15+ Lore Fragments unlocks **Act VI** — revealing that the Tavern isn't a prison built *by* the Keepers, but a shelter built *by Theodoric* to keep the Ledger's final blank contract out of living hands.
3. **Why Auditor Vaelen Knows Your Pocket Count:** Across 3,200 years of history, Vaelen wears the exact same tarnished cufflinks and asks the exact same question — *"Will you settle in blood, ink, or Florins?"* Because in the Tavern's geometry, every coin minted across the five eras bears the faint ouroboros watermark.

---

## 7. Systemic Game Design Notes Applied to `v0.4.0`
Synthesized from `docs/TUTORIAL_DESIGN.md` and modern systemic deckbuilder principles (*Slay the Spire*, *Balatro*, *Inscryption*):
- **Rule-Breaking Diegetic Encounter Design:** Every side mission and several main stops bend one crisp rule (*Florin Buyout*, *Inverted Card Ranks*, *Shifting Winds/Suits*, *Filibuster Permit Tax*, *Bribeable Rival*) using a clean data-driven `EncounterRulesEngine` instead of fragmented one-off hacks.
- **Personality Through Mechanics:** Characters express greed, incompetence, nearsightedness, or bureaucratic pedantry *through actual card-play and resource interactions* (e.g., Barnabáš spending Florins for Shields & letting players spend Florins for Score; Ptolemos misplaying/misreading under bright glare).
- **Zero-Friction Pacing:** Optional side stops and interactive 2–3-choice narrative events sit cleanly beside the main 4-city ladder without blocking players who want a direct push to the Boss, while rewarding curiosity with Lore Fragments, exclusive card infusions, and Dawn/Throne resonance.
