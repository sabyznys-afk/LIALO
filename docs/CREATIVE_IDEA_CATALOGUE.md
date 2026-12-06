# LIALO `v0.4.0` — Creative Idea Catalogue (100 Original Concepts)

> **Purpose:** Comprehensive pre-implementation creative catalogue spanning 20 Campaign Locations, 20 Characters, 15 Gameplay Modifiers, 15 Unexpected Events, 10 Funny/Absurd Scenarios, 10 Multiplayer Scenarios, and 10 Narrative Twists/Mysteries — followed by Section H's `v0.4.0` Implementation Selection Matrix.  
> **Format:** Every concept declares **(1) Name, (2) Premise, (3) Gameplay Mechanics, (4) Player Interaction, (5) Why It Is Interesting, (6) System Integration, (7) Technical Requirements**.

---

## A. 20 Unique Campaign Location Concepts (`LOC-01` – `LOC-20`)

### `LOC-01` — The Karnak Papyrus Auction (`antika`)
1. **Name:** The Karnak Papyrus Auction
2. **Premise:** Inside a candlelit limestone annex behind Luxor's temple, Scribe Ptolemos auctions sealed deck scrolls between turns.
3. **Gameplay Mechanics:** Activated `ECONOMY_PAPYRUS_AUCTION`: draws cost -3 Score unless the active suit is `GULA`, while Bells combos award +10 bonus Florins.
4. **How Players Interact:** Players hoard `GULA` / Bells cards or pay Florins to skip penalized draws and trigger high-value slams.
5. **Why It Is Interesting:** Turns Era 1's opening desert rhythm into a tight economic puzzle rather than a plain stat climb.
6. **Connection to Existing Systems:** Extends `BattleTable3D` & `ScoringEngine` via `EncounterRulesEngine`, placed on `RegionalMap25D` (`antika`).
7. **Technical Requirements:** `campaign_expansion_data.gd` entry + `EncounterRulesEngine` modifier hooks + `RegionalMap25D` side-contract pin.

### `LOC-02` — Alexandria's Sunken Archive (`antika`)
1. **Name:** Alexandria's Sunken Archive
2. **Premise:** A flooded subterranean scriptorium beneath the Pharos Lighthouse where damp ink blurs lower-value cards every odd turn.
3. **Gameplay Mechanics:** `RANK_INVERSION_TIDE`: on odd rounds (`round % 2 == 1`), `7/8/9/10` invert so 7 scores 18 base pts while `K/E` drop to low base values (`8`), encouraging unconventional combos.
4. **How Players Interact:** Time low-rank Seven/Eight slams on odd turns and save Ace Heart-strikes for even turns.
5. **Why It Is Interesting:** Makes ordinarily weak shedding numbers feel momentarily overpowering.
6. **Connection to Existing Systems:** Hooks `ScoringEngine.calculate_hand_score` context + `RegionalMap25D` (`antika` side node 2).
7. **Technical Requirements:** Round-parity flag check in `EncounterRulesEngine` + live HUD rule-pill tooltip.

### `LOC-03` — The Valley of Inverted Obelisks (`antika`)
1. **Name:** The Valley of Inverted Obelisks
2. **Premise:** An unmapped sandstone depression where echoes play backwards — small hands beat greedy piles.
3. **Gameplay Mechanics:** `MIRROR_HAND_SIZE`: bonus `+22` chips when holding `<= 3` cards; holding `>= 7` cards triggers `-4` trickle tax per turn.
4. **How Players Interact:** Aggressively dump cards every turn instead of hoarding for 4-card Grand Seals.
5. **Why It Is Interesting:** Punishes slow control builds and rewards classic Prší tempo.
6. **Connection to Existing Systems:** `BattleTable3D` turn-end check + `ScoringEngine` context.
7. **Technical Requirements:** Turn-end rule hook in `EncounterRulesEngine`.

### `LOC-04` — The Oasis of Borrowed Shadows (`antika`)
1. **Name:** The Oasis of Borrowed Shadows
2. **Premise:** A nocturnal mirage outpost where neither player sees their top draw pile card and spirits peek back.
3. **Gameplay Mechanics:** Opponent reveals 1 card each time a `THIEF` or `9` card scores; Power Card cooldowns halve.
4. **How Players Interact:** Chain Nine redraws and Thief strikes for heavy intel gameplay.
5. **Why It Is Interesting:** Gives intel cards tactical value beyond raw damage.
6. **Connection to Existing Systems:** `BattleTable3D` AI hand visibility flags.
7. **Technical Requirements:** Future AI hand-peek overlay toggle.

### `LOC-05` — The Senate Filibuster Floor (`rim`)
1. **Name:** The Senate Filibuster Floor
2. **Premise:** Senator Marcus Vexillus buries the table under notarized Roman parchment scrolls banning repetition.
3. **Gameplay Mechanics:** `SENATE_FILIBUSTER`: playing two solo cards of the same suit back-to-back incurs a `-12` Compliance Fine unless broken by a `KNIGHT`/`MERCHANT` class card or a `2+` Combo.
4. **How Players Interact:** Rotate suits intentionally or slam multi-card combos to silence the Senator's gavel.
5. **Why It Is Interesting:** Embodies bureaucratic Roman obstructionism mechanically in a fast card game.
6. **Connection to Existing Systems:** Tracks `last_player_suit` on `BattleTable3D` + side contract pin in `rim`.
7. **Technical Requirements:** `EncounterRulesEngine.evaluate_play_rules()` check + banner callout.

### `LOC-06` — Pompeii's Ash Clock (`rim`)
1. **Name:** Pompeii's Ash Clock
2. **Premise:** A trembling villa terrace where volcanic ash forces an Endurance Trial rather than an endless stall duel.
3. **Gameplay Mechanics:** `OBJECTIVE_ENDURANCE` + `ASH_COUNTDOWN`: survive `5` full rounds above `4 ♥ HP` against an aggressive Ash-buffed gladiator hand (`+20%` rival speed) for instant victory & Relic reward.
4. **How Players Interact:** Pivot completely to `D` Jacks (Shields), defensive Power Cards, and damage mitigation.
5. **Why It Is Interesting:** Creates pure survival drama distinct from standard score races.
6. **Connection to Existing Systems:** `mission_objective` dict inside `BattleTable3D` + `RegionalMap25D` (`rim` side node 2).
7. **Technical Requirements:** Objective tracker pill in `BattleTable3D` + victory condition override.

### `LOC-07` — Baths of Caracalla — Steam Pact (`rim`)
1. **Name:** Baths of Caracalla — Steam Pact
2. **Premise:** Dense thermal steam hides suit ink every third round while doubling Heart-suit healing.
3. **Gameplay Mechanics:** `CERVEN` plays restore `+1 ♥ HP` max once per duel; Wild Queens cannot target `ZELEN`.
4. **How Players Interact:** Hunt Heart suits during brutal attrition duels.
5. **Why It Is Interesting:** Ties Roman architecture directly to suit survival.
6. **Connection to Existing Systems:** `BattleTable3D` heal + suit-lock validation.
7. **Technical Requirements:** Valid-suit filter hook in `BattleRulesEngine`.

### `LOC-08` — Crossing of the Rubicon Ferry (`rim`)
1. **Name:** Crossing of the Rubicon Ferry
2. **Premise:** Once a Sword Wager or Power Card commits on this ferry, there is no turning back — Vetoes are locked after frame 1.
3. **Gameplay Mechanics:** Opening hand veto disabled; winning deals double Florins (`×2.0`).
4. **How Players Interact:** High-variance "aleae iacta est" risk encounter.
5. **Why It Is Interesting:** Historical motto expressed as a clean rule lock.
6. **Connection to Existing Systems:** `BattleTable3D.wager_veto_hand_btn` lock flag.
7. **Technical Requirements:** Loadout boolean flag `forbid_veto`.

### `LOC-09` — Gilded Exchange of Kutná Hora (`stredovek`)
1. **Name:** Gilded Exchange of Kutná Hora
2. **Premise:** Lord Barnabáš's opulent Bohemian silver counting house where **money talks louder than cards**.
3. **Gameplay Mechanics:** `FLORIN_BUYOUT_ARENA`: unlocks an active HUD button **Bribe / Invest (`25 Fl → +40 Score & -1 Rival Shield`)**, while Barnabáš starts with `+3` Shields bought with his own purse!
4. **How Players Interact:** Balance spending hard-earned Florins to out-muscle Barnabáš vs saving cash for Peddler relics.
5. **Why It Is Interesting:** Directly fulfills the fantasy of an absurdly rich eccentric merchant fighting via economic weight!
6. **Connection to Existing Systems:** Uses live `player_gold`, `player_score`, and new `Bribe / Trade` action inside `BattleTable3D` + `RegionalMap25D` (`stredovek`).
7. **Technical Requirements:** `EncounterRulesEngine` buyout flag + dynamic action button in bottom dock.

### `LOC-10` — Prague Alchemists' Backroom (`stredovek`)
1. **Name:** Prague Alchemists' Backroom
2. **Premise:** Hidden behind a copper alembic off Charles Bridge, Lady Zdislava distills cards into shifting elements.
3. **Gameplay Mechanics:** `ALCHEMIST_TRANSMUTE`: every 2nd turn, the active table suit automatically transmutes clockwise (`CERVEN → ZALUD → GULA → ZELEN`) AND `MAGE` cards fire `+14` bonus pts!
4. **How Players Interact:** Anticipate the upcoming clockwise suit shift to set up massive turns.
5. **Why It Is Interesting:** Feels genuinely magical and rewards foresight without adding clutter.
6. **Connection to Existing Systems:** Turn-counter suit shift in `BattleTable3D` + `RegionalMap25D` (`stredovek` side node 2).
7. **Technical Requirements:** `EncounterRulesEngine.on_turn_advance` suit rotation hook.

### `LOC-11` — Karlštejn Chapel Scaffolding (`stredovek`)
1. **Name:** Karlštejn Chapel Scaffolding
2. **Premise:** High above the limestone valley where Theodoric painted gold leaf portraits in 1357.
3. **Gameplay Mechanics:** `CHIVALRY_HONOR_PACT`: Sevens cannot stack draw penalties; Court cards (`D/H/K/E`) gain `+12` honor chips.
4. **How Players Interact:** Clean gentleman's duel highlighting Court ranks.
5. **Why It Is Interesting:** Emotional anchor echoing Theodoric's tragedy.
6. **Connection to Existing Systems:** `BattleTable3D` & `StoryData` flashback hook.
7. **Technical Requirements:** Seven-stack suppression flag.

