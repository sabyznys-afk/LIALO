#!/usr/bin/env python3
"""
Deterministic, idempotent EN + CS string extractor for LIALO v0.3.0.

Outputs:
  assets/i18n/en/{ui,catalog,story}.json
  assets/i18n/cs/{ui,catalog,story}.json

Sources:
  1. Curated runtime tr_key("ui.*") namespaces (cards, plural, peddler, mp_battle).
  2. GDScript helper calls: _tr, _tr_ui, _tr_opt, _tr_km, _tr_mp, _tr_crm,
     tr_loc(lang, en, cs), LialoI18n.tr_text(en, cs, ...).
  3. Dictionary literals containing EN/CS field pairs (*_cs <-> *_en or *, cs <-> en)
     and paired string arrays (*_cs <-> *_en, e.g. RANDOM_COMBAT_BARKS), plus
     ERA_TITLES_EN / ERA_TITLES_CS constants.
"""

from __future__ import annotations

import hashlib
import json
import pathlib
import re
import sys
from typing import Any, Dict, List, Optional, Tuple

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
SCRIPTS_DIR = REPO_ROOT / "scripts"
I18N_DIR = REPO_ROOT / "assets" / "i18n"

CATALOG_FILES = {
    "lialo_catalog.gd",
    "downpour_root.gd",
    "battle_rules_engine.gd",
    "scoring_engine.gd",
    "mp_config.gd",
    "lobby_card_choreographer.gd",
    "power_card_vfx_showcase.gd",
    "chronicle_codex_panel.gd",
    "regional_map_25d.gd",
    "pirate_ocean_map_3d.gd",
    "mp_lobby_overlay.gd",
    "achievement_manager.gd",
    "encounter_rules_engine.gd",
}

STORY_FILES = {
    "campaign_story_data.gd",
    "cinematic_profiles.gd",
    "battle_table_3d.gd",
    "story_interlude_modal.gd",
    "comic_cutscene_player.gd",
    "story_lore_dev_tool.gd",
    "lore_codex_data.gd",
    "campaign_expansion_data.gd",
    "tavern_event_modal.gd",
}

HELPER_CALL_TWO_ARG = {
    "_tr",
    "_tr_ui",
    "_tr_opt",
    "_tr_km",
    "_tr_mp",
    "_tr_crm",
    "tr_text",
}

