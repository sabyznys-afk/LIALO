class_name PowerCardVfxShowcase
extends Node3D

## Hand-Drawn Woodcut-Ink 4.2s 1st-Person POV Epic Power Card Animations for LIALO.
## Supports 4 flagship cards:
##  - SPEC_STORM   ("THUNDER STRIKE!" / "+3 RIVAL DRAW • ×1.5 SURGE")
##  - SPEC_VAMPIRE ("VAMPIRE LEECH!" / "DRAIN 15 PTS • CRIMSON SIPHON")
##  - SPEC_PHOENIX ("ASH PHOENIX!" / "CURSE CLEARED • +30 BURN")
##  - SPEC_CHRONOS ("CHRONOS GLASS!" / "TIME FROZEN • EXTRA TURN!")
## Dual-mode:
##  - setup_fpv_preview(cam, overlay, loop, card_id)
##  - setup_battle_fx(impact_pos, rival_pos, card_id)

signal sfx_triggered(sfx_key: String, vol_db: float, pitch: float)
signal sequence_finished()

const Toon := preload("res://scripts/toon_style.gd")
const Fx := preload("res://scripts/fx_lib.gd")
const OUTLINE_SHADER := preload("res://shaders/outline.gdshader")
const SHADER_CEL := preload("res://shaders/sword_cel_sprite.gdshader")
const SHADER_BLADE := preload("res://shaders/sword_blade_cutout.gdshader")
const SHADER_LIVING_25D := preload("res://shaders/power_25d_living.gdshader")
const SHADER_HANDDRAWN := preload("res://shaders/handdrawn_relic_3d.gdshader")
const SHADER_HANDDRAWN_OUTLINE := preload("res://shaders/handdrawn_outline_3d.gdshader")
const SHADER_GLASS_3D := preload("res://shaders/handdrawn_glass_3d.gdshader")
const SHADER_FLUID_3D := preload("res://shaders/dynamic_fluid_3d.gdshader")
const SHADER_WIND_PLUME := preload("res://shaders/wind_plume_3d.gdshader")
const SHADER_WALL_SHIFT := preload("res://shaders/tavern_wall_shift.gdshader")
const SHADER_FLAME_3D := preload("res://shaders/tavern_hearth_fire.gdshader")
const SHADER_WISP := preload("res://shaders/relic_ribbon_wisp.gdshader")
const SHADER_ANTIQUE_MIRROR := preload("res://shaders/antique_mirror_surface.gdshader")
const TavernShiftScript := preload("res://scripts/battle/tavern_reality_shift.gd")
const CinematicDirectorScript := preload("res://scripts/battle/power_card_cinematic_director.gd")
const BattleArenaEnvScript := preload("res://scripts/battle/battle_arena_environment.gd")

const GLB_VAMPIRE_CHALICE := "res://assets/models/power_heroes/power_vampire_chalice.glb"
const GLB_GOTHIC_BAT := "res://assets/models/power_heroes/power_gothic_bat.glb"
const GLB_STORM_SPEAR := "res://assets/models/power_heroes/power_storm_spear.glb"
const GLB_ASH_PHOENIX := "res://assets/models/power_heroes/power_ash_phoenix.glb"
const GLB_MIRROR_GATE := "res://assets/models/power_heroes/power_mirror_gate.glb"
const GLB_MIRROR_SHARD := "res://assets/models/power_heroes/power_mirror_shard.glb"
const GLB_ALCHEMIST_CRUCIBLE := "res://assets/models/power_heroes/power_alchemist_crucible.glb"
const GLB_LIQUID_DROP := "res://assets/models/power_heroes/power_liquid_drop.glb"
const GLB_MIDAS_GAUNTLET := "res://assets/models/power_heroes/power_midas_gauntlet.glb"
const GLB_GOLD_FLORIN := "res://assets/models/power_heroes/power_gold_florin.glb"
const GLB_CHRONOS_ASTROLABE := "res://assets/models/power_heroes/power_chronos_astrolabe.glb"
const GLB_ORACLE_EYE := "res://assets/models/power_heroes/power_oracle_eye.glb"
const GLB_JESTER_MASK := "res://assets/models/power_heroes/power_jester_mask.glb"
const GLB_HEX_GRIMOIRE := "res://assets/models/power_heroes/power_hex_grimoire.glb"
const GLB_HEX_THORN := "res://assets/models/power_heroes/power_hex_thorn.glb"
const GLB_RUNE_MAGNET := "res://assets/models/power_heroes/power_rune_magnet.glb"
const GLB_IRON_BASTION := "res://assets/models/power_heroes/power_iron_bastion.glb"
const GLB_GAMBLER_DICE := "res://assets/models/power_heroes/power_gambler_dice.glb"
const GLB_GAMBLER_WHEEL := "res://assets/models/power_heroes/power_gambler_wheel.glb"
const GLB_FROST_PLAGUE := "res://assets/models/power_heroes/power_frost_plague.glb"
const GLB_ICICLE_SHARD := "res://assets/models/power_heroes/power_icicle_shard.glb"
const GLB_ROYAL_CROWN := "res://assets/models/power_heroes/power_royal_crown.glb"

const DURATION: float = 4.20
const CARD_BACK_TEX := "res://assets/table/deck_back_klasic.png"
const WOOD_TEX := "res://assets/table/wood.png"
const OPP_MODEL_PATH := "res://assets/models/boss_charles_iv.glb"
const FONT_DISP_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_BODY_PATH := "res://assets/fonts/LialoBody.ttf"
const TEX_SLASH_SHEET := "res://assets/vfx/sword_card/slash_cel_sheet.png"
const TEX_MIST_SHEET := "res://assets/vfx/sword_card/mist_veil_sheet.png"
const TEX_IMPACT_SHEET := "res://assets/vfx/sword_card/impact_sigil_sheet.png"
const TEX_INK_SPARKS_SHEET := "res://assets/vfx/sword_card/ink_sparks_sheet.png"
const TEX_PHOENIX_25D := "res://assets/vfx/power_25d/phoenix_hero_2d.png"
const TEX_MIRROR_25D := "res://assets/vfx/power_25d/mirror_gate_2d.png"
const TEX_VAMPIRE_CHALICE_25D := "res://assets/vfx/power_25d/vampire_chalice_clean_2d.png"
const TEX_VAMPIRE_ECLIPSE_RING_25D := "res://assets/vfx/power_25d/vampire_eclipse_ring_2d.png"
const TEX_GOTHIC_BAT_25D := "res://assets/vfx/power_25d/gothic_bat_2d.png"
const TEX_STORM_25D := "res://assets/vfx/power_25d/storm_tempest_2d.png"
const TEX_STORM_SPARK_25D := "res://assets/vfx/power_25d/storm_lightning_spark_2d.png"
const TEX_PHOENIX_FEATHER_25D := "res://assets/vfx/power_25d/phoenix_feather_2d.png"
const TEX_MIRROR_SHARD_25D := "res://assets/vfx/power_25d/mirror_shard_2d.png"
const TEX_MIDAS_25D := "res://assets/vfx/power_25d/midas_gauntlet_2d.png"
const TEX_GOLD_FLORIN_25D := "res://assets/vfx/power_25d/gold_florin_2d.png"
const TEX_CHRONOS_25D := "res://assets/vfx/power_25d/chronos_astrolabe_2d.png"
const TEX_CHRONOS_RING_25D := "res://assets/vfx/power_25d/chronos_gear_ring_2d.png"
const TEX_ORACLE_25D := "res://assets/vfx/power_25d/oracle_eye_2d.png"
const TEX_JESTER_25D := "res://assets/vfx/power_25d/jester_mask_2d.png"
const TEX_JESTER_CARD_25D := "res://assets/vfx/power_25d/jester_card_2d.png"
const TEX_HEX_25D := "res://assets/vfx/power_25d/hex_grimoire_2d.png"
const TEX_HEX_THORN_25D := "res://assets/vfx/power_25d/hex_thorn_2d.png"
const TEX_MAGNET_25D := "res://assets/vfx/power_25d/magnet_sigil_2d.png"
const TEX_SHIELD_25D := "res://assets/vfx/power_25d/bastion_shield_2d.png"
const TEX_GAMBLER_WHEEL_25D := "res://assets/vfx/power_25d/gambler_wheel_2d.png"
const TEX_GAMBLER_DICE_25D := "res://assets/vfx/power_25d/gambler_dice_2d.png"
const TEX_PLAGUE_25D := "res://assets/vfx/power_25d/plague_frost_2d.png"
const TEX_FROST_CRYSTAL_25D := "res://assets/vfx/power_25d/frost_crystal_2d.png"
const TEX_CROWN_25D := "res://assets/vfx/power_25d/sovereign_crown_2d.png"

const CARD_META := {
	"SPEC_STORM": {
		"tex": "res://assets/cards/SPEC_STORM.png",
		"accent": Color(0.32, 0.92, 1.0),
		"title": "THUNDER STRIKE!",
		"title_cs": "ÚDER BLESKU!",
		"sub": "Rival draws +3 cards  •  ×1.5 Combo Surge",
		"sub_cs": "Soupeř líže +3 karty  •  ×1.5 Násobič komba",
	},
	"SPEC_VAMPIRE": {
		"tex": "res://assets/cards/SPEC_VAMPIRE.png",
		"accent": Color(0.95, 0.14, 0.24),
		"title": "VAMPIRE LEECH!",
		"title_cs": "UPÍŘÍ PIJAVICE!",
		"sub": "Drains 15 pts from Rival & heals your score",
		"sub_cs": "Vysaje soupeři 15 bodů a přidá je tobě",
	},
	"SPEC_PHOENIX": {
		"tex": "res://assets/cards/SPEC_PHOENIX.png",
		"accent": Color(1.0, 0.48, 0.14),
		"title": "ASH PHOENIX!",
		"title_cs": "FÉNIX Z POPELA!",
		"sub": "Clears active curses  •  +30 Burn Bonus",
		"sub_cs": "Spálí aktivní kletby  •  +30 Ohnivý bonus",
	},
	"SPEC_CHRONOS": {
		"tex": "res://assets/cards/SPEC_CHRONOS.png",
		"accent": Color(0.98, 0.84, 0.34),
		"title": "CHRONOS GLASS!",
		"title_cs": "PŘESÝPACÍ HODINY!",
		"sub": "Freezes Time — grants an immediate Extra Turn!",
		"sub_cs": "Zastaví čas — hraješ ihned další tah navíc!",
	},
	"SPEC_MIRROR": {
		"tex": "res://assets/cards/SPEC_MIRROR.png",
		"accent": Color(0.56, 0.90, 1.0),
		"title": "MIRROR GATE!",
		"title_cs": "ZRCADLO OZVĚN!",
		"sub": "Duplicates & reflects your last played card effect",
		"sub_cs": "Zkopíruje a odrazí sílu tvé minulé karty",
	},
	"SPEC_ALCHEMIST": {
		"tex": "res://assets/cards/SPEC_ALCHEMIST.png",
		"accent": Color(0.54, 0.96, 0.42),
		"title": "ALCHEMIST'S CRUCIBLE!",
		"title_cs": "ALCHYMISTŮV KELÍMEK!",
		"sub": "Transmutes hand  •  +Florins & ×Mult Surge",
		"sub_cs": "Povýší kartu v ruce  •  +Zlaťáky & Násobič",
	},
	"SPEC_ORACLE": {
		"tex": "res://assets/cards/SPEC_ORACLE.png",
		"accent": Color(0.76, 0.56, 1.0),
		"title": "ALL-SEEING ORACLE!",
		"title_cs": "OKO VĚŠTCE!",
		"sub": "Reveals every hidden card in Rival's hand!",
		"sub_cs": "Odhalí všechny skryté karty v ruce soupeře!",
	},
	"SPEC_MIDAS": {
		"tex": "res://assets/cards/SPEC_MIDAS.png",
		"accent": Color(1.0, 0.84, 0.24),
		"title": "MIDAS TOUCH!",
		"title_cs": "MIDASŮV DOTEK!",
		"sub": "Turns hand into Gold  •  +14 Florins & Bonus",
		"sub_cs": "Zlatý déšť  •  +14 Florinů a bonusové body",
	},
	"SPEC_JESTER": {
		"tex": "res://assets/cards/SPEC_JESTER.png",
		"accent": Color(0.96, 0.48, 0.94),
		"title": "FOOL'S GAMBIT!",
		"title_cs": "KRČMOVÝ ŠAŠEK!",
		"sub": "Triggers all equipped Relics twice in chaos vortex",
		"sub_cs": "Spustí všechny tvé Relikvie dvakrát za sebou",
	},
	"SPEC_HEX": {
		"tex": "res://assets/cards/SPEC_HEX.png",
		"accent": Color(0.64, 0.30, 0.96),
		"title": "SHADOW HEX!",
		"title_cs": "KLETBA STÍNU!",
		"sub": "Rival loses -18 pts & takes cursed chain drain",
		"sub_cs": "Soupeř ztrácí -18 bodů pod kletbou stínu",
	},
	"SPEC_MAGNET": {
		"tex": "res://assets/cards/SPEC_MAGNET.png",
		"accent": Color(0.94, 0.34, 0.38),
		"title": "ARCANE MAGNET!",
		"title_cs": "RUNOVÝ MAGNET!",
		"sub": "Pulls 2 matching high-value cards into your hand!",
		"sub_cs": "Přitáhne 2 sladěné karty přímo do tvé ruky!",
	},
	"SPEC_SHIELD": {
		"tex": "res://assets/cards/SPEC_SHIELD.png",
		"accent": Color(0.50, 0.90, 1.0),
		"title": "IRON BASTION!",
		"title_cs": "ŽELEZNÁ BAŠTA!",
		"sub": "Forges +2 Reflective Iron Shields around your Heart",
		"sub_cs": "Uková +2 odrazové Železné štíty k tvému Srdci",
	},
	"SPEC_GAMBLER": {
		"tex": "res://assets/cards/SPEC_GAMBLER.png",
		"accent": Color(1.0, 0.78, 0.28),
		"title": "LOADED FATE!",
		"title_cs": "CINKNUTÉ KOSTKY!",
		"sub": "Rolls weighted Dice for ×1.5 / ×2.0 / ×3.5 Multiplier!",
		"sub_cs": "Hodí cinknuté kostky — násobič ×1.5 / ×2.0 / ×3.5!",
	},
	"SPEC_PLAGUE": {
		"tex": "res://assets/cards/SPEC_PLAGUE.png",
		"accent": Color(0.42, 0.94, 0.72),
		"title": "FROST PLAGUE!",
		"title_cs": "MRAZIVÁ ZHOUBA!",
		"sub": "Freezes Rival's turn & strips -14 pts in blizzard",
		"sub_cs": "Zmrazí soupeře vánicí a ubere mu -14 bodů",
	},
	"SPEC_CROWN": {
		"tex": "res://assets/cards/SPEC_CROWN.png",
		"accent": Color(1.0, 0.88, 0.36),
		"title": "SOVEREIGN'S DECREE!",
		"title_cs": "KRÁLOVSKÝ GLEJT!",
		"sub": "+20 Bonus Points for every Court Card in play!",
		"sub_cs": "+20 Bonusových bodů za každou figuru ve hře!",
	},
	"SPEC_ERA_RA": {
		"tex": "res://assets/cards/SPEC_ERA_RA.png",
		"accent": Color(1.0, 0.84, 0.22),
		"title": "★ SOLAR EYE OF RA! ★",
		"title_cs": "★ SLUNEČNÍ OKO RA! ★",
		"sub": "MYTHIC ERA • +35 Solar Burn, ×1.4 Mult & +1 HP",
		"sub_cs": "MÝTICKÁ ÉRA • +35 b., ×1.4 kombo & +1 HP",
	},
	"SPEC_ERA_AQUILA": {
		"tex": "res://assets/cards/SPEC_ERA_AQUILA.png",
		"accent": Color(0.98, 0.28, 0.22),
		"title": "★ LEGION'S GOLDEN AQUILA! ★",
		"title_cs": "★ ZLATÝ OREL LEGIE! ★",
		"sub": "MYTHIC ERA • +3 Shields, +28 Score & ×1.35 Mult",
		"sub_cs": "MÝTICKÁ ÉRA • +3 Štíty, +28 b. & ×1.35",
	},
	"SPEC_ERA_GOLEM": {
		"tex": "res://assets/cards/SPEC_ERA_GOLEM.png",
		"accent": Color(0.96, 0.56, 0.18),
		"title": "★ CLAY GOLEM OF PRAGUE! ★",
		"title_cs": "★ PRAŽSKÝ GOLEM! ★",
		"sub": "MYTHIC ERA • +22 Score, -22 Rival & Stun 1 Turn",
		"sub_cs": "MÝTICKÁ ÉRA • +22 b., -22 soupeři & Omráčení",
	},
	"SPEC_ERA_KRAKEN": {
		"tex": "res://assets/cards/SPEC_ERA_KRAKEN.png",
		"accent": Color(0.18, 0.88, 0.78),
		"title": "★ ABYSSAL KRAKEN! ★",
		"title_cs": "★ HLUBINNÝ KRAKEN! ★",
		"sub": "MYTHIC ERA • Rival +4 Draw, -15 pts & ×1.5 Surge",
		"sub_cs": "MÝTICKÁ ÉRA • Soupeř +4 lízání, -15 b. & ×1.5",
	},
	"SPEC_ERA_TOMMY": {
		"tex": "res://assets/cards/SPEC_ERA_TOMMY.png",
		"accent": Color(1.0, 0.34, 0.28),
		"title": "★ SYNDICATE OVERDRIVE! ★",
		"title_cs": "★ PŘEVRAT SYNDIKÁTU! ★",
		"sub": "MYTHIC ERA • +30 Score, +25g, +1 Phial & Extra Turn",
		"sub_cs": "MÝTICKÁ ÉRA • +30 b., +25g, +1 Baňka & Tah navíc",
	},
}

const HERO_SCALE_TABLE := {
	"SPEC_VAMPIRE": 0.80,
	"SPEC_STORM": 0.88,
	"SPEC_PHOENIX": 0.88,
	"SPEC_CHRONOS": 0.88,
	"SPEC_MIRROR": 0.82,
	"SPEC_ALCHEMIST": 0.94,
	"SPEC_ORACLE": 0.78,
	"SPEC_MIDAS": 1.20,
	"SPEC_JESTER": 0.88,
	"SPEC_HEX": 0.98,
	"SPEC_MAGNET": 0.96,
	"SPEC_SHIELD": 0.94,
	"SPEC_GAMBLER": 0.86,
	"SPEC_PLAGUE": 1.05,
	"SPEC_CROWN": 1.06,
	"SPEC_ERA_RA": 0.80,
	"SPEC_ERA_AQUILA": 0.94,
	"SPEC_ERA_GOLEM": 1.20,
	"SPEC_ERA_KRAKEN": 1.02,
	"SPEC_ERA_TOMMY": 0.86,
}


static func get_unified_hero_scale(cid: String) -> float:
	return float(HERO_SCALE_TABLE.get(cid, 0.92))


static var _GLB_PACKED_CACHE: Dictionary = {}
static var _TEX_25D_CACHE: Dictionary = {}

var _mode: String = "fpv_preview"
var pooled_mode: bool = false
var _card_id: String = "SPEC_STORM"
var _accent: Color = Color(0.32, 0.92, 1.0)
var _t: float = 0.0
var _playing: bool = true
var _loop: bool = true
var _speed: float = 1.0
var _is_headless: bool = false
var _duration_override: float = -1.0
var _external_clock: bool = false
var _mapped_t: float = 0.0

var _impact_pos: Vector3 = Vector3(0.0, 0.82, 0.0)
var _rival_pos: Vector3 = Vector3(0.0, 1.15, -1.16)
var _hand_pos: Vector3 = Vector3(0.0, 1.04, 0.72)

var _cam: Camera3D = null
var _cam_base_pos: Vector3 = Vector3(0.0, 2.02, 2.68)
var _cam_base_look: Vector3 = Vector3(0.0, 1.16, -0.22)
var _cam_base_fov: float = 58.0

var _overlay: Control = null
var _font_disp: Font = null
var _font_body: Font = null
var _rng := RandomNumberGenerator.new()
var _beats_fired: Dictionary = {}
var _audio_stage_fired: Dictionary = {
	"cast": false,
	"shift": false,
	"impact": false,
	"tail": false,
}
var _audio_cancelled: bool = false
var _bolt_rebuild_acc: float = 0.0
var _finished_emitted: bool = false
var _with_stinger: bool = true
var _card_slug: String = ""
var _use_custom_studio_sfx: bool = false
var _is_cs: bool = false
var _lang_code: String = "en"

# Preview Stage Nodes
var _stage_root: Node3D = null
var _warm_light: OmniLight3D = null
var _fx_light: OmniLight3D = null
var _rival_root: Node3D = null
var _rival_base_pos: Vector3 = Vector3(0.0, 0.80, -1.24)
var _rival_eye_mats: Array[StandardMaterial3D] = []
var _hand_fan_root: Node3D = null

# Shared Card + Hand-Drawn 2.5D Cel Seals & Hero Cutout Diorama
var _fx_root: Node3D = null
var _hero_card: Node3D = null
var _card_orbit_rings: Array[MeshInstance3D] = []
var _rune_seal_root: Node3D = null
var _rune_seal_mat: StandardMaterial3D = null
var _seal_cel_outer: MeshInstance3D = null
var _seal_cel_outer_mat: ShaderMaterial = null
var _seal_cel_mist: MeshInstance3D = null
var _seal_cel_mist_mat: ShaderMaterial = null
var _hero_25d_root: Node3D = null
var _hero_25d_mat: ShaderMaterial = null
var _hero_25d_shadow_mat: ShaderMaterial = null
var _extra_25d_mats: Array[Dictionary] = []
var _vampire_eclipse_ring: Node3D = null
var _vampire_eclipse_mat: ShaderMaterial = null
var _vampire_eclipse_shadow_mat: ShaderMaterial = null
var _cel_slash_a: MeshInstance3D = null
var _cel_slash_a_mat: ShaderMaterial = null
var _cel_slash_b: MeshInstance3D = null
var _cel_slash_b_mat: ShaderMaterial = null
var _alc_mist_rings: Array[Dictionary] = []
var _shock_rings: Array[Dictionary] = []

# SPEC_STORM Nodes
var _vortex_root: Node3D = null
var _vortex_layers: Array[MeshInstance3D] = []
var _pillar_root: Node3D = null
var _pillar_core_mat: StandardMaterial3D = null
var _pillar_sheath_mat: StandardMaterial3D = null
var _bolts_mesh: ImmediateMesh = null
var _bolts_mesh_inst: MeshInstance3D = null
var _sparks: Array[Dictionary] = []
var _curse_cards: Array[Dictionary] = []

# SPEC_VAMPIRE Nodes
var _blood_moon_mesh: MeshInstance3D = null
var _bats: Array[Dictionary] = []
var _crescent_slash: Node3D = null
var _siphon_orbs: Array[Dictionary] = []
var _siphon_ribbons_mesh: ImmediateMesh = null
var _siphon_ribbons_inst: MeshInstance3D = null

# SPEC_PHOENIX Nodes
var _curse_chains: Array[Dictionary] = []
var _phoenix_bird_root: Node3D = null
var _phoenix_wing_l: Node3D = null
var _phoenix_wing_r: Node3D = null
var _feathers: Array[Dictionary] = []
var _flame_pillar: MeshInstance3D = null
var _flame_pillar_mat: StandardMaterial3D = null

# SPEC_CHRONOS Nodes
var _astrolabe_root: Node3D = null
var _astro_gears: Array[Node3D] = []
var _clock_hand_min: Node3D = null
var _clock_hand_hr: Node3D = null
var _glass_shards: Array[Dictionary] = []

# Shared Hybrid 2.5D Rig Nodes for the 11 Power Cards (Mirror..Crown)
var _hybrid_stage_root: Node3D = null
var _hybrid_spinners: Array[Dictionary] = []
var _hybrid_motes: Array[Dictionary] = []
var _hybrid_pillars: Array[MeshInstance3D] = []

# True-3D Hero & Dynamic Physics + Tavern Reality Shift (v0.198)
var _reality_shift: TavernRealityShiftController = null
var _cinematic_director: CinematicDirectorScript = null
var _arena_shell: Node3D = null
var _active_cinematic_spec: Dictionary = {}
var _hero_3d_root: Node3D = null
var _hero_3d_parts: Dictionary = {}
var _fluid_mat: ShaderMaterial = null
var _wind_plume_mat: ShaderMaterial = null
var _vamp_drops: Array[Dictionary] = []
var _storm_smoke_ribbons: Array[Dictionary] = []
var _phoenix_flames: Array[MeshInstance3D] = []
var _mirror_shards_3d: Array[Dictionary] = []
var _alc_elixir_drops: Array[Dictionary] = []
var _bat_template: PackedScene = null
var _shard_template: PackedScene = null
var _mote_3d_pools: Array[Dictionary] = []
var _magnet_arcs_mesh: ImmediateMesh = null
var _magnet_arcs_inst: MeshInstance3D = null
var _gambler_dice_root: Node3D = null

# C4 & C5: Universal 5-Layer Rich Backgrounds + 2.5D Woodcut Overlays + Gambler Dice Rain
var _bg_layers_root: Node3D = null
var _bg_veil: MeshInstance3D = null
var _bg_rings: Array[Node3D] = []
var _bg_pillars: Array[Node3D] = []
var _bg_motes: Array[Dictionary] = []
var _bg_props: Array[Node3D] = []
var _gambler_rain_dice: Array[Dictionary] = []
var _c4_25d_overlays: Array[Node3D] = []

# D3: 10x Single-Draw-Call MultiMesh Swarms + Hero Wings/Spires/Climax Flash Light
var _d3_swarm_mm: MultiMeshInstance3D = null
var _d3_swarm_data: Array[Dictionary] = []
var _d3_swarm_mode: String = ""
var _d3_extra_nodes: Array[Node3D] = []
var _d3_impact_flash_light: OmniLight3D = null
var _d3_wing_left: Node3D = null
var _d3_wing_right: Node3D = null
var _mirror_surface_mat: ShaderMaterial = null
var _mirror_shard_surface_mat: ShaderMaterial = null


func _ready() -> void:
	_is_headless = DisplayServer.get_name() == "headless"
	_rng.randomize()
	_font_disp = LialoTheme.display_font()
	_font_body = LialoTheme.body_font()


func _exit_tree() -> void:
	cancel_and_restore("exit_tree")
	if is_instance_valid(_overlay):
		if _overlay.draw.is_connected(_draw_overlay):
			_overlay.draw.disconnect(_draw_overlay)
		_overlay.queue_redraw()
	if is_instance_valid(_vampire_eclipse_ring):
		_vampire_eclipse_ring = null


func set_reality_shift_controller(ctrl: TavernRealityShiftController) -> void:
	_reality_shift = ctrl


func set_cinematic_director(dir: CinematicDirectorScript) -> void:
	_cinematic_director = dir


func set_arena_shell(shell: Node3D) -> void:
	_arena_shell = shell


func get_cinematic_spec() -> Dictionary:
	if _active_cinematic_spec.is_empty():
		return CinematicDirectorScript.get_spec(_card_id)
	return _active_cinematic_spec.duplicate(true)


func cancel_and_restore(reason: String = "cancelled") -> void:
	_audio_cancelled = true
	if _cinematic_director != null:
		_cinematic_director.cancel_active(reason)
	if _reality_shift != null:
		_reality_shift.reset()
	if is_instance_valid(_arena_shell):
		BattleArenaEnvScript.clear_arena_takeover(_arena_shell)
	if is_instance_valid(_overlay):
		_overlay.queue_redraw()
	if _mode == "battle_fx" and pooled_mode:
		visible = false
		_playing = false
		set_process(false)


func stop(reason: String = "stopped") -> void:
	_playing = false
	cancel_and_restore(reason)


func get_audio_stage_state() -> Dictionary:
	var out := _audio_stage_fired.duplicate()
	out["cancelled"] = _audio_cancelled
	return out


func _reset_audio_stage_guards() -> void:
	_audio_stage_fired["cast"] = false
	_audio_stage_fired["shift"] = false
	_audio_stage_fired["impact"] = false
	_audio_stage_fired["tail"] = false


func set_language_cs(cs_enabled: bool) -> void:
	_is_cs = cs_enabled
	_lang_code = "cs" if cs_enabled else (LialoI18n.get_language() if LialoI18n.get_language() != "cs" else "en")


func set_language_code(lang: String) -> void:
	_lang_code = LialoI18n.normalize_language(lang)
	_is_cs = (_lang_code == "cs")


func setup_fpv_preview(cam: Camera3D, overlay_ctrl: Control, loop_enabled: bool = true, card_id: String = "SPEC_STORM") -> void:
	_mode = "fpv_preview"
	_with_stinger = true
	_card_id = card_id if CARD_META.has(card_id) else "SPEC_STORM"
	_card_slug = _card_id.replace("SPEC_", "").to_lower()
	_use_custom_studio_sfx = _with_stinger and _has_power_stem_sfx(_card_slug, "cast")
	var meta: Dictionary = CARD_META[_card_id]
	_accent = meta["accent"] as Color
	_cam = cam
	_overlay = overlay_ctrl
	_loop = loop_enabled
	_impact_pos = Vector3(0.0, 0.816, 0.0)
	_rival_pos = Vector3(0.0, 1.15, -1.16)
	_hand_pos = Vector3(0.0, 1.05, 0.72)

	if is_instance_valid(_overlay) and not _overlay.draw.is_connected(_draw_overlay):
		_overlay.draw.connect(_draw_overlay)

	_build_fpv_stage()
	_build_fx_rig()
	restart()


func _get_base_duration() -> float:
	if CinematicDirectorScript.has_spec(_card_id):
		var sp := CinematicDirectorScript.get_spec(_card_id)
		return float(sp.get("preview_duration", 6.0))
	if _card_id in ["SPEC_PHOENIX", "SPEC_CHRONOS", "SPEC_CROWN", "SPEC_MIRROR"]:
		return 6.30
	if _card_id in ["SPEC_VAMPIRE", "SPEC_STORM", "SPEC_HEX", "SPEC_JESTER", "SPEC_PLAGUE"]:
		return 6.10
	return 5.90


func _get_duration() -> float:
	if UiMotion.is_reduced_motion():
		return CinematicDirectorScript.compute_reduced_motion_duration()
	if _duration_override > 0.0:
		return _duration_override
	if _mode == "battle_fx":
		if CinematicDirectorScript.has_spec(_card_id):
			var sp := CinematicDirectorScript.get_spec(_card_id)
			return float(sp.get("duration", 1.85))
		if _card_id in ["SPEC_PHOENIX", "SPEC_CHRONOS", "SPEC_CROWN", "SPEC_MIRROR"]:
			return 2.05
		if _card_id in ["SPEC_VAMPIRE", "SPEC_STORM", "SPEC_HEX", "SPEC_JESTER", "SPEC_PLAGUE"] or _card_id.begins_with("SPEC_ERA_"):
			return 1.92
		return 1.75
	return _get_base_duration()


func get_active_duration() -> float:
	return _get_duration()


func set_duration_override(dur: float) -> void:
	_duration_override = dur


func set_external_clock(enabled: bool) -> void:
	_external_clock = enabled
	if enabled:
		set_process(false)


func sync_external_time(elapsed_sec: float) -> void:
	if not visible:
		return
	var dur := _get_duration()
	var clamped := clampf(elapsed_sec, 0.0, dur)
	var dt_ext := maxf(0.0, clamped - _t)
	_bolt_rebuild_acc += dt_ext
	_t = clamped
	_apply_animation_state(_t)
	if is_instance_valid(_overlay):
		_overlay.queue_redraw()