### `LOC-12` — Tortuga's Liar's Barrel (`objavy`)
1. **Name:** Tortuga's Liar's Barrel
2. **Premise:** A rum-soaked harbor pier where First Mate Barnacle Bob introduces **Purist Prší Duel** stakes over an oak powder keg.
3. **Gameplay Mechanics:** `OBJECTIVE_SHED_FIRST` (`Purist Prší`): Target Score is irrelevant — first player to **empty their entire hand (`0 cards`)** wins the round and takes **3× Florin bounty (`+95 Fl`)**!
4. **How Players Interact:** Ditch heavy point-farming combos in favor of ruthless hand-shedding speed.
5. **Why It Is Interesting:** Flips the deckbuilder scoring mindset back onto lightning-fast Prší shedding!
6. **Connection to Existing Systems:** `PirateOceanMap3D` side buoy + `BattleTable3D` objective hook.
7. **Technical Requirements:** `mission_objective.type == "SHED_FIRST"` win check + `PirateOceanMap3D` pin.

### `LOC-13` — Bermuda Ghost Regatta (`objavy`)
1. **Name:** Bermuda Ghost Regatta
2. **Premise:** Two ghost brigantines locked inside swirling emerald fog where cards drift between hands.
3. **Gameplay Mechanics:** `TEMPEST_COMBO_CONTRACT` (`Combo Mastery`): Win automatically by landing **3 multi-card Combos (`2+` cards)** OR reaching target score while `SHIFTING_WINDS` spins the compass every 2 turns.
4. **How Players Interact:** Assemble multi-card combos quickly despite unstable suits.
5. **Why It Is Interesting:** Creates tense pirate chaos matching Era 4's ocean tone.
6. **Connection to Existing Systems:** `PirateOceanMap3D` ghost buoy #2 + `BattleTable3D` objective counter.
7. **Technical Requirements:** `combo_count_progress` HUD tracker + `PirateOceanMap3D` pin.

### `LOC-14` — Nassau Smugglers' Cove (`objavy`)
1. **Name:** Nassau Smugglers' Cove
2. **Premise:** Contraband cards marked *Royal Mint* appear randomly in both hands each deal.
3. **Gameplay Mechanics:** Smuggled `GULA` cards grant `+12g` but cost `-1 HP` if held at match end.
4. **How Players Interact:** Push greed vs cleanup risk.
5. **Why It Is Interesting:** Mirrors pirate contraband risk directly in hand management.
6. **Connection to Existing Systems:** Post-match settlement hook.
7. **Technical Requirements:** Contraband tag on dealt cards.

### `LOC-15` — Atlantic City High-Rollers Vault (`prohibicia`)
1. **Name:** Atlantic City High-Rollers Vault
2. **Premise:** A chandelier-lit boardwalk backroom run by Tommy "Two-Hats" McGinty where every raise doubles the pot.
3. **Gameplay Mechanics:** `DOUBLE_DOWN_STAKES`: Starting Sword/Gold wager returns **3× Florins**, Court combos yield escalating Florin jackpots, and Tommy accidentally drops `+8 Fl` whenever stunned by an Ace!
4. **How Players Interact:** Hunt Ace stuns to shake loose Tommy's hidden pocket change while surviving fast rounds.
5. **Why It Is Interesting:** Turns Era 5 into an electric gangster casino heist with comedy flair.
6. **Connection to Existing Systems:** `RegionalMap25D` (`prohibicia` side node 1) + `BattleTable3D` Ace-stun reward trigger.
7. **Technical Requirements:** `EncounterRulesEngine` stun-loot & triple wager hook.

### `LOC-16` — Chicago Speakeasy Audit Room (`prohibicia`)
1. **Name:** Chicago Speakeasy Audit Room
2. **Premise:** Behind a false telephone booth, Auditor Vaelen's Syndicate branch enforces **The Ledger's Cursed Interest**.
3. **Gameplay Mechanics:** `AUDITOR_INTEREST_TAX`: Rival starts with `+20` score; every round taxes `5%` of player's unspent Florins into Rival shields unless you land a **4-class or Combo strike**!
4. **How Players Interact:** Punishes hoarding massive Florin banks passively; rewards decisive multi-card punches.
5. **Why It Is Interesting:** Directly reacts to the player's campaign wallet!
6. **Connection to Existing Systems:** `RegionalMap25D` (`prohibicia` side node 2) + `run_profile["gold"]` check.
7. **Technical Requirements:** Round-start wealth tax rule inside `EncounterRulesEngine`.

### `LOC-17` — Brooklyn Dry-Law Freight Yard (`prohibicia`)
1. **Name:** Brooklyn Dry-Law Freight Yard
2. **Premise:** Federal agents raid if too many Power Cards fire in one duel.
3. **Gameplay Mechanics:** Playing >2 Power Cards triggers an extra `+2` draw "Raid Inspection".
4. **How Players Interact:** Lean on raw suit classes instead of Power Card spam.
5. **Why It Is Interesting:** Shakes up lategame Power-reliant comfort builds.
6. **Connection to Existing Systems:** `BattleTable3D` power counter check.
7. **Technical Requirements:** Turn trigger on `power_id != ""`.

### `LOC-18` — The Sixth Locked Door (`act_vi`)
1. **Name:** The Sixth Locked Door — Cellar of Page Zero
2. **Premise:** Unlocked in `World 3D` after clearing all 5 Eras or discovering 15+ Lore Fragments. Below the tavern floorboards waits **The Unnamed Scribe** at an ink-stained mahogany desk.
3. **Gameplay Mechanics:** `ACT_VI_CLIMAX`: Combines rotating Era Law shifts every 3 rounds (`PHARAOH_SEAL → CAESAR_TRIBUTE → CROWN_DECREE → SHIFTING_WINDS → DON_RACKETEER`), Phase-2 escalation dialogue, and unlocks **Secret Lore Fragment #25** + exclusive **Ink Scribe Seal**!
4. **How Players Interact:** Adapt across every era's signature rule inside one climactic gauntlet duel!
5. **Why It Is Interesting:** Unites all 5 historical chapters mechanically and narratively behind the game's biggest mystery.
6. **Connection to Existing Systems:** New unlockable beacon node in `DownpourRoot` (`WORLD_3D`) + `BattleTable3D` rotating rule engine.
7. **Technical Requirements:** `ERA_STAGES` / `CAMPAIGN_EXPANSION` Act VI boss definition + `downpour_root.gd` 3D map pin.

### `LOC-19` — Midnight Express Train Car (`prohibicia`)
1. **Name:** Midnight Express Train Car
2. **Premise:** Speeding sleeper carriage where lights flicker off between stations.
3. **Gameplay Mechanics:** Alternating lit/dark turns alter draw penalty severity.
4. **How Players Interact:** Time defensive draws for lit turns.
5. **Why It Is Interesting:** Cinematic noir staging inside standard rules.
6. **Connection to Existing Systems:** Lighting tween hook in `BattleTable3D`.
7. **Technical Requirements:** Dynamic key-light intensity modulation.

### `LOC-20` — Clockmaker's Atelier Behind the Tap (`act_vi`)
1. **Name:** Clockmaker's Atelier Behind the Tap
2. **Premise:** A tiny crawlspace filled with stopped brass chronometers belonging to patrons who never settled.
3. **Gameplay Mechanics:** Both hands reset to 4 cards every 4 turns ("Chronometer Chime").
4. **How Players Interact:** Forces brisk sprint bursts between resets.
5. **Why It Is Interesting:** Subverts long-game setup comfort.
6. **Connection to Existing Systems:** Turn-modulo hand refresh rule.
7. **Technical Requirements:** Hand-rebuild trigger every 4 turns.

---

## B. 20 Memorable Character Concepts (`CHR-01` – `CHR-20`)

### `CHR-01` — Lord Barnabáš of the Golden Goose
1. **Name:** Lord Barnabáš of the Golden Goose
2. **Premise:** Absurdly wealthy, hilariously self-important Kutná Hora trade magnate wearing seven velvet cloaks who tries to solve every dispute—and card deficit—by throwing Florins.
3. **Gameplay Mechanics:** AI buys shields with cash (`gold > 0` boosts rival defense), lets player click **Bribe / Invest (`25 Fl → +40 Score & -1 Shield`)**, and drops rich gold loot on defeat.
4. **How Players Interact:** Outspend him, bait his vanity in events, or rob his purse with `THIEF` cards.
5. **Why It Is Interesting:** Comedic, memorable personality whose wealth literally drives combat rules without relying on real-world stereotypes.
6. **Connection to Existing Systems:** Side Boss in `stredovek` (`LOC-09`) + Event `EVT-05` + Lore Dossier.
7. **Technical Requirements:** `npc_personality: "WEALTHY_BARON"` in `EncounterRulesEngine` + custom combat barks.

### `CHR-02` — Auditor Vaelen, The Uninvited Taxman
1. **Name:** Auditor Vaelen, The Uninvited Taxman
2. **Premise:** Dry, bone-polite time-hopping Ledger auditor appearing across ALL 5 eras, remembering your Florin balance and prior choices.
3. **Gameplay Mechanics:** Scales opening Shield / tax based on `run_profile["gold"]` and tracks `audit_strikes` across eras; accepts partial settlements or penalizes tax evaders (`PROHIBICIA` audit boss & multi-era cameo events).
4. **How Players Interact:** Pay nominal compliance fees, bluff, or outplay his `AUDITOR_INTEREST_TAX` rule.
5. **Why It Is Interesting:** Continuity glue tying 3,200 years of isolated eras into one reactive campaign!
6. **Connection to Existing Systems:** Saves `taxman_memory` inside `run_profile["story_choices"]` + side boss & events.
7. **Technical Requirements:** Persistent cross-era dialogue variants in `TavernEventModal` + `EncounterRulesEngine`.

### `CHR-03` — Scribe Ptolemos the Nearsighted
1. **Name:** Scribe Ptolemos the Nearsighted
2. **Premise:** Brilliant Karnak papyrus keeper who refuses to admit he lost his spectacles, squinting furiously at his cards.
3. **Gameplay Mechanics:** `NEARSIGHTED_SCRIBE` AI quirk: occasionally mis-reads suits (`7` mistaken for `K` or plays sub-optimal suit shifts) and mutters hilarious self-contradicting barks, while enforcing steep draw taxes!
4. **How Players Interact:** Exploit his visual confusion while respecting his papyrus tax rule.
5. **Why It Is Interesting:** Makes an opponent feel charmingly human and fallible through actual AI play.
6. **Connection to Existing Systems:** AI behavior modifier in `BattleTable3D` / `EncounterRulesEngine` + `antika` side node.
7. **Technical Requirements:** Personality tag `"NEARSIGHTED_SCRIBE"` affecting AI barks & card priority noise.