CURATED_UI_EN: Dict[str, str] = {
    # Card suits & ranks
    "ui.cards.suit.hearts": "Hearts",
    "ui.cards.suit.leaves": "Leaves",
    "ui.cards.suit.acorns": "Acorns",
    "ui.cards.suit.bells": "Bells",
    "ui.cards.rank.7": "7",
    "ui.cards.rank.8": "8",
    "ui.cards.rank.9": "9",
    "ui.cards.rank.10": "10",
    "ui.cards.rank.D": "Under",
    "ui.cards.rank.H": "Over",
    "ui.cards.rank.K": "King",
    "ui.cards.rank.E": "Ace",
    "ui.cards.format": "{rank} of {suit}",
    "ui.cards.corner.D": "J",
    "ui.cards.corner.H": "Q",
    "ui.cards.corner.K": "K",
    "ui.cards.corner.E": "A",
    # CLDR Plurals
    "ui.plural.cards.one": "{count} card",
    "ui.plural.cards.few": "{count} cards",
    "ui.plural.cards.other": "{count} cards",
    "ui.plural.florins.one": "{count} Florin",
    "ui.plural.florins.few": "{count} Florins",
    "ui.plural.florins.other": "{count} Florins",
    "ui.plural.points.one": "{count} point",
    "ui.plural.points.few": "{count} points",
    "ui.plural.points.other": "{count} points",
    "ui.plural.turns.one": "{count} turn",
    "ui.plural.turns.few": "{count} turns",
    "ui.plural.turns.other": "{count} turns",
    "ui.plural.relics.one": "{count} relic",
    "ui.plural.relics.few": "{count} relics",
    "ui.plural.relics.other": "{count} relics",
    # Peddler Stall 3D
    "ui.peddler.sign_main": "PEDDLER'S WAGON",
    "ui.peddler.sign_left": "CURIOS & RELICS",
    "ui.peddler.sign_right": "GUD DEALZ",
    "ui.peddler.card_fallback": "Card",
    "ui.peddler.sold": "SOLD",
    "ui.peddler.price_short": "{cost} Fl",
    "ui.peddler.title": "★ PEDDLER'S WAGON ★",
    "ui.peddler.title_win": "★ PEDDLER'S WAGON  •  VICTORY SPOILS ★",
    "ui.peddler.coins": "{coins} Florins",
    "ui.peddler.reroll": "Reroll ({cost})",
    "ui.peddler.leave": "Leave Stall",
    "ui.peddler.return_map": "Return to Map",
    "ui.peddler.curio_fallback": "Curio",
    "ui.peddler.cost_florins": "{cost} Florins",
    "ui.peddler.buy": "Buy ({cost})",
    "ui.peddler.kind.power_card": "Power Card",
    "ui.peddler.kind.table_relic": "Table Relic",
    "ui.peddler.kind.relic": "Passive Relic",
    "ui.peddler.kind.alchemy": "Alchemy Elixir",
    "ui.peddler.kind.repair_relic": "Relic Repair",
    "ui.peddler.kind.edition": "Deck Edition",
    "ui.peddler.kind.card_class": "Card Class",
    "ui.peddler.kind.pack_random": "Mystery Pack",
    "ui.peddler.kind.curio": "Curio",
    # Multiplayer Battle Table 3D & Entry
    "ui.mp_battle.loading": "LOADING MULTIPLAYER TAVERN",
    "ui.mp_battle.freelook_badge": "Free-Look (Mouse) [F]",
    "ui.mp_battle.parry_timer": "{sec}s TO REACT!",
    "ui.mp_battle.your_turn_timer": "YOUR TURN: {sec}s",
    "ui.mp_battle.turn_timer": "TURN: {sec}s",
    "ui.mp_battle.deck": "DECK",
    "ui.mp_battle.deck_count": "DECK ({count})",
    "ui.mp_battle.your_turn": "YOUR TURN",
    "ui.mp_battle.other_turn": "{name}'s Turn",
    "ui.mp_battle.other_turn_freelook": "{name}'s Turn (Free Look)",
    "ui.mp_battle.grand_seal": "GRAND SEAL: {done} / {max}",
    "ui.mp_battle.cards_coins": "Cards: {cards}  ·  {gold}g",
    "ui.mp_battle.leave_short": "← Leave",
    "ui.mp_battle.draw": "DRAW",
    "ui.mp_battle.slam_count": "SLAM ({count})",
    "ui.mp_battle.slam_cards": "SLAM CARDS",
    "ui.mp_battle.ace_exec_3": "3× ACE EXECUTION!",
    "ui.mp_battle.ace_exec_4": "4× ACE EXECUTION!",
    "ui.mp_battle.tax_btn": "TAX +{tax}",
    "ui.mp_battle.cancel": "Cancel",
    "ui.mp_battle.cancel_esc": "Cancel [ESC]",
    "ui.mp_battle.choose_suit": "CHOOSE ACTIVE SUIT",
    "ui.mp_battle.ghost_ready": "TAVERN GHOST — Ready!",
    "ui.mp_battle.ghost_recharging": "Recharging ({sec}s)...",
    "ui.mp_battle.ghost_hex": "Curse Target (-8 HP)",
    "ui.mp_battle.ghost_bless": "Shield Target (+10)",
    "ui.mp_battle.ghost_suit": "Shift Suit",
    "ui.mp_battle.ghost_tag": "[GHOST]",
    "ui.mp_battle.target_tag": "[TARGET]",
    "ui.mp_battle.send_rematch": "SEND REMATCH",
    "ui.mp_battle.rematch_ready": "REMATCH READY ({ready}/{total})",
    "ui.mp_battle.rematch_accept": "ACCEPT REMATCH ({ready}/{total})!",
    "ui.mp_battle.rematch_waiting": "Waiting for opponent to accept rematch ({ready}/{total})...",
    "ui.mp_battle.rematch_requested": "{name} wants a REMATCH! ({ready}/{total} ready)",
    "ui.mp_battle.opponent_fallback": "Opponent",
    "ui.mp_battle.rival_fallback": "RIVAL",
    "ui.mp_battle.return_lobby": "Return to Lobby",
    "ui.mp_battle.leave_table": "Leave Table",
    "ui.mp_battle.keep_lobby_host": "Keep everyone connected and return to Tavern Lobby",
    "ui.mp_battle.keep_lobby_client": "Only Host can return table to Lobby",
    "ui.mp_battle.log_btn": "Log [L]",
    "ui.mp_battle.combat_log_hdr": "COMBAT LOG  [L]",
    "ui.mp_battle.emote_duel": "DUEL!",
    "ui.mp_battle.emote_guard": "GUARD!",
    "ui.mp_battle.emote_slam": "NICE SLAM!",
    "ui.mp_battle.emote_bold": "BOLD MOVE!",
    "ui.mp_battle.tax_suffix": "  •  TAX +{tax}",
    "ui.mp_battle.status_line": "{suit}  •  Round {round}{stack}",
    "ui.mp_battle.mist_hidden": "MIST?",
    "ui.mp_battle.seat_stat_line": "{name}\nHP {hp}   SH {sh}   Cards {cards}",
    "ui.mp_battle.round_transition_title": "ROUND {prev} COMPLETE  ->  ROUND {next}",
    "ui.mp_battle.round_transition_sub": "New Hand  •  Tavern Arena Resets",
    "ui.mp_battle.victory_header": "{outcome}\nChampion: {name} ({rounds} Turns)",
    "ui.mp_battle.outcome_win": "VICTORY! LAST DUELIST STANDING!",
    "ui.mp_battle.outcome_loss": "DEFEATED AT THE TAVERN TABLE",
    "ui.mp_battle.winner_tag": "[WINNER] ",
    "ui.mp_battle.victory_stat_row": "{tag}{name}  —  {hp} HP  |  {kills} Kills",
    "ui.mp_battle.parry_title": "INCOMING {kind} FROM {attacker}!",
    "ui.mp_battle.parry_mirror": "DEFLECT WITH MIRROR! (KILL ATTACKER)",
    "ui.mp_battle.parry_chronos": "TIME REWIND (CHRONOS +25 HP)",
    "ui.mp_battle.parry_brace": "Brace / No Counter",
    "ui.mp_battle.hover_card_sub": "{cls} · +{pts} pts",
    "ui.mp_battle.table_relic_sub": "Table Relic",
    "ui.mp_battle.hover_relic_desc": "LMB: Activate on table  |  RMB: Inspect 3D",
    "ui.mp_battle.draw_deck_title": "Draw Deck",
    "ui.mp_battle.blood_tax_sub": "Blood Tax +{tax} cards",
    "ui.mp_battle.draw_one_sub": "Draw 1 card & end turn",
    "ui.mp_battle.draw_deck_desc": "Click 3D deck on the table to draw.",
    "ui.mp_battle.tavern_prop_title": "Tavern Prop",
    "ui.mp_battle.tavern_prop_desc": "Click to interact on the table.",
    # Multiplayer LAN/VPN & Bot Practice Lobby
    "ui.mp_lobby.menu_sign": "LAN / PRIVATE TABLE",
    "ui.mp_lobby.title": "LAN / PRIVATE TABLE (FRIENDS VIA LAN/VPN)",
    "ui.mp_lobby.status_ready": "Ready (LAN / VPN)",
    "ui.mp_lobby.status_hosting": "Hosting (LAN / VPN)",
    "ui.mp_lobby.status_connected": "Connected (LAN / VPN)",
    "ui.mp_lobby.card_host_title": "HOST PRIVATE TABLE",
    "ui.mp_lobby.card_host_sub": "Host a 2–4 player table on port {port} via LAN, ZeroTier, or Radmin VPN.",
    "ui.mp_lobby.btn_host": "HOST TABLE ({port})",
    "ui.mp_lobby.copy_invite": "Copy Invite ({addr})",
    "ui.mp_lobby.card_join_title": "JOIN TABLE (IP / CODE)",
    "ui.mp_lobby.card_join_sub": "Enter a friend's LAN/VPN IP (e.g. 192.168.1.5:{port}) or local room code.",
    "ui.mp_lobby.input_ip_code": "IP:{port} or Code...",
    "ui.mp_lobby.btn_join": "JOIN TABLE",
    "ui.mp_lobby.card_bots_title": "PRACTICE VS BOTS",
    "ui.mp_lobby.card_bots_sub": "Instant 4-player offline tavern table with 3 AI bots — zero network setup.",
    "ui.mp_lobby.btn_bots": "PLAY VS 3 BOTS",
    "ui.mp_lobby.room_private": "PRIVATE LAN / VPN TABLE  •  2–4 Players",
    "ui.mp_lobby.room_bots": "PRACTICE VS BOTS  •  4-Player Tavern",
    "ui.mp_lobby.room_balanced": "BALANCED ARENA  •  LAN / VPN",
    "ui.mp_lobby.lan_tip": "Tip: On different networks, use ZeroTier or Radmin VPN and share your IP:{port}.",
    "ui.mp_battle.emote_btn": "✦ Emote",
    "ui.mp_battle.king_badge": "KING {turns}/6",
    "ui.mp_battle.raid_badge": "RAID",
}