func setup_battle_fx(impact_pos: Vector3, rival_pos: Vector3, card_id: String = "SPEC_STORM", with_stinger: bool = false, cam_override: Camera3D = null, overlay_override: Control = null) -> void:
	_mode = "battle_fx"
	_with_stinger = with_stinger
	_card_id = card_id if CARD_META.has(card_id) else "SPEC_STORM"
	_card_slug = _card_id.replace("SPEC_", "").to_lower()
	_use_custom_studio_sfx = _with_stinger and _has_power_stem_sfx(_card_slug, "cast")
	var meta: Dictionary = CARD_META[_card_id]
	_accent = meta["accent"] as Color
	_loop = false
	var vp := get_viewport()
	_cam = cam_override if is_instance_valid(cam_override) else (vp.get_camera_3d() if vp != null else null)
	if is_instance_valid(_cam):
		var parent_3d := get_parent() as Node3D
		if _cam.is_inside_tree() and parent_3d != null:
			_cam_base_pos = parent_3d.to_local(_cam.global_position)
		else:
			_cam_base_pos = _cam.global_position if _cam.is_inside_tree() else _cam.position
		_cam_base_fov = _cam.fov
	_overlay = overlay_override
	if is_instance_valid(_overlay) and not _overlay.draw.is_connected(_draw_overlay):
		_overlay.draw.connect(_draw_overlay)
	_impact_pos = impact_pos
	_rival_pos = Vector3(rival_pos.x, minf(rival_pos.y, impact_pos.y + 0.16), rival_pos.z)
	_hand_pos = impact_pos + Vector3(0.0, 0.14, 0.66)
	_build_fx_rig()
	restart()


func recycle_for_battle_fx(impact_pos: Vector3, rival_pos: Vector3, with_stinger: bool = false) -> void:
	if not is_instance_valid(_fx_root) or _mode != "battle_fx":
		setup_battle_fx(impact_pos, rival_pos, _card_id, with_stinger)
		return
	_with_stinger = with_stinger
	_use_custom_studio_sfx = _with_stinger and _has_power_stem_sfx(_card_slug, "cast")
	_duration_override = -1.0
	_external_clock = false
	_mapped_t = 0.0
	_loop = false
	_impact_pos = impact_pos
	_rival_pos = Vector3(rival_pos.x, minf(rival_pos.y, impact_pos.y + 0.16), rival_pos.z)
	_hand_pos = impact_pos + Vector3(0.0, 0.14, 0.66)
	position = Vector3.ZERO
	scale = Vector3.ONE
	if is_instance_valid(_hero_card):
		_hero_card.position = _hand_pos
	if is_instance_valid(_rune_seal_root):
		_rune_seal_root.position = _impact_pos + Vector3(0.0, 0.014, 0.0)
	visible = true
	_playing = true
	set_process(true)
	restart()


static func clear_static_caches() -> void:
	_GLB_PACKED_CACHE.clear()
	_TEX_25D_CACHE.clear()


func set_playing(p: bool) -> void:
	_playing = p


func set_loop(l: bool) -> void:
	_loop = l


func set_speed(s: float) -> void:
	_speed = clampf(s, 0.1, 4.0)


func restart() -> void:
	_t = 0.0
	_mapped_t = 0.0
	_bolt_rebuild_acc = 0.0
	_beats_fired.clear()
	_audio_cancelled = false
	_reset_audio_stage_guards()
	_finished_emitted = false
	_active_cinematic_spec = CinematicDirectorScript.get_spec(_card_id)
	if _cinematic_director != null:
		_cinematic_director.begin_sequence(_card_id, _cam, _reality_shift, _arena_shell, _cam_base_look)
	_apply_animation_state(0.0)
	if is_instance_valid(_overlay):
		_overlay.queue_redraw()


func _apply_ink_outline(node: Node, thickness: float = 0.012, col: Color = Color(0.03, 0.02, 0.02, 1.0)) -> void:
	var out_mat := ShaderMaterial.new()
	out_mat.shader = OUTLINE_SHADER
	out_mat.set_shader_parameter("thickness", thickness)
	out_mat.set_shader_parameter("outline_color", col)
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var mat := mi.material_override as Material
			if mat == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
				var sm := mi.mesh.surface_get_material(0)
				if sm != null:
					mat = sm.duplicate()
					mi.material_override = mat
			if mat != null:
				mat.next_pass = out_mat
		for ch in cur.get_children():
			stack.append(ch)


func _load_glb_scene(res_path: String) -> Node3D:
	if _GLB_PACKED_CACHE.has(res_path):
		var cached_pk := _GLB_PACKED_CACHE[res_path] as PackedScene
		if cached_pk != null:
			var inst := cached_pk.instantiate()
			if inst is Node3D:
				return inst as Node3D
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed != null:
			_GLB_PACKED_CACHE[res_path] = packed
			var sc := packed.instantiate()
			if sc is Node3D:
				return sc as Node3D
	if FileAccess.file_exists(res_path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(res_path), st) == OK:
			var gen := doc.generate_scene(st)
			if gen is Node3D:
				var pk := PackedScene.new()
				if pk.pack(gen) == OK:
					_GLB_PACKED_CACHE[res_path] = pk
				return gen as Node3D
	return null


func _make_3d_hero_mat(
	tex_path: String,
	tint: Color,
	shadow_tint: Color,
	spec_str: float = 0.72,
	rim_str: float = 0.54,
	emission: Color = Color.BLACK,
	outline_thick: float = 0.0028,
	norm_path: String = "res://assets/textures/relics/relic_metal_normal.png"
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_HANDDRAWN
	mat.set_shader_parameter("albedo_tint", tint)
	mat.set_shader_parameter("shadow_tint", shadow_tint)
	mat.set_shader_parameter("highlight_tint", Color(1.0, 0.95, 0.84, 1.0))
	mat.set_shader_parameter("hatch_strength", 0.62)
	mat.set_shader_parameter("hatch_density", 46.0)
	mat.set_shader_parameter("specular_strength", spec_str)
	mat.set_shader_parameter("specular_size", 28.0)
	mat.set_shader_parameter("rim_strength", rim_str)
	mat.set_shader_parameter("ao_ink_strength", 0.78)
	mat.set_shader_parameter("emission_color", emission)
	var tx := Toon.tex(tex_path) if tex_path != "" else null
	if tx != null:
		mat.set_shader_parameter("albedo_tex", tx)
		mat.set_shader_parameter("use_texture", true)
	else:
		mat.set_shader_parameter("use_texture", false)
	var ntx := Toon.tex(norm_path) if norm_path != "" else null
	if ntx != null:
		mat.set_shader_parameter("normal_tex", ntx)
		mat.set_shader_parameter("use_normal_map", true)
		mat.set_shader_parameter("normal_strength", 0.55)
	if outline_thick > 0.0:
		var out := ShaderMaterial.new()
		out.shader = SHADER_HANDDRAWN_OUTLINE
		out.set_shader_parameter("thickness", outline_thick)
		out.set_shader_parameter("dist_scale", outline_thick * 1.8)
		out.set_shader_parameter("outline_color", Color(0.035, 0.022, 0.018, 1.0))
		mat.next_pass = out
	return mat


func _collect_hero_parts(node: Node, out_dict: Dictionary) -> void:
	if node is MeshInstance3D:
		out_dict[str(node.name)] = node
	for ch in node.get_children():
		_collect_hero_parts(ch, out_dict)


func _build_fpv_stage() -> void:
	if is_instance_valid(_stage_root):
		_stage_root.queue_free()
	_stage_root = Node3D.new()
	_stage_root.name = "FpvTavernStage"
	add_child(_stage_root)
	_reality_shift = TavernShiftScript.new()

	var we := WorldEnvironment.new()
	var wenv := Environment.new()
	wenv.background_mode = Environment.BG_COLOR
	wenv.background_color = Color(0.035, 0.028, 0.045)
	wenv.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	wenv.ambient_light_color = Color(0.22, 0.19, 0.24)
	wenv.ambient_light_energy = 0.85
	wenv.fog_enabled = true
	wenv.fog_light_color = Color(0.035, 0.030, 0.048)
	wenv.fog_density = 0.028
	we.environment = wenv
	_stage_root.add_child(we)
	_reality_shift.register_environment(wenv)

	var wood_mat := Toon.pbr(Color(0.32, 0.20, 0.12), WOOD_TEX, 0.65, 0.04, Vector2(2.6, 2.6))
	var tbl := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.42
	cyl.bottom_radius = 1.38
	cyl.height = 0.14
	cyl.radial_segments = 48
	tbl.mesh = cyl
	tbl.position = Vector3(0.0, 0.73, 0.0)
	tbl.material_override = wood_mat
	_stage_root.add_child(tbl)

	var brass_mat := Toon.pbr(Color(0.84, 0.64, 0.24), "", 0.28, 0.88)
	var inlay := MeshInstance3D.new()
	var t_inlay := TorusMesh.new()
	t_inlay.inner_radius = 1.24
	t_inlay.outer_radius = 1.27
	t_inlay.rings = 48
	t_inlay.ring_segments = 12
	inlay.mesh = t_inlay
	inlay.position = Vector3(0.0, 0.802, 0.0)
	inlay.material_override = brass_mat
	_stage_root.add_child(inlay)

	var disc_ring := MeshInstance3D.new()
	var t_disc := TorusMesh.new()
	t_disc.inner_radius = 0.34
	t_disc.outer_radius = 0.36
	t_disc.rings = 36
	t_disc.ring_segments = 8
	disc_ring.mesh = t_disc
	disc_ring.position = Vector3(0.0, 0.803, 0.0)
	disc_ring.material_override = brass_mat
	_stage_root.add_child(disc_ring)

	# 3-Wall Dark Carved Stone Tavern Alcove powered by TavernRealityShiftController (no blank void background!)
	var wall_shift_mat := ShaderMaterial.new()
	wall_shift_mat.shader = SHADER_WALL_SHIFT
	wall_shift_mat.set_shader_parameter("overlay_only", false)
	var stex := Toon.tex("res://assets/table/stone_floor.png")
	if stex != null:
		wall_shift_mat.set_shader_parameter("stone_tex", stex)
		wall_shift_mat.set_shader_parameter("use_stone_tex", true)
	var snorm := Toon.tex("res://assets/textures/tavern/tavern_stone_normal.png")
	if snorm != null:
		wall_shift_mat.set_shader_parameter("stone_normal_tex", snorm)
		wall_shift_mat.set_shader_parameter("use_stone_normal", true)
	wall_shift_mat.set_shader_parameter("base_stone_tint", Color(0.24, 0.22, 0.24, 1.0))
	_reality_shift.register_wall_material(wall_shift_mat)

	for wspec in [
		{"pos": Vector3(0.0, 1.90, -2.55), "rot": Vector3.ZERO, "sz": Vector3(8.8, 5.2, 0.18)},
		{"pos": Vector3(-3.35, 1.90, 0.25), "rot": Vector3(0.0, 68.0, 0.0), "sz": Vector3(7.6, 5.2, 0.18)},
		{"pos": Vector3(3.35, 1.90, 0.25), "rot": Vector3(0.0, -68.0, 0.0), "sz": Vector3(7.6, 5.2, 0.18)},
	]:
		var wall := MeshInstance3D.new()
		var w_box := BoxMesh.new()
		w_box.size = wspec["sz"]
		wall.mesh = w_box
		wall.position = wspec["pos"]
		wall.rotation_degrees = wspec["rot"]
		wall.material_override = wall_shift_mat
		_stage_root.add_child(wall)

	_warm_light = OmniLight3D.new()
	_warm_light.position = Vector3(-0.95, 1.45, 0.25)
	_warm_light.light_color = Color(1.0, 0.72, 0.36)
	_warm_light.light_energy = 2.4
	_warm_light.omni_range = 6.0
	_stage_root.add_child(_warm_light)
	_reality_shift.register_tavern_light(_warm_light)

	var win_flash := OmniLight3D.new()
	win_flash.position = Vector3(1.15, 2.05, -2.10)
	win_flash.light_color = Color(0.45, 0.72, 1.0)
	win_flash.light_energy = 0.65
	win_flash.omni_range = 6.5
	_stage_root.add_child(win_flash)
	_reality_shift.register_window_flash_light(win_flash)

	_fx_light = OmniLight3D.new()
	_fx_light.position = Vector3(0.0, 1.95, -0.10)
	_fx_light.light_color = _accent
	_fx_light.light_energy = 0.0
	_fx_light.omni_range = 6.5
	_stage_root.add_child(_fx_light)

	_rival_root = Node3D.new()
	_rival_root.name = "FpvRival"
	_rival_root.position = _rival_base_pos
	_stage_root.add_child(_rival_root)

	var loaded_opp := false
	_rival_eye_mats.clear()
	if not _is_headless and ResourceLoader.exists(OPP_MODEL_PATH):
		var packed := load(OPP_MODEL_PATH) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			if inst is Node3D:
				var opp_nd := inst as Node3D
				opp_nd.scale = Vector3.ONE * 0.72
				opp_nd.position = Vector3(0.0, -0.04, 0.0)
				_apply_ink_outline(opp_nd, 0.012)
				_rival_root.add_child(opp_nd)
				loaded_opp = true
	if not loaded_opp:
		_build_fallback_rival(_rival_root)

	var opp_fan := Node3D.new()
	opp_fan.position = Vector3(0.0, 0.34, 0.26)
	_rival_root.add_child(opp_fan)
	for oi in range(5):
		var om := _create_card_quad_node(CARD_BACK_TEX, CARD_BACK_TEX, Color(0.75, 0.58, 0.26), Vector2(0.11, 0.16))
		var o_off := float(oi) - 2.0
		om.position = Vector3(o_off * 0.046, -absf(o_off) * 0.006, -float(oi) * 0.002)
		om.rotation_degrees = Vector3(14.0, 0.0, -o_off * 6.0)
		opp_fan.add_child(om)

	_hand_fan_root = Node3D.new()
	_hand_fan_root.name = "PlayerHandFanPreview"
	_hand_fan_root.position = Vector3(0.0, 1.00, 0.78)
	_stage_root.add_child(_hand_fan_root)
	var hand_cards := ["res://assets/cards/CERVEN_7.png", "res://assets/cards/ZELEN_H.png", "res://assets/cards/ZALUD_K.png", "res://assets/cards/GULA_E.png"]
	for hi in range(hand_cards.size()):
		var h_off := float(hi) - 1.5
		var hc := _create_card_quad_node(hand_cards[hi], CARD_BACK_TEX, Color(0.84, 0.68, 0.30), Vector2(0.14, 0.20))
		hc.position = Vector3(h_off * 0.11, -absf(h_off) * 0.012 - 0.04, absf(h_off) * 0.015)
		hc.rotation_degrees = Vector3(-42.0, 0.0, -h_off * 8.0)
		_hand_fan_root.add_child(hc)


func _build_fallback_rival(parent_nd: Node3D) -> void:
	var cloak_mat := Toon.pbr(Color(0.14, 0.12, 0.16), "", 0.78, 0.08)
	var trim_mat := Toon.pbr(Color(0.76, 0.56, 0.20), "", 0.32, 0.85)
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.30
	tm.height = 0.52
	torso.mesh = tm
	torso.position = Vector3(0.0, 0.26, 0.0)
	torso.material_override = cloak_mat
	parent_nd.add_child(torso)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.14
	hm.height = 0.28
	head.mesh = hm
	head.position = Vector3(0.0, 0.62, 0.02)
	head.material_override = cloak_mat
	parent_nd.add_child(head)

	for side in [-1.0, 1.0]:
		var pauldron := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.10
		pm.height = 0.14
		pauldron.mesh = pm
		pauldron.position = Vector3(side * 0.24, 0.44, 0.02)
		pauldron.material_override = trim_mat
		parent_nd.add_child(pauldron)

		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.018
		em.height = 0.032
		eye.mesh = em
		eye.position = Vector3(side * 0.046, 0.62, 0.145)
		var e_mat := StandardMaterial3D.new()
		e_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		e_mat.albedo_color = Color(0.95, 0.72, 0.32)
		eye.material_override = e_mat
		parent_nd.add_child(eye)
		_rival_eye_mats.append(e_mat)
	_apply_ink_outline(parent_nd, 0.014)


func _create_card_quad_node(front_path: String, back_path: String, rim_col: Color, card_sz: Vector2) -> Node3D:
	var card_root := Node3D.new()
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(card_sz.x, card_sz.y, 0.008)
	body.mesh = bm
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = rim_col * 0.35
	rim_mat.emission_enabled = true
	rim_mat.emission = rim_col
	rim_mat.emission_energy_multiplier = 0.9
	body.material_override = rim_mat
	_apply_ink_outline(body, 0.009)
	card_root.add_child(body)

	var front_tex: Texture2D = Toon.tex(front_path)
	var back_tex: Texture2D = Toon.tex(back_path)

	var f_quad := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = card_sz
	f_quad.mesh = fq
	f_quad.position = Vector3(0.0, 0.0, 0.005)
	var f_mat := StandardMaterial3D.new()
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if front_tex != null:
		f_mat.albedo_texture = front_tex
	else:
		f_mat.albedo_color = rim_col
	f_quad.material_override = f_mat
	card_root.add_child(f_quad)

	var b_quad := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = card_sz
	b_quad.mesh = bq
	b_quad.position = Vector3(0.0, 0.0, -0.005)
	b_quad.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	var b_mat := StandardMaterial3D.new()
	b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if back_tex != null:
		b_mat.albedo_texture = back_tex
	else:
		b_mat.albedo_color = Color(0.18, 0.14, 0.10)
	b_quad.material_override = b_mat
	card_root.add_child(b_quad)

	return card_root


func _load_tex_25d(path: String) -> Texture2D:
	if _TEX_25D_CACHE.has(path):
		var cached_t := _TEX_25D_CACHE[path] as Texture2D
		if cached_t != null:
			return cached_t
	var t := Toon.tex(path)
	if t != null:
		_TEX_25D_CACHE[path] = t
		return t
	var abs_p := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			var itex := ImageTexture.create_from_image(img)
			_TEX_25D_CACHE[path] = itex
			return itex
	return null


func _make_25d_diorama(tex_path: String, w: float, h: float, glow_col: Color, tint_col: Color, out_mats: Dictionary, anim_mode: int = -1) -> Node3D:
	var root := Node3D.new()
	var tex := _load_tex_25d(tex_path)
	if tex != null and tex.get_size().y > 1.0:
		var aspect := tex.get_size().x / tex.get_size().y
		w = h * aspect

	var front_mat := ShaderMaterial.new()
	var shadow_mat := ShaderMaterial.new()
	if anim_mode >= 0:
		front_mat.shader = SHADER_LIVING_25D
		front_mat.set_shader_parameter("albedo_tex", tex)
		front_mat.set_shader_parameter("tint_col", tint_col)
		front_mat.set_shader_parameter("glow_col", glow_col)
		front_mat.set_shader_parameter("anim_mode", anim_mode)
		front_mat.set_shader_parameter("time_sec", 0.0)
		front_mat.set_shader_parameter("rune_glow", 2.0)
		front_mat.set_shader_parameter("sheen_pos", -0.5)
		front_mat.set_shader_parameter("opacity", 1.0)

		shadow_mat.shader = SHADER_LIVING_25D
		shadow_mat.set_shader_parameter("albedo_tex", tex)
		shadow_mat.set_shader_parameter("tint_col", Color(0.05, 0.04, 0.05, 0.88))
		shadow_mat.set_shader_parameter("glow_col", Color(0.03, 0.02, 0.03, 1.0))
		shadow_mat.set_shader_parameter("anim_mode", anim_mode if anim_mode in [2, 4, 8, 9, 10] else 99)
		shadow_mat.set_shader_parameter("time_sec", 0.0)
		shadow_mat.set_shader_parameter("rune_glow", 0.0)
		shadow_mat.set_shader_parameter("sheen_strength", 0.0)
		shadow_mat.set_shader_parameter("opacity", 0.85)
	else:
		front_mat.shader = SHADER_BLADE
		front_mat.set_shader_parameter("blade_tex", tex)
		front_mat.set_shader_parameter("tint_col", tint_col)
		front_mat.set_shader_parameter("glow_col", glow_col)
		front_mat.set_shader_parameter("rune_glow", 2.0)
		front_mat.set_shader_parameter("sheen_pos", -0.5)
		front_mat.set_shader_parameter("opacity", 1.0)

		shadow_mat.shader = SHADER_BLADE
		shadow_mat.set_shader_parameter("blade_tex", tex)
		shadow_mat.set_shader_parameter("tint_col", Color(0.05, 0.04, 0.05, 0.88))
		shadow_mat.set_shader_parameter("glow_col", Color(0.03, 0.02, 0.03, 1.0))
		shadow_mat.set_shader_parameter("rune_glow", 0.0)
		shadow_mat.set_shader_parameter("sheen_strength", 0.0)
		shadow_mat.set_shader_parameter("opacity", 0.85)

	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	if anim_mode in [2, 4, 8, 9, 10]:
		qm.subdivide_width = 14
		qm.subdivide_depth = 8

	var front_mi := MeshInstance3D.new()
	front_mi.mesh = qm
	front_mi.material_override = front_mat
	front_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	front_mi.sorting_offset = 0.14
	root.add_child(front_mi)

	var shadow_mi := MeshInstance3D.new()
	shadow_mi.mesh = qm
	shadow_mi.position = Vector3(0.014, -0.012, -0.026)
	shadow_mi.material_override = shadow_mat
	shadow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow_mi.sorting_offset = 0.08
	root.add_child(shadow_mi)

	out_mats["front"] = front_mat
	out_mats["shadow"] = shadow_mat
	return root


func _make_25d_particle_quad(tex_path: String, sz: Vector2, glow_col: Color, tint_col: Color, anim_mode: int = 99, phase: float = 0.0, sort_idx: int = 4) -> Dictionary:
	var tex := _load_tex_25d(tex_path)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_LIVING_25D
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("tint_col", tint_col)
	mat.set_shader_parameter("glow_col", glow_col)
	mat.set_shader_parameter("anim_mode", anim_mode)
	mat.set_shader_parameter("sheen_pos", phase)
	mat.set_shader_parameter("time_sec", 0.0)
	mat.set_shader_parameter("rune_glow", 1.9)
	mat.set_shader_parameter("opacity", 1.0)

	var qm := QuadMesh.new()
	qm.size = sz
	if anim_mode == 4:
		qm.subdivide_width = 12
		qm.subdivide_depth = 4

	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.sorting_offset = float(sort_idx) * 0.04
	return {"node": mi, "mat": mat}


func _make_cel_quad(tex_path: String, grid: Vector2, w: float, h: float, glow_col: Color, tint_col: Color, glow_str: float, boil_seed: float, sort_idx: int) -> Dictionary:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_CEL
	mat.set_shader_parameter("sprite_sheet", _load_tex_25d(tex_path))
	mat.set_shader_parameter("grid_size", grid)
	mat.set_shader_parameter("frame_index", 0.0)
	mat.set_shader_parameter("tint_col", tint_col)
	mat.set_shader_parameter("glow_col", glow_col)
	mat.set_shader_parameter("glow_strength", glow_str)
	mat.set_shader_parameter("royal_shift", 0.0)
	mat.set_shader_parameter("boil_seed", boil_seed)
	mat.set_shader_parameter("opacity", 1.0)

	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	mi.mesh = qm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.sorting_offset = float(sort_idx) * 0.04
	return {"node": mi, "mat": mat}


func _attach_cel_slashes(col_a: Color, tint_a: Color, col_b: Color, tint_b: Color, royal_shift: float = 0.0) -> void:
	var sa := _make_cel_quad(TEX_SLASH_SHEET, Vector2(6.0, 4.0), 1.05, 1.05, col_a, tint_a, 2.45, 3.1, 4)
	_cel_slash_a = sa["node"] as MeshInstance3D
	_cel_slash_a_mat = sa["mat"] as ShaderMaterial
	_cel_slash_a_mat.set_shader_parameter("royal_shift", royal_shift)
	_cel_slash_a.position = _impact_pos + Vector3(0.0, 0.04, 0.06)
	_cel_slash_a.rotation_degrees = Vector3(-84.0, 30.0, -14.0)
	_cel_slash_a.visible = false
	_fx_root.add_child(_cel_slash_a)

	var sb := _make_cel_quad(TEX_SLASH_SHEET, Vector2(6.0, 4.0), 0.96, 0.96, col_b, tint_b, 2.25, 6.7, 5)
	_cel_slash_b = sb["node"] as MeshInstance3D
	_cel_slash_b_mat = sb["mat"] as ShaderMaterial
	_cel_slash_b_mat.set_shader_parameter("flip_x", 1.0)
	_cel_slash_b_mat.set_shader_parameter("royal_shift", royal_shift)
	_cel_slash_b.position = _impact_pos + Vector3(0.0, 0.05, 0.08)
	_cel_slash_b.rotation_degrees = Vector3(-82.0, -34.0, 16.0)
	_cel_slash_b.visible = false
	_fx_root.add_child(_cel_slash_b)


func _spawn_glb_motes(parent_nd: Node3D, glb_path: String, count: int, mat: Material, pattern: String, base_scale: float = 1.0) -> void:
	var tmpl: PackedScene = _GLB_PACKED_CACHE.get(glb_path, null) as PackedScene
	if tmpl == null and ResourceLoader.exists(glb_path):
		tmpl = load(glb_path) as PackedScene
		if tmpl != null:
			_GLB_PACKED_CACHE[glb_path] = tmpl
	for i in range(count):
		var nd := tmpl.instantiate() as Node3D if tmpl != null else _load_glb_scene(glb_path)
		if nd == null:
			continue
		if mat != null:
			var parts := {}
			_collect_hero_parts(nd, parts)
			for nm in parts.keys():
				(parts[nm] as MeshInstance3D).material_override = mat
		nd.visible = false
		parent_nd.add_child(nd)
		_mote_3d_pools.append({
			"node": nd,
			"pattern": pattern,
			"base_scale": base_scale * _rng.randf_range(0.82, 1.24),
			"angle": float(i) * (TAU / float(maxi(1, count))) + _rng.randf_range(-0.18, 0.18),
			"rad": _rng.randf_range(0.18, 0.72),
			"spd": _rng.randf_range(0.75, 1.55),
			"phase": _rng.randf(),
		})


func _build_fx_rig() -> void:
	if is_instance_valid(_fx_root):
		_fx_root.queue_free()
	_fx_root = Node3D.new()
	_fx_root.name = "PowerCardFxRig_" + _card_id
	add_child(_fx_root)
	_hero_25d_root = null
	_hero_25d_mat = null
	_hero_25d_shadow_mat = null
	_extra_25d_mats.clear()
	_vampire_eclipse_ring = null
	_vampire_eclipse_mat = null
	_vampire_eclipse_shadow_mat = null
	_cel_slash_a = null
	_cel_slash_a_mat = null
	_cel_slash_b = null
	_cel_slash_b_mat = null
	_alc_mist_rings.clear()
	_hero_3d_root = null
	_hero_3d_parts.clear()
	_fluid_mat = null
	_wind_plume_mat = null
	_vamp_drops.clear()
	_storm_smoke_ribbons.clear()
	_phoenix_flames.clear()
	_mirror_shards_3d.clear()
	_alc_elixir_drops.clear()
	_mote_3d_pools.clear()
	_magnet_arcs_mesh = null
	_magnet_arcs_inst = null
	_gambler_dice_root = null

	var meta: Dictionary = CARD_META[_card_id]
	var tex_path: String = str(meta["tex"])

	# Shared Hero 3D Card + Ink-Outlined Orbit Rings
	_hero_card = _create_card_quad_node(tex_path, CARD_BACK_TEX, _accent, Vector2(0.22, 0.32))
	_hero_card.position = _hand_pos
	_fx_root.add_child(_hero_card)

	_card_orbit_rings.clear()
	for ri in range(2):
		var orb := MeshInstance3D.new()
		var om := TorusMesh.new()
		om.inner_radius = 0.19 + float(ri) * 0.042
		om.outer_radius = 0.208 + float(ri) * 0.042
		om.rings = 32
		om.ring_segments = 8
		orb.mesh = om
		var omat := StandardMaterial3D.new()
		omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		omat.albedo_color = Color(_accent.r, _accent.g, _accent.b, 0.88)
		orb.material_override = omat
		_apply_ink_outline(orb, 0.010)
		orb.rotation_degrees = Vector3(65.0 if ri == 0 else -58.0, float(ri) * 45.0, 22.0)
		_hero_card.add_child(orb)
		_card_orbit_rings.append(orb)

	# Shared Hand-Drawn 2.5D Table Sigil & Swirl Mist Seal (replaces flat vector spokes/torus!)
	_rune_seal_root = Node3D.new()
	_rune_seal_root.position = _impact_pos + Vector3(0.0, 0.014, 0.0)
	_fx_root.add_child(_rune_seal_root)

	_rune_seal_mat = StandardMaterial3D.new()
	_rune_seal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rune_seal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rune_seal_mat.albedo_color = Color(_accent.r, _accent.g, _accent.b, 0.0)

	var sigil_cfg := _make_cel_quad(TEX_IMPACT_SHEET, Vector2(4.0, 4.0), 1.18, 1.18, _accent.lightened(0.15), Color(0.98, 0.99, 1.0, 1.0), 2.15, 2.7, 1)
	_seal_cel_outer = sigil_cfg["node"] as MeshInstance3D
	_seal_cel_outer_mat = sigil_cfg["mat"] as ShaderMaterial
	_seal_cel_outer.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_rune_seal_root.add_child(_seal_cel_outer)

	var mist_cfg := _make_cel_quad(TEX_MIST_SHEET, Vector2(4.0, 4.0), 1.38, 1.38, _accent, Color(_accent.r, _accent.g, _accent.b, 0.72), 0.95, 5.1, 0)
	_seal_cel_mist = mist_cfg["node"] as MeshInstance3D
	_seal_cel_mist_mat = mist_cfg["mat"] as ShaderMaterial
	_seal_cel_mist_mat.set_shader_parameter("loop_sheet", 1.0)
	_seal_cel_mist_mat.set_shader_parameter("blend_next", 0.55)
	_seal_cel_mist.position = Vector3(0.0, 0.005, 0.0)
	_seal_cel_mist.rotation_degrees = Vector3(-90.0, 18.0, 0.0)
	_rune_seal_root.add_child(_seal_cel_mist)

	_shock_rings.clear()
	for si in range(3):
		var sr := MeshInstance3D.new()
		var srm := TorusMesh.new()
		srm.inner_radius = 0.24
		srm.outer_radius = 0.30
		srm.rings = 40
		srm.ring_segments = 8
		sr.mesh = srm
		sr.position = _impact_pos + Vector3(0.0, 0.018 + float(si) * 0.004, 0.0)
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(_accent.r, _accent.g, _accent.b, 0.0)
		sr.material_override = smat
		_apply_ink_outline(sr, 0.010)
		_fx_root.add_child(sr)
		_shock_rings.append({"node": sr, "mat": smat})

	_build_rich_card_background(_card_id)

	match _card_id:
		"SPEC_STORM":
			_build_storm_specific_rig(tex_path)
		"SPEC_VAMPIRE":
			_build_vampire_specific_rig()
		"SPEC_PHOENIX":
			_build_phoenix_specific_rig()
		"SPEC_CHRONOS":
			_build_chronos_specific_rig()
		_:
			_build_hybrid_power_rig(_card_id, tex_path)

	_build_d3_spectacle_swarm(_card_id)


func _build_storm_specific_rig(tex_path: String) -> void:
	_vortex_root = Node3D.new()
	_vortex_root.position = _impact_pos + Vector3(0.0, 0.96, 0.0)
	_fx_root.add_child(_vortex_root)

	# Hand-Drawn Cel Mist & Carved Sigil Storm Vortex Overhead (replaces flat TorusMesh rings)
	_vortex_layers.clear()
	for vi in range(3):
		var use_sig := (vi == 1)
		var v_cfg := _make_cel_quad(
			TEX_IMPACT_SHEET if use_sig else TEX_MIST_SHEET,
			Vector2(4.0, 4.0),
			0.98 - float(vi) * 0.18,
			0.98 - float(vi) * 0.18,
			Color(0.32, 0.94, 1.0, 1.0),
			Color(0.75, 0.96, 1.0, 0.88 if not use_sig else 0.96),
			2.1 if use_sig else 1.15,
			3.3 + float(vi) * 2.1,
			2 + vi
		)
		var vr := v_cfg["node"] as MeshInstance3D
		var vmat := v_cfg["mat"] as ShaderMaterial
		vmat.set_shader_parameter("loop_sheet", 1.0)
		vmat.set_shader_parameter("blend_next", 0.55)
		vr.position = Vector3(0.0, float(vi) * -0.04, 0.0)
		vr.rotation_degrees = Vector3(-90.0, float(vi) * 35.0, 0.0)
		vr.set_meta("cel_mat", vmat)
		_vortex_root.add_child(vr)
		_vortex_layers.append(vr)

	# True Sculpted 3D Storm Spear Hero (clean blade/shaft/guard + live wind-whipping WindPlumeTassel!)
	_hero_25d_root = null
	_hero_25d_mat = null
	_hero_25d_shadow_mat = null
	_hero_3d_root = _load_glb_scene(GLB_STORM_SPEAR)
	if _hero_3d_root != null:
		_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
		var blade_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/storm_steel_ink.png", Color(0.86, 0.96, 1.0), Color(0.08, 0.14, 0.24), 0.92, 0.72, Color(0.10, 0.34, 0.52), 0.0024)
		var shaft_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/dark_ash_wood_ink.png", Color(0.92, 0.88, 0.84), Color(0.10, 0.08, 0.12), 0.28, 0.38, Color.BLACK, 0.0024, "res://assets/textures/relics/relic_wood_normal.png")
		var guard_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(0.98, 0.92, 0.78), Color(0.18, 0.14, 0.10), 0.84, 0.65, Color(0.08, 0.22, 0.34), 0.0024)
		_wind_plume_mat = ShaderMaterial.new()
		_wind_plume_mat.shader = SHADER_WIND_PLUME
		_wind_plume_mat.set_shader_parameter("base_color", Color(0.18, 0.68, 0.96, 1.0))
		_wind_plume_mat.set_shader_parameter("tip_color", Color(0.88, 0.98, 1.0, 1.0))
		_wind_plume_mat.set_shader_parameter("wind_strength", 0.135)
		_wind_plume_mat.set_shader_parameter("wind_freq", 13.5)
		_wind_plume_mat.set_shader_parameter("emission_boost", 0.95)
		for nm in _hero_3d_parts.keys():
			var mi := _hero_3d_parts[nm] as MeshInstance3D
			if nm == "SpearBlade":
				mi.material_override = blade_mat
			elif nm == "SpearShaft":
				mi.material_override = shaft_mat
			elif nm == "RuneGuard":
				mi.material_override = guard_mat
			elif nm == "WindPlumeTassel":
				mi.material_override = _wind_plume_mat
		_hero_3d_root.position = _impact_pos + Vector3(0.0, 0.48, -0.06)
		_hero_3d_root.visible = false
		_fx_root.add_child(_hero_3d_root)

	# 8 Dynamic Swirling 3D Storm-Smoke Mist Spirals wrapping around spear shaft
	for rbi in range(8):
		var m_cfg := _make_cel_quad(
			TEX_MIST_SHEET,
			Vector2(4.0, 4.0),
			0.38,
			0.74,
			Color(0.38, 0.94, 1.0, 1.0),
			Color(0.84, 0.98, 1.0, 0.66),
			1.55,
			2.1 + float(rbi) * 1.7,
			5
		)
		var rib := m_cfg["node"] as MeshInstance3D
		var rmat := m_cfg["mat"] as ShaderMaterial
		rmat.set_shader_parameter("loop_sheet", 1.0)
		rmat.set_shader_parameter("blend_next", 0.55)
		rmat.set_shader_parameter("opacity", 0.0)
		rib.visible = false
		_fx_root.add_child(rib)
		_storm_smoke_ribbons.append({
			"node": rib,
			"mat": rmat,
			"angle": float(rbi) * (TAU / 8.0),
			"rad": 0.14 + float(rbi % 2) * 0.08,
			"spd": 2.6 + float(rbi % 3) * 0.70,
		})

	var sa := _make_cel_quad(TEX_SLASH_SHEET, Vector2(6.0, 4.0), 1.05, 1.05, Color(0.28, 0.94, 1.0, 1.0), Color(0.84, 0.98, 1.0, 1.0), 2.55, 3.3, 4)
	_cel_slash_a = sa["node"] as MeshInstance3D
	_cel_slash_a_mat = sa["mat"] as ShaderMaterial
	_cel_slash_a_mat.set_shader_parameter("royal_shift", 0.0)
	_cel_slash_a.position = _impact_pos + Vector3(0.0, 0.04, 0.06)
	_cel_slash_a.rotation_degrees = Vector3(-84.0, 26.0, -14.0)
	_cel_slash_a.visible = false
	_fx_root.add_child(_cel_slash_a)

	var sb := _make_cel_quad(TEX_SLASH_SHEET, Vector2(6.0, 4.0), 0.96, 0.96, Color(0.42, 0.96, 1.0, 1.0), Color(0.88, 0.99, 1.0, 1.0), 2.35, 7.9, 5)
	_cel_slash_b = sb["node"] as MeshInstance3D
	_cel_slash_b_mat = sb["mat"] as ShaderMaterial
	_cel_slash_b_mat.set_shader_parameter("flip_x", 1.0)
	_cel_slash_b_mat.set_shader_parameter("royal_shift", 0.0)
	_cel_slash_b.position = _impact_pos + Vector3(0.0, 0.05, 0.08)
	_cel_slash_b.rotation_degrees = Vector3(-82.0, -32.0, 16.0)
	_cel_slash_b.visible = false
	_fx_root.add_child(_cel_slash_b)

	_pillar_root = null
	_pillar_core_mat = null
	_pillar_sheath_mat = null

	_bolts_mesh = ImmediateMesh.new()
	_bolts_mesh_inst = MeshInstance3D.new()
	_bolts_mesh_inst.mesh = _bolts_mesh
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.vertex_color_use_as_albedo = true
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bolts_mesh_inst.material_override = bmat
	_fx_root.add_child(_bolts_mesh_inst)

	# 32 Hand-Drawn 2.5D Storm Lightning Shards & Ink Sparks (replaces flat BoxMesh vectors!)
	_sparks.clear()
	for spi in range(32):
		var use_bolt_tex := (spi % 2 == 0)
		var nd: MeshInstance3D
		var spmat: ShaderMaterial
		if use_bolt_tex:
			var sc := _make_25d_particle_quad(TEX_STORM_SPARK_25D, Vector2(0.14, 0.14), Color(0.32, 0.94, 1.0, 1.0), Color(0.95, 0.99, 1.0, 1.0), 1, float(spi) * 0.25, 6)
			nd = sc["node"] as MeshInstance3D
			spmat = sc["mat"] as ShaderMaterial
		else:
			var ic := _make_cel_quad(TEX_INK_SPARKS_SHEET, Vector2(4.0, 4.0), 0.16, 0.16, Color(0.32, 0.95, 1.0, 1.0), Color(0.85, 0.98, 1.0, 1.0), 2.35, 1.4 + float(spi) * 0.5, 6)
			nd = ic["node"] as MeshInstance3D
			spmat = ic["mat"] as ShaderMaterial
			spmat.set_shader_parameter("frame_index", float((spi % 6) + 6))
			spmat.set_shader_parameter("loop_sheet", 1.0)
		nd.visible = false
		_fx_root.add_child(nd)
		_sparks.append({
			"node": nd,
			"mat": spmat,
			"is_cel": not use_bolt_tex,
			"angle": float(spi) * (TAU / 32.0) + _rng.randf_range(-0.2, 0.2),
			"rad": _rng.randf_range(0.18, 0.78),
			"spd": _rng.randf_range(0.75, 1.85),
			"phase": _rng.randf(),
		})

	_curse_cards.clear()
	for ci in range(3):
		var cnode := _create_card_quad_node(tex_path, CARD_BACK_TEX, _accent, Vector2(0.14, 0.20))
		cnode.visible = false
		_fx_root.add_child(cnode)
		_curse_cards.append({
			"node": cnode,
			"delay": 2.60 + float(ci) * 0.18,
			"arc_x": (float(ci) - 1.0) * 0.36,
		})


