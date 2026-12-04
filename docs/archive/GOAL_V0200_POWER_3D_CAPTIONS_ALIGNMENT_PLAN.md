# LIALO v0.200 — Master `/goal` Plan: Pravé 3D Power Karty (15/15), Popisky Každé Animace & Centrované Texty

> **Stav dokumentu:** AKTIVNÍ EXEKUČNÍ PLÁN (LIALO v0.200).
> **Navazuje na:** `GOAL_V0198_3D_POWER_AND_RELICS_PLAN.md` & `GOAL_V0199_UI_RELICS_CHARACTERS_MP_PLAN.md`.

---

## 1. Ponechání Pacingu + Univerzální Popisky „Co se právě děje“ (SP i MP)
- **Pacing & Zoom beze změny:** `_pace` (`1.60 / 1.30 / 0.85`) i `_trigger_focus_zoom()` zůstávají zachovány.
- **Univerzální Action Caption Bar:** Sjednocený, vycentrovaný dvouřádkový kaligrafický pruh (`action_caption_panel` v `battle_table_3d.gd` + sjednocení s `calligraphic_banner_grp` v `mp_battle_table_3d.gd`):
  1. Všech 15 Power karet (`SPEC_*`) v boji i náhledu (`CinematicDirector` / `PowerCardVfxShowcase`)
  2. Rytířský štít (`+1/3`, `+2/3`, `3/3 UKOVÁN!`) + blokování zásahu štítem
  3. Edice karet (`KNIGHT`, `MAGE`, `MERCHANT`, `THIEF`) & Prší efekty (`7`, `Eso`, `Svršek`, `Osmička`)
  4. Aktivace & přetížení všech relikvií (`TRELIC_*`, `REL_*`)
  5. Grand Seal / Bankai 4-karetní kombo & tahy soupeře / boss modifikátory

## 2. Opravené Chyby Centrování Textů (7 Skupin)
1. `turn_banner_sub_lbl` na Výhra/Prohra banneru -> `HORIZONTAL_ALIGNMENT_CENTER` + `VERTICAL_ALIGNMENT_CENTER` + font/outline.
2. `spirko_tip_popup` -> symetrické `-220..+220`, `grow_horizontal = GROW_DIRECTION_BOTH`, balanční levý spacer 28px k `[✕]`, vycentrovaný titulek i tělo.
3. Všech 21 středově kotvených `PanelContainer`ů -> `grow_horizontal = Control.GROW_DIRECTION_BOTH` (`battle_table_3d.gd`, `downpour_root.gd`, `mp_battle_table_3d.gd`, `mp_lobby_overlay.gd`, `lobby_options_3d.gd`).
4. `PowerCardVfxShowcase._draw_overlay()` -> zvětšený inkoustový polygon přes oba řádky (`banner_y - 26 .. +52`), responzivní šířka dle viewportu, CZ/EN lokalizace.
5. `CinematicDirector._build_letterbox_overlay()` -> `MarginContainer` (`left=38, right=38`) + `VBoxContainer` kompenzující šikmý levý pruh, `autowrap_mode = WORD_SMART`.
6. `stagger_callout_pill`, `pending_seven_banner_pill`, `_spawn_score_popup` -> `HORIZONTAL_ALIGNMENT_CENTER`, `grow_horizontal = BOTH`, přepočet `pivot_offset` po aktualizaci textu.
7. `mp_battle_table_3d.gd` (`slam_btn`/`cancel_btn` symetricky `-170..+170`) + vycentrované nadpisy modálních oken.

## 3. Pravé 3D Modely + Dynamika + Vlastní Proměny Krčmy (15/15 Power Karet)
- **Milník 2:** Polish Power karet `#1–#5` (`SPEC_VAMPIRE`, `SPEC_STORM`, `SPEC_MIRROR`, `SPEC_ALCHEMIST`, `SPEC_PHOENIX`) + napojení všech **15/15 `SPEC_*`** karet do bojového `CinematicDirector` včetně deterministického `TavernRealityShiftController` & čistého `reset()`.
- **Milník 3:** Pravé 3D `.glb` modely + dynamické částice bez primitivních koulí/kvádrů + vlastní režimy `6..10` v `tavern_wall_shift.gdshader`:
  - `#6 SPEC_MIDAS` (`power_midas_gauntlet.glb` + `power_gold_florin.glb`)
  - `#7 SPEC_CHRONOS` (`power_chronos_astrolabe.glb`)
  - `#8 SPEC_ORACLE` (`power_oracle_eye.glb`)
  - `#9 SPEC_JESTER` (`power_jester_mask.glb`)
  - `#10 SPEC_HEX` (`power_hex_grimoire.glb` + `power_hex_thorn.glb`)
- **Milník 4:** Pravé 3D `.glb` modely + dynamické efekty + vlastní režimy `11..15` v `tavern_wall_shift.gdshader`:
  - `#11 SPEC_MAGNET` (`power_rune_magnet.glb`)
  - `#12 SPEC_SHIELD` (`power_iron_bastion.glb`)
  - `#13 SPEC_GAMBLER` (`power_gambler_dice.glb` + `power_gambler_wheel.glb`)
  - `#14 SPEC_PLAGUE` (`power_frost_plague.glb` + `power_icicle_shard.glb`)
  - `#15 SPEC_CROWN` (`power_royal_crown.glb`)

## 4. Verifikace
- Python validace `validate_mesh_winding_and_uvs()` (0 chyb), Godot `--import --quit`.
- Všech 6/6 Godot headless testů (`exit code 0`), včetně aktualizovaného `verify_power_25d_p2b.gd` ověřujícího True-3D `_hero_3d_root` na všech 15/15 kartách bez primitivních meshů.
- RTX 4060 GPU QA: 60° boční orbit všech 10 nových 3D karet (`#6–#15`) + živý Battle HUD se středovými popisky a centrováním textů.