CURATED_UI_CS: Dict[str, str] = {
    # Card suits & ranks
    "ui.cards.suit.hearts": "Srdce",
    "ui.cards.suit.leaves": "Listy",
    "ui.cards.suit.acorns": "Žaludy",
    "ui.cards.suit.bells": "Kule",
    "ui.cards.rank.7": "7",
    "ui.cards.rank.8": "8",
    "ui.cards.rank.9": "9",
    "ui.cards.rank.10": "10",
    "ui.cards.rank.D": "Spodek",
    "ui.cards.rank.H": "Svršek",
    "ui.cards.rank.K": "Král",
    "ui.cards.rank.E": "Eso",
    "ui.cards.format": "{suit} {rank}",
    "ui.cards.corner.D": "D",
    "ui.cards.corner.H": "H",
    "ui.cards.corner.K": "K",
    "ui.cards.corner.E": "E",
    # CLDR Plurals
    "ui.plural.cards.one": "{count} karta",
    "ui.plural.cards.few": "{count} karty",
    "ui.plural.cards.other": "{count} karet",
    "ui.plural.florins.one": "{count} Zlaťák",
    "ui.plural.florins.few": "{count} Zlaťáky",
    "ui.plural.florins.other": "{count} Zlaťáků",
    "ui.plural.points.one": "{count} bod",
    "ui.plural.points.few": "{count} body",
    "ui.plural.points.other": "{count} bodů",
    "ui.plural.turns.one": "{count} tah",
    "ui.plural.turns.few": "{count} tahy",
    "ui.plural.turns.other": "{count} tahů",
    "ui.plural.relics.one": "{count} relikvie",
    "ui.plural.relics.few": "{count} relikvie",
    "ui.plural.relics.other": "{count} relikvií",
    # Peddler Stall 3D
    "ui.peddler.sign_main": "VOZÍK TRHOVCE",
    "ui.peddler.sign_left": "KURIOZITY A RELIKVIE",
    "ui.peddler.sign_right": "DOBRÝ KUP",
    "ui.peddler.card_fallback": "Karta",
    "ui.peddler.sold": "PRODÁNO",
    "ui.peddler.price_short": "{cost} Zl",
    "ui.peddler.title": "★ KRÁMEK TRHOVCE ★",
    "ui.peddler.title_win": "★ KRÁMEK TRHOVCE  •  VÁLEČNÁ KOŘIST ★",
    "ui.peddler.coins": "{coins} Zlaťáků",
    "ui.peddler.reroll": "Obnovit ({cost})",
    "ui.peddler.leave": "Opustit stánek",
    "ui.peddler.return_map": "Zpět na mapu",
    "ui.peddler.curio_fallback": "Kuriozita",
    "ui.peddler.cost_florins": "{cost} Zlaťáků",
    "ui.peddler.buy": "Koupit ({cost})",
    "ui.peddler.kind.power_card": "Karta moci",
    "ui.peddler.kind.table_relic": "Stolní relikvie",
    "ui.peddler.kind.relic": "Pasivní relikvie",
    "ui.peddler.kind.alchemy": "Alchymistický elixír",
    "ui.peddler.kind.repair_relic": "Oprava relikvie",
    "ui.peddler.kind.edition": "Edice balíčku",
    "ui.peddler.kind.card_class": "Třída karty",
    "ui.peddler.kind.pack_random": "Tajemný balíček",
    "ui.peddler.kind.curio": "Kuriozita",
    # Multiplayer Battle Table 3D & Entry
    "ui.mp_battle.loading": "NAČÍTÁM KRČMU PRO VÍCE HRÁČŮ",
    "ui.mp_battle.freelook_badge": "Volný rozhled (Myš) [F]",
    "ui.mp_battle.parry_timer": "{sec}s NA REAKCI!",
    "ui.mp_battle.your_turn_timer": "TVŮJ TAH: {sec}s",
    "ui.mp_battle.turn_timer": "TAH: {sec}s",
    "ui.mp_battle.deck": "BALÍČEK",
    "ui.mp_battle.deck_count": "BALÍČEK ({count})",
    "ui.mp_battle.your_turn": "TVŮJ TAH",
    "ui.mp_battle.other_turn": "Hraje {name}",
    "ui.mp_battle.other_turn_freelook": "Hraje {name} (Volný rozhled)",
    "ui.mp_battle.grand_seal": "VELKÁ PEČEŤ: {done} / {max}",
    "ui.mp_battle.cards_coins": "Karty: {cards}  ·  {gold}g",
    "ui.mp_battle.leave_short": "← Odejít",
    "ui.mp_battle.draw": "LÍZNOUT",
    "ui.mp_battle.slam_count": "ZAHRÁT ({count})",
    "ui.mp_battle.slam_cards": "ZAHRÁT KARTY",
    "ui.mp_battle.ace_exec_3": "3× ESOVÁ POPRAVA!",
    "ui.mp_battle.ace_exec_4": "4× ESOVÁ POPRAVA!",
    "ui.mp_battle.tax_btn": "DAŇ +{tax}",
    "ui.mp_battle.cancel": "Zrušit",
    "ui.mp_battle.cancel_esc": "Zrušit [ESC]",
    "ui.mp_battle.choose_suit": "VYBER AKTIVNÍ BARVU",
    "ui.mp_battle.ghost_ready": "DUCH KRČMY — Připraven!",
    "ui.mp_battle.ghost_recharging": "Nabíjení ({sec}s)...",
    "ui.mp_battle.ghost_hex": "Proklít cíl (-8 HP)",
    "ui.mp_battle.ghost_bless": "Štít cíli (+10)",
    "ui.mp_battle.ghost_suit": "Změnit barvu",
    "ui.mp_battle.ghost_tag": "[DUCH]",
    "ui.mp_battle.target_tag": "[CÍL]",
    "ui.mp_battle.send_rematch": "POSLAT ODVETU",
    "ui.mp_battle.rematch_ready": "ODVETA PŘIPRAVENA ({ready}/{total})",
    "ui.mp_battle.rematch_accept": "PŘIJMOUT ODVETU ({ready}/{total})!",
    "ui.mp_battle.rematch_waiting": "Čeká se na soupeře pro odvetu ({ready}/{total})...",
    "ui.mp_battle.rematch_requested": "{name} žádá o ODVETU! ({ready}/{total} připraveno)",
    "ui.mp_battle.opponent_fallback": "Soupeř",
    "ui.mp_battle.rival_fallback": "SOUPEŘ",
    "ui.mp_battle.return_lobby": "Zpět do lobby",
    "ui.mp_battle.leave_table": "Opustit stůl",
    "ui.mp_battle.keep_lobby_host": "Ponechat všechny připojené a vrátit se do lobby krčmy",
    "ui.mp_battle.keep_lobby_client": "Pouze hostitel může vrátit stůl do lobby",
    "ui.mp_battle.log_btn": "Záznam [L]",
    "ui.mp_battle.combat_log_hdr": "BOJOVÝ ZÁZNAM  [L]",
    "ui.mp_battle.emote_duel": "SOUBOJ!",
    "ui.mp_battle.emote_guard": "KRYT!",
    "ui.mp_battle.emote_slam": "PĚKNÝ ÚDER!",
    "ui.mp_battle.emote_bold": "ODVÁŽNÝ TAH!",
    "ui.mp_battle.tax_suffix": "  •  DAŇ +{tax}",
    "ui.mp_battle.status_line": "{suit}  •  Kolo {round}{stack}",
    "ui.mp_battle.mist_hidden": "MLHA?",
    "ui.mp_battle.seat_stat_line": "{name}\nHP {hp}   ŠT {sh}   Karty {cards}",
    "ui.mp_battle.round_transition_title": "KOLO {prev} DOKONČENO  ->  KOLO {next}",
    "ui.mp_battle.round_transition_sub": "Nová ruka  •  Stůl v krčmě se obnovuje",
    "ui.mp_battle.victory_header": "{outcome}\nŠampion: {name} ({rounds} kol)",
    "ui.mp_battle.outcome_win": "VÍTĚZSTVÍ! POSLEDNÍ DUELISTA U STOLU!",
    "ui.mp_battle.outcome_loss": "PORAŽEN U KRČEMSKÉHO STOLU",
    "ui.mp_battle.winner_tag": "[VÍTĚZ] ",
    "ui.mp_battle.victory_stat_row": "{tag}{name}  —  {hp} HP  |  {kills} Zabití",
    "ui.mp_battle.parry_title": "PŘICHÁZÍ {kind} OD {attacker}!",
    "ui.mp_battle.parry_mirror": "ODRAZIT ZRCADLEM! (ZABÍT ÚTOČNÍKA)",
    "ui.mp_battle.parry_chronos": "VRÁCENÍ ČASU (CHRONOS +25 HP)",
    "ui.mp_battle.parry_brace": "Připravit se / Bez protiútoku",
    "ui.mp_battle.hover_card_sub": "{cls} · +{pts} b.",
    "ui.mp_battle.table_relic_sub": "Stolní relikvie",
    "ui.mp_battle.hover_relic_desc": "LMB: Aktivovat na stole  |  RMB: Prohlédnout 3D",
    "ui.mp_battle.draw_deck_title": "Dobírací balíček",
    "ui.mp_battle.blood_tax_sub": "Krvavá daň +{tax} karet",
    "ui.mp_battle.draw_one_sub": "Líznout 1 kartu a ukončit tah",
    "ui.mp_battle.draw_deck_desc": "Klikni na 3D balíček na stole pro líznutí.",
    "ui.mp_battle.tavern_prop_title": "Krčemská rekvizita",
    "ui.mp_battle.tavern_prop_desc": "Klikni pro interakci na stole.",
    # Multiplayer LAN/VPN & Bot Practice Lobby
    "ui.mp_lobby.menu_sign": "LAN / SOUKROMÝ STŮL",
    "ui.mp_lobby.title": "LAN / SOUKROMÝ STŮL (S PŘÁTELI)",
    "ui.mp_lobby.status_ready": "Připraveno (LAN / VPN)",
    "ui.mp_lobby.status_hosting": "Hostuji (LAN / VPN)",
    "ui.mp_lobby.status_connected": "Připojeno (LAN / VPN)",
    "ui.mp_lobby.card_host_title": "HOSTOVAT SOUKROMÝ STŮL",
    "ui.mp_lobby.card_host_sub": "Založ soukromý stůl pro 2–4 hráče na portu {port} přes LAN, ZeroTier nebo Radmin VPN.",
    "ui.mp_lobby.btn_host": "HOSTOVAT STŮL ({port})",
    "ui.mp_lobby.copy_invite": "Kopírovat pozvánku ({addr})",
    "ui.mp_lobby.card_join_title": "PŘIPOJIT SE (IP / KÓD)",
    "ui.mp_lobby.card_join_sub": "Zadej LAN/VPN IP kamaráda (např. 192.168.1.5:{port}) nebo kód stolu.",
    "ui.mp_lobby.input_ip_code": "IP:{port} nebo kód...",
    "ui.mp_lobby.btn_join": "PŘIPOJIT SE",
    "ui.mp_lobby.card_bots_title": "TRÉNINK PROTI BOTŮM",
    "ui.mp_lobby.card_bots_sub": "Okamžitý 4-hráčový stůl se 3 AI boty — bez nastavování sítě.",
    "ui.mp_lobby.btn_bots": "HRÁT PROTI 3 BOTŮM",
    "ui.mp_lobby.room_private": "SOUKROMÝ LAN / VPN STŮL  •  2–4 hráči",
    "ui.mp_lobby.room_bots": "TRÉNINK PROTI BOTŮM  •  4-hráčová krčma",
    "ui.mp_lobby.room_balanced": "VYVÁŽENÁ ARÉNA  •  LAN / VPN",
    "ui.mp_lobby.lan_tip": "Tip: Přes internet použijte ZeroTier nebo Radmin VPN a sdílejte IP:{port}.",
    "ui.mp_battle.emote_btn": "✦ Emoce",
    "ui.mp_battle.king_badge": "KRÁL {turns}/6",
    "ui.mp_battle.raid_badge": "NÁJEZD",
}