func _build_vampire_specific_rig() -> void:
	# True Sculpted 3D Gothic Blood Chalice + Independent 3D Eclipse Ring + Dynamic Sloshing Blood + Falling 3D Droplets
	_vampire_eclipse_ring = null
	_vampire_eclipse_mat = null
	_vampire_eclipse_shadow_mat = null
	_hero_25d_root = null
	_hero_25d_mat = null
	_hero_25d_shadow_mat = null

	_hero_3d_root = _load_glb_scene(GLB_VAMPIRE_CHALICE)
	if _hero_3d_root != null:
		_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
		var chal_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/chalice_obsidian_ink.png", Color(1.06, 0.90, 0.90), Color(0.14, 0.04, 0.06), 0.92, 0.68, Color(0.08, 0.02, 0.03), 0.0026)
		var fil_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.06, 0.88, 0.42), Color(0.24, 0.14, 0.04), 0.90, 0.68, Color(0.14, 0.09, 0.01), 0.0024)
		var ruby_mat := _make_3d_hero_mat("res://assets/textures/relics/blood_wine_ink.png", Color(1.0, 0.24, 0.30), Color(0.28, 0.02, 0.04), 0.96, 0.82, Color(0.95, 0.12, 0.18), 0.0018)
		var halo_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/chalice_obsidian_ink.png", Color(0.96, 0.18, 0.26), Color(0.24, 0.02, 0.05), 0.65, 0.85, Color(0.92, 0.10, 0.18), 0.0024)
		_fluid_mat = ShaderMaterial.new()
		_fluid_mat.shader = SHADER_FLUID_3D
		_fluid_mat.set_shader_parameter("meniscus_radius", 0.20)
		_fluid_mat.set_shader_parameter("slosh_amp", 0.030)
		_fluid_mat.set_shader_parameter("slosh_freq", 8.6)
		_fluid_mat.set_shader_parameter("base_color", Color(0.76, 0.04, 0.09, 1.0))
		_fluid_mat.set_shader_parameter("deep_color", Color(0.18, 0.01, 0.02, 1.0))
		_fluid_mat.set_shader_parameter("rim_glow", Color(1.0, 0.22, 0.28, 1.0))
		for nm in _hero_3d_parts.keys():
			var mi := _hero_3d_parts[nm] as MeshInstance3D
			if nm == "ChaliceBody":
				mi.material_override = chal_mat
			elif nm == "GildedFiligree":
				mi.material_override = fil_mat
			elif nm == "RubyGems":
				mi.material_override = ruby_mat
			elif nm == "EclipseHaloRing":
				mi.material_override = halo_mat
				mi.position = Vector3(0.0, 0.42, -0.20)
				_vampire_eclipse_ring = mi
			elif nm == "LiquidBloodSurface":
				mi.material_override = _fluid_mat
		_hero_3d_root.position = _impact_pos + Vector3(0.0, 0.08, -0.14)
		_hero_3d_root.visible = false
		_fx_root.add_child(_hero_3d_root)

	# 26 Physically Reactive Gravity-Arcing Sculpted 3D Blood Droplets spilling from sloshing chalice rim
	var drop_tmpl: PackedScene = load(GLB_LIQUID_DROP) as PackedScene if ResourceLoader.exists(GLB_LIQUID_DROP) else null
	var drop_mat := _make_3d_hero_mat("res://assets/textures/relics/blood_wine_ink.png", Color(0.94, 0.06, 0.12), Color(0.22, 0.01, 0.03), 0.96, 0.86, Color(0.58, 0.04, 0.08), 0.0014)
	for di in range(26):
		var dm := drop_tmpl.instantiate() as Node3D if drop_tmpl != null else _load_glb_scene(GLB_LIQUID_DROP)
		if dm != null:
			var dparts := {}
			_collect_hero_parts(dm, dparts)
			for dnm in dparts.keys():
				(dparts[dnm] as MeshInstance3D).material_override = drop_mat
			dm.visible = false
			_fx_root.add_child(dm)
			_vamp_drops.append({
				"node": dm,
				"angle": float(di) * (TAU / 26.0) + _rng.randf_range(-0.18, 0.18),
				"phase": _rng.randf(),
				"spd": _rng.randf_range(0.95, 1.55),
				"out_vel": _rng.randf_range(0.15, 0.36),
			})

	# Layer 3: 10 Independent Articulated 3D Gothic Bats with Flapping BatWingL / BatWingR
	_bats.clear()
	_bat_template = load(GLB_GOTHIC_BAT) as PackedScene if ResourceLoader.exists(GLB_GOTHIC_BAT) else null
	var bat_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/chalice_obsidian_ink.png", Color(0.24, 0.16, 0.20), Color(0.04, 0.02, 0.03), 0.32, 0.68, Color(0.32, 0.03, 0.06), 0.0020)
	for bi in range(10):
		var ph := float(bi) * 0.41
		var b_node: Node3D = null
		var wing_l: Node3D = null
		var wing_r: Node3D = null
		if _bat_template != null:
			b_node = _bat_template.instantiate() as Node3D
		else:
			b_node = _load_glb_scene(GLB_GOTHIC_BAT)
		if b_node != null:
			var bparts := {}
			_collect_hero_parts(b_node, bparts)
			for bnm in bparts.keys():
				(bparts[bnm] as MeshInstance3D).material_override = bat_mat
			wing_l = bparts.get("BatWingL", null) as Node3D
			wing_r = bparts.get("BatWingR", null) as Node3D
			b_node.visible = false
			_fx_root.add_child(b_node)
			_bats.append({
				"node": b_node,
				"wing_l": wing_l,
				"wing_r": wing_r,
				"angle": float(bi) * (TAU / 10.0),
				"phase": ph,
				"rad": _rng.randf_range(0.28, 0.66),
			})

	var sa := _make_cel_quad(TEX_SLASH_SHEET, Vector2(6.0, 4.0), 1.05, 1.05, Color(0.96, 0.10, 0.20, 1.0), Color(1.0, 0.22, 0.30, 1.0), 2.50, 4.1, 4)
	_cel_slash_a = sa["node"] as MeshInstance3D
	_cel_slash_a_mat = sa["mat"] as ShaderMaterial
	_cel_slash_a_mat.set_shader_parameter("royal_shift", 0.0)
	_cel_slash_a.position = _impact_pos + Vector3(0.0, 0.04, 0.06)
	_cel_slash_a.rotation_degrees = Vector3(-84.0, 34.0, -18.0)
	_cel_slash_a.visible = false
	_fx_root.add_child(_cel_slash_a)

	var sb := _make_cel_quad(TEX_SLASH_SHEET, Vector2(6.0, 4.0), 0.96, 0.96, Color(0.92, 0.12, 0.26, 1.0), Color(1.0, 0.28, 0.38, 1.0), 2.25, 8.7, 5)
	_cel_slash_b = sb["node"] as MeshInstance3D
	_cel_slash_b_mat = sb["mat"] as ShaderMaterial
	_cel_slash_b_mat.set_shader_parameter("flip_x", 1.0)
	_cel_slash_b_mat.set_shader_parameter("royal_shift", 0.0)
	_cel_slash_b.position = _impact_pos + Vector3(0.0, 0.05, 0.08)
	_cel_slash_b.rotation_degrees = Vector3(-82.0, -38.0, 18.0)
	_cel_slash_b.visible = false
	_fx_root.add_child(_cel_slash_b)

	_blood_moon_mesh = null
	_crescent_slash = null

	# 16 Hand-Drawn Crimson Siphon Ink-Sparks (NO SphereMesh balls!) + ImmediateMesh Ribbons
	_siphon_orbs.clear()
	for oi in range(16):
		var oc := _make_cel_quad(TEX_INK_SPARKS_SHEET, Vector2(4.0, 4.0), 0.16, 0.16, Color(0.98, 0.12, 0.24, 1.0), Color(1.0, 0.56, 0.60, 1.0), 2.35, float(oi) * 0.7, 6)
		var om := oc["node"] as MeshInstance3D
		var omat := oc["mat"] as ShaderMaterial
		omat.set_shader_parameter("royal_shift", 1.0)
		omat.set_shader_parameter("frame_index", float(oi % 6))
		om.visible = false
		_fx_root.add_child(om)
		_siphon_orbs.append({
			"node": om,
			"mat": omat,
			"delay": 2.35 + float(oi) * 0.065,
			"arc_x": sin(float(oi) * 1.9) * 0.42,
			"arc_y": 0.22 + cos(float(oi) * 1.4) * 0.16,
		})

	_siphon_ribbons_mesh = ImmediateMesh.new()
	_siphon_ribbons_inst = MeshInstance3D.new()
	_siphon_ribbons_inst.mesh = _siphon_ribbons_mesh
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.vertex_color_use_as_albedo = true
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_siphon_ribbons_inst.material_override = rmat
	_fx_root.add_child(_siphon_ribbons_inst)


func _build_phoenix_specific_rig() -> void:
	# Shattering Ink Curse Spikes around card slam (zero primitive BoxMesh!)
	_curse_chains.clear()
	var chain_tmpl: PackedScene = load(GLB_HEX_THORN) as PackedScene if ResourceLoader.exists(GLB_HEX_THORN) else null
	var chain_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/obsidian_iron_ink.png", Color(0.28, 0.24, 0.32), Color(0.05, 0.04, 0.06), 0.45, 0.72, Color(0.12, 0.04, 0.06), 0.0020)
	for ci in range(4):
		var ch := chain_tmpl.instantiate() as Node3D if chain_tmpl != null else _load_glb_scene(GLB_HEX_THORN)
		if ch != null:
			var chp := {}
			_collect_hero_parts(ch, chp)
			for chnm in chp.keys():
				(chp[chnm] as MeshInstance3D).material_override = chain_mat
			ch.position = _impact_pos + Vector3(0.0, 0.12, 0.0)
			ch.rotation_degrees = Vector3(12.0, float(ci) * 45.0, 72.0)
			ch.scale = Vector3(1.15, 1.35, 1.15)
			_fx_root.add_child(ch)
			_curse_chains.append({"node": ch, "dir": Vector3(cos(float(ci) * 1.57), 0.7, sin(float(ci) * 1.57))})

	# Articulated True-3D Ash Phoenix with Independent Pivoting Wings + Real-Time 3D Flame Tongues
	_hero_25d_root = null
	_hero_25d_mat = null
	_hero_25d_shadow_mat = null
	_hero_3d_root = _load_glb_scene(GLB_ASH_PHOENIX)
	if _hero_3d_root != null:
		_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
		var phx_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/phoenix_gold_feather_ink.png", Color(1.0, 0.76, 0.44), Color(0.24, 0.05, 0.02), 0.72, 0.85, Color(0.45, 0.12, 0.02), 0.0026)
		for nm in _hero_3d_parts.keys():
			(_hero_3d_parts[nm] as MeshInstance3D).material_override = phx_mat
		var wl := _hero_3d_parts.get("WingL_In", null) as Node3D
		var wr := _hero_3d_parts.get("WingR_In", null) as Node3D
		if is_instance_valid(wl):
			wl.position = Vector3(-0.05, 0.06, 0.0)
			var wlo := _hero_3d_parts.get("WingL_Out", null) as Node3D
			if is_instance_valid(wlo):
				wlo.owner = null
				wlo.reparent(wl, false)
				wlo.position = Vector3(-0.22, 0.05, -0.02)
		if is_instance_valid(wr):
			wr.position = Vector3(0.05, 0.06, 0.0)
			var wro := _hero_3d_parts.get("WingR_Out", null) as Node3D
			if is_instance_valid(wro):
				wro.owner = null
				wro.reparent(wr, false)
				wro.position = Vector3(0.22, 0.05, -0.02)
		# Attach live animated 3D flame ribbons around Phoenix body & directly onto flapping Wing_Out / Tail nodes!
		for fi in range(6):
			var fm := MeshInstance3D.new()
			var fq := QuadMesh.new()
			fq.size = Vector2(0.18, 0.40)
			fq.subdivide_depth = 8
			fm.mesh = fq
			var fmat := ShaderMaterial.new()
			fmat.shader = SHADER_FLAME_3D
			fmat.set_shader_parameter("speed", 3.4 + float(fi % 3) * 0.6)
			fmat.set_shader_parameter("intensity", 2.2)
			fm.material_override = fmat
			fm.position = Vector3((float(fi) - 2.5) * 0.12, 0.08 + float(fi % 2) * 0.08, -0.05)
			fm.rotation_degrees = Vector3(0.0, float(fi) * 28.0, (float(fi) - 2.5) * 10.0)
			_hero_3d_root.add_child(fm)
			_phoenix_flames.append(fm)
		for wing_node in [_hero_3d_parts.get("WingL_Out", null), _hero_3d_parts.get("WingR_Out", null), _hero_3d_parts.get("TailPlumes", null)]:
			var wn := wing_node as Node3D
			if is_instance_valid(wn):
				var wm := MeshInstance3D.new()
				var wq := QuadMesh.new()
				wq.size = Vector2(0.15, 0.32)
				wq.subdivide_depth = 6
				wm.mesh = wq
				var wmat := ShaderMaterial.new()
				wmat.shader = SHADER_FLAME_3D
				wmat.set_shader_parameter("speed", 4.2)
				wmat.set_shader_parameter("intensity", 2.4)
				wm.material_override = wmat
				wm.position = Vector3(0.0, -0.10, -0.03)
				wn.add_child(wm)
				_phoenix_flames.append(wm)
		_hero_3d_root.position = _impact_pos + Vector3(0.0, 0.48, -0.14)
		_hero_3d_root.visible = false
		_fx_root.add_child(_hero_3d_root)

	var pa := _make_cel_quad(TEX_SLASH_SHEET, Vector2(6.0, 4.0), 1.05, 1.05, Color(1.0, 0.56, 0.14, 1.0), Color(1.0, 0.78, 0.45, 1.0), 2.55, 3.8, 4)
	_cel_slash_a = pa["node"] as MeshInstance3D
	_cel_slash_a_mat = pa["mat"] as ShaderMaterial
	_cel_slash_a_mat.set_shader_parameter("royal_shift", 1.0)
	_cel_slash_a.position = _impact_pos + Vector3(0.0, 0.04, 0.06)
	_cel_slash_a.rotation_degrees = Vector3(-84.0, 32.0, -14.0)
	_cel_slash_a.visible = false
	_fx_root.add_child(_cel_slash_a)

	var pb := _make_cel_quad(TEX_SLASH_SHEET, Vector2(6.0, 4.0), 0.96, 0.96, Color(1.0, 0.80, 0.24, 1.0), Color(1.0, 0.78, 0.45, 1.0), 2.35, 7.1, 5)
	_cel_slash_b = pb["node"] as MeshInstance3D
	_cel_slash_b_mat = pb["mat"] as ShaderMaterial
	_cel_slash_b_mat.set_shader_parameter("flip_x", 1.0)
	_cel_slash_b_mat.set_shader_parameter("royal_shift", 1.0)
	_cel_slash_b.position = _impact_pos + Vector3(0.0, 0.05, 0.08)
	_cel_slash_b.rotation_degrees = Vector3(-82.0, -34.0, 16.0)
	_cel_slash_b.visible = false
	_fx_root.add_child(_cel_slash_b)

	_phoenix_bird_root = null
	_flame_pillar = null
	_flame_pillar_mat = null

	# 32 Swirling Hand-Drawn 2.5D Blazing Phoenix Feathers & Ink Sparks (replaces flat BoxMesh rectangles!)
	_feathers.clear()
	for fi in range(32):
		var fc := _make_25d_particle_quad(TEX_PHOENIX_FEATHER_25D, Vector2(0.14, 0.14), Color(1.0, 0.62, 0.18, 1.0), Color(1.0, 0.96, 0.92, 1.0), 2, float(fi) * 0.2, 6)
		var fm := fc["node"] as MeshInstance3D
		fm.visible = false
		_fx_root.add_child(fm)
		_feathers.append({
			"node": fm,
			"mat": fc["mat"] as ShaderMaterial,
			"angle": float(fi) * (TAU / 32.0),
			"rad": _rng.randf_range(0.20, 0.82),
			"spd": _rng.randf_range(0.6, 1.5),
			"phase": _rng.randf(),
		})


func _build_chronos_specific_rig() -> void:
	_astro_gears.clear()
	_hero_25d_root = null
	_hero_25d_mat = null
	_hero_25d_shadow_mat = null
	_clock_hand_min = null
	_clock_hand_hr = null
	_astrolabe_root = null

	_hero_3d_root = _load_glb_scene(GLB_CHRONOS_ASTROLABE)
	if _hero_3d_root != null:
		_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
		var brass_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.02, 0.88, 0.44), Color(0.24, 0.16, 0.05), 0.90, 0.72, Color(0.16, 0.10, 0.02), 0.0024)
		var gold_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.0, 0.94, 0.62), Color(0.20, 0.14, 0.04), 0.96, 0.82, Color(0.26, 0.20, 0.06), 0.0020)
		var h_glass := ShaderMaterial.new()
		h_glass.shader = SHADER_GLASS_3D
		h_glass.set_shader_parameter("glass_tint", Color(0.72, 0.94, 1.0, 1.0))
		h_glass.set_shader_parameter("base_alpha", 0.36)
		h_glass.set_shader_parameter("rim_alpha", 0.50)
		for nm in _hero_3d_parts.keys():
			var mi := _hero_3d_parts[nm] as MeshInstance3D
			if nm == "HourglassGlass":
				mi.material_override = h_glass
			elif nm == "ClockHandHr":
				mi.material_override = gold_m
				_clock_hand_hr = mi
			elif nm == "ClockHandMin":
				mi.material_override = gold_m
				_clock_hand_min = mi
			elif nm.begins_with("GearRing"):
				mi.material_override = brass_m
				_astro_gears.append(mi)
			else:
				mi.material_override = brass_m
		_hero_3d_root.position = _impact_pos + Vector3(0.0, 0.44, -0.18)
		_hero_3d_root.visible = false
		_fx_root.add_child(_hero_3d_root)

	_attach_cel_slashes(Color(0.98, 0.84, 0.34, 1.0), Color(1.0, 0.92, 0.65, 1.0), Color(0.45, 0.90, 1.0, 1.0), Color(0.84, 0.98, 1.0, 1.0), 0.5)

	# 20 Suspended Faceted 3D Time-Frozen Crystal Shards + 14 Rising Reverse-Gravity Sand Coins (zero primitives!)
	_glass_shards.clear()
	var sh_tmpl: PackedScene = load(GLB_MIRROR_SHARD) as PackedScene if ResourceLoader.exists(GLB_MIRROR_SHARD) else null
	var sh_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/mirror_marble_ink.png", Color(0.72, 0.96, 1.0), Color(0.14, 0.32, 0.52), 0.98, 0.88, Color(0.32, 0.78, 1.0), 0.0018)
	for si in range(20):
		var sh := sh_tmpl.instantiate() as Node3D if sh_tmpl != null else _load_glb_scene(GLB_MIRROR_SHARD)
		if sh != null:
			var sparts := {}
			_collect_hero_parts(sh, sparts)
			for snm in sparts.keys():
				(sparts[snm] as MeshInstance3D).material_override = sh_mat
			sh.visible = false
			_fx_root.add_child(sh)
			_glass_shards.append({
				"node": sh,
				"pos": _impact_pos + Vector3(_rng.randf_range(-0.68, 0.68), _rng.randf_range(0.16, 0.88), _rng.randf_range(-0.55, 0.25)),
				"rot": Vector3(_rng.randf_range(-25.0, 25.0), _rng.randf_range(-40.0, 40.0), _rng.randf_range(0.0, 360.0)),
			})
	var sand_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.0, 0.92, 0.42), Color(0.28, 0.20, 0.04), 0.96, 0.80, Color(0.65, 0.52, 0.10), 0.0012)
	_spawn_glb_motes(_fx_root, GLB_GOLD_FLORIN, 14, sand_mat, "rise", 0.30)


func _process(delta: float) -> void:
	if _external_clock or not visible or not _playing:
		return

	var dt := minf(delta, 0.05) * _speed
	_t += dt
	_bolt_rebuild_acc += dt

	var dur := _get_duration()
	if _t >= dur:
		if _loop:
			restart()
			return
		else:
			_t = dur
			_apply_animation_state(_t)
			if not _finished_emitted:
				_finished_emitted = true
				_audio_cancelled = true
				if _cinematic_director != null:
					_cinematic_director.cancel_active("completed")
				elif is_instance_valid(_arena_shell):
					BattleArenaEnvScript.clear_arena_takeover(_arena_shell)
				sequence_finished.emit()
			if _mode == "battle_fx":
				if pooled_mode:
					visible = false
					_playing = false
					set_process(false)
				else:
					queue_free()
			return

	_apply_animation_state(_t)
	if is_instance_valid(_overlay):
		_overlay.queue_redraw()


func _fire_beat(beat_id: String, at_time: float, sfx_key: String, vol_db: float, pitch: float) -> void:
	if _audio_cancelled:
		return
	if _mapped_t >= at_time and not _beats_fired.has(beat_id):
		_beats_fired[beat_id] = true
		sfx_triggered.emit(sfx_key, vol_db, pitch)


func _has_audio_stem(sfx_key: String) -> bool:
	if sfx_key == "":
		return false
	var base := sfx_key if sfx_key.begins_with("res://") else ("res://assets/audio/sfx_%s" % sfx_key)
	var p_mp3 := base + ".mp3"
	var p_wav := base + ".wav"
	return ResourceLoader.exists(p_mp3) or ResourceLoader.exists(p_wav) or FileAccess.file_exists(p_mp3)


func _has_power_stem_sfx(slug: String, stage_suffix: String) -> bool:
	if slug == "":
		return false
	return _has_audio_stem("power_%s_%s" % [slug, stage_suffix])


func _resolve_power_stage_sfx(stage: String) -> String:
	var sp := get_cinematic_spec()
	var cues: Dictionary = sp.get("audio_cues", {}) if typeof(sp.get("audio_cues", {})) == TYPE_DICTIONARY else {}
	var cue_key := str(cues.get(stage, "")).strip_edges()
	if cue_key == "" and _card_slug != "":
		cue_key = "power_%s_%s" % [_card_slug, stage]
	if cue_key != "" and _has_audio_stem(cue_key):
		return cue_key
	match stage:
		"cast":
			return "card_throw_whoosh"
		"shift":
			return "anim_sword_unsheathe"
		"impact":
			return "card_slam"
		"tail":
			return "anim_combo_slam"
		_:
			return "card_slam"