### `CHR-04` — Senator Marcus Vexillus
1. **Name:** Senator Marcus Vexillus
2. **Premise:** Self-styled Guardian of Roman Zoning Law convinced the Ouroboros Tavern lacks a valid liquor & card license.
3. **Gameplay Mechanics:** `SENATE_FILIBUSTER` compliance fines on repeated solo suits + dramatic "POINT OF ORDER!" interrupt barks whenever you stack combos.
4. **How Players Interact:** Break his filibuster with Knights, Merchants, or 2+ Combos.
5. **Why It Is Interesting:** Satirizes bureaucratic Pomp inside Imperial Rome.
6. **Connection to Existing Systems:** Side boss in `rim` (`LOC-05`) + Lore Dossier.
7. **Technical Requirements:** Personality `"BUREAUCRAT_FILIBUSTER"` + custom barks.

### `CHR-05` — First Mate Barnacle Bob
1. **Name:** First Mate Barnacle Bob
2. **Premise:** Twitchy Tortuga smuggler convinced seagulls work for the Iron Curia and hiding wild Queens inside herring barrels.
3. **Gameplay Mechanics:** Plays **Purist Prší Duel** (`SHED_FIRST`) aggressively, hoarding Queens (`H`) to sabotage your chosen suit at the last card.
4. **How Players Interact:** Race him to zero cards before his contraband Queens ruin your suit lock!
5. **Why It Is Interesting:** Turns Era 4's side stop into a tense comedic sprint.
6. **Connection to Existing Systems:** Side boss in `objavy` (`LOC-12`) + `PirateOceanMap3D`.
7. **Technical Requirements:** `"SMUGGLER_RACER"` AI preference + custom barks.

### `CHR-06` — Tommy "Two-Hats" McGinty
1. **Name:** Tommy "Two-Hats" McGinty
2. **Premise:** Endearingly clueless Atlantic City small-timer wearing two fedoras stacked together "for tax redundancy" who keeps stumbling into high-roller tables.
3. **Gameplay Mechanics:** `CLUMSY_HIGHROLLER`: Drops `+8 Fl` directly into your pocket whenever hit by an Ace or 3+ Combo, yet enjoys absurdly lucky Power Card draws!
4. **How Players Interact:** Hit him with Aces early to farm his falling hats/coins before his luck snowballs.
5. **Why It Is Interesting:** Absurd comic relief with tangible economic reward.
6. **Connection to Existing Systems:** Side boss in `prohibicia` (`LOC-15`) + Lore Dossier.
7. **Technical Requirements:** `"CLUMSY_HIGHROLLER"` stun/combo Florin drop trigger.

### `CHR-07` — Lady Zdislava the Poisoned Alchemist
1. **Name:** Lady Zdislava the Poisoned Alchemist
2. **Premise:** Sleep-deprived Kutná Hora apothecary tasting her own ink distillations, cheerfully turning every round's ruling suit into a surprise brew.
3. **Gameplay Mechanics:** Clockwise suit rotation (`ALCHEMIST_TRANSMUTE`) + drops rare Alchemist Lore Fragment on victory.
4. **How Players Interact:** Surf her automatic suit rotations into huge `MAGE` synergies.
5. **Why It Is Interesting:** Combines Bohemian guild lore with kinetic board manipulation.
6. **Connection to Existing Systems:** Side boss in `stredovek` (`LOC-10`) + Lore Codex.
7. **Technical Requirements:** `"ALCHEMIST_TRANSMUTE"` rule hook.

### `CHR-08` — The Unnamed Scribe (`act_vi`)
1. **Name:** The Unnamed Scribe
2. **Premise:** The silent figure waiting behind the Sixth Door — neither villain nor jailer, merely the author holding the unburned quill of Page Zero.
3. **Gameplay Mechanics:** Cycles all 5 era boss decrees sequentially across turns (`ERA_CAROUSEL`) with deep Phase-2 philosophical dialogue reacting to your `Dawn/Throne` history!
4. **How Players Interact:** Master every mechanic learned across 5 eras to win Page Zero's confession.
5. **Why It Is Interesting:** Gives players a true post-campaign pinnacle challenge steeped in lore.
6. **Connection to Existing Systems:** Act VI climax (`LOC-18`) + `ChronicleCodexPanel`.
7. **Technical Requirements:** Rotating `era_carousel` law engine + Act VI comic/reward integration.

### `CHR-09` — Gaius the Homesick Cook (`rim`)
1. **Name:** Gaius the Homesick Cook
2. **Premise:** Centurion's camp chef who would rather trade garlic recipes than fight, forfeiting early if you play three `ZELEN` (herb) cards.
3. **Gameplay Mechanics:** Secret peaceful win trigger upon 3 `ZELEN` plays!
4. **How Players Interact:** Discoverable flavor victory.
5. **Why It Is Interesting:** Rewards roleplay experimentation.
6. **Connection to Existing Systems:** Future optional hidden contract trigger.
7. **Technical Requirements:** Suit counter win trigger.

### `CHR-10` — Mistress Hesperia of the Blind Lantern (`objavy`)
1. **Name:** Mistress Hesperia
2. **Premise:** Lighthouse keeper who secretly sells rigged weather charts to both Pirates and Royal Navy.
3. **Gameplay Mechanics:** Offers mid-match wind-direction buyouts.
4. **How Players Interact:** Pay to reverse `SHIFTING_WINDS`.
5. **Why It Is Interesting:** Morally gray maritime broker.
6. **Connection to Existing Systems:** `PirateOceanMap3D` event/contract.
7. **Technical Requirements:** Event modal + buff flag.

### `CHR-11` — Brother Bartholomew the Compulsive Shuffler
1. **Name:** Brother Bartholomew
2. **Premise:** Cleric who accidentally shuffles monastery grocery receipts into his Prší deck.
3. **Gameplay Mechanics:** Periodically injects dummy "Cabbage Receipt (0 pts)" junk cards that discard cleanly for `+5 Fl`.
4. **How Players Interact:** Monetize his clerical mistakes.
5. **Why It Is Interesting:** Pure slapstick card flavor.
6. **Connection to Existing Systems:** Custom temp card spawn.
7. **Technical Requirements:** Temp card table.

### `CHR-12` — Kaelen the Relic Appraiser
1. **Name:** Kaelen the Relic Appraiser
2. **Premise:** Snobbish Peddler rival who refuses to play opponents carrying starter-only gear.
3. **Gameplay Mechanics:** Grants `+30 Fl` if player brings 2+ relics; taunts minimalists.
4. **How Players Interact:** Loadout pride check.
5. **Why It Is Interesting:** Makes collection feel noticed by NPCs.
6. **Connection to Existing Systems:** Checks `active_relics.size()` at duel start.
7. **Technical Requirements:** Loadout bark check.

### `CHR-13` — Salome the Sand-Glass Dancer
1. **Name:** Salome
2. **Premise:** Desert chronomancer obsessed with fast turns (`<= 10s`).
3. **Gameplay Mechanics:** Playing fast grants combo speed bonus; dawdling costs chips.
4. **How Players Interact:** Rewards snappy pace.
5. **Why It Is Interesting:** Turns pacing into a mechanic.
6. **Connection to Existing Systems:** Turn timer delta hook.
7. **Technical Requirements:** Turn-duration tracker.

### `CHR-14` — Praetorian Quintus the Confused
1. **Name:** Praetorian Quintus
2. **Premise:** Night-watch guard who mistakes the wandering player for an Imperial Card Inspector and eagerly hands over bribes.
3. **Gameplay Mechanics:** Event NPC yielding either free Florins, relic polish, or a laughable "inspection duel".
4. **How Players Interact:** Bluff him with straight-faced bureaucratic jargon.
5. **Why It Is Interesting:** Memorable comic breathing room in Act II.
6. **Connection to Existing Systems:** Branching event `EVT-04` (`rim`).
7. **Technical Requirements:** `TavernEventModal` choice tree.

### `CHR-15` — Madame Vespera of the Back Alley
1. **Name:** Madame Vespera
2. **Premise:** Chicago jazz-club pianist whose chords dictate which rank triggers critical hits each round.
3. **Gameplay Mechanics:** Musical rank spotlight (`7`/`10`/`D`) shifts each turn for double chips.
4. **How Players Interact:** Rhythm-matched card selection.
5. **Why It Is Interesting:** Synthesizes 1920s jazz identity with math.
6. **Connection to Existing Systems:** Rotating featured rank indicator.
7. **Technical Requirements:** Audio-synced spotlight HUD pill.

### `CHR-16` — Master Blacksmith Ondřej
1. **Name:** Master Blacksmith Ondřej
2. **Premise:** Theodoric's old Kutná Hora drinking buddy who tunes swords with wild over-enthusiasm.
3. **Gameplay Mechanics:** Event blacksmith upgrading one card's Infusion or cracking an old sword for double gold wager.
4. **How Players Interact:** Risk a blade temper gamble.
5. **Why It Is Interesting:** Connects Prague history to Deck Forge systems.
6. **Connection to Existing Systems:** Grants real `card_infusions` in `run_profile`.
7. **Technical Requirements:** `TavernEventModal` card infusion grant.

### `CHR-17` — Captain "Dry-Powder" McCree
1. **Name:** Captain McCree
2. **Premise:** Pirate terrified of fire (`IGNIS` phials) who immediately panics if burned.
3. **Gameplay Mechanics:** `IGNIS` damage doubles vs him while breaking his composure barks.
4. **How Players Interact:** Punish his phobia with 3D table items.
5. **Why It Is Interesting:** Makes 3D tabletop items feel personal to specific rivals.
6. **Connection to Existing Systems:** `magic_puf_bottle` reaction tag.
7. **Technical Requirements:** Rival vulnerability tag.

### `CHR-18` — Theodoric's Shadow Memory
1. **Name:** Shadow of 1357
2. **Premise:** An ink echo of young Magister Theodoric still defending Charles IV's honor inside the Ledger.
3. **Gameplay Mechanics:** Appears in Act VI or high-Throne routes questioning your motives.
4. **How Players Interact:** Dialogue & combat clash testing conviction.
5. **Why It Is Interesting:** Deepens Theodoric's internal conflict.
6. **Connection to Existing Systems:** Story alignment conditional dialogue.
7. **Technical Requirements:** `dawn_cnt` vs `throne_cnt` check.

### `CHR-19` — The Peddler's Silent Mule ("Grosz")
1. **Name:** Grosz the Mule
2. **Premise:** The Peddler's impossibly patient pack animal wearing tiny leather spectacles; appears in Camp events holding lost cards in its feedbag.
3. **Gameplay Mechanics:** Event encounter offering a "Feed Apple (`5 Fl`)" trade for an unexpected Relic Shard or Rare Lore Fragment!
4. **How Players Interact:** Kindness yields unexpected lore secrets!
5. **Why It Is Interesting:** Heartwarming, absurd running gag with actual progression payoff.
6. **Connection to Existing Systems:** Event reward -> Lore Fragment unlock.
7. **Technical Requirements:** `TavernEventModal` special pet event.