def sha1_8(text: str) -> str:
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:8]


class Token:
    __slots__ = ("kind", "val", "line", "start", "end")

    def __init__(
        self, kind: str, val: str, line: int, start: int = 0, end: int = 0
    ) -> None:
        self.kind = kind
        self.val = val
        self.line = line
        self.start = start
        self.end = end


def tokenize_gdscript(src: str) -> List[Token]:
    """Lightweight GDScript tokenizer handling strings, triple-strings, comments, and punctuation."""
    tokens: List[Token] = []
    n = len(src)
    i = 0
    line = 1
    while i < n:
        ch = src[i]
        if ch == "\n":
            line += 1
            i += 1
            continue
        if ch in " \t\r":
            i += 1
            continue
        if ch == "#":
            nl = src.find("\n", i)
            if nl == -1:
                break
            i = nl
            continue
        # Triple-quoted string
        if src[i : i + 3] in ('"""', "'''"):
            quote = src[i : i + 3]
            start_line = line
            tok_start = i
            i += 3
            buf: List[str] = []
            while i < n:
                if src[i : i + 3] == quote:
                    i += 3
                    break
                c = src[i]
                if c == "\\" and i + 1 < n:
                    nxt = src[i + 1]
                    if nxt == "n":
                        buf.append("\n")
                    elif nxt == "t":
                        buf.append("\t")
                    elif nxt == "r":
                        buf.append("\r")
                    elif nxt == "\n":
                        line += 1
                    else:
                        buf.append(nxt)
                    i += 2
                    continue
                if c == "\n":
                    line += 1
                buf.append(c)
                i += 1
            tokens.append(Token("STR", "".join(buf), start_line, tok_start, i))
            continue
        # Single or double quoted string (including r"..." raw strings if any)
        if ch in ('"', "'"):
            quote = ch
            start_line = line
            tok_start = i
            i += 1
            buf = []
            while i < n:
                c = src[i]
                if c == "\\":
                    if i + 1 < n:
                        nxt = src[i + 1]
                        if nxt == "n":
                            buf.append("\n")
                            i += 2
                            continue
                        if nxt == "t":
                            buf.append("\t")
                            i += 2
                            continue
                        if nxt == "r":
                            buf.append("\r")
                            i += 2
                            continue
                        if nxt == "u" and i + 5 < n:
                            hex_part = src[i + 2 : i + 6]
                            if re.fullmatch(r"[0-9a-fA-F]{4}", hex_part):
                                buf.append(chr(int(hex_part, 16)))
                                i += 6
                                continue
                        if nxt == "\n":
                            line += 1
                            i += 2
                            continue
                        buf.append(nxt)
                        i += 2
                        continue
                if c == quote:
                    i += 1
                    break
                if c == "\n":
                    line += 1
                    break
                buf.append(c)
                i += 1
            tokens.append(Token("STR", "".join(buf), start_line, tok_start, i))
            continue
        # Identifiers / keywords
        if ch.isalpha() or ch == "_":
            j = i + 1
            while j < n and (src[j].isalnum() or src[j] == "_"):
                j += 1
            tokens.append(Token("ID", src[i:j], line, i, j))
            i = j
            continue
        # Numbers
        if ch.isdigit():
            j = i + 1
            while j < n and (src[j].isalnum() or src[j] in "._"):
                j += 1
            tokens.append(Token("NUM", src[i:j], line, i, j))
            i = j
            continue
        # Single char punctuation / operators
        tokens.append(Token("SYM", ch, line, i, i + 1))
        i += 1
    return tokens


