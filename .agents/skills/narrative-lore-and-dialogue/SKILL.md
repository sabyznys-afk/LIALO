---
name: narrative-lore-and-dialogue
description: Enforces LIALO canonical worldbuilding from LORE_BIBLE.md across character dialogue, faction conflicts, comic cutscenes, Chronicle Codex dossiers, and Act VI endings.
---

# Narrative, Lore & Dialogue

## When to Use
- Writing or revising dialogue, tavern events, boss barks, lore fragments, character dossiers, comic captions, or epilogues.

## When NOT to Use
- Pure UI label spacing (`localization-and-accessibility`) or gameplay math balancing.

## LIALO Context & Key Files
- Canon source of truth: [`docs/LORE_BIBLE.md`](../../../docs/LORE_BIBLE.md)
- Data & cutscenes: `scripts/campaign/campaign_story_data.gd`, `scripts/campaign/lore_codex_data.gd`, `scripts/campaign/character_relationship_system.gd`
- UI players: `scripts/ui/comic_cutscene_player.gd`, `scripts/ui/chronicle_codex_panel.gd`, `scripts/ui/story_interlude_modal.gd`, `scripts/ui/act_vi_epilogue_modal.gd`

## Workflow
1. **Cross-Check Canon Terminology First:** Always match `docs/LORE_BIBLE.md`: Studio **Fujira Studios**, mentor **Magister Theodoric** (*Mistr Theodorik*), tutorial spirit **Spirko**, currency **Florins** (`Fl`), **Ouroboros Tavern**, Five Seals (`GULA/♦`, `ZALUD/♣`, `CERVEN/♥`, `ZELEN/♠`, `TIME`), and 3 endings (`ending_dawn`, `ending_throne`, `ending_death`).
2. **Express Character Voice Through Quirks, Not Stereotypes:** Ground eccentric expansion NPCs (Ptolemos, Vexillus, Barnabáš, Zdislava, Barnacle Bob, Tommy Two-Hats, Auditor Vaelen, Unnamed Scribe) in vanity, bureaucracy, superstition, or trade obsession.
3. **Keep Dialogue Crisp & Concise:** Tutorial/combat barks must fit top-center banners cleanly; comic captions/speech balloons (`27` comics / `80` panels) must wrap under `AUTOWRAP_WORD_SMART`.
4. **Update Codex & Relationships:** Reflect new lore fragments or character encounters cleanly in `LoreCodexData` and `npc_relations`.

## Decision Criteria & Quality Checklist
- [ ] Zero contradictions with canon names, dates (`1279 BC`–`1929 AD`), factions, or endings.
- [ ] Zero comic panel text clipping across `de`, `ru`, `zh_CN`, `ja`, `ko`.

## Verification & Expected Output
- Run `verify_story_comics.gd`, `verify_lore_and_codex.gd`, `verify_i18n_ui.gd`, and `tools/verify_i18n.py --require-all-10`.