func _fire_power_stage(stage: String, u_progress: float, threshold: float, vol_db: float, pitch: float) -> void:
	if _audio_cancelled or bool(_audio_stage_fired.get(stage, false)):
		return
	if u_progress < threshold:
		return
	_audio_stage_fired[stage] = true
	var sfx_key := _resolve_power_stage_sfx(stage)
	sfx_triggered.emit(sfx_key, vol_db, pitch)


func _apply_animation_state(raw_t: float) -> void:
	# [v0.5.3 B2/B3] Map real-time duration cleanly across base choreography window (1.75-2.05s active duel, 0.55s Reduced Motion)
	var real_dur := maxf(_get_duration(), 0.01)
	var base_dur := _get_base_duration()
	var t := raw_t
	if UiMotion.is_reduced_motion():
		var u_rm := clampf(raw_t / real_dur, 0.0, 1.0)
		t = lerpf(1.52, 2.25, u_rm)
	elif _mode == "battle_fx":
		var u_bfx := clampf(raw_t / real_dur, 0.0, 1.0)
		t = u_bfx * base_dur
	_mapped_t = t
	var dur_s := _get_base_duration()
	var u_progress := clampf(t / maxf(dur_s, 0.01), 0.0, 1.0)
	if _use_custom_studio_sfx and not _audio_cancelled:
		_fire_power_stage("cast", u_progress, 0.02, -2.5, 1.0)
		_fire_power_stage("shift", u_progress, 0.24, -2.5, 1.0)
		_fire_power_stage("impact", u_progress, 0.56, -1.5, 1.0)
		_fire_power_stage("tail", u_progress, 0.80, -3.0, 1.0)

	# Common 5-act beats (synced across timeline t)
	if not _use_custom_studio_sfx:
		_fire_beat("rise", 0.05, "card_throw_whoosh", -5.0, 1.04)
		_fire_beat("charge", 0.22, "anim_sword_unsheathe", -6.0, 1.18)
		_fire_beat("slam", 0.85, "card_slam", -3.0, 1.0)
		_fire_beat("conduit", 0.90, "anim_combo_slam", -4.5, 1.10)

	# 1. Hero Card Transform across 4.20s
	if is_instance_valid(_hero_card):
		var show_card := (_mode == "fpv_preview") or (t < 2.65)
		_hero_card.visible = show_card
		if t < 0.85:
			var u := ease(clampf(t / 0.85, 0.0, 1.0), 0.42)
			var hover_pos := _cam_base_pos.lerp(_impact_pos + Vector3(0.0, 0.36, 0.18), 0.68)
			_hero_card.position = _hand_pos.lerp(hover_pos, u) + Vector3(0.0, sin(t * 8.5) * 0.020 * u, 0.0)
			_hero_card.rotation_degrees = Vector3(lerpf(-35.0, -14.0, u), lerpf(0.0, 360.0, u * 0.95), sin(t * 7.5) * 4.5)
			_hero_card.scale = Vector3.ONE * lerpf(0.75, 1.20, u)
		elif t < 1.04:
			var u := ease(clampf((t - 0.85) / 0.19, 0.0, 1.0), 2.2)
			var hover_pos := _cam_base_pos.lerp(_impact_pos + Vector3(0.0, 0.36, 0.18), 0.68)
			_hero_card.position = hover_pos.lerp(_impact_pos + Vector3(0.0, 0.018, 0.0), u)
			_hero_card.rotation_degrees = Vector3(lerpf(-14.0, -90.0, u), 0.0, 0.0)
			_hero_card.scale = Vector3.ONE * lerpf(1.20, 0.96, u)
		else:
			var rise_back := 0.0
			if _card_id == "SPEC_PHOENIX" and t >= 2.85:
				rise_back = ease(clampf((t - 2.85) / 1.10, 0.0, 1.0), 0.5)
			_hero_card.position = _impact_pos + Vector3(0.0, 0.018 + rise_back * 0.72, 0.0)
			_hero_card.rotation_degrees = Vector3(lerpf(-90.0, 0.0, rise_back), rise_back * 360.0, 0.0)
			_hero_card.scale = Vector3.ONE * (0.96 * (1.0 - rise_back * 0.35))

		for ri in range(_card_orbit_rings.size()):
			var orb := _card_orbit_rings[ri]
			if is_instance_valid(orb):
				orb.visible = t >= 0.12 and t < 1.02
				orb.rotation_degrees.y = t * (260.0 if ri == 0 else -320.0)

	# Shared Hand-Drawn 2.5D Table Seal & Cel Animation
	if is_instance_valid(_rune_seal_root):
		var seal_a := 0.0
		if t >= 0.85 and t < 3.60:
			seal_a = 1.0 if t < 2.95 else clampf(1.0 - (t - 2.95) / 0.65, 0.0, 1.0)
		_rune_seal_root.visible = seal_a > 0.01
		_rune_seal_root.rotation_degrees.y = t * 38.0
		if _seal_cel_outer_mat != null:
			_seal_cel_outer_mat.set_shader_parameter("frame_index", clampf((t - 0.85) * 9.5, 0.0, 15.0))
			_seal_cel_outer_mat.set_shader_parameter("opacity", seal_a)
			_seal_cel_outer_mat.set_shader_parameter("dissolve", clampf((t - 2.85) / 0.65, 0.0, 1.0))
		if _seal_cel_mist_mat != null:
			_seal_cel_mist_mat.set_shader_parameter("frame_index", fmod(t * 9.0, 16.0))
			_seal_cel_mist_mat.set_shader_parameter("opacity", seal_a * 0.72)

	# 1B. Tavern Reality Shift + Arena Takeover across surrounding walls, dusk lighting & windows (v0.198 / P8-04 / P8-07)
	if _cinematic_director != null and _cinematic_director.is_active():
		_cinematic_director.step_sequence(u_progress, t)
	else:
		if _reality_shift != null:
			var s_in := clampf((t - 0.30) / 0.75, 0.0, 1.0)
			var s_out := 1.0 if t < (dur_s - 0.90) else clampf(1.0 - (t - (dur_s - 0.90)) / 0.85, 0.0, 1.0)
			_reality_shift.apply_shift(_card_id, s_in * s_out, t)
		if is_instance_valid(_arena_shell):
			var sp_ar := get_cinematic_spec()
			var preset_ar := str(sp_ar.get("arena_fx_preset", "storm"))
			var a_in := clampf((t - 0.30) / 0.75, 0.0, 1.0)
			var a_out := 1.0 if t < (dur_s - 0.90) else clampf(1.0 - (t - (dur_s - 0.90)) / 0.85, 0.0, 1.0)
			BattleArenaEnvScript.apply_arena_takeover(_arena_shell, preset_ar, a_in * a_out)

	var d3_env := clampf(1.0 - maxf(0.0, t - (dur_s - 0.85)) / 0.75, 0.0, 1.0)
	_animate_rich_card_background(t, d3_env)
	_animate_d3_spectacle_swarm(t, d3_env)

	# 1C. Sculpted True-3D Hero Models for Flagship Power Cards (#1-5)
	if is_instance_valid(_hero_3d_root) and _card_id in ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_PHOENIX"]:
		var h_in := clampf((t - 1.15) / 0.36, 0.0, 1.0)
		var h_out := 1.0 if t < (dur_s - 0.85) else clampf(1.0 - (t - (dur_s - 0.85)) / 0.75, 0.0, 1.0)
		var h_op := h_in * h_out
		_hero_3d_root.visible = h_op > 0.01
		var ease_pop := ease(h_in, 0.32)
		if _card_id == "SPEC_VAMPIRE":
			# [v0.5.3 B3] 4-stage physical Chalice Fill -> 68 deg Pour Tilt -> Crimson Stream -> Drained Return
			var pour_tilt := 0.0
			var fill_v := 1.0
			if t < 1.65:
				fill_v = ease(clampf((t - 0.55) / 1.05, 0.0, 1.0), 0.55)
				pour_tilt = lerpf(0.0, 8.0, fill_v)
			elif t < 2.35:
				var tip_u := ease(clampf((t - 1.65) / 0.70, 0.0, 1.0), 0.45)
				pour_tilt = lerpf(8.0, 68.0, tip_u)
				fill_v = lerpf(1.0, 0.58, tip_u)
			elif t < 3.95:
				var drain_u := clampf((t - 2.35) / 1.60, 0.0, 1.0)
				pour_tilt = 68.0 - sin(drain_u * PI) * 4.0
				fill_v = lerpf(0.58, 0.04, drain_u)
			else:
				var rec_u := ease(clampf((t - 3.95) / 0.90, 0.0, 1.0), 0.5)
				pour_tilt = lerpf(64.0, 0.0, rec_u)
				fill_v = lerpf(0.04, 0.0, rec_u)
			_hero_3d_root.position = _impact_pos + Vector3(0.14 * clampf(pour_tilt / 68.0, 0.0, 1.0), lerpf(0.16, 0.48, ease_pop) + sin(t * 2.4) * 0.014, -0.14)
			_hero_3d_root.scale = Vector3.ONE * lerpf(0.45, 0.80, ease_pop) * clampf(h_out * 1.15, 0.05, 1.0)
			var pour_ratio := clampf(pour_tilt / 68.0, 0.0, 1.0)
			_hero_3d_root.rotation_degrees = Vector3(lerpf(6.0, 48.0, pour_ratio), lerpf(8.0, -30.0, pour_ratio), lerpf(0.0, 44.0, pour_ratio))
			if is_instance_valid(_vampire_eclipse_ring):
				_vampire_eclipse_ring.rotation_degrees.z = t * 52.0
			if _fluid_mat != null:
				_fluid_mat.set_shader_parameter("time_sec", t)
				_fluid_mat.set_shader_parameter("fill_amount", clampf(fill_v, 0.0, 1.0))
				_fluid_mat.set_shader_parameter("tilt_vec", Vector2(clampf(pour_tilt / 68.0, 0.0, 1.0) * 0.42, sin(t * 2.8) * 0.14))
				_fluid_mat.set_shader_parameter("splash_burst", clampf(1.0 - absf(t - 2.35) * 1.6, 0.0, 1.8))
		elif _card_id == "SPEC_STORM":
			var plunge := ease(clampf((t - 1.18) / 0.34, 0.0, 1.0), 2.2)
			_hero_3d_root.position = _impact_pos + Vector3(0.0, lerpf(1.08, 0.46, plunge), -0.06)
			_hero_3d_root.scale = Vector3.ONE * lerpf(0.60, 0.88, plunge)
			_hero_3d_root.rotation_degrees = Vector3(-14.0, t * 34.0, -18.0 + sin(t * 5.0) * 6.0)
			if _wind_plume_mat != null:
				_wind_plume_mat.set_shader_parameter("time_sec", t)
				_wind_plume_mat.set_shader_parameter("wind_strength", 0.095 + 0.045 * sin(t * 6.5))
		elif _card_id == "SPEC_PHOENIX":
			var fly_start := maxf(2.85, dur_s - 2.05)
			var fly_u := ease(clampf((t - fly_start) / 1.55, 0.0, 1.0), 1.8)
			if fly_u >= 0.99:
				_hero_3d_root.visible = false
			_hero_3d_root.position = _impact_pos + Vector3(sin(fly_u * 2.4) * 0.40, lerpf(0.24, 0.50, ease_pop) + sin(t * 6.8) * 0.025 + fly_u * 1.55, -0.14 - fly_u * 1.65)
			_hero_3d_root.scale = Vector3.ONE * (lerpf(0.46, 0.88, ease_pop) * (1.0 - fly_u * 0.36))
			_hero_3d_root.rotation_degrees = Vector3(-12.0 - fly_u * 22.0 + sin(t * 6.8) * 5.0, sin(t * 2.2) * 18.0 + fly_u * 16.0, -fly_u * 14.0)

	if is_instance_valid(_hero_25d_root) and _card_id in ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_PHOENIX"]:
		var hero_in := clampf((t - 1.28) / 0.34, 0.0, 1.0)
		var hero_out := 1.0 if t < (dur_s - 0.85) else clampf(1.0 - (t - (dur_s - 0.85)) / 0.75, 0.0, 1.0)
		var hero_op := hero_in * hero_out
		_hero_25d_root.visible = hero_op > 0.01
		var ease_pop := ease(hero_in, 0.32)
		if _card_id == "SPEC_PHOENIX":
			var fly_u2 := ease(clampf((t - 2.55) / 1.35, 0.0, 1.0), 1.8)
			_hero_25d_root.position = _impact_pos + Vector3(sin(fly_u2 * 2.4) * 0.40, lerpf(0.18, 0.42, ease_pop) + sin(t * 6.5) * 0.025 + fly_u2 * 2.25, -0.18 - fly_u2 * 1.80)
			var flap_sx := 1.0 + sin(t * 11.0) * 0.085
			_hero_25d_root.scale = Vector3(flap_sx, 1.0 / sqrt(flap_sx), 1.0) * (lerpf(0.55, 0.96, ease_pop) * (1.0 - fly_u2 * 0.40))
			_hero_25d_root.rotation_degrees = Vector3(-8.0 - fly_u2 * 18.0, sin(t * 2.8) * 9.0, sin(t * 4.2) * 3.5 - fly_u2 * 12.0)
		elif _card_id == "SPEC_STORM":
			var plunge := ease(clampf((t - 1.25) / 0.32, 0.0, 1.0), 2.2)
			_hero_25d_root.position = _impact_pos + Vector3(0.0, lerpf(1.15, 0.44, plunge), -0.06)
			_hero_25d_root.scale = Vector3.ONE * lerpf(0.75, 0.96, plunge)
			_hero_25d_root.rotation_degrees = Vector3(-6.0, sin(t * 5.0) * 6.0, 0.0)
		elif _card_id == "SPEC_VAMPIRE":
			_hero_25d_root.position = _impact_pos + Vector3(0.0, lerpf(0.18, 0.42, ease_pop) + sin(t * 3.5) * 0.018, -0.20)
			_hero_25d_root.scale = Vector3.ONE * lerpf(0.52, 0.96, ease_pop)
			_hero_25d_root.rotation_degrees = Vector3(-6.0, sin(t * 2.2) * 6.0, 0.0)
		var sheen_v := fmod(maxf(0.0, t - 1.35) * 0.95, 1.8) - 0.3
		if _hero_25d_mat != null:
			_hero_25d_mat.set_shader_parameter("time_sec", t)
			_hero_25d_mat.set_shader_parameter("opacity", hero_op)
			_hero_25d_mat.set_shader_parameter("sheen_pos", sheen_v)
			_hero_25d_mat.set_shader_parameter("flash_white", maxf(0.0, 0.55 - absf(t - 1.62) * 3.5))
		if _hero_25d_shadow_mat != null:
			_hero_25d_shadow_mat.set_shader_parameter("time_sec", t)
			_hero_25d_shadow_mat.set_shader_parameter("opacity", hero_op * 0.85)
		if is_instance_valid(_vampire_eclipse_ring):
			_vampire_eclipse_ring.visible = hero_op > 0.01
			_vampire_eclipse_ring.position = _impact_pos + Vector3(0.0, lerpf(0.18, 0.46, ease_pop), -0.34)
			_vampire_eclipse_ring.scale = Vector3.ONE * lerpf(0.50, 1.04, ease_pop) * (1.0 + 0.04 * sin(t * 4.5))
			_vampire_eclipse_ring.rotation_degrees = Vector3(-6.0, 0.0, t * 44.0)
			if _vampire_eclipse_mat != null:
				_vampire_eclipse_mat.set_shader_parameter("time_sec", t)
				_vampire_eclipse_mat.set_shader_parameter("opacity", hero_op * 0.96)
			if _vampire_eclipse_shadow_mat != null:
				_vampire_eclipse_shadow_mat.set_shader_parameter("opacity", hero_op * 0.82)

	if is_instance_valid(_cel_slash_a) and is_instance_valid(_cel_slash_b) and _card_id in ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_PHOENIX"]:
		if t >= 1.44 and t <= 2.95:
			var su := clampf((t - 1.44) / 1.45, 0.0, 1.0)
			var swing_a := 1.0 - pow(1.0 - su, 2.4)
			_cel_slash_a.visible = true
			_cel_slash_a.scale = Vector3.ONE * lerpf(0.75, 1.04, minf(1.0, su * 2.2))
			_cel_slash_a.rotation_degrees = Vector3(-84.0, lerpf(-34.0, 42.0, swing_a), lerpf(-18.0, 14.0, swing_a))
			if _cel_slash_a_mat != null:
				_cel_slash_a_mat.set_shader_parameter("frame_index", pow(su, 0.72) * 23.0)
				_cel_slash_a_mat.set_shader_parameter("dissolve", clampf((su - 0.68) / 0.32, 0.0, 1.0) * 0.80)
			_cel_slash_b.visible = su >= 0.12
			var su2 := clampf((su - 0.12) / 0.88, 0.0, 1.0)
			var swing_b := 1.0 - pow(1.0 - su2, 2.3)
			_cel_slash_b.scale = Vector3.ONE * lerpf(0.72, 1.00, minf(1.0, su2 * 2.2))
			_cel_slash_b.rotation_degrees = Vector3(-82.0, lerpf(38.0, -40.0, swing_b), lerpf(16.0, -14.0, swing_b))
			if _cel_slash_b_mat != null:
				_cel_slash_b_mat.set_shader_parameter("frame_index", pow(su2, 0.78) * 23.0)
				_cel_slash_b_mat.set_shader_parameter("dissolve", clampf((su2 - 0.66) / 0.34, 0.0, 1.0) * 0.80)
		else:
			_cel_slash_a.visible = false
			_cel_slash_b.visible = false

	for si in range(_shock_rings.size()):
		var sd: Dictionary = _shock_rings[si]
		var sr: MeshInstance3D = sd["node"] as MeshInstance3D
		var smat: StandardMaterial3D = sd["mat"] as StandardMaterial3D
		var trig_t := 0.85 if si == 0 else (1.58 + float(si - 1) * 0.14)
		var local_t := t - trig_t
		if local_t >= 0.0 and local_t <= 0.75:
			var u := local_t / 0.75
			sr.visible = true
			sr.scale = Vector3.ONE * lerpf(0.45, 2.35 + float(si) * 0.45, ease(u, 0.45))
			smat.albedo_color = Color(_accent.r, _accent.g, _accent.b, (1.0 - u) * 0.92)
		else:
			sr.visible = false

	# Card-Specific 4.2s Animation
	match _card_id:
		"SPEC_STORM":
			_animate_storm(t)
		"SPEC_VAMPIRE":
			_animate_vampire(t)
		"SPEC_PHOENIX":
			_animate_phoenix(t)
		"SPEC_CHRONOS":
			_animate_chronos(t)
		_:
			_animate_hybrid_power(t)

	# FPV Stage Lighting, Camera Choreography & Rival Reaction
	if _mode == "fpv_preview":
		var climax_hit := (t >= 1.56 and t <= 2.60)
		if is_instance_valid(_warm_light):
			_warm_light.light_energy = lerpf(_warm_light.light_energy, 0.55 if climax_hit else 2.4, 0.22)
		if is_instance_valid(_fx_light):
			if t >= 1.56 and t <= 1.76:
				_fx_light.light_energy = 11.8
			elif climax_hit:
				_fx_light.light_energy = 4.6 + 3.4 * absf(sin(t * 42.0))
			elif t >= 0.85 and t < 1.56:
				_fx_light.light_energy = 2.6
			else:
				_fx_light.light_energy = 0.0

		if is_instance_valid(_rival_root):
			var spec_rv := get_cinematic_spec()
			var react_rv := CinematicDirectorScript.compute_opponent_reaction(spec_rv, u_progress)
			var recoil: float = float(react_rv.get("recoil", 0.0))
			var pos_off_rv: Vector3 = react_rv.get("pos_offset", Vector3.ZERO)
			var rot_deg_rv: Vector3 = react_rv.get("rot_deg", Vector3.ZERO)
			var eye_w: float = float(react_rv.get("eye_tint_weight", 0.0))
			_rival_root.position = _rival_base_pos + pos_off_rv
			_rival_root.rotation_degrees = rot_deg_rv
			for emat in _rival_eye_mats:
				if is_instance_valid(emat):
					emat.albedo_color = Color(0.95, 0.72, 0.32).lerp(_accent, eye_w) if recoil > 0.05 else Color(0.95, 0.72, 0.32)

		if is_instance_valid(_cam):
			var dur_c := _get_duration()
			var target_fov := _cam_base_fov
			var cam_off := Vector3.ZERO
			var look_off := Vector3.ZERO
			var roll_deg := 0.0
			var spec_cam := get_cinematic_spec()
			var mode_c := str(spec_cam.get("camera_mode", "default"))

			if t < 1.00:
				var u := ease(t / 1.00, 0.5)
				match mode_c:
					"sky_plunge":
						target_fov = lerpf(62.0, 58.0, u)
						cam_off = Vector3(0.36 * (1.0 - u), lerpf(0.46, 0.06, u), 0.10 * (1.0 - u))
						roll_deg = lerpf(2.8, -2.0, u)
					"low_prowl":
						target_fov = lerpf(60.0, 56.0, u)
						cam_off = Vector3(-0.52 * u, -0.18 * u, -0.04 * u)
						look_off = Vector3(0.0, 0.10 * u, 0.06)
						roll_deg = -3.4 * u
					"dutch_whip":
						target_fov = lerpf(60.0, 58.0, u)
						cam_off = Vector3(0.62 * u, -0.04 * u, 0.04 * (1.0 - u))
						roll_deg = 4.8 * u
					"pendulum_freeze":
						target_fov = lerpf(60.0, 56.0, u)
						cam_off = Vector3(-0.66 * (1.0 - u), 0.04, 0.02)
					_:
						target_fov = lerpf(60.0, 58.0, u)
						cam_off = Vector3(0.0, -0.08 * u, 0.04)
			elif t < 2.50:
				var u := (t - 1.00) / 1.50
				match mode_c:
					"sky_plunge":
						target_fov = lerpf(58.0, 62.0, sin(u * PI * 0.5))
						cam_off = Vector3(-0.48 * sin(u * PI), lerpf(0.06, 0.42, u), 0.16 * u)
						look_off = Vector3(0.0, 0.14, -0.14)
						roll_deg = lerpf(-3.0, 3.6, u)
					"low_prowl":
						target_fov = lerpf(56.0, 60.0, u)
						cam_off = Vector3(lerpf(-0.52, 0.56, sin(u * PI * 0.5)), -0.14, 0.08)
						look_off = Vector3(0.0, 0.12, -0.16)
						roll_deg = lerpf(-3.4, 3.2, u)
					"dutch_whip":
						target_fov = lerpf(58.0, 60.0, u)
						cam_off = Vector3(lerpf(0.62, -0.64, u), 0.16 * sin(u * PI), 0.10)
						look_off = Vector3(0.0, 0.10, -0.16)
						roll_deg = lerpf(4.8, -5.2, u)
					"pendulum_freeze":
						target_fov = 56.0 + sin(u * PI) * 4.0
						cam_off = Vector3(lerpf(-0.68, 0.68, ease(u, 0.5)), 0.10, 0.12)
						look_off = Vector3(0.0, 0.10, -0.14)
					_:
						target_fov = lerpf(58.0, 62.0, sin(u * PI * 0.5))
						cam_off = Vector3(sin(u * PI) * 0.44, 0.22 * u, 0.14)
						look_off = Vector3(0.0, 0.10, -0.18)
						roll_deg = lerpf(-2.8, 2.6, u)
			elif t < 3.80:
				var u := (t - 2.50) / 1.30
				var ang := lerpf(-0.65, 0.65, u)
				target_fov = 58.0 if mode_c != "pendulum_freeze" else 56.0
				cam_off = Vector3(sin(ang) * 0.72, 0.18, cos(ang) * 0.24 + 0.04)
				look_off = Vector3(0.0, 0.10, -0.16)
				roll_deg = 0.0 if mode_c == "pendulum_freeze" else sin(ang) * -3.0
			elif t < 4.80:
				var quake := 1.0 - clampf((t - 3.80) / 1.00, 0.0, 1.0) * 0.6
				if mode_c == "sky_plunge":
					target_fov = 58.0 + (1.0 - quake) * 4.0
					var jt := floorf(t * 95.0)
					cam_off = Vector3(sin(jt * 19.7) * 0.036 * quake, cos(jt * 27.3) * 0.032 * quake, 0.16)
					roll_deg = sin(jt * 13.5) * 3.0 * quake
				elif mode_c == "pendulum_freeze":
					var tk := floorf(t * 10.0)
					var snp := maxf(0.0, 1.0 - (t * 10.0 - tk) * 5.0)
					target_fov = 56.0
					cam_off = Vector3(sin(tk * 2.4) * 0.024 * snp, -snp * 0.018, 0.14)
					roll_deg = cos(tk * 3.1) * 2.0 * snp
				elif mode_c == "fortress_push":
					target_fov = 58.0 + (1.0 - quake) * 4.0
					cam_off = Vector3(0.0, -absf(sin(t * 22.0)) * 0.048 * quake, 0.18)
					roll_deg = sin(t * 16.0) * 1.6 * quake
				else:
					target_fov = 58.0 + (1.0 - quake) * 4.0
					cam_off = Vector3(0.14 + sin(t * 84.0) * 0.032 * quake, -0.04 + cos(t * 72.0) * 0.025 * quake, 0.16)
					roll_deg = 3.2 * sin(t * 15.0) * quake
				look_off = Vector3(0.0, 0.08, -0.28)
			else:
				var u := ease(clampf((t - 4.80) / maxf(0.4, dur_c - 4.80), 0.0, 1.0), 0.45)
				target_fov = lerpf(62.0, _cam_base_fov, u)
				cam_off = Vector3(0.0, lerpf(0.14, 0.0, u), lerpf(0.24, 0.0, u))
			_cam.fov = clampf(target_fov, 54.0, 66.0)
			_cam.look_at_from_position(_cam_base_pos + cam_off, _cam_base_look + look_off, Vector3.UP)
			_cam.rotation_degrees.z += roll_deg


func _animate_storm(t: float) -> void:
	var dur_s := _get_base_duration()
	if _with_stinger and not _use_custom_studio_sfx:
		_fire_beat("storm_shift", 0.85, "power_storm_shift", -2.5, 1.0)
		_fire_beat("storm_impact", 1.56, "power_storm_impact", -1.5, 1.0)
		_fire_beat("storm_tail", 2.60, "power_storm_tail", -3.0, 1.0)
	elif not _with_stinger:
		_fire_beat("thunder", 1.56, "card_ace_strike", -2.0, 0.88)
		_fire_beat("cleave", 1.58, "anim_sword_cleave", -3.5, 1.15)
		_fire_beat("curse_0", 2.62, "card_deal", -4.5, 1.10)
		_fire_beat("curse_1", 2.80, "card_deal", -4.5, 1.22)
		_fire_beat("curse_2", 2.98, "card_deal", -4.5, 1.35)

	if is_instance_valid(_vortex_root):
		var v_alpha := 0.0
		var v_fade := dur_s - 1.20
		if t >= 0.22 and t < 1.56:
			v_alpha = clampf((t - 0.22) / 0.72, 0.0, 1.0) * 0.78
		elif t >= 1.56 and t < v_fade:
			v_alpha = 1.0
		elif t >= v_fade:
			v_alpha = clampf(1.0 - (t - v_fade) / 1.10, 0.0, 1.0)
		_vortex_root.visible = v_alpha > 0.01
		_vortex_root.scale = Vector3.ONE * (0.42 + v_alpha * 0.68)
		for vi in range(_vortex_layers.size()):
			var vr := _vortex_layers[vi]
			if is_instance_valid(vr):
				vr.rotation_degrees.y = t * (190.0 + float(vi) * 95.0) * (-1.0 if vi % 2 == 1 else 1.0)
				if vr.has_meta("cel_mat"):
					var cmat := vr.get_meta("cel_mat") as ShaderMaterial
					if cmat != null:
						cmat.set_shader_parameter("frame_index", fmod(t * 10.0 + float(vi) * 3.0, 16.0))
						cmat.set_shader_parameter("opacity", v_alpha * (0.95 if vi == 1 else 0.75))

	if is_instance_valid(_bolts_mesh) and _bolts_mesh_inst != null:
		var bolts_active := (t >= 0.18 and t < (dur_s - 1.25))
		_bolts_mesh_inst.visible = bolts_active
		if bolts_active and (_bolt_rebuild_acc >= 0.038 or t < 0.06):
			_bolt_rebuild_acc = 0.0
			_rebuild_dynamic_bolts(t)

	for ri in range(_storm_smoke_ribbons.size()):
		var rd := _storm_smoke_ribbons[ri]
		var rnode := rd["node"] as MeshInstance3D
		var rmat := rd["mat"] as ShaderMaterial
		if is_instance_valid(rnode):
			var sm_fade := dur_s - 0.90
			var sm_a := clampf((t - 0.65) / 0.45, 0.0, 1.0) * (1.0 if t < sm_fade else clampf(1.0 - (t - sm_fade) / 0.80, 0.0, 1.0))
			rnode.visible = sm_a > 0.01
			var ang := float(rd["angle"]) + t * float(rd["spd"])
			var rad := float(rd["rad"])
			rnode.position = _impact_pos + Vector3(cos(ang) * rad, 0.44 + sin(t * 3.0 + ang) * 0.06, -0.06 + sin(ang) * rad)
			rnode.rotation_degrees = Vector3(12.0, rad_to_deg(-ang) + 90.0, sin(t * 4.5 + ang) * 10.0)
			if rmat != null:
				rmat.set_shader_parameter("frame_index", fmod(t * 11.0 + float(ri) * 2.5, 16.0))
				rmat.set_shader_parameter("opacity", sm_a * 0.68)

	for sp in _sparks:
		var nd: MeshInstance3D = sp["node"] as MeshInstance3D
		var spmat: ShaderMaterial = sp.get("mat", null) as ShaderMaterial
		if t >= 0.85 and t < (dur_s - 0.70):
			var life := fmod((t - 0.85) * float(sp["spd"]) + float(sp["phase"]), 1.0)
			nd.visible = true
			var a := float(sp["angle"]) + life * 0.55
			var r := float(sp["rad"]) * (0.45 + life * 0.95)
			nd.position = _impact_pos + Vector3(cos(a) * r, life * 0.92, sin(a) * r)
			nd.rotation_degrees = Vector3(0.0, rad_to_deg(-a), 18.0 + life * 90.0)
			if spmat != null:
				spmat.set_shader_parameter("time_sec", t)
				spmat.set_shader_parameter("opacity", sin(life * PI) * 0.95)
				if bool(sp.get("is_cel", false)):
					spmat.set_shader_parameter("frame_index", 6.0 + fmod(life * 8.0, 6.0))
		else:
			nd.visible = false

	for cc in _curse_cards:
		var cnode: Node3D = cc["node"] as Node3D
		var cu := (t - float(cc["delay"])) / 0.52
		if cu >= 0.0 and cu <= 1.0:
			cnode.visible = true
			var eu := ease(cu, 0.55)
			var mid_p := _impact_pos.lerp(_rival_pos, 0.5) + Vector3(float(cc["arc_x"]), 0.44, 0.0)
			var p0 := _impact_pos + Vector3(0.0, 0.12, 0.0)
			cnode.position = p0.lerp(mid_p, eu).lerp(mid_p.lerp(_rival_pos, eu), eu)
			cnode.rotation_degrees = Vector3(lerpf(-60.0, 12.0, eu), eu * 360.0, float(cc["arc_x"]) * 35.0)
			cnode.scale = Vector3.ONE * lerpf(0.85, 1.15, sin(eu * PI))
		else:
			cnode.visible = false