def eval_pure_string_expr(toks: List[Token]) -> Optional[str]:
    """Evaluate a pure string literal or concatenation of string literals (e.g. 'a' + 'b')."""
    if not toks:
        return None
    # Strip balanced outer parentheses
    while (
        len(toks) >= 2
        and toks[0].kind == "SYM"
        and toks[0].val == "("
        and toks[-1].kind == "SYM"
        and toks[-1].val == ")"
    ):
        depth = 0
        wrapped = True
        for idx, t in enumerate(toks):
            if t.kind == "SYM" and t.val == "(":
                depth += 1
            elif t.kind == "SYM" and t.val == ")":
                depth -= 1
                if depth == 0 and idx < len(toks) - 1:
                    wrapped = False
                    break
        if wrapped:
            toks = toks[1:-1]
        else:
            break

    parts: List[str] = []
    expect_str = True
    for t in toks:
        if expect_str:
            if t.kind == "STR":
                parts.append(t.val)
                expect_str = False
            else:
                return None
        else:
            if t.kind == "SYM" and t.val == "+":
                expect_str = True
            else:
                return None
    if expect_str:
        return None
    return "".join(parts)


def split_top_level_args(toks: List[Token]) -> List[List[Token]]:
    """Split tokens inside (...) on top-level commas."""
    args: List[List[Token]] = []
    cur: List[Token] = []
    depth_p = 0
    depth_b = 0
    depth_c = 0
    for t in toks:
        if t.kind == "SYM":
            if t.val == "(":
                depth_p += 1
            elif t.val == ")":
                depth_p -= 1
            elif t.val == "[":
                depth_b += 1
            elif t.val == "]":
                depth_b -= 1
            elif t.val == "{":
                depth_c += 1
            elif t.val == "}":
                depth_c -= 1
            elif t.val == "," and depth_p == 0 and depth_b == 0 and depth_c == 0:
                args.append(cur)
                cur = []
                continue
        cur.append(t)
    if cur:
        args.append(cur)
    return args