### `CHR-20` — Inspector Finch (Treasury Novice)
1. **Name:** Inspector Finch
2. **Premise:** Overwhelmed 1929 Treasury clerk carrying three filing cabinets who accidentally drops half the Syndicate's marked bills when intimidated.
3. **Gameplay Mechanics:** Event granting Florins vs Dawn-aligned cover-up options.
4. **How Players Interact:** Bribe, confuse, or assist him.
5. **Why It Is Interesting:** Grounds Prohibition humor in frantic paper-pushing chaos.
6. **Connection to Existing Systems:** `prohibicia` Event `EVT-09`.
7. **Technical Requirements:** Event modal + `story_choices` persistence.

---

## C. 15 Unusual Gameplay Modifiers (`MOD-01` – `MOD-15`)

### `MOD-01` — Florin Buyout Arena (`FLORIN_BUYOUT`)
1. **Name:** Florin Buyout Arena
2. **Premise:** Converts raw Florins directly into mid-duel Score & Shield breaks.
3. **Gameplay Mechanics:** Enables active **`💰 Bribe (+40 Score / -1 Rival Shield for 25 Fl)`** button during Player turn; Rival gains passive Shields scaling with greed.
4. **How Players Interact:** Click the Bribe pill inside the Battle HUD whenever Florins outweigh cards in hand.
5. **Why It Is Interesting:** Makes campaign currency feel viscerally weaponizable mid-combat.
6. **Connection to Existing Systems:** Integrates `player_gold` + `BattleTable3D` HUD + `EncounterRulesEngine`.
7. **Technical Requirements:** Action pill in `BattleTable3D` + `EncounterRulesEngine` config.

### `MOD-02` — Inverted Value Tide (`RANK_INVERSION_TIDE`)
1. **Name:** Inverted Value Tide
2. **Premise:** Every odd turn flips card math upside down (`7` becomes King-weight, Courts shrink).
3. **Gameplay Mechanics:** On odd rounds (`round % 2 == 1`), `ScoringEngine` re-weights base card chips (`7→18, 8→16, 9→14, 10→12, D→10, H→9, K→8, E→8`).
4. **How Players Interact:** Time cheap numbered slams on odd turns and save Courts for even turns!
5. **Why It Is Interesting:** Completely upends deck-value autopilot without breaking Prší suit rules.
6. **Connection to Existing Systems:** `ScoringEngine.calculate_hand_score` context + `EncounterRulesEngine`.
7. **Technical Requirements:** Clean chip-override lookup in `ScoringEngine`.

### `MOD-03` — Senate Filibuster Tax (`SENATE_FILIBUSTER`)
1. **Name:** Senate Filibuster Tax
2. **Premise:** Bureaucratic decree outlawing repetitive solo plays of the same suit twice in a row.
3. **Gameplay Mechanics:** Solo play matching previous turn's player suit suffers `-12` penalty unless it is `KNIGHT`/`MERCHANT` or part of a `2+` Combo.
4. **How Players Interact:** Alternate suits or play multi-card combos to outmaneuver red tape.
5. **Why It Is Interesting:** Punishes lazy autopilot matching cleanly.
6. **Connection to Existing Systems:** `ScoringEngine` / `EncounterRulesEngine` play evaluator.
7. **Technical Requirements:** Track `last_player_suit` per turn.

### `MOD-04` — Purist Prší Shedding (`SHED_FIRST`)
1. **Name:** Purist Prší Shedding
2. **Premise:** Pure classic shedding stakes — empty your hand to `0` cards to claim immediate victory!
3. **Gameplay Mechanics:** Win immediately when `player_hand.is_empty()` regardless of Score threshold; AI chases shedding too.
4. **How Players Interact:** Prioritize `+2` Seven traps, Queen suit locks, and emptying cheap cards fast.
5. **Why It Is Interesting:** Honors traditional Prší inside the roguelike frame!
6. **Connection to Existing Systems:** `BattleTable3D` win resolution + Objective pill.
7. **Technical Requirements:** `objective_type == "SHED_FIRST"` victory branch.

### `MOD-05` — Endurance Trial (`ENDURANCE_SURVIVE`)
1. **Name:** Endurance Trial
2. **Premise:** Survive `N` rounds above minimum HP against relentless opponent aggression.
3. **Gameplay Mechanics:** Duel auto-wins once `current_round >= target_rounds` while `player_hp >= min_hp`.
4. **How Players Interact:** Stack Shields (`D` Jacks), defensive Power Cards, and healing rather than greedy scoring.
5. **Why It Is Interesting:** Reverses offense-only scoring builds.
6. **Connection to Existing Systems:** `BattleTable3D` round advance hook + HUD progress bar.
7. **Technical Requirements:** `objective_type == "ENDURANCE"` tracker.

### `MOD-06` — Combo Mastery Contract (`COMBO_MASTERY`)
1. **Name:** Combo Mastery Contract
2. **Premise:** Prove technical mastery by landing `N` multi-card Combos (`2+` cards) in one duel.
3. **Gameplay Mechanics:** Completing `N` multi-card slams triggers automatic Guild Contract Victory (`+bonus Florins & Lore`).
4. **How Players Interact:** Hold pairs of `8`s / `E`s cleanly and chain right-click combos.
5. **Why It Is Interesting:** Teaches high-level LIALO combo play naturally.
6. **Connection to Existing Systems:** `BattleTable3D` combo count increment + HUD badge.
7. **Technical Requirements:** `objective_type == "COMBO_COUNT"` tracker.

### `MOD-07` — Alchemist Clockwise Transmutation (`ALCHEMIST_TRANSMUTE`)
1. **Name:** Alchemist Clockwise Transmutation
2. **Premise:** Unstable crucible fumes rotate the table's ruling suit every 2nd turn.
3. **Gameplay Mechanics:** Auto-rotates `active_suit` (`CERVEN → ZALUD → GULA → ZELEN`) + awards `+14` pts on `MAGE` plays.
4. **How Players Interact:** Pre-stage hands knowing which suit arrives next turn!
5. **Why It Is Interesting:** Turns luck into calculable elemental prediction.
6. **Connection to Existing Systems:** `BattleTable3D` turn cycle + visual callout.
7. **Technical Requirements:** `EncounterRulesEngine` suit-cycle step.

### `MOD-08` — Auditor's Wealth Tax (`AUDITOR_INTEREST_TAX`)
1. **Name:** Auditor's Wealth Tax
2. **Premise:** Carrying deep Florin pockets makes Vaelen charge compounding shield interest each round.
3. **Gameplay Mechanics:** At round start, `5%` of `player_gold` converts into `+Rival Score` unless player landed a Combo last turn!
4. **How Players Interact:** Spend Florins at the Peddler or keep aggressive Combo streaks alive.
5. **Why It Is Interesting:** Connects macro campaign wealth directly to encounter difficulty.
6. **Connection to Existing Systems:** Reads `player_gold` inside `EncounterRulesEngine`.
7. **Technical Requirements:** Turn-start tax hook in `BattleTable3D`.

### `MOD-09` — Era Carousel (`ACT_VI_CAROUSEL`)
1. **Name:** Era Carousel
2. **Premise:** Page Zero destabilizes time, cycling through all 5 Era Laws every 2 turns!
3. **Gameplay Mechanics:** Shifts active boss law across `PHARAOH_SEAL → CAESAR_TRIBUTE → CROWN_DECREE → SHIFTING_WINDS → DON_RACKETEER`.
4. **How Players Interact:** Pivot tactics fluidly across five eras of rules in a single final duel.
5. **Why It Is Interesting:** Ultimate test of game mastery for Act VI.
6. **Connection to Existing Systems:** Act VI boss stage (`LOC-18`).
7. **Technical Requirements:** Active-mod array cycling in `BattleTable3D` / `EncounterRulesEngine`.

### `MOD-10` — Hand Swap Carousel (`MP_JESTER_CAROUSEL`)
1. **Name:** Hand Swap Carousel
2. **Premise:** Every 4 rounds in Chaos Multiplayer, all living seats pass half their hand clockwise!
3. **Gameplay Mechanics:** Server-authoritative rotation of random cards between alive `MpAuthority` seats with synchronized VFX banner.
4. **How Players Interact:** Dump prized Aces before Turn 4 or trap neighbors with unplayable leftovers!
5. **Why It Is Interesting:** Guaranteed hilarious table-talk moments in multiplayer!
6. **Connection to Existing Systems:** `MpAuthority` round-advance hook + `MpBattleTable3D` VFX banner.
7. **Technical Requirements:** Chaos Mutator toggle in MP Lobby + authoritative shuffle sync.

### `MOD-11` — Royal Bounty Crown (`MP_KING_CROWN`)
1. **Name:** Royal Bounty Crown
2. **Premise:** One player wears the Golden Crown (`+30 Max HP, +5g/turn`) while all others plot their dethroning.
3. **Gameplay Mechanics:** Dealing the lethal or highest Ace/Combo hit to the King transfers the Crown + triggers `+25g` bounty reward!
4. **How Players Interact:** Form temporary alliances to topple the King, then immediately betray each other!
5. **Why It Is Interesting:** Classic social table drama built natively into Prší HP combat.
6. **Connection to Existing Systems:** `MpConfig.MP_MODE_KING` + `MpAuthority`.
7. **Technical Requirements:** `king_seat` state field + overhead crown marker in `MpBattleTable3D`.

### `MOD-12` — Pacifist Vow (`VOW_OF_VELVET`)
1. **Name:** Vow of Velvet
2. **Premise:** Direct HP damage triggers double reflection; victory comes purely via pure Chalice scoring.
3. **Gameplay Mechanics:** Disables Ace HP strikes; doubles passive Relic chip multipliers.
4. **How Players Interact:** Pure math puzzle duel.
5. **Why It Is Interesting:** Contrast relief after brutal King/Ace brawls.
6. **Connection to Existing Systems:** Damage-reflect rule flag.
7. **Technical Requirements:** Context multiplier override.

### `MOD-13` — Blind Top-Card Gambit (`BLIND_DISCARD`)
1. **Name:** Blind Top-Card Gambit
2. **Premise:** Discard pile suit indicator flickers hidden every other round; recall what you played!
3. **Gameplay Mechanics:** Memory twist adding `+30%` bonus score if played blind without peeking.
4. **How Players Interact:** Track played suits mentally.
5. **Why It Is Interesting:** High tension low-code variant.
6. **Connection to Existing Systems:** `discard_pile` UI mask flag.
7. **Technical Requirements:** Suit indicator veil + bonus check.