func _animate_vampire(t: float) -> void:
	var dur_s := _get_base_duration()
	if _with_stinger and not _use_custom_studio_sfx:
		_fire_beat("vamp_shift", 0.85, "power_vampire_shift", -2.5, 1.0)
		_fire_beat("vamp_impact", 1.56, "power_vampire_impact", -1.5, 1.0)
		_fire_beat("vamp_tail", 2.35, "power_vampire_tail", -3.0, 1.0)
	elif not _with_stinger:
		_fire_beat("slash", 1.56, "anim_sword_slash", -2.5, 0.84)
		_fire_beat("siphon", 2.25, "btn_ghost_curse", -4.0, 1.08)

	if is_instance_valid(_blood_moon_mesh):
		var m_u := clampf((t - 0.50) / 0.90, 0.0, 1.0)
		var out_u := 1.0 if t < (dur_s - 0.90) else clampf(1.0 - (t - (dur_s - 0.90)) / 0.85, 0.0, 1.0)
		_blood_moon_mesh.visible = m_u > 0.01 and out_u > 0.01
		_blood_moon_mesh.position = _rival_pos + Vector3(0.0, lerpf(-0.15, 0.54, m_u), -0.58)
		var mm := _blood_moon_mesh.material_override as StandardMaterial3D
		if mm != null:
			mm.albedo_color.a = m_u * out_u * 0.90

	# [v0.5.3 B3] Coherent pouring crimson stream from tilted chalice lip into table impact zone (during pour stage 1.70s .. 4.15s)
	for dd in _vamp_drops:
		var dn := dd["node"] as Node3D
		if not is_instance_valid(dn):
			continue
		if t >= 1.70 and t <= 4.15:
			var life := fmod((t - 1.70) * float(dd["spd"]) * 1.15 + float(dd["phase"]), 1.0)
			var stream_ox := sin(float(dd["angle"])) * 0.045 * (0.4 + life * 0.8)
			var lip_p := _impact_pos + Vector3(-0.08 + stream_ox, 0.44, -0.06 + life * 0.06)
			var dst_p := _impact_pos + Vector3(-0.18 + stream_ox * 1.5, 0.02, 0.04 + cos(float(dd["angle"])) * 0.06 * life)
			var fall_u := ease(life, 1.75)
			dn.visible = true
			dn.position = lip_p.lerp(dst_p, fall_u) + Vector3(-sin(life * PI) * 0.05, 0.0, 0.0)
			dn.scale = Vector3(0.78, 1.65 + life * 0.55, 0.78) * clampf(sin(life * PI) * 1.4, 0.35, 1.18)
		else:
			dn.visible = false

	for bd in _bats:
		var bn: Node3D = bd["node"] as Node3D
		if t >= 0.55 and t <= (dur_s - 0.65):
			bn.visible = true
			var u := (t - 0.55) / maxf(0.5, dur_s - 1.20)
			var a := float(bd["angle"]) + u * 6.8
			var r := float(bd["rad"]) * (0.55 + sin(u * PI) * 0.88)
			var ph := float(bd["phase"])
			bn.position = _impact_pos + Vector3(cos(a) * r, 0.28 + sin(u * PI * 1.4 + ph) * 0.72, sin(a) * r * 0.65 - 0.14)
			bn.rotation_degrees = Vector3(-10.0, rad_to_deg(-a) + 90.0, sin(t * 6.0 + ph) * 12.0)
			bn.scale = Vector3.ONE * clampf(sin(u * PI) * 2.3, 0.60, 1.35)
			var flap_bat := sin(t * 22.0 + ph * 3.0) * 46.0
			var wl := bd.get("wing_l", null) as Node3D
			var wr := bd.get("wing_r", null) as Node3D
			if is_instance_valid(wl):
				wl.rotation_degrees.z = flap_bat
			if is_instance_valid(wr):
				wr.rotation_degrees.z = -flap_bat
		else:
			bn.visible = false

	for od in _siphon_orbs:
		var on: MeshInstance3D = od["node"] as MeshInstance3D
		var omat: ShaderMaterial = od.get("mat", null) as ShaderMaterial
		var ou := (t - float(od["delay"])) / 0.95
		if ou >= 0.0 and ou <= 1.0:
			on.visible = true
			var eu := ease(ou, 0.48)
			var mid := _rival_pos.lerp(_hand_pos, 0.5) + Vector3(float(od["arc_x"]), float(od["arc_y"]), 0.0)
			on.position = _rival_pos.lerp(mid, eu).lerp(mid.lerp(_hand_pos, eu), eu)
			on.scale = Vector3.ONE * sin(eu * PI) * 1.35
			on.rotation_degrees.z = eu * 240.0
			if omat != null:
				omat.set_shader_parameter("opacity", sin(eu * PI))
		else:
			on.visible = false

	if is_instance_valid(_siphon_ribbons_mesh) and _siphon_ribbons_inst != null:
		var rib_on := (t >= 1.80 and t <= (dur_s - 0.45))
		_siphon_ribbons_inst.visible = rib_on
		if rib_on and _bolt_rebuild_acc >= 0.04:
			_bolt_rebuild_acc = 0.0
			_siphon_ribbons_mesh.clear_surfaces()
			_siphon_ribbons_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			for ri in range(4):
				_emit_bolt_ribbon(_rival_pos + Vector3(0.0, 0.12, 0.1), _hand_pos, 8, 0.16, 0.024, Color(0.96, 0.14, 0.24, 0.90), _siphon_ribbons_mesh)
			_siphon_ribbons_mesh.surface_end()


func _animate_phoenix(t: float) -> void:
	var dur_s := _get_base_duration()
	if not _with_stinger:
		_fire_beat("burn", 1.56, "card_ace_strike", -2.5, 1.06)
		_fire_beat("soar", 2.10, "anim_sword_cleave", -4.0, 1.28)

	for ci in range(_curse_chains.size()):
		var cd: Dictionary = _curse_chains[ci]
		var ch: Node3D = cd["node"] as Node3D
		if t < 0.85:
			ch.visible = true
			ch.position = _impact_pos + Vector3(0.0, 0.12, 0.0)
			ch.scale = Vector3.ONE
		elif t < 1.55:
			var su := (t - 0.85) / 0.70
			ch.visible = true
			ch.position = _impact_pos + Vector3(0.0, 0.12, 0.0) + (cd["dir"] as Vector3) * (su * 0.75)
			ch.scale = Vector3.ONE * (1.0 - su)
		else:
			ch.visible = false

	if is_instance_valid(_flame_pillar) and _flame_pillar_mat != null:
		var fa := 0.0
		var flame_end := dur_s - 1.05
		if t >= 1.56 and t <= flame_end:
			fa = sin(minf((t - 1.56) / maxf(0.5, flame_end - 1.56), 1.0) * PI)
		_flame_pillar.visible = fa > 0.01
		_flame_pillar.rotation_degrees.y = t * 240.0
		_flame_pillar.scale = Vector3(lerpf(0.7, 1.35, fa), 1.0, lerpf(0.7, 1.35, fa))
		_flame_pillar_mat.albedo_color.a = fa * 0.82

	if _hero_3d_root != null and _card_id == "SPEC_PHOENIX":
		var flap := sin(t * 11.5) * 32.0
		var lag_flap := sin(t * 11.5 - 0.65) * 28.0
		var wl_in := _hero_3d_parts.get("WingL_In", null) as Node3D
		var wl_out := _hero_3d_parts.get("WingL_Out", null) as Node3D
		var wr_in := _hero_3d_parts.get("WingR_In", null) as Node3D
		var wr_out := _hero_3d_parts.get("WingR_Out", null) as Node3D
		var tail := _hero_3d_parts.get("TailPlumes", null) as Node3D
		if is_instance_valid(wl_in):
			wl_in.rotation_degrees.z = flap
		if is_instance_valid(wl_out):
			wl_out.rotation_degrees.z = lag_flap * 0.85
		if is_instance_valid(wr_in):
			wr_in.rotation_degrees.z = -flap
		if is_instance_valid(wr_out):
			wr_out.rotation_degrees.z = -lag_flap * 0.85
		if is_instance_valid(tail):
			tail.rotation_degrees.x = sin(t * 9.0) * 14.0

	for fd in _feathers:
		var fm: MeshInstance3D = fd["node"] as MeshInstance3D
		var fmat: ShaderMaterial = fd.get("mat", null) as ShaderMaterial
		if t >= 1.28 and t <= (dur_s - 0.55):
			fm.visible = true
			var life := fmod((t - 1.28) * float(fd["spd"]) + float(fd["phase"]), 1.0)
			var a := float(fd["angle"]) + life * 3.8
			var r := float(fd["rad"]) * (0.35 + life * 0.95)
			fm.position = _impact_pos + Vector3(cos(a) * r, 0.12 + life * 0.92, sin(a) * r)
			fm.rotation_degrees = Vector3(-18.0, rad_to_deg(-a), life * 210.0)
			if fmat != null:
				fmat.set_shader_parameter("time_sec", t)
				fmat.set_shader_parameter("opacity", sin(life * PI) * 0.96)
		else:
			fm.visible = false


func _animate_chronos(t: float) -> void:
	var dur_s := _get_base_duration()
	if not _with_stinger:
		_fire_beat("freeze", 1.56, "card_suit_shift", -2.5, 0.78)
		_fire_beat("rewind", 2.30, "anim_parry_clang", -4.0, 1.18)

	var c_in := clampf((t - 0.55) / 0.42, 0.0, 1.0)
	var c_fade := dur_s - 0.85
	var c_out := 1.0 if t < c_fade else clampf(1.0 - (t - c_fade) / 0.80, 0.0, 1.0)
	var c_op := c_in * c_out
	var c_pop := ease(c_in, 0.35)

	if is_instance_valid(_hero_3d_root):
		_hero_3d_root.visible = c_op > 0.01
		_hero_3d_root.position = _impact_pos + Vector3(0.0, lerpf(0.22, 0.48, c_pop) + sin(t * 2.4) * 0.025, -0.18)
		_hero_3d_root.scale = Vector3.ONE * lerpf(0.46, 0.88, c_pop)
		_hero_3d_root.rotation_degrees = Vector3(-8.0, sin(t * 1.4) * 22.0, 0.0)

	# Rewind gear rings & clock hands sharply during time-freeze burst (1.56s - 3.60s)
	var rewind := (t >= 1.56 and t <= 3.60)
	var spin_z := t * 48.0 if t < 1.56 else (1.56 * 48.0 - (t - 1.56) * 165.0 if rewind else (1.56 * 48.0 - 2.04 * 165.0 + (t - 3.60) * 56.0))
	for gi in range(_astro_gears.size()):
		var gnd := _astro_gears[gi]
		if is_instance_valid(gnd):
			gnd.rotation_degrees.z = spin_z * (1.0 if gi % 2 == 0 else -1.35)
	if is_instance_valid(_clock_hand_min):
		_clock_hand_min.rotation_degrees.z = spin_z * 1.8
	if is_instance_valid(_clock_hand_hr):
		_clock_hand_hr.rotation_degrees.z = spin_z * 0.45

	if is_instance_valid(_cel_slash_a) and is_instance_valid(_cel_slash_b):
		if t >= 1.44 and t <= 2.95:
			var su := clampf((t - 1.44) / 1.45, 0.0, 1.0)
			var sw_a := 1.0 - pow(1.0 - su, 2.4)
			_cel_slash_a.visible = true
			_cel_slash_a.scale = Vector3.ONE * lerpf(0.75, 1.02, minf(1.0, su * 2.2))
			_cel_slash_a.rotation_degrees = Vector3(-84.0, lerpf(-30.0, 38.0, sw_a), lerpf(-16.0, 14.0, sw_a))
			if _cel_slash_a_mat != null:
				_cel_slash_a_mat.set_shader_parameter("frame_index", pow(su, 0.72) * 23.0)
				_cel_slash_a_mat.set_shader_parameter("dissolve", clampf((su - 0.68) / 0.32, 0.0, 1.0) * 0.80)
			_cel_slash_b.visible = su >= 0.12
			var su2 := clampf((su - 0.12) / 0.88, 0.0, 1.0)
			var sw_b := 1.0 - pow(1.0 - su2, 2.3)
			_cel_slash_b.scale = Vector3.ONE * lerpf(0.72, 0.98, minf(1.0, su2 * 2.2))
			_cel_slash_b.rotation_degrees = Vector3(-82.0, lerpf(36.0, -38.0, sw_b), lerpf(16.0, -14.0, sw_b))
			if _cel_slash_b_mat != null:
				_cel_slash_b_mat.set_shader_parameter("frame_index", pow(su2, 0.78) * 23.0)
				_cel_slash_b_mat.set_shader_parameter("dissolve", clampf((su2 - 0.66) / 0.34, 0.0, 1.0) * 0.80)
		else:
			_cel_slash_a.visible = false
			_cel_slash_b.visible = false

	for gd in _glass_shards:
		var sh: Node3D = gd["node"] as Node3D
		if not is_instance_valid(sh):
			continue
		if t >= 1.15 and t <= (dur_s - 0.65):
			sh.visible = true
			var frozen := (t >= 1.65 and t <= 3.55)
			var wobble := 0.0 if frozen else sin(t * 8.0) * 0.04
			sh.position = (gd["pos"] as Vector3) + Vector3(0.0, wobble, 0.0)
			sh.rotation_degrees = (gd["rot"] as Vector3) + (Vector3.ZERO if frozen else Vector3(0.0, t * 55.0, t * 42.0))
			sh.scale = Vector3.ONE * 0.96
		else:
			sh.visible = false

	_animate_glb_motes(t, c_op)


func _rebuild_dynamic_bolts(t: float) -> void:
	_bolts_mesh.clear_surfaces()
	_bolts_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)

	if t < 0.85 and is_instance_valid(_hero_card):
		for _i in range(3):
			var p0 := _hero_card.position + Vector3(_rng.randf_range(-0.16, 0.16), _rng.randf_range(-0.18, 0.18), _rng.randf_range(-0.08, 0.08))
			var p1 := _hero_card.position + Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(-0.18, 0.18), _rng.randf_range(-0.08, 0.08))
			_emit_bolt_ribbon(p0, p1, 5, 0.045, 0.014, Color(0.55, 0.96, 1.0, 0.94))
	elif t < 1.56:
		var top_c := _impact_pos + Vector3(0.0, 1.20, 0.0)
		for i in range(4):
			var ang := float(i) * (PI * 0.5) + t * 2.4
			var b_pt := _impact_pos + Vector3(cos(ang) * 0.24, 0.02, sin(ang) * 0.24)
			var t_pt := top_c + Vector3(cos(ang + 0.5) * 0.34, 0.0, sin(ang + 0.5) * 0.34)
			_emit_bolt_ribbon(b_pt, t_pt, 7, 0.08, 0.020, Color(0.45, 0.94, 1.0, 0.94))
	else:
		var top_c := _impact_pos + Vector3(0.0, 1.36, 0.0)
		var spear_center := (_hero_3d_root.global_position if (is_instance_valid(_hero_3d_root) and _hero_3d_root.is_inside_tree()) else _impact_pos + Vector3(0.0, 0.44, -0.06))
		var spear_blade_p := spear_center + Vector3(0.0, 0.36, 0.0)
		var spear_guard_p := spear_center + Vector3(0.0, 0.14, 0.0)
		# Lightning jumping dynamically right along the 3D forged SpearBlade & RuneGuard!
		for si in range(5):
			var sa := float(si) * (TAU / 5.0) + t * 5.0
			var j_dst := spear_guard_p + Vector3(cos(sa) * 0.28, _rng.randf_range(-0.18, 0.24), sin(sa) * 0.28)
			_emit_bolt_ribbon(spear_blade_p + Vector3(_rng.randf_range(-0.04, 0.04), _rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.03, 0.03)), j_dst, 6, 0.075, 0.024, Color(0.02, 0.03, 0.05, 0.96))
			_emit_bolt_ribbon(spear_blade_p, j_dst, 6, 0.075, 0.015, Color(0.65, 0.98, 1.0, 1.0))
		for bi in range(8):
			var a := float(bi) * (TAU / 8.0) + _rng.randf_range(-0.25, 0.25)
			var src := top_c + Vector3(cos(a) * _rng.randf_range(0.08, 0.42), 0.12, sin(a) * _rng.randf_range(0.08, 0.42))
			var dst := _impact_pos + Vector3(_rng.randf_range(-0.22, 0.22), 0.01, _rng.randf_range(-0.22, 0.22))
			# Black ink outer silhouette bolt + bright cyan inner core!
			_emit_bolt_ribbon(src, dst, 9, 0.13, 0.036, Color(0.02, 0.03, 0.05, 0.96))
			var col := Color(0.95, 0.99, 1.0, 1.0) if (bi % 2 == 0) else Color(0.32, 0.92, 1.0, 0.96)
			_emit_bolt_ribbon(src, dst, 9, 0.13, 0.022 if bi < 4 else 0.014, col)
		for _ci in range(3):
			var r_dst := _rival_pos + Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(-0.08, 0.24), _rng.randf_range(-0.10, 0.10))
			_emit_bolt_ribbon(_impact_pos + Vector3(0.0, 0.08, 0.0), r_dst, 8, 0.12, 0.034, Color(0.02, 0.03, 0.05, 0.96))
			_emit_bolt_ribbon(_impact_pos + Vector3(0.0, 0.08, 0.0), r_dst, 8, 0.12, 0.022, Color(0.55, 0.97, 1.0, 0.98))

	_bolts_mesh.surface_end()


func _emit_bolt_ribbon(p_start: Vector3, p_end: Vector3, segs: int, jitter: float, width: float, col: Color, target_mesh: ImmediateMesh = null) -> void:
	var mesh_out := target_mesh if target_mesh != null else _bolts_mesh
	if mesh_out == null:
		return
	var pts: Array[Vector3] = [p_start]
	for si in range(1, segs):
		var frac := float(si) / float(segs)
		var base := p_start.lerp(p_end, frac)
		var env := sin(frac * PI)
		base += Vector3(_rng.randf_range(-jitter, jitter), _rng.randf_range(-jitter * 0.5, jitter * 0.5), _rng.randf_range(-jitter, jitter)) * env
		pts.append(base)
	pts.append(p_end)

	var cam_pos := _cam.global_position if (is_instance_valid(_cam) and _cam.is_inside_tree()) else (_impact_pos + Vector3(0.0, 1.2, 1.5))
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var dir := (b - a).normalized()
		var to_cam := (cam_pos - a).normalized()
		var side := dir.cross(to_cam).normalized() * width
		if side.length_squared() < 0.00001:
			side = Vector3.RIGHT * width
		mesh_out.surface_set_color(col)
		mesh_out.surface_add_vertex(a - side)
		mesh_out.surface_set_color(col)
		mesh_out.surface_add_vertex(a + side)
		mesh_out.surface_set_color(col)
		mesh_out.surface_add_vertex(b + side)

		mesh_out.surface_set_color(col)
		mesh_out.surface_add_vertex(a - side)
		mesh_out.surface_set_color(col)
		mesh_out.surface_add_vertex(b + side)
		mesh_out.surface_set_color(col)
		mesh_out.surface_add_vertex(b - side)


func _draw_overlay() -> void:
	if not is_instance_valid(_overlay):
		return
	var vs := _overlay.size
	if vs.x < 20.0 or vs.y < 20.0:
		return
	var cx := vs.x * 0.5
	var cy := vs.y * 0.5
	var meta: Dictionary = CARD_META[_card_id]
	var title_txt := LialoI18n.tr_field(meta, "title", "title_cs", _lang_code)
	var sub_txt := LialoI18n.tr_field(meta, "sub", "sub_cs", _lang_code)

	# 140ms Stark Hand-Drawn Ink Impact Frame & Radiating Speed-Lines (1.56s - 1.76s)
	if _t >= 1.56 and _t <= 1.78:
		var iu := (_t - 1.56) / 0.22
		var flash_a := (1.0 - iu) * 0.78
		if _t < 1.63:
			_overlay.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.02, 0.03, 0.62))
		_overlay.draw_rect(Rect2(Vector2.ZERO, vs), Color(_accent.r, _accent.g, _accent.b, flash_a * 0.42))
		for li in range(36):
			var ang := float(li) * (TAU / 36.0) + 0.06 * float(li % 3)
			var r0 := lerpf(55.0, 150.0, float(li % 4) / 3.0)
			var r1 := maxf(vs.x, vs.y) * 0.90
			var p0 := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * r0
			var p1 := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * r1
			_overlay.draw_line(p0, p1, Color(0.02, 0.02, 0.02, flash_a), 4.0 if li % 3 == 0 else 2.0)
			_overlay.draw_line(p0, p1, Color(_accent.r, _accent.g, _accent.b, flash_a), 2.0 if li % 2 == 0 else 1.0)

	# Chronos Desaturated Time-Freeze Wash
	if _card_id == "SPEC_CHRONOS" and _t >= 1.60 and _t <= 2.95:
		var fz_a := sin(clampf((_t - 1.60) / 1.35, 0.0, 1.0) * PI) * 0.26
		_overlay.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.18, 0.34, 0.56, fz_a))

	# Calligraphic Hand-Drawn Banner (1.62s - 3.65s) — placed near upper edge so 3D hero art stays unobscured
	if _t >= 1.62 and _t <= 3.65 and _font_disp != null:
		var bu := clampf((_t - 1.62) / 0.22, 0.0, 1.0)
		var out_a := 1.0 if _t < 3.10 else clampf(1.0 - (_t - 3.10) / 0.55, 0.0, 1.0)
		var slam_sc := lerpf(1.26, 1.0, ease(bu, 0.35))
		var banner_y := clampf(vs.y * 0.085, 36.0, 68.0)
		var f_sz := clampi(int(round(clampf(vs.x * 0.028, 20.0, 34.0) * slam_sc)), 18, 40)
		var sub_sz := clampi(int(round(clampf(vs.x * 0.013, 12.0, 16.0))), 11, 16)
		var box_w := maxf(180.0, minf(vs.x - 40.0, 680.0))

		var slash_w := clampf(vs.x * 0.44, 140.0, 440.0) * bu
		var has_sub := (sub_txt != "" and _font_body != null)
		var bot_pad := 48.0 if has_sub else 22.0
		var slash_pts := PackedVector2Array([
			Vector2(cx - slash_w, banner_y - 24.0),
			Vector2(cx + slash_w * 0.96, banner_y - 28.0),
			Vector2(cx + slash_w, banner_y + bot_pad),
			Vector2(cx - slash_w * 0.94, banner_y + bot_pad + 3.0),
		])
		_overlay.draw_colored_polygon(slash_pts, Color(0.03, 0.025, 0.035, 0.90 * out_a))
		_overlay.draw_polyline(slash_pts, Color(_accent.r, _accent.g, _accent.b, 0.95 * out_a), 2.4, true)

		var text_pos := Vector2(cx - box_w * 0.5, banner_y + 8.0)
		_overlay.draw_string(_font_disp, text_pos + Vector2(3.0, 3.0), title_txt, HORIZONTAL_ALIGNMENT_CENTER, box_w, f_sz, Color(0.02, 0.02, 0.02, 0.96 * out_a))
		_overlay.draw_string(_font_disp, text_pos, title_txt, HORIZONTAL_ALIGNMENT_CENTER, box_w, f_sz, Color(_accent.r, _accent.g, _accent.b, out_a))

		if has_sub:
			_overlay.draw_string(_font_body, Vector2(cx - box_w * 0.5, banner_y + 34.0), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, box_w, sub_sz, Color(0.98, 0.88, 0.48, out_a))


func _make_hybrid_mat(col: Color, alpha: float = 0.94) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	return mat