def extract_helper_calls(
    tokens: List[Token], stem: str
) -> Tuple[List[Tuple[str, str]], List[str]]:
    """Extract (en, cs) pairs from helper function calls and report any non-literal calls."""
    pairs: List[Tuple[str, str]] = []
    warnings: List[str] = []
    n = len(tokens)
    i = 0
    while i < n - 1:
        t = tokens[i]
        # Skip function declarations ("func _tr(")
        if t.kind == "ID" and t.val == "func":
            i += 2
            continue
        if (
            t.kind == "ID"
            and (t.val in HELPER_CALL_TWO_ARG or t.val == "tr_loc")
            and tokens[i + 1].kind == "SYM"
            and tokens[i + 1].val == "("
        ):
            call_name = t.val
            start_line = t.line
            j = i + 2
            depth = 1
            while j < n and depth > 0:
                if tokens[j].kind == "SYM" and tokens[j].val == "(":
                    depth += 1
                elif tokens[j].kind == "SYM" and tokens[j].val == ")":
                    depth -= 1
                j += 1
            inner = tokens[i + 2 : j - 1]
            args = split_top_level_args(inner)
            if call_name == "tr_loc" and len(args) >= 3:
                en_s = eval_pure_string_expr(args[1])
                cs_s = eval_pure_string_expr(args[2])
            elif call_name in HELPER_CALL_TWO_ARG and len(args) >= 2:
                en_s = eval_pure_string_expr(args[0])
                cs_s = eval_pure_string_expr(args[1])
            else:
                en_s = None
                cs_s = None
            if en_s is not None and cs_s is not None and en_s != "":
                pairs.append((en_s, cs_s))
            elif call_name != "tr_text" or (len(args) >= 2):
                # Ignore tr_text(en_var, cs_var) forwarding calls unless literal strings exist
                has_str = any(tok.kind == "STR" for tok in inner)
                if has_str:
                    warnings.append(f"{stem}.gd:{start_line} non-literal {call_name}() call")
            i += 1
            continue
        i += 1
    return pairs, warnings


