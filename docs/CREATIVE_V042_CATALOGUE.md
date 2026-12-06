# LIALO `v0.4.2` — Creative Design Catalogue (70 Evaluated Concepts)

> **Purpose:** Structured pre-implementation concept bank and triage matrix for **LIALO `v0.4.2 — World Identity, Campaign Depth & Player Experience Overhaul`**, complementing [`CREATIVE_IDEA_CATALOGUE.md`](./CREATIVE_IDEA_CATALOGUE.md) without modifying `v0.4.0` or `v0.4.1` records.
> **Canon Alignment:** Every concept strictly respects [`LORE_BIBLE.md`](./LORE_BIBLE.md) (Magister Theodoric, the Five Seals, the Ouroboros Chronicle Ledger, and Page Zero / The Unnamed Scribe).
> **Scoring Rubric (`1–5` scale per criterion, `25` max; Technical Cost `1 = lightest .. 5 = heaviest`):** `Impact = (Orig + Player + Feas + Lore) - Cost`.

---

## A. 20 Campaign Encounter Concepts (`ENC-01` – `ENC-20`)

| ID | Concept Name | Era / Stop | Mechanical Hook & Player Fantasy | Orig | Player | Feas | Lore | Cost | Implementation Status |
|---|---|---|---|---:|---:|---:|---:|---:|---|
| `ENC-01` | **Nile Inundation Rhythm** | `antika` / Stage 0 (Abu Simbel) | Odd rounds nourish Leaves/Hearts (`+14` silt chips); even rounds mint `+5 Fl` per Bells played—teaching suit timing with zero punishing early tax. | 4 | 5 | 5 | 5 | 1 | **Selected (`NILE_FLOOD_CYCLE`)** |
| `ENC-02` | **Pharos Lighthouse Optics** | `antika` / Stage 2 (Alexandria) | Every round illuminates one Court or Number rank (`7/9/10/D/K`) in the margin ledger; striking with that Illuminated Rank deals `×1.35` combo surge. | 5 | 5 | 5 | 5 | 2 | **Selected (`SCRIBES_MARGINALIA`)** |
| `ENC-03` | **Karnak Papyrus Customs** | `antika` / Side Contract | Bells earn Florins & Score while unpenalized draws carry a `4 Fl` scroll fee (`PAPYRUS_AUCTION`). | 4 | 4 | 5 | 5 | 1 | **Already Live (`v0.4.0`)** |
| `ENC-04` | **Golden Horn Strait Toll** | `rim` / Stage 0 (Constantinople) | Rotating active suits pays a `6 Fl` customs rebate + `+18` chips; repeating the same suit 3 turns in a row triggers `-4 Fl` harbor duty. | 5 | 5 | 5 | 5 | 2 | **Selected (`BOSPORUS_TOLL`)** |
| `ENC-05` | **Vesuvian Ash Countdown** | `rim` / Stage 2 (Pompeii) | Hearth ember timer amplifies score each round (`+15%`) until Round 5 scorching the table for `2 HP` (`ASH_COUNTDOWN`). | 5 | 5 | 5 | 5 | 1 | **Active (`Pompeii`)** |
| `ENC-06` | **Jousting Lists of Paris** | `stredovek` / Stage 0 (Paris) | Court cards (`D/H/K/E`) earn `+14` Honor chips and Jacks forge bonus shields; solo unchained `7` attacks forfeit `-12` honor chips. | 5 | 5 | 5 | 5 | 2 | **Selected (`TOURNEY_CHIVALRY`)** |
| `ENC-07` | **Doge's Ledger Tithe** | `stredovek` / Stage 1 (Venice) | Merchant guild tolls pair `DOGE_TITHE` with Barnabáš patronage discounts when Guild rep is positive. | 4 | 4 | 5 | 5 | 1 | **Refined Stop Profile** |
| `ENC-08` | **Prague Alembic Distillation** | `stredovek` / Stage 2 (Prague) | Clockwise suit transmutation (`H -> L -> B -> A`) paired with Lady Zdislava's reagent commentary (`ALCHEMIST_TRANSMUTE`). | 5 | 5 | 5 | 5 | 2 | **Active (`Prague`)** |
| `ENC-09` | **Gunpowder Keg Countdown** | `objavy` / Stage 0 (Queen Anne's Revenge) | A shared black-powder fuse counts every card slammed; every **5th card** detonates for `+28` Score and shatters `1` enemy Shield (or `-1 ♥`). | 5 | 5 | 5 | 5 | 2 | **Selected (`POWDER_KEG_FUSE`)** |
| `ENC-10` | **Port Royal Cyclone Pact** | `objavy` / Stage 2 (Port Royal) | Multi-card combos trigger `×1.35` Tempest volleys under Royal Navy blockade pressure (`TEMPEST_COMBO_CONTRACT`). | 4 | 5 | 5 | 5 | 1 | **Active (`Port Royal`)** |
| `ENC-11` | **Brooklyn Bootleg Ledger** | `prohibicia` / Stage 0 (Brooklyn) | Rank `8` and Thief cards smuggle `+8 Fl` + `+20` chips underground, while hoarding `>120 Fl` alerts T-Men raids (`+1` rival Shield). | 5 | 5 | 5 | 5 | 2 | **Selected (`SPEAKEASY_CONTRABAND`)** |
| `ENC-12` | **Manhattan Felt High-Stakes** | `prohibicia` / Stage 2 (Manhattan) | Aces and Eights cascade Double-Pot Florin windfalls alongside Tommy 'Two-Hats' barks (`DOUBLE_WAGER_STAKES`). | 4 | 4 | 5 | 5 | 1 | **Active (`Manhattan`)** |
| `ENC-13` | **Scribe's Margin Law Wheel** | `act_vi` / Sixth Door | Rotating triad of laws culminating in `ACT_VI_CAROUSEL` against The Unnamed Scribe. | 5 | 5 | 5 | 5 | 1 | **Already Live (`v0.4.1`)** |
| `ENC-14` | **Karlštejn Silver Scaffolding** | `stredovek` / Side Contract | High-altitude honor pact over Theodoric's painted chapel where Court cards shine without Seven chains (`TOURNEY_CHIVALRY` / Honor). | 4 | 4 | 5 | 5 | 2 | **Selected (`SIDE_STREDOVEK_KARLSTEJN_HONOR`)** |
| `ENC-15` | **Tortuga Fuse Wager** | `objavy` / Side Contract | Combines `POWDER_KEG_FUSE` with a `GOLD_WAGER` minimum purse challenge against Barnacle Bob. | 5 | 5 | 5 | 5 | 2 | **Selected (`SIDE_OBJAVY_POWDER_FUSE_WAGER`)** |
| `ENC-16` | **Memphis Obelisk Echo** | `antika` / Future | Duplicates the last Ace played into a ghost echo card once per match. | 4 | 4 | 3 | 4 | 4 | Deferred (`v0.5.0`) |
| `ENC-17` | **Roman Catacomb Whisper** | `rim` / Future | Player may swap one dead card into a hidden grave slot between turns. | 4 | 4 | 3 | 4 | 4 | Deferred (`v0.5.0`) |
| `ENC-18` | **Coptic Bell Exchange** | `antika` / Future | Auctions Power Card cooldown reductions using Florins mid-turn. | 4 | 3 | 3 | 4 | 4 | Deferred |
| `ENC-19` | **Chicago Elevated Train** | `prohibicia` / Future | Camera shakes and top discard shuffles every 4 turns when an L-train passes overhead. | 4 | 4 | 3 | 4 | 4 | Deferred |
| `ENC-20` | **Hall of Mirrors Duel** | `act_vi` / Future | Mirrors player's card class resonance bonuses onto AI after Round 3. | 5 | 4 | 3 | 5 | 4 | Deferred (`v0.5.0`) |

---

## B. 15 Unique NPC Behavioral Concepts (`NPC-01` – `NPC-15`)

| ID | Behavior / Trait Concept | Character(s) | Design & Gameplay Effect | Selected in `v0.4.2`? |
|---|---|---|---|---|
| `NPC-01` | **Ledger Relationship Memory** | All 8 Expansion NPCs | Tracks persistent `affinity (-100..+100)`, duel history, and bribery history in `npc_relations`. | **Yes (`CharacterRelationshipSystem`)** |
| `NPC-02` | **Patron Discount vs Grudge Shield** | All 7 Bribable NPCs | `affinity >= 20` cuts bribe cost by `-25%` + grants opening favor; `<= -20` spawns rival with `+1` Grudge Shield & `+18 Fl` bounty. | **Yes (`v0.4.2`)** |
| `NPC-03` | **Gold-Hoard Audit Ambush** | Auditor Vaelen | Carrying `>= 180 Fl` post-Era 2 automatically queues a contextual tavern audit confrontation (`EVT_VAELEN_MARGIN_CALL`). | **Yes (`CampaignEventDirector`)** |
| `NPC-04` | **Bespoke 4-Layer Silhouettes** | All 8 Expansion NPCs | Distinct silhouette shapes (`exp_barnabas`, `exp_vaelen`, `exp_ptolemos`, `exp_unnamed_scribe`, `exp_vexillus`, `exp_zdislava`, `exp_barnacle_bob`, `exp_tommy_twohats`) instead of color-swapped proxies. | **Yes (M2 Bespoke Art)** |
| `NPC-05` | **Double-Hat Hat-Drop Reaction** | Tommy 'Two-Hats' | Reacts cleanly to Aces (`+20 Fl` spill) and bribe stuns (`jackpot_trigger`), shifting affinity upward when bribed playfully. | **Enhanced (`v0.4.2`)** |
| `NPC-06` | **Filibuster Bureaucratic Grudge** | Senator Vexillus | Gains affinity if you hold positive Curia rep or settle stamps; sharpens defense when your Curia rep falls below `-25`. | **Yes (`v0.4.2`)** |
| `NPC-07` | **Alchemical Reagent Rapport** | Lady Zdislava | Shares experimental alchemy notes after clean Mage/Thief plays (`ALCHEMIST_SAVANT`). | **Yes (`v0.4.2`)** |
| `NPC-08` | **Smuggler Contraband Instinct** | Barnacle Bob | Prioritizes low-point rapid shedding and loves Herring Diversions. | **Active + Bespoke Art** |
| `NPC-09` | **Optical Torch Glare Error** | Scribe Ptolemos | Overvalues mid pips (`7/8/9`) and discounts bribes when you light a torch politely in Tavern events. | **Enhanced (`v0.4.2`)** |
| `NPC-10` | **Cross-Era Auditor Recurring Shadow** | Auditor Vaelen | Appears in Cairo, kutnohorská účtárna, and Brooklyn speakeasy grate referencing earlier audit compliance. | **Yes (`v0.4.2`)** |
| `NPC-11` | **Curia Subpoena Bailiff** | Iron Curia Envoy | Automatically delivers a contextual subpoena encounter when `FAC_IRON_CURIA <= -25`. | **Yes (`EVT_REP_CURIA_SUBPOENA`)** |
| `NPC-12` | **Tempest Shanty Quartermaster** | Brethren Crew | Celebrates friendly Brethren standing (`>= 25`) with sea shanty bluff tips and lore (`EVT_REP_BRETHREN_SHANTY`). | **Yes (`EVT_REP_BRETHREN_SHANTY`)** |
| `NPC-13` | **Whispering Ghost Patron** | Theodoric Echo | Leaves an unfinished sketch behind Prague's chapel wall when Era 3 mid-stages clear. | **Yes (`EVT_STREDOVEK_THEODORIC_SKETCH`)** |
| `NPC-14` | **Card-Swap Cheater Tell** | Future (`v0.5.0`) | Visual sleeve-twitch tell letting observant players challenge an illegal swap. | Deferred |
| `NPC-15` | **Co-op Seal Raid Banter Matrix** | MP Bosses | Mode-specific Seal Keeper taunts synced across 2–4 seats (`Seal Warden` escalation). | Deferred (`v0.5.0`) |

---

## C. 15 Location-Specific Gameplay Modifiers (`MOD-01` – `MOD-15`)

1. `NILE_FLOOD_CYCLE` *(Abu Simbel — Era 1 Stop 0)* — **Implemented in `v0.4.2`**. Alternating odd-round silt bonus (`ZELEN`/`CERVEN` `+14` chips) & even-round `GULA` harvest (`+5 Fl`).
2. `SCRIBES_MARGINALIA` *(Alexandria — Era 1 Stop 2)* — **Implemented in `v0.4.2`**. Highlights a shifting Marginalia Rank per round (`×1.35` + `+12` chips when played).
3. `BOSPORUS_TOLL` *(Constantinople — Era 2 Stop 0)* — **Implemented in `v0.4.2`**. Suit rotation yields `+6 Fl` & `+18` chips; 3rd consecutive repeat suit pays `-4 Fl` harbor duty.
4. `TOURNEY_CHIVALRY` *(Paris & Karlštejn — Era 3 Stop 0 & Side Contract)* — **Implemented in `v0.4.2`**. Court cards `+14` chips, Jacks forge bonus Shield; solo `7` loses `-12` Honor chips.
5. `POWDER_KEG_FUSE` *(Queen Anne's Revenge — Era 4 Stop 0 & Side Contract)* — **Implemented in `v0.4.2`**. Global 5-card fuse counter; card #5 triggers a `+28` Score + `1 Shield Break / 1 ♥ Splash` detonation.
6. `SPEAKEASY_CONTRABAND` *(Brooklyn — Era 5 Stop 0)* — **Implemented in `v0.4.2`**. Rank `8` & Thief class cards mint `+8 Fl` + `+20` chips; starting a round `>120 Fl` spawns `+1` Raid Shield on rival.
7. `PAPYRUS_AUCTION` *(Antika)* — **Active** (`v0.4.0` + `v0.4.1` penalty-draw exemption).
8. `RANK_INVERSION_TIDE` *(Alexandria Sunken Archive)* — **Active** (`7=20` chips .. `E=7` chips).
9. `SENATE_FILIBUSTER` *(Roman Senate)* — **Active** (solo number `-35%`, 2+ combo `+30` & `×1.2`).
10. `ASH_COUNTDOWN` *(Pompeii)* — **Active** (`+15%/round` + Round 5+ hearth burn).
11. `FLORIN_BUYOUT` *(Kutná Hora Barnabáš)* — **Active** (live Florin score buyout + Velvet Shield hiring).
12. `ALCHEMIST_TRANSMUTE` *(Prague Backroom)* — **Active** (even-round clockwise suit rotation).
13. `TEMPEST_COMBO_CONTRACT` *(Port Royal)* — **Active** (`×1.35` combo multiplier).
14. `DOUBLE_WAGER_STAKES` *(Manhattan)* — **Active** (`E/8` Florin windfalls).
15. `AUDITOR_INTEREST_TAX` *(Chicago Vault / Vaelen)* — **Active** (`>5` hand size interest fee, Black Ledger waiver).

---

## D. 10 Unusual Narrative Events (`EVT-01` – `EVT-10`)

| ID | Event Title | Trigger Context (`CampaignEventDirector`) | Player Choices & Consequence | Status |
|---|---|---|---|---|
| `EVT-01` | **Curia Writ of Distraint** (`EVT_REP_CURIA_SUBPOENA`) | Automatic when `FAC_IRON_CURIA <= -25` | Contest with parchment seal (`+12 Guild Rep`, `LORE_09`) or Pay bail (`30 Fl -> +18 Curia Rep`). | **Selected (`v0.4.2`)** |
| `EVT-02` | **Night Watch Rum Shanty** (`EVT_REP_BRETHREN_SHANTY`) | Automatic when `FAC_TEMPEST_BRETHREN >= 25` | Toast with quartermaster (`INF_EMBER` on `ZALUD_K`, `+15 Fl`) or Ask about Davy's Bell (`+12 Brethren Rep`, `LORE_17`). | **Selected (`v0.4.2`)** |
| `EVT-03` | **Charcoal Blueprint Behind the Altar** (`EVT_STREDOVEK_THEODORIC_SKETCH`) | Automatic after clearing Era 3 Stage 2 (`Prague`) | Trace gold leaf lines (`LORE_14`, `+15 Guild Rep`) or Salvage gilded pigment (`+35 Fl`, `-8 Guild Rep`). | **Selected (`v0.4.2`)** |
| `EVT-04` | **Midnight Pocket Audit** (`EVT_VAELEN_MARGIN_CALL`) | Automatic when holding `>= 180 Fl` (Era 2+) | Disclose ledger cleanly (`+15 Black Ledger Rep`, `LORE_22`) or Slip Vaelen forged tare (`+20 Fl`, `-15 Black Ledger Rep`, `-10 Vaelen Affinity`). | **Selected (`v0.4.2`)** |
| `EVT-05` | **Trial of the Toga Seagull** | Stage 1–2 `objavy` contextual / manual | Preserve canonical gull gag (`v0.4.0` + Director queue). | **Active** |
| `EVT-06` | **Barnabáš's Swan Barge** | After Barnabáš side contract / `stredovek` | Infuse `CERVEN_H` or earn guild reputation (`v0.4.0` + Director queue). | **Active** |
| `EVT-07` | **Tommy's Soup Deed** | `prohibicia` contextual / manual | Split jackpot or mentor Tommy (`v0.4.0` + Director queue). | **Active** |
| `EVT-08` | **The Taxman's Brass Abacus** | `antika` wealth check / manual | Compliance vs inkwell deflection (`v0.4.0`). | **Active** |
| `EVT-09` | **Ptolemos's Mistaken Parcel** | `antika` contextual / manual | Honest swap (`-25%` Ptolemos bribe affinity boost) vs opportunistic trade (`v0.4.0`). | **Active** |
| `EVT-10` | **Sixth Door Chorus** | Future (`v0.5.0`) | Choral multi-NPC flashback featuring one delegate per broken Seal. | Deferred |

---

## E. 10 Memorable Side Missions (`MIS-01` – `MIS-10`)

| ID | Mission Title | Location & Personality | Objective & Unique Rule | Status |
|---|---|---|---|---|
| `MIS-01` | **Karlštejn Chapel Honor Pact** (`SIDE_STREDOVEK_KARLSTEJN_HONOR`) | `stredovek` / Karlštejn vs Knight-Custodian / Zdislava Patronage | `COMBO_CONTRACT (2 Combos)` + `TOURNEY_CHIVALRY` rule; rewards Guild Rep & `+115 Fl`. | **Implemented (`v0.4.2`)** |
| `MIS-02` | **Tortuga Fuse & Cutlass Wager** (`SIDE_OBJAVY_POWDER_FUSE_WAGER`) | `objavy` / Tortuga Powder Wharf vs Barnacle Bob | `GOLD_WAGER (95 Fl)` + `POWDER_KEG_FUSE` rule; rewards Brethren Rep & `+125 Fl`. | **Implemented (`v0.4.2`)** |
| `MIS-03` | **The Karnak Papyrus Auction** | `antika` / Ptolemos | `GOLD_WAGER (75 Fl)` + `PAPYRUS_AUCTION`. | **Active (`v0.4.0`)** |
| `MIS-04` | **Alexandria's Sunken Archive** | `antika` / Lady Zdislava Echo | `SCORE_RACE` + `RANK_INVERSION_TIDE`. | **Active (`v0.4.0`)** |
| `MIS-05` | **The Senate Filibuster Floor** | `rim` / Senator Vexillus | `COMBO_CONTRACT` + `SENATE_FILIBUSTER`. | **Active (`v0.4.0`)** |
| `MIS-06` | **Pompeii's Ash Clock** | `rim` / Auditor Vaelen | `SURVIVE_ROUNDS (4)` + `ASH_COUNTDOWN`. | **Active (`v0.4.0`)** |
| `MIS-07` | **Gilded Exchange of Kutná Hora** | `stredovek` / Lord Barnabáš | `GOLD_WAGER (95 Fl)` + `FLORIN_BUYOUT`. | **Active (`v0.4.0`)** |
| `MIS-08` | **Prague Alchemists' Backroom** | `stredovek` / Lady Zdislava | `COMBO_CONTRACT` + `ALCHEMIST_TRANSMUTE`. | **Active (`v0.4.0`)** |
| `MIS-09` | **Tortuga's Liar's Barrel** | `objavy` / Barnacle Bob | `EMPTY_HAND_FIRST` + `SHED_FIRST`. | **Active (`v0.4.0`)** |
| `MIS-10` | **Alcatraz Vault Interest Trial** | `prohibicia` / Auditor Vaelen | `SCORE_RACE` + `AUDITOR_INTEREST_TAX`. | **Active (`v0.4.0`)** |

---

## F. `v0.4.2` Implementation Selection Summary
- **Implemented from Catalogue in `v0.4.2`:**
  - All `6` new `EncounterRulesEngine` mechanics (`NILE_FLOOD_CYCLE`, `BOSPORUS_TOLL`, `TOURNEY_CHIVALRY`, `POWDER_KEG_FUSE`, `SPEAKEASY_CONTRABAND`, `SCRIBES_MARGINALIA`).
  - All `20` main-stop campaign profiles wired via `CampaignStopProfiles` + `2` new extra Side Contracts (`SIDE_STREDOVEK_KARLSTEJN_HONOR`, `SIDE_OBJAVY_POWDER_FUSE_WAGER`).
  - `4` new Contextual Tavern Events (`EVT_REP_CURIA_SUBPOENA`, `EVT_REP_BRETHREN_SHANTY`, `EVT_STREDOVEK_THEODORIC_SKETCH`, `EVT_VAELEN_MARGIN_CALL`) driven automatically by `CampaignEventDirector`.
  - Persistent `CharacterRelationshipSystem` (`npc_relations`) modifying live bribe discounts, rival grudge shields, grudge gold bounties, and barks.
  - `8` Bespoke 4-layer 2.5D character portraits (`exp_*`) + `EraEnvironmentDirector` per-era tabletop storytelling props & ambient lighting.
- **Cleanly Deferred to `v0.5.0`:** High-scope experimental hooks (`ENC-16..20`, `NPC-14..15`) documented in Section 20 of `LIALO_v0.4.2_WORLD_IDENTITY_REPORT.md` to avoid destabilizing core combat and memory budgets.