func _build_hybrid_power_rig(card_id: String, tex_path: String) -> void:
	_hybrid_stage_root = Node3D.new()
	_hybrid_stage_root.position = _impact_pos
	_fx_root.add_child(_hybrid_stage_root)
	_hybrid_spinners.clear()
	_hybrid_motes.clear()
	_hybrid_pillars.clear()
	_mirror_surface_mat = null
	_mirror_shard_surface_mat = null

	var main_mat := _make_hybrid_mat(_accent, 0.95)
	var trim_mat := _make_hybrid_mat(Color(1.0, 0.90, 0.48), 0.96)
	var dark_mat := _make_hybrid_mat(Color(0.10, 0.08, 0.12), 0.94)

	match card_id:
		"SPEC_MIRROR":
			# 10x Baroque Antique Standing Oval Magic Mirror + Reflective SHADER_ANTIQUE_MIRROR + 28 3D Crystal Shards
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_MIRROR_GATE)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var stone_m := _make_3d_hero_mat("res://assets/textures/power_heroes/mirror_marble_ink.png", Color(0.62, 0.68, 0.78), Color(0.08, 0.10, 0.16), 0.88, 0.75, Color.BLACK, 0.0024, "res://assets/textures/relics/relic_stone_normal.png")
				var gold_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.06, 0.88, 0.44), Color(0.24, 0.14, 0.04), 0.94, 0.76, Color(0.24, 0.18, 0.04), 0.0022)
				var patina_tex := _load_tex_25d("res://assets/textures/power_heroes/mirror_marble_ink.png")
				_mirror_surface_mat = ShaderMaterial.new()
				_mirror_surface_mat.shader = SHADER_ANTIQUE_MIRROR
				if patina_tex != null:
					_mirror_surface_mat.set_shader_parameter("albedo_tex", patina_tex)
				_mirror_surface_mat.set_shader_parameter("is_shard_layer", false)
				_mirror_surface_mat.set_shader_parameter("portal_intensity", 0.78)
				_mirror_shard_surface_mat = ShaderMaterial.new()
				_mirror_shard_surface_mat.shader = SHADER_ANTIQUE_MIRROR
				if patina_tex != null:
					_mirror_shard_surface_mat.set_shader_parameter("albedo_tex", patina_tex)
				_mirror_shard_surface_mat.set_shader_parameter("is_shard_layer", true)
				_mirror_shard_surface_mat.set_shader_parameter("portal_intensity", 1.25)
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "StoneArchFrame":
						mi.material_override = stone_m
					elif nm == "GildedFiligree":
						mi.material_override = gold_m
					elif nm == "MirrorGlassL":
						mi.material_override = _mirror_surface_mat
					elif nm == "MirrorGlassR":
						mi.material_override = _mirror_shard_surface_mat
				_hero_3d_root.position = Vector3(0.0, 0.06, -0.18)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 12.0, "bob": 0.028, "base_scale": get_unified_hero_scale("SPEC_MIRROR")})

			_attach_cel_slashes(Color(0.45, 0.92, 1.0, 1.0), Color(0.84, 0.98, 1.0, 1.0), Color(0.78, 0.96, 1.0, 1.0), Color(0.88, 0.99, 1.0, 1.0), 0.0)

			for mi in range(2):
				var mc := _create_card_quad_node(tex_path, CARD_BACK_TEX, _accent, Vector2(0.18, 0.26))
				mc.position = Vector3((-0.50 if mi == 0 else 0.50), 0.40, 0.06)
				_hybrid_stage_root.add_child(mc)
				_hybrid_spinners.append({"node": mc, "spin_y": 140.0 if mi == 0 else -140.0, "bob": 0.08, "base_scale": 0.92})

			# 28 Faceted True-3D Shattered Crystal Shards (power_mirror_shard.glb)
			_shard_template = load(GLB_MIRROR_SHARD) as PackedScene if ResourceLoader.exists(GLB_MIRROR_SHARD) else null
			var sh_glass := _make_3d_hero_mat("res://assets/textures/power_heroes/mirror_marble_ink.png", Color(0.76, 0.97, 1.0), Color(0.14, 0.34, 0.52), 0.98, 0.88, Color(0.32, 0.78, 1.0), 0.0018)
			for si in range(28):
				var sh_nd := _shard_template.instantiate() as Node3D if _shard_template != null else _load_glb_scene(GLB_MIRROR_SHARD)
				if sh_nd != null:
					var sparts := {}
					_collect_hero_parts(sh_nd, sparts)
					for snm in sparts.keys():
						(sparts[snm] as MeshInstance3D).material_override = sh_glass
					sh_nd.visible = false
					_hybrid_stage_root.add_child(sh_nd)
					_mirror_shards_3d.append({
						"node": sh_nd,
						"angle": float(si) * (TAU / 28.0) + _rng.randf_range(-0.2, 0.2),
						"rad": _rng.randf_range(0.30, 0.94),
						"spd": _rng.randf_range(0.75, 1.45),
						"phase": _rng.randf(),
					})

		"SPEC_ALCHEMIST":
			# Sculpted True-3D Brass/Copper Alchemy Crucible + Counter-Rotating 3D Astrolabe + Bubbling Emerald Elixir
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_ALCHEMIST_CRUCIBLE)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var br_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(0.98, 0.86, 0.44), Color(0.22, 0.14, 0.05), 0.85, 0.65, Color.BLACK, 0.0024)
				var cop_m := _make_3d_hero_mat("res://assets/textures/power_heroes/copper_alembic_ink.png", Color(0.96, 0.68, 0.42), Color(0.24, 0.10, 0.05), 0.82, 0.62, Color.BLACK, 0.0022)
				var ret_glass := ShaderMaterial.new()
				ret_glass.shader = SHADER_GLASS_3D
				ret_glass.set_shader_parameter("glass_tint", Color(0.62, 1.0, 0.72, 1.0))
				ret_glass.set_shader_parameter("base_alpha", 0.28)
				_fluid_mat = ShaderMaterial.new()
				_fluid_mat.shader = SHADER_FLUID_3D
				_fluid_mat.set_shader_parameter("meniscus_radius", 0.155)
				_fluid_mat.set_shader_parameter("slosh_amp", 0.020)
				_fluid_mat.set_shader_parameter("slosh_freq", 8.5)
				_fluid_mat.set_shader_parameter("base_color", Color(0.18, 0.88, 0.34, 1.0))
				_fluid_mat.set_shader_parameter("deep_color", Color(0.04, 0.28, 0.10, 1.0))
				_fluid_mat.set_shader_parameter("rim_glow", Color(0.76, 1.0, 0.38, 1.0))
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "CrucibleBowl":
						mi.material_override = br_m
					elif nm == "CopperTubes":
						mi.material_override = cop_m
					elif nm == "AstrolabeOuter":
						mi.material_override = br_m
						mi.position = Vector3(0.0, 0.24, 0.0)
						_hybrid_spinners.append({"node": mi, "spin_y": 145.0, "bob": 0.02})
					elif nm == "AstrolabeInner":
						mi.material_override = br_m
						mi.position = Vector3(0.0, 0.36, 0.0)
						_hybrid_spinners.append({"node": mi, "spin_y": -185.0, "bob": 0.02})
					elif nm == "GlassRetort":
						mi.material_override = ret_glass
					elif nm == "ElixirLiquidSurface":
						mi.material_override = _fluid_mat
				_hero_3d_root.position = Vector3(0.0, 0.06, -0.06)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 12.0, "bob": 0.02, "base_scale": get_unified_hero_scale("SPEC_ALCHEMIST")})

			# 18 Bubbling Emerald Sculpted 3D Elixir Droplets popping out of crucible (zero SphereMesh!)
			var ed_tmpl: PackedScene = load(GLB_LIQUID_DROP) as PackedScene if ResourceLoader.exists(GLB_LIQUID_DROP) else null
			var ed_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/copper_alembic_ink.png", Color(0.45, 1.0, 0.42), Color(0.04, 0.24, 0.08), 0.92, 0.84, Color(0.32, 0.96, 0.30), 0.0014)
			for di in range(18):
				var ed := ed_tmpl.instantiate() as Node3D if ed_tmpl != null else _load_glb_scene(GLB_LIQUID_DROP)
				if ed != null:
					var edp := {}
					_collect_hero_parts(ed, edp)
					for ednm in edp.keys():
						(edp[ednm] as MeshInstance3D).material_override = ed_mat
					ed.visible = false
					_hybrid_stage_root.add_child(ed)
					_alc_elixir_drops.append({
						"node": ed,
						"angle": float(di) * (TAU / 18.0),
						"rad": _rng.randf_range(0.05, 0.16),
						"spd": _rng.randf_range(0.85, 1.5),
						"phase": _rng.randf(),
					})

			# Added surrounding alchemy halo vapor, carved rune ring & rising hand-drawn ink sparks
			for ai in range(3):
				var is_rune := (ai == 1)
				var m_cfg := _make_cel_quad(
					TEX_IMPACT_SHEET if is_rune else TEX_MIST_SHEET,
					Vector2(4.0, 4.0),
					1.08 - float(ai) * 0.18,
					1.08 - float(ai) * 0.18,
					Color(0.56, 0.98, 0.44, 1.0) if ai != 2 else Color(1.0, 0.86, 0.34, 1.0),
					Color(0.76, 1.0, 0.68, 0.82),
					2.1 if is_rune else 1.25,
					1.9 + float(ai) * 2.5,
					2 + ai
				)
				var mi := m_cfg["node"] as MeshInstance3D
				var mmat := m_cfg["mat"] as ShaderMaterial
				mmat.set_shader_parameter("loop_sheet", 1.0)
				mmat.set_shader_parameter("blend_next", 0.55)
				mi.position = Vector3(0.0, 0.08 + float(ai) * 0.14, 0.0)
				mi.rotation_degrees = Vector3(-90.0, float(ai) * 40.0, 0.0)
				_hybrid_stage_root.add_child(mi)
				_alc_mist_rings.append({"node": mi, "mat": mmat, "spin": (90.0 if ai % 2 == 0 else -110.0)})

			var alc_slash := _make_cel_quad(TEX_SLASH_SHEET, Vector2(6.0, 4.0), 1.05, 1.05, Color(0.45, 0.96, 0.48, 1.0), Color(0.84, 1.0, 0.72, 1.0), 2.35, 5.4, 4)
			_cel_slash_a = alc_slash["node"] as MeshInstance3D
			_cel_slash_a_mat = alc_slash["mat"] as ShaderMaterial
			_cel_slash_a_mat.set_shader_parameter("royal_shift", 0.0)
			_cel_slash_a.position = _impact_pos + Vector3(0.0, 0.04, 0.06)
			_cel_slash_a.rotation_degrees = Vector3(-84.0, 24.0, -12.0)
			_cel_slash_a.visible = false
			_fx_root.add_child(_cel_slash_a)

			# 28 Hand-Drawn Golden Ink Sparks rising cleanly (NO SphereMesh balls!)
			for si in range(28):
				var ic := _make_cel_quad(TEX_INK_SPARKS_SHEET, Vector2(4.0, 4.0), 0.16, 0.16, Color(1.0, 0.88, 0.34, 1.0), Color(1.0, 0.92, 0.55, 1.0), 2.30, float(si) * 0.4, 6)
				var nd := ic["node"] as MeshInstance3D
				var smat := ic["mat"] as ShaderMaterial
				smat.set_shader_parameter("royal_shift", 1.0)
				smat.set_shader_parameter("frame_index", float((si % 8) + 2))
				nd.visible = false
				_hybrid_stage_root.add_child(nd)
				_hybrid_motes.append({
					"node": nd,
					"mat": smat,
					"pattern": "rise",
					"angle": float(si) * (TAU / 28.0) + _rng.randf_range(-0.2, 0.2),
					"rad": _rng.randf_range(0.24, 0.86),
					"spd": _rng.randf_range(0.8, 1.6),
					"phase": _rng.randf(),
				})

		"SPEC_ORACLE":
			# Sculpted True-3D Celestial Sunburst Eye + Opening Hinged Eyelids + Orbiting Runic Sparks
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_ORACLE_EYE)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var sun_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.02, 0.88, 0.44), Color(0.24, 0.16, 0.05), 0.90, 0.72, Color(0.18, 0.12, 0.02), 0.0024)
				var eye_m := _make_3d_hero_mat("res://assets/textures/power_heroes/bone_ivory_ink.png", Color(0.98, 0.96, 1.0), Color(0.20, 0.16, 0.34), 0.72, 0.78, Color(0.10, 0.18, 0.24), 0.0020)
				var pup_m := _make_3d_hero_mat("res://assets/textures/power_heroes/mirror_marble_ink.png", Color(0.45, 0.98, 0.86), Color(0.16, 0.04, 0.32), 0.96, 0.88, Color(0.32, 0.94, 0.78), 0.0018)
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "Eyeball":
						mi.material_override = eye_m
					elif nm == "CrystalPupil":
						mi.material_override = pup_m
					else:
						mi.material_override = sun_m
				_hero_3d_root.position = Vector3(0.0, 0.48, -0.18)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 14.0, "bob": 0.045, "base_scale": get_unified_hero_scale("SPEC_ORACLE")})
			_attach_cel_slashes(Color(0.38, 0.98, 0.84, 1.0), Color(0.84, 1.0, 0.94, 1.0), Color(0.76, 0.56, 1.0, 1.0), Color(0.94, 0.84, 1.0, 1.0), 0.4)
			var o_shard_m := _make_3d_hero_mat("res://assets/textures/power_heroes/mirror_marble_ink.png", Color(0.45, 0.98, 0.86), Color(0.14, 0.10, 0.28), 0.92, 0.84, Color(0.28, 0.88, 0.74), 0.0016)
			_spawn_glb_motes(_hybrid_stage_root, GLB_MIRROR_SHARD, 14, o_shard_m, "orbit", 0.52)
			for si in range(18):
				var ic := _make_cel_quad(TEX_INK_SPARKS_SHEET, Vector2(4.0, 4.0), 0.16, 0.16, Color(0.45, 0.98, 0.86, 1.0), Color(1.0, 0.92, 0.65, 1.0), 2.35, float(si) * 0.4, 6)
				var nd := ic["node"] as MeshInstance3D
				var smat := ic["mat"] as ShaderMaterial
				smat.set_shader_parameter("royal_shift", 0.5)
				smat.set_shader_parameter("frame_index", float((si % 8) + 2))
				nd.visible = false
				_hybrid_stage_root.add_child(nd)
				_hybrid_motes.append({"node": nd, "mat": smat, "is_cel": true, "pattern": "orbit", "angle": float(si) * (TAU / 18.0), "rad": _rng.randf_range(0.32, 0.88), "spd": _rng.randf_range(0.8, 1.5), "phase": _rng.randf()})

		"SPEC_MIDAS":
			# Sculpted True-3D Gilded Knight Gauntlet + Molten Gold Fluid + 26 Showering 3D Florins + Molten Drops
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_MIDAS_GAUNTLET)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var gld_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.06, 0.88, 0.34), Color(0.28, 0.16, 0.03), 0.94, 0.78, Color(0.26, 0.18, 0.02), 0.0024)
				_fluid_mat = ShaderMaterial.new()
				_fluid_mat.shader = SHADER_FLUID_3D
				_fluid_mat.set_shader_parameter("meniscus_radius", 0.16)
				_fluid_mat.set_shader_parameter("slosh_amp", 0.024)
				_fluid_mat.set_shader_parameter("slosh_freq", 7.6)
				_fluid_mat.set_shader_parameter("base_color", Color(1.0, 0.78, 0.14, 1.0))
				_fluid_mat.set_shader_parameter("deep_color", Color(0.45, 0.24, 0.02, 1.0))
				_fluid_mat.set_shader_parameter("rim_glow", Color(1.0, 0.96, 0.54, 1.0))
				var knuckle_xform := {
					"ThumbFinger":  {"pos": Vector3(-0.082, 0.165, 0.025), "rot": Vector3(-14.0, 28.0, 44.0)},
					"IndexFinger":  {"pos": Vector3(-0.056, 0.246, 0.012), "rot": Vector3(12.0, 0.0, 12.0)},
					"MiddleFinger": {"pos": Vector3(-0.018, 0.252, 0.012), "rot": Vector3(14.0, 0.0, 3.0)},
					"RingFinger":   {"pos": Vector3(0.020, 0.248, 0.012),  "rot": Vector3(13.0, 0.0, -5.0)},
					"PinkyFinger":  {"pos": Vector3(0.056, 0.238, 0.012),  "rot": Vector3(10.0, 0.0, -14.0)},
				}
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "MoltenGoldSurface":
						mi.material_override = _fluid_mat
					else:
						mi.material_override = gld_m
					if knuckle_xform.has(nm):
						var kf: Dictionary = knuckle_xform[nm]
						mi.position = kf["pos"] as Vector3
						mi.rotation_degrees = kf["rot"] as Vector3
						mi.set_meta("base_rx", mi.rotation_degrees.x)
				_hero_3d_root.position = Vector3(0.0, 0.38, -0.14)
				_hero_3d_root.rotation_degrees = Vector3(14.0, 12.0, 0.0)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 16.0, "bob": 0.04, "base_scale": get_unified_hero_scale("SPEC_MIDAS")})
			_attach_cel_slashes(Color(1.0, 0.84, 0.24, 1.0), Color(1.0, 0.94, 0.68, 1.0), Color(1.0, 0.68, 0.14, 1.0), Color(1.0, 0.88, 0.50, 1.0), 1.0)
			var florin_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.06, 0.90, 0.32), Color(0.28, 0.18, 0.02), 0.96, 0.82, Color(0.42, 0.30, 0.04), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_GOLD_FLORIN, 26, florin_mat, "rain_bounce", 0.78)
			var m_drop_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.0, 0.84, 0.18), Color(0.32, 0.16, 0.02), 0.96, 0.84, Color(0.75, 0.52, 0.06), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_LIQUID_DROP, 14, m_drop_mat, "rain_bounce", 0.88)
			for si in range(12):
				var ic := _make_cel_quad(TEX_INK_SPARKS_SHEET, Vector2(4.0, 4.0), 0.16, 0.16, Color(1.0, 0.88, 0.34, 1.0), Color(1.0, 0.94, 0.65, 1.0), 2.35, float(si) * 0.5, 6)
				var nd := ic["node"] as MeshInstance3D
				var smat := ic["mat"] as ShaderMaterial
				smat.set_shader_parameter("royal_shift", 1.0)
				smat.set_shader_parameter("frame_index", float((si % 8) + 2))
				nd.visible = false
				_hybrid_stage_root.add_child(nd)
				_hybrid_motes.append({"node": nd, "mat": smat, "is_cel": true, "pattern": "rise", "angle": float(si) * (TAU / 12.0), "rad": _rng.randf_range(0.26, 0.86), "spd": _rng.randf_range(0.9, 1.6), "phase": _rng.randf()})

		"SPEC_JESTER":
			# Sculpted True-3D Venetian Jester Mask + Swinging 3-Horn Fool's Cap + 6 Swirling 3D Cards + Bell Motes
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_JESTER_MASK)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var mask_m := _make_3d_hero_mat("res://assets/textures/power_heroes/bone_ivory_ink.png", Color(1.0, 0.94, 0.88), Color(0.22, 0.08, 0.24), 0.72, 0.65, Color.BLACK, 0.0024)
				var silk_m := _make_3d_hero_mat("res://assets/textures/power_heroes/jester_brocade_ink.png", Color(1.04, 0.86, 0.96), Color(0.24, 0.04, 0.22), 0.62, 0.68, Color(0.28, 0.05, 0.24), 0.0024)
				var bell_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.04, 0.88, 0.36), Color(0.26, 0.16, 0.04), 0.94, 0.78, Color(0.28, 0.20, 0.04), 0.0020)
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "JesterCap":
						mi.material_override = silk_m
					elif nm == "JesterBells":
						mi.material_override = bell_m
					else:
						mi.material_override = mask_m
				_hero_3d_root.position = Vector3(0.0, 0.38, -0.16)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 20.0, "bob": 0.055, "base_scale": get_unified_hero_scale("SPEC_JESTER")})
			for psi in range(4):
				var str_qm := QuadMesh.new()
				str_qm.size = Vector2(0.007, 0.66)
				var str_mi := MeshInstance3D.new()
				str_mi.mesh = str_qm
				var str_mat := StandardMaterial3D.new()
				str_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				str_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				str_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				str_mat.albedo_color = Color(1.0, 0.78, 0.30, 0.88) if psi % 2 == 0 else Color(0.98, 0.24, 0.56, 0.88)
				str_mat.emission_enabled = true
				str_mat.emission = str_mat.albedo_color
				str_mat.emission_energy_multiplier = 1.4
				str_mi.material_override = str_mat
				var sx := lerpf(-0.28, 0.28, float(psi) / 3.0)
				str_mi.position = Vector3(sx, 0.72, -0.18 + float(psi % 2) * 0.04)
				str_mi.rotation_degrees = Vector3(0.0, 0.0, (float(psi) - 1.5) * 6.5)
				_hybrid_stage_root.add_child(str_mi)
				_hybrid_spinners.append({"node": str_mi, "spin_z": 4.2 if psi % 2 == 0 else -4.2, "bob": 0.035, "phase": float(psi) * 0.9})
			_attach_cel_slashes(Color(0.96, 0.42, 0.92, 1.0), Color(1.0, 0.78, 0.96, 1.0), Color(1.0, 0.84, 0.28, 1.0), Color(1.0, 0.94, 0.65, 1.0), 0.5)
			for ci in range(6):
				var a := float(ci) * (TAU / 6.0)
				var jc := _create_card_quad_node(CARD_BACK_TEX, CARD_BACK_TEX, _accent if ci % 2 == 0 else Color(1.0, 0.82, 0.28), Vector2(0.14, 0.20))
				jc.position = Vector3(cos(a) * 0.58, 0.38 + float(ci % 3) * 0.10, -0.20 + sin(a) * 0.30)
				_hybrid_stage_root.add_child(jc)
				_hybrid_spinners.append({"node": jc, "spin_y": 240.0, "bob": 0.10, "phase": a, "base_scale": 0.88})
			var j_coin_m := _make_3d_hero_mat("res://assets/textures/power_heroes/jester_silk_ink.png", Color(0.98, 0.48, 0.94), Color(0.24, 0.04, 0.26), 0.88, 0.76, Color(0.55, 0.14, 0.52), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_GOLD_FLORIN, 16, j_coin_m, "burst", 0.72)

		"SPEC_HEX":
			# Sculpted True-3D Forged Cursed Grimoire + Snapping Chains + 22 Launching 3D Obsidian Curse Thorns
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_HEX_GRIMOIRE)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var book_m := _make_3d_hero_mat("res://assets/textures/power_heroes/obsidian_iron_ink.png", Color(0.56, 0.26, 0.88), Color(0.08, 0.02, 0.14), 0.72, 0.74, Color(0.32, 0.08, 0.62), 0.0024)
				var page_m := _make_3d_hero_mat("res://assets/textures/power_heroes/grimoire_parchment_ink.png", Color(0.98, 0.94, 0.84), Color(0.16, 0.10, 0.22), 0.36, 0.38, Color.BLACK, 0.0018)
				var chn_m := _make_3d_hero_mat("res://assets/textures/power_heroes/storm_steel_ink.png", Color(0.68, 0.72, 0.86), Color(0.10, 0.08, 0.18), 0.90, 0.70, Color(0.18, 0.06, 0.32), 0.0020)
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "BookPages":
						mi.material_override = page_m
					elif nm == "IronChains":
						mi.material_override = chn_m
					else:
						mi.material_override = book_m
				_hero_3d_root.position = Vector3(0.0, 0.44, -0.14)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 14.0, "bob": 0.045, "base_scale": get_unified_hero_scale("SPEC_HEX")})
			_attach_cel_slashes(Color(0.68, 0.28, 1.0, 1.0), Color(0.88, 0.68, 1.0, 1.0), Color(0.45, 0.16, 0.85, 1.0), Color(0.82, 0.56, 1.0, 1.0), 0.0)
			for ai in range(2):
				var is_rune := (ai == 1)
				var m_cfg := _make_cel_quad(TEX_IMPACT_SHEET if is_rune else TEX_MIST_SHEET, Vector2(4.0, 4.0), 1.08 - float(ai) * 0.18, 1.08 - float(ai) * 0.18, Color(0.68, 0.28, 1.0, 1.0), Color(0.84, 0.64, 1.0, 0.82), 2.1 if is_rune else 1.25, 2.3 + float(ai) * 2.1, 2 + ai)
				var mi := m_cfg["node"] as MeshInstance3D
				var mmat := m_cfg["mat"] as ShaderMaterial
				mmat.set_shader_parameter("loop_sheet", 1.0)
				mmat.set_shader_parameter("blend_next", 0.55)
				mi.position = Vector3(0.0, 0.08 + float(ai) * 0.14, 0.0)
				mi.rotation_degrees = Vector3(-90.0, float(ai) * 45.0, 0.0)
				_hybrid_stage_root.add_child(mi)
				_alc_mist_rings.append({"node": mi, "mat": mmat, "spin": (85.0 if ai % 2 == 0 else -110.0)})
			var thorn_m := _make_3d_hero_mat("res://assets/textures/power_heroes/obsidian_iron_ink.png", Color(0.76, 0.32, 1.0), Color(0.10, 0.02, 0.18), 0.88, 0.80, Color(0.48, 0.12, 0.82), 0.0018)
			_spawn_glb_motes(_hybrid_stage_root, GLB_HEX_THORN, 22, thorn_m, "strike", 0.92)

		"SPEC_MAGNET":
			# Sculpted True-3D Black-Steel & Copper Runic Horseshoe Magnet + Dynamic Flux Arcs + Attracted Cards
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_RUNE_MAGNET)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var mag_m := _make_3d_hero_mat("res://assets/textures/power_heroes/obsidian_iron_ink.png", Color(0.62, 0.72, 0.86), Color(0.08, 0.10, 0.16), 0.90, 0.70, Color.BLACK, 0.0024)
				var coil_m := _make_3d_hero_mat("res://assets/textures/power_heroes/copper_alembic_ink.png", Color(1.0, 0.70, 0.42), Color(0.24, 0.10, 0.04), 0.88, 0.68, Color.BLACK, 0.0020)
				var pol_n_m := _make_3d_hero_mat("res://assets/textures/relics/blood_wine_ink.png", Color(1.0, 0.28, 0.34), Color(0.28, 0.02, 0.04), 0.95, 0.86, Color(0.95, 0.22, 0.28), 0.0018)
				var pol_s_m := _make_3d_hero_mat("res://assets/textures/power_heroes/storm_steel_ink.png", Color(0.32, 0.94, 1.0), Color(0.04, 0.18, 0.32), 0.95, 0.86, Color(0.28, 0.88, 1.0), 0.0018)
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "CopperCoils":
						mi.material_override = coil_m
					elif nm == "PoleNorth":
						mi.material_override = pol_n_m
					elif nm == "PoleSouth":
						mi.material_override = pol_s_m
					else:
						mi.material_override = mag_m
				_hero_3d_root.position = Vector3(0.0, 0.46, -0.14)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 18.0, "bob": 0.05, "base_scale": get_unified_hero_scale("SPEC_MAGNET")})
			_magnet_arcs_mesh = ImmediateMesh.new()
			_magnet_arcs_inst = MeshInstance3D.new()
			_magnet_arcs_inst.mesh = _magnet_arcs_mesh
			var arc_mat := StandardMaterial3D.new()
			arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			arc_mat.vertex_color_use_as_albedo = true
			arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_magnet_arcs_inst.material_override = arc_mat
			_hybrid_stage_root.add_child(_magnet_arcs_inst)
			_attach_cel_slashes(Color(0.94, 0.34, 0.38, 1.0), Color(1.0, 0.72, 0.75, 1.0), Color(0.32, 0.92, 1.0, 1.0), Color(0.84, 0.98, 1.0, 1.0), 0.0)
			for ai in range(5):
				var ac := _create_card_quad_node(CARD_BACK_TEX, tex_path, _accent, Vector2(0.13, 0.19))
				ac.position = Vector3((float(ai) - 2.0) * 0.26, 0.32, -0.45)
				_hybrid_stage_root.add_child(ac)
				_hybrid_spinners.append({"node": ac, "spin_y": 180.0, "bob": 0.08, "phase": float(ai)})
			for si in range(22):
				var col_sp := Color(0.35, 0.92, 1.0, 1.0) if si % 2 == 0 else Color(1.0, 0.32, 0.38, 1.0)
				var ic := _make_cel_quad(TEX_INK_SPARKS_SHEET, Vector2(4.0, 4.0), 0.16, 0.16, col_sp, Color(0.96, 0.96, 1.0, 1.0), 2.35, float(si) * 0.4, 6)
				var nd := ic["node"] as MeshInstance3D
				var smat := ic["mat"] as ShaderMaterial
				smat.set_shader_parameter("frame_index", float((si % 8) + 2))
				nd.visible = false
				_hybrid_stage_root.add_child(nd)
				_hybrid_motes.append({"node": nd, "mat": smat, "is_cel": true, "pattern": "orbit", "angle": float(si) * (TAU / 22.0), "rad": _rng.randf_range(0.28, 0.88), "spd": _rng.randf_range(0.9, 1.7), "phase": _rng.randf()})

		"SPEC_SHIELD":
			# Twin Sculpted True-3D Gothic Pavise Shields + Heavy Slam Sparks & Golden Rune Shards
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_IRON_BASTION)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var steel_m := _make_3d_hero_mat("res://assets/textures/power_heroes/storm_steel_ink.png", Color(0.76, 0.92, 1.0), Color(0.08, 0.16, 0.28), 0.92, 0.76, Color(0.10, 0.34, 0.56), 0.0024)
				var gld_cr_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.06, 0.88, 0.38), Color(0.26, 0.16, 0.04), 0.96, 0.80, Color(0.32, 0.22, 0.04), 0.0020)
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "GildedCrosses":
						mi.material_override = gld_cr_m
					else:
						mi.material_override = steel_m
				_hero_3d_root.position = Vector3(0.0, 0.04, 0.02)
				_hybrid_stage_root.add_child(_hero_3d_root)
			_attach_cel_slashes(Color(0.50, 0.90, 1.0, 1.0), Color(0.84, 0.98, 1.0, 1.0), Color(1.0, 0.86, 0.36, 1.0), Color(1.0, 0.94, 0.65, 1.0), 0.5)
			var sh_splinter_m := _make_3d_hero_mat("res://assets/textures/power_heroes/dark_ash_wood_ink.png", Color(1.0, 0.84, 0.42), Color(0.18, 0.12, 0.06), 0.72, 0.64, Color(0.32, 0.22, 0.06), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_MIRROR_SHARD, 12, sh_splinter_m, "burst", 0.55)
			for si in range(20):
				var ic := _make_cel_quad(TEX_INK_SPARKS_SHEET, Vector2(4.0, 4.0), 0.16, 0.16, Color(1.0, 0.86, 0.36, 1.0), Color(0.92, 0.98, 1.0, 1.0), 2.35, float(si) * 0.4, 6)
				var nd := ic["node"] as MeshInstance3D
				var smat := ic["mat"] as ShaderMaterial
				smat.set_shader_parameter("royal_shift", 0.8)
				smat.set_shader_parameter("frame_index", float((si % 8) + 2))
				nd.visible = false
				_hybrid_stage_root.add_child(nd)
				_hybrid_motes.append({"node": nd, "mat": smat, "is_cel": true, "pattern": "rise", "angle": float(si) * (TAU / 20.0), "rad": _rng.randf_range(0.28, 0.86), "spd": _rng.randf_range(0.8, 1.5), "phase": _rng.randf()})

		"SPEC_GAMBLER":
			# Spinning True-3D Fortune Wheel + Foreground Tumbling Bone Dice + Showering 3D Florins
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_GAMBLER_WHEEL)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var wh_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.04, 0.84, 0.32), Color(0.26, 0.14, 0.03), 0.92, 0.74, Color(0.24, 0.16, 0.03), 0.0024)
				for nm in _hero_3d_parts.keys():
					(_hero_3d_parts[nm] as MeshInstance3D).material_override = wh_m
				_hero_3d_root.position = Vector3(0.0, 0.46, -0.24)
				_hybrid_stage_root.add_child(_hero_3d_root)
			_gambler_dice_root = _load_glb_scene(GLB_GAMBLER_DICE)
			if _gambler_dice_root != null:
				var dparts := {}
				_collect_hero_parts(_gambler_dice_root, dparts)
				var bone_m := _make_3d_hero_mat("res://assets/textures/power_heroes/bone_ivory_ink.png", Color(1.0, 0.96, 0.86), Color(0.24, 0.16, 0.08), 0.68, 0.56, Color.BLACK, 0.0022)
				var pip_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.0, 0.86, 0.24), Color(0.28, 0.16, 0.02), 0.96, 0.82, Color(0.42, 0.28, 0.04), 0.0014)
				for dnm in dparts.keys():
					(dparts[dnm] as MeshInstance3D).material_override = pip_m if "Pips" in dnm else bone_m
				_gambler_dice_root.position = Vector3(0.0, 0.14, 0.02)
				_hybrid_stage_root.add_child(_gambler_dice_root)
			_attach_cel_slashes(Color(1.0, 0.78, 0.28, 1.0), Color(1.0, 0.94, 0.68, 1.0), Color(0.95, 0.34, 0.34, 1.0), Color(1.0, 0.82, 0.72, 1.0), 1.0)
			var gf_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.04, 0.86, 0.28), Color(0.28, 0.16, 0.02), 0.95, 0.80, Color(0.38, 0.26, 0.04), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_GOLD_FLORIN, 20, gf_mat, "rain_bounce", 0.74)
			# Epic Sky-to-Table 56-Dice Rain (D3 SPEC_GAMBLER)
			_gambler_rain_dice.clear()
			var d_tmpl: PackedScene = load(GLB_GAMBLER_DICE) as PackedScene if ResourceLoader.exists(GLB_GAMBLER_DICE) else null
			for di in range(56):
				var rd := d_tmpl.instantiate() as Node3D if d_tmpl != null else _load_glb_scene(GLB_GAMBLER_DICE)
				if rd != null:
					var dp := {}
					_collect_hero_parts(rd, dp)
					for dnm in dp.keys():
						(dp[dnm] as MeshInstance3D).material_override = gf_mat
					rd.visible = false
					_hybrid_stage_root.add_child(rd)
					_gambler_rain_dice.append({
						"node": rd,
						"x": _rng.randf_range(-0.95, 0.95),
						"z": _rng.randf_range(-0.56, 0.56),
						"phase": float(di) * 0.024,
						"spin": Vector3(_rng.randf_range(380, 680), _rng.randf_range(340, 620), _rng.randf_range(300, 560)),
					})

		"SPEC_PLAGUE":
			# Sculpted True-3D Plague Doctor Mask + Crystal Lenses + 24 Erupting 3D Icicle Spikes + Blizzard Mist
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_FROST_PLAGUE)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var pmask_m := _make_3d_hero_mat("res://assets/textures/power_heroes/obsidian_iron_ink.png", Color(0.46, 0.56, 0.66), Color(0.04, 0.10, 0.16), 0.72, 0.68, Color(0.06, 0.22, 0.30), 0.0024)
				var icrc_m := _make_3d_hero_mat("res://assets/textures/power_heroes/frost_ice_crystal_ink.png", Color(0.66, 0.98, 1.0), Color(0.10, 0.36, 0.48), 0.96, 0.88, Color(0.38, 0.94, 0.86), 0.0018)
				var lens_g := ShaderMaterial.new()
				lens_g.shader = SHADER_GLASS_3D
				lens_g.set_shader_parameter("glass_tint", Color(0.46, 0.98, 0.82, 1.0))
				lens_g.set_shader_parameter("base_alpha", 0.58)
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "CrystalLenses":
						mi.material_override = lens_g
					elif nm == "FrostCrown":
						mi.material_override = icrc_m
					else:
						mi.material_override = pmask_m
				_hero_3d_root.position = Vector3(0.0, 0.42, -0.14)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 14.0, "bob": 0.045, "base_scale": get_unified_hero_scale("SPEC_PLAGUE")})
			# Bleach Captain Hitsugaya Daiguren Hyorinmaru 4-Petal Ice Flower Halo (cleanly behind 3D mask!)
			var ice_fl := _spawn_c4_25d_quad("res://assets/textures/power_c4/plague_ice_flower_25d.png", Vector2(1.12, 1.12), Vector3(0.0, 0.46, -0.44), Color(0.45, 0.96, 1.0))
			if ice_fl != null:
				_hybrid_stage_root.add_child(ice_fl)
				_hybrid_spinners.append({"node": ice_fl, "spin_z": 48.0, "bob": 0.02, "base_scale": 1.0})
			_attach_cel_slashes(Color(0.42, 0.94, 0.72, 1.0), Color(0.78, 1.0, 0.92, 1.0), Color(0.58, 0.96, 1.0, 1.0), Color(0.86, 1.0, 1.0, 1.0), 0.0)
			for ai in range(2):
				var is_rune := (ai == 1)
				var m_cfg := _make_cel_quad(TEX_IMPACT_SHEET if is_rune else TEX_MIST_SHEET, Vector2(4.0, 4.0), 1.08 - float(ai) * 0.18, 1.08 - float(ai) * 0.18, Color(0.42, 0.94, 0.78, 1.0), Color(0.76, 1.0, 0.94, 0.82), 2.0 if is_rune else 1.25, 3.1 + float(ai) * 2.0, 2 + ai)
				var mi := m_cfg["node"] as MeshInstance3D
				var mmat := m_cfg["mat"] as ShaderMaterial
				mmat.set_shader_parameter("loop_sheet", 1.0)
				mmat.set_shader_parameter("blend_next", 0.55)
				mi.position = Vector3(0.0, 0.08 + float(ai) * 0.14, 0.0)
				mi.rotation_degrees = Vector3(-90.0, float(ai) * 40.0, 0.0)
				_hybrid_stage_root.add_child(mi)
				_alc_mist_rings.append({"node": mi, "mat": mmat, "spin": (85.0 if ai % 2 == 0 else -105.0)})
			var ice_sh_m := _make_3d_hero_mat("res://assets/textures/power_heroes/frost_ice_crystal_ink.png", Color(0.62, 0.98, 1.0), Color(0.08, 0.34, 0.48), 0.98, 0.88, Color(0.32, 0.92, 0.94), 0.0018)
			_spawn_glb_motes(_hybrid_stage_root, GLB_ICICLE_SHARD, 22, ice_sh_m, "erupt", 0.90)

		"SPEC_ERA_RA":
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_ORACLE_EYE)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var ra_gold := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.08, 0.88, 0.30), Color(0.32, 0.18, 0.02), 0.96, 0.85, Color(0.45, 0.30, 0.04), 0.0024)
				for nm in _hero_3d_parts.keys():
					(_hero_3d_parts[nm] as MeshInstance3D).material_override = ra_gold
				_hero_3d_root.position = Vector3(0.0, 0.48, -0.14)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 28.0, "bob": 0.05, "base_scale": get_unified_hero_scale("SPEC_ERA_RA")})
			_attach_cel_slashes(Color(1.0, 0.84, 0.22, 1.0), Color(1.0, 0.96, 0.72, 1.0), Color(1.0, 0.56, 0.14, 1.0), Color(1.0, 0.88, 0.46, 1.0), 1.0)
			var ra_fl := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.08, 0.88, 0.28), Color(0.30, 0.18, 0.02), 0.95, 0.82, Color(0.55, 0.35, 0.04), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_GOLD_FLORIN, 18, ra_fl, "rise", 0.75)

		"SPEC_ERA_AQUILA":
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_IRON_BASTION)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var aq_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/royal_crimson_velvet_ink.png", Color(0.98, 0.28, 0.24), Color(0.28, 0.04, 0.04), 0.85, 0.75, Color(0.35, 0.08, 0.04), 0.0024)
				for nm in _hero_3d_parts.keys():
					(_hero_3d_parts[nm] as MeshInstance3D).material_override = aq_mat
				_hero_3d_root.position = Vector3(0.0, 0.10, -0.14)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 18.0, "bob": 0.04, "base_scale": get_unified_hero_scale("SPEC_ERA_AQUILA")})
			_attach_cel_slashes(Color(1.0, 0.30, 0.24, 1.0), Color(1.0, 0.84, 0.32, 1.0), Color(0.92, 0.18, 0.18, 1.0), Color(1.0, 0.76, 0.38, 1.0), 1.0)
			var aq_sp := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.04, 0.86, 0.34), Color(0.28, 0.16, 0.02), 0.94, 0.82, Color(0.34, 0.22, 0.04), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_GOLD_FLORIN, 16, aq_sp, "orbit", 0.72)

		"SPEC_ERA_GOLEM":
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_MIDAS_GAUNTLET)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var go_mat := _make_3d_hero_mat("res://assets/textures/relics/relic_stone_normal.png", Color(0.86, 0.48, 0.24), Color(0.24, 0.08, 0.02), 0.78, 0.45, Color(0.45, 0.18, 0.04), 0.0026)
				for nm in _hero_3d_parts.keys():
					(_hero_3d_parts[nm] as MeshInstance3D).material_override = go_mat
				_hero_3d_root.position = Vector3(0.0, 0.38, -0.14)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 14.0, "bob": 0.035, "base_scale": get_unified_hero_scale("SPEC_ERA_GOLEM")})
			_attach_cel_slashes(Color(0.98, 0.56, 0.18, 1.0), Color(1.0, 0.86, 0.44, 1.0), Color(0.84, 0.34, 0.12, 1.0), Color(1.0, 0.74, 0.34, 1.0), 1.0)
			var go_sh := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.0, 0.70, 0.24), Color(0.26, 0.12, 0.02), 0.92, 0.70, Color(0.48, 0.24, 0.02), 0.0016)
			_spawn_glb_motes(_hybrid_stage_root, GLB_HEX_THORN, 16, go_sh, "erupt", 0.78)

		"SPEC_ERA_KRAKEN":
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_FROST_PLAGUE)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var kr_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/frost_ice_crystal_ink.png", Color(0.18, 0.86, 0.76), Color(0.04, 0.22, 0.24), 0.94, 0.82, Color(0.12, 0.55, 0.52), 0.0022)
				for nm in _hero_3d_parts.keys():
					(_hero_3d_parts[nm] as MeshInstance3D).material_override = kr_mat
				_hero_3d_root.position = Vector3(0.0, 0.42, -0.14)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 24.0, "bob": 0.05, "base_scale": get_unified_hero_scale("SPEC_ERA_KRAKEN")})
			_attach_cel_slashes(Color(0.18, 0.88, 0.78, 1.0), Color(0.76, 1.0, 0.94, 1.0), Color(0.12, 0.54, 0.62, 1.0), Color(0.55, 0.96, 0.92, 1.0), 1.0)
			var kr_sh := _make_3d_hero_mat("res://assets/textures/power_heroes/frost_ice_crystal_ink.png", Color(0.24, 0.92, 0.84), Color(0.04, 0.26, 0.28), 0.96, 0.86, Color(0.18, 0.65, 0.60), 0.0016)
			_spawn_glb_motes(_hybrid_stage_root, GLB_ICICLE_SHARD, 18, kr_sh, "orbit", 0.82)

		"SPEC_ERA_TOMMY":
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_CHRONOS_ASTROLABE)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var tm_mat := _make_3d_hero_mat("res://assets/textures/power_heroes/royal_crimson_velvet_ink.png", Color(1.0, 0.36, 0.28), Color(0.26, 0.04, 0.04), 0.94, 0.80, Color(0.45, 0.12, 0.06), 0.0024)
				for nm in _hero_3d_parts.keys():
					(_hero_3d_parts[nm] as MeshInstance3D).material_override = tm_mat
				_hero_3d_root.position = Vector3(0.0, 0.48, -0.14)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 36.0, "bob": 0.04, "base_scale": get_unified_hero_scale("SPEC_ERA_TOMMY")})
			_attach_cel_slashes(Color(1.0, 0.34, 0.28, 1.0), Color(1.0, 0.86, 0.38, 1.0), Color(0.84, 0.18, 0.18, 1.0), Color(1.0, 0.72, 0.42, 1.0), 1.0)
			var tm_fl := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.06, 0.88, 0.34), Color(0.28, 0.16, 0.02), 0.96, 0.82, Color(0.45, 0.32, 0.05), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_GOLD_FLORIN, 20, tm_fl, "rain_bounce", 0.74)

		_:
			# SPEC_CROWN (and clean fallback): Sculpted True-3D Imperial Crown + Crossed Scepters + Wax Drops + Florin Dust
			_hero_25d_root = null
			_hero_25d_mat = null
			_hero_25d_shadow_mat = null
			_hero_3d_root = _load_glb_scene(GLB_ROYAL_CROWN)
			if _hero_3d_root != null:
				_collect_hero_parts(_hero_3d_root, _hero_3d_parts)
				var cr_gold_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.06, 0.88, 0.34), Color(0.28, 0.16, 0.02), 0.95, 0.82, Color(0.32, 0.22, 0.03), 0.0024)
				var cr_vel_m := _make_3d_hero_mat("res://assets/textures/power_heroes/royal_crimson_velvet_ink.png", Color(0.96, 0.20, 0.28), Color(0.22, 0.02, 0.04), 0.42, 0.56, Color.BLACK, 0.0020)
				var cr_gem_m := _make_3d_hero_mat("res://assets/textures/relics/blood_wine_ink.png", Color(1.0, 0.32, 0.38), Color(0.28, 0.02, 0.04), 0.98, 0.90, Color(0.95, 0.18, 0.24), 0.0016)
				for nm in _hero_3d_parts.keys():
					var mi := _hero_3d_parts[nm] as MeshInstance3D
					if nm == "VelvetCap":
						mi.material_override = cr_vel_m
					elif nm == "CrownGems":
						mi.material_override = cr_gem_m
					else:
						mi.material_override = cr_gold_m
				_hero_3d_root.position = Vector3(0.0, 0.42, -0.14)
				_hybrid_stage_root.add_child(_hero_3d_root)
				_hybrid_spinners.append({"node": _hero_3d_root, "spin_y": 16.0, "bob": 0.04, "base_scale": get_unified_hero_scale("SPEC_CROWN")})
			# Sovereign Decree Parchment + Flanking Banners cleanly clear behind the 10x Imperial Crown
			var cr_dec := _spawn_c4_25d_quad("res://assets/textures/power_c4/crown_decree_25d.png", Vector2(0.76, 0.82), Vector3(0.0, 0.44, -0.44), Color(1.0, 0.88, 0.36))
			if cr_dec != null:
				_hybrid_stage_root.add_child(cr_dec)
				_hybrid_spinners.append({"node": cr_dec, "spin_y": 0.0, "bob": 0.025, "base_scale": 1.0})
			for b_side in [-1.0, 1.0]:
				var bn_nd := _spawn_c4_25d_quad("res://assets/textures/power_c4/crown_decree_25d.png", Vector2(0.20, 0.58), Vector3(b_side * 0.64, 0.48, -0.38), Color(0.98, 0.24, 0.28))
				if bn_nd != null:
					bn_nd.rotation_degrees = Vector3(0.0, b_side * -14.0, b_side * 4.0)
					_hybrid_stage_root.add_child(bn_nd)
					_hybrid_spinners.append({"node": bn_nd, "spin_y": b_side * 5.0, "bob": 0.032, "phase": 0.6 if b_side > 0.0 else 0.0, "base_scale": 1.0})
			_attach_cel_slashes(Color(1.0, 0.88, 0.36, 1.0), Color(1.0, 0.95, 0.72, 1.0), Color(0.98, 0.24, 0.28, 1.0), Color(1.0, 0.78, 0.74, 1.0), 1.0)
			var cr_fl_m := _make_3d_hero_mat("res://assets/textures/power_heroes/gilded_brass_ink.png", Color(1.06, 0.90, 0.36), Color(0.28, 0.18, 0.03), 0.96, 0.82, Color(0.45, 0.32, 0.05), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_GOLD_FLORIN, 16, cr_fl_m, "rise", 0.68)
			var wax_m := _make_3d_hero_mat("res://assets/textures/power_heroes/royal_crimson_velvet_ink.png", Color(0.96, 0.16, 0.24), Color(0.26, 0.02, 0.04), 0.92, 0.80, Color(0.65, 0.08, 0.12), 0.0014)
			_spawn_glb_motes(_hybrid_stage_root, GLB_LIQUID_DROP, 10, wax_m, "rain_bounce", 0.95)
			for si in range(14):
				var ic := _make_cel_quad(TEX_INK_SPARKS_SHEET, Vector2(4.0, 4.0), 0.16, 0.16, Color(1.0, 0.88, 0.36, 1.0), Color(1.0, 0.94, 0.65, 1.0), 2.35, float(si) * 0.4, 6)
				var nd := ic["node"] as MeshInstance3D
				var smat := ic["mat"] as ShaderMaterial
				smat.set_shader_parameter("royal_shift", 1.0)
				smat.set_shader_parameter("frame_index", float((si % 8) + 2))
				nd.visible = false
				_hybrid_stage_root.add_child(nd)
				_hybrid_motes.append({"node": nd, "mat": smat, "is_cel": true, "pattern": "rise", "angle": float(si) * (TAU / 14.0), "rad": _rng.randf_range(0.28, 0.90), "spd": _rng.randf_range(0.8, 1.5), "phase": _rng.randf()})