def parse_string_list(toks: List[Token]) -> Optional[List[str]]:
    """Parse '[' STR, STR, ... ']' into a list of strings."""
    if len(toks) < 2 or toks[0].val != "[" or toks[-1].val != "]":
        return None
    items = split_top_level_args(toks[1:-1])
    out: List[str] = []
    for item in items:
        s = eval_pure_string_expr(item)
        if s is None:
            return None
        out.append(s)
    return out


def parse_dict_pairs_recursive(toks: List[Token]) -> List[Tuple[str, str]]:
    """Parse dictionary literals and collect all paired EN/CS string or string-list fields."""
    collected: List[Tuple[str, str]] = []
    n = len(toks)
    i = 0

    def parse_brace(start: int) -> Tuple[int, Dict[str, List[Token]]]:
        kv: Dict[str, List[Token]] = {}
        idx = start + 1
        while idx < n:
            if toks[idx].kind == "SYM" and toks[idx].val == "}":
                return idx + 1, kv
            # Expect STR ':' expr (skip trailing comma)
            if (
                idx + 1 < n
                and toks[idx].kind == "STR"
                and toks[idx + 1].kind == "SYM"
                and toks[idx + 1].val == ":"
            ):
                k = toks[idx].val
                idx += 2
                val_start = idx
                dp = db = dc = 0
                while idx < n:
                    tk = toks[idx]
                    if tk.kind == "SYM":
                        if tk.val == "(":
                            dp += 1
                        elif tk.val == ")":
                            dp -= 1
                        elif tk.val == "[":
                            db += 1
                        elif tk.val == "]":
                            db -= 1
                        elif tk.val == "{":
                            if dp == 0 and db == 0 and dc == 0 and idx == val_start:
                                next_idx, _ = parse_brace(idx)
                                idx = next_idx
                                continue
                            dc += 1
                        elif tk.val == "}":
                            if dp == 0 and db == 0 and dc == 0:
                                break
                            dc -= 1
                        elif tk.val == "," and dp == 0 and db == 0 and dc == 0:
                            break
                    idx += 1
                kv[k] = toks[val_start:idx]
                if idx < n and toks[idx].kind == "SYM" and toks[idx].val == ",":
                    idx += 1
                continue
            # Also scan inside nested blocks even if keys aren't simple strings
            if toks[idx].kind == "SYM" and toks[idx].val == "{":
                idx, _ = parse_brace(idx)
                continue
            idx += 1
        return idx, kv

    # Walk token stream; inspect every '{ ... }' dictionary once
    stack: List[int] = []
    while i < n:
        if toks[i].kind == "SYM" and toks[i].val == "{":
            # Skip non-dict braces if needed; parse direct k:v inside this brace level
            idx = i + 1
            kv: Dict[str, List[Token]] = {}
            while idx < n:
                if toks[idx].kind == "SYM" and toks[idx].val == "}":
                    break
                if (
                    idx + 1 < n
                    and toks[idx].kind == "STR"
                    and toks[idx + 1].kind == "SYM"
                    and toks[idx + 1].val == ":"
                ):
                    k = toks[idx].val
                    idx += 2
                    val_start = idx
                    dp = db = dc = 0
                    while idx < n:
                        tk = toks[idx]
                        if tk.kind == "SYM":
                            if tk.val == "(":
                                dp += 1
                            elif tk.val == ")":
                                dp -= 1
                            elif tk.val == "[":
                                db += 1
                            elif tk.val == "]":
                                db -= 1
                            elif tk.val == "{":
                                dc += 1
                            elif tk.val == "}":
                                if dp == 0 and db == 0 and dc == 0:
                                    break
                                dc -= 1
                            elif tk.val == "," and dp == 0 and db == 0 and dc == 0:
                                break
                        idx += 1
                    kv[k] = toks[val_start:idx]
                    if idx < n and toks[idx].kind == "SYM" and toks[idx].val == ",":
                        idx += 1
                    continue
                idx += 1
            # Extract EN/CS field pairs in this dict level
            for k, val_toks in kv.items():
                if k == "cs" and "en" in kv:
                    en_s = eval_pure_string_expr(kv["en"])
                    cs_s = eval_pure_string_expr(val_toks)
                    if en_s and cs_s:
                        collected.append((en_s, cs_s))
                elif k.endswith("_cs"):
                    base = k[:-3]
                    en_key = base + "_en" if (base + "_en") in kv else base
                    if en_key in kv:
                        en_toks = kv[en_key]
                        en_s = eval_pure_string_expr(en_toks)
                        cs_s = eval_pure_string_expr(val_toks)
                        if en_s is not None and cs_s is not None and en_s != "":
                            collected.append((en_s, cs_s))
                        else:
                            en_list = parse_string_list(en_toks)
                            cs_list = parse_string_list(val_toks)
                            if en_list and cs_list and len(en_list) == len(cs_list):
                                for es, cs_item in zip(en_list, cs_list):
                                    if es:
                                        collected.append((es, cs_item))
        i += 1
    return collected