### `MOD-14` — Double Wager Fever (`DOUBLE_WAGER_STAKES`)
1. **Name:** Double Wager Fever
2. **Premise:** High-roller boardwalk rules tripling wager payouts and adding `+8 Fl` Ace-stun pinata drops!
3. **Gameplay Mechanics:** Multiplies duel gold reward by `2.0–3.0×` and triggers live Florin drops on enemy stuns.
4. **How Players Interact:** Stake Sword proudly and fish for `E` stuns.
5. **Why It Is Interesting:** Thrilling jackpot dopamine loop.
6. **Connection to Existing Systems:** `LOC-15` Tommy Two-Hats encounter rule.
7. **Technical Requirements:** `EncounterRulesEngine` stun-loot & reward mult flag.

### `MOD-15` — Zero-Limit Blitz (`BLITZ_ESCALATION`)
1. **Name:** Zero-Limit Blitz
2. **Premise:** Both players draw 2 cards per draw action instead of 1, swelling hands into huge 8-chain slaughters.
3. **Gameplay Mechanics:** `draw_count = 2` multiplies hand velocity cleanly.
4. **How Players Interact:** Set up absurd 4×–6× Eight Chains!
5. **Why It Is Interesting:** Explosive spectacle change using one integer override.
6. **Connection to Existing Systems:** Draw-loop count override in `BattleTable3D`.
7. **Technical Requirements:** `rules_cfg["draw_per_click"]`.

---

## D. 15 Unexpected Encounters & Branching Events (`EVT-01` – `EVT-15`)