func _spawn_hybrid_motes(count: int, mesh: Mesh, mesh_scale: Vector3, mat: Material, pattern: String) -> void:
	for i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.scale = mesh_scale
		mi.material_override = mat
		_apply_ink_outline(mi, 0.008)
		mi.visible = false
		_hybrid_stage_root.add_child(mi)
		_hybrid_motes.append({
			"node": mi,
			"pattern": pattern,
			"angle": float(i) * (TAU / float(maxi(1, count))) + _rng.randf_range(-0.2, 0.2),
			"rad": _rng.randf_range(0.24, 0.88),
			"spd": _rng.randf_range(0.8, 1.8),
			"phase": _rng.randf(),
		})


func _animate_hybrid_power(t: float) -> void:
	var dur_s := _get_base_duration()
	var hitstop_t := dur_s * 0.56
	_fire_beat("impact_main", 1.56, "card_ace_strike", -2.5, 1.05)
	_fire_beat("echo_climax", 2.24, "anim_sword_cleave", -4.0, 1.15)
	if not is_instance_valid(_hybrid_stage_root):
		return

	var vis_u := clampf((t - 0.55) / 0.50, 0.0, 1.0)
	var fade_at := dur_s - 0.85
	var out_u := 1.0 if t < fade_at else clampf(1.0 - (t - fade_at) / 0.80, 0.0, 1.0)
	var env := vis_u * out_u
	_hybrid_stage_root.visible = env > 0.01

	if _mirror_surface_mat != null:
		var m_burst := 0.78 + exp(-pow((t - hitstop_t) * 2.4, 2.0)) * 0.65
		_mirror_surface_mat.set_shader_parameter("time_sec", t)
		_mirror_surface_mat.set_shader_parameter("portal_intensity", m_burst)
	if _mirror_shard_surface_mat != null:
		var s_burst := 1.10 + exp(-pow((t - hitstop_t) * 2.4, 2.0)) * 0.75
		_mirror_shard_surface_mat.set_shader_parameter("time_sec", t)
		_mirror_shard_surface_mat.set_shader_parameter("portal_intensity", s_burst)

	var sheen_v := fmod(maxf(0.0, t - 1.25) * 0.95, 1.8) - 0.3
	if _hero_25d_mat != null:
		_hero_25d_mat.set_shader_parameter("time_sec", t)
		_hero_25d_mat.set_shader_parameter("opacity", env)
		_hero_25d_mat.set_shader_parameter("sheen_pos", sheen_v)
		_hero_25d_mat.set_shader_parameter("flash_white", maxf(0.0, 0.55 - absf(t - 1.62) * 3.5))
	if _hero_25d_shadow_mat != null:
		_hero_25d_shadow_mat.set_shader_parameter("time_sec", t)
		_hero_25d_shadow_mat.set_shader_parameter("opacity", env * 0.85)
	for em in _extra_25d_mats:
		var fmat := em.get("front", null) as ShaderMaterial
		var smat := em.get("shadow", null) as ShaderMaterial
		if fmat != null:
			fmat.set_shader_parameter("time_sec", t)
			fmat.set_shader_parameter("opacity", env)
			fmat.set_shader_parameter("sheen_pos", sheen_v)
			fmat.set_shader_parameter("flash_white", maxf(0.0, 0.55 - absf(t - 1.62) * 3.5))
		if smat != null:
			smat.set_shader_parameter("time_sec", t)
			smat.set_shader_parameter("opacity", env * 0.85)

	if is_instance_valid(_cel_slash_a):
		if t >= 1.44 and t <= 2.95:
			var su := clampf((t - 1.44) / 1.45, 0.0, 1.0)
			var sw_a := 1.0 - pow(1.0 - su, 2.4)
			_cel_slash_a.visible = true
			_cel_slash_a.scale = Vector3.ONE * lerpf(0.75, 1.02, minf(1.0, su * 2.2))
			_cel_slash_a.rotation_degrees = Vector3(-84.0, lerpf(-32.0, 40.0, sw_a), lerpf(-16.0, 14.0, sw_a))
			if _cel_slash_a_mat != null:
				_cel_slash_a_mat.set_shader_parameter("frame_index", pow(su, 0.72) * 23.0)
				_cel_slash_a_mat.set_shader_parameter("dissolve", clampf((su - 0.68) / 0.32, 0.0, 1.0) * 0.80)
			if is_instance_valid(_cel_slash_b):
				_cel_slash_b.visible = su >= 0.12
				var su2 := clampf((su - 0.12) / 0.88, 0.0, 1.0)
				var sw_b := 1.0 - pow(1.0 - su2, 2.3)
				_cel_slash_b.scale = Vector3.ONE * lerpf(0.72, 0.98, minf(1.0, su2 * 2.2))
				_cel_slash_b.rotation_degrees = Vector3(-82.0, lerpf(36.0, -38.0, sw_b), lerpf(16.0, -14.0, sw_b))
				if _cel_slash_b_mat != null:
					_cel_slash_b_mat.set_shader_parameter("frame_index", pow(su2, 0.78) * 23.0)
					_cel_slash_b_mat.set_shader_parameter("dissolve", clampf((su2 - 0.66) / 0.34, 0.0, 1.0) * 0.80)
		else:
			_cel_slash_a.visible = false
			if is_instance_valid(_cel_slash_b):
				_cel_slash_b.visible = false

	for ar in _alc_mist_rings:
		var m_nd := ar["node"] as MeshInstance3D
		var m_mat := ar["mat"] as ShaderMaterial
		if is_instance_valid(m_nd):
			m_nd.visible = env > 0.01
			m_nd.rotation_degrees.y = t * float(ar.get("spin", 90.0))
			m_nd.scale = Vector3.ONE * lerpf(0.65, 1.25, env)
			if m_mat != null:
				m_mat.set_shader_parameter("frame_index", fmod(t * 10.0, 16.0))
				m_mat.set_shader_parameter("opacity", env * 0.86)

	for sp in _hybrid_spinners:
		var nd: Node3D = sp.get("node", null) as Node3D
		if not is_instance_valid(nd):
			continue
		if not sp.has("base_pos"):
			sp["base_pos"] = nd.position
		if not sp.has("base_rot"):
			sp["base_rot"] = nd.rotation_degrees
		var b_pos: Vector3 = sp["base_pos"]
		var b_rot: Vector3 = sp["base_rot"]
		var base_sc := float(sp.get("base_scale", 1.0))
		var climax_surge := 1.0 + exp(-pow((t - hitstop_t) * 2.6, 2.0)) * 0.08
		var s_sc := maxf(0.05, env * base_sc * climax_surge)
		nd.scale = Vector3.ONE * s_sc
		nd.rotation_degrees = b_rot + Vector3(float(sp.get("spin_x", 0.0)), float(sp.get("spin_y", 0.0)), float(sp.get("spin_z", 0.0))) * t
		nd.position = b_pos + Vector3(0.0, sin(t * 4.5 + float(sp.get("phase", 0.0))) * float(sp.get("bob", 0.04)), 0.0)

	for pi in range(_hybrid_pillars.size()):
		var p_nd: MeshInstance3D = _hybrid_pillars[pi]
		if is_instance_valid(p_nd):
			var p_env := clampf((t - 1.35) / 0.35, 0.0, 1.0) * out_u
			p_nd.visible = p_env > 0.01
			p_nd.scale = Vector3(0.6 + p_env * 0.6, p_env * 1.15, 0.6 + p_env * 0.6)

	if _fluid_mat != null:
		_fluid_mat.set_shader_parameter("time_sec", t)
		_fluid_mat.set_shader_parameter("tilt_vec", Vector2(sin(t * 3.1) * 0.14, cos(t * 2.5) * 0.14))
		_fluid_mat.set_shader_parameter("splash_burst", clampf(1.0 - absf(t - 1.65) * 2.0, 0.0, 1.6))
		if _card_id == "SPEC_ALCHEMIST":
			var gold_transmute := ease(clampf((t - 1.45) / 1.15, 0.0, 1.0), 0.5)
			_fluid_mat.set_shader_parameter("fill_amount", lerpf(0.65, 1.0, sin(clampf(t / maxf(dur_s, 0.01), 0.0, 1.0) * PI)))
			_fluid_mat.set_shader_parameter("tint_override", Color(1.0, 0.86, 0.24, gold_transmute * 0.92))

	# [v0.5.3 B3/WS6-C] Distinct physical hero actions across all 16 hybrid & Mythic Era Power Cards
	if is_instance_valid(_hero_3d_root):
		match _card_id:
			"SPEC_ALCHEMIST":
				var boil_u := clampf((t - 0.85) / 1.85, 0.0, 1.0)
				_hero_3d_root.rotation_degrees = Vector3(sin(boil_u * PI * 2.0) * 14.0, t * 22.0, cos(boil_u * PI) * 8.0)
			"SPEC_MIRROR":
				var g_r := _hero_3d_parts.get("MirrorGlassR", null) as Node3D
				if is_instance_valid(g_r):
					var mir_pop := clampf((t - 1.25) / 0.55, 0.0, 1.0) * out_u
					g_r.position.z = 0.035 + mir_pop * 0.055
					g_r.rotation_degrees.z = sin(t * 2.2) * 8.0 * mir_pop
					g_r.scale = Vector3.ONE * (0.94 + 0.12 * mir_pop)
			"SPEC_MIDAS":
				var grip := sin(clampf((t - 1.35) / 1.55, 0.0, 1.0) * PI)
				for fnm in ["ThumbFinger", "IndexFinger", "MiddleFinger", "RingFinger", "PinkyFinger"]:
					var f_nd := _hero_3d_parts.get(fnm, null) as Node3D
					if is_instance_valid(f_nd):
						f_nd.rotation_degrees.x = float(f_nd.get_meta("base_rx", 12.0)) + grip * 32.0
			"SPEC_ORACLE":
				# [WS6-C] Blink tease -> pierce-open snapping eyelids -> horizontal scan lock across Rival hand
				var blink := 1.0 - exp(-pow((t - 1.05) * 6.0, 2.0)) * 0.85
				var lid_open := clampf(env * 1.45, 0.0, 1.0) * blink
				var scan_pan := sin(clampf((t - 1.35) / 1.85, 0.0, 1.0) * PI * 1.5)
				var top_lid := _hero_3d_parts.get("EyelidTop", null) as Node3D
				var bot_lid := _hero_3d_parts.get("EyelidBot", null) as Node3D
				var sun_ring := _hero_3d_parts.get("SunburstRing", null) as Node3D
				var pupil := _hero_3d_parts.get("CrystalPupil", null) as Node3D
				if is_instance_valid(top_lid):
					top_lid.rotation_degrees.x = -lid_open * 34.0
				if is_instance_valid(bot_lid):
					bot_lid.rotation_degrees.x = lid_open * 28.0
				if is_instance_valid(sun_ring):
					sun_ring.rotation_degrees.z = t * (48.0 if t > 1.55 else 18.0)
				if is_instance_valid(pupil):
					pupil.rotation_degrees = Vector3(-12.0 + sin(t * 4.5) * 5.0, scan_pan * 26.0, 0.0)
				_hero_3d_root.rotation_degrees.y = scan_pan * 14.0
			"SPEC_JESTER":
				var mface := _hero_3d_parts.get("MaskFace", null) as Node3D
				var jcap := _hero_3d_parts.get("JesterCap", null) as Node3D
				var jbells := _hero_3d_parts.get("JesterBells", null) as Node3D
				if is_instance_valid(mface):
					mface.rotation_degrees.z = sin(t * 5.2) * 8.5
				if is_instance_valid(jcap):
					jcap.rotation_degrees.z = -sin(t * 5.2 + 0.5) * 12.0
				if is_instance_valid(jbells):
					jbells.position.y = absf(sin(t * 7.5)) * 0.025
			"SPEC_HEX":
				var open_u := clampf((t - 1.35) / 0.45, 0.0, 1.0) * out_u
				var cov_l := _hero_3d_parts.get("CoverLeft", null) as Node3D
				var cov_r := _hero_3d_parts.get("CoverRight", null) as Node3D
				var chns := _hero_3d_parts.get("IronChains", null) as Node3D
				if is_instance_valid(cov_l):
					cov_l.rotation_degrees.y = -open_u * 44.0
				if is_instance_valid(cov_r):
					cov_r.rotation_degrees.y = open_u * 44.0
				if is_instance_valid(chns):
					chns.scale = Vector3.ONE * lerpf(1.0, 1.24, open_u)
					chns.rotation_degrees.z = sin(t * 9.0) * 6.0 * open_u
			"SPEC_MAGNET":
				if is_instance_valid(_magnet_arcs_inst) and _magnet_arcs_mesh != null:
					var arc_on := (t >= 0.85 and t <= (dur_s - 0.65)) and env > 0.02
					_magnet_arcs_inst.visible = arc_on
					if arc_on and (_bolt_rebuild_acc >= 0.04 or _magnet_arcs_mesh.get_surface_count() == 0):
						_bolt_rebuild_acc = 0.0
						_magnet_arcs_mesh.clear_surfaces()
						_magnet_arcs_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
						var base_m := _hero_3d_root.position
						var n_pole := base_m + Vector3(-0.22, 0.14, 0.0)
						var s_pole := base_m + Vector3(0.22, 0.14, 0.0)
						for mi in range(4):
							_emit_bolt_ribbon(n_pole, s_pole, 7, 0.09, 0.022, Color(0.32, 0.94, 1.0, 0.96) if mi % 2 == 0 else Color(1.0, 0.32, 0.38, 0.96), _magnet_arcs_mesh)
						for ci in range(mini(5, _hybrid_spinners.size())):
							var sp_nd := _hybrid_spinners[ci].get("node", null) as Node3D
							if is_instance_valid(sp_nd) and sp_nd != _hero_3d_root:
								var dst_p := sp_nd.position
								var src_p := n_pole if ci % 2 == 0 else s_pole
								_emit_bolt_ribbon(src_p, dst_p, 6, 0.07, 0.016, Color(0.45, 0.95, 1.0, 0.92), _magnet_arcs_mesh)
						_magnet_arcs_mesh.surface_end()
			"SPEC_SHIELD":
				_hero_3d_root.visible = env > 0.02
				var slam_u := ease(clampf((t - 1.20) / 0.36, 0.0, 1.0), 2.1)
				var s_l := _hero_3d_parts.get("ShieldLeft", null) as Node3D
				var s_r := _hero_3d_parts.get("ShieldRight", null) as Node3D
				var sh_surge := 1.0 + exp(-pow((t - hitstop_t) * 2.6, 2.0)) * 0.08
				_hero_3d_root.position = Vector3(0.0, lerpf(0.34, 0.08, slam_u), 0.02)
				_hero_3d_root.scale = Vector3.ONE * maxf(0.001, env * lerpf(0.72, get_unified_hero_scale("SPEC_SHIELD"), slam_u) * sh_surge)
				_hero_3d_root.rotation_degrees = Vector3(0.0, sin(t * 1.4) * 14.0, 0.0)
				if is_instance_valid(s_l):
					s_l.position.x = lerpf(-0.22, -0.02, slam_u)
				if is_instance_valid(s_r):
					s_r.position.x = lerpf(0.22, 0.02, slam_u)
			"SPEC_GAMBLER":
				_hero_3d_root.visible = env > 0.02
				var w_spin := ease(clampf((t - 0.65) / 2.25, 0.0, 1.0), 0.35) * 1080.0
				var g_surge := 1.0 + exp(-pow((t - hitstop_t) * 2.6, 2.0)) * 0.08
				_hero_3d_root.scale = Vector3.ONE * maxf(0.001, env * get_unified_hero_scale("SPEC_GAMBLER") * g_surge)
				_hero_3d_root.rotation_degrees = Vector3(-6.0, sin(t * 1.3) * 12.0, 0.0)
				var f_wheel := _hero_3d_parts.get("FortuneWheel", null) as Node3D
				var w_ptr := _hero_3d_parts.get("WheelPointer", null) as Node3D
				if is_instance_valid(f_wheel):
					f_wheel.rotation_degrees.z = w_spin
				if is_instance_valid(w_ptr):
					w_ptr.rotation_degrees.z = -absf(sin(deg_to_rad(w_spin * 2.5))) * 22.0
				if is_instance_valid(_gambler_dice_root):
					_gambler_dice_root.visible = env > 0.02
					var d_u := clampf((t - 0.85) / 1.45, 0.0, 1.0)
					var bounce_h := absf(sin(d_u * PI * 3.0)) * 0.24 * (1.0 - d_u)
					_gambler_dice_root.position = Vector3(sin(t * 2.2) * 0.14 * (1.0 - d_u), 0.16 + bounce_h, lerpf(-0.34, 0.12, ease(d_u, 0.5)))
					_gambler_dice_root.rotation_degrees = Vector3((1.0 - d_u) * 540.0, (1.0 - d_u) * 420.0 + 18.0, (1.0 - d_u) * 320.0)
					_gambler_dice_root.scale = Vector3.ONE * maxf(0.001, env * 1.05)
			"SPEC_PLAGUE":
				var fc := _hero_3d_parts.get("FrostCrown", null) as Node3D
				if is_instance_valid(fc):
					fc.scale = Vector3.ONE * (1.0 + sin(t * 4.5) * 0.06)
			"SPEC_CROWN":
				var sc_nd := _hero_3d_parts.get("Scepters", null) as Node3D
				var stamp_u := ease(clampf((t - 1.25) / 0.42, 0.0, 1.0), 2.1)
				_hero_3d_root.position.y = lerpf(0.56, 0.28, stamp_u) + sin(t * 2.4) * 0.015
				if is_instance_valid(sc_nd):
					sc_nd.rotation_degrees.z = sin(t * 2.8) * 10.0
			"SPEC_ERA_RA":
				var sun_drop := ease(clampf((t - 1.35) / 0.45, 0.0, 1.0), 1.9)
				_hero_3d_root.position.y = lerpf(0.72, 0.36, sun_drop)
				_hero_3d_root.rotation_degrees = Vector3(-18.0 * sun_drop, t * 42.0, 0.0)
			"SPEC_ERA_AQUILA":
				var aq_slam := ease(clampf((t - 1.15) / 0.38, 0.0, 1.0), 2.2)
				_hero_3d_root.position.y = lerpf(0.52, 0.08, aq_slam)
				_hero_3d_root.rotation_degrees.y = lerpf(-22.0, 0.0, aq_slam)
			"SPEC_ERA_GOLEM":
				var punch_u := ease(clampf((t - 1.28) / 0.35, 0.0, 1.0), 2.4)
				_hero_3d_root.position = Vector3(0.0, lerpf(0.62, 0.14, punch_u), lerpf(-0.18, 0.04, punch_u))
				_hero_3d_root.rotation_degrees = Vector3(lerpf(-25.0, 38.0, punch_u), 0.0, 0.0)
			"SPEC_ERA_KRAKEN":
				var surge_u := sin(clampf((t - 0.90) / 1.80, 0.0, 1.0) * PI)
				_hero_3d_root.position.y = 0.24 + surge_u * 0.30
				_hero_3d_root.rotation_degrees = Vector3(surge_u * -18.0, t * 34.0, sin(t * 4.5) * 14.0)
			"SPEC_ERA_TOMMY":
				_hero_3d_root.rotation_degrees = Vector3(-8.0, t * 92.0, sin(t * 14.0) * 9.0)

	_animate_glb_motes(t, env)

	for ed in _alc_elixir_drops:
		var edn := ed["node"] as Node3D
		if not is_instance_valid(edn):
			continue
		if t >= 0.85 and t <= (dur_s - 0.65):
			var life := fmod((t - 0.85) * float(ed["spd"]) + float(ed["phase"]), 1.0)
			var a := float(ed["angle"])
			var rad := float(ed["rad"]) * (0.6 + life * 0.9)
			edn.visible = true
			edn.position = Vector3(cos(a) * rad, 0.40 + sin(life * PI) * 0.36, -0.06 + sin(a) * rad)
			edn.scale = Vector3.ONE * sin(life * PI) * 1.15
		else:
			edn.visible = false

	for ms in _mirror_shards_3d:
		var msn := ms["node"] as Node3D
		if not is_instance_valid(msn):
			continue
		if t >= 1.10 and t <= (dur_s - 0.55):
			msn.visible = true
			var life := fmod((t - 1.10) * float(ms["spd"]) + float(ms["phase"]), 1.0)
			var a := float(ms["angle"]) + life * 2.2
			var r := float(ms["rad"]) * (0.35 + life * 0.95)
			msn.position = Vector3(cos(a) * r * 1.1, 0.30 + sin(life * PI) * 0.65, sin(a) * r * 1.1 - 0.14)
			msn.rotation_degrees = Vector3(life * 280.0, rad_to_deg(-a), life * 190.0)
			msn.scale = Vector3.ONE * sin(life * PI) * 1.15
		else:
			msn.visible = false

	for m in _hybrid_motes:
		var mn: MeshInstance3D = m["node"] as MeshInstance3D
		var m_mat: ShaderMaterial = m.get("mat", null) as ShaderMaterial
		if not is_instance_valid(mn):
			continue
		if t >= 0.75 and t < (dur_s - 0.60):
			mn.visible = true
			var life := fmod((t - 0.75) * float(m["spd"]) + float(m["phase"]), 1.0)
			var a := float(m["angle"]) + life * 3.4
			var r := float(m["rad"]) * (0.45 + life * 0.85)
			var pat := str(m["pattern"])
			if pat == "strike":
				var sr := (_rival_pos - _impact_pos)
				mn.position = Vector3(0.0, 0.25, 0.0).lerp(sr + Vector3(cos(a) * 0.25, 0.3, sin(a) * 0.25), ease(life, 0.45))
			elif pat == "burst":
				mn.position = Vector3(cos(a) * r * 1.2, 0.25 + sin(life * PI) * 0.85, sin(a) * r * 1.2)
			elif pat == "orbit":
				mn.position = Vector3(cos(a + t * 2.5) * r, 0.28 + sin(t * 4.0 + a) * 0.24, sin(a + t * 2.5) * r)
			else:
				mn.position = Vector3(cos(a) * r * 0.75, 0.12 + life * 1.15, sin(a) * r * 0.75)
			mn.rotation_degrees = Vector3(life * 180.0, rad_to_deg(-a), life * 120.0)
			if m_mat != null:
				m_mat.set_shader_parameter("time_sec", t)
				m_mat.set_shader_parameter("opacity", sin(life * PI) * 0.96)
				if bool(m.get("is_cel", false)):
					m_mat.set_shader_parameter("frame_index", 2.0 + fmod(life * 8.0, 8.0))
		else:
			mn.visible = false