def extract_era_titles(tokens: List[Token]) -> List[Tuple[str, str]]:
    """Pair const ERA_TITLES_EN and ERA_TITLES_CS dictionary constants."""
    dicts: Dict[str, Dict[str, str]] = {}
    n = len(tokens)
    i = 0
    while i < n - 3:
        if (
            tokens[i].kind == "ID"
            and tokens[i].val in ("ERA_TITLES_EN", "ERA_TITLES_CS")
        ):
            name = tokens[i].val
            j = i + 1
            while j < n and not (tokens[j].kind == "SYM" and tokens[j].val == "{"):
                j += 1
            if j < n:
                depth = 1
                k = j + 1
                inner: Dict[str, str] = {}
                while k < n and depth > 0:
                    if tokens[k].kind == "SYM" and tokens[k].val == "{":
                        depth += 1
                    elif tokens[k].kind == "SYM" and tokens[k].val == "}":
                        depth -= 1
                        if depth == 0:
                            break
                    elif (
                        depth == 1
                        and k + 2 < n
                        and tokens[k].kind == "STR"
                        and tokens[k + 1].kind == "SYM"
                        and tokens[k + 1].val == ":"
                        and tokens[k + 2].kind == "STR"
                    ):
                        inner[tokens[k].val] = tokens[k + 2].val
                        k += 3
                        continue
                    k += 1
                dicts[name] = inner
        i += 1
    pairs: List[Tuple[str, str]] = []
    if "ERA_TITLES_EN" in dicts and "ERA_TITLES_CS" in dicts:
        for key, en_val in dicts["ERA_TITLES_EN"].items():
            cs_val = dicts["ERA_TITLES_CS"].get(key, "")
            if en_val and cs_val:
                pairs.append((en_val, cs_val))
    return pairs


def load_json_if_exists(path: pathlib.Path) -> Dict[str, str]:
    if not path.is_file():
        return {}
    data = json.loads(path.read_text(encoding="utf-8"))
    return {str(k): str(v) for k, v in data.items()} if isinstance(data, dict) else {}


def main() -> int:
    clean_mode = "--clean" in sys.argv
    en_domains: Dict[str, Dict[str, str]] = {
        "ui": dict(CURATED_UI_EN),
        "catalog": {},
        "story": {},
    }
    cs_domains: Dict[str, Dict[str, str]] = {
        "ui": dict(CURATED_UI_CS),
        "catalog": {},
        "story": {},
    }

    if not clean_mode:
        # Keep any pre-existing custom keys (e.g., future manual entries)
        for dom in ("ui", "catalog", "story"):
            prev_en = load_json_if_exists(I18N_DIR / "en" / f"{dom}.json")
            prev_cs = load_json_if_exists(I18N_DIR / "cs" / f"{dom}.json")
            for k, v in prev_en.items():
                en_domains[dom].setdefault(k, v)
            for k, v in prev_cs.items():
                cs_domains[dom].setdefault(k, v)

    seen_en_to_key: Dict[str, Tuple[str, str]] = {}
    for k, en_v in en_domains["ui"].items():
        seen_en_to_key.setdefault(en_v, ("ui", k))

    warnings: List[str] = []
    gd_files = sorted(SCRIPTS_DIR.rglob("*.gd"))
    for gd_path in gd_files:
        stem = gd_path.stem
        fname = gd_path.name
        src = gd_path.read_text(encoding="utf-8")
        tokens = tokenize_gdscript(src)

        # 1. Helper calls -> always live in "ui" (unless already emitted cleanly)
        call_pairs, file_warnings = extract_helper_calls(tokens, stem)
        warnings.extend(file_warnings)
        call_pairs.extend(extract_era_titles(tokens))
        for en_s, cs_s in call_pairs:
            # Skip already covered curated EN string ONLY if CS matches curated or empty
            if en_s in seen_en_to_key and seen_en_to_key[en_s][0] == "ui":
                continue
            key = f"ui.{stem}.{sha1_8(en_s)}"
            en_domains["ui"][key] = en_s
            cs_domains["ui"][key] = cs_s
            seen_en_to_key[en_s] = ("ui", key)

        # 2. Dictionary fields -> catalog or story (default ui if unknown)
        if fname in STORY_FILES:
            target_dom = "story"
        elif fname in CATALOG_FILES:
            target_dom = "catalog"
        else:
            target_dom = "catalog"
        dict_pairs = parse_dict_pairs_recursive(tokens)
        for en_s, cs_s in dict_pairs:
            key = f"{target_dom}.{stem}.{sha1_8(en_s)}"
            en_domains[target_dom][key] = en_s
            cs_domains[target_dom][key] = cs_s
            seen_en_to_key.setdefault(en_s, (target_dom, key))

    # Write deterministic sorted UTF-8 JSON files
    for lang, dom_map in (("en", en_domains), ("cs", cs_domains)):
        lang_dir = I18N_DIR / lang
        lang_dir.mkdir(parents=True, exist_ok=True)
        for dom, entries in dom_map.items():
            out_path = lang_dir / f"{dom}.json"
            out_path.write_text(
                json.dumps(entries, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
                encoding="utf-8",
            )

    total_en = sum(len(d) for d in en_domains.values())
    total_cs = sum(len(d) for d in cs_domains.values())
    print(f"[extract_i18n] Scanned {len(gd_files)} GDScript files.")
    for dom in ("ui", "catalog", "story"):
        print(f"  {dom}: {len(en_domains[dom])} en / {len(cs_domains[dom])} cs")
    print(f"  TOTAL: {total_en} en / {total_cs} cs unique keys")
    if warnings:
        print(f"[extract_i18n] Non-literal helper calls flagged ({len(warnings)}):")
        for w in warnings:
            print(f"  WARN: {w}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