### `EVT-01` — The Blind Cartographer of Alexandria (`antika`)
1. **Name:** The Blind Cartographer of Alexandria
2. **Premise:** Inside a salt-stained map booth, an elderly cartographer trades distorted Nile ink charts for guidance.
3. **Gameplay Mechanics:** 3 choices: *(a)* Guide his compass fairly (`+1 Dawn`, Lore Fragment `#04`, `-10 Fl`), *(b)* Take his gilded drafting seal (`+35 Fl`, `+1 Throne`), or *(c)* Request an **Infused Card (`INF_SWIFT`)** in exchange for showing him the Lighthouse beam.
4. **How Players Interact:** Branching narrative card event on `RegionalMap25D` (`antika` Event Pin #1).
5. **Why It Is Interesting:** Directly weaves navigation lore into `Dawn/Throne` resonance and Card Infusions.
6. **Connection to Existing Systems:** `TavernEventModal` -> `run_profile["story_choices"]` + `card_infusions` + `LoreCodexData`.
7. **Technical Requirements:** `campaign_expansion_data.gd` event record + modal handler.

### `EVT-02` — Ptolemos's Missing Spectacles (`antika`)
1. **Name:** Ptolemos's Missing Spectacles
2. **Premise:** You stumble upon Scribe Ptolemos patting a crocodile statue looking for his dropped rock-crystal lenses.
3. **Gameplay Mechanics:** Return the lenses (`+1 Dawn`, `REL_GREED` discount / free draw favor), pocket them cleanly (`+40 Fl`, `+1 Throne`), or try reading his smudged papyrus (`+2 Lore Fragments`).
4. **How Players Interact:** Pre-boss side encounter in `antika` Event Pin #2.
5. **Why It Is Interesting:** Fills Karnak with character comedy and ties into `CHR-03`.
6. **Connection to Existing Systems:** `TavernEventModal` + unlocks Ptolemos combat flavor bark.
7. **Technical Requirements:** Story choice persistence key.

### `EVT-03` — Auditor Vaelen's Desert Tollbooth (`antika`/`rim`/`prohibicia` multi-era thread)
1. **Name:** Auditor Vaelen's Uninvited Audit
2. **Premise:** The same bone-dry clerk steps behind an anachronistic brass adding-machine in Egypt, Rome, Bohemia, Port Royal, or Chicago!
3. **Gameplay Mechanics:** Reads `run_profile["gold"]`: pays small percentage for clean Audit Stamp (`+1 Dawn`, future protection) vs forging tax exempt ledger (`+1 Throne`, triggers harder Vaelen encounter later!).
4. **How Players Interact:** Multi-era memory check responding to your real wallet and prior answers!
5. **Why It Is Interesting:** Makes the NPC genuinely remember you across centuries!
6. **Connection to Existing Systems:** Reads/writes `story_choices["vaelen_audits"]` + `run_profile["gold"]`.
7. **Technical Requirements:** Multi-state callback in `TavernEventModal`.

### `EVT-04` — Praetorian Quintus Mistakes You for an Inspector (`rim`)
1. **Name:** The Confused Night-Watch Bribe
2. **Premise:** Sweating Guard Quintus mistakes your Deck Forge seal for a Senate Inspection Badge and begs you not to report his card-playing shift.
3. **Gameplay Mechanics:** *(a)* Accept hush-money (`+50 Fl`, `+1 Throne`), *(b)* Spare the trembling guard (`+1 Dawn`, `+1 Retry Blessing` safety cushion), or *(c)* Demand a confiscated Roman Card (`INF_WARD` Iron Ward infusion).
4. **How Players Interact:** Hilarious role-reversal bluffing event on Rome's map (`rim` Event Pin #1).
5. **Why It Is Interesting:** Unexpected humor breaking up Rome's stern imperial bosses.
6. **Connection to Existing Systems:** `TavernEventModal` -> rewards `card_infusions` / `retry_blessing` / `gold`.
7. **Technical Requirements:** Standard event data entry.

### `EVT-05` — Lord Barnabáš's Golden Goose Auction (`stredovek`)
1. **Name:** Lord Barnabáš's Golden Goose Auction
2. **Premise:** The Kutná Hora magnate interrupts the road with seven baggage mules and insists on auctioning an "extraordinarily rare brass doorknob" alongside legitimate tavern relics.
3. **Gameplay Mechanics:** Gamble `30 Fl` for random Mystery Crate (chance at `INF_GILDED` + Lore Fragment `#12`, OR literally receiving a comedic *"Velvet Receipt"* Worth `+55 Fl` refund when Baron realizes he sold the wrong crate!), OR sell him a dull trinket (`+40 Fl`).
4. **How Players Interact:** Risk-reward auction event on `stredovek` Event Pin #1.
5. **Why It Is Interesting:** Combines slapstick merchant vanity with real economic upside.
6. **Connection to Existing Systems:** `TavernEventModal` + `LialoCatalog` infusion/gold hooks.
7. **Technical Requirements:** Randomized outcome helper in `TavernEventModal`.

### `EVT-06` — Master Ondřej's Overheated Forge (`stredovek`)
1. **Name:** Master Ondřej's Overheated Forge
2. **Premise:** Theodoric's old Kutná Hora friend offers to hammer a glowing rune directly into one of your Court cards after three mugs of mead.
3. **Gameplay Mechanics:** Free choice between `INF_EMBER` (+10 base pts), `INF_ECHO` (+0.35× mult), or restoring broken relics for free (`+1 Dawn`).
4. **How Players Interact:** Tactile deck-sculpting narrative stop (`stredovek` Event Pin #2).
5. **Why It Is Interesting:** Gives meaningful customization without extra Peddler RNG.
6. **Connection to Existing Systems:** Modifies `run_profile["card_infusions"]` & `broken_relics`.
7. **Technical Requirements:** Infusion target selector in `TavernEventModal`.

### `EVT-07` — Bottle from the Edge of the Map (`objavy`)
1. **Name:** Message in the Storm Bottle
2. **Premise:** A barnacle-crusted rum bottle floats ashore on `PirateOceanMap3D` stuffed with an inked page torn out of Theodoric's Ledger.
3. **Gameplay Mechanics:** Open carefully for Lore Fragment `#17` + `+1 Dawn`, sell the intact sealed bottle to Corsairs (`+45 Fl`, `+1 Throne`), or shatter it for a **Wind Compass Buff** next battle (`+20` starting score in `objavy`).
4. **How Players Interact:** Maritime bottle discovery (`objavy` Event Buoy #1).
5. **Why It Is Interesting:** Fits Era 4's nautical exploration feel seamlessly.
6. **Connection to Existing Systems:** `PirateOceanMap3D` event buoy + `run_profile["next_duel_buff"]`.
7. **Technical Requirements:** Next-duel buff key checked by `DownpourRoot._build_roguelite_loadout_for_era`.

### `EVT-08` — Grosz the Spectacled Mule (`stredovek`/`objavy`)
1. **Name:** Grosz the Pack-Mule's Lost Satchel
2. **Premise:** While the Peddler naps behind his wagon, his spectacled mule quietly nudges an uncatalogued antique pouch toward your boots.
3. **Gameplay Mechanics:** Spend `5 Fl` for a dried apple (`+Secret Lore Fragment`, `+15 Fl` gratitude coin from the Peddler later, Achievement unlock) vs snatching the pouch (`+35 Fl`, `+1 Throne`).
4. **How Players Interact:** Rewarding micro-interaction inside `objavy` Event Pin #2.
5. **Why It Is Interesting:** Players adore secret friendly animal rewards!
6. **Connection to Existing Systems:** `LoreCodexData` + `AchievementManager` ("Apple for Grosz").
7. **Technical Requirements:** Achievement trigger + lore unlock.

### `EVT-09` — Inspector Finch's Flying Paperwork (`prohibicia`)
1. **Name:** Inspector Finch's Tipped Filing Cabinet
2. **Premise:** Panicking Treasury clerk drops twelve wet tax folders inside a Chicago alley ahead of Capone's enforcers.
3. **Gameplay Mechanics:** Help sort his ledgers (`+1 Dawn`, lowers `DON_RACKETEER` heat -> `-1` enemy threat next duel), bribe him quietly (`+40 Fl`, `+1 Throne`), or read the Syndicate cipher (`+2 Lore Fragments`).
4. **How Players Interact:** `prohibicia` Event Pin #1.
5. **Why It Is Interesting:** Directly weakens or prepares you for Capone's Act V climax.
6. **Connection to Existing Systems:** Modifies next boss state + Lore Codex.
7. **Technical Requirements:** Event choice buff key.

### `EVT-10` — Backstage at the Crimson Velvet Speakeasy (`prohibicia`)
1. **Name:** The Smudged Signature on Page Zero
2. **Premise:** Behind a velvet curtain sits an unattended Peddler invoice ledger open to **Page Zero** — half-charred by beeswax.
3. **Gameplay Mechanics:** Examine the smudged ink (`+Lore Fragment #20`, unlocks Act VI hint + `+1 Dawn`), tear out the IOU (`+60 Fl`, `+1 Throne`), or toast Magister Theodoric's lantern (`INF_ECHO` card blessing).
4. **How Players Interact:** Dramatic narrative revelation (`prohibicia` Event Pin #2).
5. **Why It Is Interesting:** Sets up the Sixth Door climax cleanly right before Palm Island!
6. **Connection to Existing Systems:** Feeds directly into Act VI unlock condition (`15+` lore or `5` eras).
7. **Technical Requirements:** Unlocks Lore #20 & Act VI beacon clue.

### `EVT-11` — The Ghost Card Buyer (`stredovek`)
1. **Name:** The Apparition Offering Silver
2. **Premise:** A translucent patron offers `60 Fl` to permanently remove one 7 from your mind.
3. **Gameplay Mechanics:**Deck-thinning narrative deal.
4. **How Players Interact:** Sacrifice rank utility for Florins.
5. **Why It Is Interesting:** True roguelike deck compression choice.
6. **Connection to Existing Systems:** `run_profile["removed_cards"]`.
7. **Technical Requirements:** Deferred future event expansion.

### `EVT-12` — Two Pirates Arguing Over Suit Order (`objavy`)
1. **Name:** Suit Hierarchy Dispute
2. **Premise:** Deckhands wager whether Leaves outrank Bells during squalls.
3. **Gameplay Mechanics:** Temporary buff favoring the suit you endorse.
4. **How Players Interact:** Bet on your archetype suit!
5. **Why It Is Interesting:** Reinforces faction/suit worldbuilding.
6. **Connection to Existing Systems:** Next-duel suit chip bonus.
7. **Technical Requirements:** Buff flag.

### `EVT-13` — Theodoric's Cracked Sketchbook (`rim`)
1. **Name:** Sketch of Karlštejn Before Fire
2. **Premise:** A half-burned charcoal sketch falls out of Theodoric's coat cuff.
3. **Gameplay Mechanics:** Restores memory + unlocks flashback lore dialogue.
4. **How Players Interact:** Optional empathetic dialogue.
5. **Why It Is Interesting:** Quiet emotional beat balancing humor.
6. **Connection to Existing Systems:** Lore Codex + Dawn resonance.
7. **Technical Requirements:** Integrated cleanly inside Lore Fragments.

### `EVT-14` — Double-Stamped Roman Permit (`rim`)
1. **Name:** Form XIV-B Card Stamp
2. **Premise:** Bureaucrats offer an exemption certificate from Senate Filibusters.
3. **Gameplay Mechanics:** Cancels `SENATE_FILIBUSTER` fee for one round.
4. **How Players Interact:** Strategic prep before `LOC-05`.
5. **Why It Is Interesting:** Links event directly to adjacent side mission!
6. **Connection to Existing Systems:** Cross-event token.
7. **Technical Requirements:** Profile flag.

### `EVT-15` — The Chipped Teacup of the Unnamed Scribe (`act_vi`)
1. **Name:** The Chipped Teacup
2. **Premise:** Before opening the Sixth Door, a porcelain cup steams softly on an empty stool with your name etched beside Theodoric's.
3. **Gameplay Mechanics:** Choice to drink for `ACT_VI` courage (`+25` starting score) or pour it into the floorboards (`+Lore #24`).
4. **How Players Interact:** Quiet threshold ritual before Final Climax.
5. **Why It Is Interesting:** Unforgettable atmospheric pacing beat.
6. **Connection to Existing Systems:** Triggered automatically on Act VI entry or World 3D.
7. **Technical Requirements:** Act VI prelude event hook.

---

## E. 10 Funny or Absurd Scenarios (`FUN-01` – `FUN-10`)

### `FUN-01` — Lord Barnabáš Buying His Own Card Back With Interest (`stredovek`)
1. **Name:** The Overdressed Silver-Baron Bribefest
2. **Premise:** Barnabáš brags that his velvet cloaks cost more than Kutná Hora's treasury, then frantically offers players score points if they pay him "inspection tolls".
3. **Gameplay Mechanics:** Live Bribe button (`25 Fl → +40 Score & -1 Rival Shield`) paired with escalatingly flustered rich-baron barks (*"Wait—did I just accept MY OWN mint's coin?! Guards! Frame that Seven!"*).
4. **How Players Interact:** Out-bribe the richest patron in Bohemia until he runs out of excuses.
5. **Why It Is Interesting:** Turns boss economics into pure situational slapstick.
6. **Connection to Existing Systems:** `LOC-09` & `CHR-01`.
7. **Technical Requirements:** Reactive bark pool on Bribe action.

### `FUN-02` — Ptolemos Reading the Discard Pile Upside Down (`antika`)
1. **Name:** Squinting Without Rock-Crystals
2. **Premise:** Scribe Ptolemos insists he sees a King when a Seven sits on the felt, squinting violently across the oak mat.
3. **Gameplay Mechanics:** Custom `NEARSIGHTED_SCRIBE` barks + comic AI suit slip-ups when `GULA` glare hits!
4. **How Players Interact:** Notice his comically inaccurate boast barks and capitalize on the opening.
5. **Why It Is Interesting:** Gameplay quirk + laugh-out-loud personality.
6. **Connection to Existing Systems:** `CHR-03` AI behavior + `LOC-01`.
7. **Technical Requirements:** `npc_personality == "NEARSIGHTED_SCRIBE"`.

### `FUN-03` — Tommy's Second Emergency Fedora (`prohibicia`)
1. **Name:** Backup Tax-Exempt Hat Protocol
2. **Premise:** When Ace damage blows off Tommy McGinty's hat, he casually reveals an identical second fedora underneath while dropping coins onto the table.
3. **Gameplay Mechanics:** Ace / 3+ Combo hits trigger `+8 Fl` drop + *"Good thing I brought my backup hat!"* bark.
4. **How Players Interact:** Farm hits specifically to see Tommy panic over hat #2.
5. **Why It Is Interesting:** Memorable Prohibition-era vaudeville gag tied to real Florin loot.
6. **Connection to Existing Systems:** `CHR-06` + `LOC-15`.
7. **Technical Requirements:** Stun/Combo reaction trigger + Secret Achievement *"Both Fedoras Confiscated"*.

### `FUN-04` — Quintus the Terrified Card-Inspector Bluff (`rim`)
1. **Name:** Imperial Zoning Violation #404
2. **Premise:** Guard Quintus catches you sneaking behind the Colosseum—only to salute violently because he thinks you're auditing his break-time Prší table!
3. **Gameplay Mechanics:** `EVT-04` dialogue tree letting you confiscate his best infused card or accept panic Florins.
4. **How Players Interact:** Play along with fake bureaucratic authority.
5. **Why It Is Interesting:** Subverts typical "ambush" tropes cleanly.
6. **Connection to Existing Systems:** `EVT-04`.
7. **Technical Requirements:** `TavernEventModal` script.

### `FUN-05` — Auditor Vaelen's Unreasonably Polite Receipts (`All Eras`)
1. **Name:** Itemized Ledger Receipt For Getting Robbed
2. **Premise:** Even while draining `5%` tax from your wallet, Vaelen hands out meticulously polite carbon-copy receipts praising your *"punctual insolvency"*.
3. **Gameplay Mechanics:** Tax triggers comedic ledger toast notifications + tracks cumulative taxes across eras toward a secret Achievement (*"Valued Taxpayer"*).
4. **How Players Interact:** Laugh while plotting revenge before Chicago.
5. **Why It Is Interesting:** Running comedic motif across the entire campaign.
6. **Connection to Existing Systems:** `CHR-02` + `AchievementManager`.
7. **Technical Requirements:** Counter in `run_profile["stats"]`.

### `FUN-06` — Secret Achievement: Folding With 4 Queens vs. The Chaos Jester (`Secret`)
1. **Name:** Royal Indecision
2. **Premise:** Choosing `Veto` on turn 1 when holding multiple Queens or winning strictly without ever changing suit earns a sarcastic plaque from Spirko.
3. **Gameplay Mechanics:** Automatic detection on match/veto events inside `AchievementManager`.
4. **How Players Interact:** Accidentally discovered through playful experimentation!
5. **Why It Is Interesting:** Rewards unexpected player habits.
6. **Connection to Existing Systems:** `AchievementManager` + `ChronicleCodexPanel`.
7. **Technical Requirements:** Stat checks on veto / Queen suit choices.

### `FUN-07` — Barnacle Bob Blaming The Seagulls (`objavy`)
1. **Name:** Avian Espionage Conspiracy
2. **Premise:** Barnacle Bob firmly believes Tortuga's gulls relay hand secrets to the Roman Iron Curia in morse code.
3. **Gameplay Mechanics:** Reacts wildly whenever you draw a Queen or play `THIEF` reveal cards (*"THE BIRD TOLD HIM! I KNEW THAT GULL HAD A SENATOR'S PIN!"*).
4. **How Players Interact:** Bait his paranoia in dialogue and Purist Prší sprints.
5. **Why It Is Interesting:** Infectious nautical eccentricity.
6. **Connection to Existing Systems:** `CHR-05` custom bark table.
7. **Technical Requirements:** `CHARACTER_VOICE_PROFILES` + barks.

### `FUN-08` — Paying Zero Gold Veto Humor (`Options / Tutorial`)
1. **Name:** Window Shopping at the Peddler With 0 Fl
2. **Premise:** Inspecting the Peddler stall or clicking Bribe with insufficient Florins prompts a dry remark from the Peddler / Barnabáš.
3. **Gameplay Mechanics:** Non-blocking witty callout + secret achievement (*"Hollow Pockets"*).
4. **How Players Interact:** Naturally discovered when broke!
5. **Why It Is Interesting:** World feels alive even on failed/broke clicks.
6. **Connection to Existing Systems:** `BattleTable3D` bribe insufficient check + `AchievementManager`.
7. **Technical Requirements:** Broke check callout.

### `FUN-09` — MP Emote Taunt Exchanges With Bots (`Multiplayer`)
1. **Name:** Trash-Talking AI Tavern Bots
2. **Premise:** Firing real MP tactical emotes (*"Watch the Aces!"*, *"Suspiciously Lucky!"*, *"To the Ledger!"*) causes bots and human friends to fire witty timed speech-bubble replies back!
3. **Gameplay Mechanics:** Authoritative MP emote RPC triggers short bot/peer reply speech bubbles over 3D seats.
4. **How Players Interact:** Press HUD emote wheel buttons in live MP / Bot rooms.
5. **Why It Is Interesting:** Makes even offline 4-player bot practice feel like a lively tavern table!
6. **Connection to Existing Systems:** `MpNetwork` emote RPC + `MpBattleTable3D` bubbles.
7. **Technical Requirements:** Rate-limited `@rpc` emote delivery + bot response hook.

### `FUN-10` — Spirko Judging Your `0s No-Limit` Pace (`HUD QOL`)
1. **Name:** "Still Thinking, Mortal?"
2. **Premise:** Setting `turn_timer_sec == 0` displays an affectionate *"Eternal Patience"* note from Theodoric instead of a cold missing widget.
3. **Gameplay Mechanics:** Subtle flavor subtitle in Combat Log or Guide.
4. **How Players Interact:** Passive discovery for cozy strategists.
5. **Why It Is Interesting:** Turns a QOL option into world-consistent charm.
6. **Connection to Existing Systems:** `BattleTable3D` turn timer `0s` banner check.
7. **Technical Requirements:** Localized string tweak.

---

## F. 10 Multiplayer Scenario Concepts (`MP-01` – `MP-10`)

### `MP-01` — 2v2 Tavern Pact (`MP_MODE_2V2`)
1. **Name:** 2v2 Tavern Pact (Team Brawl)
2. **Premise:** 4 seats form opposing pacts: **Crimson Pact (Seats 0 & 2)** vs. **Golden Pact (Seats 1 & 3)**.
3. **Gameplay Mechanics:** Authoritative server blocks friendly-fire damage, converts teammate targeting into defensive transfers/assists, displays team ring colors on the 3D table, and declares victory when an entire opposing Pact falls!
4. **How Players Interact:** Coordinate Aces and Parry shields across seats via Emotes & Strategy.
5. **Why It Is Interesting:** Transforms cutthroat FFA into true cooperative-vs-team tactics!
6. **Connection to Existing Systems:** `MpConfig.MP_MODE_2V2`, `MpAuthority` target validation & win check, `MpBattleTable3D` team badges.
7. **Technical Requirements:** Full authoritative mode enum & lobby selector.

### `MP-02` — King of the Table (`MP_MODE_KING`)
1. **Name:** King of the Table (Bounty Crown)
2. **Premise:** Seat 0 opens as the **Crowned King** (`+30 HP`, `+5g/turn`, glowing Crown indicator) hunted by the rest of the tavern.
3. **Gameplay Mechanics:** Dealing the lethal blow or heavy Ace barrage transfers the Crown dynamically + grants Bounty points & Florins! Eliminating rivals awards King points; highest score/survivor wins.
4. **How Players Interact:** Focus-fire the Crowned player while watching who steps into line next!
5. **Why It Is Interesting:** Organic comeback politics where weak players band against the leader.
6. **Connection to Existing Systems:** `MpConfig.MP_MODE_KING` + `MpAuthority` `crown_seat` field.
7. **Technical Requirements:** Overhead Crown icon/callout in `MpBattleTable3D`.

### `MP-03` — Co-op Seal Raid (`MP_MODE_RAID`)
1. **Name:** Co-op Seal Raid vs. Era Keeper Boss
2. **Premise:** 2–4 players (humans + optional bots) sit **on the same side** against a scaled **Era Keeper Boss** (Ramesses, Caesar, Charles IV, Anne Bonny, or Capone, `240–360 HP`, Boss Phase-2 Enrage & Era Law!).
3. **Gameplay Mechanics:** Authoritative Raid Boss AI plays real turns against all living players; human/bot allies pool Combo damage & cover shields until either the Boss falls (all survive = Co-op Raid Victory!) or all Raiders wipe!
4. **How Players Interact:** Shared Raid Boss HP bar at top center, revive/ghost assists, cooperative callouts!
5. **Why It Is Interesting:** Unites Campaign's iconic villains directly with social Multiplayer!
6. **Connection to Existing Systems:** `MpConfig.MP_MODE_RAID` + `MpAuthority` Boss Raid turn & win handler.
7. **Technical Requirements:** Raid Boss seat state (`"is_boss": true`) + HUD boss bar in `MpBattleTable3D`.

### `MP-04` — Tavern Chaos Roulette (`chaos_events` Mutator)
1. **Name:** Tavern Chaos Roulette (Rotating Match Events)
2. **Premise:** Optional Lobby Mutator triggering an unpredictable synchronized Tavern Twist every 3 rounds across FFA, 2v2, or King!
3. **Gameplay Mechanics:** Rotates synced authoritative events: *(1) Jester Hand Swap* (half-hands swap clockwise), *(2) Barnabáš's Coin Shower* (`+15g & +4 Shields` to lowest HP seat!), *(3) Seven Frenzy* (next Seven stacks double!), *(4) Suit Eclipse* (active suit forces Hearts/Leaves).
4. **How Players Interact:** Dramatic banner announces upcoming round event so everyone scrambles to adapt!
5. **Why It Is Interesting:** Generates unforgettable "remember when Jester stole my three Aces?!" stories!
6. **Connection to Existing Systems:** Room setting toggle `"chaos_events"` in `MpLobbyOverlay` & `MpAuthority`.
7. **Technical Requirements:** Round-modulo event dispatcher inside `MpAuthority`.

### `MP-05` — Secret Tavern Contracts (`secret_objectives`)
1. **Name:** Secret Tavern Contracts (Hidden Personal Objectives)
2. **Premise:** Each player privately receives 1 hidden contract via `send_private_hand` (e.g., *Land 2 Combos*, *Parry 1 Attack*, *Deal 30 Total Damage*, *Finish with a Queen*).
3. **Gameplay Mechanics:** Completing your secret contract mid-match awards a visible Shield/Gold surge & post-match Bonus Medal!
4. **How Players Interact:** Deduce rivals' weird plays while hiding your own goal!
5. **Why It Is Interesting:** Adds hidden-role intrigue cleanly atop existing private packet RPCs.
6. **Connection to Existing Systems:** Private metadata in `MpAuthority._send_private_only()` -> shown cleanly in local HUD pill.
7. **Technical Requirements:** Private mission dict + completion checks.

### `MP-06` — Live Emote & Tactical Callout Wheel (`ENet RPC`)
1. **Name:** Tavern Callout & Emote Wheel
2. **Premise:** Instant non-toxic tavern banter and tactical signals across real ENet peers and bots!
3. **Gameplay Mechanics:** 8 localized presets sent over `@rpc` (`_rpc_send_emote` -> `_rpc_deliver_emote`) displaying floating woodcut speech bubbles over sender's 3D seat.
4. **How Players Interact:** Click Emote bar `[1-4]` or HUD Emote button during match!
5. **Why It Is Interesting:** Solves silent multiplayer tables cleanly in 10 languages.
6. **Connection to Existing Systems:** `MpNetwork` + `MpBattleTable3D`.
7. **Technical Requirements:** Rate-limited reliable RPC + floating bubble UI.

### `MP-07` — Persistent UID Seat Reclaim & Live Ping Heartbeat
1. **Name:** Drop-In Seat Reclaim & RTT Monitor
2. **Premise:** Real-world LAN/VPN hiccups shouldn't kill 4-player matches.
3. **Gameplay Mechanics:** Assigns persistent `player_uid` stored in `MpHistory`; if a client disconnects mid-match, Bot temporarily covers their turn, and when the client reconnects to the host's IP:Port, `MpNetwork` matches `player_uid` and calls `authority.reclaim_seat()`, restoring their live hand/seat! Live RTT ping (`ms`) badge updates periodically.
4. **How Players Interact:** Automatic reconnection on rejoin + live network health badge.
5. **Why It Is Interesting:** Genuine networking resilience rather than brittle toy multiplayer.
6. **Connection to Existing Systems:** Uses existing `MpAuthority.reclaim_seat()` hook + new UID handshake in `MpNetwork`.
7. **Technical Requirements:** Peer metadata in `join_room` / `_rpc_register_player` + ping RPC.

### `MP-08` — Non-P2W Rotating MP Bounties & Cosmetics
1. **Name:** Rotating Tavern Bounties (Titles & Banner Crests)
2. **Premise:** 3 active multiplayer challenges tracking Wins, Parries, and Co-op Raid Clears — awarding strictly **cosmetic Tavern Titles and Crests**, zero stat power!
3. **Gameplay Mechanics:** Evaluated after match end inside `MpHistory`; unlocked Titles/Emblems display cleanly beside your seat name in Lobby & 3D Arena!
4. **How Players Interact:** Equip unlocked Titles in MP Profile Card inside `MpLobbyOverlay`.
5. **Why It Is Interesting:** Gives meaningful long-term MP progression without ever polluting competitive balance.
6. **Connection to Existing Systems:** `MpHistory` persistent stats + `MpLobbyOverlay` profile bar.
7. **Technical Requirements:** Challenge progress tracker + cosmetic title registry.

### `MP-09` — Friends & Favorites Ledger Book
1. **Name:** Friends & Rivals Book
2. **Premise:** Save trusted LAN/ZeroTier/Radmin friends with custom notes and 1-click IP Join / Invite copy!
3. **Gameplay Mechanics:** Pin/unpin recent players into `friends` list inside `lialo_mp_history.json`, edit aliases, and connect in 1 click.
4. **How Players Interact:** Friends button/tab in `MpLobbyOverlay` Advanced/Entry bar.
5. **Why It Is Interesting:** Eliminates repeatedly retyping ZeroTier IPs every session.
6. **Connection to Existing Systems:** Extends `MpHistory` cleanly.
7. **Technical Requirements:** `add_friend()`, `remove_friend()`, `get_friends()` in `MpHistory`.

### `MP-10` — Sudden Death Rising Tide (Tiebreaker Escalation)
1. **Name:** Midnight Rain Sudden Death
2. **Premise:** After round 12 in MP Brawl, Tavern rain seeps inside, dealing +1 piercing damage every turn so stalemates never drag infinitely.
3. **Gameplay Mechanics:** Future passive stalemate-breaker after round 12.
4. **How Players Interact:** Forces aggressive endgame closure.
5. **Why It Is Interesting:** Prevents turtle-shield infinite stalls.
6. **Connection to Existing Systems:** `MpAuthority` round trigger.
7. **Technical Requirements:** Future optional pacing toggle.

---

## G. 10 Narrative Twists & Mysteries (`TW-01` – `TW-10`)

### `TW-01` — Page Zero Belongs to the Peddler
1. **Name:** The True Author of Page Zero
2. **Premise:** The smudged-out signature before Ramesses II wasn't a forgotten Pharaoh — it was **The Wandering Peddler** trading mortality for an infinite wagon route to hunt for a successor brave enough to tear out his page.
3. **Gameplay Mechanics:** Unlocks across Lore Fragments `#05, #10, #15, #20, #25` & Act VI climax confrontation.
4. **How Players Interact:** Pieced together from Cartographer notes, Bottle fragments, and Speakeasy Page Zero clues.
5. **Why It Is Interesting:** Reframes the friendly shopkeeper as the oldest debtor in history!
6. **Connection to Existing Systems:** `LoreCodexData` + `ChronicleCodexPanel` + Act VI dialogue.
7. **Technical Requirements:** Connected lore fragment progression.

### `TW-02` — The Ouroboros Tavern Is a Shelter, Not Just a Prison
1. **Name:** Theodoric's Inverted Ward
2. **Premise:** Charles IV didn't lock Theodoric in alone — Theodoric locked the Tavern *around* Page Zero so none of the five tyrannical Seal Keepers could combine all Five Seals back into absolute authority.
3. **Gameplay Mechanics:** Revealed cleanly during Act III (`KARLŠTEJN CONFESSION`) & reinforced in Act VI!
4. **How Players Interact:** Shapes the moral weight of choosing `Dawn` vs. `Throne`.
5. **Why It Is Interesting:** Gives Theodoric agency and noble tragedy instead of passive victimhood.
6. **Connection to Existing Systems:** Lore Codex + Interlude commentary.
7. **Technical Requirements:** Lore entries + Act VI barks.

### `TW-03` — Auditor Vaelen Is the Ledger's Compound Interest Made Flesh
1. **Name:** The Living Balance Sheet
2. **Premise:** Vaelen isn't an immortal human wizard — he is the physical projection of unpaid tavern interest spawning wherever debts gather across centuries.
3. **Gameplay Mechanics:** Explains why he appears identically in Karnak, Rome, Kutná Hora, Tortuga, and Chicago — and why bankrupting him in Act V shakes the Sixth Door open!
4. **How Players Interact:** Multi-era recurring events + Chicago Audit Boss.
5. **Why It Is Interesting:** Turns bureaucratic fantasy comedy into eerie cosmic coherence.
6. **Connection to Existing Systems:** `EVT-03` + `LOC-16` + Lore Codex.
7. **Technical Requirements:** Cross-era memory flag.

### `TW-04` — The Sixth Door Hides the Unburned Quill of 1357
1. **Name:** Act VI: The Unwritten Blank Page
2. **Premise:** Behind the five Seals lies not treasure, but the clean brass desk where **The Unnamed Scribe** preserves every patron's unsigned fate — challenging you directly to prove whether the player plays for freedom or dominion.
3. **Gameplay Mechanics:** Playable **Act VI Climax Boss (`LOC-18`)**!
4. **How Players Interact:** Unlock via 5 Eras cleared OR 15+ Lore Fragments!
5. **Why It Is Interesting:** Delivers a true endgame narrative payoff for lore hunters!
6. **Connection to Existing Systems:** `Worlds 3D` Act VI node + Boss fight + Secret Ending plaque.
7. **Technical Requirements:** Act VI stage & reward integration.

### `TW-05` — The Four Multiplayer Champions Are Past Tavern Regulars
1. **Name:** Lineage of the Eternal Champions
2. **Premise:** Guillotine Executioner, Parry Monarch, Chaos Jester, and Mistblade Shadow aren't anonymous MP skins — each belongs to one historical guild faction (`Bohemian`, `Curia`, `Tempest`, `Syndicate`) competing for tavern supremacy!
3. **Gameplay Mechanics:** Woven cleanly into **Lore Dossiers (Factions & Characters Tab)** + unlocking unique MP Champion quotes!
4. **How Players Interact:** Read full backstories inside Codex Tab 3 while maining your favorite MP champion.
5. **Why It Is Interesting:** Eliminates the gap between Singleplayer Story and Multiplayer Arena!
6. **Connection to Existing Systems:** `LoreCodexData` character dossiers + `MpConfig.CHARACTERS`.
7. **Technical Requirements:** Dossier metadata entries.

### `TW-06` — Grosz the Mule Carries the Missing Lenses & Broken Seals
1. **Name:** Keeper of Lost Odds & Ends
2. **Premise:** The Peddler's spectacled pack-mule silently collects misplaced artifacts across centuries — including Ptolemos's spectacles!
3. **Gameplay Mechanics:** Connecting `EVT-02` and `EVT-08` via shared humorous lore notes.
4. **How Players Interact:** Spot the tiny glasses clue in Codex Lore!
5. **Why It Is Interesting:** Delightful cross-era environmental Easter egg.
6. **Connection to Existing Systems:** `LoreCodexData` text cross-references.
7. **Technical Requirements:** Narrative continuity writing.

### `TW-07` — Barnabáš Accidentally Funded Half the Karlštejn Scaffolding
1. **Name:** The Silver Loan of 1357
2. **Premise:** Lord Barnabáš's obsession with buying noble contracts unwittingly bankrolled the very chapel roof where Theodoric first painted the Seals.
3. **Gameplay Mechanics:** Revealed in Lore Fragment `#12` after defeating Barnabáš (`LOC-09`) or surviving his Auction!
4. **How Players Interact:** Comedic bridge between Bohemians' greed and the tragic central plot.
5. **Why It Is Interesting:** Shows humor and tragedy sharing the exact same historical thread.
6. **Connection to Existing Systems:** `LoreCodexData` fragment `#12`.
7. **Technical Requirements:** Fragment unlock trigger.

### `TW-08` — The Three-Ace Law Was Signed to Stop the Executioner
1. **Name:** Origin of the 3-Ace Limit
2. **Premise:** Why are 4 Aces forbidden on the Eternal Table? Because the `CHAR_GUILLOTINE` Executioner once played four Aces in Prague 1359 and cracked the oak floorboards clean into the Sixth Cellar.
3. **Gameplay Mechanics:** Explained inside **Law of Matching Marks** (Codex Lore Fragment `#14`) + Special Achievement if playing 3 Aces!
4. **How Players Interact:** Makes a mechanical rule limitation feel deeply storied!
5. **Why It Is Interesting:** Classic *explanation-of-game-rules-as-lore* craft.
6. **Connection to Existing Systems:** `LoreCodexData` + `AchievementManager`.
7. **Technical Requirements:** Lore entry + 3-Ace trigger.

### `TW-09` — Capone Never Knew His Speakeasy Key Opened Five Centuries
1. **Name:** Brass Key #1929
2. **Premise:** Capone thought the Fifth Seal simply protected his Palm Island safe — unaware he guarded the lock back to 1279 BC Karnak.
3. **Gameplay Mechanics:** Reflected in Act V Interlude & Lore Fragment `#21`.
4. **How Players Interact:** Narrative irony deepened across Act IV–V transitions.
5. **Why It Is Interesting:** Connects gangster pragmatism cleanly to ancient myth.
6. **Connection to Existing Systems:** `LoreCodexData`.
7. **Technical Requirements:** Lore data entry.

### `TW-10` — What Happens If You Burn Zero Seals and Just Bribe Everyone?
1. **Name:** The Ledger Accountant Ending Whisper
2. **Premise:** Completing Campaign with heavy Throne choices AND high Bribe count prompts Auditor Vaelen to offer you a desk job in Act VI's post-battle dialogue!
3. **Gameplay Mechanics:** Dynamic ending epilogue callout checking `taxman_memory` + `throne_cnt`.
4. **How Players Interact:** Unexpected emergent ending flavor line!
5. **Why It Is Interesting:** Makes systemic gameplay choices reverberate into dialogue.
6. **Connection to Existing Systems:** Checks `run_profile["stats"]` in Act VI victory!
7. **Technical Requirements:** Conditional Act VI bark.

---

## H. Implementation Selection Matrix (`v0.4.0` vs. Future `v0.5+` Backlog)

To maximize **gameplay variety, narrative depth, systemic reusability, multiplayer excitement, and rock-solid stability**, we select the following high-impact concepts for **full live implementation & automated verification in `v0.4.0`**:

| Category | Selected for Full `v0.4.0` Implementation | Deferred to `v0.5+` Backlog |
| :--- | :--- | :--- |
| **Locations & Campaign Structure (`11` New Curated Playable Stops)** | **`LOC-01`, `LOC-02`, `LOC-05`, `LOC-06`, `LOC-09`, `LOC-10`, `LOC-12`, `LOC-13`, `LOC-15`, `LOC-16`, `LOC-18` (Act VI)** — 2 distinct Side Missions/Contracts per Era + Act VI Sixth Door climax (**31 total encounters**) | `LOC-03, 04, 07, 08, 11, 14, 17, 19, 20` |
| **Characters & Reactive AI Personalities (`8` Implemented Personalities)** | **`CHR-01` (Barnabáš), `CHR-02` (Vaelen), `CHR-03` (Ptolemos), `CHR-04` (Vexillus), `CHR-05` (Barnacle Bob), `CHR-06` (Tommy Two-Hats), `CHR-07` (Zdislava), `CHR-08` (Unnamed Scribe)** + `CHR-14, 16, 19, 20` in Branching Events + full Codex Dossiers | `CHR-09, 10, 11, 12, 13, 15, 17, 18` as standalone duelists |
| **Systemic Modifiers & Objectives (`11` Live Rule Engine Rules)** | **`MOD-01` (Florin Buyout/Bribe), `MOD-02` (Inverted Ranks), `MOD-03` (Senate Filibuster), `MOD-04` (Purist Prší Shed-First), `MOD-05` (Endurance Survival), `MOD-06` (Combo Mastery Contract), `MOD-07` (Alchemist Suit Shift), `MOD-08` (Auditor Wealth Tax), `MOD-09` (Act VI Era Carousel), `MOD-10` (MP Chaos Jester Swap), `MOD-11` (MP King Crown), `MOD-14` (Double Stakes / Hat Pinata)** | `MOD-12, 13, 15` |
| **Interactive Story Events (`10` Live Branching Events — 2 per Era)** | **`EVT-01`..`EVT-10`** via new `TavernEventModal` integrated directly on `RegionalMap25D` & `PirateOceanMap3D` (affecting `Dawn/Throne`, Florins, `card_infusions`, next-duel buffs, Vaelen memory & Lore Fragments) | `EVT-11`..`EVT-15` |
| **Funny / Unexpected Moments & Secret Achievements** | **`FUN-01`..`FUN-10`** wired directly into combat barks, Bribe UI, Peddler/broke humor, MP bot Emote replies, and **`28` Chronicle Achievements** (incl. secret triggers) | — |
| **Multiplayer Expansion (`9` Real ENet Systems)** | **`MP-01` (2v2 Tavern Pact), `MP-02` (King of the Table), `MP-03` (Co-op Seal Raid vs. Scaled Era Keeper), `MP-04` (Chaos Roulette Mutator), `MP-05` (Secret Tavern Contracts), `MP-06` (ENet Emote Wheel), `MP-07` (Persistent UID Reconnect + RTT Ping), `MP-08` (Non-P2W Rotating Bounties + Profile Titles), `MP-09` (Friends Book)** | `MP-10` (Midnight Rain Sudden Death) |
| **Lore, Worldbuilding & QOL Systems** | **`docs/LORE_BIBLE.md`, `25` Collectible Lore Fragments, `5` Factions, `15+` Character Dossiers, `4`-Tab Chronicle Codex, World Map Chapter Navigator & `%` Tracker, Quick Deck Preset Switcher, Detailed Post-Match Telemetry Breakdown, `SAVE_SCHEMA_VERSION = 3` backward-compatible migration, 10-language `LialoI18n` parity** | Future Chapter VII+ |