func _animate_glb_motes(t: float, env: float) -> void:
	var dur_s := _get_base_duration()
	for mp in _mote_3d_pools:
		var nd: Node3D = mp.get("node", null) as Node3D
		if not is_instance_valid(nd):
			continue
		if t >= 0.85 and t <= (dur_s - 0.55) and env > 0.02:
			var spd := float(mp.get("spd", 1.0))
			var ph := float(mp.get("phase", 0.0))
			var life := fmod((t - 0.85) * spd + ph, 1.0)
			var a := float(mp.get("angle", 0.0))
			var rad := float(mp.get("rad", 0.50))
			var base_sc := float(mp.get("base_scale", 1.0))
			var pat := str(mp.get("pattern", "rise"))
			var origin := _impact_pos if nd.get_parent() == _fx_root else Vector3.ZERO
			nd.visible = true
			match pat:
				"rain_bounce":
					var drop_u := clampf(life / 0.65, 0.0, 1.0)
					var y_val := lerpf(0.92, 0.02, drop_u * drop_u)
					if life > 0.65:
						var b_u := (life - 0.65) / 0.35
						y_val = 0.02 + absf(sin(b_u * PI * 2.0)) * 0.16 * (1.0 - b_u)
					var r_cur := rad * (0.42 + life * 0.68)
					nd.position = origin + Vector3(cos(a) * r_cur, y_val, sin(a) * r_cur)
					nd.rotation_degrees = Vector3(life * 320.0, rad_to_deg(-a), life * 240.0)
					nd.scale = Vector3.ONE * base_sc * clampf(sin(life * PI) * 1.4, 0.35, 1.15) * env
				"strike":
					var sr := _rival_pos - _impact_pos
					var start_p := origin + Vector3(cos(a) * 0.22, 0.36, sin(a) * 0.22)
					var end_p := origin + sr + Vector3(cos(a) * 0.22, 0.26, sin(a) * 0.22)
					var arc_lift := Vector3(0.0, sin(life * PI) * 0.32, 0.0)
					nd.position = start_p.lerp(end_p, ease(life, 0.45)) + arc_lift
					nd.rotation_degrees = Vector3(-28.0 + life * 36.0, rad_to_deg(-a) + 90.0, life * 160.0)
					nd.scale = Vector3.ONE * base_sc * clampf(sin(life * PI) * 1.5, 0.35, 1.2) * env
				"erupt":
					var er_u := ease(life, 0.38)
					var r_out := rad * (0.35 + er_u * 0.72)
					nd.position = origin + Vector3(cos(a) * r_out, -0.06 + er_u * 0.66, sin(a) * r_out)
					nd.rotation_degrees = Vector3(24.0 * cos(a), rad_to_deg(-a), -24.0 * sin(a))
					nd.scale = Vector3.ONE * base_sc * clampf(sin(life * PI) * 1.35, 0.25, 1.15) * env
				"burst":
					var br_u := ease(life, 0.42)
					var r_b := rad * (0.20 + br_u * 1.12)
					nd.position = origin + Vector3(cos(a + life * 1.6) * r_b, 0.20 + sin(life * PI) * 0.56, sin(a + life * 1.6) * r_b)
					nd.rotation_degrees = Vector3(life * 260.0, rad_to_deg(-a), life * 180.0)
					nd.scale = Vector3.ONE * base_sc * clampf(sin(life * PI) * 1.35, 0.25, 1.15) * env
				"orbit":
					var r_o := rad * (0.65 + 0.30 * sin(t * 2.0 + ph * TAU))
					var ang_o := a + t * (1.8 + spd * 0.7)
					nd.position = origin + Vector3(cos(ang_o) * r_o, 0.24 + sin(t * 3.6 + a) * 0.24, sin(ang_o) * r_o)
					nd.rotation_degrees = Vector3(t * 140.0 + ph * 180.0, rad_to_deg(-ang_o), t * 90.0)
					nd.scale = Vector3.ONE * base_sc * clampf(sin(life * PI) * 1.4, 0.40, 1.15) * env
				_:
					var r_u := rad * (0.55 + life * 0.55)
					nd.position = origin + Vector3(cos(a + life * 2.4) * r_u, 0.08 + life * 0.80, sin(a + life * 2.4) * r_u)
					nd.rotation_degrees = Vector3(life * 210.0, rad_to_deg(-a), life * 140.0)
					nd.scale = Vector3.ONE * base_sc * clampf(sin(life * PI) * 1.35, 0.25, 1.15) * env
		else:
			nd.visible = false

	# Animate Gambler 24-Dice Rain across the table (C4 SPEC_GAMBLER)
	for grd in _gambler_rain_dice:
		var dn := grd["node"] as Node3D
		if not is_instance_valid(dn):
			continue
		var dt_u := t - (0.75 + float(grd["phase"]))
		if dt_u > 0.0 and t < (dur_s - 0.45):
			dn.visible = true
			var drop_p := clampf(dt_u / 0.52, 0.0, 1.0)
			var y_pos := lerpf(1.35, 0.035, drop_p * drop_p)
			if dt_u > 0.52:
				var b_u := clampf((dt_u - 0.52) / 0.65, 0.0, 1.0)
				y_pos = 0.035 + absf(sin(b_u * PI * 2.5)) * 0.14 * (1.0 - b_u)
			dn.position = Vector3(float(grd["x"]), y_pos, float(grd["z"]))
			var spv: Vector3 = grd["spin"]
			dn.rotation_degrees = spv * clampf(1.0 - maxf(0.0, dt_u - 0.52) * 0.8, 0.15, 1.0)
			dn.scale = Vector3.ONE * 0.48 * env
		else:
			dn.visible = false


func _spawn_c4_25d_quad(tex_path: String, size_v: Vector2, pos_v: Vector3, glow_col: Color) -> MeshInstance3D:
	if not (ResourceLoader.exists(tex_path) or FileAccess.file_exists(tex_path)):
		return null
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex == null:
		var im := Image.load_from_file(ProjectSettings.globalize_path(tex_path))
		if im != null:
			tex = ImageTexture.create_from_image(im)
	if tex == null:
		return null
	var qm := QuadMesh.new()
	qm.size = size_v
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = tex
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.96).lerp(glow_col, 0.12)
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.position = pos_v
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_c4_25d_overlays.append(mi)
	return mi


func _build_rich_card_background(card_id: String) -> void:
	# C5: 5-Layer Rich Animated Background for ALL 15 Power Cards!
	_bg_layers_root = Node3D.new()
	_bg_layers_root.name = "RichPowerCardBG_" + card_id
	_bg_layers_root.position = _impact_pos
	_fx_root.add_child(_bg_layers_root)
	_bg_rings.clear()
	_bg_pillars.clear()
	_bg_motes.clear()
	_bg_props.clear()

	# Layer 1: Parallax Atmospheric Mist Veil behind spectacle
	var veil_qm := QuadMesh.new()
	veil_qm.size = Vector2(2.8, 1.75)
	var veil_mat := StandardMaterial3D.new()
	veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veil_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	veil_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	veil_mat.albedo_texture = Fx.soft_tex()
	veil_mat.albedo_color = Color(_accent.r, _accent.g, _accent.b, 0.24)
	_bg_veil = MeshInstance3D.new()
	_bg_veil.mesh = veil_qm
	_bg_veil.position = Vector3(0.0, 0.62, -0.68)
	_bg_veil.material_override = veil_mat
	_bg_layers_root.add_child(_bg_veil)

	# Layer 2: Triple Counter-Rotating Engraved Rune Mandalas (QuadMesh + fx_ring shader — zero primitives!)
	var ring_sh := load("res://shaders/fx_ring.gdshader") as Shader
	for ri in range(3):
		var rm := QuadMesh.new()
		var r_sz := 1.22 + float(ri) * 0.46
		rm.size = Vector2(r_sz, r_sz)
		var rmat: Material
		if ring_sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = ring_sh
			sm.set_shader_parameter("col", Color(_accent.r, _accent.g, _accent.b, 0.56 - float(ri) * 0.13))
			rmat = sm
		else:
			var sm2 := StandardMaterial3D.new()
			sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sm2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			sm2.albedo_texture = Fx.soft_tex()
			sm2.albedo_color = Color(_accent.r, _accent.g, _accent.b, 0.44 - float(ri) * 0.12)
			rmat = sm2
		var r_nd := MeshInstance3D.new()
		r_nd.mesh = rm
		r_nd.position = Vector3(0.0, 0.035 + float(ri) * 0.025, -0.10)
		r_nd.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		r_nd.material_override = rmat
		_bg_layers_root.add_child(r_nd)
		_bg_rings.append(r_nd)

	# Layer 3: 5 Volumetric Arcane Light Shafts sweeping across arena (QuadMesh + fx_arcane_pillar shader)
	var pil_sh := load("res://shaders/fx_arcane_pillar.gdshader") as Shader
	for pi in range(5):
		var pm := QuadMesh.new()
		pm.size = Vector2(0.36, 2.05)
		var pmat: Material
		if pil_sh != null:
			var psm := ShaderMaterial.new()
			psm.shader = pil_sh
			psm.set_shader_parameter("col", Color(_accent.r, _accent.g, _accent.b, 0.28))
			pmat = psm
		else:
			var psm2 := StandardMaterial3D.new()
			psm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			psm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			psm2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			psm2.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			psm2.albedo_texture = Fx.soft_tex()
			psm2.albedo_color = Color(_accent.r, _accent.g, _accent.b, 0.22)
			pmat = psm2
		var p_nd := MeshInstance3D.new()
		p_nd.mesh = pm
		p_nd.position = Vector3((float(pi) - 2.0) * 0.44, 0.82, -0.48)
		p_nd.rotation_degrees = Vector3(8.0, 0.0, (float(pi) - 2.0) * -12.0)
		p_nd.material_override = pmat
		_bg_layers_root.add_child(p_nd)
		_bg_pillars.append(p_nd)

	# Layer 6: Climax Flood OmniLight3D illuminating whole tavern in card's signature hue
	_d3_impact_flash_light = OmniLight3D.new()
	_d3_impact_flash_light.name = "D3ImpactFloodLight"
	_d3_impact_flash_light.position = Vector3(0.0, 2.05, -0.15)
	_d3_impact_flash_light.light_color = _accent
	_d3_impact_flash_light.light_energy = 0.0
	_d3_impact_flash_light.omni_range = 7.5
	_bg_layers_root.add_child(_d3_impact_flash_light)

	# Layer 4: 18 Depth-Layered Micro-Particles
	var mote_qm := QuadMesh.new()
	mote_qm.size = Vector2(0.055, 0.055)
	var mote_mat := StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mote_mat.albedo_texture = Fx.soft_tex()
	mote_mat.albedo_color = Color(_accent.r, _accent.g, _accent.b, 0.78)
	for mi in range(18):
		var m_nd := MeshInstance3D.new()
		m_nd.mesh = mote_qm
		m_nd.material_override = mote_mat
		m_nd.visible = false
		_bg_layers_root.add_child(m_nd)
		_bg_motes.append({
			"node": m_nd,
			"x": _rng.randf_range(-1.15, 1.15),
			"z": _rng.randf_range(-0.60, 0.15),
			"spd": _rng.randf_range(0.35, 0.85),
			"ph": _rng.randf(),
		})

	# Layer 5: 4 Animated Thematic Silhouette Props flanking the stage
	var prop_qm := QuadMesh.new()
	prop_qm.size = Vector2(0.24, 0.34)
	var prop_mat := StandardMaterial3D.new()
	prop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	prop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	prop_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	prop_mat.albedo_texture = Fx.soft_tex()
	prop_mat.albedo_color = Color(_accent.r * 0.75, _accent.g * 0.75, _accent.b * 0.75, 0.32)
	for si in range(4):
		var s_nd := MeshInstance3D.new()
		s_nd.mesh = prop_qm
		s_nd.material_override = prop_mat
		var side := -1.0 if si < 2 else 1.0
		s_nd.position = Vector3(side * (0.68 + float(si % 2) * 0.28), 0.42 + float(si % 2) * 0.28, -0.42)
		_bg_layers_root.add_child(s_nd)
		_bg_props.append(s_nd)


func _animate_rich_card_background(t: float, env: float) -> void:
	if not is_instance_valid(_bg_layers_root):
		return
	var bg_a := clampf(t / 0.55, 0.0, 1.0) * env
	_bg_layers_root.visible = bg_a > 0.01
	if not _bg_layers_root.visible:
		return
	if is_instance_valid(_bg_veil):
		_bg_veil.position.x = sin(t * 0.85) * 0.14
		_bg_veil.scale = Vector3.ONE * (0.92 + 0.10 * sin(t * 1.4))
	for ri in range(_bg_rings.size()):
		var r_nd := _bg_rings[ri]
		if is_instance_valid(r_nd):
			var spd := 46.0 if (ri % 2 == 0) else -64.0
			r_nd.rotation_degrees.y = t * spd
			r_nd.scale = Vector3.ONE * (0.85 + bg_a * 0.30)
	for pi in range(_bg_pillars.size()):
		var p_nd := _bg_pillars[pi]
		if is_instance_valid(p_nd):
			p_nd.rotation_degrees.z = (float(pi) - 2.0) * -12.0 + sin(t * 1.8 + float(pi)) * 6.5
			p_nd.scale = Vector3(1.0, bg_a * (0.92 + 0.14 * sin(t * 2.5 + float(pi))), 1.0)
	if is_instance_valid(_d3_impact_flash_light):
		var climax_pulse := exp(-pow((t - 1.65) * 2.8, 2.0)) * 5.2
		_d3_impact_flash_light.light_energy = bg_a * (0.55 + climax_pulse)
	for bm in _bg_motes:
		var m_nd := bm["node"] as MeshInstance3D
		if is_instance_valid(m_nd):
			m_nd.visible = true
			var ph := fmod(float(bm["ph"]) + t * float(bm["spd"]) * 0.35, 1.0)
			m_nd.position = Vector3(float(bm["x"]) + sin(t * 2.0 + ph * 6.0) * 0.08, 0.08 + ph * 1.08, float(bm["z"]))
			m_nd.scale = Vector3.ONE * (sin(ph * PI) * 1.25 * bg_a)
	for si in range(_bg_props.size()):
		var s_nd := _bg_props[si]
		if is_instance_valid(s_nd):
			s_nd.position.y = 0.42 + float(si % 2) * 0.28 + sin(t * 2.1 + float(si)) * 0.06
			s_nd.rotation_degrees.z = sin(t * 1.7 + float(si)) * 7.5


func _build_d3_spectacle_swarm(card_id: String) -> void:
	_d3_swarm_data.clear()
	_d3_extra_nodes.clear()
	_d3_wing_left = null
	_d3_wing_right = null

	var count := 200
	var p_size := Vector3(0.055, 0.055, 0.055)
	var col_a := _accent
	var col_b := _accent.lightened(0.45)
	match card_id:
		"SPEC_VAMPIRE":
			_d3_swarm_mode = "siphon"
			count = 220
			p_size = Vector3(0.06, 0.06, 0.14)
			col_a = Color(0.96, 0.12, 0.22)
			col_b = Color(1.0, 0.45, 0.48)
		"SPEC_STORM":
			_d3_swarm_mode = "lightning_rain"
			count = 220
			p_size = Vector3(0.032, 0.28, 0.032)
			col_a = Color(0.32, 0.94, 1.0)
			col_b = Color(0.88, 0.98, 1.0)
		"SPEC_MIRROR":
			_d3_swarm_mode = "shatter_orbit"
			count = 180
			p_size = Vector3(0.09, 0.14, 0.018)
			col_a = Color(0.70, 0.92, 1.0)
			col_b = Color(1.0, 1.0, 1.0)
		"SPEC_ALCHEMIST":
			_d3_swarm_mode = "crucible_boil"
			count = 220
			p_size = Vector3(0.065, 0.065, 0.065)
			col_a = Color(1.0, 0.82, 0.24)
			col_b = Color(0.42, 0.98, 0.56)
		"SPEC_ORACLE":
			_d3_swarm_mode = "celestial_scan"
			count = 200
			p_size = Vector3(0.05, 0.05, 0.16)
			col_a = Color(0.98, 0.84, 0.36)
			col_b = Color(0.55, 0.92, 1.0)
		"SPEC_PHOENIX":
			_d3_swarm_mode = "phoenix_embers"
			count = 260
			p_size = Vector3(0.045, 0.11, 0.025)
			col_a = Color(1.0, 0.44, 0.12)
			col_b = Color(1.0, 0.92, 0.42)
		"SPEC_MIDAS":
			_d3_swarm_mode = "gold_shower"
			count = 150
			p_size = Vector3(0.11, 0.022, 0.11)
			col_a = Color(1.0, 0.84, 0.22)
			col_b = Color(1.0, 0.96, 0.65)
		"SPEC_CHRONOS":
			_d3_swarm_mode = "reverse_sand"
			count = 200
			p_size = Vector3(0.04, 0.09, 0.04)
			col_a = Color(0.98, 0.80, 0.34)
			col_b = Color(0.55, 0.92, 1.0)
		"SPEC_JESTER":
			_d3_swarm_mode = "tarot_vortex"
			count = 130
			p_size = Vector3(0.11, 0.16, 0.015)
			col_a = Color(0.98, 0.26, 0.58)
			col_b = Color(1.0, 0.88, 0.28)
		"SPEC_HEX":
			_d3_swarm_mode = "shadow_wisps"
			count = 180
			p_size = Vector3(0.045, 0.22, 0.045)
			col_a = Color(0.74, 0.24, 0.98)
			col_b = Color(0.18, 0.06, 0.28)
		"SPEC_MAGNET":
			_d3_swarm_mode = "lightning_rain"
			count = 220
			p_size = Vector3(0.036, 0.036, 0.18)
			col_a = Color(0.45, 0.94, 1.0)
			col_b = Color(1.0, 0.78, 0.32)
		"SPEC_SHIELD":
			_d3_swarm_mode = "forge_sparks"
			count = 240
			p_size = Vector3(0.035, 0.13, 0.035)
			col_a = Color(0.52, 0.90, 1.0)
			col_b = Color(1.0, 0.88, 0.42)
		"SPEC_GAMBLER":
			_d3_swarm_mode = "jackpot_sparks"
			count = 180
			p_size = Vector3(0.06, 0.06, 0.06)
			col_a = Color(1.0, 0.86, 0.26)
			col_b = Color(1.0, 0.42, 0.32)
		"SPEC_PLAGUE":
			_d3_swarm_mode = "blizzard_lotus"
			count = 220
			p_size = Vector3(0.08, 0.16, 0.025)
			col_a = Color(0.54, 0.96, 1.0)
			col_b = Color(0.92, 0.99, 1.0)
		"SPEC_CROWN":
			_d3_swarm_mode = "royal_banner_gold"
			count = 220
			p_size = Vector3(0.085, 0.02, 0.085)
			col_a = Color(1.0, 0.86, 0.28)
			col_b = Color(0.95, 0.24, 0.32)
		"SPEC_ERA_RA":
			_d3_swarm_mode = "gold_shower"
			count = 220
			p_size = Vector3(0.11, 0.03, 0.11)
			col_a = Color(1.0, 0.86, 0.24)
			col_b = Color(1.0, 0.56, 0.14)
		"SPEC_ERA_AQUILA":
			_d3_swarm_mode = "royal_banner_gold"
			count = 220
			p_size = Vector3(0.09, 0.02, 0.09)
			col_a = Color(0.98, 0.28, 0.22)
			col_b = Color(1.0, 0.86, 0.32)
		"SPEC_ERA_GOLEM":
			_d3_swarm_mode = "forge_sparks"
			count = 220
			p_size = Vector3(0.06, 0.12, 0.06)
			col_a = Color(0.96, 0.56, 0.18)
			col_b = Color(1.0, 0.84, 0.34)
		"SPEC_ERA_KRAKEN":
			_d3_swarm_mode = "lightning_rain"
			count = 240
			p_size = Vector3(0.04, 0.04, 0.20)
			col_a = Color(0.18, 0.88, 0.78)
			col_b = Color(0.76, 1.0, 0.94)
		"SPEC_ERA_TOMMY":
			_d3_swarm_mode = "gold_shower"
			count = 240
			p_size = Vector3(0.10, 0.025, 0.10)
			col_a = Color(1.0, 0.34, 0.28)
			col_b = Color(1.0, 0.88, 0.36)
		_:
			_d3_swarm_mode = "forge_sparks"
			count = 180

	var bm := QuadMesh.new()
	bm.size = Vector2(maxf(p_size.x, 0.06), maxf(p_size.y, p_size.z))
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if card_id != "SPEC_HEX" else BaseMaterial3D.BLEND_MODE_MIX
	smat.vertex_color_use_as_albedo = true
	smat.albedo_texture = Fx.soft_tex()
	smat.albedo_color = Color(1.0, 1.0, 1.0, 0.94)
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bm
	mm.instance_count = count

	_d3_swarm_mm = MultiMeshInstance3D.new()
	_d3_swarm_mm.name = "D3SpectacleSwarm_" + card_id
	_d3_swarm_mm.multimesh = mm
	_d3_swarm_mm.material_override = smat
	_d3_swarm_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_root.add_child(_d3_swarm_mm)

	for i in range(count):
		var col := col_a.lerp(col_b, _rng.randf())
		mm.set_instance_color(i, col)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
		_d3_swarm_data.append({
			"ang": _rng.randf_range(0.0, TAU),
			"rad": _rng.randf_range(0.20, 1.10),
			"ph": _rng.randf(),
			"spd": _rng.randf_range(0.55, 1.65),
			"h": _rng.randf_range(0.12, 1.16),
			"rx": _rng.randf_range(-0.78, 0.78),
			"rz": _rng.randf_range(-0.50, 0.52),
		})

	# Signature D3 3D Structural Spectacles (Hitsugaya Ice Wings, Spires, Lightning, Banners)
	if card_id == "SPEC_PLAGUE":
		var wing_tex := "res://assets/textures/power_c4/plague_ice_flower_25d.png"
		var wing_col := Color(0.56, 0.96, 1.0, 0.88)
		var lw := _spawn_c4_25d_quad(wing_tex, Vector2(0.68, 0.84), _impact_pos + Vector3(-0.48, 0.50, -0.22), wing_col)
		var rw := _spawn_c4_25d_quad(wing_tex, Vector2(0.68, 0.84), _impact_pos + Vector3(0.48, 0.50, -0.22), wing_col)
		if lw != null:
			lw.rotation_degrees.y = 18.0
			_fx_root.add_child(lw)
			_d3_wing_left = lw
			_d3_extra_nodes.append(lw)
		if rw != null:
			rw.scale.x = -1.0
			rw.rotation_degrees.y = -18.0
			_fx_root.add_child(rw)
			_d3_wing_right = rw
			_d3_extra_nodes.append(rw)

	if card_id in ["SPEC_PLAGUE", "SPEC_HEX", "SPEC_STORM"]:
		var sp_col := Color(0.58, 0.96, 1.0, 0.88) if card_id == "SPEC_PLAGUE" else (Color(0.56, 0.18, 0.82, 0.88) if card_id == "SPEC_HEX" else Color(0.62, 0.96, 1.0, 0.94))
		var pil_sh := load("res://shaders/fx_arcane_pillar.gdshader") as Shader
		var sp_mat: Material
		if pil_sh != null:
			var ssm := ShaderMaterial.new()
			ssm.shader = pil_sh
			ssm.set_shader_parameter("col", sp_col)
			sp_mat = ssm
		else:
			var s_fb := StandardMaterial3D.new()
			s_fb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			s_fb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s_fb.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if card_id != "SPEC_HEX" else BaseMaterial3D.BLEND_MODE_MIX
			s_fb.cull_mode = BaseMaterial3D.CULL_DISABLED
			s_fb.albedo_texture = Fx.soft_tex()
			s_fb.albedo_color = sp_col
			sp_mat = s_fb
		var sp_qm := QuadMesh.new()
		sp_qm.size = Vector2(0.24, 1.08) if card_id != "SPEC_STORM" else Vector2(0.18, 1.62)
		var sp_cnt := 10 if card_id != "SPEC_STORM" else 6
		for si in range(sp_cnt):
			var sp := MeshInstance3D.new()
			sp.mesh = sp_qm
			sp.material_override = sp_mat
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ang := float(si) * (TAU / float(sp_cnt))
			var center_p := _rival_pos if card_id != "SPEC_STORM" else _impact_pos
			sp.position = center_p + Vector3(cos(ang) * 0.56, 0.28, sin(ang) * 0.42)
			sp.rotation_degrees = Vector3(sin(ang) * 18.0, rad_to_deg(-ang), cos(ang) * 14.0)
			sp.visible = false
			_fx_root.add_child(sp)
			_d3_extra_nodes.append(sp)

	if card_id == "SPEC_CROWN":
		var b_mat := StandardMaterial3D.new()
		b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		b_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		b_mat.albedo_color = Color(0.86, 0.16, 0.22, 0.88)
		var b_qm := QuadMesh.new()
		b_qm.size = Vector2(0.20, 1.12)
		for bi in range(6):
			var bn := MeshInstance3D.new()
			bn.mesh = b_qm
			bn.material_override = b_mat
			var side := -1.0 if (bi % 2 == 0) else 1.0
			bn.position = _impact_pos + Vector3(side * (0.72 + float(bi / 2) * 0.24), 0.66, -0.45 + float(bi / 2) * 0.22)
			bn.visible = false
			_fx_root.add_child(bn)
			_d3_extra_nodes.append(bn)


func _animate_d3_spectacle_swarm(t: float, env: float) -> void:
	if is_instance_valid(_d3_swarm_mm) and _d3_swarm_mm.multimesh != null:
		var mm := _d3_swarm_mm.multimesh
		var active := t >= 0.45 and env > 0.02
		_d3_swarm_mm.visible = active
		if active:
			var n := _d3_swarm_data.size()
			var ramp := clampf((t - 0.45) / 0.55, 0.0, 1.0) * env
			var climax_boost := 1.0 + exp(-pow((t - 1.65) * 3.0, 2.0)) * 0.65
			var rival_off := _rival_pos - _impact_pos
			for i in range(n):
				var d := _d3_swarm_data[i]
				var ph := fmod(float(d["ph"]) + t * float(d["spd"]) * 0.58, 1.0)
				var ang := float(d["ang"]) + t * float(d["spd"]) * 1.35
				var rad := float(d["rad"])
				var pos := _impact_pos
				var rot := Vector3(t * 2.4 + ph * 4.0, ang, t * 1.8)
				var sc := Vector3.ONE * (sin(ph * PI) * 0.98 * ramp * climax_boost)
				match _d3_swarm_mode:
					"siphon":
						var p_start := _rival_pos + Vector3(cos(ang) * 0.35, 0.35 + sin(ang) * 0.25, sin(ang) * 0.25)
						var p_end := _impact_pos + Vector3(0.0, 0.18, 0.15)
						pos = p_start.lerp(p_end, ease(ph, 0.55)) + Vector3(cos(ang + ph * 6.0) * 0.24, sin(ph * PI) * 0.45, 0.0)
					"lightning_rain":
						pos = _impact_pos + Vector3(float(d["rx"]) * 1.10, lerpf(1.62, -0.04, ph * ph), float(d["rz"]) * 1.1)
						rot = Vector3(0.0, ang, 0.18 * sin(t * 14.0 + ph * 10.0))
					"gold_shower", "royal_banner_gold":
						var gy := lerpf(1.65, 0.04, clampf(ph / 0.72, 0.0, 1.0))
						if ph > 0.72:
							gy = 0.04 + absf(sin((ph - 0.72) * PI * 6.0)) * 0.16
						pos = _impact_pos + Vector3(float(d["rx"]) * 1.08, gy, float(d["rz"]) * 1.05)
						rot = Vector3(ph * 12.0, ang, ph * 8.0)
					"reverse_sand":
						pos = _impact_pos + Vector3(cos(ang) * rad, lerpf(0.02, 1.48, ph), sin(ang) * rad)
						sc *= 1.10
					"phoenix_embers":
						var fly_lift := ease(clampf((t - maxf(2.85, _get_base_duration() - 2.05)) / 1.55, 0.0, 1.0), 1.8) * 1.35
						pos = _impact_pos + Vector3(cos(ang) * (rad * (0.4 + ph * 0.9)), 0.08 + ph * 1.38 + fly_lift, sin(ang) * rad - fly_lift * 0.8)
					"blizzard_lotus":
						var tgt := _impact_pos + rival_off * 0.55
						pos = tgt + Vector3(cos(ang * 1.5) * (rad * (0.55 + 0.4 * sin(ph * PI))), 0.15 + sin(ph * PI) * 1.05, sin(ang * 1.5) * rad)
					_:
						pos = _impact_pos + Vector3(cos(ang) * (rad * (0.35 + ph * 0.75)), 0.10 + float(d["h"]) * ph, sin(ang) * rad)
				var bs := Basis.from_euler(rot).scaled(sc)
				mm.set_instance_transform(i, Transform3D(bs, pos))

	var wing_env := clampf((t - 1.15) / 0.35, 0.0, 1.0) * env
	if is_instance_valid(_d3_wing_left) and is_instance_valid(_d3_wing_right):
		var show_w := wing_env > 0.02
		_d3_wing_left.visible = show_w
		_d3_wing_right.visible = show_w
		if show_w:
			var flap := sin(t * 7.5) * 18.0
			var soar := ease(clampf((t - maxf(2.85, _get_base_duration() - 2.05)) / 1.55, 0.0, 1.0), 1.8) * 1.65 if _card_id == "SPEC_PHOENIX" else 0.0
			_d3_wing_left.position = _impact_pos + Vector3(-0.48 - wing_env * 0.10, 0.50 + soar, -0.22 - soar * 0.6)
			_d3_wing_right.position = _impact_pos + Vector3(0.48 + wing_env * 0.10, 0.50 + soar, -0.22 - soar * 0.6)
			_d3_wing_left.rotation_degrees = Vector3(-8.0, 22.0 + flap, 10.0)
			_d3_wing_right.rotation_degrees = Vector3(-8.0, -22.0 - flap, -10.0)
			var ws := lerpf(0.2, 0.98, wing_env)
			_d3_wing_left.scale = Vector3(ws, ws, 1.0)
			_d3_wing_right.scale = Vector3(-ws, ws, 1.0)

	var erupt_u := clampf((t - 1.25) / 0.32, 0.0, 1.0) * env
	for en in _d3_extra_nodes:
		if not is_instance_valid(en) or en == _d3_wing_left or en == _d3_wing_right:
			continue
		en.visible = erupt_u > 0.02
		if en.visible:
			en.scale = Vector3(erupt_u, ease(erupt_u, 0.45), erupt_u)

