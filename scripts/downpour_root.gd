extends Node
## LIALO — Fujira Studios (Godot 4.x Engine)
## 1) Minimalistické animované intro "FUJIRA STUDIOS" (Vystúpi hora -> Zasneží vrchol -> znelka)
## 2) Hlavné menu "LIALO" (5 epických kartových animácií + znelka + hero KAMPAŇ + čisté tabule)
## 3) 3D Mapa Kampane (Tmavozelený okraj + 3D oblaky po okrajoch, upscalovaná textúra, návod)
## 4) Skutočný 3D Stôl (BattleTable3D) v živej krčme s výhľadom z okien & close-up hodom kariet

const Catalog := preload("res://scripts/lialo_catalog.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")
const BuildIdentity := preload("res://scripts/core/build_identity.gd")
const SuitIdentityRegistry := preload("res://scripts/core/suit_identity_registry.gd")
const GraphicsQuality := preload("res://scripts/core/graphics_quality.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const WOODCUT_POST_SHADER := preload("res://shaders/woodcut_post.gdshader")
const LANDMARK_WOODCUT_SHADER := preload("res://shaders/character_3d_woodcut_gouache.gdshader")
const LANDMARK_OUTLINE_SHADER := preload("res://shaders/handdrawn_outline_3d.gdshader")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const MpDevEntry := preload("res://scripts/mp/mp_dev_entry.gd")
const LobbyOptions3DScript := preload("res://scripts/lobby_options_3d.gd")
const SnakeLoadingScreenScript := preload("res://scripts/ui/snake_loading_screen.gd")
const SceneLoadingCoordinatorScript := preload("res://scripts/core/scene_loading_coordinator.gd")
const WorldResourceManagerScript := preload("res://scripts/world/world_resource_manager.gd")
const CharacterRenaissanceRigScript := preload("res://scripts/battle/character_renaissance_rig.gd")
const CharacterRig3DScript := preload("res://scripts/battle/character_rig_3d.gd")
const DeckBuilderPanelScript := preload("res://scripts/ui/deck_builder_panel.gd")
const LialoIcons := preload("res://scripts/ui/lialo_icons.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const AlphaDiagnosticsScript := preload("res://scripts/ui/alpha_diagnostics.gd")
const FujiraStudioIntroScript := preload("res://scripts/ui/fujira_studio_intro.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const ComicCutscenePlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const COMICS_ENABLED: bool = true
const LobbyChoreoScript := preload("res://scripts/ui/lobby_card_choreographer.gd")
const StoryInterludeModalScript := preload("res://scripts/ui/story_interlude_modal.gd")
const TavernEventModalScript := preload("res://scripts/ui/tavern_event_modal.gd")
const ChronicleCodexPanelScript := preload("res://scripts/ui/chronicle_codex_panel.gd")
const CampaignRewardsModalScript := preload("res://scripts/campaign/campaign_rewards_modal.gd")
const BattleInspectorOverlayScript := preload("res://scripts/battle/battle_inspector_overlay.gd")
const BattleRulesEngineScript := preload("res://scripts/battle/battle_rules_engine.gd")
const IntegrityResolver := preload("res://scripts/battle/encounter_integrity_resolver.gd")
const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const CampaignStopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const CampaignEventDirector := preload("res://scripts/campaign/campaign_event_director.gd")
const CharacterRelationshipSystem := preload("res://scripts/campaign/character_relationship_system.gd")
const ResourceStreamer := preload("res://scripts/core/resource_streamer.gd")
const ChronicleToastManagerScript := preload("res://scripts/ui/chronicle_toast_manager.gd")
const ActViEpilogueModalScript := preload("res://scripts/ui/act_vi_epilogue_modal.gd")
const TutorialDirector := preload("res://scripts/tutorial/tutorial_director.gd")
const TutorialAcademyModalScript := preload("res://scripts/ui/tutorial_academy_modal.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const GlobalCampaignAtlas2DScript := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const CampaignWorldSystemScript := preload("res://scripts/world/campaign_world_system.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const MusicDirectorScript := preload("res://scripts/core/music_director.gd")

enum ScreenState { SPLASH, MAIN_MENU, WORLD_3D, REGION_MAP, MATCH_3D }

var current_screen: ScreenState = ScreenState.SPLASH
var player_level: int = 1
var builder_unlock_level: int = 10
var run_profile: Dictionary = {}
var pending_post_match_shop: bool = false
var _rewards_modal: CampaignRewardsModal
var _match_summary_overlay: BattleInspectorOverlay
var _toast_manager: ChronicleToastManagerScript
var _act_vi_epilogue_modal: ActViEpilogueModalScript
var _pending_act_vi_epilogue: bool = false
var _pending_victory_draft: bool = false
var _pending_field_camp: bool = false
var _last_match_won: bool = false
var _last_match_details: Dictionary = {}
var _contextual_event_layer: CanvasLayer = null
var _contextual_event_banner: PanelContainer = null
var _contextual_event_lbl: Label = null
var _contextual_event_active_id: String = ""
var _last_battle_era_idx: int = 0
var _last_battle_stage_idx: int = 0
var last_victory_info: Dictionary = {}
var shop_offers: Array[Dictionary] = []
var shop_modal: PanelContainer
var shop_title_lbl: Label
var shop_gold_lbl: Label
var shop_items_box: VBoxContainer
var almanac_modal: PanelContainer
var almanac_tab_idx: int = 0
var almanac_list_box: VBoxContainer
var map_gold_lbl: Label
var map_relics_row: HBoxContainer
var map_seals_btn: Button
var map_resume_btn: Button
var sculpt_modal: PanelContainer
var sculpt_title_lbl: Label
var sculpt_desc_lbl: Label
var sculpt_suit_bar: HBoxContainer
var sculpt_grid: GridContainer
var sculpt_selected_suit: String = "CERVEN"
var sculpt_pending_offer_idx: int = -1
var endless_mode_selected: bool = false
var campaign_tier_row: HBoxContainer
var asc_val_lbl: Label
var endless_toggle_btn: Button
var campaign_diff_btn: Button
var pending_post_loss_spoils: Dictionary = {}

var ui_layer: CanvasLayer
var map_woodcut_layer: CanvasLayer
var map_woodcut_mat: ShaderMaterial
var map_print_btn: Button
var woodcut_mode: int = 3 # 3 = Liar's Bar PBR, 0 = Living Woodcut, 1 = Broadsheet Sepia, 2 = Classic Toon
var game_options: Dictionary = {}
var options_layer: CanvasLayer
var options_3d: LobbyOptions3DScript
var lobby_options_btn: Button
var lobby_dev_btn: Button
var lobby_story_dev_btn: Button
var lobby_alpha_lbl: Label
var _alpha_toast_layer: CanvasLayer = null
var _alpha_welcome_layer: CanvasLayer = null
var dev_inspector_layer: CanvasLayer
var dev_inspector: Control
var story_dev_layer: CanvasLayer
var story_dev_tool: Control
var comic_layer: CanvasLayer
var comic_player: ComicCutscenePlayerScript
var _campaign_entry_in_progress: bool = false
var _pending_win_comic_id: String = ""
var _pending_interlude_era_id: String = ""
var story_interlude_modal: StoryInterludeModalScript = null
var tavern_event_modal: TavernEventModalScript = null
var _chapter_nav_overlay: PanelContainer = null
var map_chapters_btn: Button = null
var map_quick_deck_btn: Button = null
var map_synergy_lbl: Label = null
var _pending_deck_builder_tutorial: bool = false
var _comic_music_muted: bool = false
var _loading_music_muted: bool = false
var power_bgm_player: AudioStreamPlayer
var _power_bgm_active: bool = false
var _power_bgm_duck_db: float = 0.0
var _power_bgm_cache: Dictionary = {}
var collection_close_btn: Button
var collection_det_close_btn: Button
var _explain_back_btn: Button
var _explain_return_to_builder: bool = false
var _collection_entry_by_key: Dictionary = {}
var map_btn_back: Button
var map_btn_guide: Button
var map_btn_nav: Button
var map_btn_shop: Button
var map_wooden_shop_sign: Control = null
var map_guide_title: Label
var map_guide_body: Label
var map_guide_next_btn: Button
var map_guide_ok_btn: Button
var map_nav_title: Label
var map_nav_close_btn: Button
var map_nav_row_widgets: Array[Dictionary] = []
var shop_reroll_btn: Button
var shop_close_btn: Button
var sculpt_cancel_btn: Button
var almanac_title_lbl: Label
var almanac_tab_btns: Array[Button] = []
var almanac_close_btn: Button
var era_label3d_nodes: Array[Dictionary] = []
var game_theme: Theme
var splash_control: Control
var splash_intro_node: Control
var menu_control: Control
var hud_3d_control: Control
var signs_box: VBoxContainer

var splash_time: float = 0.0
var splash_skipped: bool = false

# Audio & Music System (Theme, Map, Tavern + Ambient + SFX — Focus Gated & Bus Routed)
var bgm_player: AudioStreamPlayer
var amb_player: AudioStreamPlayer
var splash_sfx_player: AudioStreamPlayer
var battle_bgm_players: Dictionary = {}
var battle_music_intensity: float = 0.0
var battle_active_tier: String = "calm"
var battle_layer_gains: Dictionary = {"calm": 1.0, "epic": 0.0, "climax": 0.0}
var bgm_duck_timer: float = 0.0
var bgm_duck_db: float = 0.0
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_pool_idx: int = 0
var sfx_cache: Dictionary = {}
var bgm_cache: Dictionary = {}
var _bgm_paths: Dictionary = {}
var _music_director: RefCounted = null
var _sfx_paths: Dictionary = {}
var _sfx_aliases: Dictionary = {}
var _sfx_missing: Dictionary = {}
var _bgm_fade_tw: Tween = null
var audio_muted: bool = false
var audio_volume_pct: int = 85
var audio_drawer_open: bool = false
var mute_buttons: Array[Button] = []
var audio_toggle_btns: Array[Button] = []
var audio_drawers: Array[Control] = []
var audio_sliders: Array[HSlider] = []
var audio_pct_labels: Array[Label] = []
var active_bgm_key: String = ""
var _pre_shop_bgm_key: String = ""
var _battle_tier_switch_cooldown: float = 0.0
var _active_battle_bgm_sig: String = ""
var _bgm_switch_log: Array[Dictionary] = []
var _battle_uses_era_bgm: bool = false
var _tutorial_academy_modal: TutorialAcademyModalScript = null
var _return_to_deck_builder_after_practice: bool = false
var _pending_campaign_after_academy: bool = false
var music_enabled: bool = true # Active across Lialo Lobby, Map & In-Game Battle (paused automatically when unfocused).
var window_focused: bool = true
var _splash_audio_pending: bool = false
var mp_entry: Node = null
var intro_handdrawn_tex: Texture2D
var lobby_handdrawn_tex: Texture2D
var lobby_king_sheet_tex: Texture2D
var lobby_halberdier_sheet_tex: Texture2D
var lobby_jester_sheet_tex: Texture2D
var lobby_phoenix_sheet_tex: Texture2D
var lobby_empty_cards: Dictionary = {}
var suit_crest_cache: Dictionary = {}
var lobby_slash_fx_tex: Texture2D
var lobby_sparks_fx_tex: Texture2D

# Main Menu & 5 alternating card animations + Epické otváracie intro
var menu_sign_visuals: Array[Control] = []
var title_logo_node: Control
var title_tagline_node: Label
var logo_aura_canvas: Control
var lobby_sun_rect: ColorRect
var lobby_sun_mat: ShaderMaterial
var lobby_tavern_bg_rect: ColorRect
var lobby_tavern_bg_mat: ShaderMaterial
var lobby_sun_canvas: Control
var _lobby_redraw_accum: float = 0.0
var lobby_dark_veil: ColorRect
var transition_curtain: ColorRect
var lobby_fx_canvas: Control
var arsenal_layer: CanvasLayer
var arsenal_forge_bg: ArsenalForgeBg
var deck_modal: PanelContainer
var selected_deck_idx: int = 0
var collection_tab_idx: int = 0
var collection_flip_all: bool = true
var collection_grid: GridContainer
var collection_decks_box: VBoxContainer
var collection_blades_box: VBoxContainer
var collection_deck_builder: DeckBuilderPanelScript
var collection_tab_btns: Array[Button] = []
var collection_scroll: ScrollContainer
var collection_stats_lbl: Label
var collection_title_lbl: Label
var collection_flip_btn: Button
var collection_detail_modal: PanelContainer
var _active_collection_hover_slot: Control = null
var _active_collection_hover_reset: Callable = Callable()
var col_det_title: Label
var col_det_sub: Label
var col_det_art: TextureRect
var col_det_desc: Label
var col_det_badge: Label
const LOBBY_FRAME_INSET := 14
const LOBBY_CORNER_PAD := 10
const LOBBY_CORNER_INSET := LOBBY_FRAME_INSET + LOBBY_CORNER_PAD

var lobby_quit_btn: Button
var lobby_legal_footer: Label
var _menu_entrance_tweens: Array[Tween] = []
var lobby_anim_time: float = 0.0
var lobby_intro_time: float = 0.0
var lobby_intro_active: bool = false
var lobby_intro_cards: Array[Dictionary] = []
var lobby_prev_phase: int = -1
var lobby_choreographer: LobbyChoreoScript = null
var lobby_splash_btn: Button = null
var peddler_stall_3d: PeddlerStall3D = null
var peddler_stall_viewport: SubViewport = null
var peddler_stall_container: SubViewportContainer = null
var _deck_wizard_modal: PanelContainer = null
var _deck_wizard_panel: DeckBuilderPanel = null
var _era_card_hide_timer: Timer = null
var _era_card_hovered: bool = false
var showcase_cards: Array[Dictionary] = []
var showcase_spawn_accum: float = 0.0
var shuffle_cards: Array[Dictionary] = []
var shuffle_spawn_accum: float = 0.0
var card_face_cache: Dictionary = {}
var card_back_tex: Texture2D
var menu_icons_tex: Texture2D

# 3D Top-Down Mapa Kampane
var world_3d_root: Node3D
var _world_3d_built: bool = false
var world_env_node: WorldEnvironment
var world_map_env: Environment
var world_sun_light: DirectionalLight3D
var cam_pivot: Node3D
var cam_3d: Camera3D
var is_dragging_cam: bool = false
var cam_zoom: float = 1.0
var cam_target_pos := Vector3(0.0, 0.0, 3.0)
var compass_needle_ctrl: Control
var era_medallions: Array[Node3D] = []
var era_ring_meshes: Array[MeshInstance3D] = []
var map_tree_nodes: Array[Node3D] = []
var map_cloud_nodes: Array[Node3D] = []
var map_river_ripples: Array[Dictionary] = []
var map_sheep_actors: Array[Dictionary] = []
var map_mist_sheets: Array[Dictionary] = []
var era_beacon_lights: Array[OmniLight3D] = []
var map_trail_beads: Array[Node3D] = []
var map_frame_rect: TextureRect
var map_top_panel: PanelContainer
var book_folio_fx: Control
var map_open_active: bool = false
var map_open_time: float = 10.0
var map_cloud_bubbles: Array[Dictionary] = []
var hovered_era_idx: int = -1
var selected_era_idx: int = 0
var campaign_card_panel: PanelContainer
var campaign_title_lbl: Label
var campaign_desc_lbl: Label
var campaign_play_btn: Button
var era_towers: Array[Node3D] = []
var era_storm_clouds: Array[Node3D] = []
var era_story_badges: Array[Node3D] = []
var _regional_map_25d_inst: RegionalMap25D = null
var regional_map_25d: RegionalMap25D:
	get:
		return _ensure_regional_map_25d()
var _global_atlas_2d_inst: Control = null
var global_atlas_2d: Control:
	get:
		return _ensure_global_atlas_2d()
var _campaign_world_system_inst: CampaignWorldSystem = null
var campaign_world_system: CampaignWorldSystem:
	get:
		return _ensure_campaign_world_system()
var _pirate_ocean_map_3d_inst: PirateOceanMap3D = null
var pirate_ocean_map_3d: PirateOceanMap3D:
	get:
		return _ensure_pirate_ocean_map_3d()
var active_region_era_id: String = ""
var _return_to_region_after_match: bool = false
var _is_zooming_to_region: bool = false
var campaign_replay_story_btn: Button = null
var map_btn_deck: Button = null
var _shop_forge_bg_canvas: Control = null
var map_guide_modal: PanelContainer
var map_nav_modal: PanelContainer
var first_map_guide_shown: bool = false
var first_battle_tutorial_done: bool = false
var _card_faces_preloaded: bool = false
var _idle_prewarm_step: int = 0
var _idle_prewarm_timer: float = 0.0
var _idle_prewarm_done: bool = false
var _idle_prewarm_armed: bool = false
var _campaign_prewarmed: bool = false
var _shop_prewarmed: bool = false
var _loading_coordinator: SceneLoadingCoordinator = null
var _card_faces_batch_id: String = ""
var _card_face_entries: Array[Dictionary] = []
var _card_face_reg_idx: int = 0

var _battle_3d_inst: Node3D = null
var battle_3d: Node3D:
	get:
		return _ensure_battle_3d()

const BattleTable3DScript = preload("res://scripts/battle_table_3d.gd")
const Toon = preload("res://scripts/toon_style.gd")
const PeddlerStall3DScript = preload("res://scripts/ui/peddler_stall_3d.gd")
const MOUNTAIN_SHADER := preload("res://shaders/mountain_toon.gdshader")
const MAP_PARCHMENT_SHADER := preload("res://shaders/map_parchment.gdshader")
const LOBBY_SUN_SHADER := preload("res://shaders/lobby_sun.gdshader")
const LOBBY_ABSTRACT_BG_SHADER := preload("res://shaders/lobby_abstract_bg.gdshader")
const INK_STORM_SHADER := preload("res://shaders/ink_storm_cloud.gdshader")
const FONT_DISPLAY_PATH := "res://assets/fonts/LialoDisplay.ttf"
const FONT_UI_PATH := "res://assets/fonts/LialoBody.ttf"

const LOBBY_SUITS = [
	{"id": "CERVEN", "sym": "H", "col": Color(0.86, 0.20, 0.24)},
	{"id": "ZELEN",  "sym": "L", "col": Color(0.16, 0.56, 0.38)},
	{"id": "ZALUD",  "sym": "A", "col": Color(0.56, 0.40, 0.18)},
	{"id": "GULA",   "sym": "B", "col": Color(0.90, 0.50, 0.18)}
]
const LOBBY_RANKS = ["7", "8", "9", "10", "D", "H", "K", "E"]

const PLAYER_DECKS = [
	{
		"id": "klasic",
		"era_id": "stredovek",
		"name": "Classic Leather",
		"name_cs": "Klasická kůže",
		"desc": "Saddle-stitched tavern leather & oak crests. Balanced deck & gauntlets.",
		"desc_cs": "Šitá krčmová kůže a dubové erby. Vyvážený balíček a rukavice.",
		"back_tex": "res://assets/table/deck_back_klasic.png",
		"box_style": "klasic",
		"glove_col": Color(0.45, 0.30, 0.18),
		"border_col": Color(0.85, 0.68, 0.30),
		"use_iron": false,
		"start_bonus_pts": 0,
		"bonus_puf": 0,
		"extra_draw": 0,
	},
	{
		"id": "antika",
		"era_id": "antika",
		"name": "Pharaoh's Vault",
		"name_cs": "Faraonův poklad",
		"desc": "Winged scarab papyrus codex, golden bracers & +15 start points.",
		"desc_cs": "Papyrus se skarabem a okem Hora, zlaté nátepníky a +15 b. do startu.",
		"back_tex": "res://assets/table/deck_back_antika.png",
		"box_style": "antika",
		"glove_col": Color(0.62, 0.45, 0.14),
		"border_col": Color(0.96, 0.74, 0.26),
		"use_iron": false,
		"start_bonus_pts": 15,
		"bonus_puf": 0,
		"extra_draw": 0,
	},
	{
		"id": "rim",
		"era_id": "rim",
		"name": "Legion's Aegis",
		"name_cs": "Štít legie",
		"desc": "Imperial vermilion scutum & Aquila bronze. Roman steel & +10 start pts.",
		"desc_cs": "Purpurový štít s orlem a blesky, římská ocel a +10 bodů do startu.",
		"back_tex": "res://assets/table/deck_back_rim.png",
		"box_style": "rim",
		"glove_col": Color(0.42, 0.18, 0.16),
		"border_col": Color(0.91, 0.44, 0.32),
		"use_iron": true,
		"start_bonus_pts": 10,
		"bonus_puf": 0,
		"extra_draw": 0,
	},
	{
		"id": "stredovek",
		"era_id": "stredovek",
		"name": "Iron Crown",
		"name_cs": "Železná koruna",
		"desc": "Cathedral iron & Wenceslas crown plate, knightly gloves & +1 Fire Phial.",
		"desc_cs": "Katedrální železo se Svatováclavskou korunou, pláty a +1 Baňka ohně.",
		"back_tex": "res://assets/table/deck_back_stredovek.png",
		"box_style": "stredovek",
		"glove_col": Color(0.28, 0.33, 0.40),
		"border_col": Color(0.58, 0.83, 0.69),
		"use_iron": true,
		"start_bonus_pts": 0,
		"bonus_puf": 1,
		"extra_draw": 0,
	},
	{
		"id": "objavy",
		"era_id": "objavy",
		"name": "Corsair's Grip",
		"name_cs": "Korzárův stisk",
		"desc": "Portolan sea chart & caravel seal, seafarer gloves & +1 extra card.",
		"desc_cs": "Námořní portolánová mapa s karavelou, rukavice a +1 karta navíc.",
		"back_tex": "res://assets/table/deck_back_objavy.png",
		"box_style": "objavy",
		"glove_col": Color(0.14, 0.25, 0.36),
		"border_col": Color(0.30, 0.78, 0.94),
		"use_iron": false,
		"start_bonus_pts": 0,
		"bonus_puf": 0,
		"extra_draw": 1,
	}
]

const ERAS_DATA = [
	{
		"id": "antika",
		"name": "Ancient Egypt & Greece",
		"name_cs": "Starověký Egypt a Řecko",
		"boss": "Pharaoh Ramesses",
		"boss_cs": "Faraon Ramesse",
		"skin_name": "Golden Pharaoh Bracers",
		"skin_name_cs": "Zlaté faraonovy nátepníky",
		"glove_col": Color(0.55, 0.40, 0.12),
		"border_col": Color(0.96, 0.74, 0.26),
		"target": 220,
		"pos": Vector3(0.4, 0, 14.0),
		"color": Color(0.91, 0.76, 0.41)
	},
	{
		"id": "rim",
		"name": "Roman Empire",
		"name_cs": "Římská říše",
		"boss": "Julius Caesar",
		"boss_cs": "Julius Caesar",
		"skin_name": "Roman Legion Vambraces",
		"skin_name_cs": "Chrániče římské legie",
		"glove_col": Color(0.45, 0.14, 0.14),
		"border_col": Color(0.91, 0.44, 0.32),
		"target": 360,
		"pos": Vector3(-14.4, 0, 6.8),
		"color": Color(0.90, 0.43, 0.31)
	},
	{
		"id": "stredovek",
		"name": "Medieval Realm",
		"name_cs": "Středověké království",
		"boss": "King Charles IV",
		"boss_cs": "Král Karel IV.",
		"skin_name": "Knightly Iron Gauntlets",
		"skin_name_cs": "Rytířské železné rukavice",
		"glove_col": Color(0.24, 0.29, 0.35),
		"border_col": Color(0.58, 0.83, 0.69),
		"target": 540,
		"pos": Vector3(-14.4, 0, -7.6),
		"color": Color(0.58, 0.83, 0.69)
	},
	{
		"id": "objavy",
		"name": "Age of Sail (Corsairs)",
		"name_cs": "Éra objevů a korzárů",
		"boss": "Pirate Queen Anne",
		"boss_cs": "Pirátská královna Anna",
		"skin_name": "Corsair Hook & Cuff",
		"skin_name_cs": "Korzárská manžeta",
		"glove_col": Color(0.10, 0.22, 0.33),
		"border_col": Color(0.30, 0.78, 0.94),
		"target": 780,
		"pos": Vector3(8.4, 0, -11.6),
		"color": Color(0.30, 0.78, 0.94)
	},
	{
		"id": "prohibicia",
		"name": "1930s Prohibition",
		"name_cs": "Prohibice 30. let",
		"boss": "Al Capone",
		"boss_cs": "Al Capone",
		"skin_name": "Cosa Nostra Black Gloves",
		"skin_name_cs": "Černé mafiánské rukavice",
		"glove_col": Color(0.12, 0.12, 0.15),
		"border_col": Color(0.78, 0.49, 1.0),
		"target": 1080,
		"pos": Vector3(17.2, 0, 0.4),
		"color": Color(0.78, 0.49, 1.0)
	},
	{
		"id": "pravek_ua",
		"name": "Prehistoric Ukraine",
		"name_cs": "Pravěk • Ukrajina",
		"boss": "Elder Bone-Carver",
		"boss_cs": "Stařešina řezbář",
		"skin_name": "Mammoth-Ivory Wraps",
		"skin_name_cs": "Mamutí kostěné nátepníky",
		"glove_col": Color(0.36, 0.25, 0.16),
		"border_col": Color(0.68, 0.84, 0.96),
		"target": 180,
		"pos": Vector3(8.0, 0, 16.5),
		"color": Color(0.68, 0.84, 0.96)
	},
	{
		"id": "vikings",
		"name": "Viking Age • Nordic Fjords",
		"name_cs": "Éra Vikingů • Severské fjordy",
		"boss": "Jarl Astrid Storm-Caller",
		"boss_cs": "Jarl Astrid Bouřková",
		"skin_name": "Runed Iron Arm-Rings",
		"skin_name_cs": "Runové železné náramky",
		"glove_col": Color(0.16, 0.24, 0.34),
		"border_col": Color(0.46, 0.84, 1.0),
		"target": 420,
		"pos": Vector3(-6.0, 0, -15.5),
		"color": Color(0.46, 0.84, 1.0)
	},
	{
		"id": "inca",
		"name": "Inca Empire • Andes",
		"name_cs": "Incká říše • Andy",
		"boss": "Sapa Capac Yupanqui",
		"boss_cs": "Sapa Capac Yupanqui",
		"skin_name": "Golden Inti Bracers",
		"skin_name_cs": "Zlaté Intiho nátepníky",
		"glove_col": Color(0.56, 0.28, 0.14),
		"border_col": Color(0.95, 0.76, 0.26),
		"target": 520,
		"pos": Vector3(-16.0, 0, 12.0),
		"color": Color(0.95, 0.76, 0.26)
	},
	{
		"id": "samurai",
		"name": "Samurai • Feudal Japan",
		"name_cs": "Samurajové • Feudální Japonsko",
		"boss": "Daimyo Kageyama",
		"boss_cs": "Daimjó Kagejama",
		"skin_name": "Lacquered Silk Kote",
		"skin_name_cs": "Lakované hedvábné kote",
		"glove_col": Color(0.32, 0.10, 0.12),
		"border_col": Color(0.90, 0.38, 0.42),
		"target": 620,
		"pos": Vector3(18.5, 0, 6.5),
		"color": Color(0.90, 0.38, 0.42)
	},
	{
		"id": "pacific",
		"name": "Maori & Pacific • Aotearoa",
		"name_cs": "Maorové & Pacifik • Aotearoa",
		"boss": "Navigator Tama-te-Rangi",
		"boss_cs": "Navigátor Tama-te-Rangi",
		"skin_name": "Woven Flax & Pounamu Wraps",
		"skin_name_cs": "Pletené lněné omotávky",
		"glove_col": Color(0.16, 0.36, 0.34),
		"border_col": Color(0.34, 0.84, 0.74),
		"target": 690,
		"pos": Vector3(22.0, 0, 16.0),
		"color": Color(0.34, 0.84, 0.74)
	},
	{
		"id": "england_industrial",
		"name": "Industrial Revolution • England",
		"name_cs": "Průmyslová revoluce • Anglie",
		"boss": "Chief Chronometer Engineer",
		"boss_cs": "Hlavní inženýr chronometrů",
		"skin_name": "Riveted Brass Gauntlets",
		"skin_name_cs": "Nýtované mosazné rukavice",
		"glove_col": Color(0.28, 0.22, 0.16),
		"border_col": Color(0.80, 0.62, 0.36),
		"target": 840,
		"pos": Vector3(-11.0, 0, -6.5),
		"color": Color(0.80, 0.62, 0.36)
	},
	{
		"id": "japan_1945",
		"name": "World War II • Japan 1945",
		"name_cs": "2. světová válka • Japonsko 1945",
		"boss": "Shrine Keeper of the Eastern Line",
		"boss_cs": "Strážce východní svatyně",
		"skin_name": "Indigo Archivist Cuffs",
		"skin_name_cs": "Indigové manžety archiváře",
		"glove_col": Color(0.18, 0.20, 0.28),
		"border_col": Color(0.82, 0.50, 0.44),
		"target": 1160,
		"pos": Vector3(21.0, 0, -2.5),
		"color": Color(0.82, 0.50, 0.44)
	},
	{
		"id": "usa_2027",
		"name": "Observatory-Temple • 2027",
		"name_cs": "Observatoř-chrám • 2027",
		"boss": "The Horologist",
		"boss_cs": "Hodinář času",
		"skin_name": "Chronometer Key Wraps",
		"skin_name_cs": "Klíčové rukavice chronometru",
		"glove_col": Color(0.16, 0.24, 0.32),
		"border_col": Color(0.50, 0.86, 0.98),
		"target": 1320,
		"pos": Vector3(-22.5, 0, -10.5),
		"color": Color(0.50, 0.86, 0.98)
	}
]

func _find_era_data_idx(era_id: String) -> int:
	var target := era_id.strip_edges().to_lower()
	for i in range(ERAS_DATA.size()):
		if str(ERAS_DATA[i].get("id", "")).to_lower() == target:
			return i
	return -1

func _get_font(display: bool = false) -> Font:
	var p := FONT_DISPLAY_PATH if display else FONT_UI_PATH
	if ResourceLoader.exists(p):
		var f := load(p) as Font
		if f:
			return f
	return ThemeDB.fallback_font

func _get_quill_font() -> Font:
	return _get_font(false)

func _build_global_theme() -> Theme:
	var th := Theme.new()
	var ui_font := _get_font(false)
	var disp_font := _get_font(true)
	th.default_font = ui_font
	th.default_font_size = 18
	th.set_font("font", "Label", ui_font)
	th.set_font("font", "Button", disp_font)
	th.set_font_size("font_size", "Label", 18)
	th.set_font_size("font_size", "Button", 17)
	th.set_color("font_color", "Label", Color(0.95, 0.91, 0.82))
	th.set_color("font_color", "Button", Color(0.98, 0.92, 0.78))
	th.set_color("font_hover_color", "Button", Color(1.0, 0.88, 0.46))

	var b_norm := LialoTheme.make_button_style("normal", LialoTheme.BORDER_GOLD, 10)
	b_norm.content_margin_left = 16; b_norm.content_margin_right = 16
	b_norm.content_margin_top = 9; b_norm.content_margin_bottom = 10
	th.set_stylebox("normal", "Button", b_norm)

	var b_hov := LialoTheme.make_button_style("hover", LialoTheme.BORDER_GOLD_BRIGHT, 10)
	b_hov.content_margin_left = 16; b_hov.content_margin_right = 16
	th.set_stylebox("hover", "Button", b_hov)

	var b_press := LialoTheme.make_button_style("pressed", LialoTheme.BORDER_GOLD, 10)
	b_press.content_margin_left = 16; b_press.content_margin_right = 16
	th.set_stylebox("pressed", "Button", b_press)

	var b_dis := LialoTheme.make_button_style("disabled", LialoTheme.BORDER_BRONZE, 10)
	b_dis.content_margin_left = 16; b_dis.content_margin_right = 16
	th.set_stylebox("disabled", "Button", b_dis)
	th.set_color("font_disabled_color", "Button", LialoTheme.TEXT_MUTED * Color(1, 1, 1, 0.7))

	var pan := LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 12, 16, 12)
	th.set_stylebox("panel", "PanelContainer", pan)
	return th

func _setup_audio_engine() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = "Music"
	bgm_player.volume_db = -6.0
	add_child(bgm_player)

	power_bgm_player = AudioStreamPlayer.new()
	power_bgm_player.bus = "Music"
	power_bgm_player.volume_db = -3.0
	add_child(power_bgm_player)

	amb_player = AudioStreamPlayer.new()
	amb_player.bus = "Ambience"
	amb_player.volume_db = -13.0
	add_child(amb_player)

	splash_sfx_player = AudioStreamPlayer.new()
	splash_sfx_player.bus = "SFX"
	splash_sfx_player.volume_db = -4.5
	add_child(splash_sfx_player)

	for b_layer in ["calm", "epic", "climax"]:
		var bp := AudioStreamPlayer.new()
		bp.bus = "Music"
		bp.volume_db = -80.0
		add_child(bp)
		battle_bgm_players[b_layer] = bp

	for _i in range(12):
		var sp := AudioStreamPlayer.new()
		sp.bus = "SFX"
		sp.volume_db = -6.0
		add_child(sp)
		sfx_pool.append(sp)

	# Register BGM stems for lazy on-demand loading via GameAudio (cuts boot I/O & static RAM dramatically)
	_bgm_paths = {
		"lobby": "res://assets/audio/bgm_lobby_znelka",
		"map": "res://assets/audio/bgm_campaign_map",
		"battle_calm": "res://assets/audio/bgm_battle_calm",
		"battle_epic": "res://assets/audio/bgm_battle_epic",
		"battle_climax": "res://assets/audio/bgm_boss_final",
		"battle_boss": "res://assets/audio/bgm_boss_final",
		"era_antika": "res://assets/audio/bgm_era1_egypt",
		"era_rim": "res://assets/audio/bgm_era2_rome",
		"era_stredovek": "res://assets/audio/bgm_era3_bohemia",
		"era_objavy": "res://assets/audio/bgm_era4_pirates",
		"era_prohibicia": "res://assets/audio/bgm_era5_chicago",
		"era_act_vi": "res://assets/audio/bgm_boss_final",
		"defeat": "res://assets/audio/bgm_defeat_gallows",
		"shop": "res://assets/audio/bgm_campaign_map",
		"comic": "res://assets/audio/bgm_comic_global_opening",
		"victory": "res://assets/audio/bgm_lobby_znelka",
		"amb_tavern": "res://assets/audio/amb_tavern",
		"amb_globe_space": "res://assets/audio/amb_globe_space",
	}

	_sfx_paths.clear()
	for sfx_key in [
		"splash_fujara", "ui_hover", "ui_click", "card_hover",
		"card_shuffle", "card_deal", "card_throw_whoosh", "card_slam",
		"card_draw", "puf", "win", "lose",
		"card_ace_strike", "card_seven_curse", "card_suit_shift", "card_shield_guard",
		"anim_sword_unsheathe", "anim_sword_slash", "anim_sword_cleave",
		"anim_parry_clang", "anim_combo_slam",
		"btn_wooden_slam", "btn_ghost_curse",
		"power_vampire_master", "power_vampire_cast", "power_vampire_shift", "power_vampire_impact", "power_vampire_tail",
		"power_storm_master", "power_storm_cast", "power_storm_shift", "power_storm_impact", "power_storm_tail"
	]:
		_sfx_paths[sfx_key] = "res://assets/audio/sfx_%s" % sfx_key

	for slug in ["phoenix", "mirror", "alchemist", "midas", "chronos", "oracle", "jester", "hex", "magnet", "shield", "gambler", "plague", "crown"]:
		for stg in ["cast", "shift", "impact", "tail"]:
			var pk := "power_%s_%s" % [slug, stg]
			_sfx_paths[pk] = "res://assets/audio/sfx_%s" % pk
	for opt_key in [
		"relic_soul_bell", "relic_blood_seal", "relic_fire_rune", "relic_hourglass", "relic_tankard",
		"relic_bone_dice", "relic_censer", "relic_coin_purse", "relic_whetstone", "relic_phoenix_box",
		"shield_charge_1", "shield_charge_2", "shield_charge_3", "shield_block", "shield_reflect",
		"bankai_ignite", "overcharge_warn", "edition_mage", "edition_knight", "edition_merchant", "edition_thief",
		"distant_thunder", "ignis_cutscene",
		"comic_ink_brush", "comic_seal_crack", "comic_shing", "comic_wooden_slam", "comic_whoosh"
	]:
		_sfx_paths[opt_key] = "res://assets/audio/sfx_%s" % opt_key

	_sfx_aliases = {
		"shield_charge_3": "relic_soul_bell",
		"prop_coins": "relic_coin_purse",
		"prop_dice": "relic_bone_dice",
		"prop_tankard": "relic_tankard",
		"boss_omen": "relic_censer",
		"sword_draw": "edition_knight",
	}

func _get_bgm_stream(key: String) -> AudioStream:
	if key == "":
		return null
	if bgm_cache.has(key):
		return bgm_cache[key] as AudioStream
	var ga := get_node_or_null("/root/GameAudio")
	var stem: String = str(_bgm_paths.get(key, ""))
	var st: AudioStream = null
	if stem != "":
		st = ga.call("get_stream", stem, true) as AudioStream if ga != null else _load_audio(stem, true)
	if st == null:
		match key:
			"battle_climax":
				st = _get_bgm_stream("battle_epic")
			"battle_boss":
				st = _get_bgm_stream("battle_climax")
			"battle":
				st = _get_bgm_stream("battle_epic")
				if st == null:
					st = _get_bgm_stream("battle_climax")
	if st != null:
		bgm_cache[key] = st
	return st

func _has_bgm(key: String) -> bool:
	if bgm_cache.has(key):
		return bgm_cache[key] != null
	if key == "battle":
		return _has_bgm("battle_epic") or _has_bgm("battle_climax")
	var stem := str(_bgm_paths.get(key, ""))
	if stem != "" and (ResourceLoader.exists(stem + ".mp3") or ResourceLoader.exists(stem + ".wav") or FileAccess.file_exists(stem + ".mp3")):
		return true
	if key == "battle_climax":
		return _has_bgm("battle_epic")
	if key == "battle_boss":
		return _has_bgm("battle_climax")
	return false

func _get_sfx_stream(key: String) -> AudioStream:
	if key == "":
		return null
	if sfx_cache.has(key):
		return sfx_cache[key] as AudioStream
	if _sfx_missing.has(key):
		return null
	var ga := get_node_or_null("/root/GameAudio")
	var stem := str(_sfx_paths.get(key, "res://assets/audio/sfx_%s" % key))
	var st: AudioStream = null
	if ResourceLoader.exists(stem + ".mp3") or ResourceLoader.exists(stem + ".wav") or FileAccess.file_exists(stem + ".mp3"):
		st = ga.call("get_stream", stem, false) as AudioStream if ga != null else _load_audio(stem, false)
	if st == null and _sfx_aliases.has(key):
		st = _get_sfx_stream(str(_sfx_aliases[key]))
	if st != null:
		sfx_cache[key] = st
	else:
		_sfx_missing[key] = true
	return st

func _load_audio(stem_or_path: String, loop: bool) -> AudioStream:
	var stem := stem_or_path.get_basename() if (stem_or_path.ends_with(".mp3") or stem_or_path.ends_with(".wav")) else stem_or_path
	var mp3_path := stem + ".mp3"
	if ResourceLoader.exists(mp3_path):
		var st_mp3 := load(mp3_path)
		if st_mp3 is AudioStreamMP3:
			var dup := (st_mp3 as AudioStreamMP3).duplicate() as AudioStreamMP3
			if dup:
				dup.loop = loop
				return dup
			(st_mp3 as AudioStreamMP3).loop = loop
			return st_mp3
	if FileAccess.file_exists(mp3_path):
		var raw := FileAccess.get_file_as_bytes(mp3_path)
		if not raw.is_empty():
			var mp3 := AudioStreamMP3.load_from_buffer(raw)
			if mp3:
				mp3.loop = loop
				return mp3
	return _load_wav(stem + ".wav", loop)

func _load_wav(path: String, loop: bool) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var st := load(path)
	if st is AudioStreamWAV:
		var wav := st as AudioStreamWAV
		if loop:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var chans := 2 if wav.stereo else 1
			if bytes_per_sample > 0 and chans > 0:
				wav.loop_end = int(wav.data.size() / (bytes_per_sample * chans))
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return st

func _calc_vol_db(base_db: float, channel_pct: int = 100) -> float:
	if audio_muted or channel_pct <= 0:
		return -80.0
	return base_db

func _notification(what: int) -> void:
	if "--script" in OS.get_cmdline_args():
		return
	if what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT or what == Window.NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_on_window_focus_changed(false)
	elif what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN or what == Window.NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_on_window_focus_changed(true)

func _on_window_focus_changed(focused: bool) -> void:
	window_focused = focused
	if DisplayServer.get_name() != "headless" and not ("--script" in OS.get_cmdline_args()):
		if focused:
			var fc := int(game_options.get("fps_cap", 60))
			Engine.max_fps = fc if fc > 0 else 0
		else:
			Engine.max_fps = 15
	var paused := not focused
	_sync_music_pause_state()
	if is_instance_valid(splash_intro_node) and splash_intro_node.has_method("set_audio_paused"):
		splash_intro_node.call("set_audio_paused", paused)
	if is_instance_valid(splash_sfx_player) and not is_instance_valid(splash_intro_node):
		var sp_st := _get_sfx_stream("splash_fujara") if (focused and current_screen == ScreenState.SPLASH and (_splash_audio_pending or not splash_sfx_player.playing) and splash_time < 4.5 and not audio_muted and audio_volume_pct > 0) else null
		if sp_st != null:
			splash_sfx_player.stream = sp_st
			splash_sfx_player.volume_db = _calc_vol_db(-3.5)
			splash_sfx_player.stream_paused = false
			splash_sfx_player.play()
			_splash_audio_pending = false
		else:
			splash_sfx_player.stream_paused = paused
	for sp in sfx_pool:
		if is_instance_valid(sp):
			sp.stream_paused = paused
	_apply_audio_state()

func _apply_audio_state() -> void:
	var master_pct := clampi(int(game_options.get("master_volume", 100)), 0, 100)
	var sfx_pct := clampi(int(audio_volume_pct), 0, 100)
	var mus_pct := clampi(int(game_options.get("music_volume", 75)), 0, 100)
	var amb_pct := clampi(int(game_options.get("ambient_volume", 70)), 0, 100)
	var mute_master := (not window_focused) or audio_muted or master_pct <= 0
	var ga := get_node_or_null("/root/GameAudio")
	if ga != null:
		ga.call("apply_options", {
			"muted": mute_master,
			"master_volume": master_pct,
			"sfx_volume": sfx_pct,
			"music_volume": mus_pct,
			"ambient_volume": amb_pct,
		})
	else:
		AudioServer.set_bus_mute(0, mute_master)
	if ga == null:
		bgm_player.volume_db = _calc_vol_db(-5.5 if active_bgm_key == "lobby" else -6.5, mus_pct)
		amb_player.volume_db = _calc_vol_db(-12.5, amb_pct)
	if is_instance_valid(splash_sfx_player):
		splash_sfx_player.volume_db = _calc_vol_db(-4.5, sfx_pct)
	if is_instance_valid(splash_intro_node) and splash_intro_node.has_method("set_audio_volume_db"):
		splash_intro_node.call("set_audio_volume_db", _calc_vol_db(-3.5, master_pct))
	if active_bgm_key == "battle":
		_apply_battle_layer_volumes()
	var is_off := (audio_muted or audio_volume_pct <= 0)
	var arrow_sym := "▴" if audio_drawer_open else "▾"
	for tb in audio_toggle_btns:
		if is_instance_valid(tb):
			tb.text = ("OFF %s" % arrow_sym) if is_off else ("%d%% %s" % [audio_volume_pct, arrow_sym])
			LialoIcons.apply_button_icon(tb, "sound_off" if is_off else "sound_on", 16)
	for mb in mute_buttons:
		if is_instance_valid(mb):
			mb.text = "Muted" if is_off else "Mute"
	for sl in audio_sliders:
		if is_instance_valid(sl) and int(round(sl.value)) != audio_volume_pct:
			sl.set_value_no_signal(float(audio_volume_pct))
	for lbl in audio_pct_labels:
		if is_instance_valid(lbl):
			lbl.text = "%d%%" % (0 if audio_muted else audio_volume_pct)
	for dr in audio_drawers:
		if is_instance_valid(dr):
			dr.visible = audio_drawer_open
	if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("set_audio_hud"):
		_battle_3d_inst.set_audio_hud(audio_muted, audio_volume_pct)

func _toggle_audio_drawer() -> void:
	audio_drawer_open = not audio_drawer_open
	_play_sfx("ui_hover", -8.0, 1.1)
	_apply_audio_state()

func _stop_battle_bgm_layers() -> void:
	bgm_duck_timer = 0.0
	bgm_duck_db = 0.0
	for k in battle_bgm_players.keys():
		var bp: AudioStreamPlayer = battle_bgm_players[k]
		if is_instance_valid(bp):
			bp.stop()
			bp.volume_db = -80.0

func _has_layered_battle_bgm() -> bool:
	return _has_bgm("battle_calm") or _has_bgm("battle_epic") or _has_bgm("battle_climax")

func _apply_battle_layer_volumes() -> void:
	var mus_pct := clampi(int(game_options.get("music_volume", 75)), 0, 100)
	var total_duck := minf(bgm_duck_db, _power_bgm_duck_db)
	for k in battle_bgm_players.keys():
		var bp: AudioStreamPlayer = battle_bgm_players[k]
		if not is_instance_valid(bp):
			continue
		var w := clampf(float(battle_layer_gains.get(k, 0.0)), 0.0, 1.0)
		bp.volume_db = _calc_vol_db(-6.5 + linear_to_db(w) + total_duck, mus_pct) if w > 0.008 else -80.0

func _on_power_card_bgm_requested(slug: String, active: bool) -> void:
	_power_bgm_active = active
	if active and slug != "":
		var st: AudioStream = _power_bgm_cache.get(slug, null) as AudioStream
		if st == null:
			for ext in ["mp3", "ogg", "wav"]:
				var p := "res://assets/audio/bgm_power_%s.%s" % [slug, ext]
				if ResourceLoader.exists(p) or FileAccess.file_exists(p):
					st = load(p) as AudioStream
					if st != null:
						_power_bgm_cache[slug] = st
						break
		if st != null and music_enabled and is_instance_valid(power_bgm_player):
			var mus_pct := clampi(int(game_options.get("music_volume", 75)), 0, 100)
			power_bgm_player.stream = st
			power_bgm_player.volume_db = _calc_vol_db(-2.5, mus_pct)
			power_bgm_player.stream_paused = _is_music_muted_or_paused()
			power_bgm_player.play(0.0)
	elif not active and is_instance_valid(power_bgm_player) and power_bgm_player.playing:
		var tw := create_tween()
		tw.tween_property(power_bgm_player, "volume_db", -80.0, 0.35)
		tw.tween_callback(func():
			if is_instance_valid(power_bgm_player) and not _power_bgm_active:
				power_bgm_player.stop()
		)

func _update_battle_music_mix(delta: float) -> void:
	if active_bgm_key != "battle" or not _has_layered_battle_bgm():
		return
	_battle_tier_switch_cooldown = maxf(0.0, _battle_tier_switch_cooldown - delta)
	var _tier_before := battle_active_tier
	bgm_duck_timer = maxf(0.0, bgm_duck_timer - delta)
	var target_duck := -5.5 if bgm_duck_timer > 0.0 else 0.0
	bgm_duck_db = lerpf(bgm_duck_db, target_duck, clampf(delta * (5.5 if bgm_duck_timer > 0.0 else 2.6), 0.0, 1.0))
	var target_p_duck := (-22.0 if (is_instance_valid(power_bgm_player) and power_bgm_player.playing) else -10.0) if _power_bgm_active else 0.0
	_power_bgm_duck_db = lerpf(_power_bgm_duck_db, target_p_duck, clampf(delta * (8.0 if _power_bgm_active else 2.4), 0.0, 1.0))
	var target_int := 0.0
	var is_boss_stage := false
	if is_instance_valid(_battle_3d_inst):
		var sd_mix: Dictionary = _battle_3d_inst.active_stage_data
		var boss_flag := bool(sd_mix.get("is_boss", false)) if sd_mix.has("is_boss") else (int(sd_mix.get("stage_idx", 0)) >= 3)
		is_boss_stage = boss_flag or str(sd_mix.get("contract_id", "")) == "SIDE_ACT_VI_SCRIBES_DOOR" or int(_battle_3d_inst.active_endless_ante) > 0
		var t_sc := maxf(1.0, float(_battle_3d_inst.target_score))
		var p_sc := float(_battle_3d_inst.player_score)
		var a_sc := float(_battle_3d_inst.ai_score)
		var score_prog := maxf(p_sc, a_sc) / t_sc
		var p_hp_ratio := clampf(float(_battle_3d_inst.player_hp) / maxf(1.0, float(_battle_3d_inst.player_max_hp)), 0.0, 1.0)
		var a_hp_ratio := clampf(float(_battle_3d_inst.ai_hp) / maxf(1.0, float(_battle_3d_inst.ai_max_hp)), 0.0, 1.0)
		var hp_prog := 1.0 - minf(p_hp_ratio, a_hp_ratio)
		var deficit_pressure := clampf((a_sc - p_sc) / (t_sc * 0.45), 0.0, 0.22)
		target_int = clampf(maxf(score_prog, hp_prog * 0.95) + deficit_pressure, 0.0, 1.0)
	elif is_instance_valid(mp_entry):
		var mp_arena: Node = mp_entry.get("_arena") as Node
		if is_instance_valid(mp_arena):
			var ps_v: Variant = mp_arena.get("public_state")
			if ps_v is Dictionary and not (ps_v as Dictionary).is_empty():
				var ps := ps_v as Dictionary
				var seats_arr: Array = ps.get("seats", [])
				var max_hp_drop := 0.0
				var sum_hp_drop := 0.0
				var seat_cnt := 0
				var any_bankai := false
				for s_v in seats_arr:
					if s_v is Dictionary:
						var s := s_v as Dictionary
						var mhp := maxf(1.0, float(s.get("max_hp", 120.0)))
						var hp := clampf(float(s.get("hp", mhp)), 0.0, mhp)
						var drop := 1.0 - (hp / mhp)
						max_hp_drop = maxf(max_hp_drop, drop)
						sum_hp_drop += drop
						seat_cnt += 1
						if bool(s.get("bankai_active", false)):
							any_bankai = true
				var avg_drop := (sum_hp_drop / float(maxi(1, seat_cnt))) if seat_cnt > 0 else 0.0
				var hp_pressure := max_hp_drop * 0.65 + avg_drop * 0.35
				var round_num := maxi(1, int(ps.get("round_num", 1)))
				var turn_prog := clampf(float(round_num - 1) / 14.0, 0.0, 0.38)
				var seal_boost := 0.24 if any_bankai else 0.0
				var bfx: Variant = mp_arena.get("bankai_fx")
				if is_instance_valid(bfx) and bool((bfx as Object).get("_aura_active")):
					seal_boost = maxf(seal_boost, 0.24)
				target_int = clampf(hp_pressure * 0.78 + turn_prog + seal_boost, 0.0, 1.0)
	battle_music_intensity = lerpf(battle_music_intensity, target_int, clampf(delta * 1.4, 0.0, 1.0))

	# Hysteresis tier selection: only one independent BGM track owns the mix (clean 0.7s crossfade, no clashing dual songs).
	var has_calm: bool = (battle_bgm_players.get("calm", null) != null and (battle_bgm_players["calm"] as AudioStreamPlayer).stream != null) or _has_bgm("battle_calm")
	var has_epic: bool = _has_bgm("battle_epic")
	var has_climax: bool = _has_bgm("battle_climax") or _has_bgm("battle_boss")
	var calm_to_epic_th := 0.62 if _battle_uses_era_bgm else 0.45
	if is_boss_stage and _has_bgm("battle_boss"):
		battle_active_tier = "climax"
	elif battle_active_tier == "calm":
		if battle_music_intensity >= calm_to_epic_th:
			if has_epic:
				battle_active_tier = "epic"
			elif has_climax:
				battle_active_tier = "climax"
	elif battle_active_tier == "epic":
		if battle_music_intensity >= 0.78 and has_climax:
			battle_active_tier = "climax"
		elif battle_music_intensity <= 0.25 and has_calm and not is_boss_stage:
			battle_active_tier = "calm"
	elif battle_active_tier == "climax":
		if battle_music_intensity <= 0.62 and has_epic:
			battle_active_tier = "epic"
		elif battle_music_intensity <= 0.25 and has_calm and not is_boss_stage:
			battle_active_tier = "calm"

	var fade_step := clampf(delta * 1.5, 0.0, 1.0)
	if battle_active_tier != _tier_before:
		if _battle_tier_switch_cooldown > 0.0:
			battle_active_tier = _tier_before
		else:
			_battle_tier_switch_cooldown = 10.0

	for k in battle_bgm_players.keys():
		var target_w := 1.0 if k == battle_active_tier else 0.0
		var new_w := lerpf(float(battle_layer_gains.get(k, 0.0)), target_w, fade_step)
		battle_layer_gains[k] = new_w
		var bp: AudioStreamPlayer = battle_bgm_players[k]
		if is_instance_valid(bp) and bp.stream != null:
			if new_w > 0.01 and not bp.playing:
				bp.volume_db = -80.0
				bp.stream_paused = _is_music_muted_or_paused()
				bp.play(0.0)
			elif new_w <= 0.005 and bp.playing:
				bp.stop()
				bp.volume_db = -80.0
	_apply_battle_layer_volumes()

func _ensure_music_director() -> RefCounted:
	if _music_director == null:
		_music_director = MusicDirectorScript.new()
	return _music_director

func _get_stage_bgm_remix_profile(era_id: String, stage_idx: int, is_boss: bool, encounter_type: String = "DUEL", encounter_idx: int = -1) -> Dictionary:
	var md := _ensure_music_director()
	var era_key := ("era_" + era_id) if _has_bgm("era_" + era_id) else "battle_calm"
	if is_boss:
		md.call("select_battle_opening_key", era_id, "BOSS", true, maxi(0, encounter_idx))
		return {"pitch": 1.0, "vol_offset_db": 0.0, "calm_key": era_key, "epic_key": "battle_epic", "climax_key": "battle_boss"}
	var eff_idx := encounter_idx if encounter_idx >= 0 else stage_idx
	var calm_pick := str(md.call("select_battle_opening_key", era_id, encounter_type, false, eff_idx))
	if not _has_bgm(calm_pick):
		calm_pick = era_key
	var pitch := 0.96 + float(eff_idx % 4) * 0.025
	var epic_pick := "battle_epic" if (calm_pick != "battle_epic" and _has_bgm("battle_epic")) else era_key
	return {"pitch": pitch, "vol_offset_db": -0.5 if (eff_idx % 2 == 0) else 0.0, "calm_key": calm_pick, "epic_key": epic_pick, "climax_key": "battle_climax"}

func _fade_in_bgm_player(target_db: float, duration_sec: float = 0.35) -> void:
	if is_instance_valid(_bgm_fade_tw) and _bgm_fade_tw.is_valid():
		_bgm_fade_tw.kill()
	if not is_inside_tree() or DisplayServer.get_name() == "headless" or ("--script" in OS.get_cmdline_args()):
		bgm_player.volume_db = target_db
		return
	bgm_player.volume_db = -32.0
	_bgm_fade_tw = create_tween()
	_bgm_fade_tw.tween_property(bgm_player, "volume_db", target_db, duration_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _current_battle_bgm_sig() -> String:
	if is_instance_valid(_battle_3d_inst):
		return "%s|%d|%d|%s" % [
			str(_battle_3d_inst.active_era.get("id", "")),
			int(_battle_3d_inst.active_stage_data.get("stage_idx", 0)),
			int(_battle_3d_inst.active_stage_data.get("encounter_idx", -1)),
			str(_battle_3d_inst.tutorial_mode),
		]
	return "default"


func _play_bgm(key: String, with_tavern_amb: bool = false) -> void:
	# Never interrupt the active Global Opening / comic soundtrack with lobby, map, or battle music
	if key != "" and key != "comic" and is_instance_valid(comic_player) and comic_player.visible:
		return
	# Never allow battle music outside an actual active duel
	if key == "battle" and current_screen != ScreenState.MATCH_3D:
		return
	var ga := get_node_or_null("/root/GameAudio")
	var use_ga_bgm := ga != null and ga.has_method("play_bgm_stream")
	if key != "" and key == active_bgm_key:
		if key == "battle" and _has_layered_battle_bgm():
			var b_sig := _current_battle_bgm_sig()
			var cur_bp := battle_bgm_players.get(battle_active_tier, null) as AudioStreamPlayer
			if b_sig == _active_battle_bgm_sig and is_instance_valid(cur_bp) and cur_bp.playing:
				return
		elif key != "region":
			var ga_playing := use_ga_bgm and ga.has_method("is_bgm_playing") and bool(ga.call("is_bgm_playing"))
			var local_playing := is_instance_valid(bgm_player) and bgm_player.playing and bgm_player.stream != null
			if ga_playing or local_playing:
				return
	active_bgm_key = key
	if key == "battle":
		_active_battle_bgm_sig = _current_battle_bgm_sig()
		_battle_tier_switch_cooldown = 0.0
	else:
		_active_battle_bgm_sig = ""
	_bgm_switch_log.append({"key": key, "t_ms": Time.get_ticks_msec()})
	if _bgm_switch_log.size() > 24:
		_bgm_switch_log.remove_at(0)
	bgm_duck_timer = 0.0
	bgm_duck_db = 0.0
	if not music_enabled:
		if ga != null and ga.has_method("stop_bgm"):
			ga.call("stop_bgm")
		if bgm_player:
			bgm_player.stop()
		if amb_player:
			amb_player.stop()
		_stop_battle_bgm_layers()
		return
	var mus_pct := clampi(int(game_options.get("music_volume", 75)), 0, 100)
	var amb_pct := clampi(int(game_options.get("ambient_volume", 70)), 0, 100)
	if key == "":
		if ga != null and ga.has_method("stop_bgm"):
			ga.call("stop_bgm")
		bgm_player.pitch_scale = 1.0
		bgm_player.stop()
		_stop_battle_bgm_layers()
	elif key == "region":
		_stop_battle_bgm_layers()
		var reg_key := str(_ensure_music_director().call("select_region_map_key", active_region_era_id, true))
		if not _has_bgm(reg_key):
			reg_key = ("era_" + active_region_era_id) if _has_bgm("era_" + active_region_era_id) else "map"
		var reg_stream: AudioStream = _get_bgm_stream(reg_key)
		if reg_stream == null:
			reg_stream = _get_bgm_stream("map")
		if reg_stream != null:
			var reg_db := -10.0 if use_ga_bgm else _calc_vol_db(-10.0, mus_pct)
			if use_ga_bgm:
				bgm_player.stop()
				bgm_player.pitch_scale = 1.0
				ga.call("play_bgm_stream", reg_stream, reg_db, 0.45, 1.0)
			else:
				bgm_player.pitch_scale = 1.0
				bgm_player.stream_paused = _is_music_muted_or_paused()
				if not bgm_player.playing or bgm_player.stream != reg_stream:
					bgm_player.stream = reg_stream
					bgm_player.play()
					_fade_in_bgm_player(reg_db, 0.35)
				else:
					bgm_player.volume_db = reg_db
	elif key == "battle" and _has_layered_battle_bgm():
		if ga != null and ga.has_method("stop_bgm"):
			ga.call("stop_bgm")
		bgm_player.pitch_scale = 1.0
		bgm_player.stop()
		_stop_battle_bgm_layers()
		battle_music_intensity = 0.0
		var is_boss_stage := false
		var era_id := ""
		var st_idx := 0
		var enc_idx := -1
		var enc_type := "DUEL"
		var is_tut := false
		if is_instance_valid(_battle_3d_inst):
			var sd_b: Dictionary = _battle_3d_inst.active_stage_data
			var boss_b := bool(sd_b.get("is_boss", false)) if sd_b.has("is_boss") else (int(sd_b.get("stage_idx", 0)) >= 3)
			is_boss_stage = boss_b or str(sd_b.get("contract_id", "")) == "SIDE_ACT_VI_SCRIBES_DOOR" or int(_battle_3d_inst.active_endless_ante) > 0
			era_id = str(_battle_3d_inst.active_era.get("id", ""))
			st_idx = int(sd_b.get("stage_idx", 0))
			enc_idx = int(sd_b.get("encounter_idx", -1))
			enc_type = str(sd_b.get("encounter_type", "BOSS" if is_boss_stage else "DUEL"))
			is_tut = bool(_battle_3d_inst.tutorial_mode)
		var rmx := _get_stage_bgm_remix_profile(era_id, st_idx, is_boss_stage, enc_type, enc_idx)
		var era_stream: AudioStream = null if (is_tut or era_id == "") else _get_bgm_stream(str(rmx["calm_key"]))
		_battle_uses_era_bgm = (era_stream != null)
		var calm_stream: AudioStream = era_stream if era_stream != null else _get_bgm_stream("battle_calm")
		var epic_stream: AudioStream = _get_bgm_stream(str(rmx["epic_key"]))
		if epic_stream == null:
			epic_stream = _get_bgm_stream("battle_epic")
		var climax_stream: AudioStream = _get_bgm_stream(str(rmx["climax_key"]))
		if climax_stream == null:
			climax_stream = _get_bgm_stream("battle_climax")
		var streams := {
			"calm": calm_stream,
			"epic": epic_stream,
			"climax": climax_stream,
		}
		if is_boss_stage and streams["climax"] != null:
			battle_active_tier = "climax"
		elif is_boss_stage and streams["epic"] != null:
			battle_active_tier = "epic"
		elif streams["calm"] != null:
			battle_active_tier = "calm"
		elif streams["epic"] != null:
			battle_active_tier = "epic"
		else:
			battle_active_tier = "climax"
		battle_layer_gains = {
			"calm": 1.0 if battle_active_tier == "calm" else 0.0,
			"epic": 1.0 if battle_active_tier == "epic" else 0.0,
			"climax": 1.0 if battle_active_tier == "climax" else 0.0,
		}
		var rmx_pitch := float(rmx.get("pitch", 1.0)) if not is_tut else 1.0
		for k in battle_bgm_players.keys():
			var bp: AudioStreamPlayer = battle_bgm_players[k]
			var st: AudioStream = streams.get(k, null)
			if is_instance_valid(bp):
				bp.volume_db = -80.0
				bp.pitch_scale = rmx_pitch
				bp.stream = st
				bp.stream_paused = _is_music_muted_or_paused()
		_apply_battle_layer_volumes()
		var active_bp: AudioStreamPlayer = battle_bgm_players.get(battle_active_tier, null)
		if is_instance_valid(active_bp) and active_bp.stream != null:
			active_bp.play(0.0)
	else:
		var resolved_key := key
		if key == "map":
			resolved_key = str(_ensure_music_director().call("select_global_atlas_key"))
		var target_stream: AudioStream = _get_bgm_stream(resolved_key)
		if target_stream != null:
			_stop_battle_bgm_layers()
			var base_db := -5.5 if key == "lobby" else -6.5
			if use_ga_bgm:
				bgm_player.stop()
				bgm_player.pitch_scale = 1.0
				ga.call("play_bgm_stream", target_stream, base_db, 0.45, 1.0)
			else:
				bgm_player.pitch_scale = 1.0
				var target_db := _calc_vol_db(base_db, mus_pct)
				bgm_player.stream_paused = _is_music_muted_or_paused()
				if not bgm_player.playing or bgm_player.stream != target_stream:
					bgm_player.stream = target_stream
					bgm_player.play()
					_fade_in_bgm_player(target_db, 0.35)
				else:
					bgm_player.volume_db = target_db
	var amb_key := "amb_tavern" if with_tavern_amb else ("amb_globe_space" if key == "map" else "")
	var amb_stream := _get_bgm_stream(amb_key) if amb_key != "" else null
	if amb_key != "" and amb_stream != null:
		var amb_base_db := -12.5 if amb_key == "amb_tavern" else -14.5
		if ga != null and ga.has_method("play_ambience_stream"):
			amb_player.stop()
			ga.call("play_ambience_stream", amb_stream, amb_base_db, 0.4)
		else:
			amb_player.volume_db = _calc_vol_db(amb_base_db, amb_pct)
			amb_player.stream_paused = _is_music_muted_or_paused()
			if not amb_player.playing or amb_player.stream != amb_stream:
				amb_player.stream = amb_stream
				amb_player.play()
	else:
		amb_player.stop()

func _play_sfx(key: String, vol_db: float = -5.5, pitch: float = 1.0) -> void:
	if key == "overdrive_hum" and not music_enabled:
		return
	var resolved_key := key
	if key == "quill_scratch":
		var q_cand := "quill_scratch_%d" % (randi() % 3)
		if _get_sfx_stream(q_cand) != null:
			resolved_key = q_cand
	var is_power_studio := resolved_key.begins_with("power_")
	if not window_focused or audio_muted or audio_volume_pct <= 0 or sfx_pool.is_empty():
		return
	var st := _get_sfx_stream(resolved_key)
	if st == null:
		return
	if is_power_studio and resolved_key.ends_with("_master"):
		bgm_duck_timer = maxf(bgm_duck_timer, 2.2)
		bgm_duck_db = minf(bgm_duck_db, -5.5)
	var eff_vol := maxf(vol_db, -2.0) if is_power_studio else vol_db
	var eff_pitch := 1.0 if is_power_studio else pitch
	var p: AudioStreamPlayer = sfx_pool[sfx_pool_idx]
	sfx_pool_idx = (sfx_pool_idx + 1) % sfx_pool.size()
	var ga := get_node_or_null("/root/GameAudio")
	p.bus = str(ga.call("resolve_bus_for_sfx", resolved_key)) if ga != null else ("UI" if (resolved_key.begins_with("ui_") or resolved_key.begins_with("btn_") or resolved_key == "card_hover") else "SFX")
	p.stream = st
	p.volume_db = _calc_vol_db(eff_vol, audio_volume_pct)
	p.pitch_scale = eff_pitch
	p.stream_paused = false
	p.play()

func _toggle_audio_mute() -> void:
	audio_muted = not audio_muted
	if not audio_muted and audio_volume_pct <= 0:
		audio_volume_pct = 50
	game_options["muted"] = audio_muted
	game_options["sfx_volume"] = audio_volume_pct
	_apply_audio_state()
	if not audio_muted:
		_play_sfx("ui_click", -6.0)

func _set_audio_volume(pct: int) -> void:
	audio_volume_pct = clampi(pct, 0, 100)
	if audio_volume_pct > 0 and audio_muted:
		audio_muted = false
	game_options["muted"] = audio_muted
	game_options["sfx_volume"] = audio_volume_pct
	_apply_audio_state()

func _create_audio_control_pill() -> PanelContainer:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", LialoTheme.make_pill_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 9, 8, 4))

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	pill.add_child(h)

	var drawer := HBoxContainer.new()
	drawer.add_theme_constant_override("separation", 8)
	drawer.visible = audio_drawer_open
	audio_drawers.append(drawer)
	h.add_child(drawer)

	var mute_b := Button.new()
	mute_b.text = "Muted" if (audio_muted or audio_volume_pct <= 0) else "Mute"
	mute_b.custom_minimum_size = Vector2(82, 30)
	mute_b.add_theme_font_size_override("font_size", 14)
	mute_b.pressed.connect(_toggle_audio_mute)
	mute_buttons.append(mute_b)
	drawer.add_child(mute_b)

	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 100.0
	sl.step = 5.0
	sl.value = float(audio_volume_pct)
	sl.custom_minimum_size = Vector2(104, 24)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	LialoTheme.apply_slider(sl, LialoTheme.BORDER_GOLD)
	sl.value_changed.connect(func(val: float): _set_audio_volume(int(round(val))))
	audio_sliders.append(sl)
	drawer.add_child(sl)

	var pct_lbl := Label.new()
	pct_lbl.text = "%d%%" % (0 if audio_muted else audio_volume_pct)
	pct_lbl.custom_minimum_size = Vector2(44, 0)
	pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct_lbl.add_theme_font_size_override("font_size", 15)
	pct_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.56))
	audio_pct_labels.append(pct_lbl)
	drawer.add_child(pct_lbl)

	var toggle_btn := Button.new()
	var is_off := (audio_muted or audio_volume_pct <= 0)
	var arr := "▴" if audio_drawer_open else "▾"
	toggle_btn.text = ("OFF %s" % arr) if is_off else ("%d%% %s" % [audio_volume_pct, arr])
	LialoIcons.apply_button_icon(toggle_btn, "sound_off" if is_off else "sound_on", 16)
	toggle_btn.custom_minimum_size = Vector2(116, 30)
	toggle_btn.add_theme_font_size_override("font_size", 14)
	toggle_btn.pressed.connect(_toggle_audio_drawer)
	audio_toggle_btns.append(toggle_btn)
	h.add_child(toggle_btn)
	return pill

func _ready() -> void:
	if get_viewport():
		get_viewport().msaa_3d = Viewport.MSAA_2X
	game_theme = _build_global_theme()
	map_woodcut_layer = CanvasLayer.new()
	map_woodcut_layer.layer = 0
	map_woodcut_layer.visible = false
	add_child(map_woodcut_layer)
	var map_wc_rect := ColorRect.new()
	map_wc_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_wc_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_wc_rect.color = Color(1, 1, 1, 1)
	map_woodcut_mat = ShaderMaterial.new()
	map_woodcut_mat.shader = WOODCUT_POST_SHADER
	map_woodcut_mat.set_shader_parameter("print_mode", woodcut_mode)
	map_woodcut_mat.set_shader_parameter("edge_strength", 0.62)
	map_woodcut_mat.set_shader_parameter("hatch_strength", 0.38)
	map_woodcut_mat.set_shader_parameter("vignette_strength", 0.48)
	map_wc_rect.material = map_woodcut_mat
	map_woodcut_layer.add_child(map_wc_rect)

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 1
	add_child(ui_layer)

	_ensure_loading_coordinator()

	_toast_manager = ChronicleToastManagerScript.new()
	add_child(_toast_manager)

	_setup_audio_engine()
	SaveStore.migrate_legacy_user_dir("LIALO — Fujara Studios")
	var _dev_unlock_on := Catalog.is_dev_unlock_all_campaigns_enabled()
	var _dev_unlock_src := Catalog.get_dev_unlock_source()
	print(BuildIdentity.format_banner(_dev_unlock_on))
	print("[LIALO DEV_UNLOCK] active=%s source=%s" % [str(_dev_unlock_on), _dev_unlock_src])
	game_options = Catalog.load_options()
	if not game_options.has("graphics_preset") or str(game_options.get("graphics_preset", "auto")) == "auto":
		var auto_eff := GraphicsQuality.apply_preset(get_viewport(), game_options, str(game_options.get("graphics_preset", "auto")))
		print("LIALO GraphicsQuality auto-selected preset: %s (gpu=%s)" % [auto_eff, RenderingServer.get_video_adapter_name()])
	else:
		GraphicsQuality.apply_viewport_quality(get_viewport(), GraphicsQuality.get_effective_config(game_options))
	_apply_graphics_quality_all()
	if DisplayServer.get_name() != "headless" and not ("--script" in OS.get_cmdline_args()):
		var vs := bool(game_options.get("vsync", true))
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vs else DisplayServer.VSYNC_DISABLED)
	var boot_fc := int(game_options.get("fps_cap", 60))
	Engine.max_fps = boot_fc if boot_fc > 0 else 0
	LialoI18n.set_language(str(game_options.get("language", "cs")))
	Catalog.apply_keybindings(game_options)
	woodcut_mode = 3
	audio_volume_pct = int(game_options.get("sfx_volume", 85))
	audio_muted = bool(game_options.get("muted", false))
	if map_woodcut_mat:
		map_woodcut_mat.set_shader_parameter("print_mode", 3)
	if DisplayServer.get_name() != "headless" and not ("--script" in OS.get_cmdline_args()):
		DisplayServer.window_set_min_size(Vector2i(1280, 720))
		if bool(game_options.get("fullscreen", false)):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var screen_id := DisplayServer.window_get_current_screen()
			var usable := DisplayServer.screen_get_usable_rect(screen_id)
			var target_w := mini(1600, usable.size.x - 40) if usable.size.x > 0 else 1600
			var target_h := int(round(float(target_w) * 9.0 / 16.0))
			if usable.size.y > 0 and target_h > usable.size.y - 60:
				target_h = usable.size.y - 60
				target_w = int(round(float(target_h) * 16.0 / 9.0))
			target_w = maxi(1280, target_w)
			target_h = maxi(720, target_h)
			DisplayServer.window_set_size(Vector2i(target_w, target_h))
			if usable.size.x > 0 and usable.size.y > 0:
				DisplayServer.window_set_position(usable.position + (usable.size - Vector2i(target_w, target_h)) / 2)
	if DisplayServer.get_name() != "headless" and not ("--script" in OS.get_cmdline_args()):
		var win := get_window()
		if win:
			win.focus_entered.connect(func(): _on_window_focus_changed(true))
			win.focus_exited.connect(func(): _on_window_focus_changed(false))
			window_focused = win.has_focus()
	run_profile = Catalog.load_profile()
	selected_deck_idx = clampi(selected_deck_idx, 0, PLAYER_DECKS.size() - 1)
	shop_offers = Catalog.generate_shop_offers(run_profile, str(game_options.get("language", "en")))
	card_back_tex = Toon.tex(str(PLAYER_DECKS[selected_deck_idx].get("back_tex", "res://assets/table/card_back.png")))
	menu_icons_tex = Toon.tex("res://assets/lobby/menu_icons.png")
	_preload_essential_menu_textures()

	_build_splash_screen()
	_build_main_menu()
	_build_3d_hud()
	_mount_dev_build_badge()

	# Lazy instantiation in v0.4.2 + v0.5.0 perf recovery:
	# world_3d_root, regional_map_25d, pirate_ocean_map_3d, and battle_3d are constructed on first demand.

	# Lazy builders replace eager regional/ocean/battle construction at t=0.
	# Access via `regional_map_25d`, `pirate_ocean_map_3d`, or `battle_3d` getters stays transparent.
	pass

	# Plynulý prechodový závoj medzi obrazovkami (pri prekliknutí tlačidla šípkou)
	transition_curtain = ColorRect.new()
	transition_curtain.color = Color(0.03, 0.05, 0.04, 0.0)
	transition_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	transition_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition_curtain.visible = false
	ui_layer.add_child(transition_curtain)

	_ensure_comic_player()

	_apply_audio_state()
	if load("res://scripts/core/qa_runtime_driver.gd").maybe_attach(self):
		_switch_to(ScreenState.MAIN_MENU)
	elif "--globe" in OS.get_cmdline_user_args() or "--globe" in OS.get_cmdline_args():
		_switch_to(ScreenState.MAIN_MENU)
		call_deferred("_enter_campaign_world_map")
	else:
		# Startup opens directly with the Fujira Studios intro + Fujira Studios sound
		_switch_to(ScreenState.SPLASH)

func _ensure_world_3d() -> void:
	if _world_3d_built and is_instance_valid(world_3d_root):
		return
	_world_3d_built = true
	_build_3d_world()
	_refresh_era_storm_clouds()


func _ensure_campaign_world_system() -> CampaignWorldSystem:
	if is_instance_valid(_campaign_world_system_inst):
		return _campaign_world_system_inst
	var region_parent: Node = hud_3d_control.get_parent() if hud_3d_control != null else self
	var cws := CampaignWorldSystemScript.new()
	region_parent.add_child(cws)
	var g: Control = cws.mount_globe(region_parent)
	cws.mount_travel_transition(region_parent)
	g.era_selected.connect(func(e_id: String) -> void:
		for i in range(ERAS_DATA.size()):
			if str(ERAS_DATA[i].get("id", "")) == e_id:
				selected_era_idx = i
				break
	)
	g.era_enter_requested.connect(func(e_id: String) -> void:
		_play_sfx("ui_click")
		if is_instance_valid(_loading_coordinator) and _loading_coordinator.is_busy():
			_loading_coordinator.cancel_active_job()
		if is_instance_valid(transition_curtain):
			UiMotion.kill_tween(transition_curtain, "transition")
			transition_curtain.visible = false
			transition_curtain.color.a = 0.0
		var lang_code := str(game_options.get("language", "en"))
		cws.begin_travel_to_region(e_id, lang_code, func(target_era_id: String) -> void:
			var tt: Node = cws.travel_transition if is_instance_valid(cws.travel_transition) else null
			if tt != null and target_era_id != "objavy" and is_instance_valid(regional_map_25d) and regional_map_25d.has_method("build_open_region_steps"):
				active_region_era_id = target_era_id
				var visited: Array = run_profile.get("visited_eras", ["antika"]) if run_profile.get("visited_eras", []) is Array else ["antika"]
				if not Catalog.is_dev_unlock_all_campaigns_enabled() and not Catalog.is_demo_build() and not (target_era_id in visited):
					visited.append(target_era_id)
					run_profile["visited_eras"] = visited
					Catalog.save_profile(run_profile)
				var cur_enc := int((run_profile.get("era_encounter_idx", {}) as Dictionary).get(target_era_id, 0))
				WorldResourceManagerScript.shared().preload_encounter(target_era_id, cur_enc)
				var steps: Array[Dictionary] = regional_map_25d.call("build_open_region_steps", target_era_id, run_profile, lang_code)
				steps.append({
					"phase": _tr("Entering region...", "Vstupuji do regionu..."),
					"callable": func() -> void:
						_switch_to(ScreenState.REGION_MAP)
						_update_map_synergy_pill(target_era_id, lang_code)
						var auto_triggered := _maybe_auto_trigger_tavern_event(target_era_id)
						if not auto_triggered:
							refresh_contextual_event_banner(target_era_id),
				})
				tt.call("set_staged_activation_steps", steps)
			else:
				_open_region_map(target_era_id)
		)
	)
	cws.travel_failed.connect(func(e_id: String, reason: String) -> void:
		_switch_to(ScreenState.WORLD_3D)
		_show_travel_failure_panel(e_id, reason)
	)
	g.back_to_lobby_requested.connect(func() -> void:
		_play_sfx("ui_click")
		cws.cancel_active_travel()
		_switch_to(ScreenState.MAIN_MENU)
	)
	g.deck_requested.connect(func() -> void:
		_play_sfx("ui_click")
		if map_btn_deck != null:
			map_btn_deck.emit_signal("pressed")
		else:
			_open_collection_modal(0)
	)
	g.shop_requested.connect(func() -> void:
		_play_sfx("ui_click")
		_open_shop_modal(false)
	)
	g.codex_requested.connect(func() -> void:
		_play_sfx("ui_click")
		open_chapter_navigator_modal()
	)
	_campaign_world_system_inst = cws
	return _campaign_world_system_inst


func _ensure_global_atlas_2d() -> Control:
	if is_instance_valid(_global_atlas_2d_inst):
		return _global_atlas_2d_inst
	var region_parent: Node = hud_3d_control.get_parent() if hud_3d_control != null else self
	var ga: Control = GlobalCampaignAtlas2DScript.new()
	ga.hide()
	ga.era_selected.connect(func(e_id: String) -> void:
		for i in range(ERAS_DATA.size()):
			if str(ERAS_DATA[i].get("id", "")) == e_id:
				selected_era_idx = i
				break
	)
	ga.era_enter_requested.connect(func(e_id: String) -> void:
		_play_sfx("ui_click")
		_open_region_map(e_id)
	)
	ga.back_to_lobby_requested.connect(func() -> void:
		_play_sfx("ui_click")
		_switch_to(ScreenState.MAIN_MENU)
	)
	ga.deck_requested.connect(func() -> void:
		_play_sfx("ui_click")
		if map_btn_deck != null:
			map_btn_deck.emit_signal("pressed")
		else:
			_open_collection_modal(0)
	)
	ga.shop_requested.connect(func() -> void:
		_play_sfx("ui_click")
		_open_shop_modal(false)
	)
	ga.codex_requested.connect(func() -> void:
		_play_sfx("ui_click")
		open_chapter_navigator_modal()
	)
	region_parent.add_child(ga)
	_global_atlas_2d_inst = ga
	return _global_atlas_2d_inst


func _ensure_regional_map_25d() -> RegionalMap25D:
	if is_instance_valid(_regional_map_25d_inst):
		return _regional_map_25d_inst
	var region_parent: Node = hud_3d_control.get_parent() if hud_3d_control != null else self
	var rm := RegionalMap25D.new()
	rm.hide()
	rm.battle_requested.connect(_on_region_battle_requested)
	rm.encounter_requested.connect(_on_region_encounter_requested)
	rm.back_to_world_requested.connect(func() -> void: _switch_to(ScreenState.WORLD_3D))
	rm.story_replay_requested.connect(func(e_id: String, st_idx: int) -> void:
		var cid := _get_pre_battle_story_comic_id(e_id, st_idx, false)
		if cid != "":
			_play_story_comic_once(cid, Callable(), true)
	)
	rm.deck_requested.connect(func() -> void:
		_play_sfx("ui_click")
		if map_btn_deck != null:
			map_btn_deck.emit_signal("pressed")
	)
	rm.shop_requested.connect(func() -> void:
		_play_sfx("ui_click")
		_open_shop_modal(false)
	)
	rm.side_contract_requested.connect(launch_side_contract)
	rm.tavern_event_requested.connect(func(e_id: String) -> void:
		open_tavern_event_for_era(e_id)
	)
	if rm.has_signal("codex_requested"):
		rm.codex_requested.connect(func() -> void:
			_play_sfx("ui_click")
			open_chapter_navigator_modal()
		)
	region_parent.add_child(rm)
	_regional_map_25d_inst = rm
	return _regional_map_25d_inst

func _ensure_pirate_ocean_map_3d() -> PirateOceanMap3D:
	if is_instance_valid(_pirate_ocean_map_3d_inst):
		return _pirate_ocean_map_3d_inst
	var region_parent: Node = hud_3d_control.get_parent() if hud_3d_control != null else self
	var pm := PirateOceanMap3D.new()
	pm.hide()
	pm.battle_requested.connect(_on_region_battle_requested)
	pm.encounter_requested.connect(_on_region_encounter_requested)
	pm.back_to_world_requested.connect(func() -> void: _switch_to(ScreenState.WORLD_3D))
	pm.story_replay_requested.connect(func(e_id: String, st_idx: int) -> void:
		var cid := _get_pre_battle_story_comic_id(e_id, st_idx, false)
		if cid != "":
			_play_story_comic_once(cid, Callable(), true)
	)
	pm.deck_requested.connect(func() -> void:
		_play_sfx("ui_click")
		if map_btn_deck != null:
			map_btn_deck.emit_signal("pressed")
	)
	pm.shop_requested.connect(func() -> void:
		_play_sfx("ui_click")
		_open_shop_modal(false)
	)
	pm.side_contract_requested.connect(launch_side_contract)
	pm.tavern_event_requested.connect(func(e_id: String) -> void:
		open_tavern_event_for_era(e_id)
	)
	if pm.has_signal("codex_requested"):
		pm.codex_requested.connect(func() -> void:
			_play_sfx("ui_click")
			open_chapter_navigator_modal()
		)
	region_parent.add_child(pm)
	_pirate_ocean_map_3d_inst = pm
	return _pirate_ocean_map_3d_inst

func _ensure_battle_3d(defer_heavy: bool = false) -> Node3D:
	if is_instance_valid(_battle_3d_inst):
		return _battle_3d_inst
	if not defer_heavy:
		_preload_custom_card_faces()
	var bt: Node3D = BattleTable3DScript.new()
	bt.defer_heavy_setup = defer_heavy
	bt.position = Vector3(500.0, 0.0, 500.0)
	bt.exit_to_map_requested.connect(func():
		_play_sfx("ui_click")
		var was_practice := _return_to_deck_builder_after_practice
		_return_to_deck_builder_after_practice = false
		if first_battle_tutorial_done and not Catalog.is_deck_builder_tutorial_done(run_profile):
			_pending_deck_builder_tutorial = true
		if was_practice:
			_switch_to(ScreenState.MAIN_MENU)
			call_deferred("_open_collection_modal", 4)
			return
		if _return_to_region_after_match and active_region_era_id != "" and not endless_mode_selected:
			_open_region_map(active_region_era_id)
		else:
			_switch_to(ScreenState.WORLD_3D)
		var is_hl := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
		if not is_hl and not _last_match_details.is_empty():
			var d_snap := _last_match_details.duplicate(true)
			var w_snap := _last_match_won
			_last_match_details.clear()
			if w_snap:
				# Single cohesive Victory screen already contains match stats — proceed directly to Victory Spoils / Epilogue.
				var lang_v := str(game_options.get("language", "cs"))
				if _pending_act_vi_epilogue:
					_pending_act_vi_epilogue = false
					call_deferred("_open_act_vi_epilogue_modal", lang_v)
				elif _pending_victory_draft:
					_pending_victory_draft = false
					var rm_v := _ensure_rewards_modal()
					rm_v.call_deferred("open_draft_rewards", run_profile, str(d_snap.get("era_id", "antika")), int(d_snap.get("stage_idx", 0)), lang_v)
				elif _pending_field_camp:
					_pending_field_camp = false
					var rm2_v := _ensure_rewards_modal()
					rm2_v.call_deferred("open_field_camp", run_profile, str(d_snap.get("era_id", "antika")), lang_v)
			else:
				call_deferred("open_match_summary_modal", false, d_snap)
	)
	if bt.has_signal("tutorial_lesson_completed"):
		bt.tutorial_lesson_completed.connect(func(lesson_id: String, reward_gold: int):
			var gained := 0
			if reward_gold > 0:
				gained = TutorialDirector.mark_lesson_completed(run_profile, lesson_id)
				if gained == 0 and not TutorialDirector.is_lesson_completed(run_profile, lesson_id):
					TutorialDirector.mark_lesson_completed(run_profile, lesson_id)
				if lesson_id in TutorialDirector.LESSON_ORDER:
					first_battle_tutorial_done = true
				Catalog.save_profile(run_profile)
				_populate_menu_signs()
			_switch_to(ScreenState.MAIN_MENU)
			if gained > 0:
				_show_alpha_toast((_tr("Lesson Complete! +%dg Florins earned.", "Lekce dokončena! Získáno +%dg zlaťáků.") % gained))
			call_deferred("_open_tutorial_academy", false)
		)
	bt.battle_won.connect(func(_pts: int):
		player_level += 1
		_populate_menu_signs()
	)
	bt.match_won_details.connect(_on_match_won_details)
	if bt.has_signal("match_lost_details"):
		bt.match_lost_details.connect(_on_match_lost_details)
	if bt.has_signal("play_sfx_requested"):
		bt.play_sfx_requested.connect(func(sname: String):
			var v := -5.0
			var p := randf_range(0.96, 1.04)
			if sname.begins_with("power_"):
				v = -2.0
				p = 1.0
			elif sname == "bankai_ignite":
				v = -2.0
				p = 1.0
			elif sname == "shield_charge_3":
				v = -3.0
				p = 1.15
			elif sname.begins_with("relic_"):
				v = -3.5
			else:
				match sname:
					"card_hover":
						v = -11.5
					"btn_card_tick":
						v = -8.0
					"btn_wooden_slam":
						v = -5.5
					"card_ace_strike", "anim_parry_clang":
						v = -3.5
					"shield_charge_1", "shield_charge_2", "shield_block", "shield_reflect", "overcharge_warn":
						v = -3.5
					"edition_mage", "edition_knight", "edition_merchant", "edition_thief":
						v = -4.0
			_play_sfx(sname, v, p)
		)
	if bt.has_signal("play_sfx_pitched_requested"):
		bt.play_sfx_pitched_requested.connect(func(sname: String, pitch_val: float):
			var v := -2.0 if sname.begins_with("power_") else -4.5
			_play_sfx(sname, v, pitch_val)
		)
	if bt.has_signal("power_card_bgm_requested"):
		bt.power_card_bgm_requested.connect(_on_power_card_bgm_requested)
	if bt.has_signal("toggle_mute_requested"):
		bt.toggle_mute_requested.connect(_toggle_audio_mute)
	if bt.has_signal("volume_changed_requested"):
		bt.volume_changed_requested.connect(_set_audio_volume)
	if bt.has_signal("print_mode_changed"):
		bt.print_mode_changed.connect(func(nm: int): _apply_woodcut_mode(nm, false))
	if bt.has_signal("open_options_requested"):
		bt.open_options_requested.connect(func():
			_play_sfx("ui_click")
			_open_options_modal()
		)
	bt.set_print_mode(woodcut_mode)
	if bt.has_method("apply_options"):
		bt.apply_options(game_options)
	add_child(bt)
	if not defer_heavy:
		if bt.hud_root:
			bt.hud_root.theme = game_theme
		if current_screen != ScreenState.MATCH_3D:
			bt.set_active(false)
	_battle_3d_inst = bt
	return _battle_3d_inst

func _preload_essential_menu_textures() -> void:
	intro_handdrawn_tex = Toon.tex("res://assets/ui/intro_krivan_handdrawn.png")
	lobby_handdrawn_tex = Toon.tex("res://assets/ui/lobby_tavern_handdrawn.png")
	lobby_king_sheet_tex = Toon.tex("res://assets/lobby/duel_sprites/lobby_king_sheet.png")
	lobby_halberdier_sheet_tex = Toon.tex("res://assets/lobby/duel_sprites/lobby_halberdier_sheet.png")
	lobby_jester_sheet_tex = Toon.tex("res://assets/lobby/duel_sprites/lobby_jester_sheet.png")
	lobby_phoenix_sheet_tex = Toon.tex("res://assets/lobby/duel_sprites/lobby_phoenix_sheet.png")
	lobby_slash_fx_tex = Toon.tex("res://assets/vfx/sword_card/slash_cel_sheet.png")
	lobby_sparks_fx_tex = Toon.tex("res://assets/vfx/sword_card/ink_sparks_sheet.png")
	for ek in ["CERVEN_K", "ZALUD_H", "SPEC_JESTER", "SPEC_PHOENIX"]:
		var etex := Toon.tex("res://assets/lobby/duel_sprites/empty_%s.png" % ek)
		if etex:
			lobby_empty_cards[ek] = etex
	for sk in ["CERVEN", "ZALUD", "GULA", "ZELEN"]:
		var stex := SuitIdentityRegistry.get_emblem_tex(sk, true)
		if stex:
			suit_crest_cache[sk] = stex

func _preload_custom_card_faces() -> void:
	if _card_faces_preloaded:
		return
	_build_card_face_manifest()
	if DisplayServer.get_name() == "headless" or ("--script" in OS.get_cmdline_args()):
		_card_faces_preloaded = true
		for entry in _card_face_entries:
			var k := String(entry["key"])
			var p := String(entry["path"])
			if not card_face_cache.has(k):
				var tex := Toon.tex(p)
				if tex:
					card_face_cache[k] = tex
		_preload_essential_menu_textures()
		return
	_begin_card_faces_async_preload()
	_step_card_faces_async_batch(512)
	_preload_essential_menu_textures()


func _build_card_face_manifest() -> void:
	if not _card_face_entries.is_empty():
		return
	for s in LOBBY_SUITS:
		for r in LOBBY_RANKS:
			var key := "%s_%s" % [s["id"], r]
			_card_face_entries.append({"key": key, "path": "res://assets/cards/%s.png" % key})
	for pc in Catalog.POWER_CARDS:
		var pc_id := str(pc.get("id", ""))
		if pc_id != "":
			_card_face_entries.append({"key": pc_id, "path": "res://assets/cards/%s.png" % pc_id})
	for d_raw in PLAYER_DECKS:
		var did := str(d_raw.get("id", ""))
		var bp := str(d_raw.get("back_tex", ""))
		if did != "" and bp != "":
			_card_face_entries.append({"key": "DECK_" + did, "path": bp})


func _begin_card_faces_async_preload() -> void:
	if _card_faces_batch_id != "":
		return
	_build_card_face_manifest()
	var paths: Array[String] = []
	for entry in _card_face_entries:
		paths.append(String(entry["path"]))
	_card_faces_batch_id = WorldResourceManagerScript.shared().preload_card_faces_async(paths, "card_faces_tier1")
	_card_face_reg_idx = 0


func _step_card_faces_async_batch(max_per_frame: int = 8) -> bool:
	if _card_faces_preloaded:
		return true
	_begin_card_faces_async_preload()
	WorldResourceManagerScript.shared().poll_threaded_loads()
	var processed := 0
	var mgr := WorldResourceManagerScript.shared()
	while _card_face_reg_idx < _card_face_entries.size() and processed < max_per_frame:
		var entry: Dictionary = _card_face_entries[_card_face_reg_idx]
		var p := String(entry["path"])
		var k := String(entry["key"])
		var cached_res := mgr.get_cached(p, false, WorldResourceManagerScript.TIER_1_ESSENTIAL)
		if cached_res is Texture2D:
			card_face_cache[k] = cached_res as Texture2D
		elif not mgr.is_pending(p):
			if ResourceLoader.exists(p):
				var tex := Toon.tex(p)
				if tex != null:
					card_face_cache[k] = tex
		else:
			# Stop advancing past still-pending async request so we never block
			return false
		_card_face_reg_idx += 1
		processed += 1
	if _card_face_reg_idx >= _card_face_entries.size():
		_card_faces_preloaded = true
		return true
	return false

func _switch_to(next_state: ScreenState) -> void:
	var prev_state := current_screen
	current_screen = next_state
	if prev_state != next_state:
		Toon.trim_texture_cache(64)
		if prev_state == ScreenState.WORLD_3D and next_state == ScreenState.MATCH_3D:
			ResourceStreamer.on_region_closed()
	splash_control.visible = (next_state == ScreenState.SPLASH)
	if next_state == ScreenState.SPLASH and is_instance_valid(splash_control):
		splash_control.move_to_front()
	if is_instance_valid(splash_intro_node):
		if next_state == ScreenState.SPLASH:
			_play_bgm("", false)
			splash_skipped = false
			var master_pct := clampi(int(game_options.get("master_volume", 100)), 0, 100)
			splash_intro_node.call("set_audio_volume_db", _calc_vol_db(-3.5, master_pct))
			splash_intro_node.call("start_intro", (not audio_muted and master_pct > 0), false)
			splash_intro_node.call("set_audio_paused", not window_focused)
		else:
			splash_intro_node.call("stop_intro")
	menu_control.visible = (next_state == ScreenState.MAIN_MENU)
	menu_control.process_mode = Node.PROCESS_MODE_INHERIT if (next_state == ScreenState.MAIN_MENU) else Node.PROCESS_MODE_DISABLED
	if next_state != ScreenState.SPLASH and is_instance_valid(splash_sfx_player):
		splash_sfx_player.stop()
	if next_state == ScreenState.SPLASH and not is_instance_valid(splash_intro_node):
		_play_bgm("", false)
		_splash_audio_pending = false
		var sp_st := _get_sfx_stream("splash_fujara")
		if is_instance_valid(splash_sfx_player) and sp_st != null and not audio_muted and audio_volume_pct > 0:
			splash_sfx_player.stream = sp_st
			splash_sfx_player.volume_db = _calc_vol_db(-3.5)
			splash_sfx_player.stream_paused = not window_focused
			splash_sfx_player.play()
			if not window_focused:
				_splash_audio_pending = true
	elif next_state == ScreenState.MAIN_MENU:
		_play_bgm("lobby", false)
		if prev_state != ScreenState.MAIN_MENU:
			_play_menu_entrance(prev_state == ScreenState.SPLASH)
			if lobby_choreographer != null:
				lobby_choreographer.pick_random_next()
				_refresh_lobby_splash_btn()
		_maybe_show_alpha_welcome_modal()

	var in_map := (next_state == ScreenState.WORLD_3D)
	var in_region := (next_state == ScreenState.REGION_MAP)
	var is_headless_or_script := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	if in_map and is_headless_or_script:
		_ensure_world_3d()
	if is_instance_valid(world_3d_root):
		# Two-level map architecture: GlobalCampaignAtlas2D fronts WORLD_3D so 3D diorama doesn't burn draw calls offscreen
		world_3d_root.visible = false
		world_3d_root.process_mode = Node.PROCESS_MODE_DISABLED
	if map_woodcut_layer:
		map_woodcut_layer.visible = false
	hud_3d_control.visible = false
	if is_instance_valid(cam_3d):
		cam_3d.current = false
	if in_map:
		var cws := _ensure_campaign_world_system()
		var globe_pref_idx := -1
		if active_region_era_id != "":
			var all_reg_ids := GeographicLocator.get_all_region_ids()
			for ri in range(all_reg_ids.size()):
				if str(all_reg_ids[ri]) == active_region_era_id:
					globe_pref_idx = ri
					break
		cws.open_globe(run_profile, str(game_options.get("language", "en")), globe_pref_idx)
		_play_bgm("map", false)
	elif is_instance_valid(_campaign_world_system_inst):
		_campaign_world_system_inst.close_globe()
		if not in_region:
			_campaign_world_system_inst.cancel_active_travel()
	if is_instance_valid(_global_atlas_2d_inst):
		_global_atlas_2d_inst.visible = false
		_global_atlas_2d_inst.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(_regional_map_25d_inst):
		var reg_vis := in_region and active_region_era_id != "objavy"
		_regional_map_25d_inst.visible = reg_vis
		_regional_map_25d_inst.process_mode = Node.PROCESS_MODE_INHERIT if reg_vis else Node.PROCESS_MODE_DISABLED
		if not reg_vis and _regional_map_25d_inst.has_method("close_region"):
			_regional_map_25d_inst.close_region()
	if is_instance_valid(_pirate_ocean_map_3d_inst):
		var oce_vis := in_region and active_region_era_id == "objavy"
		_pirate_ocean_map_3d_inst.visible = oce_vis
		_pirate_ocean_map_3d_inst.process_mode = Node.PROCESS_MODE_INHERIT if oce_vis else Node.PROCESS_MODE_DISABLED
		if not oce_vis and _pirate_ocean_map_3d_inst.has_method("close_region"):
			_pirate_ocean_map_3d_inst.close_region()
	if is_instance_valid(world_env_node) and world_map_env != null:
		world_env_node.environment = null
		world_map_env.fog_enabled = false
	if in_region:
		_play_bgm("region", false)
	elif in_map:
		_play_bgm("map", false)
		_refresh_map_roguelite_hud()
		_refresh_era_storm_clouds()
		_update_campaign_card(selected_era_idx)
		_play_map_opening_animations()
		var after_interlude := func():
			pending_post_match_shop = false
			_maybe_launch_pending_deck_builder_tutorial()
		if _pending_win_comic_id != "":
			var w_cid := _pending_win_comic_id
			_pending_win_comic_id = ""
			_play_story_comic_once(w_cid, func(): _maybe_open_pending_interlude(after_interlude))
		elif _pending_interlude_era_id != "":
			_maybe_open_pending_interlude(after_interlude)
		else:
			after_interlude.call()

	var in_match := (next_state == ScreenState.MATCH_3D)
	if in_match:
		battle_3d.set_active(true)
	elif is_instance_valid(_battle_3d_inst):
		_battle_3d_inst.set_active(false)
		ResourceStreamer.on_battle_exited(active_region_era_id)
	if in_match:
		_play_bgm("battle", true)
	refresh_contextual_event_banner(active_region_era_id if in_region else "")
	var ge := get_node_or_null("/root/GameEvents")
	if ge != null:
		ge.emit_signal("screen_changed", int(prev_state), int(next_state))

func _build_roguelite_loadout_for_era(era: Dictionary, is_quick_showcase: bool = false, override_stage_idx: int = -1) -> Dictionary:
	var e_id: String = str(era.get("id", "stredovek"))
	var stages: Array = Catalog.ERA_STAGES.get(e_id, [])
	var st_map: Dictionary = run_profile.get("era_stage", {})
	var raw_st: int = override_stage_idx if override_stage_idx >= 0 else int(st_map.get(e_id, 0))
	var st_idx := clampi(raw_st, 0, maxi(0, stages.size() - 1))
	var st_data: Dictionary = stages[st_idx] if not stages.is_empty() else {"stage_idx": 0, "stage_name": era.get("boss", "Rival"), "boss_mod": "", "boss_desc": "", "target_mult": 1.0, "gold": 45}
	var asc := clampi(int(run_profile.get("ascension", 1)), 1, Catalog.MAX_ASCENSION)

	if is_quick_showcase:
		# Loaded Quick Table showcase so player immediately experiences Power Cards, Relics & Three-Tier Scoring!
		var q_cards: Array = []
		for cc_raw in run_profile.get("custom_cards", []):
			var cid := str(cc_raw)
			if not (cid in Catalog.ARCHIVED_CARD_IDS) and not Catalog.get_power_card(cid).is_empty():
				q_cards.append(cid)
		for sc in ["SPEC_VAMPIRE", "SPEC_STORM", "SPEC_MIRROR", "SPEC_CHRONOS", "SPEC_JESTER"]:
			if not (sc in q_cards):
				q_cards.append(sc)
		var q_rel: Array = []
		for ar_raw in run_profile.get("active_relics", []):
			var rid := str(ar_raw)
			if not (rid in Catalog.ARCHIVED_RELIC_IDS) and not Catalog.is_relic_hidden(rid) and not Catalog.get_relic(rid).is_empty():
				if not (rid in q_rel):
					q_rel.append(rid)
		for sr in ["REL_GREED", "REL_FANG", "REL_FUJARA"]:
			if not (sr in q_rel) and not Catalog.is_relic_hidden(sr):
				q_rel.append(sr)
		var q_ed: Dictionary = run_profile.get("card_editions", {}).duplicate()
		q_ed["CERVEN_E"] = "MAGE"
		q_ed["ZELEN_7"] = "THIEF"
		q_ed["GULA_K"] = "KNIGHT"
		q_ed["ZALUD_K"] = "MERCHANT"
		return {
			"custom_cards": q_cards,
			"active_relics": q_rel,
			"broken_relics": run_profile.get("broken_relics", []).duplicate(),
			"table_relics": run_profile.get("table_relics", ["TRELIC_BLOOD_SEAL", "TRELIC_STAR_BOW"]).duplicate(),
			"card_editions": q_ed,
			"removed_cards": run_profile.get("removed_cards", []).duplicate(),
			"added_cards": run_profile.get("added_cards", []).duplicate(),
			"suit_overrides": run_profile.get("suit_overrides", {}).duplicate(),
			"relic_scales": run_profile.get("relic_scales", {}).duplicate(),
			"shop_rerolls": int(run_profile.get("shop_rerolls", 0)),
			"endless_ante": 0,
			"stage_data": {"stage_idx": 1, "stage_name": _tr("Quick Duel Showcase", "Rychlý duel"), "stage_name_cs": "Rychlý duel", "boss_mod": "", "boss_desc": "", "boss_desc_cs": "", "gold": 55},
			"target_score": int(era.get("target", 1800)),
			"equipped_sword": str(run_profile.get("equipped_sword", "SWORD_IRON")),
			"player_gold": int(run_profile.get("gold", 0)),
			"language": str(game_options.get("language", "en")),
		}

	var e_ante := 0
	var scaled_goal := 0
	var diff_mode := str(run_profile.get("campaign_difficulty", "traveler"))
	var bless_cnt := clampi(int(run_profile.get("retry_blessing", 0)), 0, 3)
	var lang_code := str(game_options.get("language", "en"))
	if endless_mode_selected and bool(run_profile.get("endless_unlocked", false)):
		e_ante = maxi(1, int(run_profile.get("endless_ante", 1)))
		st_data = Catalog.get_endless_stage_data(e_ante, asc, lang_code)
		scaled_goal = int(st_data["target_score"])
	else:
		st_data = CampaignStopProfiles.enrich_stage_data(e_id, st_idx, st_data, lang_code)
		scaled_goal = Catalog.compute_target_score(e_id, st_idx, asc, 0, diff_mode)

	var active_rel_clean: Array = []
	for ar_raw in run_profile.get("active_relics", []):
		var rid := str(ar_raw)
		if not (rid in Catalog.ARCHIVED_RELIC_IDS) and not Catalog.is_relic_hidden(rid) and not Catalog.get_relic(rid).is_empty():
			active_rel_clean.append(rid)

	var fac_mods := LoreCodexData.get_faction_gameplay_modifiers(run_profile, e_id)
	var rel_mods := CharacterRelationshipSystem.get_combat_modifiers(run_profile, str(st_data.get("npc_personality", "")))

	return {
		"custom_cards": run_profile.get("custom_cards", []).duplicate(),
		"active_relics": active_rel_clean,
		"broken_relics": run_profile.get("broken_relics", []).duplicate(),
		"table_relics": run_profile.get("table_relics", ["TRELIC_BLOOD_SEAL", "TRELIC_STAR_BOW"]).duplicate(),
		"card_editions": run_profile.get("card_editions", {}).duplicate(),
		"removed_cards": run_profile.get("removed_cards", []).duplicate(),
		"added_cards": run_profile.get("added_cards", []).duplicate(),
		"suit_overrides": run_profile.get("suit_overrides", {}).duplicate(),
		"relic_scales": run_profile.get("relic_scales", {}).duplicate(),
		"shop_rerolls": int(run_profile.get("shop_rerolls", 0)),
		"endless_ante": e_ante,
		"stage_data": st_data,
		"target_score": scaled_goal,
		"equipped_sword": str(run_profile.get("equipped_sword", "SWORD_IRON")),
		"player_gold": int(run_profile.get("gold", 0)),
		"campaign_difficulty": diff_mode,
		"retry_blessing": bless_cnt,
		"bribe_cost_mult": float(fac_mods.get("bribe_cost_mult", 1.0)) * float(rel_mods.get("bribe_cost_mult", 1.0)),
		"auditor_tax_waived": bool(fac_mods.get("auditor_tax_waived", false)),
		"faction_shield_bonus": int(fac_mods.get("player_shield_bonus", 0)),
		"faction_redraw_bonus": int(fac_mods.get("redraw_bonus", 0)),
		"faction_rival_shield": int(fac_mods.get("rival_shield_bonus", 0)),
		"rel_rival_shield": int(rel_mods.get("rival_shield_bonus", 0)),
		"rel_grudge_bounty": int(rel_mods.get("grudge_gold_bounty", 0)),
		"rel_tier_id": str(rel_mods.get("tier_id", "neutral")),
		"faction_gold_mult": float(fac_mods.get("gold_reward_mult", 1.0)),
		"language": str(game_options.get("language", "en")),
	}

func _sync_broken_relics_from_details(details: Dictionary) -> void:
	if details.has("broken_relics") and details["broken_relics"] is Array:
		var br_clean: Array = []
		for br_v in details["broken_relics"]:
			var br_s := str(br_v)
			if br_s != "" and not (br_s in br_clean):
				br_clean.append(br_s)
		run_profile["broken_relics"] = br_clean

func _on_match_won_details(details: Dictionary) -> void:
	if bool(details.get("is_practice_duel", false)):
		_last_match_won = true
		_last_match_details = details.duplicate(true)
		var p_rew := 0
		if _return_to_deck_builder_after_practice and not TutorialDirector.is_lesson_completed(run_profile, "TUT_4_FIRST_DECK"):
			p_rew = TutorialDirector.mark_lesson_completed(run_profile, "TUT_4_FIRST_DECK")
			Catalog.save_profile(run_profile)
		if p_rew > 0:
			_show_alpha_toast((_tr("Practice Victory & Lesson 4 Mastery! +%dg", "Cvičná výhra & Lekce 4 splněna! +%dg") % p_rew))
		return
	var e_id: String = str(details.get("era_id", "stredovek"))
	for tid_v in details.get("table_relics", []):
		Catalog.grant_table_relic(run_profile, str(tid_v))
	_sync_broken_relics_from_details(details)
	run_profile["retry_blessing"] = 0
	pending_post_loss_spoils.clear()
	run_profile["total_wins"] = int(run_profile.get("total_wins", 0)) + 1
	run_profile["best_slam"] = maxi(int(run_profile.get("best_slam", 0)), int(details.get("best_slam", 0)))

	# Persist permanent scaling Relic growth across runs
	var d_scales: Variant = details.get("relic_scales", {})
	if d_scales is Dictionary and not d_scales.is_empty():
		var cur_scales: Dictionary = run_profile.get("relic_scales", {})
		for sk in d_scales.keys():
			cur_scales[sk] = d_scales[sk]
		run_profile["relic_scales"] = cur_scales

	var st_map_pre: Dictionary = run_profile.get("era_stage", {})
	var won_stage_idx := int(details.get("stage_idx", int(st_map_pre.get(e_id, 0))))
	var is_tut_match := bool(details.get("is_tutorial", false)) or e_id == "tutorial"

	# #24 Merchant Resonance discount accumulation + #21 3-Star City Bounty evaluation + #27 Endless records
	var disc_add := int(details.get("shop_discount_delta", 0))
	if disc_add > 0:
		run_profile["shop_discount_pct"] = mini(50, int(run_profile.get("shop_discount_pct", 0)) + disc_add)
	if not is_tut_match and e_id != "endless" and str(details.get("contract_id", "")) == "":
		var new_stars := CampaignRewardsModalScript.evaluate_city_bounties(details)
		var cs_map: Dictionary = run_profile.get("city_stars", {}) if (run_profile.get("city_stars", {}) is Dictionary) else {}
		var enc_idx_star := int(details.get("encounter_idx", -1))
		var c_key := "%s_%d" % [e_id, enc_idx_star if enc_idx_star >= 0 else won_stage_idx]
		var prev_stars: Array = cs_map.get(c_key, [false, false, false])
		var merged: Array = [false, false, false]
		var gained_stars := 0
		for si_b in range(3):
			var had_s := (si_b < prev_stars.size()) and bool(prev_stars[si_b])
			var now_s := bool(new_stars[si_b])
			merged[si_b] = had_s or now_s
			if now_s and not had_s:
				gained_stars += 1
		cs_map[c_key] = merged
		run_profile["city_stars"] = cs_map
		if gained_stars > 0:
			run_profile["gold"] = int(run_profile.get("gold", 0)) + gained_stars * 20
	if int(details.get("endless_ante", 0)) >= 1:
		run_profile["endless_best_ante"] = maxi(int(run_profile.get("endless_best_ante", 0)), int(details["endless_ante"]))
		run_profile["endless_best_combo"] = maxi(int(run_profile.get("endless_best_combo", 1)), int(details.get("max_combo", 1)))
	_last_match_won = true
	_last_match_details = details.duplicate(true)
	if not is_tut_match:
		_pending_victory_draft = true
		_pending_field_camp = (won_stage_idx == 1)

	var won_contract_id := str(details.get("contract_id", ""))
	var won_ante := int(details.get("endless_ante", 0))
	if won_contract_id != "":
		CampaignExpansionData.complete_contract(run_profile, won_contract_id, details)
		_return_to_region_after_match = (won_contract_id != "SIDE_ACT_VI_SCRIBES_DOOR")
		if won_contract_id == "SIDE_ACT_VI_SCRIBES_DOOR" and not bool(run_profile.get("act_vi_epilogue_done", false)):
			_pending_act_vi_epilogue = true
	elif won_ante >= 1:
		run_profile["endless_ante"] = maxi(1, won_ante) + 1
	elif not is_tut_match:
		var st_map: Dictionary = run_profile.get("era_stage", {})
		var cur_st := int(st_map.get(e_id, 0))
		var enc_idx := int(details.get("encounter_idx", -1))
		var is_enc_optional := bool(details.get("is_optional", false))
		var is_boss_won := bool(details.get("is_boss", false)) if enc_idx >= 0 else (won_stage_idx >= 3)
		if enc_idx >= 0:
			var comp_map: Dictionary = run_profile.get("completed_encounters", {}) if run_profile.get("completed_encounters", {}) is Dictionary else {}
			var comp_arr: Array = comp_map.get(e_id, []).duplicate() if comp_map.get(e_id, []) is Array else []
			if not (enc_idx in comp_arr):
				comp_arr.append(enc_idx)
				comp_arr.sort()
			comp_map[e_id] = comp_arr
			run_profile["completed_encounters"] = comp_map
			var eei_map: Dictionary = run_profile.get("era_encounter_idx", {}) if run_profile.get("era_encounter_idx", {}) is Dictionary else {}
			var cur_enc := int(eei_map.get(e_id, 0))
			if not is_enc_optional and not bool((run_profile.get("era_cleared", {}) as Dictionary).get(e_id, false)) and enc_idx >= cur_enc:
				eei_map[e_id] = CampaignEncounterAtlas.next_main_encounter_idx(e_id, enc_idx)
				run_profile["era_encounter_idx"] = eei_map
		var was_era_already_cleared := bool((run_profile.get("era_cleared", {}) as Dictionary).get(e_id, false))
		if is_boss_won:
			if was_era_already_cleared:
				_return_to_region_after_match = true
			else:
				_return_to_region_after_match = false
				const ERA_WIN_COMICS := {
					"pravek_ua": "COMIC_PRAVEK_UA_WIN",
					"antika": "COMIC_ERA1_WIN",
					"rim": "COMIC_ERA2_WIN",
					"stredovek": "COMIC_ERA3_WIN",
					"objavy": "COMIC_ERA4_WIN",
				}
				Catalog.unlock_codex_entry(run_profile, "seal_" + e_id)
				_pending_interlude_era_id = e_id
				_pending_win_comic_id = str(ERA_WIN_COMICS.get(e_id, ""))
				var clr: Dictionary = run_profile.get("era_cleared", {})
				clr[e_id] = true
				run_profile["era_cleared"] = clr
				st_map[e_id] = 0
				# Check if all 5 main Seals cleared -> Unlock Endless Mode Epoch 6+ & Ascension Tier Up (1..10)!
				var main_seals: Array[String] = ["antika", "rim", "stredovek", "objavy", "prohibicia"]
				var all_cleared := true
				for seal_id in main_seals:
					if not bool(clr.get(seal_id, false)):
						all_cleared = false
						break
				if all_cleared:
					run_profile["campaign_act_vi_unlocked"] = true
					run_profile["endless_unlocked"] = true
					run_profile["endless_ante"] = maxi(1, int(run_profile.get("endless_ante", 0)))
					var next_asc := mini(Catalog.MAX_ASCENSION, int(run_profile.get("ascension", 1)) + 1)
					run_profile["ascension"] = next_asc
					run_profile["highest_ascension"] = mini(Catalog.MAX_ASCENSION, maxi(int(run_profile.get("highest_ascension", 1)), next_asc))
					var eei_reset: Dictionary = run_profile.get("era_encounter_idx", {}) if run_profile.get("era_encounter_idx", {}) is Dictionary else {}
					var comp_reset: Dictionary = run_profile.get("completed_encounters", {}) if run_profile.get("completed_encounters", {}) is Dictionary else {}
					for er in ERAS_DATA:
						var er_id := str(er["id"])
						clr[er_id] = false
						eei_reset[er_id] = 0
						comp_reset[er_id] = []
					run_profile["era_cleared"] = clr
					run_profile["era_encounter_idx"] = eei_reset
					run_profile["completed_encounters"] = comp_reset
		else:
			_return_to_region_after_match = true
			var already_cleared := bool((run_profile.get("era_cleared", {}) as Dictionary).get(e_id, false))
			if enc_idx >= 0:
				var next_enc_cur := int((run_profile.get("era_encounter_idx", {}) as Dictionary).get(e_id, 0))
				var proj_st := CampaignEncounterAtlas.encounter_idx_to_legacy_stage(next_enc_cur)
				if not already_cleared and proj_st > cur_st:
					st_map[e_id] = mini(3, proj_st)
			elif not already_cleared and won_stage_idx >= cur_st:
				st_map[e_id] = mini(3, won_stage_idx + 1)
		run_profile["era_stage"] = st_map

	last_victory_info = details.duplicate()
	var new_unlocks: Array[Dictionary] = []
	if not is_tut_match and str(details.get("contract_id", "")) == "":
		new_unlocks = Catalog.claim_stage_unlocks(run_profile, e_id, won_stage_idx, true)
	last_victory_info["new_unlocks"] = new_unlocks
	# Unlock up to 2 still-locked cards into player's Card Collection after each victory!
	var lock_pool: Array[String] = []
	var ul_now: Array = run_profile.get("unlocked_cards", Catalog.DEFAULT_UNLOCKED_CARDS)
	for ls in LOBBY_SUITS:
		for lr in LOBBY_RANKS:
			var ck := "%s_%s" % [ls["id"], lr]
			if not (ck in ul_now):
				lock_pool.append(ck)
	for pc in Catalog.POWER_CARDS:
		var pk := str(pc["id"])
		if not (pk in ul_now):
			lock_pool.append(pk)
	lock_pool.shuffle()
	for ui in range(mini(2, lock_pool.size())):
		Catalog.unlock_card(run_profile, lock_pool[ui])

	if ((is_tut_match) or (won_ante <= 0 and won_stage_idx == 1)) and not Catalog.is_deck_builder_tutorial_done(run_profile):
		_pending_deck_builder_tutorial = true

	shop_offers = Catalog.generate_shop_offers(run_profile, str(game_options.get("language", "en")))
	pending_post_match_shop = false
	var cons_res := IntegrityResolver.apply_post_match_consequences(run_profile, true, details, e_id)
	var lang_now := str(game_options.get("language", "en"))
	CharacterRelationshipSystem.record_duel_outcome(run_profile, str(details.get("npc_personality", "")), true, int(details.get("bribes_used", 0)))
	var new_ctx_evts := CampaignEventDirector.evaluate_post_duel_triggers(run_profile, details, true)
	if not new_ctx_evts.is_empty() and is_instance_valid(_toast_manager):
		var first_ev := CampaignEventDirector.find_any_event(new_ctx_evts[0])
		if not first_ev.is_empty():
			var ev_title := LialoI18n.tr_field(first_ev, "title_en", "title_cs", lang_now)
			_toast_manager.enqueue_toast(_tr("Tavern Encounter Ready", "Událost v krčmě připravena"), ev_title, Color(0.95, 0.78, 0.36))
	_last_match_details["net_gold_delta"] = int(cons_res.get("net_gold_delta", 0))
	_last_match_details["rep_deltas"] = cons_res.get("rep_deltas", {})
	_last_match_details["lore_unlocked"] = cons_res.get("lore_unlocked", [])
	_last_match_details["achievements_unlocked"] = cons_res.get("achievements_unlocked", [])
	_last_match_details["telemetry_summary"] = BattleTable3DScript.format_telemetry_breakdown(details, lang_now)
	last_victory_info["telemetry_summary"] = _last_match_details["telemetry_summary"]
	if not is_tut_match and e_id != "endless":
		run_profile["battles_since_tavern_event"] = int(run_profile.get("battles_since_tavern_event", 0)) + 1
	Catalog.save_profile(run_profile)
	var ge := get_node_or_null("/root/GameEvents")
	if ge != null:
		ge.emit_signal("profile_saved", run_profile)
		ge.emit_signal("battle_finished", true, _last_match_details)
	if _has_bgm("victory"):
		_play_bgm("victory", false)

func _on_match_lost_details(details: Dictionary) -> void:
	if bool(details.get("is_practice_duel", false)):
		_last_match_won = false
		_last_match_details = details.duplicate(true)
		return
	var st_gold := maxi(50, int(details.get("stage_gold", 90)))
	var consolation_gold := maxi(35, int(round(float(st_gold) * 0.60)))
	var loss_payload := details.duplicate(true)
	loss_payload["consolation_gold"] = consolation_gold
	var e_id: String = str(details.get("era_id", "antika"))
	for tid_v in details.get("table_relics", []):
		Catalog.grant_table_relic(run_profile, str(tid_v))
	_sync_broken_relics_from_details(details)
	var next_bless := clampi(int(run_profile.get("retry_blessing", 0)) + 1, 1, 3)
	run_profile["retry_blessing"] = next_bless

	# Fail-Forward Free Card Class Forge!
	var ce: Dictionary = run_profile.get("card_editions", {})
	var cands := ["CERVEN_K", "GULA_E", "ZALUD_E", "ZELEN_E", "GULA_K", "ZALUD_K", "CERVEN_H", "ZELEN_8", "CERVEN_8"]
	var forged_k := ""
	for ck in cands:
		if not ce.has(ck):
			ce[ck] = "KNIGHT"
			forged_k = ck
			break
	if forged_k == "":
		forged_k = cands[randi() % cands.size()]
		ce[forged_k] = "MAGE"
	run_profile["card_editions"] = ce

	pending_post_loss_spoils = {
		"gold": consolation_gold,
		"upgraded_card": "%s (%s)" % [forged_k, str(ce[forged_k])],
		"blessing": next_bless,
	}
	last_victory_info.clear()
	_last_match_won = false
	_last_match_details = details.duplicate(true)
	_pending_victory_draft = false
	_pending_field_camp = false
	if str(details.get("era_id", "")) == "prohibicia" and int(details.get("stage_idx", 0)) >= 2:
		Catalog.unlock_ending(run_profile, "ending_death")
		if not Catalog.has_seen_comic(run_profile, "COMIC_EPILOGUE_DEATH"):
			_pending_win_comic_id = "COMIC_EPILOGUE_DEATH"
	shop_offers = Catalog.generate_shop_offers(run_profile, str(game_options.get("language", "en")))
	pending_post_match_shop = false
	var cons_loss := IntegrityResolver.apply_post_match_consequences(run_profile, false, loss_payload, e_id)
	var lang_now := str(game_options.get("language", "en"))
	CharacterRelationshipSystem.record_duel_outcome(run_profile, str(details.get("npc_personality", "")), false, int(details.get("bribes_used", 0)))
	CampaignEventDirector.evaluate_post_duel_triggers(run_profile, details, false)
	_last_match_details["net_gold_delta"] = int(cons_loss.get("net_gold_delta", 0))
	_last_match_details["rep_deltas"] = cons_loss.get("rep_deltas", {})
	_last_match_details["lore_unlocked"] = cons_loss.get("lore_unlocked", [])
	_last_match_details["achievements_unlocked"] = cons_loss.get("achievements_unlocked", [])
	_last_match_details["telemetry_summary"] = BattleTable3DScript.format_telemetry_breakdown(details, lang_now)
	Catalog.save_profile(run_profile)
	var ge := get_node_or_null("/root/GameEvents")
	if ge != null:
		ge.emit_signal("profile_saved", run_profile)
		ge.emit_signal("battle_finished", false, _last_match_details)
	if _has_bgm("defeat"):
		_play_bgm("defeat", false)

func _ensure_loading_coordinator() -> SceneLoadingCoordinator:
	if is_instance_valid(_loading_coordinator):
		return _loading_coordinator
	var lc := SceneLoadingCoordinatorScript.new()
	lc.name = "SceneLoadingCoordinator"
	lc.set_resource_manager(WorldResourceManagerScript.shared())
	add_child(lc)
	_loading_coordinator = lc
	return _loading_coordinator


func show_ouroboros_loading(title: String, on_mid: Callable = Callable(), duration_sec: float = 2.9) -> void:
	var is_headless_run := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	if is_headless_run:
		if on_mid.is_valid():
			on_mid.call()
		return
	var lc := _ensure_loading_coordinator()
	var steps: Array[Dictionary] = []
	if on_mid.is_valid():
		steps.append({"phase": _tr("Finalizing scene...", "Dokončuji scénu..."), "callable": on_mid})
	_set_loading_music_muted(true)
	lc.start_load_job({
		"title": title,
		"phase_loading": _tr("Preparing LIALO...", "Připravuji LIALO..."),
		"activation_steps": steps,
		"on_complete": func() -> void: _set_loading_music_muted(false),
		"on_rollback": func() -> void: _set_loading_music_muted(false),
	})


## Spreads heavy first-load work across multiple curtain frames so entering battle/tutorial never freezes a frame.
func show_ouroboros_staged_loading(title: String, stages: Array[Callable], duration_sec: float = 1.8) -> void:
	var is_headless_run := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	if is_headless_run:
		for st in stages:
			if st.is_valid():
				st.call()
		return
	var lc := _ensure_loading_coordinator()
	var steps: Array[Dictionary] = []
	for i in range(stages.size()):
		var st := stages[i]
		if st.is_valid():
			steps.append({"phase": _tr("Preparing LIALO...", "Připravuji LIALO..."), "callable": st})
	_set_loading_music_muted(true)
	lc.start_load_job({
		"title": title,
		"phase_loading": _tr("Initializing scene...", "Inicializuji scénu..."),
		"activation_steps": steps,
		"on_complete": func() -> void: _set_loading_music_muted(false),
		"on_rollback": func() -> void: _set_loading_music_muted(false),
	})


func _collect_battle_preload_paths(era_id: String, enc_idx: int, char_id: String = "") -> Array[String]:
	var paths: Array[String] = []
	var clean_era := era_id.strip_edges().to_lower()
	var resolved_char := char_id.strip_edges().to_lower()
	if resolved_char == "" and clean_era != "" and enc_idx >= 0:
		var enc := CampaignEncounterAtlas.get_encounter(clean_era, enc_idx)
		resolved_char = String(enc.get("char_25d_id", enc.get("char_id", ""))).to_lower()
	if resolved_char != "":
		var char_prof := CharacterRig3DScript.get_profile(resolved_char)
		var explicit_glb := str(char_prof.get("model_glb", ""))
		if explicit_glb != "" and ResourceLoader.exists(explicit_glb) and not (explicit_glb in paths):
			paths.append(explicit_glb)
		var base_dir := "res://assets/characters/25d_multi/%s/" % resolved_char
		for fname_v in ["L1_torso.png", "L2_head.png", "L3_prop.png", "glow.png"]:
			var fp: String = base_dir + String(fname_v)
			if ResourceLoader.exists(fp):
				paths.append(fp)
		if CharacterRenaissanceRigScript.has_prototype(resolved_char):
			for rp in CharacterRenaissanceRigScript.get_preload_paths(resolved_char, true):
				if ResourceLoader.exists(rp) and not (rp in paths):
					paths.append(rp)
	if clean_era != "":
		var opp_glb := "res://assets/models/opponents/opp_%s.glb" % clean_era
		if ResourceLoader.exists(opp_glb) and not (opp_glb in paths):
			paths.append(opp_glb)
	return paths


func _launch_battle_async(title: String, era_id: String, enc_idx: int, char_id: String, start_battle_cb: Callable, rollback_screen: ScreenState, staged_prep_args: Dictionary = {}) -> void:
	var is_headless_run := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	if is_headless_run:
		_preload_custom_card_faces()
		_ensure_battle_3d(false)
		if is_instance_valid(_battle_3d_inst):
			_battle_3d_inst._prewarm_battle_shaders_and_fx()
		start_battle_cb.call()
		_switch_to(ScreenState.MATCH_3D)
		return

	if is_instance_valid(_campaign_world_system_inst):
		_campaign_world_system_inst.cancel_active_travel()
	var lc := _ensure_loading_coordinator()
	var paths := _collect_battle_preload_paths(era_id, enc_idx, char_id)
	_begin_card_faces_async_preload()
	var steps: Array[Dictionary] = [
		{
			"phase": _tr("Preparing cards...", "Připravuji karty..."),
			"callable": func() -> bool: return _step_card_faces_async_batch(10),
		},
		{
			"phase": _tr("Preparing table textures...", "Připravuji textury stolu..."),
			"callable": func() -> void: _preload_essential_menu_textures(),
		},
		{
			"phase": _tr("Initializing battle table...", "Inicializuji bitevní stůl..."),
			"callable": func() -> bool:
				var bt := _ensure_battle_3d(true)
				if not is_instance_valid(bt):
					return true
				var done: bool = bt.step_initial_setup()
				if done:
					if bt.hud_root:
						bt.hud_root.theme = game_theme
					if current_screen != ScreenState.MATCH_3D:
						bt.set_active(false)
				return done,
		},
		{
			"phase": _tr("Warming battle shaders...", "Zahřívám shadery souboje..."),
			"callable": func() -> bool:
				if is_instance_valid(_battle_3d_inst):
					return bool(_battle_3d_inst.call("_prewarm_battle_shaders_and_fx_chunk"))
				return true,
		},
		{
			"phase": _tr("Building arena & opponent...", "Stavím arénu a soupeře..."),
			"callable": func() -> bool:
				if not staged_prep_args.is_empty() and is_instance_valid(_battle_3d_inst):
					if int(_battle_3d_inst.get("_battle_prep_stage")) < 0:
						var ge := get_node_or_null("/root/GameEvents")
						if ge != null:
							ge.emit_signal("battle_started", era_id, enc_idx)
						_battle_3d_inst.begin_staged_battle_prepare(
							staged_prep_args.get("era", {}),
							staged_prep_args.get("chosen_deck", {}),
							bool(staged_prep_args.get("is_tutorial", false)),
							staged_prep_args.get("run_loadout", {})
						)
					var done: bool = bool(_battle_3d_inst.step_staged_battle_prepare())
					if done and enc_idx + 1 < int(staged_prep_args.get("total_era_enc", 0)):
						WorldResourceManagerScript.shared().preload_encounter(era_id, enc_idx + 1)
					return done
				start_battle_cb.call()
				return true,
		},
	]
	_set_loading_music_muted(true)
	lc.start_load_job({
		"dedupe_key": "battle:%s:%d" % [era_id, enc_idx],
		"title": title,
		"phase_loading": _tr("Preparing opponent...", "Připravuji soupeře..."),
		"phase_activating": _tr("Initializing battle...", "Inicializuji souboj..."),
		"paths": paths,
		"critical_paths": [],
		"tier": WorldResourceManagerScript.TIER_3_ENCOUNTER,
		"era_id": era_id,
		"activation_steps": steps,
		"on_complete": func() -> void:
			_switch_to(ScreenState.MATCH_3D)
			if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("reveal_prepared_battle"):
				_battle_3d_inst.reveal_prepared_battle()
			_set_loading_music_muted(false),
		"on_rollback": func() -> void:
			_set_loading_music_muted(false)
			_switch_to(rollback_screen),
	})


func trigger_idle_prewarm_now() -> void:
	_idle_prewarm_armed = true
	_idle_prewarm_timer = 1.0


func _prewarm_campaign_world_step() -> void:
	var cws := _ensure_campaign_world_system()
	cws.prewarm_campaign(run_profile, str(game_options.get("language", "en")), selected_era_idx)
	_campaign_prewarmed = true


func _prewarm_shop_step() -> void:
	if shop_offers.is_empty():
		shop_offers = Catalog.generate_shop_offers(run_profile, str(game_options.get("language", "en")))
	if is_instance_valid(peddler_stall_3d):
		peddler_stall_3d.prewarm_shop(shop_offers, int(run_profile.get("gold", 0)), 15, _get_font(false))
		if is_instance_valid(peddler_stall_viewport) and DisplayServer.get_name() != "headless":
			if peddler_stall_viewport.size.x < 64 or peddler_stall_viewport.size.y < 64:
				peddler_stall_viewport.size = Vector2i(640, 360)
			peddler_stall_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_shop_prewarmed = true


func run_startup_prewarm_now() -> void:
	_ensure_campaign_world_system()
	_prewarm_campaign_world_step()
	_prewarm_shop_step()
	_idle_prewarm_armed = true
	_idle_prewarm_step = maxi(_idle_prewarm_step, 3)


func _enter_campaign_world_map(from_comic: bool = false) -> void:
	if from_comic and is_instance_valid(menu_control):
		menu_control.visible = false
		menu_control.process_mode = Node.PROCESS_MODE_DISABLED
	var is_headless_run := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	if is_headless_run or (_campaign_prewarmed and is_instance_valid(_campaign_world_system_inst)):
		if not _campaign_prewarmed or not is_instance_valid(_campaign_world_system_inst):
			_ensure_campaign_world_system()
			_prewarm_campaign_world_step()
		if from_comic:
			# BUG-02 fix: switch directly to WORLD_3D with a dark fade-IN curtain (never fading out over MAIN_MENU!)
			_switch_to(ScreenState.WORLD_3D)
			if not is_headless_run and not UiMotion.is_reduced_motion() and is_instance_valid(transition_curtain):
				transition_curtain.visible = true
				transition_curtain.color = Color(0.03, 0.04, 0.04, 0.92)
				var tw_fc := UiMotion.replace_tween(transition_curtain, "transition")
				tw_fc.tween_property(transition_curtain, "color:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw_fc.tween_callback(func() -> void:
					if is_instance_valid(transition_curtain):
						transition_curtain.visible = false
				)
		else:
			_play_transition_to(func(): _switch_to(ScreenState.WORLD_3D))
		return
	if is_instance_valid(_campaign_world_system_inst):
		_campaign_world_system_inst.cancel_active_travel()
	var lc := _ensure_loading_coordinator()
	var globe_paths: Array[String] = []
	for tp in WorldResourceManagerScript.TIER1_ESSENTIAL_PATHS:
		if ResourceLoader.exists(tp):
			globe_paths.append(tp)
	lc.start_load_job({
		"dedupe_key": "campaign_globe",
		"title": _tr("CHRONICLE OF THE FIVE SEALS", "KRONIKA PĚTI PEČETÍ"),
		"phase_loading": _tr("Preparing campaign world...", "Připravuji svět kampaně..."),
		"paths": globe_paths,
		"critical_paths": ["res://assets/maps/globe_woodcut_albedo.png"],
		"tier": WorldResourceManagerScript.TIER_1_ESSENTIAL,
		"activation_steps": [
			{"phase": _tr("Loading globe...", "Načítám glóbus..."), "callable": func() -> void: _ensure_campaign_world_system()},
			{"phase": _tr("Finalizing scene...", "Dokončuji scénu..."), "callable": func() -> void:
				_prewarm_campaign_world_step()
				_switch_to(ScreenState.WORLD_3D)},
		],
		"on_rollback": func() -> void: _switch_to(ScreenState.MAIN_MENU),
	})


func _tick_idle_prewarm(delta: float) -> void:
	if _idle_prewarm_done or current_screen != ScreenState.MAIN_MENU:
		return
	if not _idle_prewarm_armed:
		_idle_prewarm_timer += delta
		# Wait until lobby entrance animation has settled (prevents the post-intro freeze)
		if _idle_prewarm_timer < 3.5:
			return
		_idle_prewarm_armed = true
		_idle_prewarm_timer = 0.0
	# Space non-blocking chunks apart so the animated lobby never hitches on consecutive frames
	_idle_prewarm_timer += delta
	if _idle_prewarm_timer < 0.85:
		return
	_idle_prewarm_timer = 0.0
	match _idle_prewarm_step:
		0, 1:
			# Globe / campaign world build is intentionally NOT prewarmed at idle: it is built
			# on-demand behind the full loading transition instead (no lobby hitch).
			_idle_prewarm_step = 2
		2:
			_prewarm_shop_step()
			_begin_card_faces_async_preload()
			_idle_prewarm_step = 3
		3:
			if _step_card_faces_async_batch(6):
				_preload_essential_menu_textures()
				_idle_prewarm_step = 4
		4:
			var bt := _ensure_battle_3d(true)
			if not is_instance_valid(bt) or bt.step_initial_setup():
				_idle_prewarm_step = 5
		5:
			if not is_instance_valid(_battle_3d_inst) or bool(_battle_3d_inst.call("_prewarm_battle_shaders_and_fx_chunk")):
				_idle_prewarm_step = 6
				_idle_prewarm_done = true


func _is_music_muted_or_paused() -> bool:
	return (not window_focused) or _comic_music_muted or _loading_music_muted


func _sync_music_pause_state() -> void:
	var mus_paused := _is_music_muted_or_paused()
	if is_instance_valid(bgm_player):
		bgm_player.stream_paused = mus_paused
	if is_instance_valid(power_bgm_player):
		power_bgm_player.stream_paused = mus_paused
	if is_instance_valid(amb_player):
		amb_player.stream_paused = mus_paused
	for k in battle_bgm_players.keys():
		var bp: AudioStreamPlayer = battle_bgm_players[k]
		if is_instance_valid(bp):
			bp.stream_paused = mus_paused


func _set_loading_music_muted(muted: bool) -> void:
	_loading_music_muted = muted
	_sync_music_pause_state()


func _set_comic_music_muted(muted: bool) -> void:
	_comic_music_muted = muted
	_sync_music_pause_state()


func _ensure_comic_player() -> ComicCutscenePlayerScript:
	if not is_instance_valid(comic_layer):
		comic_layer = CanvasLayer.new()
		comic_layer.layer = 28
		comic_layer.visible = COMICS_ENABLED
		add_child(comic_layer)
	else:
		comic_layer.visible = COMICS_ENABLED
	if not is_instance_valid(comic_player):
		comic_player = ComicCutscenePlayerScript.new()
		if comic_player == null:
			push_error("LIALO Comic Error: failed to instantiate ComicCutscenePlayerScript.")
			return null
		comic_player.visible = false
		comic_layer.add_child(comic_player)
		comic_player.sfx_requested.connect(func(sk: String): _play_sfx(sk))
		comic_player.comic_music_mute_requested.connect(_set_comic_music_muted)
		comic_player.scene_finished.connect(func(_sid: String):
			if is_instance_valid(world_3d_root):
				world_3d_root.visible = (current_screen == ScreenState.WORLD_3D)
		)
	return comic_player


## Centralized, single entry point for every explicit Campaign launch from the lobby.
## Always plays the finished Global Opening Comic even if `seen_comics` already records it,
## prevents duplicate triggers, keeps viewing history updated, and safely falls back to the globe.
func start_campaign_entry_flow() -> void:
	if _campaign_entry_in_progress:
		return
	_campaign_entry_in_progress = true
	var is_headless_run := (DisplayServer.get_name() == "headless")
	var scene_id := StoryData.GLOBAL_OPENING_COMIC_ID
	if not COMICS_ENABLED or is_headless_run or Catalog.has_seen_comic(run_profile, scene_id):
		_campaign_entry_in_progress = false
		_enter_campaign_world_map()
		return
	if scene_id == "" or not ComicCutscenePlayerScript.is_finished_demo_comic(scene_id):
		push_error("LIALO Campaign Entry: opening comic '%s' is empty or not marked finished demo comic." % scene_id)
		_campaign_entry_in_progress = false
		_enter_campaign_world_map()
		return
	var scene_data: Dictionary = StoryData.get_comic_scene(scene_id)
	if scene_data.is_empty():
		push_error("LIALO Campaign Entry: opening comic scene data '%s' is missing or empty." % scene_id)
		_campaign_entry_in_progress = false
		_enter_campaign_world_map()
		return
	var cp := _ensure_comic_player()
	if not is_instance_valid(cp):
		push_error("LIALO Campaign Entry: comic_player could not be initialized; falling back to globe.")
		_campaign_entry_in_progress = false
		_enter_campaign_world_map()
		return
	if is_instance_valid(comic_layer):
		comic_layer.visible = true
	# Record viewing history for the archive WITHOUT blocking replay on explicit CAMPAIGN launch
	Catalog.mark_comic_seen(run_profile, scene_id)
	Catalog.save_profile(run_profile)
	var conn_arr: Array[Callable] = []
	var handler := func(_sid: String):
		if is_instance_valid(cp) and not conn_arr.is_empty() and cp.scene_finished.is_connected(conn_arr[0]):
			cp.scene_finished.disconnect(conn_arr[0])
		if is_instance_valid(menu_control):
			menu_control.visible = false
			menu_control.process_mode = Node.PROCESS_MODE_DISABLED
		_campaign_entry_in_progress = false
		_enter_campaign_world_map(true)
	conn_arr.append(handler)
	cp.scene_finished.connect(handler)
	# Keep MAIN_MENU hidden underneath the fullscreen opening comic so zero frames ever flash on exit
	if is_instance_valid(menu_control):
		menu_control.visible = false
		menu_control.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(world_3d_root):
		world_3d_root.visible = false
	var fo := get_viewport().gui_get_focus_owner()
	if fo != null:
		fo.release_focus()
	cp.play_scene_with_entry_bridge(scene_id, str(game_options.get("language", "en")), true, false, false)


func _play_story_comic_once(scene_id: String, on_done: Callable = Callable(), force_replay: bool = false) -> void:
	if not COMICS_ENABLED or scene_id == "":
		if on_done.is_valid():
			on_done.call()
		return
	var is_headless_run := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	if is_headless_run:
		if on_done.is_valid():
			on_done.call()
		return
	if (not force_replay and not ComicCutscenePlayerScript.is_finished_demo_comic(scene_id)):
		if on_done.is_valid():
			on_done.call()
		return
	if not force_replay and Catalog.has_seen_comic(run_profile, scene_id):
		if on_done.is_valid():
			on_done.call()
		return
	var cp := _ensure_comic_player()
	if not is_instance_valid(cp):
		push_error("LIALO Comic Error: comic_player missing when trying to play '%s'." % scene_id)
		if on_done.is_valid():
			on_done.call()
		return
	var scene_data: Dictionary = StoryData.get_comic_scene(scene_id)
	if scene_data.is_empty():
		push_error("LIALO Comic Error: scene '%s' not found in StoryData." % scene_id)
		if on_done.is_valid():
			on_done.call()
		return
	Catalog.mark_comic_seen(run_profile, scene_id)
	Catalog.save_profile(run_profile)
	var cb := [on_done]
	var conn_arr: Array[Callable] = []
	var handler := func(_sid: String):
		if is_instance_valid(cp) and not conn_arr.is_empty() and cp.scene_finished.is_connected(conn_arr[0]):
			cp.scene_finished.disconnect(conn_arr[0])
		var fn: Callable = cb[0]
		if fn.is_valid():
			fn.call()
	conn_arr.append(handler)
	cp.scene_finished.connect(handler)
	if is_instance_valid(world_3d_root):
		world_3d_root.visible = false
	var fo := get_viewport().gui_get_focus_owner()
	if fo != null:
		fo.release_focus()
	cp.play_scene(scene_id, str(game_options.get("language", "en")), true, false, false)


func _maybe_open_pending_interlude(on_done: Callable = Callable()) -> void:
	var era_id: String = _pending_interlude_era_id
	_pending_interlude_era_id = ""
	var is_headless_run := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	if era_id == "" or is_headless_run:
		if on_done.is_valid():
			on_done.call()
		return
	if not is_instance_valid(story_interlude_modal):
		var modal_layer := CanvasLayer.new()
		modal_layer.layer = 29
		add_child(modal_layer)
		story_interlude_modal = StoryInterludeModalScript.new()
		story_interlude_modal.sfx_requested.connect(func(sk: String): _play_sfx(sk))
		modal_layer.add_child(story_interlude_modal)
	var cb := [on_done]
	var conn_arr: Array[Callable] = []
	var handler := func(_e: String, _cid: String, opt: Dictionary):
		if not conn_arr.is_empty() and story_interlude_modal.choice_made.is_connected(conn_arr[0]):
			story_interlude_modal.choice_made.disconnect(conn_arr[0])
		_refresh_map_roguelite_hud()
		var epi_cid: String = str(opt.get("comic_id", ""))
		var fn: Callable = cb[0]
		if epi_cid != "":
			_play_story_comic_once(epi_cid, fn, true)
		elif fn.is_valid():
			fn.call()
	conn_arr.append(handler)
	story_interlude_modal.choice_made.connect(handler)
	var lang: String = str(game_options.get("language", "en"))
	if not story_interlude_modal.open_for_era(era_id, lang, run_profile):
		if not conn_arr.is_empty() and story_interlude_modal.choice_made.is_connected(conn_arr[0]):
			story_interlude_modal.choice_made.disconnect(conn_arr[0])
		if on_done.is_valid():
			on_done.call()


func _get_pre_battle_story_comic_id(e_id: String, st_idx: int, is_tut: bool) -> String:
	if is_tut:
		return "COMIC_PROLOGUE_INTRO"
	const BOSS_FLASHBACK_COMICS := {
		"rim": "COMIC_FLASHBACK_PRAGUE_FORGE",
		"stredovek": "COMIC_FLASHBACK_RELIC_SOULS",
		"objavy": "COMIC_FLASHBACK_DEBT_LEDGER",
	}
	const CITY_COMICS := {
		"antika_2": "COMIC_CITY_ALEXANDRIA",
		"rim_2": "COMIC_CITY_LONDINIUM",
		"stredovek_1": "COMIC_CITY_VENICE",
		"objavy_2": "COMIC_CITY_HMS_PEARL",
		"prohibicia_2": "COMIC_CITY_ALCATRAZ",
	}
	if st_idx == 0:
		return StoryData.get_campaign_intro_comic_id(e_id)
	if st_idx == 3:
		return str(BOSS_FLASHBACK_COMICS.get(e_id, ""))
	return str(CITY_COMICS.get("%s_%d" % [e_id, st_idx], ""))


func _on_region_battle_requested(era_id: String, stage_idx: int) -> void:
	for i in range(ERAS_DATA.size()):
		if str(ERAS_DATA[i].get("id", "")) == era_id:
			_play_sfx("ui_click")
			_play_transition_to(func():
				_launch_era_battle(i, false, stage_idx)
			)
			return


func _on_region_encounter_requested(era_id: String, enc_idx: int) -> void:
	var enc := CampaignEncounterAtlas.get_encounter(era_id, enc_idx)
	if enc.is_empty():
		_on_region_battle_requested(era_id, enc_idx)
		return
	var era_idx := _find_era_data_idx(era_id)
	if era_idx < 0:
		push_error("LIALO Routing Error: unknown era_id '%s' for encounter %d" % [era_id, enc_idx])
		return
	selected_era_idx = era_idx
	_play_sfx("ui_click")
	# Launch encounter directly so SnakeLoadingScreen owns the transition cleanly (no double black curtain flash).
	_launch_era_encounter(era_idx, enc_idx, era_id)


func _launch_era_encounter(era_idx: int, enc_idx: int, expected_era_id: String = "") -> void:
	if era_idx < 0 or era_idx >= ERAS_DATA.size():
		push_error("LIALO Routing Error: era_idx %d out of range (size=%d, expected='%s')" % [era_idx, ERAS_DATA.size(), expected_era_id])
		return
	var era: Dictionary = (ERAS_DATA[era_idx] as Dictionary).duplicate(true)
	var e_id: String = str(era.get("id", ""))
	if expected_era_id != "" and e_id.to_lower() != expected_era_id.strip_edges().to_lower():
		push_error("LIALO Routing Error: era mismatch! expected='%s' got='%s' (era_idx=%d)" % [expected_era_id, e_id, era_idx])
		return
	var enc := CampaignEncounterAtlas.get_encounter(e_id, enc_idx)
	if enc.is_empty():
		_launch_era_battle(era_idx, false, 0)
		return
	var run_tut := false
	var leg_st := int(enc.get("legacy_stage_idx", CampaignEncounterAtlas.encounter_idx_to_legacy_stage(enc_idx)))
	var loadout := _build_roguelite_loadout_for_era(era, false, leg_st)
	loadout["game_mode"] = "GAME_MODE_CAMPAIGN"
	var asc := clampi(int(run_profile.get("ascension", 1)), 1, Catalog.MAX_ASCENSION)
	var diff_mode := str(run_profile.get("campaign_difficulty", "traveler"))
	var st_merged: Dictionary = (loadout.get("stage_data", {}) as Dictionary).duplicate(true)
	for k in enc.keys():
		st_merged[k] = enc[k]
	st_merged["stage_idx"] = leg_st
	loadout["stage_data"] = st_merged
	loadout["target_score"] = CampaignEncounterAtlas.compute_encounter_target_score(e_id, enc_idx, asc, diff_mode)
	loadout["profile"] = run_profile
	_last_battle_era_idx = era_idx
	_last_battle_stage_idx = leg_st
	var story_cid := _get_pre_battle_story_comic_id(e_id, leg_st, run_tut) if (enc_idx == 0 or bool(enc.get("is_boss", false))) else ""
	var city_lbl := LialoI18n.tr_field(enc, "city_name", "city_name_cs", str(game_options.get("language", "en")))
	var era_title := _tr("ENTERING DUEL — %s", "NAČÍTÁNÍ DUELU — %s") % city_lbl.to_upper()
	var total_era_enc := CampaignEncounterAtlas.get_era_encounters(e_id).size()
	var launch_duel_fn := func() -> void:
		var char_id := String(enc.get("char_25d_id", enc.get("char_id", "")))
		var prep_args := {
			"era": era,
			"chosen_deck": PLAYER_DECKS[selected_deck_idx],
			"is_tutorial": run_tut,
			"run_loadout": loadout,
			"total_era_enc": total_era_enc,
		}
		_launch_battle_async(era_title, e_id, enc_idx, char_id, func() -> void:
			var ge := get_node_or_null("/root/GameEvents")
			if ge != null:
				ge.emit_signal("battle_started", e_id, enc_idx)
			battle_3d.start_3d_battle(era, PLAYER_DECKS[selected_deck_idx], run_tut, loadout)
			if enc_idx + 1 < total_era_enc:
				WorldResourceManagerScript.shared().preload_encounter(e_id, enc_idx + 1)
		, ScreenState.REGION_MAP, prep_args)
	var is_hl_story := (DisplayServer.get_name() == "headless") or ("--script" in OS.get_cmdline_args())
	var has_unseen_story := COMICS_ENABLED and not is_hl_story and story_cid != "" and ComicCutscenePlayerScript.is_finished_demo_comic(story_cid) and not Catalog.has_seen_comic(run_profile, story_cid)
	if has_unseen_story:
		_show_encounter_story_choice(city_lbl, story_cid, launch_duel_fn)
	else:
		launch_duel_fn.call()

func _show_encounter_story_choice(city_lbl: String, story_cid: String, on_enter_battle: Callable) -> void:
	var old_m := get_node_or_null("StoryChoiceOverlay")
	if is_instance_valid(old_m):
		old_m.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "StoryChoiceOverlay"
	layer.layer = 62
	add_child(layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.022, 0.018, 0.80)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cc)

	var pan := PanelContainer.new()
	pan.custom_minimum_size = Vector2(540, 230)
	pan.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.095, 0.068, 0.048, 0.98), LialoTheme.BORDER_GOLD, 3, 12, 26, 22))
	cc.add_child(pan)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	pan.add_child(vb)

	var title := Label.new()
	title.text = city_lbl.to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _get_font(true))
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	vb.add_child(title)

	var sub := Label.new()
	sub.text = _tr("A chronicle chapter precedes this encounter. How would you like to proceed?", "Před tímto soubojem čeká kapitola kroniky. Jak chceš pokračovat?")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_override("font", _get_font(false))
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.90, 0.84, 0.72))
	vb.add_child(sub)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	var read_btn := Button.new()
	read_btn.text = _tr("READ STORY", "PŘEČÍST PŘÍBĚH")
	read_btn.custom_minimum_size = Vector2(210, 44)
	LialoIcons.apply_button_icon(read_btn, "scroll", 16)
	LialoTheme.apply_button(read_btn, LialoTheme.BORDER_GOLD, true, 14, 8)
	read_btn.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		layer.queue_free()
		_play_story_comic_once(story_cid, on_enter_battle, true)
	)
	hb.add_child(read_btn)

	var skip_btn := Button.new()
	skip_btn.text = _tr("SKIP STORY / PLAY", "PŘESKOČIT A HRÁT")
	skip_btn.custom_minimum_size = Vector2(220, 44)
	LialoIcons.apply_button_icon(skip_btn, "sword", 16)
	LialoTheme.apply_button(skip_btn, Color(0.88, 0.56, 0.24), true, 14, 8)
	skip_btn.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		Catalog.mark_comic_seen(run_profile, story_cid)
		Catalog.save_profile(run_profile)
		layer.queue_free()
		on_enter_battle.call()
	)
	hb.add_child(skip_btn)

func launch_side_contract(contract_id: String) -> void:
	var c := CampaignExpansionData.get_contract(contract_id)
	if c.is_empty():
		return
	var vis_era := str(c.get("visual_era_id", c.get("era_id", "antika")))
	var era_idx := 0
	for i in range(ERAS_DATA.size()):
		if str(ERAS_DATA[i].get("id", "")) == vis_era:
			era_idx = i
			break
	var era: Dictionary = (ERAS_DATA[era_idx] as Dictionary).duplicate(true)
	var lang_code := str(game_options.get("language", "en"))
	var st_data := CampaignExpansionData.build_contract_stage_data(contract_id, lang_code)
	if str(st_data.get("opponent", "")) != "":
		era["boss"] = str(st_data.get("opponent", ""))
	if str(st_data.get("opponent_cs", "")) != "":
		era["boss_cs"] = str(st_data.get("opponent_cs", ""))
	var loadout := _build_roguelite_loadout_for_era(era, false, 2)
	loadout["game_mode"] = "GAME_MODE_CAMPAIGN"
	var rel_c := CharacterRelationshipSystem.get_combat_modifiers(run_profile, str(st_data.get("npc_personality", "")))
	var fac_c := LoreCodexData.get_faction_gameplay_modifiers(run_profile, str(c.get("era_id", vis_era)))
	loadout["stage_data"] = st_data
	loadout["bribe_cost_mult"] = float(fac_c.get("bribe_cost_mult", 1.0)) * float(rel_c.get("bribe_cost_mult", 1.0))
	loadout["rel_rival_shield"] = int(rel_c.get("rival_shield_bonus", 0))
	loadout["rel_grudge_bounty"] = int(rel_c.get("grudge_gold_bounty", 0))
	loadout["rel_tier_id"] = str(rel_c.get("tier_id", "neutral"))
	loadout["target_score"] = maxi(160, int(round(float(loadout.get("target_score", 240)) * float(st_data.get("target_mult", 1.0)))))
	loadout["profile"] = run_profile
	var start_battle := func() -> void:
		var ge := get_node_or_null("/root/GameEvents")
		if ge != null:
			ge.emit_signal("battle_started", str(c.get("era_id", vis_era)), -1)
		battle_3d.start_3d_battle(era, PLAYER_DECKS[selected_deck_idx], false, loadout)
		_switch_to(ScreenState.MATCH_3D)
	if DisplayServer.get_name() == "headless" or ("--script" in OS.get_cmdline_args()):
		start_battle.call()
	else:
		_play_sfx("ui_click")
		var c_title := LialoI18n.tr_field(st_data, "title_en", "title_cs", lang_code).to_upper()
		if c_title.is_empty():
			c_title = contract_id.to_upper()
		_launch_battle_async(c_title, vis_era, -1, String(st_data.get("char_25d_id", "")), func() -> void:
			var ge := get_node_or_null("/root/GameEvents")
			if ge != null:
				ge.emit_signal("battle_started", str(c.get("era_id", vis_era)), -1)
			battle_3d.start_3d_battle(era, PLAYER_DECKS[selected_deck_idx], false, loadout)
		, ScreenState.REGION_MAP)

func open_tavern_event_for_era(era_id: String, specific_event_id: String = "") -> bool:
	if specific_event_id != "" and era_id != "":
		var sp_ev := CampaignEventDirector.find_any_event(specific_event_id)
		if sp_ev.is_empty() or String(sp_ev.get("era_id", "")) != era_id:
			return false
	var lang_code := str(game_options.get("language", "en"))
	if not is_instance_valid(tavern_event_modal):
		tavern_event_modal = TavernEventModalScript.new()
		tavern_event_modal.sfx_requested.connect(func(sk: String): _play_sfx(sk))
		tavern_event_modal.event_resolved.connect(func(_eid: String, _cidx: int, _out: Dictionary) -> void:
			Catalog.save_profile(run_profile)
			if is_instance_valid(map_gold_lbl):
				map_gold_lbl.text = str(int(run_profile.get("gold", 0)))
			if is_instance_valid(_regional_map_25d_inst) and _regional_map_25d_inst.visible:
				_regional_map_25d_inst.open_region(active_region_era_id, run_profile, lang_code)
			elif is_instance_valid(_pirate_ocean_map_3d_inst) and _pirate_ocean_map_3d_inst.visible:
				_pirate_ocean_map_3d_inst.open_region(active_region_era_id, run_profile, lang_code)
			_update_map_synergy_pill(active_region_era_id, str(game_options.get("language", "en")))
		)
		var ev_layer := CanvasLayer.new()
		ev_layer.layer = 30
		add_child(ev_layer)
		ev_layer.add_child(tavern_event_modal)
	var opened := tavern_event_modal.open_event(specific_event_id, run_profile, lang_code) if specific_event_id != "" else tavern_event_modal.open_for_era(era_id, run_profile, lang_code)
	if opened:
		run_profile["battles_since_tavern_event"] = 0
		if specific_event_id != "":
			CampaignEventDirector.consume_pending_event(run_profile, specific_event_id)
			refresh_contextual_event_banner(active_region_era_id)
		Catalog.save_profile(run_profile)
	return opened

func refresh_contextual_event_banner(era_filter: String = "") -> void:
	if current_screen != ScreenState.REGION_MAP or era_filter.is_empty():
		if is_instance_valid(_contextual_event_banner):
			_contextual_event_banner.visible = false
		return
	var next_ev := CampaignEventDirector.peek_next_pending_event(run_profile, era_filter)
	if next_ev.is_empty():
		if is_instance_valid(_contextual_event_banner):
			_contextual_event_banner.visible = false
		return
	if not is_instance_valid(_contextual_event_layer):
		_contextual_event_layer = CanvasLayer.new()
		_contextual_event_layer.layer = 26
		add_child(_contextual_event_layer)
		_contextual_event_banner = PanelContainer.new()
		_contextual_event_banner.name = "ContextualEventPromptBanner"
		_contextual_event_banner.anchor_left = 0.5
		_contextual_event_banner.anchor_right = 0.5
		_contextual_event_banner.anchor_top = 0.0
		_contextual_event_banner.anchor_bottom = 0.0
		_contextual_event_banner.offset_left = -270.0
		_contextual_event_banner.offset_right = 270.0
		_contextual_event_banner.offset_top = 92.0
		_contextual_event_banner.offset_bottom = 136.0
		LialoTheme.apply_panel(_contextual_event_banner, Color(0.11, 0.08, 0.05, 0.94), LialoTheme.BORDER_GOLD, 2, 10, 14, 6)
		_contextual_event_layer.add_child(_contextual_event_banner)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		_contextual_event_banner.add_child(hb)
		_contextual_event_lbl = Label.new()
		_contextual_event_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_contextual_event_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_contextual_event_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		LialoTheme.apply_label(_contextual_event_lbl, 13, LialoTheme.TEXT_GOLD, false, 2)
		hb.add_child(_contextual_event_lbl)
		var open_b := Button.new()
		open_b.name = "OpenContextualEventBtn"
		open_b.text = _tr("Open Encounter", "Otevřít událost")
		open_b.custom_minimum_size = Vector2(138, 30)
		LialoTheme.apply_button(open_b, LialoTheme.BORDER_GOLD, true, 12, 6)
		open_b.pressed.connect(func() -> void:
			_play_sfx("ui_click")
			if _contextual_event_active_id != "":
				open_tavern_event_for_era(active_region_era_id, _contextual_event_active_id)
		)
		hb.add_child(open_b)
		var skip_b := Button.new()
		skip_b.text = "✕"
		skip_b.custom_minimum_size = Vector2(30, 30)
		LialoTheme.apply_button(skip_b, LialoTheme.BORDER_BRONZE, false, 12, 6)
		skip_b.pressed.connect(func() -> void:
			_play_sfx("ui_click")
			if _contextual_event_active_id != "":
				CampaignEventDirector.consume_pending_event(run_profile, _contextual_event_active_id)
			_contextual_event_banner.visible = false
		)
		hb.add_child(skip_b)
	_contextual_event_active_id = String(next_ev.get("id", ""))
	var lang_now := str(game_options.get("language", "en"))
	var ev_title := LialoI18n.tr_field(next_ev, "title_en", "title_cs", lang_now)
	var spk := LialoI18n.tr_field(next_ev, "speaker_en", "speaker_cs", lang_now)
	_contextual_event_lbl.text = "✦ %s — %s" % [spk, ev_title]
	_contextual_event_banner.visible = true

func _cycle_quick_saved_deck() -> void:
	var decks: Array = run_profile.get("saved_decks", []) if run_profile.get("saved_decks", []) is Array else []
	if decks.is_empty():
		_open_collection_modal(4)
		return
	var cur_idx := int(get_meta("quick_deck_cycle_idx", -1))
	cur_idx = (cur_idx + 1) % decks.size()
	set_meta("quick_deck_cycle_idx", cur_idx)
	var chosen: Dictionary = decks[cur_idx]
	var did := str(chosen.get("id", ""))
	if Catalog.apply_saved_deck(run_profile, did):
		Catalog.save_profile(run_profile)
		if is_instance_valid(map_quick_deck_btn):
			map_quick_deck_btn.text = str(chosen.get("name", "Deck")).substr(0, 14)
		_refresh_map_roguelite_hud()
		if current_screen == ScreenState.REGION_MAP:
			_update_map_synergy_pill(active_region_era_id, str(game_options.get("language", "en")))
		if is_instance_valid(hud_3d_control):
			_show_toast(_tr("Loaded Deck: %s", "Načten balíček: %s") % str(chosen.get("name", "Deck")))

func open_chapter_navigator_modal() -> void:
	if is_instance_valid(_chapter_nav_overlay):
		var prev_p := _chapter_nav_overlay.get_parent()
		_chapter_nav_overlay.queue_free()
		if prev_p is CanvasLayer:
			prev_p.queue_free()
	var lang_code := str(game_options.get("language", "en"))
	var nav_layer := CanvasLayer.new()
	nav_layer.layer = 30
	add_child(nav_layer)
	var close_nav := func() -> void:
		if is_instance_valid(nav_layer):
			nav_layer.queue_free()
	var panel := PanelContainer.new()
	panel.name = "ChapterNavigatorOverlay"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(680, 460)
	panel.z_index = 55
	LialoTheme.apply_panel(panel, LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 3, 12, 20, 18)
	nav_layer.add_child(panel)
	_chapter_nav_overlay = panel

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = LialoI18n.tr_text("CHRONICLE CHAPTER NAVIGATOR", "NAVIGÁTOR KAPITOL KRONIKY", lang_code)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(title, 18, LialoTheme.TEXT_GOLD, true, 2)
	hdr.add_child(title)
	var close_b := Button.new()
	close_b.text = "✕"
	close_b.custom_minimum_size = Vector2(36, 32)
	close_b.pressed.connect(func(): close_nav.call())
	hdr.add_child(close_b)

	var cleared_list := LoreCodexData.get_cleared_eras(run_profile)
	var side_done: Array = run_profile.get("completed_side_missions", []) if run_profile.get("completed_side_missions", []) is Array else []
	var ev_seen: Array = run_profile.get("campaign_events_seen", []) if run_profile.get("campaign_events_seen", []) is Array else []
	for ei in range(ERAS_DATA.size()):
		var ed: Dictionary = ERAS_DATA[ei]
		var eid := str(ed.get("id", ""))
		var unlocked := Catalog.is_era_unlocked(run_profile, eid)
		var seal_ok := eid in cleared_list
		var c_done := 0
		for sc in CampaignExpansionData.get_contracts_for_era(eid):
			if str(sc.get("id", "")) in side_done:
				c_done += 1
		var e_done := 0
		for ev in CampaignExpansionData.get_events_for_era(eid):
			if str(ev.get("id", "")) in ev_seen:
				e_done += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
		var rl := Label.new()
		var ename := LialoI18n.tr_field(ed, "name", "name_cs", lang_code)
		if ename.is_empty():
			ename = eid
		rl.text = LialoI18n.tr_text("%d. %s  | Seal: %s | Contracts: %d/2 | Events: %d/2", "%d. %s  | Pečeť: %s | Zakázky: %d/2 | Události: %d/2", lang_code) % [ei + 1, ename, ("✓" if seal_ok else "-"), c_done, e_done]
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		LialoTheme.apply_label(rl, 13, LialoTheme.TEXT_IVORY if unlocked else LialoTheme.TEXT_MUTED, false, 2)
		row.add_child(rl)
		var go_b := Button.new()
		go_b.text = LialoI18n.tr_text("Enter", "Vstoupit", lang_code)
		go_b.disabled = not unlocked
		go_b.custom_minimum_size = Vector2(96, 32)
		var cap_ei := ei
		go_b.pressed.connect(func():
			close_nav.call()
			_enter_era_region_with_zoom(cap_ei)
		)
		row.add_child(go_b)

	var act_vi := LoreCodexData.is_act_vi_unlocked(run_profile)
	var a6_row := HBoxContainer.new()
	a6_row.add_theme_constant_override("separation", 10)
	vb.add_child(a6_row)
	var a6_lbl := Label.new()
	var lcnt := LoreCodexData.get_unlocked_lore_count(run_profile)
	var act_vi_state := LialoI18n.tr_text("UNLOCKED", "ODEMČENO", lang_code) if act_vi else LialoI18n.tr_text("SEALED", "ZAPEČETĚNO", lang_code)
	a6_lbl.text = LialoI18n.tr_text("6. The Sixth Locked Door (%s • Lore %d/%d)", "6. Šesté zamčené dveře (%s • Tradice %d/%d)", lang_code) % [
		act_vi_state,
		lcnt, LoreCodexData.ACT_VI_LORE_THRESHOLD
	]
	a6_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a6_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LialoTheme.apply_label(a6_lbl, 13, LialoTheme.TEXT_GOLD if act_vi else LialoTheme.TEXT_MUTED, true, 2)
	a6_row.add_child(a6_lbl)
	var a6_btn := Button.new()
	a6_btn.text = LialoI18n.tr_text("Cellar Duel", "Sklepní duel", lang_code)
	a6_btn.disabled = not act_vi
	a6_btn.custom_minimum_size = Vector2(110, 32)
	a6_btn.pressed.connect(func():
		close_nav.call()
		launch_side_contract("SIDE_ACT_VI_SCRIBES_DOOR")
	)
	a6_row.add_child(a6_btn)

func _open_region_map(era_id: String) -> void:
	active_region_era_id = era_id
	var visited: Array = run_profile.get("visited_eras", ["antika"]) if run_profile.get("visited_eras", []) is Array else ["antika"]
	# Save isolation: never mutate persistent visited_eras when browsing in Demo or via dev-unlock override.
	if not Catalog.is_dev_unlock_all_campaigns_enabled() and not Catalog.is_demo_build() and not (era_id in visited):
		visited.append(era_id)
		run_profile["visited_eras"] = visited
		Catalog.save_profile(run_profile)
	var cur_enc := int((run_profile.get("era_encounter_idx", {}) as Dictionary).get(era_id, 0))
	WorldResourceManagerScript.shared().preload_encounter(era_id, cur_enc)
	var lang_code := str(game_options.get("language", "en"))
	_switch_to(ScreenState.REGION_MAP)
	if era_id == "objavy":
		if pirate_ocean_map_3d:
			if pirate_ocean_map_3d.has_method("open_region_staged"):
				pirate_ocean_map_3d.call("open_region_staged", era_id, run_profile, lang_code)
			else:
				pirate_ocean_map_3d.open_region(era_id, run_profile, lang_code)
	else:
		if regional_map_25d:
			if regional_map_25d.has_method("open_region_staged"):
				regional_map_25d.call("open_region_staged", era_id, run_profile, lang_code)
			else:
				regional_map_25d.open_region(era_id, run_profile, lang_code)
	_update_map_synergy_pill(era_id, lang_code)
	var auto_triggered := _maybe_auto_trigger_tavern_event(era_id)
	if not auto_triggered:
		refresh_contextual_event_banner(era_id)


func _update_map_synergy_pill(era_id: String, lang_code: String) -> void:
	if era_id.is_empty():
		return
	var build_id := str(run_profile.get("selected_build_id", "GUILLOTINE_ACES"))
	var b_loc := Catalog.get_deck_build_loc(build_id, lang_code)
	var b_name := str(b_loc.get("name", build_id))
	var raw_pc: Variant = run_profile.get("custom_cards", null)
	if not (raw_pc is Array):
		var loadout: Dictionary = run_profile.get("mp_loadout", {}) if run_profile.get("mp_loadout", {}) is Dictionary else {}
		raw_pc = loadout.get("power_cards", [])
	var p_cnt := mini(Catalog.MAX_POWER_CARDS, (raw_pc as Array).size() if raw_pc is Array else 0)
	var raw_rel: Variant = run_profile.get("active_relics", null)
	if not (raw_rel is Array) or ((raw_rel as Array).is_empty() and run_profile.has("equipped_relics")):
		if run_profile.get("equipped_relics", null) is Array and not (run_profile.get("equipped_relics", []) as Array).is_empty():
			raw_rel = run_profile.get("equipped_relics", [])
	var r_cnt := mini(Catalog.MAX_ACTIVE_RELICS, (raw_rel as Array).size() if raw_rel is Array else 0)
	var summary := LialoI18n.tr_text(
		"%s  •  Power %d/%d  •  Relics %d/%d",
		"%s  •  Mocné %d/%d  •  Relikvie %d/%d",
		lang_code
	) % [b_name, p_cnt, Catalog.MAX_POWER_CARDS, r_cnt, Catalog.MAX_ACTIVE_RELICS]
	if era_id == "objavy" and is_instance_valid(pirate_ocean_map_3d) and pirate_ocean_map_3d.has_method("set_deck_synergy_summary"):
		pirate_ocean_map_3d.set_deck_synergy_summary(summary)
	elif is_instance_valid(regional_map_25d) and regional_map_25d.has_method("set_deck_synergy_summary"):
		regional_map_25d.set_deck_synergy_summary(summary)


func _maybe_auto_trigger_tavern_event(era_id: String, allow_in_headless_test: bool = false) -> bool:
	if era_id.is_empty():
		return false
	var force_test := allow_in_headless_test or bool(get_meta("allow_auto_tavern_in_test", false))
	if not force_test and (DisplayServer.get_name() == "headless" or ("--script" in OS.get_cmdline_args())):
		return false
	if int(run_profile.get("battles_since_tavern_event", 0)) < 2:
		return false
	if is_instance_valid(comic_player) and comic_player.visible:
		return false
	if is_instance_valid(tavern_event_modal) and tavern_event_modal.visible:
		return false
	var pending_ev := CampaignEventDirector.peek_next_pending_event(run_profile, era_id)
	var specific_id := String(pending_ev.get("id", "")) if not pending_ev.is_empty() else ""
	if open_tavern_event_for_era(era_id, specific_id):
		if is_instance_valid(_contextual_event_banner):
			_contextual_event_banner.visible = false
		return true
	return false

func _enter_era_region_with_zoom(era_idx: int) -> void:
	var idx := clampi(era_idx, 0, ERAS_DATA.size() - 1)
	var era: Dictionary = ERAS_DATA[idx]
	var e_id: String = str(era.get("id", "antika"))
	if not Catalog.is_era_unlocked(run_profile, e_id):
		if hud_3d_control and is_instance_valid(hud_3d_control):
			_show_toast(_tr("Locked! Defeat the previous Era's Boss first.", "Zamčeno! Nejprve poraž bosse předchozí éry."))
		return
	if DisplayServer.get_name() == "headless" or _is_zooming_to_region or not is_inside_tree():
		_open_region_map(e_id)
		return
	_is_zooming_to_region = true
	var epos: Vector3 = era.get("pos", Vector3.ZERO)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(cam_3d, "global_position", epos + Vector3(0.0, 6.2, 6.5), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_callback(func() -> void:
		_is_zooming_to_region = false
		_open_region_map(e_id)
	)

func _launch_era_battle(era_idx: int, force_tutorial: bool = false, override_stage_idx: int = -1) -> void:
	var idx := clampi(era_idx, 0, ERAS_DATA.size() - 1)
	var era: Dictionary = ERAS_DATA[idx]
	var e_id: String = str(era.get("id", "antika"))
	var run_tut := force_tutorial
	if force_tutorial:
		first_battle_tutorial_done = true
	var loadout := {} if run_tut else _build_roguelite_loadout_for_era(era, false, override_stage_idx)
	loadout["game_mode"] = "GAME_MODE_TUTORIAL" if run_tut else "GAME_MODE_CAMPAIGN"
	if not run_tut:
		loadout["profile"] = run_profile
	var st_idx := override_stage_idx if override_stage_idx >= 0 else int((run_profile.get("era_stage", {}) as Dictionary).get(e_id, 0))
	_last_battle_era_idx = idx
	_last_battle_stage_idx = st_idx
	var story_cid := _get_pre_battle_story_comic_id(e_id, st_idx, run_tut)
	var era_title := _tr("ENTERING DUEL — %s", "NAČÍTÁNÍ DUELU — %s") % (LialoI18n.tr_field(era, "name", "name_cs") if era.has("name") else _tr("TAVERN", "KRČMA")).to_upper()
	_play_story_comic_once(story_cid, func():
		_launch_battle_async(era_title, e_id, st_idx, "theodoric" if run_tut else "", func() -> void:
			var ge := get_node_or_null("/root/GameEvents")
			if ge != null:
				ge.emit_signal("battle_started", e_id, st_idx)
			battle_3d.start_3d_battle(era, PLAYER_DECKS[selected_deck_idx], run_tut, loadout)
		, ScreenState.REGION_MAP if not endless_mode_selected else ScreenState.WORLD_3D)
	, force_tutorial)

# ============================================================================
# 1. EPICKÉ INTRO: FUJIRA STUDIOS (Vystúpi hora -> Zasneží -> Kamzíky & iskry)
# ============================================================================
func _load_glb_scene(res_path: String) -> Node3D:
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed:
			var inst := packed.instantiate()
			if inst is Node3D:
				return inst as Node3D
	if FileAccess.file_exists(res_path):
		var gltf := GLTFDocument.new()
		var state := GLTFState.new()
		var abs_path := ProjectSettings.globalize_path(res_path)
		if gltf.append_from_file(abs_path, state) == OK:
			var gen := gltf.generate_scene(state)
			if gen is Node3D:
				return gen as Node3D
	return null


func _apply_mat_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for ch in node.get_children():
		_apply_mat_recursive(ch, mat)


func _attach_outline_to_surfaces(node: Node, outline_mat: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var base_mat := mi.get_active_material(si)
				if base_mat != null:
					var m_copy := base_mat.duplicate() as Material
					m_copy.next_pass = outline_mat
					mi.set_surface_override_material(si, m_copy)
	for ch in node.get_children():
		_attach_outline_to_surfaces(ch, outline_mat)


func _find_anim_player_recursive(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var found := _find_anim_player_recursive(ch)
		if found != null:
			return found
	return null


func _build_splash_screen() -> void:
	splash_control = Control.new()
	splash_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	splash_control.theme = game_theme
	ui_layer.add_child(splash_control)

	# Universal portable minimalistic Fujira Studios intro (isolated SubViewport, zero animals)
	splash_intro_node = FujiraStudioIntroScript.new()
	splash_intro_node.set("skippable", true)
	splash_intro_node.connect("intro_finished", func():
		if current_screen == ScreenState.SPLASH and not splash_skipped:
			splash_skipped = true
			_switch_to(ScreenState.MAIN_MENU)
	)
	splash_control.add_child(splash_intro_node)
	var master_pct_boot := clampi(int(game_options.get("master_volume", 100)), 0, 100)
	splash_intro_node.call("set_audio_volume_db", _calc_vol_db(-3.5, master_pct_boot))

# ============================================================================
# 2. HLAVNÉ MENU "LIALO" (Čierne pozadie + Vylepšená Solitaire Kartová Animácia)
# ============================================================================
func _mount_dev_build_badge() -> void:
	var show_badge := OS.has_feature("editor") or ("--show-build-id" in OS.get_cmdline_args()) or ("--show-build-id" in OS.get_cmdline_user_args())
	if not show_badge or not is_instance_valid(ui_layer):
		return
	var lbl := Label.new()
	lbl.name = "DevBuildIdentityBadge"
	lbl.text = BuildIdentity.format_banner(Catalog.is_dev_unlock_all_campaigns_enabled())
	lbl.anchor_left = 1.0
	lbl.anchor_right = 1.0
	lbl.anchor_top = 1.0
	lbl.anchor_bottom = 1.0
	lbl.offset_left = -620.0
	lbl.offset_right = -14.0
	lbl.offset_top = -24.0
	lbl.offset_bottom = -4.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.56, 0.62))
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = 95
	ui_layer.add_child(lbl)


func _build_main_menu() -> void:
	menu_control = Control.new()
	menu_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_control.theme = game_theme
	ui_layer.add_child(menu_control)

	# Abstraktní temné obsidiánovo-zlaté pozadí (žádná krčma ani fyzická scéna — hlavním prvkem jsou létající karty!)
	lobby_tavern_bg_rect = ColorRect.new()
	lobby_tavern_bg_rect.name = "LobbyAbstractBackdrop"
	lobby_tavern_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	lobby_tavern_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_tavern_bg_mat = ShaderMaterial.new()
	lobby_tavern_bg_mat.shader = LOBBY_ABSTRACT_BG_SHADER
	lobby_tavern_bg_mat.set_shader_parameter("aspect_ratio", 1.7778)
	lobby_tavern_bg_mat.set_shader_parameter("intro_prog", 1.0)
	lobby_tavern_bg_mat.set_shader_parameter("reduced_motion", 1.0 if UiMotion.is_reduced_motion() else 0.0)
	lobby_tavern_bg_rect.material = lobby_tavern_bg_mat
	menu_control.add_child(lobby_tavern_bg_rect)

	lobby_sun_rect = ColorRect.new()
	lobby_sun_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	lobby_sun_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_sun_rect.modulate = Color(1.0, 1.0, 1.0, 0.62)
	lobby_sun_mat = ShaderMaterial.new()
	lobby_sun_mat.shader = LOBBY_SUN_SHADER
	lobby_sun_mat.set_shader_parameter("sun_center_uv", Vector2(0.5, 0.255))
	lobby_sun_mat.set_shader_parameter("sun_prog", 1.0)
	lobby_sun_mat.set_shader_parameter("aspect_ratio", 1.778)
	lobby_sun_rect.material = lobby_sun_mat
	menu_control.add_child(lobby_sun_rect)

	lobby_sun_canvas = Control.new()
	lobby_sun_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	lobby_sun_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_sun_canvas.draw.connect(_draw_lobby_sun_backdrop)
	menu_control.add_child(lobby_sun_canvas)

	# Striedajúce sa epické kartové animácie (vrátane úvodného prsknutia a poskočenia kariet!)
	lobby_fx_canvas = Control.new()
	lobby_fx_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	lobby_fx_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_fx_canvas.draw.connect(_draw_lobby_card_showcase)
	menu_control.add_child(lobby_fx_canvas)

	lobby_dark_veil = ColorRect.new()
	lobby_dark_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	lobby_dark_veil.color = Color(0.015, 0.02, 0.02, 0.0)
	lobby_dark_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_control.add_child(lobby_dark_veil)

	# Jemný tmavý stredový závoj za titulkom a tlačidlami pre maximálnu čitateľnosť
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_control.add_child(center)

	var main_vbox := VBoxContainer.new()
	main_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	main_vbox.add_theme_constant_override("separation", 22)
	center.add_child(main_vbox)

	# Väčší ručne kreslený nápis LIALO oddelený od kariet vrstvenou žiarou a animáciou
	var logo_box := VBoxContainer.new()
	logo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_box.add_theme_constant_override("separation", 4)
	main_vbox.add_child(logo_box)

	var title_tex := Toon.tex("res://assets/lobby/title_lialo.png")
	if title_tex:
		var logo_holder := Control.new()
		logo_holder.custom_minimum_size = Vector2(810, 204)
		logo_holder.pivot_offset = Vector2(405, 102)

		logo_aura_canvas = Control.new()
		logo_aura_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
		logo_aura_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_aura_canvas.draw.connect(func():
			if not is_instance_valid(logo_aura_canvas):
				return
			var sz := logo_aura_canvas.size
			var c := sz * 0.5
			var lt := Time.get_ticks_msec() * 0.001
			# Mäkká vrstvená zamatová clona + zlatistá aureola na plynulé oddelenie nápisu od krčmy bez ostrého kruhu
			logo_aura_canvas.draw_circle(c, 285.0, Color(0.02, 0.03, 0.03, 0.14))
			logo_aura_canvas.draw_circle(c, 240.0, Color(0.02, 0.03, 0.03, 0.18))
			logo_aura_canvas.draw_circle(c, 195.0, Color(0.02, 0.03, 0.03, 0.22))
			logo_aura_canvas.draw_circle(c, 160.0 + sin(lt * 1.8) * 10.0, Color(0.95, 0.72, 0.24, 0.08 + sin(lt * 2.2) * 0.025))
			logo_aura_canvas.draw_arc(c, 198.0, lt * 0.35, lt * 0.35 + PI * 0.65, 28, Color(0.96, 0.80, 0.36, 0.24), 2.0)
			logo_aura_canvas.draw_arc(c, 198.0, lt * 0.35 + PI, lt * 0.35 + PI * 1.65, 28, Color(0.28, 0.84, 0.72, 0.22), 2.0)
			for i in range(14):
				var ph := float(i) * 0.91
				var ang := lt * (0.28 + float(i % 3) * 0.08) + ph
				var rx := 315.0 + sin(lt * 1.3 + ph) * 32.0
				var ry := 76.0 + cos(lt * 1.7 + ph) * 14.0
				var sp := c + Vector2(cos(ang) * rx, sin(ang) * ry)
				var al := 0.25 + 0.45 * absf(sin(lt * 2.6 + ph))
				var col := Color(1.0, 0.86, 0.42, al) if i % 2 == 0 else Color(0.42, 0.92, 0.80, al)
				logo_aura_canvas.draw_circle(sp, 2.4 + sin(lt * 3.0 + ph) * 1.0, col)
		)
		logo_holder.add_child(logo_aura_canvas)

		var shadow_img := TextureRect.new()
		shadow_img.name = "LogoShadow"
		shadow_img.texture = title_tex
		shadow_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		shadow_img.offset_left = 5
		shadow_img.offset_top = 10
		shadow_img.offset_right = 5
		shadow_img.offset_bottom = 10
		shadow_img.modulate = Color(0.01, 0.02, 0.02, 0.86)
		shadow_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shadow_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shadow_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_holder.add_child(shadow_img)

		var title_img := TextureRect.new()
		title_img.name = "LogoTitle"
		title_img.texture = title_tex
		title_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		title_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		title_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		title_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_holder.add_child(title_img)

		logo_box.add_child(logo_holder)
		title_logo_node = logo_holder
	else:
		var main_title := Label.new()
		main_title.text = "L I A L O"
		main_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		main_title.add_theme_font_override("font", _get_font(true))
		main_title.add_theme_font_size_override("font_size", 88)
		main_title.add_theme_color_override("font_color", Color(0.96, 0.74, 0.26))
		logo_box.add_child(main_title)
		title_logo_node = main_title

	var tagline := Label.new()
	tagline.text = "FUJIRA STUDIOS"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_override("font", _get_font(true))
	tagline.add_theme_font_size_override("font_size", 20)
	tagline.add_theme_color_override("font_color", Color(0.94, 0.82, 0.52, 0.96))
	tagline.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.04, 0.96))
	tagline.add_theme_constant_override("outline_size", 5)
	logo_box.add_child(tagline)
	title_tagline_node = tagline

	# Pyramída drevených tlačidiel bez podtitulov: veľká CAMPAIGN hore + 3 menšie pod ňou
	signs_box = VBoxContainer.new()
	signs_box.alignment = BoxContainer.ALIGNMENT_CENTER
	signs_box.add_theme_constant_override("separation", 18)
	main_vbox.add_child(signs_box)

	# Top-right HUD audio pill removed in v0.5.1 (detailed audio controls live in Options menu)

	lobby_options_btn = Button.new()
	lobby_options_btn.name = "LobbyOptionsIconBtn"
	lobby_options_btn.text = ""
	lobby_options_btn.tooltip_text = _tr("OPTIONS", "NASTAVENÍ")
	lobby_options_btn.focus_mode = Control.FOCUS_NONE
	lobby_options_btn.anchor_left = 0.0
	lobby_options_btn.anchor_top = 0.0
	lobby_options_btn.offset_left = LOBBY_CORNER_INSET
	lobby_options_btn.offset_top = LOBBY_CORNER_INSET
	lobby_options_btn.offset_right = LOBBY_CORNER_INSET + 46
	lobby_options_btn.offset_bottom = LOBBY_CORNER_INSET + 46
	var opt_gear_ic := LialoIcons.make_icon_rect("gear", 22, Color(0.98, 0.88, 0.56))
	opt_gear_ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	opt_gear_ic.offset_left = -11; opt_gear_ic.offset_top = -11
	opt_gear_ic.offset_right = 11; opt_gear_ic.offset_bottom = 11
	opt_gear_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_options_btn.add_child(opt_gear_ic)
	var opt_sb := LialoTheme.make_panel_style(Color(0.09, 0.072, 0.052, 0.90), LialoTheme.BORDER_GOLD_BRIGHT, 2, 23, 0, 0)
	opt_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	opt_sb.shadow_size = 7
	opt_sb.shadow_offset = Vector2(0, 3)
	var opt_hover := opt_sb.duplicate() as StyleBoxFlat
	opt_hover.bg_color = Color(0.18, 0.135, 0.085, 0.96)
	opt_hover.border_color = Color(1.0, 0.90, 0.50, 1.0)
	lobby_options_btn.add_theme_stylebox_override("normal", opt_sb)
	lobby_options_btn.add_theme_stylebox_override("hover", opt_hover)
	lobby_options_btn.add_theme_stylebox_override("pressed", opt_hover)
	lobby_options_btn.add_theme_stylebox_override("focus", opt_hover)
	lobby_options_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_open_options_modal()
	)
	UiMotion.attach_hover_lift(lobby_options_btn)
	menu_control.add_child(lobby_options_btn)

	lobby_quit_btn = Button.new()
	lobby_quit_btn.name = "LobbyQuitBtn"
	lobby_quit_btn.text = _tr("QUIT GAME", "UKONČIT HRU")
	LialoIcons.apply_button_icon(lobby_quit_btn, "cross", 14)
	lobby_quit_btn.anchor_left = 1.0
	lobby_quit_btn.anchor_right = 1.0
	lobby_quit_btn.anchor_top = 1.0
	lobby_quit_btn.anchor_bottom = 1.0
	lobby_quit_btn.offset_left = -(LOBBY_CORNER_INSET + 170)
	lobby_quit_btn.offset_top = -(LOBBY_CORNER_INSET + 40)
	lobby_quit_btn.offset_right = -LOBBY_CORNER_INSET
	lobby_quit_btn.offset_bottom = -LOBBY_CORNER_INSET
	LialoTheme.apply_button(lobby_quit_btn, Color(0.68, 0.34, 0.28), false, 14, 8)
	lobby_quit_btn.pressed.connect(func():
		_play_sfx("ui_click")
		get_tree().quit()
	)
	menu_control.add_child(lobby_quit_btn)

	if MpConfig.is_test_mp_available():
		var mp_dev := MpDevEntry.new()
		mp_dev.name = "MpDevEntry"
		mp_entry = mp_dev
		add_child(mp_dev)
		mp_dev.attach(self, menu_control)

	lobby_legal_footer = Label.new()
	lobby_legal_footer.text = _tr("© 2026 Fujira Studios. All Rights Reserved.  •  LIALO", "© 2026 Fujira Studios. Všechna práva vyhrazena. • LIALO")
	lobby_legal_footer.anchor_left = 0.0
	lobby_legal_footer.anchor_top = 1.0
	lobby_legal_footer.anchor_bottom = 1.0
	lobby_legal_footer.offset_left = LOBBY_CORNER_INSET
	lobby_legal_footer.offset_top = -(LOBBY_CORNER_INSET + 22)
	lobby_legal_footer.offset_right = 400
	lobby_legal_footer.offset_bottom = -LOBBY_CORNER_INSET
	lobby_legal_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_legal_footer.add_theme_font_override("font", _get_font(false))
	lobby_legal_footer.add_theme_font_size_override("font_size", 12)
	lobby_legal_footer.add_theme_color_override("font_color", Color(0.86, 0.78, 0.62, 0.78))
	lobby_legal_footer.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.90))
	lobby_legal_footer.add_theme_constant_override("outline_size", 4)
	menu_control.add_child(lobby_legal_footer)

	lobby_choreographer = LobbyChoreoScript.new()
	# Bottom-left manual background button removed in v0.5.1 — LobbyCardChoreographer auto-rotates automatically

	lobby_story_dev_btn = Button.new()
	lobby_story_dev_btn.text = "DEV 2: LORE [F10]"
	LialoIcons.apply_button_icon(lobby_story_dev_btn, "scroll", 14)
	lobby_story_dev_btn.anchor_left = 1.0
	lobby_story_dev_btn.anchor_right = 1.0
	lobby_story_dev_btn.anchor_top = 1.0
	lobby_story_dev_btn.anchor_bottom = 1.0
	lobby_story_dev_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	lobby_story_dev_btn.offset_left = -(LOBBY_CORNER_INSET + 176)
	lobby_story_dev_btn.offset_top = -(LOBBY_CORNER_INSET + 118)
	lobby_story_dev_btn.offset_right = -LOBBY_CORNER_INSET
	lobby_story_dev_btn.offset_bottom = -(LOBBY_CORNER_INSET + 86)
	lobby_story_dev_btn.add_theme_font_size_override("font_size", 12)
	lobby_story_dev_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	lobby_story_dev_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.16, 0.08, 0.06, 0.90), Color(0.86, 0.58, 0.24, 0.88), 2))
	lobby_story_dev_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_open_story_dev_tool()
	)
	lobby_story_dev_btn.visible = Catalog.is_dev_tools_enabled()
	menu_control.add_child(lobby_story_dev_btn)

	lobby_dev_btn = Button.new()
	lobby_dev_btn.text = "DEV"
	LialoIcons.apply_button_icon(lobby_dev_btn, "gear", 14)
	lobby_dev_btn.anchor_left = 1.0
	lobby_dev_btn.anchor_right = 1.0
	lobby_dev_btn.anchor_top = 1.0
	lobby_dev_btn.anchor_bottom = 1.0
	lobby_dev_btn.offset_left = -(LOBBY_CORNER_INSET + 76)
	lobby_dev_btn.offset_top = -(LOBBY_CORNER_INSET + 80)
	lobby_dev_btn.offset_right = -LOBBY_CORNER_INSET
	lobby_dev_btn.offset_bottom = -(LOBBY_CORNER_INSET + 48)
	lobby_dev_btn.add_theme_font_size_override("font_size", 12)
	lobby_dev_btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.10, 0.08, 0.07, 0.85), Color(0.54, 0.42, 0.22, 0.75), 2))
	lobby_dev_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_open_dev_inspector()
	)
	lobby_dev_btn.visible = Catalog.is_dev_tools_enabled()
	menu_control.add_child(lobby_dev_btn)

	lobby_alpha_lbl = Label.new()
	lobby_alpha_lbl.name = "AlphaWatermarkLabel"
	lobby_alpha_lbl.anchor_left = 0.5
	lobby_alpha_lbl.anchor_top = 1.0
	lobby_alpha_lbl.anchor_right = 0.5
	lobby_alpha_lbl.anchor_bottom = 1.0
	lobby_alpha_lbl.offset_left = -220
	lobby_alpha_lbl.offset_top = -(LOBBY_CORNER_INSET + 22)
	lobby_alpha_lbl.offset_right = 220
	lobby_alpha_lbl.offset_bottom = -LOBBY_CORNER_INSET
	lobby_alpha_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_alpha_lbl.text = "LIALO • %s • [F12] %s" % [Catalog.ALPHA_VERSION, _tr("Report Bug", "Nahlásit chybu")]
	lobby_alpha_lbl.add_theme_font_override("font", LialoTheme.body_font())
	lobby_alpha_lbl.add_theme_font_size_override("font_size", 12)
	lobby_alpha_lbl.add_theme_color_override("font_color", Color(0.82, 0.75, 0.60, 0.72))
	lobby_alpha_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_control.add_child(lobby_alpha_lbl)

	_build_deck_selector_modal()
	_build_options_modal()
	_populate_menu_signs()

func _tr_ui(en_txt: String, cs_txt: String) -> String:
	return Catalog.tr_loc(str(game_options.get("language", "en")), en_txt, cs_txt)

func _tr(en_txt: String, cs_txt: String) -> String:
	return _tr_ui(en_txt, cs_txt)

func _build_deck_selector_modal() -> void:
	arsenal_layer = CanvasLayer.new()
	arsenal_layer.layer = 11
	add_child(arsenal_layer)

	arsenal_forge_bg = ArsenalForgeBg.new()
	arsenal_forge_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	arsenal_forge_bg.visible = false
	arsenal_layer.add_child(arsenal_forge_bg)

	deck_modal = PanelContainer.new()
	deck_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	deck_modal.offset_left = 0
	deck_modal.offset_top = 0
	deck_modal.offset_right = 0
	deck_modal.offset_bottom = 0
	deck_modal.visible = false
	deck_modal.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.032, 0.024, 0.020, 0.72), LialoTheme.BORDER_GOLD, 3, 0, 40, 26))
	arsenal_layer.add_child(deck_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	deck_modal.add_child(vbox)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 14)
	vbox.add_child(top_hb)

	collection_title_lbl = Label.new()
	collection_title_lbl.text = "ARSENAL & CARD COLLECTION"
	collection_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	collection_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collection_title_lbl.add_theme_font_override("font", _get_font(true))
	collection_title_lbl.add_theme_font_size_override("font_size", 28)
	collection_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.38))
	top_hb.add_child(collection_title_lbl)

	collection_stats_lbl = Label.new()
	collection_stats_lbl.text = "25 / 48 Unlocked"
	collection_stats_lbl.add_theme_font_override("font", _get_font(true))
	collection_stats_lbl.add_theme_font_size_override("font_size", 16)
	collection_stats_lbl.add_theme_color_override("font_color", Color(0.64, 0.78, 0.58))
	top_hb.add_child(collection_stats_lbl)

	collection_flip_btn = Button.new()
	collection_flip_btn.text = _tr("Turn Back", "Otočit zpět") if collection_flip_all else _tr("Flip All", "Otočit vše")
	collection_flip_btn.custom_minimum_size = Vector2(146, 40)
	LialoTheme.apply_button(collection_flip_btn, LialoTheme.BORDER_GOLD, false, 14, 8)
	collection_flip_btn.pressed.connect(func():
		_play_sfx("card_shuffle")
		collection_flip_all = not collection_flip_all
		collection_flip_btn.text = _tr("Turn Back", "Otočit zpět") if collection_flip_all else _tr("Flip All", "Otočit vše")
		_rebuild_collection_view()
	)
	top_hb.add_child(collection_flip_btn)

	collection_close_btn = Button.new()
	collection_close_btn.text = _tr("Close [ESC]", "Zavřít [ESC]")
	LialoIcons.apply_button_icon(collection_close_btn, "cross", 16)
	collection_close_btn.custom_minimum_size = Vector2(144, 40)
	LialoTheme.apply_button(collection_close_btn, Color(0.66, 0.34, 0.28), false, 14, 8)
	collection_close_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_close_animated_modal(deck_modal)
		if current_screen == ScreenState.REGION_MAP and not active_region_era_id.is_empty():
			_update_map_synergy_pill(active_region_era_id, str(game_options.get("language", "en")))
	)
	top_hb.add_child(collection_close_btn)

	var tab_hb := HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 12)
	vbox.add_child(tab_hb)
	collection_tab_btns.clear()
	var t_arr: Array[String] = [
		"Classic Cards (32)",
		"Power Cards (%d)" % Catalog.POWER_CARDS.size(),
		"Choose Deck (5)",
		"Relics (8) & Blades",
		"Deck Builder & Grand Seal",
	]
	var t_icons: Array[String] = ["cards", "bolt", "cards", "relic", "seal"]
	for ti in range(t_arr.size()):
		var t_txt: String = t_arr[ti]
		var tb := Button.new()
		tb.text = t_txt
		LialoIcons.apply_button_icon(tb, t_icons[ti], 16)
		tb.custom_minimum_size = Vector2(182, 42)
		tb.pressed.connect(func():
			_play_sfx("ui_click")
			collection_tab_idx = ti
			_rebuild_collection_view()
		)
		tab_hb.add_child(tb)
		collection_tab_btns.append(tb)

	collection_scroll = ScrollContainer.new()
	collection_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	collection_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(collection_scroll)

	var scroll_inner := VBoxContainer.new()
	scroll_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_inner.add_theme_constant_override("separation", 18)
	collection_scroll.add_child(scroll_inner)

	var deck_center := CenterContainer.new()
	deck_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_inner.add_child(deck_center)

	collection_decks_box = VBoxContainer.new()
	collection_decks_box.custom_minimum_size = Vector2(1180, 0)
	collection_decks_box.add_theme_constant_override("separation", 10)
	collection_decks_box.visible = true
	deck_center.add_child(collection_decks_box)

	var grid_center := CenterContainer.new()
	grid_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_inner.add_child(grid_center)

	collection_grid = GridContainer.new()
	collection_grid.columns = 4
	collection_grid.add_theme_constant_override("h_separation", 22)
	collection_grid.add_theme_constant_override("v_separation", 22)
	grid_center.add_child(collection_grid)

	var blade_center := CenterContainer.new()
	blade_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_inner.add_child(blade_center)

	collection_blades_box = VBoxContainer.new()
	collection_blades_box.custom_minimum_size = Vector2(1160, 0)
	collection_blades_box.add_theme_constant_override("separation", 14)
	collection_blades_box.visible = false
	blade_center.add_child(collection_blades_box)

	collection_deck_builder = DeckBuilderPanelScript.new()
	collection_deck_builder.visible = false
	collection_deck_builder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collection_deck_builder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	collection_deck_builder.sfx_requested.connect(func(sn: String): _play_sfx(sn))
	collection_deck_builder.explain_card_requested.connect(_on_deck_builder_explain_card)
	collection_deck_builder.deck_changed.connect(func(_p: Dictionary):
		_refresh_map_roguelite_hud()
		_populate_menu_signs()
	)
	collection_deck_builder.tutorial_completed.connect(func():
		Catalog.mark_deck_builder_tutorial_done(run_profile)
		var rw4 := TutorialDirector.mark_lesson_completed(run_profile, "TUT_4_FIRST_DECK")
		Catalog.save_profile(run_profile)
		if rw4 > 0:
			_show_alpha_toast((_tr("Deck Mastery Complete! +%dg Florins", "Mistrovství balíčku! +%dg zlaťáků") % rw4))
	)
	if collection_deck_builder.has_signal("close_requested"):
		collection_deck_builder.connect("close_requested", func():
			_play_sfx("ui_click")
			_close_animated_modal(deck_modal)
		)
	if collection_deck_builder.has_signal("open_collection_requested"):
		collection_deck_builder.connect("open_collection_requested", func():
			_play_sfx("ui_click")
			_open_collection_modal(0)
		)
	if collection_deck_builder.has_signal("practice_duel_requested"):
		collection_deck_builder.connect("practice_duel_requested", func():
			_play_sfx("ui_click")
			_close_animated_modal(deck_modal)
			_launch_tutorial_lesson("PRACTICE_DUEL", true)
		)
	scroll_inner.add_child(collection_deck_builder)

	# Dedicated Card Inspection Detail Modal (opens over full-screen Arsenal)
	collection_detail_modal = PanelContainer.new()
	collection_detail_modal.set_anchors_preset(Control.PRESET_CENTER)
	collection_detail_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	collection_detail_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	collection_detail_modal.offset_left = -360
	collection_detail_modal.offset_top = -235
	collection_detail_modal.offset_right = 360
	collection_detail_modal.offset_bottom = 235
	collection_detail_modal.z_index = 90
	collection_detail_modal.visible = false
	collection_detail_modal.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.05, 0.04, 0.055, 0.99), Color(0.98, 0.80, 0.36)))
	arsenal_layer.add_child(collection_detail_modal)

	var d_hb := HBoxContainer.new()
	d_hb.add_theme_constant_override("separation", 20)
	collection_detail_modal.add_child(d_hb)

	var art_frame := PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(218, 326)
	art_frame.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.08, 0.06, 0.05), Color(0.84, 0.64, 0.28)))
	d_hb.add_child(art_frame)

	col_det_art = TextureRect.new()
	col_det_art.custom_minimum_size = Vector2(204, 310)
	col_det_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	col_det_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_frame.add_child(col_det_art)

	var det_custom_art := Control.new()
	det_custom_art.name = "DetailCustomArt"
	det_custom_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	det_custom_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	det_custom_art.visible = false
	det_custom_art.draw.connect(func():
		var e_meta: Variant = det_custom_art.get_meta("entry", {})
		if e_meta is Dictionary and not (e_meta as Dictionary).is_empty():
			_draw_custom_arsenal_illustration(det_custom_art, e_meta as Dictionary, true)
	)
	art_frame.add_child(det_custom_art)

	var det_pts_overlay := Control.new()
	det_pts_overlay.name = "DetailPowerPtsOverlay"
	det_pts_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	det_pts_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	det_pts_overlay.visible = false
	det_pts_overlay.draw.connect(func():
		var pt_s := str(det_pts_overlay.get_meta("pts_txt", ""))
		if pt_s != "" and is_instance_valid(col_det_art) and col_det_art.texture != null:
			_draw_power_card_banner_overlay(det_pts_overlay, "", pt_s, col_det_art.texture, col_det_art)
	)
	art_frame.add_child(det_pts_overlay)

	var d_info := VBoxContainer.new()
	d_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_info.add_theme_constant_override("separation", 10)
	d_hb.add_child(d_info)

	col_det_title = Label.new()
	col_det_title.add_theme_font_override("font", _get_font(true))
	col_det_title.add_theme_font_size_override("font_size", 24)
	col_det_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	d_info.add_child(col_det_title)

	col_det_sub = Label.new()
	col_det_sub.add_theme_font_size_override("font_size", 17)
	col_det_sub.add_theme_color_override("font_color", Color(0.60, 0.90, 0.98))
	d_info.add_child(col_det_sub)

	col_det_badge = Label.new()
	col_det_badge.add_theme_font_size_override("font_size", 16)
	d_info.add_child(col_det_badge)

	col_det_desc = Label.new()
	col_det_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_det_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_det_desc.add_theme_font_size_override("font_size", 18)
	col_det_desc.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	d_info.add_child(col_det_desc)

	var det_btn_row := HBoxContainer.new()
	det_btn_row.add_theme_constant_override("separation", 10)
	d_info.add_child(det_btn_row)

	_explain_back_btn = Button.new()
	_explain_back_btn.text = _tr("← Back to Deck Builder", "← Zpět do Tvorby balíčku")
	_explain_back_btn.custom_minimum_size = Vector2(210, 42)
	_explain_back_btn.add_theme_font_size_override("font_size", 15)
	_explain_back_btn.visible = false
	_explain_back_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_explain_return_to_builder = false
		_close_animated_modal(collection_detail_modal)
		collection_tab_idx = 4
		_rebuild_collection_view()
	)
	det_btn_row.add_child(_explain_back_btn)

	collection_det_close_btn = Button.new()
	collection_det_close_btn.text = _tr("Close Card", "Zavřít kartu")
	collection_det_close_btn.custom_minimum_size = Vector2(150, 42)
	collection_det_close_btn.add_theme_font_size_override("font_size", 16)
	collection_det_close_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_explain_return_to_builder = false
		_close_animated_modal(collection_detail_modal)
	)
	det_btn_row.add_child(collection_det_close_btn)

func _clear_active_collection_hover() -> void:
	if _active_collection_hover_reset.is_valid():
		_active_collection_hover_reset.call()
	_active_collection_hover_slot = null
	_active_collection_hover_reset = Callable()

func _maybe_launch_pending_deck_builder_tutorial() -> void:
	if not _pending_deck_builder_tutorial:
		return
	if Catalog.is_deck_builder_tutorial_done(run_profile):
		_pending_deck_builder_tutorial = false
		return
	_pending_deck_builder_tutorial = false
	_open_collection_modal(4)
	if is_instance_valid(collection_deck_builder):
		collection_deck_builder.start_interactive_tutorial(str(game_options.get("language", "en")))


func _ensure_tutorial_academy_modal() -> TutorialAcademyModalScript:
	if not is_instance_valid(_tutorial_academy_modal):
		_tutorial_academy_modal = TutorialAcademyModalScript.new()
		_tutorial_academy_modal.lesson_selected.connect(func(lesson_id: String):
			_play_sfx("ui_click")
			_pending_campaign_after_academy = false
			_launch_tutorial_lesson(lesson_id, false)
		)
		_tutorial_academy_modal.skip_tutorials_requested.connect(func():
			_play_sfx("ui_click")
			run_profile["tutorial_skipped_by_user"] = true
			first_battle_tutorial_done = true
			Catalog.save_profile(run_profile)
			if _pending_campaign_after_academy:
				_pending_campaign_after_academy = false
				start_campaign_entry_flow()
		)
		_tutorial_academy_modal.closed.connect(func():
			_pending_campaign_after_academy = false
		)
		ui_layer.add_child(_tutorial_academy_modal)
	return _tutorial_academy_modal


func _open_tutorial_academy(from_campaign_prompt: bool = false) -> void:
	trigger_idle_prewarm_now()
	_pending_campaign_after_academy = from_campaign_prompt
	var am := _ensure_tutorial_academy_modal()
	am.open_academy(run_profile, str(game_options.get("language", "en")), from_campaign_prompt)


func _launch_tutorial_lesson(lesson_id: String, from_deck_builder: bool = false) -> void:
	_return_to_deck_builder_after_practice = from_deck_builder and (lesson_id == "PRACTICE_DUEL")
	if lesson_id == "TUT_4_FIRST_DECK":
		_open_deck_wizard_modal(true)
		return
	var era: Dictionary = ERAS_DATA[0]
	var is_tut := (lesson_id != "PRACTICE_DUEL")
	var loadout: Dictionary = {}
	if not is_tut:
		var lang_p := str(game_options.get("language", "en"))
		var prac_rel_clean: Array = []
		for ar_raw in run_profile.get("active_relics", []):
			var rid := str(ar_raw)
			if not (rid in Catalog.ARCHIVED_RELIC_IDS) and not Catalog.is_relic_hidden(rid) and not Catalog.get_relic(rid).is_empty():
				prac_rel_clean.append(rid)
		loadout = {
			"custom_cards": run_profile.get("custom_cards", []).duplicate(),
			"active_relics": prac_rel_clean,
			"broken_relics": [],
			"table_relics": [],
			"card_editions": run_profile.get("card_editions", {}).duplicate(),
			"card_infusions": run_profile.get("card_infusions", {}).duplicate(),
			"removed_cards": run_profile.get("removed_cards", []).duplicate(),
			"added_cards": run_profile.get("added_cards", []).duplicate(),
			"suit_overrides": run_profile.get("suit_overrides", {}).duplicate(),
			"relic_scales": run_profile.get("relic_scales", {}).duplicate(),
			"equipped_sword": str(run_profile.get("equipped_sword", "SWORD_IRON")),
			"player_gold": int(run_profile.get("gold", 0)),
			"target_score": 45,
			"language": lang_p,
			"profile": run_profile,
			"stage_data": {
				"stage_idx": 0,
				"stage_name": "Practice Duel — Theodoric",
				"stage_name_cs": "Cvičný duel — Theodorik",
				"boss_mod": "",
				"boss_desc": "",
				"encounter_rule": "",
				"npc_personality": "",
				"objective_type": "SCORE_RACE",
				"gold": 0,
			},
		}
	loadout["tutorial_lesson_id"] = lesson_id
	loadout["game_mode"] = "GAME_MODE_TUTORIAL" if is_tut else "GAME_MODE_PRACTICE"
	var meta := TutorialDirector.get_lesson_meta(lesson_id, str(game_options.get("language", "en")))
	var title := str(meta.get("title", _tr("TRAINING DUEL", "VÝCVIKOVÝ SOUBOJ"))).to_upper()
	_launch_battle_async(title, "antika", 0, "theodoric", func() -> void:
		battle_3d.start_3d_battle(era, PLAYER_DECKS[selected_deck_idx], is_tut, loadout)
	, ScreenState.MAIN_MENU)


func _open_collection_modal(tab: int = 0) -> void:
	_clear_active_collection_hover()
	collection_tab_idx = tab
	_rebuild_collection_view()
	_open_animated_modal(deck_modal)


func _open_deck_wizard_modal(start_lesson4: bool = false) -> void:
	var lang := str(game_options.get("language", "en"))
	if not is_instance_valid(_deck_wizard_modal):
		var parent_layer: Node = deck_modal.get_parent() if is_instance_valid(deck_modal) else self
		_deck_wizard_modal = PanelContainer.new()
		_deck_wizard_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
		_deck_wizard_modal.anchor_left = 0.03
		_deck_wizard_modal.anchor_right = 0.97
		_deck_wizard_modal.anchor_top = 0.03
		_deck_wizard_modal.anchor_bottom = 0.97
		_deck_wizard_modal.visible = false
		_deck_wizard_modal.mouse_filter = Control.MOUSE_FILTER_STOP
		_deck_wizard_modal.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.055, 0.042, 0.030, 0.98), LialoTheme.BORDER_GOLD, 3, 14, 14, 14))
		parent_layer.add_child(_deck_wizard_modal)

		_deck_wizard_panel = DeckBuilderPanel.new()
		_deck_wizard_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_deck_wizard_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_deck_wizard_panel.sfx_requested.connect(func(sn: String): _play_sfx(sn))
		_deck_wizard_panel.deck_changed.connect(func(updated_prof: Dictionary):
			run_profile = updated_prof
			Catalog.save_profile(run_profile)
			_refresh_map_roguelite_hud()
		)
		_deck_wizard_panel.close_requested.connect(func():
			_play_sfx("ui_click")
			_close_animated_modal(_deck_wizard_modal)
		)
		_deck_wizard_panel.open_collection_requested.connect(func():
			_play_sfx("ui_click")
			_close_animated_modal(_deck_wizard_modal)
			_open_collection_modal(0)
		)
		_deck_wizard_panel.practice_duel_requested.connect(func():
			_play_sfx("ui_click")
			_close_animated_modal(_deck_wizard_modal)
			_launch_tutorial_lesson("PRACTICE_DUEL", true)
		)
		_deck_wizard_panel.tutorial_completed.connect(func():
			var rw4 := TutorialDirector.mark_lesson_completed(run_profile, "TUT_4_FIRST_DECK")
			if rw4 > 0:
				Catalog.save_profile(run_profile)
		)
		_deck_wizard_modal.add_child(_deck_wizard_panel)

	if is_instance_valid(_deck_wizard_panel):
		_deck_wizard_panel.setup_builder(run_profile, lang, card_face_cache, false)
		if start_lesson4:
			_deck_wizard_panel.start_guided_lesson_4(lang)
	_open_animated_modal(_deck_wizard_modal)
	_deck_wizard_modal.move_to_front()

func _draw_locked_chains_overlay(ctrl: Control, caption: String) -> void:
	var sz := ctrl.size
	if sz.x < 16.0 or sz.y < 16.0:
		return
	# Dark sepia-bronze veil + sleek engraved lock crest on locked collection cards
	ctrl.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.04, 0.03, 0.025, 0.62))
	var bronze_dark := Color(0.14, 0.11, 0.08, 0.95)
	var bronze_mid := Color(0.46, 0.37, 0.24, 0.90)
	var brass_hi := Color(0.76, 0.62, 0.34, 0.90)

	# Crisp thin antique bronze diagonal chains across the locked card
	for pair in [
		[Vector2(14, 18), Vector2(sz.x - 14, sz.y - 18)],
		[Vector2(sz.x - 14, 18), Vector2(14, sz.y - 18)],
	]:
		var p0: Vector2 = pair[0]
		var p1: Vector2 = pair[1]
		ctrl.draw_line(p0 + Vector2(1, 2), p1 + Vector2(1, 2), Color(0, 0, 0, 0.45), 3.6, true)
		ctrl.draw_line(p0, p1, bronze_dark, 2.8, true)
		ctrl.draw_line(p0, p1, bronze_mid, 1.4, true)

	# Compact circular antique-brass lock medallion in center
	var c := sz * 0.5
	ctrl.draw_arc(c + Vector2(0, -10), 9.0, PI, TAU, 20, brass_hi, 3.2, true)
	ctrl.draw_circle(c + Vector2(0, 4), 17.0, Color(0, 0, 0, 0.55))
	ctrl.draw_circle(c + Vector2(0, 3), 16.0, bronze_dark)
	ctrl.draw_arc(c + Vector2(0, 3), 15.0, 0.0, TAU, 28, brass_hi, 2.0, true)
	ctrl.draw_circle(c + Vector2(0, 1), 3.2, brass_hi)
	ctrl.draw_line(c + Vector2(0, 1), c + Vector2(0, 10), brass_hi, 2.6, true)

	if caption != "":
		var df := _get_font(true)
		var pill_r := Rect2(12, sz.y - 34, sz.x - 24, 22)
		ctrl.draw_rect(pill_r, Color(0.06, 0.045, 0.035, 0.94))
		ctrl.draw_rect(pill_r, bronze_mid, false, 1.5)
		ctrl.draw_string(df, Vector2(14, sz.y - 18), caption, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 28, 11, Color(0.90, 0.84, 0.72))

func _draw_custom_arsenal_illustration(ctrl: Control, entry: Dictionary, show_front: bool) -> void:
	var sz := ctrl.size
	if sz.x < 16.0 or sz.y < 16.0:
		return
	var kind := str(entry.get("custom_kind", ""))
	if not show_front:
		if card_back_tex:
			ctrl.draw_texture_rect(card_back_tex, Rect2(Vector2.ZERO, sz), false)
		return
	var accent: Color = entry.get("col", Color(0.92, 0.74, 0.28))
	var df := _get_font(true)
	var ink := Color(0.08, 0.05, 0.03, 0.96)
	# Aged woodcut parchment card base
	var r := Rect2(Vector2.ZERO, sz)
	ctrl.draw_rect(r, Color(0.93, 0.88, 0.77))
	ctrl.draw_rect(r.grow(-5.0), Color(0.88, 0.81, 0.68))
	ctrl.draw_rect(r.grow(-6.0), ink, false, 2.4)
	ctrl.draw_rect(r.grow(-11.0), Color(accent.r * 0.75, accent.g * 0.75, accent.b * 0.75, 0.88), false, 1.8)
	var c := sz * 0.5 + Vector2(0, -6)

	if kind in ["blade", "relic", "table_relic"]:
		# Ornate medieval tarot-style corner ornaments
		var frame_col := Color(accent.r * 0.72, accent.g * 0.72, accent.b * 0.72, 0.90)
		for cx_s in [14.0, sz.x - 14.0]:
			for cy_s in [14.0, sz.y - 14.0]:
				ctrl.draw_circle(Vector2(cx_s, cy_s), 4.2, ink)
				ctrl.draw_circle(Vector2(cx_s, cy_s), 2.4, frame_col)
		# Emblem halo medallion
		var halo_r := minf(sz.x * 0.35, sz.y * 0.28)
		ctrl.draw_circle(c, halo_r, Color(accent.r, accent.g, accent.b, 0.20))
		ctrl.draw_arc(c, halo_r, 0.0, TAU, 40, ink, 2.4)
		ctrl.draw_arc(c, halo_r - 4.0, 0.0, TAU, 36, frame_col, 1.8)

		var art_p := ""
		var cat_lbl := ""
		var title_lbl := ""
		if kind == "blade":
			var sw: Dictionary = entry.get("raw_data", {})
			var sid := str(sw.get("id", entry.get("key", "")))
			art_p = Catalog.get_sword_art_path(sid)
			cat_lbl = _tr("BLADE", "ČEPEL")
			title_lbl = _tr(str(sw.get("name", "Blade")), str(sw.get("name_cs", sw.get("name", "Čepel"))))
		elif kind == "table_relic":
			var tr_d: Dictionary = entry.get("raw_data", {})
			var tid := str(tr_d.get("id", entry.get("key", "")))
			art_p = Catalog.get_table_relic_art_path(tid)
			cat_lbl = _tr("✦ 3D TABLE RELIC", "✦ 3D RELIKVIE NA STŮL")
			title_lbl = _tr(str(tr_d.get("name", "Table Relic")), str(tr_d.get("name_cs", tr_d.get("name", "Relikvie"))))
		else:
			var rel: Dictionary = entry.get("raw_data", {})
			var rel_id := str(rel.get("id", entry.get("key", "")))
			art_p = Catalog.get_relic_art_path(rel_id)
			cat_lbl = "✦ " + _tr(str(rel.get("category", "RELIC")), str(rel.get("category_cs", rel.get("category", "RELIKVIE")))).to_upper()
			title_lbl = _tr(str(rel.get("name", "Relic")), str(rel.get("name_cs", rel.get("name", "Relikvie"))))

		if art_p != "":
			var ck := "ARSENAL_" + art_p
			var art_tex: Texture2D = card_face_cache.get(ck, null) as Texture2D
			if art_tex == null and ResourceLoader.exists(art_p):
				art_tex = Toon.tex(art_p)
				if art_tex:
					card_face_cache[ck] = art_tex
			if art_tex:
				var art_sz := minf(sz.x * 0.74, sz.y * 0.56)
				ctrl.draw_texture_rect(art_tex, Rect2(c - Vector2(art_sz * 0.5, art_sz * 0.5), Vector2(art_sz, art_sz)), false)

		# Category header
		ctrl.draw_string(df, Vector2(18, 38), cat_lbl, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 36, 11, ink)
		# Engraved title banner at bottom
		var ban_r := Rect2(14.0, sz.y - 36.0, sz.x - 28.0, 24.0)
		ctrl.draw_rect(ban_r, Color(0.82, 0.74, 0.58, 0.94))
		ctrl.draw_rect(ban_r, ink, false, 1.8)
		ctrl.draw_rect(ban_r.grow(-2.0), frame_col, false, 1.0)
		ctrl.draw_string(df, Vector2(16, sz.y - 19), title_lbl, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 32, 13, ink)

	elif kind == "deck":
		var d: Dictionary = entry.get("raw_data", {})
		var b_col: Color = d.get("border_col", accent)
		var did := str(d.get("id", ""))
		var back_p := str(d.get("back_tex", "res://assets/table/card_back.png"))
		var deck_tex: Texture2D = card_face_cache.get("DECK_" + did, null) as Texture2D
		if deck_tex == null and ResourceLoader.exists(back_p):
			deck_tex = Toon.tex(back_p)
			if deck_tex:
				card_face_cache["DECK_" + did] = deck_tex
		if deck_tex == null:
			deck_tex = card_back_tex
		# Fanned spread of this deck's bespoke woodcut back artwork (zero flat color blocks!)
		for fi in range(5):
			var off_x := (float(fi) - 2.0) * 16.0
			var off_y := absf(float(fi) - 2.0) * 5.0 - 4.0
			var w_c := 74.0 if fi == 2 else 60.0
			var h_c := 110.0 if fi == 2 else 88.0
			var mini_r := Rect2(c.x - w_c * 0.5 + off_x, c.y - h_c * 0.5 + off_y, w_c, h_c)
			if deck_tex:
				ctrl.draw_texture_rect(deck_tex, mini_r, false)
			else:
				ctrl.draw_rect(mini_r, b_col.darkened(0.4))
			ctrl.draw_rect(mini_r, b_col if fi == 2 else ink, false, 2.4 if fi == 2 else 1.6)
		ctrl.draw_string(df, Vector2(10, 26), _tr("BESPOKE SET", "UNIKÁTNÍ SADA"), HORIZONTAL_ALIGNMENT_CENTER, sz.x - 20, 12, ink)
		ctrl.draw_string(df, Vector2(10, sz.y - 18), _tr(str(d.get("name", "Deck")), str(d.get("name_cs", d.get("name", "Balíček")))), HORIZONTAL_ALIGNMENT_CENTER, sz.x - 20, 14, ink)

func _make_power_card_border_material() -> ShaderMaterial:
	var sh := load("res://shaders/power_card_living_border.gdshader") as Shader if ResourceLoader.exists("res://shaders/power_card_living_border.gdshader") else null
	if sh == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("anim_enabled", 0.0 if UiMotion.is_reduced_motion() else 1.0)
	return mat


func _draw_power_card_banner_overlay(ctrl: Control, _title_txt: String, pts_txt: String, face_tex: Texture2D, tex_r: TextureRect) -> void:
	if not is_instance_valid(ctrl) or not is_instance_valid(tex_r) or face_tex == null:
		return
	if tex_r.texture != face_tex:
		return
	var sz := ctrl.size
	if sz.x < 24.0 or sz.y < 36.0:
		return
	var tex_sz := face_tex.get_size()
	if tex_sz.x <= 1.0 or tex_sz.y <= 1.0:
		return
	var sc := minf(sz.x / tex_sz.x, sz.y / tex_sz.y)
	var draw_sz := tex_sz * sc
	var org := (sz - draw_sz) * 0.5
	var df := _get_font(true)
	if df == null:
		return
	if pts_txt != "":
		var pl_w := draw_sz.x * 0.54
		var pl_x := org.x + draw_sz.x * 0.23
		var pf_sz := clampi(int(round(draw_sz.y * 0.044)), 9, 18)
		var py := org.y + draw_sz.y * 0.879 + float(pf_sz) * 0.34
		var pp := Vector2(pl_x, py)
		ctrl.draw_string_outline(df, pp, pts_txt, HORIZONTAL_ALIGNMENT_CENTER, pl_w, pf_sz, maxi(3, pf_sz / 4), Color(0.04, 0.02, 0.01, 0.96))
		ctrl.draw_string(df, pp, pts_txt, HORIZONTAL_ALIGNMENT_CENTER, pl_w, pf_sz, Color(1.0, 0.90, 0.52))

func _build_collection_card_slot(entry: Dictionary) -> Control:
	var unlocked := bool(entry["unlocked"])
	var face_tex: Texture2D = entry.get("tex", null)
	var accent: Color = entry["col"]
	var custom_kind := str(entry.get("custom_kind", ""))
	var is_equipped := bool(entry.get("equipped", false))
	var has_mp_footer := bool(entry.get("mp_badge", false))
	var card_key := str(entry.get("key", ""))
	var is_power_card := (custom_kind == "" and card_key.begins_with("SPEC_"))

	var slot := Control.new()
	slot.custom_minimum_size = Vector2(204, 344 if has_mp_footer else 294)

	var card_panel := PanelContainer.new()
	card_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_panel.pivot_offset = Vector2(102, 172 if has_mp_footer else 147)
	var border_c := Color(0.46, 0.66, 0.44) if is_equipped else (LialoTheme.mute_accent(accent, 0.52) if unlocked else Color(0.36, 0.30, 0.24))
	card_panel.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.08, 0.07, 0.075, 0.98), border_c))
	slot.add_child(card_panel)

	var tile_vb := VBoxContainer.new()
	tile_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	tile_vb.add_theme_constant_override("separation", 4)
	tile_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_panel.add_child(tile_vb)

	var art_stage := Control.new()
	art_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile_vb.add_child(art_stage)

	var tex_r := TextureRect.new()
	tex_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_r.visible = (custom_kind == "")
	art_stage.add_child(tex_r)

	var power_banner_ctrl: Control = null
	if is_power_card and face_tex != null:
		var sway_sh := load("res://shaders/card_botanical_sway.gdshader") as Shader
		if sway_sh != null:
			var sway_mat := ShaderMaterial.new()
			sway_mat.shader = sway_sh
			sway_mat.set_shader_parameter("u_phase", float(abs(card_key.hash()) % 1000) * 0.01)
			sway_mat.set_shader_parameter("u_reduced_motion", 1.0 if UiMotion.is_reduced_motion() else 0.0)
			tex_r.material = sway_mat
		else:
			tex_r.material = _make_power_card_border_material()
		power_banner_ctrl = Control.new()
		power_banner_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
		power_banner_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pc_info := Catalog.get_power_card(card_key)
		var pc_pts := ("+%d %s" % [int(pc_info.get("pts", 15)), _tr("pts", "b.")]) if not pc_info.is_empty() else str(entry.get("cap", ""))
		power_banner_ctrl.draw.connect(func():
			_draw_power_card_banner_overlay(power_banner_ctrl, "", pc_pts, face_tex, tex_r)
		)
		art_stage.add_child(power_banner_ctrl)

	var custom_canvas := Control.new()
	custom_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	custom_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_canvas.visible = (custom_kind != "" and custom_kind != "table_relic")
	custom_canvas.set_meta("show_front", true)
	custom_canvas.draw.connect(func():
		_draw_custom_arsenal_illustration(custom_canvas, entry, bool(custom_canvas.get_meta("show_front", true)))
	)
	art_stage.add_child(custom_canvas)

	if custom_kind == "table_relic":
		var vp_wrap := Control.new()
		vp_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
		vp_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_stage.add_child(vp_wrap)
		if DisplayServer.get_name() != "headless":
			var vpc := SubViewportContainer.new()
			vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
			vpc.stretch = true
			vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vp_wrap.add_child(vpc)
			var vp := SubViewport.new()
			vp.size = Vector2i(196, 220)
			vp.own_world_3d = true
			vp.transparent_bg = true
			vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
			vpc.add_child(vp)
			var env := WorldEnvironment.new()
			var we := Environment.new()
			we.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			we.ambient_light_color = Color(0.50, 0.44, 0.36)
			we.ambient_light_energy = 1.2
			env.environment = we
			vp.add_child(env)
			var dl := DirectionalLight3D.new()
			dl.rotation_degrees = Vector3(-40.0, 35.0, 0.0)
			dl.light_energy = 1.8
			vp.add_child(dl)
			var cam := Camera3D.new()
			cam.position = Vector3(0.0, 0.14, 0.24)
			cam.look_at_from_position(Vector3(0.0, 0.14, 0.24), Vector3(0.0, 0.05, 0.0))
			cam.fov = 36.0
			vp.add_child(cam)
			var pivot := Node3D.new()
			vp.add_child(pivot)
			if ResourceLoader.exists("res://scripts/relic_mesh_factory.gd"):
				var rmf := load("res://scripts/relic_mesh_factory.gd") as GDScript
				if rmf != null and rmf.has_method("build_relic_3d_mesh"):
					var rel_mesh := rmf.call("build_relic_3d_mesh", str(entry.get("key", "")), accent) as Node3D
					if rel_mesh != null:
						pivot.add_child(rel_mesh)
			var spin_tw := vp_wrap.create_tween().set_loops()
			spin_tw.tween_property(pivot, "rotation_degrees:y", 360.0, 7.0).from(0.0)
		var rel_title := Label.new()
		rel_title.text = str(entry.get("title", ""))
		rel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rel_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rel_title.anchor_left = 0.0
		rel_title.anchor_right = 1.0
		rel_title.anchor_top = 1.0
		rel_title.anchor_bottom = 1.0
		rel_title.offset_left = 6
		rel_title.offset_right = -6
		rel_title.offset_top = -34
		rel_title.offset_bottom = -2
		rel_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rel_title.add_theme_font_override("font", _get_font(true))
		rel_title.add_theme_font_size_override("font_size", 12)
		rel_title.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78))
		rel_title.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03))
		rel_title.add_theme_constant_override("outline_size", 4)
		vp_wrap.add_child(rel_title)

	if is_equipped:
		var eq_badge := Label.new()
		eq_badge.text = _tr("EQUIPPED", "VYBAVENO")
		eq_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		eq_badge.anchor_left = 0.0
		eq_badge.anchor_right = 1.0
		eq_badge.anchor_top = 0.0
		eq_badge.anchor_bottom = 0.0
		eq_badge.offset_top = 34
		eq_badge.offset_bottom = 54
		eq_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eq_badge.add_theme_font_override("font", _get_font(true))
		eq_badge.add_theme_font_size_override("font_size", 12)
		eq_badge.add_theme_color_override("font_color", Color(0.42, 1.0, 0.62))
		eq_badge.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.02))
		eq_badge.add_theme_constant_override("outline_size", 5)
		art_stage.add_child(eq_badge)

	# Heavy Iron Chains & Riveted Padlock overlay on any locked card / relic / blade!
	if not unlocked:
		var chain_ctrl := Control.new()
		chain_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
		chain_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cap_txt := str(entry.get("cap", "LOCKED"))
		chain_ctrl.draw.connect(func():
			_draw_locked_chains_overlay(chain_ctrl, cap_txt)
		)
		art_stage.add_child(chain_ctrl)

	if has_mp_footer:
		var mp_vb := VBoxContainer.new()
		mp_vb.custom_minimum_size = Vector2(0, 42)
		mp_vb.size_flags_vertical = Control.SIZE_SHRINK_END
		mp_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mp_vb.add_theme_constant_override("separation", 1)
		var mp_lbl := Label.new()
		mp_lbl.text = _tr("Unlocked (MP Ready)", "Odemčeno (MP)") if unlocked else _tr("Locked", "Zamčeno")
		mp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mp_lbl.add_theme_font_override("font", _get_font(true))
		mp_lbl.add_theme_font_size_override("font_size", 11)
		mp_lbl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.62) if unlocked else Color(0.98, 0.56, 0.36))
		mp_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03))
		mp_lbl.add_theme_constant_override("outline_size", 4)
		mp_vb.add_child(mp_lbl)
		var src_txt := str(entry.get("unlock_source", ""))
		if src_txt != "":
			var src_lbl := Label.new()
			src_lbl.text = src_txt
			src_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			src_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			src_lbl.custom_minimum_size = Vector2(180, 24)
			src_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			src_lbl.add_theme_font_size_override("font_size", 10)
			src_lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.70))
			src_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03))
			src_lbl.add_theme_constant_override("outline_size", 3)
			mp_vb.add_child(src_lbl)
		tile_vb.add_child(mp_vb)

	var kill_hover_tw := func():
		if card_panel.has_meta("hover_tw"):
			var old_tw: Variant = card_panel.get_meta("hover_tw")
			if old_tw is Tween and (old_tw as Tween).is_valid():
				(old_tw as Tween).kill()
			card_panel.remove_meta("hover_tw")

	var apply_face_state := func(show_front: bool, is_hovered: bool):
		if custom_kind != "":
			custom_canvas.set_meta("show_front", show_front)
			custom_canvas.modulate = Color.WHITE if unlocked else (Color(0.48, 0.48, 0.52, 0.95) if is_hovered else Color(0.45, 0.45, 0.50, 0.94))
			custom_canvas.queue_redraw()
		else:
			tex_r.texture = face_tex if (show_front and face_tex != null) else (card_back_tex if card_back_tex else face_tex)
			if not unlocked:
				tex_r.modulate = Color(0.42, 0.42, 0.46, 0.95) if is_hovered else Color(0.38, 0.38, 0.42, 0.92)
			elif show_front:
				tex_r.modulate = Color.WHITE
			else:
				tex_r.modulate = Color(0.86, 0.82, 0.74, 0.95)
			if is_instance_valid(power_banner_ctrl):
				power_banner_ctrl.queue_redraw()

	var apply_resting := func():
		var show_front := collection_flip_all or (custom_kind != "" and unlocked)
		apply_face_state.call(show_front, false)
		card_panel.scale = Vector2.ONE if show_front else Vector2(0.88, 0.94)
		card_panel.rotation_degrees = 0.0 if show_front else -2.8
		slot.z_index = 0
	apply_resting.call()

	var reset_immediate := func():
		if not is_instance_valid(card_panel) or not is_instance_valid(slot):
			return
		kill_hover_tw.call()
		apply_resting.call()

	var hit := Button.new()
	hit.flat = true
	hit.set_anchors_preset(Control.PRESET_FULL_RECT)
	var esb := StyleBoxEmpty.new()
	hit.add_theme_stylebox_override("normal", esb)
	hit.add_theme_stylebox_override("hover", esb)
	hit.add_theme_stylebox_override("pressed", esb)
	hit.add_theme_stylebox_override("focus", esb)
	slot.add_child(hit)

	hit.mouse_entered.connect(func():
		if _active_collection_hover_slot != slot:
			_clear_active_collection_hover()
		_active_collection_hover_slot = slot
		_active_collection_hover_reset = reset_immediate
		kill_hover_tw.call()
		_play_sfx("card_hover", -10.5, randf_range(0.96, 1.08))
		slot.z_index = 40
		var tw := card_panel.create_tween()
		card_panel.set_meta("hover_tw", tw)
		var already_front := collection_flip_all or (custom_kind != "" and unlocked)
		if not already_front:
			tw.tween_property(card_panel, "scale:x", 0.08, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				if is_instance_valid(card_panel):
					apply_face_state.call(true, true)
			)
		else:
			apply_face_state.call(true, true)
		tw.tween_property(card_panel, "scale", Vector2(1.12, 1.12), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(card_panel, "rotation_degrees", 0.0, 0.13)
	)
	hit.mouse_exited.connect(func():
		if _active_collection_hover_slot == slot:
			_active_collection_hover_slot = null
			_active_collection_hover_reset = Callable()
		kill_hover_tw.call()
		var tw := card_panel.create_tween()
		card_panel.set_meta("hover_tw", tw)
		var keep_front := collection_flip_all or (custom_kind != "" and unlocked)
		if not keep_front:
			tw.tween_property(card_panel, "scale:x", 0.08, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				if is_instance_valid(card_panel):
					apply_face_state.call(false, false)
					card_panel.scale = Vector2(0.08, 0.94)
			)
			tw.tween_property(card_panel, "scale", Vector2(0.88, 0.94), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(card_panel, "rotation_degrees", -2.8, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func():
				if is_instance_valid(slot):
					slot.z_index = 0
			)
		else:
			tw.set_parallel(true)
			tw.tween_property(card_panel, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(card_panel, "rotation_degrees", 0.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.chain().tween_callback(func():
				if is_instance_valid(slot):
					slot.z_index = 0
			)
	)
	hit.pressed.connect(func():
		_play_sfx("ui_click")
		if entry.has("on_select") and entry["on_select"] is Callable:
			(entry["on_select"] as Callable).call()
		_open_card_collection_detail(entry)
	)
	return slot

func _build_48_card_fanned_ribbon(all_entries: Array[Dictionary]) -> Control:
	# Interactive 48-Card Fanned Deck Set ("40+ karet za sebou — když na ně najedu, tak se mi ukážou!")
	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(1180, 226)
	holder.add_theme_stylebox_override("panel", _make_pill_style(Color(0.055, 0.045, 0.040, 0.96), Color(0.86, 0.68, 0.28, 0.88), 4))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	holder.add_child(vb)

	var info_lbl := Label.new()
	var cnt_cards := all_entries.size()
	var full_fan_hint := _tr("FULL %d-CARD FANNED SET — Glide your mouse across the deck to pull out & reveal any card!", "CELÁ SADA KARET (%d KARET V ŘADĚ) — Najeď myší na libovolnou kartu v balíčku pro vytažení a otočení!") % [cnt_cards]
	info_lbl.text = full_fan_hint
	info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_lbl.add_theme_font_override("font", _get_font(true))
	info_lbl.add_theme_font_size_override("font_size", 15)
	info_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	vb.add_child(info_lbl)

	var fan_canvas := Control.new()
	fan_canvas.custom_minimum_size = Vector2(1140, 174)
	fan_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	fan_canvas.set_meta("hov_idx", -1)
	vb.add_child(fan_canvas)

	fan_canvas.gui_input.connect(func(ev: InputEvent):
		var cnt := all_entries.size()
		if cnt == 0:
			return
		if ev is InputEventMouseMotion:
			var mx: float = (ev as InputEventMouseMotion).position.x
			var step_x := (fan_canvas.size.x - 110.0) / float(maxi(1, cnt - 1))
			var idx := clampi(int(round((mx - 55.0) / maxf(1.0, step_x))), 0, cnt - 1)
			if idx != int(fan_canvas.get_meta("hov_idx", -1)):
				fan_canvas.set_meta("hov_idx", idx)
				_play_sfx("card_hover", -13.0, 0.92 + float(idx) * 0.008)
				var he: Dictionary = all_entries[idx]
				var st_tag := _tr(" [UNLOCKED]", " [ODEMČENO]") if bool(he["unlocked"]) else _tr(" [CHAINED]", " [V ŘETĚZECH]")
				info_lbl.text = "✦ %s  •  %s%s" % [str(he["title"]), str(he["sub"]), st_tag]
				fan_canvas.queue_redraw()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var hi := int(fan_canvas.get_meta("hov_idx", -1))
			if hi >= 0 and hi < cnt:
				_play_sfx("ui_click")
				_open_card_collection_detail(all_entries[hi])
	)
	fan_canvas.mouse_exited.connect(func():
		fan_canvas.set_meta("hov_idx", -1)
		info_lbl.text = full_fan_hint
		fan_canvas.queue_redraw()
	)
	fan_canvas.draw.connect(func():
		var cnt := all_entries.size()
		if cnt == 0:
			return
		var w := fan_canvas.size.x
		var step_x := (w - 110.0) / float(maxi(1, cnt - 1))
		var hov_i := int(fan_canvas.get_meta("hov_idx", -1))
		var base_sz := Vector2(82, 118)
		for pass_i in range(2):
			for i in range(cnt):
				var is_hov := (i == hov_i)
				if (pass_i == 0 and is_hov) or (pass_i == 1 and not is_hov):
					continue
				var e: Dictionary = all_entries[i]
				var ul := bool(e["unlocked"])
				var dist_h := absf(float(i - hov_i)) if hov_i >= 0 else 99.0
				var spread := 0.0
				if hov_i >= 0 and not is_hov and dist_h <= 4.0:
					spread = signf(float(i - hov_i)) * (26.0 / maxf(1.0, dist_h))
				var cx := 55.0 + float(i) * step_x + spread
				var cy := 98.0 + sin((float(i) / float(maxi(1, cnt - 1))) * PI) * (-12.0)
				if is_hov:
					cy = 74.0
				var sc := 1.36 if is_hov else (1.08 if dist_h == 1.0 else 1.0)
				var csz := base_sz * sc
				var r := Rect2(cx - csz.x * 0.5, cy - csz.y * 0.5, csz.x, csz.y)
				fan_canvas.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.48))
				var show_face := is_hov or collection_flip_all
				var ftex: Texture2D = e.get("tex", null)
				if show_face and ftex != null:
					fan_canvas.draw_texture_rect(ftex, r, false, Color.WHITE if ul else Color(0.42, 0.42, 0.46, 0.96))
				elif card_back_tex:
					fan_canvas.draw_texture_rect(card_back_tex, r, false, Color(0.92, 0.88, 0.80) if ul else Color(0.36, 0.36, 0.40))
				else:
					fan_canvas.draw_rect(r, Color(0.16, 0.14, 0.18))
				var rim_c: Color = LialoTheme.mute_accent(e.get("col", LialoTheme.BORDER_GOLD), 0.52) if (is_hov or ul) else Color(0.36, 0.30, 0.24)
				fan_canvas.draw_rect(r, rim_c, false, 2.4 if is_hov else 1.4)
				if not ul:
					fan_canvas.draw_line(r.position + Vector2(5, 7), r.position + r.size - Vector2(5, 7), Color(0.44, 0.36, 0.24, 0.72), 1.6, true)
					fan_canvas.draw_line(Vector2(r.position.x + r.size.x - 5, r.position.y + 7), Vector2(r.position.x + 5, r.position.y + r.size.y - 7), Color(0.44, 0.36, 0.24, 0.72), 1.6, true)
	)
	return holder

func _open_card_collection_detail(entry: Dictionary) -> void:
	_clear_active_collection_hover()
	if collection_detail_modal and arsenal_layer:
		collection_detail_modal.mouse_filter = Control.MOUSE_FILTER_STOP
		var backdrop := arsenal_layer.get_node_or_null("CollectionDetailBackdrop") as ColorRect
		if backdrop == null:
			backdrop = ColorRect.new()
			backdrop.name = "CollectionDetailBackdrop"
			backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
			backdrop.offset_left = 0
			backdrop.offset_top = 0
			backdrop.offset_right = 0
			backdrop.offset_bottom = 0
			backdrop.z_index = 89
			backdrop.color = Color(0.015, 0.012, 0.02, 0.72)
			backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
			backdrop.visible = false
			backdrop.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					_play_sfx("ui_click")
					_close_animated_modal(collection_detail_modal)
			)
			arsenal_layer.add_child(backdrop)
			collection_detail_modal.visibility_changed.connect(func():
				if is_instance_valid(backdrop) and not collection_detail_modal.visible:
					backdrop.visible = false
			)
		backdrop.visible = true
		backdrop.modulate.a = 0.0
		var btw := backdrop.create_tween()
		btw.tween_property(backdrop, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var unlocked := bool(entry["unlocked"])
	var face_tex: Texture2D = entry.get("tex", null)
	var custom_kind := str(entry.get("custom_kind", ""))
	var card_key := str(entry.get("key", ""))
	var is_power_card := (custom_kind == "" and card_key.begins_with("SPEC_"))
	var det_custom := col_det_art.get_parent().get_node_or_null("DetailCustomArt") as Control if col_det_art and col_det_art.get_parent() else null
	var det_pts := col_det_art.get_parent().get_node_or_null("DetailPowerPtsOverlay") as Control if col_det_art and col_det_art.get_parent() else null
	if custom_kind != "" and det_custom:
		col_det_art.visible = false
		col_det_art.material = null
		if det_pts:
			det_pts.visible = false
		det_custom.visible = true
		det_custom.set_meta("entry", entry)
		det_custom.modulate = Color.WHITE if unlocked else Color(0.48, 0.48, 0.52, 0.95)
		det_custom.queue_redraw()
	else:
		if det_custom:
			det_custom.visible = false
		col_det_art.visible = true
		col_det_art.texture = face_tex if face_tex else card_back_tex
		col_det_art.material = _make_power_card_border_material() if is_power_card else null
		col_det_art.modulate = Color.WHITE if unlocked else Color(0.42, 0.42, 0.46, 0.95)
		if det_pts:
			if is_power_card and face_tex != null:
				var pc_det := Catalog.get_power_card(card_key)
				var pts_s := "+%d %s" % [int(pc_det.get("pts", 15)), _tr("pts", "b.")]
				det_pts.set_meta("pts_txt", pts_s)
				det_pts.visible = true
				det_pts.queue_redraw()
			else:
				det_pts.visible = false
	col_det_title.text = str(entry["title"])
	col_det_sub.text = str(entry["sub"])
	if bool(entry.get("mp_badge", false)):
		var src_info := str(entry.get("unlock_source", ""))
		var src_suffix := (" • " + src_info) if src_info != "" else ""
		col_det_badge.text = (_tr("Unlocked (MP Ready)", "Odemčeno (MP)") if unlocked else _tr("Locked", "Zamčeno")) + src_suffix
	else:
		col_det_badge.text = _tr("UNLOCKED IN COLLECTION", "ODEMČENO VE SBÍRCE") if unlocked else _tr("CHAINED (LOCKED) — Win campaign matches or visit Bazaar to unlock!", "ZAMČENO V ŘETĚZECH — Vyhraj zápasy v kampani nebo navštiv Obchod!")
	col_det_badge.add_theme_color_override("font_color", Color(0.46, 0.96, 0.62) if unlocked else Color(0.86, 0.62, 0.36))
	if is_instance_valid(_explain_back_btn):
		_explain_back_btn.text = _tr("← Back to Deck Builder", "← Zpět do Tvorby balíčku")
		_explain_back_btn.visible = _explain_return_to_builder
	col_det_desc.text = str(entry["desc"])
	_open_animated_modal(collection_detail_modal)


func _on_deck_builder_explain_card(card_key: String, is_power: bool) -> void:
	_explain_return_to_builder = true
	collection_tab_idx = 1 if is_power else 0
	_rebuild_collection_view()
	var found_v: Variant = _collection_entry_by_key.get(card_key, null)
	if found_v is Dictionary and not (found_v as Dictionary).is_empty():
		_open_card_collection_detail(found_v as Dictionary)

func _make_pill_style(bg_col: Color, border_col: Color, bottom_lip: int = 4) -> StyleBoxFlat:
	var sb := LialoTheme.make_panel_style(bg_col, border_col, 2, 10, 14, 8)
	sb.border_width_bottom = bottom_lip
	return sb

func _rebuild_collection_view() -> void:
	if not collection_grid or not collection_decks_box:
		return
	_clear_active_collection_hover()
	if not collection_grid.has_meta("_hover_clear_bound"):
		collection_grid.set_meta("_hover_clear_bound", true)
		collection_grid.mouse_exited.connect(func():
			_clear_active_collection_hover()
		)
	if deck_modal and not deck_modal.has_meta("_hover_clear_bound"):
		deck_modal.set_meta("_hover_clear_bound", true)
		deck_modal.visibility_changed.connect(func():
			if is_instance_valid(arsenal_forge_bg):
				arsenal_forge_bg.visible = deck_modal.visible
				if deck_modal.visible:
					arsenal_forge_bg.trigger_magic_pulse(Color(1.0, 0.72, 0.28))
			if not deck_modal.visible:
				_clear_active_collection_hover()
		)
	if is_instance_valid(arsenal_forge_bg):
		arsenal_forge_bg.visible = deck_modal.visible if is_instance_valid(deck_modal) else false
		if arsenal_forge_bg.visible:
			arsenal_forge_bg.trigger_magic_pulse(Color(0.38, 0.88, 1.0))
	var lang := str(game_options.get("language", "cs"))
	_preload_custom_card_faces()
	if collection_title_lbl:
		collection_title_lbl.text = _tr("ARSENAL & CARD COLLECTION", "SBÍRKA KARET & ARZENÁL")
	if collection_flip_btn:
		collection_flip_btn.text = _tr("Turn Back", "Otočit zpět") if collection_flip_all else _tr("Flip All", "Otočit vše")
	if collection_close_btn:
		collection_close_btn.text = _tr("Close [ESC]", "Zavřít [ESC]")
		LialoIcons.apply_button_icon(collection_close_btn, "cross", 16)
	if collection_det_close_btn:
		collection_det_close_btn.text = _tr("Close Card", "Zavřít kartu")
	var ul_arr: Array = run_profile.get("unlocked_cards", Catalog.DEFAULT_UNLOCKED_CARDS)
	var total_cards := 32 + Catalog.POWER_CARDS.size()
	var unlocked_cnt := 0
	for k in ul_arr:
		unlocked_cnt += 1
	if collection_stats_lbl:
		collection_stats_lbl.text = "%d / %d %s" % [mini(unlocked_cnt, total_cards), total_cards, _tr("Unlocked", "Odemčeno")]

	var vis_rel_cnt := Catalog.TABLE_RELICS.size()
	var pwr_cnt := Catalog.POWER_CARDS.size()
	var tab_labels := [
		_tr("Classic Cards (32)", "Klasické karty (32)"),
		_tr("Power Cards (%d)", "Mocné karty (%d)") % pwr_cnt,
		_tr("Choose Deck (5)", "Sady balíčků (5)"),
		_tr("Relics (%d) & Blades", "Relikvie (%d) & Meče") % vis_rel_cnt,
		_tr("Deck Builder & Grand Seal", "Tvorba balíčku & Velká Pečeť"),
	]
	for ti in range(collection_tab_btns.size()):
		var tb: Button = collection_tab_btns[ti]
		if is_instance_valid(tb):
			if ti < tab_labels.size():
				tb.text = tab_labels[ti]
			var act := (ti == collection_tab_idx)
			tb.add_theme_stylebox_override("normal", _make_pill_style(Color(0.28, 0.20, 0.08, 0.98) if act else Color(0.11, 0.09, 0.08, 0.94), Color(1.0, 0.84, 0.34) if act else Color(0.56, 0.42, 0.22), 4 if act else 3))
			tb.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if act else Color(0.84, 0.78, 0.66))

	for c in collection_grid.get_children():
		c.queue_free()
	for c in collection_decks_box.get_children():
		c.queue_free()
	if collection_blades_box:
		for c in collection_blades_box.get_children():
			c.queue_free()
		collection_blades_box.visible = false

	collection_grid.visible = (collection_tab_idx != 4)
	if collection_tab_idx != 2:
		collection_grid.columns = 4
	collection_decks_box.visible = (collection_tab_idx == 0 or collection_tab_idx == 1)
	if is_instance_valid(collection_deck_builder):
		collection_deck_builder.visible = (collection_tab_idx == 4)
	if collection_flip_btn:
		collection_flip_btn.visible = (collection_tab_idx != 4)

	var suit_map := {
		"CERVEN": SuitIdentityRegistry.get_display_name("CERVEN", lang),
		"ZELEN": SuitIdentityRegistry.get_display_name("ZELEN", lang),
		"ZALUD": SuitIdentityRegistry.get_display_name("ZALUD", lang),
		"GULA": SuitIdentityRegistry.get_display_name("GULA", lang),
	}
	var rank_names := {
		"7": _tr("Seven (7)", "Sedma (7)"),
		"8": _tr("Eight (8 ∞)", "Osma (8 ∞)"),
		"9": _tr("Nine (9)", "Devítka (9)"),
		"10": _tr("Ten (10)", "Desítka (10)"),
		"D": _tr("Jack (D)", "Spodek (D)"),
		"H": _tr("Queen (H)", "Svršek (H)"),
		"K": _tr("King (K)", "Král (K)"),
		"E": _tr("Ace (E)", "Eso (E)"),
	}
	var pts_map := {"7": 7, "8": 8, "9": 9, "10": 10, "D": 12, "H": 16, "K": 18, "E": 20}
	var rank_rules_en := {
		"7": "Seven Attack: Rival draws +2 cards (stackable). If Rival fails to block with a 7 and draws, you score 3× Points (21 pts total per 7)!",
		"8": "Infinity Chain (∞): Chain Linker that can stack any number of copies in one hand! Every 8 adds its points and combo Mult.",
		"9": "Soul Conduit: Drains Rival score (-9+), adds +1 Mage Charge to Mage cards in hand, and grants +1 Redraw.",
		"10": "Guild Bullion: Mints +10g Florins and grants +0.5× Flat Mult.",
		"D": "Jack Guard: Grants +1 Iron Shield (blocks HP damage & curses) and armor-pierce bonus Chips.",
		"H": "Wild Queen: Playable on any card to change the active table Suit (Hearts, Bells, Leaves, Acorns).",
		"K": "Royal Challenge: Inflicts 1–3 ♥ HP Damage & Suit Curse on Rival unless countered by a King!",
		"E": "Ace Strike: Stack up to 3 Aces (max 3!): 1 Ace = 1 ♥ HP DMG, 2 Aces = 4 ♥ HP DMG, 3 Aces = 6 ♥ HP DMG + Stuns Rival!",
	}
	var rank_rules_cs := {
		"7": "Sedmový útok: Soupeř bere +2 karty (lze přebít další 7). Pokud soupeř musí lízat, získáš 3× bodů (21 b. za sedmu)!",
		"8": "Nekonečný řetěz (∞): Karta, kterou můžeš vyložit v libovolném počtu najednou! Každá přičte body i kombo násobitel.",
		"9": "Vodič duše: Vysaje soupeře (-9+), nabije +1 Mage Charge kartám v ruce a přidá +1 výměnu karet.",
		"10": "Cechovní zlato: Vyrazí +10g Zlatých a přidá +0.5× násobitel.",
		"D": "Strážce (Spodek): Přidá +1 Železný štít (kryje HP poškození i kletby) a průrazné body.",
		"H": "Změna barvy (Svršek): Lze zahrát na cokoli a přepnout aktivní barvu stolu.",
		"K": "Královský útok: Způsobí 1–3 ♥ HP poškození a kletbu podle barvy, pokud soupeř neodpoví Králem!",
		"E": "Úder Esa: Zahrát lze 1 až 3 Esa (max 3!): 1 Eso = 1 ♥ HP DMG, 2 Esa = 4 ♥ HP DMG, 3 Esa = 6 ♥ HP DMG + Stopka!",
	}
	var ce: Dictionary = run_profile.get("card_editions", {})

	# Build unified 48-card entry list for the interactive 48-card Fanned Ribbon at top!
	var classic_entries: Array[Dictionary] = []
	var power_entries: Array[Dictionary] = []
	for s in LOBBY_SUITS:
		var s_id := str(s["id"])
		for r_id in LOBBY_RANKS:
			var ck := "%s_%s" % [s_id, r_id]
			var cls_id := Catalog.normalize_card_class(str(ce.get(ck, "NORMAL")))
			var cls_d := Catalog.get_card_class_loc(cls_id, lang)
			var is_ul := ck in ul_arr
			var ab_desc := _tr(str(rank_rules_en.get(r_id, "")), str(rank_rules_cs.get(r_id, "")))
			if cls_id == "MERCHANT":
				ab_desc = _tr("Guildsman Merchant: Skips ability — mints +16g Florins!", "Kupec: NEMÁ bojovou schopnost, ale vyrazí +16g!")
			var full_desc := "%s\n\n%s: %s\n%s" % [
				ab_desc,
				_tr("Class", "Třída"),
				str(cls_d["name"]),
				str(cls_d["desc"]),
			]
			classic_entries.append({
				"key": ck,
				"unlocked": is_ul,
				"tex": card_face_cache.get(ck, null),
				"col": cls_d["col"] if cls_id != "NORMAL" else s["col"],
				"cap": "%s %s [%d]" % [SuitIdentityRegistry.get_display_name(s_id, lang), r_id, int(pts_map.get(r_id, 8))],
				"title": "%s — %s" % [str(suit_map.get(s_id, s_id)), str(rank_names.get(r_id, r_id))],
				"sub": (_tr("%d Base Pts • %s", "%d Základ bodů • %s") % [int(pts_map.get(r_id, 8)), str(cls_d["name"])]),
				"desc": full_desc,
			})
	for pc_raw in Catalog.POWER_CARDS:
		var pid := str(pc_raw["id"])
		var pc := Catalog.get_power_card_loc(pid, lang)
		var cls_id := Catalog.normalize_card_class(str(ce.get(pid, "NORMAL")))
		var cls_d := Catalog.get_card_class_loc(cls_id, lang)
		var is_ul := Catalog.is_power_card_unlocked(run_profile, pid) or (pid in ul_arr)
		var src_lbl := Catalog.get_unlock_source_label(pid, lang)
		power_entries.append({
			"key": pid,
			"unlocked": is_ul,
			"mp_badge": true,
			"unlock_source": src_lbl,
			"tex": card_face_cache.get(pid, null),
			"col": pc["accent"],
			"cap": "%s (+%d)" % [str(pc["short"]), int(pc["pts"])],
			"title": str(pc["name"]),
			"sub": _tr("%s • +%d Pts • %s", "%s • +%d b. • %s") % [str(suit_map.get(str(pc["suit"]), "")), int(pc["pts"]), str(pc["rarity"])],
			"desc": "%s\n\n%s\n%s: %s" % [str(pc["power_line"]), str(pc["desc"]), _tr("Class", "Třída"), str(cls_d["name"])],
		})

	_collection_entry_by_key.clear()
	for ce_it in classic_entries:
		_collection_entry_by_key[str(ce_it["key"])] = ce_it
	for pe_it in power_entries:
		_collection_entry_by_key[str(pe_it["key"])] = pe_it

	if collection_tab_idx == 0 or collection_tab_idx == 1:
		var all_48: Array[Dictionary] = []
		all_48.append_array(classic_entries)
		all_48.append_array(power_entries)
		collection_decks_box.add_child(_build_48_card_fanned_ribbon(all_48))
		var target_list := classic_entries if collection_tab_idx == 0 else power_entries
		for e_card in target_list:
			collection_grid.add_child(_build_collection_card_slot(e_card))
	elif collection_tab_idx == 2:
		# Redesigned Woodcut Renaissance Deck Selection Showcase (walnut/parchment cards, zero generic boxes!)
		var deck_row := GridContainer.new()
		deck_row.columns = 3
		deck_row.add_theme_constant_override("h_separation", 24)
		deck_row.add_theme_constant_override("v_separation", 24)
		collection_grid.columns = 1
		collection_grid.add_child(deck_row)
		for i in range(PLAYER_DECKS.size()):
			var d: Dictionary = PLAYER_DECKS[i]
			var is_sel := (i == selected_deck_idx)
			var deck_idx_cap := i
			var d_name := _tr(str(d["name"]), str(d.get("name_cs", d["name"])))
			var d_desc := _tr(str(d["desc"]), str(d.get("desc_cs", d["desc"])))
			var b_col: Color = d.get("border_col", LialoTheme.BORDER_GOLD)
			var card_pan := PanelContainer.new()
			card_pan.custom_minimum_size = Vector2(360, 224)
			var card_sb := LialoTheme.make_panel_style(
				Color(0.115, 0.080, 0.056, 0.98) if is_sel else Color(0.082, 0.058, 0.042, 0.96),
				LialoTheme.BORDER_GOLD_BRIGHT if is_sel else b_col.darkened(0.18),
				3 if is_sel else 2,
				12,
				14,
				14
			)
			card_pan.add_theme_stylebox_override("panel", card_sb)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 14)
			card_pan.add_child(hb)

			# Crisp framed deck back artwork preview
			var art_frame := PanelContainer.new()
			art_frame.custom_minimum_size = Vector2(124, 186)
			art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			art_frame.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.05, 0.036, 0.026, 1.0), b_col, 2, 8, 4, 4))
			hb.add_child(art_frame)
			var art_rect := TextureRect.new()
			art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			art_rect.texture = Toon.tex(str(d.get("back_tex", "res://assets/table/deck_back_klasic.png")))
			art_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			art_frame.add_child(art_rect)

			var info_vb := VBoxContainer.new()
			info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
			info_vb.add_theme_constant_override("separation", 6)
			hb.add_child(info_vb)

			var title_d := Label.new()
			title_d.text = d_name
			title_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			title_d.add_theme_font_override("font", _get_font(true))
			title_d.add_theme_font_size_override("font_size", 18)
			title_d.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52) if is_sel else LialoTheme.TEXT_IVORY)
			info_vb.add_child(title_d)

			var desc_d := Label.new()
			desc_d.text = d_desc
			desc_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc_d.size_flags_vertical = Control.SIZE_EXPAND_FILL
			desc_d.add_theme_font_override("font", _get_font(false))
			desc_d.add_theme_font_size_override("font_size", 12)
			desc_d.add_theme_color_override("font_color", Color(0.86, 0.80, 0.68))
			info_vb.add_child(desc_d)

			# Clear bonus summary tags
			var tags: Array[String] = []
			if int(d.get("start_bonus_pts", 0)) > 0:
				tags.append("+%d %s" % [int(d["start_bonus_pts"]), _tr("Start Pts", "Start b.")])
			if int(d.get("bonus_puf", 0)) > 0:
				tags.append("+%d %s" % [int(d["bonus_puf"]), _tr("Fire Phial", "Baňka")])
			if int(d.get("extra_draw", 0)) > 0:
				tags.append("+%d %s" % [int(d["extra_draw"]), _tr("Draw", "Karta")])
			if tags.is_empty():
				tags.append(_tr("Balanced", "Vyvážený"))
			var tag_lbl := Label.new()
			tag_lbl.text = "  •  ".join(tags)
			tag_lbl.add_theme_font_override("font", _get_font(true))
			tag_lbl.add_theme_font_size_override("font_size", 11)
			tag_lbl.add_theme_color_override("font_color", b_col.lightened(0.24))
			info_vb.add_child(tag_lbl)

			var eq_btn := Button.new()
			eq_btn.text = _tr("✦ EQUIPPED", "✦ VYBAVENO") if is_sel else _tr("EQUIP DECK", "VYBRAT BALÍČEK")
			eq_btn.custom_minimum_size = Vector2(0, 34)
			eq_btn.disabled = is_sel
			LialoTheme.apply_button(eq_btn, LialoTheme.BORDER_GOLD_BRIGHT if is_sel else b_col, true, 12, 6)
			eq_btn.pressed.connect(func():
				_play_sfx("card_shuffle")
				selected_deck_idx = deck_idx_cap
				card_back_tex = Toon.tex(str(PLAYER_DECKS[selected_deck_idx].get("back_tex", "res://assets/table/card_back.png")))
				_rebuild_collection_view()
				_populate_menu_signs()
			)
			info_vb.add_child(eq_btn)
			UiMotion.attach_hover_lift(card_pan, 1.03)
			deck_row.add_child(card_pan)
	elif collection_tab_idx == 4:
		if is_instance_valid(collection_deck_builder):
			collection_deck_builder.setup_builder(run_profile, lang, card_face_cache)
	else:
		# 10 Tabletop 3D Relics — live 3D SubViewport preview (max 2 equipped)!
		var owned_tr: Array = run_profile.get("table_relics", [])
		for tr_raw in Catalog.TABLE_RELICS:
			var tid := str(tr_raw["id"])
			var tr_loc := Catalog.get_table_relic_loc(tid, lang)
			var is_own := Catalog.is_table_relic_unlocked(run_profile, tid) or (tid in owned_tr)
			var is_eq_r := tid in owned_tr
			var src_r := Catalog.get_unlock_source_label(tid, lang)
			var tid_cap := tid
			collection_grid.add_child(_build_collection_card_slot({
				"key": tid,
				"custom_kind": "table_relic",
				"raw_data": tr_loc,
				"unlocked": is_own,
				"equipped": is_eq_r,
				"mp_badge": true,
				"unlock_source": src_r,
				"tex": null,
				"col": tr_loc.get("col", Color.GOLD),
				"cap": "%dg" % int(tr_loc.get("cost", 24)),
				"title": str(tr_loc.get("name", tid)),
				"sub": _tr("Tabletop Relic • %s", "Stolní relikvie • %s") % [_tr("EQUIPPED (Click to Unequip)" if is_eq_r else ("UNLOCKED — Click to Equip (Max 2)" if is_own else ("Locked • Bazaar: %dg" % int(tr_loc.get("cost", 24)))), "VYBAVENO (Klikni pro odebrání)" if is_eq_r else ("ODEMČENO — Klikni pro výběr (Max 2)" if is_own else ("Zamčeno • Obchod: %dg" % int(tr_loc.get("cost", 24)))))],
				"desc": str(tr_loc.get("desc", "")),
				"on_select": func():
					if is_own:
						var arr: Array = run_profile.get("table_relics", []).duplicate()
						if tid_cap in arr:
							arr.erase(tid_cap)
						else:
							if arr.size() >= 2:
								arr.pop_front()
							arr.append(tid_cap)
						run_profile["table_relics"] = arr
						if run_profile.has("mp_loadout") and run_profile["mp_loadout"] is Dictionary:
							run_profile["mp_loadout"]["table_relics"] = arr.slice(0, 2)
						Catalog.save_profile(run_profile)
						_rebuild_collection_view()
			}))
		# Visual Illustrated Cards for all 5 Blades
		var owned_sw: Array = run_profile.get("unlocked_swords", ["SWORD_IRON"])
		var eq_sw: String = str(run_profile.get("equipped_sword", "SWORD_IRON"))
		for sw_raw in Catalog.SWORD_SKINS:
			var sid := str(sw_raw["id"])
			var sw_art := Catalog.get_sword_art_path(sid)
			if not card_face_cache.has("ARSENAL_" + sw_art) and ResourceLoader.exists(sw_art):
				card_face_cache["ARSENAL_" + sw_art] = Toon.tex(sw_art)
			var sw := Catalog.get_sword_skin_loc(sid, lang)
			var is_own := sid in owned_sw
			var is_eq := (sid == eq_sw)
			collection_grid.add_child(_build_collection_card_slot({
				"key": sid,
				"custom_kind": "blade",
				"raw_data": sw,
				"unlocked": is_own,
				"equipped": is_eq,
				"tex": null,
				"col": sw["trail_col"],
				"cap": "%dg" % int(sw["cost"]),
				"title": "" + str(sw["name"]),
				"sub": _tr("EQUIPPED BLADE", "VYBAVENÁ ČEPEL") if is_eq else (_tr("UNLOCKED — Click to Equip", "ODEMČENO — Klikni pro výběr") if is_own else (_tr("Locked Blade • Bazaar: %d", "Zamčeno • Obchod: %d") % int(sw["cost"]))),
				"desc": str(sw["desc"]),
				"on_select": func():
					if is_own:
						run_profile["equipped_sword"] = sid
						Catalog.save_profile(run_profile)
						_rebuild_collection_view()
			}))

func _build_options_modal() -> void:
	options_layer = CanvasLayer.new()
	options_layer.layer = 12
	add_child(options_layer)

	options_3d = LobbyOptions3DScript.new()
	options_3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options_3d.setup(_get_font(true), _get_font(false))
	options_layer.add_child(options_3d)
	options_3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options_3d.visibility_changed.connect(_sync_modal_3d_suspension)

	options_3d.option_changed.connect(func(key: String, value: Variant):
		match key:
			"language":
				var nl := LialoI18n.normalize_language(str(value))
				game_options["language"] = nl
				LialoI18n.set_language(nl)
				Catalog.save_options(game_options)
				_refresh_options_ui(true)
			"difficulty":
				var nd := str(value)
				if nd in ["traveler", "classic", "master"]:
					run_profile["campaign_difficulty"] = nd
					Catalog.save_profile(run_profile)
					_update_campaign_card(selected_era_idx)
					_refresh_options_ui(false)
			"fullscreen":
				var fs := bool(value)
				game_options["fullscreen"] = fs
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED)
				if not fs:
					DisplayServer.window_set_size(Vector2i(1366, 768))
				Catalog.save_options(game_options)
				_refresh_options_ui(false)
			"visual_mode":
				game_options["visual_mode"] = 3
				Catalog.save_options(game_options)
				_apply_woodcut_mode(3, true)
				_refresh_options_ui(false)
			"graphics_preset":
				var gp_str := GraphicsQuality.normalize_preset(str(value))
				GraphicsQuality.apply_preset(get_viewport(), game_options, gp_str)
				if DisplayServer.get_name() != "headless" and not ("--script" in OS.get_cmdline_args()):
					var vs_p := bool(game_options.get("vsync", true))
					DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vs_p else DisplayServer.VSYNC_DISABLED)
				var fc_p := int(game_options.get("fps_cap", 0))
				Engine.max_fps = fc_p if fc_p > 0 else 0
				Catalog.save_options(game_options)
				_apply_graphics_quality_all()
				_refresh_options_ui(false)
			"high_fx":
				game_options["high_fx"] = bool(value)
				Catalog.save_options(game_options)
				_apply_graphics_quality_all()
				_refresh_options_ui(false)
			"shadow_quality":
				var sq := clampi(int(value), 0, 3)
				game_options["shadow_quality"] = sq
				Catalog.save_options(game_options)
				_apply_shadow_quality_all(sq)
				_refresh_options_ui(false)
			"vsync":
				var vs := bool(value)
				game_options["vsync"] = vs
				if DisplayServer.get_name() != "headless" and not ("--script" in OS.get_cmdline_args()):
					DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vs else DisplayServer.VSYNC_DISABLED)
				Catalog.save_options(game_options)
				_refresh_options_ui(false)
			"fps_cap":
				var fc := int(value)
				game_options["fps_cap"] = fc
				Engine.max_fps = fc if fc > 0 else 0
				Catalog.save_options(game_options)
				_refresh_options_ui(false)
			"camera_shake":
				game_options["camera_shake"] = bool(value)
				Catalog.save_options(game_options)
				_refresh_options_ui(false)
			"screen_vfx":
				game_options["screen_vfx"] = bool(value)
				Catalog.save_options(game_options)
				_refresh_options_ui(false)
			"music_volume":
				game_options["music_volume"] = clampi(int(value), 0, 100)
				Catalog.save_options(game_options)
				_apply_audio_state()
				_refresh_options_ui(false)
			"ambient_volume":
				game_options["ambient_volume"] = clampi(int(value), 0, 100)
				Catalog.save_options(game_options)
				_apply_audio_state()
				_refresh_options_ui(false)
			"game_pace":
				game_options["game_pace"] = str(value)
				UiMotion.set_game_pace(str(value))
				Catalog.save_options(game_options)
				if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("apply_options"):
					_battle_3d_inst.apply_options(game_options)
				_refresh_options_ui(false)
			"turn_timer_sec":
				game_options["turn_timer_sec"] = Catalog.normalize_turn_timer(int(value))
				Catalog.save_options(game_options)
				if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("apply_options"):
					_battle_3d_inst.apply_options(game_options)
				_refresh_options_ui(false)
			"keybindings":
				if value is Dictionary:
					game_options["keybindings"] = (value as Dictionary).duplicate()
					Catalog.apply_keybindings(game_options)
					Catalog.save_options(game_options)
					if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("apply_options"):
						_battle_3d_inst.apply_options(game_options)
					_refresh_options_ui(false)
			"veteran_unlock_all", "playtest_mode":
				game_options[key] = bool(value)
				Catalog.save_options(game_options)
				if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("apply_options"):
					_battle_3d_inst.apply_options(game_options)
				_refresh_options_ui(false)
			"large_text_mode", "colorblind_suits":
				game_options[key] = bool(value)
				run_profile[key] = bool(value)
				Catalog.save_options(game_options)
				Catalog.save_profile(run_profile)
				if key == "large_text_mode" and is_instance_valid(comic_player):
					comic_player.set_large_text_mode(bool(value))
				if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("apply_options"):
					_battle_3d_inst.apply_options(game_options)
				_refresh_options_ui(false)
			"cam_sensitivity":
				game_options["cam_sensitivity"] = float(value)
				Catalog.save_options(game_options)
				_refresh_options_ui(false)
		var ge := get_node_or_null("/root/GameEvents")
		if ge != null:
			ge.emit_signal("options_changed", game_options)
	)
	options_3d.difficulty_toggled.connect(func():
		var cur_d := str(run_profile.get("campaign_difficulty", "traveler"))
		var d_order := ["traveler", "classic", "master"]
		var d_idx := (maxi(0, d_order.find(cur_d)) + 1) % d_order.size()
		run_profile["campaign_difficulty"] = d_order[d_idx]
		Catalog.save_profile(run_profile)
		_update_campaign_card(selected_era_idx)
		_refresh_options_ui(false)
	)
	options_3d.mute_toggled.connect(func():
		_toggle_audio_mute()
		game_options["muted"] = audio_muted
		Catalog.save_options(game_options)
		var ge := get_node_or_null("/root/GameEvents")
		if ge != null:
			ge.emit_signal("options_changed", game_options)
		_refresh_options_ui(false)
	)
	options_3d.volume_changed.connect(func(vol_pct: int):
		_set_audio_volume(vol_pct)
		game_options["sfx_volume"] = vol_pct
		Catalog.save_options(game_options)
		var ge := get_node_or_null("/root/GameEvents")
		if ge != null:
			ge.emit_signal("options_changed", game_options)
		_refresh_options_ui(false)
	)
	options_3d.replay_tutorial_requested.connect(func():
		game_options["tutorial_done"] = false
		Catalog.save_options(game_options)
		options_3d.close_3d()
		_play_transition_to(func(): _launch_era_battle(0, true))
	)
	options_3d.return_requested.connect(func():
		options_3d.close_3d()
		if current_screen == ScreenState.MATCH_3D:
			_switch_to(ScreenState.WORLD_3D)
		elif current_screen == ScreenState.WORLD_3D:
			_switch_to(ScreenState.MAIN_MENU)
	)
	options_3d.close_requested.connect(func():
		if is_instance_valid(options_3d):
			options_3d.close_3d()
	)
	options_3d.sfx_requested.connect(func(sname: String):
		_play_sfx(sname)
	)
	options_3d.report_bug_requested.connect(func():
		_trigger_alpha_bug_report()
	)
	options_3d.reset_progress_requested.connect(func():
		run_profile = Catalog.reset_profile()
		selected_era_idx = 0
		active_region_era_id = "antika"
		_refresh_map_roguelite_hud()
		_refresh_era_storm_clouds()
		_update_campaign_card(0)
		_populate_menu_signs()
		_refresh_options_ui(true)
		_show_alpha_toast(_tr("Alpha progress reset cleanly (backup saved).", "Alpha postup čistě resetován (záloha uložena)."))
	)
	_refresh_options_ui()

func _open_options_modal() -> void:
	_refresh_options_ui(false)
	if is_instance_valid(options_3d):
		options_3d.open_3d()

func _refresh_options_ui(full_rebuild: bool = true) -> void:
	if is_instance_valid(lobby_dev_btn):
		lobby_dev_btn.visible = Catalog.is_dev_tools_enabled()
	if is_instance_valid(lobby_story_dev_btn):
		lobby_story_dev_btn.visible = Catalog.is_dev_tools_enabled()
	if is_instance_valid(lobby_alpha_lbl):
		lobby_alpha_lbl.text = "LIALO • %s • [F12] %s" % [Catalog.ALPHA_VERSION, _tr("Report Bug", "Nahlásit chybu")]
	if is_instance_valid(lobby_quit_btn):
		lobby_quit_btn.text = _tr("QUIT GAME", "UKONČIT HRU")
	if is_instance_valid(lobby_legal_footer):
		lobby_legal_footer.text = _tr("© 2026 Fujira Studios. All Rights Reserved.  •  LIALO", "© 2026 Fujira Studios. Všechna práva vyhrazena. • LIALO")
	if is_instance_valid(map_resume_btn):
		map_resume_btn.text = _tr("▶ Resume Battle", "▶ Pokračovat v bitvě")
		map_resume_btn.tooltip_text = _tr("Resume your auto-saved in-progress duel", "Obnovit rozehraný souboj přesně tam, kde jsi skončil")
	if lobby_options_btn:
		lobby_options_btn.text = ""
		lobby_options_btn.tooltip_text = _tr("OPTIONS", "NASTAVENÍ")
	if is_instance_valid(options_3d):
		var sk := "MAIN_MENU"
		if current_screen == ScreenState.MATCH_3D:
			sk = "MATCH_3D"
		elif current_screen == ScreenState.WORLD_3D:
			sk = "WORLD_3D"
		options_3d.sync_state(game_options, run_profile, audio_muted, audio_volume_pct, sk)
	if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("apply_options"):
		_battle_3d_inst.apply_options(game_options)
	_apply_shadow_quality_all(int(game_options.get("shadow_quality", 2)))
	UiMotion.set_reduced_motion(bool(game_options.get("reduced_motion", false)))
	UiMotion.set_game_pace(str(game_options.get("game_pace", "normal")))
	if full_rebuild:
		_populate_menu_signs()
		_rebuild_collection_view()
		_refresh_map_ui_texts()
		_update_campaign_card(selected_era_idx)
		_refresh_map_roguelite_hud()
		if current_screen == ScreenState.REGION_MAP and not active_region_era_id.is_empty():
			_update_map_synergy_pill(active_region_era_id, str(game_options.get("language", "en")))

func _play_transition_to(on_mid: Callable) -> void:
	if not is_instance_valid(transition_curtain):
		on_mid.call()
		return
	if UiMotion.is_reduced_motion():
		UiMotion.kill_tween(transition_curtain, "transition")
		transition_curtain.visible = false
		transition_curtain.color = Color(0.03, 0.05, 0.04, 0.0)
		on_mid.call()
		return
	transition_curtain.visible = true
	transition_curtain.color = Color(0.03, 0.05, 0.04, 0.0)
	var tw := UiMotion.replace_tween(transition_curtain, "transition")
	tw.tween_property(transition_curtain, "color:a", 0.94, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(on_mid)
	tw.tween_property(transition_curtain, "color:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(transition_curtain):
			transition_curtain.visible = false
	)

func _populate_menu_signs() -> void:
	if not is_instance_valid(signs_box):
		return
	for c in signs_box.get_children():
		c.queue_free()
	menu_sign_visuals.clear()

	# Hero row: CAMPAIGN + ARSENAL side by side (two largest primary buttons!)
	var hero_row := HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation", 22)
	signs_box.add_child(hero_row)

	hero_row.add_child(_create_wooden_sign(
		_tr("CAMPAIGN", "KAMPAŇ"),
		0,
		false,
		Vector2(388, 108),
		42.0,
		36,
		true,
		func():
			_play_sfx("ui_click")
			start_campaign_entry_flow(),
		true
	))

	hero_row.add_child(_create_wooden_sign(
		_tr("ARSENAL", "SBÍRKA KARET"),
		1,
		false,
		Vector2(388, 108),
		40.0,
		32,
		false,
		func():
			_play_sfx("ui_click")
			_open_collection_modal(0)
	))

	# Secondary compact row: TUTORIAL (feature-gated via Catalog.show_lobby_tutorial_btn) + PEDDLER'S SHOP
	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 18)
	signs_box.add_child(sub_row)

	if Catalog.show_lobby_tutorial_btn():
		var tut_sign := _create_wooden_sign(
			_tr("TUTORIAL", "TUTORIÁL"),
			3,
			false,
			Vector2(226, 72),
			28.0,
			20,
			true,
			func():
				_play_sfx("ui_click")
				_open_tutorial_academy(false)
		)
		tut_sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sub_row.add_child(tut_sign)

	var shop_btn_sign := _create_wooden_sign(
		_tr("PEDDLER'S SHOP", "OBCHODNÍKŮV VŮZ"),
		1,
		false,
		Vector2(268, 72),
		28.0,
		19,
		true,
		func():
			_play_sfx("ui_click")
			_open_shop_modal(false)
	)
	shop_btn_sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(shop_btn_sign)

func _create_wooden_sign(label_text: String, icon_idx: int, is_locked: bool, sign_size: Vector2, icon_px: float, title_font_px: int, show_arrow: bool, on_click: Callable, skip_click_anim: bool = false, register_in_menu: bool = true) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = sign_size

	var visual := Control.new()
	visual.set_anchors_preset(Control.PRESET_FULL_RECT)
	visual.pivot_offset = sign_size * 0.5
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.set_meta("phase", float(menu_sign_visuals.size()) * 1.45)
	visual.set_meta("hovered", false)
	holder.add_child(visual)
	if register_in_menu:
		menu_sign_visuals.append(visual)

	var sign_tex := Toon.tex("res://assets/lobby/sign_wood_locked.png" if is_locked else "res://assets/lobby/sign_wood.png")
	if sign_tex:
		var img := TextureRect.new()
		img.texture = sign_tex
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_SCALE
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.add_child(img)
	else:
		visual.draw.connect(func():
			var wood_col := Color(0.28, 0.18, 0.10) if not is_locked else Color(0.18, 0.15, 0.13)
			var border_col := Color(0.62, 0.42, 0.22) if not is_locked else Color(0.35, 0.32, 0.30)
			visual.draw_rect(Rect2(4, 4, sign_size.x - 8, sign_size.y - 8), wood_col, true)
			visual.draw_rect(Rect2(4, 4, sign_size.x - 8, sign_size.y - 8), border_col, false, 3.0)
		)

	# Vycentrovaný obsah [ikona] + NÁZOV + [šípka →] bez nalepenia na okraj
	var content_row := HBoxContainer.new()
	content_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content_row.add_theme_constant_override("separation", 14 if sign_size.y > 95.0 else 10)
	content_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.add_child(content_row)

	if menu_icons_tex and icon_idx >= 0 and icon_idx < 4:
		var atlas := AtlasTexture.new()
		atlas.atlas = menu_icons_tex
		var iw := menu_icons_tex.get_width() / 4.0
		atlas.region = Rect2(iw * float(icon_idx), 0, iw, menu_icons_tex.get_height())
		var icon_rect := TextureRect.new()
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture = atlas
		icon_rect.custom_minimum_size = Vector2(icon_px, icon_px)
		icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_rect.modulate = Color(0.65, 0.62, 0.58) if is_locked else Color.WHITE
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content_row.add_child(icon_rect)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", _get_font(true))
	lbl.add_theme_font_size_override("font_size", title_font_px)
	lbl.add_theme_color_override("font_color", Color(0.64, 0.60, 0.54) if is_locked else Color(0.98, 0.90, 0.72))
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02))
	lbl.add_theme_constant_override("outline_size", 6)
	content_row.add_child(lbl)
	holder.set_meta("label_node", lbl)

	var arrow_bevel: Label = null
	var arrow_lbl: Label = null
	if show_arrow and not is_locked:
		var arrow_holder := Control.new()
		arrow_holder.custom_minimum_size = Vector2(32, sign_size.y)
		arrow_holder.size_flags_vertical = Control.SIZE_FILL
		arrow_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Lowered, wood-carved chisel groove arrow aligned with the LialoDisplay baseline
		arrow_bevel = Label.new()
		arrow_bevel.text = "➜"
		arrow_bevel.set_anchors_preset(Control.PRESET_FULL_RECT)
		arrow_bevel.offset_left = 3.0
		arrow_bevel.offset_top = 7.0
		arrow_bevel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		arrow_bevel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow_bevel.add_theme_font_size_override("font_size", int(float(title_font_px) * 0.78))
		arrow_bevel.add_theme_color_override("font_color", Color(0.72, 0.54, 0.28, 0.72))
		arrow_holder.add_child(arrow_bevel)

		arrow_lbl = Label.new()
		arrow_lbl.text = "➜"
		arrow_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		arrow_lbl.offset_left = 2.0
		arrow_lbl.offset_top = 5.0
		arrow_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		arrow_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow_lbl.add_theme_font_size_override("font_size", int(float(title_font_px) * 0.78))
		arrow_lbl.add_theme_color_override("font_color", Color(0.13, 0.07, 0.02, 0.94))
		arrow_lbl.add_theme_color_override("font_outline_color", Color(0.58, 0.40, 0.18, 0.65))
		arrow_lbl.add_theme_constant_override("outline_size", 2)
		arrow_holder.add_child(arrow_lbl)
		content_row.add_child(arrow_holder)

	var btn := Button.new()
	btn.flat = true
	btn.disabled = is_locked
	btn.text = ""
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	var empty_sb := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_sb)
	btn.add_theme_stylebox_override("hover", empty_sb)
	btn.add_theme_stylebox_override("pressed", empty_sb)
	btn.add_theme_stylebox_override("disabled", empty_sb)
	btn.add_theme_stylebox_override("focus", empty_sb)

	btn.mouse_entered.connect(func():
		visual.set_meta("hovered", true)
		_play_sfx("ui_hover", -10.0)
		var tw := visual.create_tween().set_parallel(true)
		if is_locked:
			tw.tween_property(visual, "rotation_degrees", 1.8, 0.06)
			tw.chain().tween_property(visual, "rotation_degrees", -1.8, 0.07)
			tw.chain().tween_property(visual, "rotation_degrees", 0.0, 0.08)
		else:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
			tw.tween_property(visual, "scale", Vector2(1.05, 1.05), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(visual, "modulate", Color(1.12, 1.08, 1.02, 1.0), 0.16)
			tw.tween_property(visual, "rotation_degrees", -1.1, 0.12)
			if arrow_lbl:
				arrow_lbl.add_theme_color_override("font_color", Color(0.24, 0.13, 0.03, 0.96))
				arrow_lbl.add_theme_color_override("font_outline_color", Color(0.98, 0.78, 0.36, 0.85))
				tw.tween_property(arrow_lbl, "offset_left", 7.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				if arrow_bevel:
					tw.tween_property(arrow_bevel, "offset_left", 8.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		visual.set_meta("hovered", false)
		if not is_locked:
			lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.72))
		var tw := visual.create_tween().set_parallel(true)
		tw.tween_property(visual, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(visual, "modulate", Color.WHITE, 0.18)
		if arrow_lbl:
			arrow_lbl.add_theme_color_override("font_color", Color(0.13, 0.07, 0.02, 0.94))
			arrow_lbl.add_theme_color_override("font_outline_color", Color(0.58, 0.40, 0.18, 0.65))
			tw.tween_property(arrow_lbl, "offset_left", 2.0, 0.16).set_trans(Tween.TRANS_QUAD)
			if arrow_bevel:
				tw.tween_property(arrow_bevel, "offset_left", 3.0, 0.16).set_trans(Tween.TRANS_QUAD)
	)
	btn.pressed.connect(func():
		_play_sfx("ui_click", -5.5)
		if skip_click_anim:
			visual.scale = Vector2.ONE
			visual.rotation_degrees = 0.0
			on_click.call()
			return
		var tw := visual.create_tween().set_parallel(true)
		tw.tween_property(visual, "scale", Vector2(1.09, 1.09) if show_arrow else Vector2(0.97, 0.97), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if arrow_lbl:
			tw.tween_property(arrow_lbl, "offset_left", 26.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tw.tween_property(arrow_lbl, "modulate:a", 0.0, 0.14)
		tw.chain().tween_callback(func():
			if is_instance_valid(visual):
				visual.scale = Vector2.ONE
			if is_instance_valid(arrow_lbl):
				arrow_lbl.offset_left = 2.0
				arrow_lbl.modulate.a = 1.0
		)
		on_click.call()
	)
	holder.add_child(btn)
	return holder

# ----------------------------------------------------------------------------
# LOBBY KARTOVÉ ANIMÁCIE (7 striedajúcich sa epických 2D animácií s väčšími kartami!)
# 0: Solitaire kaskáda so stopou            1: Anatomické rukavice miešajú karty
# 2: Levitujúci dvojitý astroláb            3: Krupiérske rozdávanie
# 4: Kartový víchor cez stôl                5: 2D Rytíř přeskočí z karty do druhé a bojuje!
# 6: 2D Alchymistický souboj Draka a Mága mezi kartami!
# ----------------------------------------------------------------------------
const LOBBY_PHASE_DUR := 7.0
const LOBBY_PHASE_CNT := 7

func _spawn_lobby_intro_cards(vp: Vector2) -> void:
	lobby_intro_cards.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 202611
	var cen := Vector2(vp.x * 0.5, vp.y * 0.56)
	for i in range(28):
		var side := -1.0 if (i % 2 == 0) else 1.0
		var tier := float(i % 7) / 6.0
		var target_x := cen.x + side * lerpf(135.0, vp.x * 0.45, tier) + rng.randf_range(-28.0, 28.0)
		var ground_y := lerpf(vp.y * 0.62, vp.y * 0.88, rng.randf_range(0.0, 1.0))
		lobby_intro_cards.append({
			"origin": cen + Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-16.0, 16.0)),
			"target_x": target_x,
			"ground_y": ground_y,
			"peak_y": rng.randf_range(vp.y * 0.14, vp.y * 0.42),
			"delay": float(i) * 0.022,
			"dur": rng.randf_range(0.68, 0.94),
			"hop_amp": rng.randf_range(44.0, 88.0),
			"rot_start": rng.randf_range(-1.8, 1.8),
			"rot_end": side * rng.randf_range(0.10, 0.55),
			"flip_spd": rng.randf_range(4.5, 8.5),
			"suit": LOBBY_SUITS[i % LOBBY_SUITS.size()],
			"rank": _pick_lobby_card_rank(i),
		})

func _draw_lobby_sun_backdrop() -> void:
	if not is_instance_valid(lobby_sun_canvas):
		return
	var rect := lobby_sun_canvas.get_viewport_rect()
	var w := maxf(1.0, rect.size.x)
	var h := maxf(1.0, rect.size.y)
	var t := Time.get_ticks_msec() * 0.001

	var sun_prog := 1.0
	if lobby_intro_active:
		sun_prog = ease(clampf(lobby_intro_time / 0.55, 0.0, 1.0), 0.36)

	var sun_y_uv := lerpf(0.52, 0.255, sun_prog)
	if is_instance_valid(lobby_tavern_bg_rect) and lobby_tavern_bg_mat:
		lobby_tavern_bg_mat.set_shader_parameter("aspect_ratio", w / h)
		lobby_tavern_bg_mat.set_shader_parameter("intro_prog", sun_prog)
		lobby_tavern_bg_mat.set_shader_parameter("reduced_motion", 1.0 if UiMotion.is_reduced_motion() else 0.0)
		var m_pos := lobby_sun_canvas.get_viewport().get_mouse_position()
		var p_off := Vector2(clampf(m_pos.x / w - 0.5, -0.5, 0.5), clampf(m_pos.y / h - 0.5, -0.5, 0.5))
		lobby_tavern_bg_mat.set_shader_parameter("parallax_offset", p_off)
	if is_instance_valid(lobby_sun_rect) and lobby_sun_mat:
		lobby_sun_rect.visible = sun_prog > 0.01
		lobby_sun_mat.set_shader_parameter("sun_prog", sun_prog)
		lobby_sun_mat.set_shader_parameter("sun_center_uv", Vector2(0.5, sun_y_uv))
		lobby_sun_mat.set_shader_parameter("aspect_ratio", w / h)

	if sun_prog <= 0.01:
		return

	# Gentle rising golden ember dust motes floating over the smooth GPU sun bloom
	for m_i in range(28):
		var mx := fmod(float(m_i) * 97.3 + sin(t * 0.7 + float(m_i)) * 28.0, w)
		var my_u := 1.0 - fmod(t * (0.04 + fmod(float(m_i) * 0.013, 0.04)) + float(m_i) * 0.11, 1.0)
		var my := my_u * h
		var ma := sin(my_u * PI) * 0.44 * sun_prog
		var mr := 1.3 + fmod(float(m_i) * 0.55, 1.8)
		lobby_sun_canvas.draw_circle(Vector2(mx, my), mr * 1.9, Color(1.0, 0.80, 0.34, ma * 0.25))
		lobby_sun_canvas.draw_circle(Vector2(mx, my), mr, Color(1.0, 0.88, 0.48, ma))

func _pick_lobby_card_rank(seed_idx: int = -1) -> String:
	var pc_list: Array = Catalog.POWER_CARDS
	if seed_idx >= 0:
		if (seed_idx % 5 == 0) and not pc_list.is_empty():
			var item: Dictionary = pc_list[int(seed_idx / 5) % pc_list.size()]
			return str(item.get("id", "7"))
		return str(LOBBY_RANKS[(seed_idx * 3) % LOBBY_RANKS.size()])
	if (randi() % 5 == 0) and not pc_list.is_empty():
		var r_item: Dictionary = pc_list[randi() % pc_list.size()]
		return str(r_item.get("id", "7"))
	return str(LOBBY_RANKS[randi() % LOBBY_RANKS.size()])

func _refresh_lobby_splash_btn() -> void:
	pass

func _update_lobby_card_animations(delta: float) -> void:
	if lobby_intro_active:
		if UiMotion.is_reduced_motion():
			lobby_intro_active = false
			lobby_intro_time = 3.5
			if is_instance_valid(lobby_dark_veil):
				lobby_dark_veil.visible = false
		else:
			lobby_intro_time += delta
			if is_instance_valid(lobby_dark_veil):
				var veil_a := clampf(1.0 - lobby_intro_time / 0.38, 0.0, 0.88)
				lobby_dark_veil.color.a = veil_a
				lobby_dark_veil.visible = (veil_a > 0.01)
			if lobby_intro_time >= 0.78:
				lobby_intro_active = false
				if is_instance_valid(lobby_dark_veil):
					lobby_dark_veil.visible = false

	if is_instance_valid(lobby_sun_canvas):
		lobby_sun_canvas.queue_redraw()

	var vp := lobby_fx_canvas.get_viewport_rect().size if lobby_fx_canvas else Vector2(1280, 720)
	if lobby_choreographer != null:
		lobby_anim_time += delta
		var swapped: bool = lobby_choreographer.advance(delta, vp, self)
		if swapped:
			_refresh_lobby_splash_btn()
			if str(lobby_choreographer.current_choreo.get("engine", "")) == "riffle":
				_play_sfx("card_shuffle", -11.0, 0.98)

	if lobby_fx_canvas:
		lobby_fx_canvas.queue_redraw()

func _draw_lobby_card_showcase() -> void:
	if not lobby_fx_canvas:
		return
	var rect := lobby_fx_canvas.get_viewport_rect()
	var w := rect.size.x
	var h := rect.size.y
	var card_sz := Vector2(124.0, 178.0)

	# Staggered burst cards settle and fade smoothly within 0.0s -> 0.75s (zero pop-off at 0.78s)
	if lobby_intro_active and lobby_intro_time < 0.75 and not UiMotion.is_reduced_motion():
		var burst_fade := clampf((0.75 - lobby_intro_time) / 0.30, 0.0, 1.0)
		for ic in lobby_intro_cards:
			var t_c := lobby_intro_time - float(ic["delay"])
			if t_c <= 0.0:
				continue
			var dur := minf(float(ic["dur"]), 0.65)
			var u := clampf(t_c / maxf(0.05, dur), 0.0, 1.0)
			var eu := ease(u, 0.42)
			var px := lerpf(ic["origin"].x, float(ic["target_x"]), eu)
			var py := 0.0
			if u < 0.72:
				var arc_u := u / 0.72
				py = lerpf(ic["origin"].y, float(ic["ground_y"]), arc_u) - sin(arc_u * PI) * (float(ic["ground_y"]) - float(ic["peak_y"]))
			else:
				var bu := (u - 0.72) / 0.28
				var hop := absf(sin(bu * PI * 2.0)) * (1.0 - bu * 0.55) * float(ic["hop_amp"])
				py = float(ic["ground_y"]) - hop
			var rot_c := lerpf(float(ic["rot_start"]), float(ic["rot_end"]), eu)
			var flip_c := cos(t_c * float(ic["flip_spd"]))
			var sc_c := lerpf(0.32, 1.08, ease(clampf(u * 1.4, 0.0, 1.0), 0.35))
			_draw_lobby_card(Vector2(px, py), card_sz * sc_c, rot_c, flip_c, ic["suit"], str(ic["rank"]), 0.96 * burst_fade)

	if lobby_choreographer != null:
		var pt: float = lobby_choreographer.phase_time
		var fade := clampf(pt / 0.50, 0.0, 1.0) * clampf((LobbyChoreoScript.PHASE_DUR - pt) / 0.65, 0.0, 1.0)
		var slide_y := 0.0
		if lobby_intro_active and not UiMotion.is_reduced_motion():
			# Unified 0.0s -> 0.75s ease-out fade + gentle slide (max ~0.044 alpha delta per 60 FPS frame)
			var intro_u := clampf(lobby_intro_time / 0.75, 0.0, 1.0)
			var eased_u := 1.0 - (1.0 - intro_u) * (1.0 - intro_u)
			fade *= eased_u
			slide_y = (1.0 - eased_u) * 26.0
		if slide_y > 0.01:
			lobby_fx_canvas.draw_set_transform(Vector2(0.0, slide_y), 0.0, Vector2.ONE)
		lobby_choreographer.draw(lobby_fx_canvas, self, w, h, fade, card_sz)
		if slide_y > 0.01:
			lobby_fx_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_lobby_card(pos: Vector2, size: Vector2, rot: float, flip_cos: float, suit: Dictionary, rank: String, alpha: float, override_tex: Texture2D = null) -> void:
	if alpha <= 0.02:
		return
	var sx := maxf(0.06, absf(flip_cos))
	lobby_fx_canvas.draw_set_transform(pos, rot, Vector2(sx, 1.0))

	var hw := size.x * 0.5
	var hh := size.y * 0.5
	var rect := Rect2(-hw, -hh, size.x, size.y)
	var is_power := rank.begins_with("SPEC_")

	# Hlboký chiaroscuro tieň pod kartou (+ arkánová žiara pre Power Cards)
	lobby_fx_canvas.draw_rect(Rect2(-hw + 7.0, -hh + 9.0, size.x, size.y), Color(0.0, 0.0, 0.0, 0.42 * alpha))
	if is_power and flip_cos >= 0.0:
		lobby_fx_canvas.draw_rect(rect.grow(3.5), Color(0.95, 0.72, 0.22, 0.38 * alpha), false, 3.0)

	var key := rank if is_power else ("%s_%s" % [suit["id"], rank])
	var face_tex: Texture2D = override_tex
	if face_tex == null:
		face_tex = card_face_cache.get(key, null) as Texture2D
		if face_tex == null:
			var lp := "res://assets/cards/%s.png" % key
			if ResourceLoader.exists(lp):
				face_tex = Toon.tex(lp)
				if face_tex != null:
					card_face_cache[key] = face_tex
	if flip_cos >= 0.0:
		if face_tex != null:
			lobby_fx_canvas.draw_texture_rect(face_tex, rect, false, Color(1, 1, 1, alpha))
			var rim_col := Color(0.96, 0.78, 0.28, 0.88 * alpha) if is_power else Color(0.22, 0.15, 0.09, 0.92 * alpha)
			lobby_fx_canvas.draw_rect(rect, rim_col, false, 2.4 if is_power else 2.0)
		else:
			# Rovnaký dizajn karty ako v hre (bez generovania nových kariet)
			lobby_fx_canvas.draw_rect(rect, Color(0.95, 0.92, 0.85, alpha))
			lobby_fx_canvas.draw_rect(rect, Color(0.14, 0.11, 0.08, alpha), false, 2.6)
			lobby_fx_canvas.draw_rect(Rect2(-hw + 6, -hh + 6, size.x - 12, size.y - 12), Color(suit["col"].r, suit["col"].g, suit["col"].b, 0.75 * alpha), false, 2.0)
			if sx > 0.25:
				var df := _get_font(true)
				var c_col := Color(suit["col"].r, suit["col"].g, suit["col"].b, alpha)
				var crest_t := suit_crest_cache.get(str(suit["id"]), null) as Texture2D
				if crest_t != null:
					var top_c_sz := Vector2(size.x * 0.24, size.x * 0.24)
					lobby_fx_canvas.draw_texture_rect(crest_t, Rect2(Vector2(-hw + 8, -hh + 8), top_c_sz), false, Color(1, 1, 1, alpha))
					lobby_fx_canvas.draw_string(df, Vector2(-hw + 12 + top_c_sz.x, -hh + 28), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size.x * 0.21), c_col)
					var mid_c_sz := Vector2(size.x * 0.52, size.x * 0.52)
					lobby_fx_canvas.draw_texture_rect(crest_t, Rect2(-mid_c_sz * 0.5 + Vector2(0, 6), mid_c_sz), false, Color(1, 1, 1, alpha))
				else:
					lobby_fx_canvas.draw_string(df, Vector2(-hw + 10, -hh + 28), str(suit["sym"]) + rank, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size.x * 0.21), c_col)
					lobby_fx_canvas.draw_string(df, Vector2(-hw, 14), str(suit["sym"]), HORIZONTAL_ALIGNMENT_CENTER, size.x, int(size.x * 0.38), c_col)
	else:
		if card_back_tex:
			lobby_fx_canvas.draw_texture_rect(card_back_tex, rect, false, Color(1, 1, 1, alpha))
			lobby_fx_canvas.draw_rect(rect, Color(0.10, 0.08, 0.06, alpha), false, 2.6)
		else:
			lobby_fx_canvas.draw_rect(rect, Color(0.18, 0.22, 0.34, alpha))
			lobby_fx_canvas.draw_rect(rect, Color(0.85, 0.68, 0.30, alpha), false, 2.6)

	lobby_fx_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_stylized_gloved_hand(pos: Vector2, side_dir: float, alpha: float, anim_t: float = 0.0) -> void:
	if alpha <= 0.02:
		return
	var wrist_flex := sin(anim_t * 14.0) * 0.055
	lobby_fx_canvas.draw_set_transform(pos, side_dir * (-0.14 + wrist_flex), Vector2(side_dir * 1.24, 1.24))

	var leather := Color(0.50, 0.33, 0.19, alpha)
	var leather_hi := Color(0.67, 0.47, 0.29, alpha)
	var leather_sh := Color(0.31, 0.19, 0.11, alpha)
	var leather_deep := Color(0.21, 0.13, 0.08, alpha)
	var cuff_col := Color(0.25, 0.16, 0.11, alpha)
	var cuff_hi := Color(0.38, 0.25, 0.16, alpha)
	var sleeve_col := Color(0.14, 0.17, 0.22, alpha)
	var sleeve_sh := Color(0.08, 0.10, 0.14, alpha)
	var brass := Color(0.92, 0.74, 0.30, alpha)
	var brass_hi := Color(1.0, 0.90, 0.56, alpha)
	var ink := Color(0.06, 0.04, 0.03, alpha)
	var shadow := Color(0.0, 0.0, 0.0, 0.36 * alpha)

	# 0. Hlboký vrhnutý chiaroscuro tieň pod celou rukavicou a prstami
	var drop_shadow := PackedVector2Array([
		Vector2(-168, -14), Vector2(-42, -28), Vector2(36, -24),
		Vector2(76, -8), Vector2(72, 42), Vector2(18, 52), Vector2(-164, 38)
	])
	lobby_fx_canvas.draw_colored_polygon(drop_shadow, shadow)

	# 1. Prešívaný rukáv kabátca so záhybmi látky a drevorezovým šrafovaním
	var sleeve := PackedVector2Array([
		Vector2(-175, -25), Vector2(-135, -29), Vector2(-96, -31),
		Vector2(-94, 31), Vector2(-135, 29), Vector2(-175, 26)
	])
	lobby_fx_canvas.draw_colored_polygon(sleeve, sleeve_col)
	var sleeve_fold := PackedVector2Array([
		Vector2(-175, 6), Vector2(-95, 10), Vector2(-94, 31), Vector2(-175, 26)
	])
	lobby_fx_canvas.draw_colored_polygon(sleeve_fold, sleeve_sh)
	for h_i in range(6):
		var hx := -166.0 + float(h_i) * 12.0
		lobby_fx_canvas.draw_line(Vector2(hx, -24), Vector2(hx + 8.0, 24), Color(0.22, 0.26, 0.33, 0.45 * alpha), 1.6)
		lobby_fx_canvas.draw_line(Vector2(hx + 4.0, 8), Vector2(hx - 4.0, 26), ink, 1.4)
	lobby_fx_canvas.draw_polyline(sleeve + PackedVector2Array([sleeve[0]]), ink, 2.8)

	# 2. Dvojvrstvová zvonová kožená manžeta (gauntlet cuff) s remienkami, prackami a mosadznými nitmi
	var cuff_poly := PackedVector2Array([
		Vector2(-116, -36), Vector2(-78, -41), Vector2(-38, -38),
		Vector2(-32, 0), Vector2(-37, 38), Vector2(-78, 39), Vector2(-114, 33)
	])
	lobby_fx_canvas.draw_colored_polygon(cuff_poly, cuff_col)
	var cuff_top_hi := PackedVector2Array([
		Vector2(-112, -33), Vector2(-78, -38), Vector2(-40, -35),
		Vector2(-40, -12), Vector2(-110, -10)
	])
	lobby_fx_canvas.draw_colored_polygon(cuff_top_hi, cuff_hi)
	var cuff_bot_sh := PackedVector2Array([
		Vector2(-112, 10), Vector2(-38, 12), Vector2(-37, 37), Vector2(-114, 33)
	])
	lobby_fx_canvas.draw_colored_polygon(cuff_bot_sh, leather_deep)

	# Zdobené mosadzné lemovanie manžety + dvojica kožených sťahovacích remienkov s prackami
	lobby_fx_canvas.draw_polyline(PackedVector2Array([Vector2(-108, -30), Vector2(-78, -34), Vector2(-43, -32)]), brass, 2.4)
	lobby_fx_canvas.draw_polyline(PackedVector2Array([Vector2(-108, 27), Vector2(-78, 32), Vector2(-42, 31)]), brass, 2.2)
	for st_i in range(2):
		var sx := -92.0 + float(st_i) * 34.0
		var strap_r := Rect2(sx - 5.0, -37.0, 10.0, 74.0)
		lobby_fx_canvas.draw_rect(strap_r, leather_deep)
		lobby_fx_canvas.draw_rect(strap_r, ink, false, 1.8)
		# Mosadzná pracka s jazýčkom
		var b_rect := Rect2(sx - 7.0, 6.0, 14.0, 16.0)
		lobby_fx_canvas.draw_rect(b_rect, brass, false, 2.4)
		lobby_fx_canvas.draw_line(Vector2(sx - 6.0, 14.0), Vector2(sx + 5.0, 14.0), brass_hi, 2.0)
		# Mosadzný nit hore
		lobby_fx_canvas.draw_circle(Vector2(sx, -20.0), 4.2, ink)
		lobby_fx_canvas.draw_circle(Vector2(sx, -20.0), 3.0, brass)
		lobby_fx_canvas.draw_circle(Vector2(sx - 0.8, -20.8), 1.2, brass_hi)
	lobby_fx_canvas.draw_polyline(cuff_poly + PackedVector2Array([cuff_poly[0]]), ink, 3.0)

	# 3. Anatomicky tvarovaná dlaň & chrbát ruky (metacarpus, hypothenar oblúk, chrbtový chránič a šľachy)
	var palm := PackedVector2Array([
		Vector2(-40, -34), Vector2(-8, -38), Vector2(24, -35), Vector2(36, -24),
		Vector2(39, 4), Vector2(34, 28), Vector2(16, 40), Vector2(-18, 39), Vector2(-39, 32)
	])
	lobby_fx_canvas.draw_colored_polygon(palm, leather)
	var palm_hi := PackedVector2Array([
		Vector2(-35, -29), Vector2(-6, -34), Vector2(22, -31),
		Vector2(30, -16), Vector2(12, -4), Vector2(-32, -6)
	])
	lobby_fx_canvas.draw_colored_polygon(palm_hi, leather_hi)
	var palm_sh := PackedVector2Array([
		Vector2(-36, 14), Vector2(35, 10), Vector2(33, 28),
		Vector2(16, 40), Vector2(-18, 39), Vector2(-39, 32)
	])
	lobby_fx_canvas.draw_colored_polygon(palm_sh, leather_sh)

	# Všitý chrbtový kožený štítok s prešívaním a 3 anatomickými šľachovými líniami
	var dorsal_patch := PackedVector2Array([
		Vector2(-28, -22), Vector2(14, -23), Vector2(22, 0), Vector2(12, 22), Vector2(-28, 20)
	])
	lobby_fx_canvas.draw_colored_polygon(dorsal_patch, leather_sh)
	lobby_fx_canvas.draw_polyline(dorsal_patch + PackedVector2Array([dorsal_patch[0]]), ink, 1.8)
	for td_i in range(3):
		var ty := -12.0 + float(td_i) * 12.0
		lobby_fx_canvas.draw_line(Vector2(-20, ty), Vector2(18, ty - 1.5), leather_deep, 2.4)
		lobby_fx_canvas.draw_line(Vector2(-20, ty - 1.5), Vector2(16, ty - 3.0), leather_hi, 1.3)
	# Drevorezové tieňovacie vrásky na zápästí
	for wr_i in range(4):
		var wx := -36.0 + float(wr_i) * 3.5
		lobby_fx_canvas.draw_arc(Vector2(wx, 0.0), 26.0, -0.85, 0.85, 10, ink, 1.4)
	lobby_fx_canvas.draw_polyline(palm + PackedVector2Array([palm[0]]), ink, 3.0)

	# 4. Štyri 3-článkové artikulované prsty (Index, Middle, Ring, Pinky) s hánkami MCP, PIP, DIP a nechtovými špičkami
	var finger_ys := [-25.0, -9.5, 6.5, 22.0]
	var finger_lens := [44.0, 50.0, 46.0, 36.0]
	var finger_thicks := [11.2, 11.8, 11.0, 9.4]
	for f_i in range(4):
		var wave := sin(anim_t * 15.0 + float(f_i) * 1.05)
		var fy := float(finger_ys[f_i])
		var flen := float(finger_lens[f_i])
		var thick := float(finger_thicks[f_i])
		var base_x := 30.0 - absf(float(f_i) - 1.2) * 2.5

		var p0 := Vector2(base_x, fy)
		var a1 := -0.10 + float(f_i) * 0.055 + wave * 0.11
		var a2 := a1 + 0.16 + wave * 0.14
		var a3 := a2 + 0.18 + wave * 0.10
		var l1 := flen * 0.44
		var l2 := flen * 0.33
		var l3 := flen * 0.25
		var p1 := p0 + Vector2(cos(a1), sin(a1)) * l1
		var p2 := p1 + Vector2(cos(a2), sin(a2)) * l2
		var p3 := p2 + Vector2(cos(a3), sin(a3)) * l3

		var seg_col := leather if f_i < 2 else leather_sh
		var seg_hi := leather_hi if f_i < 2 else leather

		# Hánka MCP s mosadzným nitom
		lobby_fx_canvas.draw_circle(p0, thick * 0.58, ink)
		lobby_fx_canvas.draw_circle(p0, thick * 0.46, seg_hi)
		lobby_fx_canvas.draw_circle(p0 + Vector2(-2.0, -1.0), 2.4, brass)

		# 1. článok (Proximálna falanga)
		lobby_fx_canvas.draw_line(p0, p1, ink, thick + 3.4)
		lobby_fx_canvas.draw_line(p0, p1, seg_col, thick)
		lobby_fx_canvas.draw_line(p0 + Vector2(0, -thick * 0.24), p1 + Vector2(0, -thick * 0.22), seg_hi, thick * 0.35)

		# Kĺb PIP s koženými záhybmi
		lobby_fx_canvas.draw_circle(p1, thick * 0.48, ink)
		lobby_fx_canvas.draw_circle(p1, thick * 0.38, leather_deep)

		# 2. článok (Stredná falanga)
		var t2 := thick * 0.88
		lobby_fx_canvas.draw_line(p1, p2, ink, t2 + 3.2)
		lobby_fx_canvas.draw_line(p1, p2, seg_col, t2)
		lobby_fx_canvas.draw_line(p1 + Vector2(0, -t2 * 0.24), p2 + Vector2(0, -t2 * 0.22), seg_hi, t2 * 0.34)

		# Kĺb DIP
		lobby_fx_canvas.draw_circle(p2, t2 * 0.44, ink)
		lobby_fx_canvas.draw_circle(p2, t2 * 0.34, leather_deep)

		# 3. článok (Distálna falanga + zaoblená špička prsta a nechtové lôžko)
		var t3 := thick * 0.76
		lobby_fx_canvas.draw_line(p2, p3, ink, t3 + 3.0)
		lobby_fx_canvas.draw_line(p2, p3, seg_col, t3)
		lobby_fx_canvas.draw_circle(p3, t3 * 0.56, ink)
		lobby_fx_canvas.draw_circle(p3, t3 * 0.42, seg_hi)
		# Nechtový / švový detail na špičke
		var dir3 := (p3 - p2).normalized()
		var n_pos := p3 - dir3 * 2.0
		lobby_fx_canvas.draw_circle(n_pos, t3 * 0.26, leather_deep)

	# 5. Svalnatý vankúšik palca (Thenar eminence) + 3-článkový palec ohýbajúci vrchnú hranu kariet pri miešaní!
	var thenar_poly := PackedVector2Array([
		Vector2(-28, -18), Vector2(-18, -36), Vector2(6, -38),
		Vector2(12, -20), Vector2(-6, -8)
	])
	lobby_fx_canvas.draw_colored_polygon(thenar_poly, leather_hi)
	lobby_fx_canvas.draw_polyline(thenar_poly + PackedVector2Array([thenar_poly[0]]), ink, 2.2)

	var riffle_flick := sin(anim_t * 15.0) * 5.5
	var th0 := Vector2(-10.0, -28.0)
	var th1 := Vector2(10.0, -45.0 + riffle_flick * 0.35)
	var th2 := Vector2(31.0, -53.0 + riffle_flick * 0.85)
	var th3 := Vector2(46.0, -51.0 + riffle_flick * 1.15)

	# Metakarpálny a proximálny článok palca
	lobby_fx_canvas.draw_line(th0, th1, ink, 17.5)
	lobby_fx_canvas.draw_line(th0, th1, leather_hi, 13.5)
	lobby_fx_canvas.draw_circle(th1, 7.6, ink)
	lobby_fx_canvas.draw_circle(th1, 5.8, leather_deep)

	lobby_fx_canvas.draw_line(th1, th2, ink, 15.2)
	lobby_fx_canvas.draw_line(th1, th2, leather, 11.4)
	lobby_fx_canvas.draw_line(th1 + Vector2(0, -3), th2 + Vector2(0, -3), leather_hi, 4.0)
	lobby_fx_canvas.draw_circle(th2, 6.8, ink)
	lobby_fx_canvas.draw_circle(th2, 5.0, leather_deep)

	# Distálna špička palca s nechtom
	lobby_fx_canvas.draw_line(th2, th3, ink, 13.4)
	lobby_fx_canvas.draw_line(th2, th3, leather, 9.8)
	lobby_fx_canvas.draw_circle(th3, 6.2, ink)
	lobby_fx_canvas.draw_circle(th3, 4.6, leather_hi)
	lobby_fx_canvas.draw_circle(th3 + Vector2(-1.5, -1.2), 2.4, cuff_hi)

	lobby_fx_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_lobby_sheet_frame(
	tex: Texture2D,
	frame_idx: int,
	cols: int,
	rows: int,
	pos: Vector2,
	draw_size: Vector2,
	rot: float,
	flip_x: bool,
	modulate: Color
) -> void:
	if tex == null or modulate.a <= 0.02:
		return
	var total := maxi(1, cols * rows)
	var safe_idx := posmod(frame_idx, total)
	var col := safe_idx % cols
	var row := int(safe_idx / cols)
	var tw := tex.get_width()
	var th := tex.get_height()
	if tw <= 0 or th <= 0:
		return
	var cell_w := float(tw) / float(cols)
	var cell_h := float(th) / float(rows)
	var src := Rect2(float(col) * cell_w + 1.5, float(row) * cell_h + 1.5, cell_w - 3.0, cell_h - 3.0)
	lobby_fx_canvas.draw_set_transform(pos, rot, Vector2(-1.0 if flip_x else 1.0, 1.0))
	lobby_fx_canvas.draw_texture_rect_region(tex, Rect2(-draw_size * 0.5, draw_size), src, modulate)
	lobby_fx_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_lobby_card_jump_duel(
	w: float,
	h: float,
	phase_t: float,
	fade: float,
	card_sz: Vector2,
	left_suit: Dictionary,
	left_rank: String,
	left_key: String,
	right_suit: Dictionary,
	right_rank: String,
	right_key: String,
	atk_sheet: Texture2D,
	def_sheet: Texture2D,
	left_aura: Color,
	right_aura: Color,
	slash_tint: Color
) -> void:
	## Draws authentic 2D woodcut cutout fighters leaping out of left_key card into right_key card at ~4.8 stepped FPS.
	const STEP_FPS := 4.8
	var reduced_lobby := UiMotion.is_reduced_motion()
	var osc_lobby := 0.0 if reduced_lobby else 1.0
	var step_t := floorf(phase_t * STEP_FPS) / STEP_FPS
	var enter := 1.0 if reduced_lobby else ease(clampf(phase_t / 0.55, 0.0, 1.0), 0.38)
	var hero_sz := card_sz * 1.46
	var sprite_sz := Vector2(hero_sz.x * 0.80, hero_sz.x * 0.80)

	# Semicircle of spectator tavern cards (fade smoothly when edge-on so no thin vertical slivers appear)
	for bg_i in range(10):
		var u_bg := float(bg_i) / 9.0
		var ang_bg := lerpf(-2.45, -0.69, u_bg)
		var bg_pos := Vector2(w * 0.5 + cos(ang_bg) * w * 0.43, h * 0.48 + sin(ang_bg) * h * 0.28 + sin(phase_t * 2.2 + float(bg_i)) * 7.0 * osc_lobby)
		var bg_rot := (u_bg - 0.5) * 0.55
		var bg_fc := 1.0 if reduced_lobby else cos(phase_t * 1.4 + float(bg_i))
		var bg_edge_fade := clampf((absf(bg_fc) - 0.16) / 0.30, 0.0, 1.0)
		_draw_lobby_card(bg_pos, card_sz * 0.78, bg_rot, bg_fc, LOBBY_SUITS[bg_i % 4], _pick_lobby_card_rank(bg_i + 2), 0.32 * fade * bg_edge_fade)

	var left_base := Vector2(lerpf(-180.0, w * 0.25, enter), h * 0.56 + sin(phase_t * 2.8) * 4.0 * osc_lobby)
	var right_base := Vector2(lerpf(w + 180.0, w * 0.75, enter), h * 0.56 + cos(phase_t * 2.8) * 4.0 * osc_lobby)

	var left_recoil := Vector2.ZERO
	var right_recoil := Vector2.ZERO
	var left_rot := -0.08
	var right_rot := 0.08
	var clash_active := false
	var duel_step := 0
	var clash_intensity := 0.0
	var strike_phase := 0.0

	if phase_t >= 0.68 and phase_t < 1.05:
		var push := sin(((phase_t - 0.68) / 0.37) * PI) * osc_lobby
		left_recoil = Vector2(-12.0 * push, 14.0 * push)
		left_rot -= 0.11 * push
	elif phase_t >= 1.55 and phase_t < 5.65:
		clash_active = true
		var duel_t := phase_t - 1.55
		duel_step = int(floorf((step_t - 1.55) * 2.4))
		strike_phase = fmod(maxf(0.0, step_t - 1.55) * 2.4, 1.0)
		clash_intensity = pow(maxf(0.0, sin(strike_phase * PI)), 2.2) * (0.25 if reduced_lobby else 1.0)
		var hit_dir := 1.0 if (duel_step % 2 == 0) else -1.0
		right_recoil = Vector2(clash_intensity * 16.0 * hit_dir, clash_intensity * 9.0) * osc_lobby
		right_rot += clash_intensity * 0.12 * hit_dir * osc_lobby

	var l_pos := left_base + left_recoil
	var r_pos := right_base + right_recoil

	# Subtle heraldic / arcane card glows behind both cards
	lobby_fx_canvas.draw_circle(l_pos, hero_sz.x * 0.72, Color(left_aura.r, left_aura.g, left_aura.b, 0.16 * fade))
	lobby_fx_canvas.draw_arc(l_pos, hero_sz.x * 0.68, 0.0, TAU, 48, Color(1.0, 0.80, 0.32, 0.44 * fade), 2.4)
	lobby_fx_canvas.draw_circle(r_pos, hero_sz.x * 0.74, Color(right_aura.r, right_aura.g, right_aura.b, (0.16 + clash_intensity * 0.22) * fade))
	lobby_fx_canvas.draw_arc(r_pos, hero_sz.x * 0.70, 0.0, TAU, 48, Color(1.0, 0.86, 0.36, (0.46 + clash_intensity * 0.42) * fade), 2.8)

	# Empty-center cards once characters step out to jump/duel, returning cleanly at end!
	var left_vacated := (phase_t >= 0.72 and phase_t < 6.55)
	var right_vacated := (phase_t >= 1.48 and phase_t < 6.05)
	var l_override: Texture2D = (lobby_empty_cards.get(left_key, null) as Texture2D) if left_vacated else null
	var r_override: Texture2D = (lobby_empty_cards.get(right_key, null) as Texture2D) if right_vacated else null

	_draw_lobby_card(l_pos, hero_sz, left_rot, 1.0, left_suit, left_rank, 0.98 * fade, l_override)
	_draw_lobby_card(r_pos, hero_sz, right_rot, 1.0, right_suit, right_rank, 0.98 * fade, r_override)

	# Portal outline glint on left card just before jump
	if phase_t >= 0.45 and phase_t < 1.25:
		var portal_a := sin(clampf((phase_t - 0.45) / 0.80, 0.0, 1.0) * PI) * 0.72 * fade
		lobby_fx_canvas.draw_set_transform(l_pos, left_rot, Vector2.ONE)
		lobby_fx_canvas.draw_rect(Rect2(-hero_sz.x * 0.40, -hero_sz.y * 0.34, hero_sz.x * 0.80, hero_sz.y * 0.64), Color(1.0, 0.86, 0.36, portal_a), false, 3.0)
		lobby_fx_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Defender cutout steps onto right side of right_key card while dueling
	if right_vacated:
		var def_frame := 0
		var def_pos := r_pos + Vector2(hero_sz.x * 0.24, -4.0)
		var def_rot := 0.0
		if phase_t < 1.55:
			def_frame = 0
		elif phase_t < 5.65:
			var sub := duel_step % 4
			if sub == 0:
				def_frame = 1 # high block
				def_pos.x += clash_intensity * 8.0
			elif sub == 1:
				def_frame = 3 # recoil
				def_pos.x += clash_intensity * 14.0
				def_rot = 0.08 * clash_intensity
			elif sub == 2:
				def_frame = 2 # counter-strike!
				def_pos.x -= clash_intensity * 14.0
			else:
				def_frame = 0
		else:
			def_frame = 0
			def_pos = def_pos.lerp(r_pos + Vector2(0.0, -6.0), clampf((phase_t - 5.65) / 0.40, 0.0, 1.0))
		_draw_lobby_sheet_frame(def_sheet, def_frame, 2, 2, def_pos, sprite_sz, def_rot, false, Color(1, 1, 1, 0.98 * fade))

	# Attacker cutout jumps from left card into right card, fights, then hops back cleanly
	if left_vacated:
		var atk_pos := l_pos + Vector2(0.0, -6.0)
		var atk_frame := 0
		var atk_rot := 0.0
		var atk_flip := false

		if phase_t < 0.85:
			atk_frame = 0
			atk_pos = l_pos + Vector2(4.0, 4.0)
		elif phase_t < 1.55:
			var ju := clampf((step_t - 0.85) / 0.70, 0.0, 1.0)
			var start_p := l_pos + Vector2(8.0, -4.0)
			var end_p := r_pos + Vector2(-hero_sz.x * 0.25, -4.0)
			for tr_i in range(2, 0, -1):
				var tu := clampf(ju - float(tr_i) * 0.14, 0.0, 1.0)
				var tp := start_p.lerp(end_p, tu) + Vector2(0.0, -sin(tu * PI) * 195.0)
				_draw_lobby_sheet_frame(atk_sheet, 1, 2, 2, tp, sprite_sz * 0.94, sin(tu * PI) * 0.12, false, Color(0.95, 0.84, 0.62, (0.28 - float(tr_i) * 0.09) * fade))
			atk_pos = start_p.lerp(end_p, ju) + Vector2(0.0, -sin(ju * PI) * 195.0)
			atk_frame = 1 if ju < 0.88 else 2
			atk_rot = -0.10 + sin(ju * PI) * 0.18
		elif phase_t < 5.65:
			var sub := duel_step % 4
			var base_atk := r_pos + Vector2(-hero_sz.x * 0.24, -4.0)
			if sub == 0:
				atk_frame = 2 # cleave/strike!
				atk_pos = base_atk + Vector2(clash_intensity * 16.0, -clash_intensity * 8.0)
				atk_rot = 0.07 * clash_intensity
			elif sub == 1:
				atk_frame = 1 # soaring pressure strike
				atk_pos = base_atk + Vector2(10.0, -12.0)
			elif sub == 2:
				atk_frame = 3 # parry / guard against counter!
				atk_pos = base_atk + Vector2(-clash_intensity * 10.0, 2.0)
				atk_rot = -0.08 * clash_intensity
			else:
				atk_frame = 0
				atk_pos = base_atk
		else:
			var bu := clampf((step_t - 5.65) / 0.90, 0.0, 1.0)
			var start_b := r_pos + Vector2(-hero_sz.x * 0.24, -4.0)
			var end_b := l_pos + Vector2(0.0, -6.0)
			atk_pos = start_b.lerp(end_b, bu) + Vector2(0.0, -sin(bu * PI) * 185.0)
			atk_flip = (bu < 0.82)
			atk_frame = 1 if bu < 0.84 else 0
			atk_rot = -sin(bu * PI) * 0.16

		_draw_lobby_sheet_frame(atk_sheet, atk_frame, 2, 2, atk_pos, sprite_sz, atk_rot, atk_flip, Color(1, 1, 1, 0.99 * fade))

	# Hand-drawn cel sword slash arcs & woodcut spark starbursts on fight impact beats!
	if clash_active and clash_intensity > 0.18:
		var clash_pt := r_pos + Vector2(0.0, -16.0)
		var c_a := clash_intensity * fade
		var slash_frame := 2 + ((int(floorf(step_t * 14.0))) % 11)
		_draw_lobby_sheet_frame(
			lobby_slash_fx_tex,
			slash_frame,
			6,
			4,
			clash_pt,
			Vector2(178.0, 178.0),
			float(duel_step) * 1.15,
			(duel_step % 2 == 1),
			Color(slash_tint.r, slash_tint.g, slash_tint.b, c_a * 0.95)
		)
		_draw_lobby_sheet_frame(
			lobby_sparks_fx_tex,
			14,
			4,
			4,
			clash_pt + Vector2(0.0, -4.0),
			Vector2(74.0 + clash_intensity * 26.0, 74.0 + clash_intensity * 26.0),
			float(duel_step) * 0.7,
			false,
			Color(1.0, 0.94, 0.72, c_a)
		)
		lobby_fx_canvas.draw_arc(clash_pt, 16.0 + (1.0 - clash_intensity) * 42.0, 0.0, TAU, 28, Color(slash_tint.r, slash_tint.g, slash_tint.b, c_a * 0.75), 2.8)


func _draw_lobby_phase_knight_card_duel(w: float, h: float, phase_t: float, fade: float, card_sz: Vector2) -> void:
	_draw_lobby_card_jump_duel(
		w, h, phase_t, fade, card_sz,
		LOBBY_SUITS[0], "K", "CERVEN_K",
		LOBBY_SUITS[2], "H", "ZALUD_H",
		lobby_king_sheet_tex,
		lobby_halberdier_sheet_tex,
		Color(0.95, 0.24, 0.22),
		Color(0.92, 0.68, 0.22),
		Color(1.0, 0.88, 0.42)
	)


func _draw_lobby_phase_arcane_card_clash(w: float, h: float, phase_t: float, fade: float, card_sz: Vector2) -> void:
	_draw_lobby_card_jump_duel(
		w, h, phase_t, fade, card_sz,
		LOBBY_SUITS[3], "SPEC_JESTER", "SPEC_JESTER",
		LOBBY_SUITS[0], "SPEC_PHOENIX", "SPEC_PHOENIX",
		lobby_jester_sheet_tex,
		lobby_phoenix_sheet_tex,
		Color(0.32, 0.88, 1.0),
		Color(1.0, 0.45, 0.14),
		Color(1.0, 0.62, 0.26)
	)

# ============================================================================
# 3. 3D MAPA KAMPANE (Hory s prírodným snehom, hladké stromy, érové stavby)
# ============================================================================
func _build_3d_world() -> void:
	world_3d_root = Node3D.new()
	add_child(world_3d_root)
	era_beacon_lights.clear()
	map_mist_sheets.clear()

	# Eerie twilight candlelight / cold moonlight rig for mysterious grimoire atlas
	var sun := DirectionalLight3D.new()
	world_sun_light = sun
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 58.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 0.8
	sun.shadow_blur = 1.2
	sun.shadow_opacity = 0.88
	world_3d_root.add_child(sun)

	var moon_rim := DirectionalLight3D.new()
	moon_rim.light_color = Color(0.60, 0.65, 0.74)
	moon_rim.light_energy = 0.28
	moon_rim.rotation_degrees = Vector3(-36, -135, 0)
	moon_rim.shadow_enabled = false
	world_3d_root.add_child(moon_rim)

	world_env_node = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.038, 0.030, 0.024)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.24, 0.20)
	env.ambient_light_energy = 0.56
	world_map_env = env
	world_env_node.environment = null
	world_3d_root.add_child(world_env_node)

	cam_pivot = Node3D.new()
	cam_pivot.position = cam_target_pos
	world_3d_root.add_child(cam_pivot)

	cam_3d = Camera3D.new()
	cam_3d.position = Vector3(0, 21.0, 12.5)
	cam_3d.rotation_degrees = Vector3(-59.0, 0.0, 0.0)
	cam_3d.fov = 44.0
	cam_3d.environment = world_map_env
	cam_pivot.add_child(cam_3d)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(MAP_SIZE, MAP_SIZE)
	ground.mesh = plane
	var g_mat := ShaderMaterial.new()
	g_mat.shader = MAP_PARCHMENT_SHADER
	var g_tex := Toon.tex("res://assets/map/map_ground.png")
	if g_tex:
		g_mat.set_shader_parameter("map_tex", g_tex)
	g_mat.set_shader_parameter("uv_scale", Vector2.ONE)
	g_mat.set_shader_parameter("is_outer", false)
	g_mat.set_shader_parameter("map_half_size", MAP_SIZE * 0.5)
	g_mat.set_shader_parameter("hatch_strength", 0.46)
	g_mat.set_shader_parameter("grid_strength", 0.26)
	ground.material_override = g_mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_3d_root.add_child(ground)

	var outer := MeshInstance3D.new()
	var oplane := PlaneMesh.new()
	oplane.size = Vector2(260, 260)
	outer.mesh = oplane
	outer.position.y = -0.05
	var o_mat := ShaderMaterial.new()
	o_mat.shader = MAP_PARCHMENT_SHADER
	var o_tex := Toon.tex("res://assets/map/outer_grass.png")
	if o_tex:
		o_mat.set_shader_parameter("map_tex", o_tex)
	o_mat.set_shader_parameter("uv_scale", Vector2(28.0, 28.0))
	o_mat.set_shader_parameter("is_outer", true)
	o_mat.set_shader_parameter("map_half_size", MAP_SIZE * 0.5)
	o_mat.set_shader_parameter("hatch_strength", 0.54)
	o_mat.set_shader_parameter("grid_strength", 0.0)
	outer.material_override = o_mat
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_3d_root.add_child(outer)

	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var half := MAP_SIZE * 0.5
	# Batched MultiMesh mountains, trees, and rocks (replaces ~2,050 individual shadow-casting nodes)
	var mountain_transforms: Array[Array] = [[], [], []]
	var mountain_colors: Array[Array] = [[], [], []]
	for i in range(68):
		var side_m := i % 4
		var mx := 0.0
		var mz := 0.0
		var span_m := half + 14.0
		if side_m == 0:
			mx = rng.randf_range(-span_m, span_m); mz = -half - rng.randf_range(0.5, 13.5)
		elif side_m == 1:
			mx = rng.randf_range(-span_m, span_m); mz = half + rng.randf_range(0.5, 13.5)
		elif side_m == 2:
			mx = -half - rng.randf_range(0.5, 13.5); mz = rng.randf_range(-span_m, span_m)
		else:
			mx = half + rng.randf_range(0.5, 13.5); mz = rng.randf_range(-span_m, span_m)
		var mh := rng.randf_range(3.6, 7.6)
		var mpos := Vector3(mx, 0.0, mz)
		var m_rot_y := rng.randf() * TAU
		var m_basis := Basis(Vector3.UP, m_rot_y)
		var peak_offsets := [
			{"off": Vector3.ZERO, "scale": mh / 5.2},
			{"off": Vector3(mh * 0.36, 0.0, mh * 0.14), "scale": (mh * 0.72) / 4.0},
			{"off": Vector3(-mh * 0.30, 0.0, -mh * 0.22), "scale": (mh * 0.58) / 3.2},
		]
		var tint_c := Color(0.75, 0.70, 0.65).lerp(Color(1.0, 0.94, 0.88), rng.randf())
		for pk_i in range(3):
			var po: Dictionary = peak_offsets[pk_i]
			var s_f := float(po["scale"])
			var wpos := mpos + m_basis * (po["off"] as Vector3)
			var xf := Transform3D(m_basis.scaled(Vector3(s_f, s_f, s_f)), wpos)
			mountain_transforms[pk_i].append(xf)
			mountain_colors[pk_i].append(tint_c)

	var rock_tex := Toon.tex("res://assets/map/mountain_rock.png")
	var m_shared_mat := ShaderMaterial.new()
	m_shared_mat.shader = MOUNTAIN_SHADER
	m_shared_mat.set_shader_parameter("rock_tint", Color(0.31, 0.26, 0.22))
	if rock_tex:
		m_shared_mat.set_shader_parameter("rock_tex", rock_tex)
	m_shared_mat.set_shader_parameter("peak_height", 5.2)
	m_shared_mat.set_shader_parameter("snow_line_ratio", 0.64)
	m_shared_mat.set_shader_parameter("snow_col", Color(0.76, 0.70, 0.58))
	m_shared_mat.set_shader_parameter("shadow_tint", Color(0.08, 0.06, 0.07))
	var proto_specs := [
		_build_jagged_peak_mesh(5.2 * 0.65 * 0.12, 5.2 * 0.65, 5.2, 11, 7),
		_build_jagged_peak_mesh(4.0 * 0.48 * 0.12, 4.0 * 0.48, 4.0, 11, 15),
		_build_jagged_peak_mesh(3.2 * 0.44 * 0.12, 3.2 * 0.44, 3.2, 11, 23),
	]
	for pk_i in range(3):
		var tlist: Array = mountain_transforms[pk_i]
		if tlist.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = proto_specs[pk_i]
		mm.instance_count = tlist.size()
		for mi_idx in range(tlist.size()):
			mm.set_instance_transform(mi_idx, tlist[mi_idx])
			mm.set_instance_color(mi_idx, mountain_colors[pk_i][mi_idx])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "WorldMountainsMM_%d" % pk_i
		mmi.multimesh = mm
		mmi.material_override = m_shared_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_3d_root.add_child(mmi)

	var tree_transforms: Array[Transform3D] = []
	var tree_colors: Array[Color] = []
	for i in range(150):
		var side_pick := i % 4
		var bx := 0.0
		var bz := 0.0
		if side_pick == 0:
			bx = rng.randf_range(-half - 14, half + 14); bz = rng.randf_range(-half - 14, -half - 0.5)
		elif side_pick == 1:
			bx = rng.randf_range(-half - 14, half + 14); bz = rng.randf_range(half + 0.5, half + 14)
		elif side_pick == 2:
			bx = rng.randf_range(-half - 14, -half - 0.5); bz = rng.randf_range(-half, half)
		else:
			bx = rng.randf_range(half + 0.5, half + 14); bz = rng.randf_range(-half, half)
		var sf := rng.randf_range(1.1, 1.95)
		tree_transforms.append(Transform3D(Basis().scaled(Vector3.ONE * sf), Vector3(bx, 0.0, bz)))
		tree_colors.append(Color(0.88, 0.85, 0.74).lerp(Color(1.02, 0.98, 0.86), rng.randf()))

	for i in range(260):
		var t_pos := Vector3(rng.randf_range(-half, half), 0, rng.randf_range(-half, half))
		if _dist_to_any_era(t_pos) < 4.3 or _on_path_or_river(t_pos) or _near_sheep_pasture(t_pos, 2.8):
			continue
		var sf2 := rng.randf_range(0.85, 1.45)
		tree_transforms.append(Transform3D(Basis().scaled(Vector3.ONE * sf2), t_pos))
		tree_colors.append(Color(0.88, 0.85, 0.74).lerp(Color(1.02, 0.98, 0.86), rng.randf()))
		if i % 6 == 0:
			for sub_t in range(2):
				var off := Vector3(rng.randf_range(-1.45, 1.45), 0.0, rng.randf_range(-1.45, 1.45))
				var g_pos := t_pos + off
				if absf(g_pos.x) <= half and absf(g_pos.z) <= half and _dist_to_any_era(g_pos) >= 4.2 and not _on_path_or_river(g_pos) and not _near_sheep_pasture(g_pos, 2.6):
					var sf3 := rng.randf_range(0.68, 1.18)
					tree_transforms.append(Transform3D(Basis().scaled(Vector3.ONE * sf3), g_pos))
					tree_colors.append(Color(0.88, 0.85, 0.74).lerp(Color(1.02, 0.98, 0.86), rng.randf()))

	if not tree_transforms.is_empty():
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.060; trunk_mesh.bottom_radius = 0.105; trunk_mesh.height = 0.56; trunk_mesh.radial_segments = 6
		var trunk_mm := MultiMesh.new()
		trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
		trunk_mm.mesh = trunk_mesh
		trunk_mm.instance_count = tree_transforms.size()
		for ti in range(tree_transforms.size()):
			var b_xf := tree_transforms[ti]
			trunk_mm.set_instance_transform(ti, Transform3D(b_xf.basis, b_xf.origin + b_xf.basis * Vector3(0.0, 0.28, 0.0)))
		var trunk_mmi := MultiMeshInstance3D.new()
		trunk_mmi.name = "WorldTreeTrunksMM"
		trunk_mmi.multimesh = trunk_mm
		trunk_mmi.material_override = Toon.mat(Color(0.22, 0.15, 0.10), "res://assets/table/wood.png", 0.015)
		trunk_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_3d_root.add_child(trunk_mmi)

		var leaf_shared_mat := Toon.mat(Color.WHITE, "res://assets/map/tree_foliage.png", 0.015, Vector2(2.0, 2.0))
		for k in range(3):
			var cm := CylinderMesh.new()
			cm.top_radius = 0.025
			cm.bottom_radius = 0.58 - float(k) * 0.14
			cm.height = 0.86 - float(k) * 0.10
			cm.radial_segments = 9
			var cone_mm := MultiMesh.new()
			cone_mm.transform_format = MultiMesh.TRANSFORM_3D
			cone_mm.use_colors = true
			cone_mm.mesh = cm
			cone_mm.instance_count = tree_transforms.size()
			var rot_k := Basis(Vector3.UP, deg_to_rad(float(k) * 24.0))
			var y_off := 0.80 + float(k) * 0.42
			for ti in range(tree_transforms.size()):
				var b_xf := tree_transforms[ti]
				cone_mm.set_instance_transform(ti, Transform3D(b_xf.basis * rot_k, b_xf.origin + b_xf.basis * Vector3(0.0, y_off, 0.0)))
				cone_mm.set_instance_color(ti, tree_colors[ti])
			var cone_mmi := MultiMeshInstance3D.new()
			cone_mmi.name = "WorldTreeConesMM_%d" % k
			cone_mmi.multimesh = cone_mm
			cone_mmi.material_override = leaf_shared_mat
			cone_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world_3d_root.add_child(cone_mmi)

	var rock_transforms: Array[Transform3D] = []
	for i in range(45):
		var r_pos := Vector3(rng.randf_range(-half, half), 0, rng.randf_range(-half, half))
		if _dist_to_any_era(r_pos) < 3.6 or _on_path_or_river(r_pos) or _near_sheep_pasture(r_pos, 2.2):
			continue
		var r_sf := rng.randf_range(0.35, 0.75)
		rock_transforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * r_sf), r_pos + Vector3(0, 0.16 * r_sf, 0)))
	if not rock_transforms.is_empty():
		var sph := SphereMesh.new()
		sph.radius = 0.65; sph.height = 0.72; sph.radial_segments = 6; sph.rings = 3
		var rock_mm := MultiMesh.new()
		rock_mm.transform_format = MultiMesh.TRANSFORM_3D
		rock_mm.mesh = sph
		rock_mm.instance_count = rock_transforms.size()
		for ri in range(rock_transforms.size()):
			rock_mm.set_instance_transform(ri, rock_transforms[ri])
		var rock_mmi := MultiMeshInstance3D.new()
		rock_mmi.name = "WorldRocksMM"
		rock_mmi.multimesh = rock_mm
		rock_mmi.material_override = Toon.mat(Color(0.30, 0.26, 0.22), "res://assets/map/mountain_rock.png", 0.03, Vector2(1.2, 1.2))
		rock_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_3d_root.add_child(rock_mmi)
	_spawn_border_clouds(rng, half)
	_spawn_map_mist(rng, half)
	_spawn_river_flow()
	_spawn_era_trail_markers()
	_spawn_roadside_waystones(rng)
	_spawn_map_wildlife()
	for era in ERAS_DATA:
		_spawn_era_monument(era)

func _river_point(v: float) -> Vector3:
	# Presná trajektória rieky cez map_ground.png (od ľavého horného rohu popod 2 kamenné mosty dole doprava)
	var pts := [
		Vector2(0.16, 0.00),
		Vector2(0.365, 0.26),
		Vector2(0.515, 0.50),
		Vector2(0.735, 0.69),
		Vector2(0.94, 1.00),
	]
	var vc := clampf(v, 0.0, 1.0)
	var u := 0.5
	for idx in range(pts.size() - 1):
		var a: Vector2 = pts[idx]
		var b: Vector2 = pts[idx + 1]
		if vc <= b.y or idx == pts.size() - 2:
			var t := clampf((vc - a.y) / maxf(0.001, b.y - a.y), 0.0, 1.0)
			u = lerpf(a.x, b.x, t)
			break
	return Vector3((u - 0.5) * MAP_SIZE, 0.022, (vc - 0.5) * MAP_SIZE)

const SHEEP_PASTURES: Array[Vector3] = [
	Vector3(-5.2, 0.0, -13.6), Vector3(-3.6, 0.0, -12.8), Vector3(-6.4, 0.0, -12.4),
	Vector3(-6.8, 0.0, -1.4),  Vector3(-5.8, 0.0, -0.3),
	Vector3(4.8, 0.0, -3.9),   Vector3(5.9, 0.0, -2.7),
	Vector3(-7.2, 0.0, 11.8),  Vector3(-5.8, 0.0, 12.8),
]

func _near_sheep_pasture(p: Vector3, min_dist: float = 2.6) -> bool:
	for sp in SHEEP_PASTURES:
		if p.distance_to(sp) < min_dist:
			return true
	return false

func _spawn_river_flow() -> void:
	map_river_ripples.clear()
	var aqua_mat := StandardMaterial3D.new()
	aqua_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aqua_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aqua_mat.albedo_color = Color(0.32, 0.46, 0.52, 0.34)

	var glint_mat := StandardMaterial3D.new()
	glint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glint_mat.albedo_color = Color(0.76, 0.74, 0.64, 0.42)

	# Organické hladké elipsovité prúžky vody a trblietavé kvapky (bez ostrých hranatých čiar)
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.09
	drop_mesh.height = 0.18
	drop_mesh.radial_segments = 8
	drop_mesh.rings = 4

	var aqua_xforms: Array[Transform3D] = []
	var glint_xforms: Array[Transform3D] = []
	var aqua_indices: Array[int] = []
	var glint_indices: Array[int] = []
	for i in range(44):
		var is_glint := (i % 3 == 0)
		var base_scale := Vector3(0.48, 0.10, 2.2) if is_glint else Vector3(0.75, 0.10, 3.1)
		var mm_slot := glint_xforms.size() if is_glint else aqua_xforms.size()
		if is_glint:
			glint_xforms.append(Transform3D.IDENTITY)
		else:
			aqua_xforms.append(Transform3D.IDENTITY)
		map_river_ripples.append({
			"is_glint": is_glint,
			"slot": mm_slot,
			"base_scale": base_scale,
			"v": fmod(float(i) / 44.0 + fmod(float(i) * 0.11, 0.04), 1.0),
			"lane": lerpf(-0.92, 0.92, fmod(float(i) * 0.41, 1.0)),
			"spd": lerpf(0.032, 0.052, fmod(float(i) * 0.23, 1.0)),
			"phase": float(i) * 0.9,
		})
	var aqua_mmi := MultiMeshInstance3D.new()
	aqua_mmi.name = "RiverAquaMM"
	var aqua_mm := MultiMesh.new(); aqua_mm.transform_format = MultiMesh.TRANSFORM_3D; aqua_mm.mesh = drop_mesh; aqua_mm.instance_count = aqua_xforms.size()
	aqua_mmi.multimesh = aqua_mm; aqua_mmi.material_override = aqua_mat; aqua_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_3d_root.add_child(aqua_mmi)
	var glint_mmi := MultiMeshInstance3D.new()
	glint_mmi.name = "RiverGlintMM"
	var glint_mm := MultiMesh.new(); glint_mm.transform_format = MultiMesh.TRANSFORM_3D; glint_mm.mesh = drop_mesh; glint_mm.instance_count = glint_xforms.size()
	glint_mmi.multimesh = glint_mm; glint_mmi.material_override = glint_mat; glint_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_3d_root.add_child(glint_mmi)
	world_3d_root.set_meta("river_aqua_mm", aqua_mm)
	world_3d_root.set_meta("river_glint_mm", glint_mm)

func _spawn_map_wildlife() -> void:
	map_sheep_actors.clear()
	var wool_mat := Toon.mat(Color(0.76, 0.71, 0.61), "", 0.012, Vector2.ONE, Color(0.08, 0.07, 0.05))
	var face_mat := Toon.mat(Color(0.14, 0.11, 0.09), "", 0.012)
	for idx in range(SHEEP_PASTURES.size()):
		var home: Vector3 = SHEEP_PASTURES[idx]
		if _dist_to_any_era(home) < 4.5 or _on_path_or_river(home):
			continue
		var sheep := Node3D.new()
		sheep.position = home
		sheep.scale = Vector3.ONE * 0.58
		world_3d_root.add_child(sheep)

		# Nadýchané telo zo 3 vlnených gúľ (merged, no shadow pass)
		var wool_root := Node3D.new()
		sheep.add_child(wool_root)
		for boff in [Vector3(0.0, 0.34, 0.0), Vector3(-0.12, 0.32, 0.08), Vector3(0.11, 0.33, -0.07)]:
			var w := MeshInstance3D.new()
			var ws := SphereMesh.new(); ws.radius = 0.28; ws.height = 0.48
			w.mesh = ws; w.position = boff; w.material_override = wool_mat
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wool_root.add_child(w)
		MeshBatchHelper.merge_static_meshes(wool_root, false)

		var head_piv := Node3D.new()
		head_piv.position = Vector3(0.0, 0.38, 0.28)
		sheep.add_child(head_piv)

		var hd := MeshInstance3D.new()
		var hs := SphereMesh.new(); hs.radius = 0.14; hs.height = 0.28
		hd.mesh = hs; hd.position = Vector3(0.0, 0.02, 0.08); hd.material_override = face_mat
		hd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head_piv.add_child(hd)

		for e_s in [-1.0, 1.0]:
			var ear := MeshInstance3D.new()
			var eb := BoxMesh.new(); eb.size = Vector3(0.12, 0.05, 0.06)
			ear.mesh = eb; ear.position = Vector3(e_s * 0.14, 0.05, 0.04); ear.rotation_degrees.z = -e_s * 22.0; ear.material_override = face_mat
			ear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			head_piv.add_child(ear)

		var legs: Array[MeshInstance3D] = []
		for lx in [-0.12, 0.12]:
			for lz in [-0.14, 0.14]:
				var leg := MeshInstance3D.new()
				var lc := CylinderMesh.new(); lc.top_radius = 0.04; lc.bottom_radius = 0.035; lc.height = 0.26
				leg.mesh = lc; leg.position = Vector3(lx, 0.13, lz); leg.material_override = face_mat
				leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sheep.add_child(leg)
				legs.append(leg)

		map_sheep_actors.append({
			"node": sheep,
			"head": head_piv,
			"legs": legs,
			"home": home,
			"radius": 0.42 + fmod(float(idx) * 0.13, 0.22),
			"phase": float(idx) * 1.35,
			"spd": 0.32 + fmod(float(idx) * 0.09, 0.16),
		})

func _spawn_border_clouds(rng: RandomNumberGenerator, half: float) -> void:
	map_cloud_nodes.clear()
	var cloud_top_mat := Toon.mat(Color(0.26, 0.23, 0.20), "", 0.012, Vector2.ONE, Color(0.06, 0.05, 0.05))
	var cloud_under_mat := Toon.mat(Color(0.13, 0.11, 0.11), "", 0.012, Vector2.ONE, Color(0.03, 0.025, 0.03))
	var top_xforms: Array[Transform3D] = []
	var under_xforms: Array[Transform3D] = []
	# Toned-down perimeter clouds pushed strictly outside the map border so the map is 100% clear!
	for i in range(36):
		var side := i % 4
		var tier := i % 2
		var depth_min := 5.2 if tier == 0 else 8.8
		var depth_max := 8.5 if tier == 0 else 14.2
		var d_off := rng.randf_range(depth_min, depth_max)
		var span := half + d_off + 2.5
		var px := 0.0
		var pz := 0.0
		if side == 0:
			px = rng.randf_range(-span, span); pz = -half - d_off
		elif side == 1:
			px = rng.randf_range(-span, span); pz = half + d_off
		elif side == 2:
			px = -half - d_off; pz = rng.randf_range(-span, span)
		else:
			px = half + d_off; pz = rng.randf_range(-span, span)

		var py := rng.randf_range(2.2, 4.2) + float(tier) * 0.45
		var c_base := Vector3(px, py, pz)
		var c_scale := 0.65 + float(tier) * 0.25
		# Consume RNG in exact original sequence for deterministic map look
		var _ph := rng.randf_range(0.0, TAU)
		var _ds := rng.randf_range(0.22, 0.48)
		var puffs := rng.randi_range(3, 5)
		for k in range(puffs):
			var r := rng.randf_range(1.0, 1.8) if k < 2 else rng.randf_range(0.75, 1.25)
			var off_x := (float(k) - float(puffs - 1) * 0.5) * 1.05 + rng.randf_range(-0.25, 0.25)
			var off_y := (0.35 if k < 2 else rng.randf_range(-0.12, 0.22))
			var off_z := rng.randf_range(-0.55, 0.55)
			var xf := Transform3D(Basis.from_scale(Vector3.ONE * (r * c_scale)), c_base + Vector3(off_x, off_y, off_z) * c_scale)
			if k < 2:
				top_xforms.append(xf)
			else:
				under_xforms.append(xf)

	var cloud_sp := SphereMesh.new()
	cloud_sp.radius = 1.0
	cloud_sp.height = 1.15
	cloud_sp.radial_segments = 10
	cloud_sp.rings = 6
	for band in [
		{"name": "BorderCloudTopMM", "mat": cloud_top_mat, "xforms": top_xforms, "phase": 0.0, "spd": 0.34},
		{"name": "BorderCloudUnderMM", "mat": cloud_under_mat, "xforms": under_xforms, "phase": 1.9, "spd": 0.26},
	]:
		var xfs: Array = band["xforms"]
		if xfs.is_empty():
			continue
		var mmi := MultiMeshInstance3D.new()
		mmi.name = str(band["name"])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.material_override = band["mat"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cloud_sp
		mm.instance_count = xfs.size()
		for idx in range(xfs.size()):
			mm.set_instance_transform(idx, xfs[idx])
		mmi.multimesh = mm
		mmi.set_meta("base_pos", Vector3.ZERO)
		mmi.set_meta("phase", float(band["phase"]))
		mmi.set_meta("drift_spd", float(band["spd"]))
		world_3d_root.add_child(mmi)
		map_cloud_nodes.append(mmi)

func _spawn_map_mist(rng: RandomNumberGenerator, half: float) -> void:
	map_mist_sheets.clear()
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for py in range(64):
		for px in range(64):
			var dx := (float(px) + 0.5) / 32.0 - 1.0
			var dy := (float(py) + 0.5) / 32.0 - 1.0
			var r := sqrt(dx * dx + dy * dy)
			var w := pow(maxf(0.0, 1.0 - r), 2.1)
			img.set_pixel(px, py, Color(0.62, 0.57, 0.48, w * 0.22))
	var mist_tex := ImageTexture.create_from_image(img)
	var mist_mat := StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.albedo_texture = mist_tex
	mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for i in range(18):
		var sheet := MeshInstance3D.new()
		var qm := PlaneMesh.new()
		var w_sz := rng.randf_range(5.2, 10.5)
		qm.size = Vector2(w_sz, w_sz * rng.randf_range(0.65, 1.15))
		sheet.mesh = qm
		sheet.material_override = mist_mat
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bx := rng.randf_range(-half * 0.88, half * 0.88)
		var bz := rng.randf_range(-half * 0.88, half * 0.88)
		var by := rng.randf_range(0.32, 0.92)
		sheet.position = Vector3(bx, by, bz)
		sheet.rotation.y = rng.randf_range(0.0, TAU)
		world_3d_root.add_child(sheet)
		map_mist_sheets.append({
			"node": sheet,
			"base": Vector3(bx, by, bz),
			"phase": rng.randf_range(0.0, TAU),
			"spd": rng.randf_range(0.14, 0.30),
		})

func _spawn_era_trail_markers() -> void:
	map_trail_beads.clear()
	# Dashed crimson iron-gall & antique brass cartographer expedition routes along map_ground roads
	var segments := [
		{"a": Vector3(0.4, 0.0, 14.0),   "ctrl": Vector3(-7.4, 0.0, 11.4),  "b": Vector3(-14.4, 0.0, 6.8)},
		{"a": Vector3(-14.4, 0.0, 6.8),  "ctrl": Vector3(-11.0, 0.0, -0.2), "b": Vector3(-14.4, 0.0, -7.6)},
		{"a": Vector3(-14.4, 0.0, -7.6), "ctrl": Vector3(-4.2, 0.0, -9.6),  "b": Vector3(8.4, 0.0, -11.6)},
		{"a": Vector3(8.4, 0.0, -11.6),  "ctrl": Vector3(8.2, 0.0, -3.2),   "b": Vector3(17.2, 0.0, 0.4)},
	]
	var wax_mat := Toon.pbr(Color(0.46, 0.12, 0.10), "", 0.52, 0.08)
	var rim_mat := Toon.pbr(Color(0.62, 0.46, 0.20), "", 0.34, 0.78)

	var dot_m := CylinderMesh.new()
	dot_m.top_radius = 0.135; dot_m.bottom_radius = 0.150; dot_m.height = 0.030; dot_m.radial_segments = 10
	var ring_m := CylinderMesh.new()
	ring_m.top_radius = 0.185; ring_m.bottom_radius = 0.205; ring_m.height = 0.018; ring_m.radial_segments = 10

	var ring_pts_mm: Array[Vector3] = []
	var wax_pts_mm: Array[Vector3] = []
	for seg in segments:
		var p0: Vector3 = seg["a"]
		var p1: Vector3 = seg["ctrl"]
		var p2: Vector3 = seg["b"]
		var steps := 11
		for k in range(2, steps - 1):
			var t := float(k) / float(steps - 1)
			var omt := 1.0 - t
			var pt := p0 * (omt * omt) + p1 * (2.0 * omt * t) + p2 * (t * t)
			ring_pts_mm.append(Vector3(pt.x, 0.022, pt.z))
			wax_pts_mm.append(Vector3(pt.x, 0.032, pt.z))
	var rings_mmi := MultiMeshInstance3D.new()
	rings_mmi.name = "TrailBaseRingsMM"
	var rings_mm := MultiMesh.new(); rings_mm.transform_format = MultiMesh.TRANSFORM_3D; rings_mm.mesh = ring_m; rings_mm.instance_count = ring_pts_mm.size()
	for bi in range(ring_pts_mm.size()):
		rings_mm.set_instance_transform(bi, Transform3D(Basis.IDENTITY, ring_pts_mm[bi]))
	rings_mmi.multimesh = rings_mm; rings_mmi.material_override = rim_mat; rings_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_3d_root.add_child(rings_mmi)
	var wax_mmi := MultiMeshInstance3D.new()
	wax_mmi.name = "TrailWaxDotsMM"
	var wax_mm := MultiMesh.new(); wax_mm.transform_format = MultiMesh.TRANSFORM_3D; wax_mm.mesh = dot_m; wax_mm.instance_count = wax_pts_mm.size()
	for bi in range(wax_pts_mm.size()):
		wax_mm.set_instance_transform(bi, Transform3D(Basis.IDENTITY, wax_pts_mm[bi]))
	wax_mmi.multimesh = wax_mm; wax_mmi.material_override = wax_mat; wax_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_3d_root.add_child(wax_mmi)
	map_trail_beads.append(rings_mmi)
	map_trail_beads.append(wax_mmi)


func _spawn_roadside_waystones(rng: RandomNumberGenerator) -> void:
	var stone_mat := Toon.mat(Color(0.66, 0.61, 0.52), "res://assets/textures/map_landmarks/map_stone_woodcut_ink.png", 0.014)
	var lantern_mat := StandardMaterial3D.new()
	lantern_mat.albedo_color = Color(0.96, 0.78, 0.34)
	lantern_mat.emission_enabled = true
	lantern_mat.emission = Color(0.95, 0.68, 0.22)
	lantern_mat.emission_energy_multiplier = 0.75
	var stone_mesh := BoxMesh.new()
	stone_mesh.size = Vector3(0.24, 0.52, 0.16)
	var cap_mesh := BoxMesh.new()
	cap_mesh.size = Vector3(0.18, 0.12, 0.18)
	var waystone_pts := [
		Vector3(-4.8, 0.0, 12.6),
		Vector3(-12.6, 0.0, 2.2),
		Vector3(-9.6, 0.0, -9.2),
		Vector3(1.2, 0.0, -10.8),
		Vector3(12.2, 0.0, -4.6),
	]
	for wi in range(waystone_pts.size()):
		var wp: Vector3 = waystone_pts[wi]
		if _dist_to_any_era(wp) < 3.4 or _on_path_or_river(wp):
			continue
		var post := Node3D.new()
		post.position = wp
		post.rotation.y = rng.randf_range(-0.4, 0.4)
		var pillar := MeshInstance3D.new()
		pillar.mesh = stone_mesh
		pillar.position.y = 0.26
		pillar.material_override = stone_mat
		pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		post.add_child(pillar)
		var lamp := MeshInstance3D.new()
		lamp.mesh = cap_mesh
		lamp.position.y = 0.58
		lamp.material_override = lantern_mat
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		post.add_child(lamp)
		MeshBatchHelper.merge_static_meshes(post, false)
		world_3d_root.add_child(post)

const MAP_SIZE := 40.0

func _on_path_or_river(p: Vector3) -> bool:
	var u := p.x / MAP_SIZE + 0.5
	var v := p.z / MAP_SIZE + 0.5
	var ru := lerpf(0.16, 0.94, clampf(v, 0.0, 1.0))
	return absf(u - ru) < 0.095

func _spawn_3d_rock(pos: Vector3, scale_f: float) -> void:
	var rock := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.65 * scale_f
	sph.height = 0.72 * scale_f
	sph.radial_segments = 6
	sph.rings = 3
	rock.mesh = sph
	rock.position = pos + Vector3(0, 0.16 * scale_f, 0)
	rock.rotation_degrees.y = randf() * 360.0
	rock.material_override = Toon.mat(Color(0.30, 0.26, 0.22), "res://assets/map/mountain_rock.png", 0.03, Vector2(1.2, 1.2))
	world_3d_root.add_child(rock)

func _dist_to_any_era(p: Vector3) -> float:
	var best := 999.0
	for era in ERAS_DATA:
		var d: float = p.distance_to(era["pos"])
		if d < best:
			best = d
	return best

func _build_jagged_peak_mesh(top_r: float, bot_r: float, h: float, segs: int, seed_val: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5
	var grid: Array = []
	for r_i in range(rings + 1):
		var t := float(r_i) / float(rings)
		var ring_pts: Array = []
		var base_r := lerpf(bot_r, top_r, t)
		for s_i in range(segs):
			var ang := (float(s_i) / float(segs)) * TAU
			var ridge_jag := 1.0 + sin(ang * 3.0 + float(seed_val) * 1.7 + t * 2.1) * (0.18 * (1.0 - t * 0.4))
			var rad := base_r * ridge_jag
			var py := h * t + sin(ang * 4.0 + float(seed_val)) * (0.06 * h * sin(t * PI))
			ring_pts.append(Vector3(cos(ang) * rad, py, sin(ang) * rad))
		grid.append(ring_pts)

	for r_i in range(rings):
		var row0: Array = grid[r_i]
		var row1: Array = grid[r_i + 1]
		var v0 := float(r_i) / float(rings)
		var v1 := float(r_i + 1) / float(rings)
		for s_i in range(segs):
			var sn := (s_i + 1) % segs
			var u0 := float(s_i) / float(segs)
			var u1 := float(s_i + 1) / float(segs)
			var p00: Vector3 = row0[s_i]
			var p10: Vector3 = row0[sn]
			var p01: Vector3 = row1[s_i]
			var p11: Vector3 = row1[sn]

			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)

	# Uzavretie vrcholu štítu
	var top_ring: Array = grid[rings]
	var summit := Vector3(0.0, h * 1.04, 0.0)
	for s_i in range(segs):
		var sn := (s_i + 1) % segs
		st.set_uv(Vector2(float(s_i) / float(segs), 1.0)); st.add_vertex(top_ring[s_i])
		st.set_uv(Vector2(float(s_i + 1) / float(segs), 1.0)); st.add_vertex(top_ring[sn])
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(summit)

	st.generate_normals()
	return st.commit()

func _spawn_3d_mountain(pos: Vector3, h: float, seed_id: int) -> void:
	var m_root := Node3D.new()
	m_root.position = pos
	m_root.rotation_degrees.y = randf() * 360.0
	world_3d_root.add_child(m_root)

	var rock_tex := Toon.tex("res://assets/map/mountain_rock.png")
	var rock_col := Color(0.26, 0.22, 0.19).lerp(Color(0.36, 0.30, 0.25), randf())

	# Štyri organické skalné štíty s prirodzenou snehovou čiarou cez mountain_toon.gdshader (žiadne umelé biele kužele!)
	var peaks := [
		{"off": Vector3(0, 0, 0), "h": h, "r": h * 0.65, "snow": 0.60},
		{"off": Vector3(h * 0.36, 0, h * 0.14), "h": h * 0.72, "r": h * 0.48, "snow": 0.68},
		{"off": Vector3(-h * 0.30, 0, -h * 0.22), "h": h * 0.58, "r": h * 0.44, "snow": 0.78},
	]
	for k in range(peaks.size()):
		var p: Dictionary = peaks[k]
		var ph: float = p["h"]
		var pr: float = p["r"]

		var m_mat := ShaderMaterial.new()
		m_mat.shader = MOUNTAIN_SHADER
		m_mat.set_shader_parameter("rock_tint", rock_col)
		if rock_tex:
			m_mat.set_shader_parameter("rock_tex", rock_tex)
		m_mat.set_shader_parameter("peak_height", ph)
		m_mat.set_shader_parameter("snow_line_ratio", float(p["snow"]))
		m_mat.set_shader_parameter("snow_col", Color(0.76, 0.70, 0.58))
		m_mat.set_shader_parameter("shadow_tint", Color(0.08, 0.06, 0.07))

		var outline := ShaderMaterial.new()
		outline.shader = preload("res://shaders/outline.gdshader")
		outline.set_shader_parameter("thickness", 0.04)
		m_mat.next_pass = outline

		var mtn := MeshInstance3D.new()
		mtn.mesh = _build_jagged_peak_mesh(pr * 0.12, pr, ph, 11, seed_id * 7 + k)
		mtn.material_override = m_mat
		mtn.position = p["off"]
		m_root.add_child(mtn)

func _spawn_3d_tree(pos: Vector3, scale_f: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_f
	world_3d_root.add_child(root)

	var trunk := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.060
	tc.bottom_radius = 0.105
	tc.height = 0.56
	tc.radial_segments = 6
	trunk.mesh = tc
	trunk.position.y = 0.28
	trunk.material_override = Toon.mat(Color(0.22, 0.15, 0.10), "res://assets/table/wood.png", 0.015)
	root.add_child(trunk)

	# Textured warm olive-sage woodcut evergreens matching antique parchment cartography
	var green := Color(0.88, 0.85, 0.74).lerp(Color(1.02, 0.98, 0.86), randf())
	var leaf_mat := Toon.mat(green, "res://assets/map/tree_foliage.png", 0.015, Vector2(2.0, 2.0))
	for k in range(3):
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.025
		cm.bottom_radius = 0.58 - float(k) * 0.14
		cm.height = 0.86 - float(k) * 0.10
		cm.radial_segments = 9
		cone.mesh = cm
		cone.position.y = 0.80 + float(k) * 0.42
		cone.rotation_degrees.y = float(k) * 24.0
		cone.material_override = leaf_mat
		root.add_child(cone)
	root.set_meta("sway_phase", randf() * TAU)
	map_tree_nodes.append(root)

func _apply_landmark_woodcut_style(root: Node3D, accent_col: Color) -> void:
	if not is_instance_valid(root):
		return
	var tex_stone := Toon.tex("res://assets/textures/map_landmarks/map_stone_woodcut_ink.png")
	var tex_roof := Toon.tex("res://assets/textures/map_landmarks/map_roof_woodcut_ink.png")
	var tex_wood := Toon.tex("res://assets/textures/map_landmarks/map_wood_woodcut_ink.png")
	var tex_deco := Toon.tex("res://assets/textures/map_landmarks/map_deco_facade_ink.png")

	var style_cache: Dictionary = {}
	var glow_mat_shared: StandardMaterial3D = null
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back() as Node
		for ch in cur.get_children():
			stack.append(ch)
		if not (cur is MeshInstance3D):
			continue
		var mi := cur as MeshInstance3D
		var low := str(mi.name).to_lower()

		if "windowglow" in low:
			if glow_mat_shared == null:
				glow_mat_shared = StandardMaterial3D.new()
				glow_mat_shared.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				glow_mat_shared.albedo_color = Color(1.0, 0.85, 0.42)
			mi.material_override = glow_mat_shared
			continue

		var src_mat := mi.get_active_material(0)
		var orig_col := Color(0.76, 0.70, 0.58)
		if src_mat is BaseMaterial3D:
			var raw_c := (src_mat as BaseMaterial3D).albedo_color
			orig_col = Color(snappedf(raw_c.r, 0.16), snappedf(raw_c.g, 0.16), snappedf(raw_c.b, 0.16))

		var tex_res: Texture2D = tex_stone
		var tint := orig_col
		var sh_tint := Color(0.14, 0.10, 0.08)
		var tri_sc := 1.45
		var hatch_st := 0.58
		var hatch_den := 22.0
		var metal_sh := 0.0
		var ol_thick := 0.015

		if "gold" in low:
			tex_res = tex_deco if tex_deco else tex_stone
			tint = Color(0.95, 0.76, 0.28)
			sh_tint = Color(0.24, 0.14, 0.05)
			metal_sh = 0.72
			ol_thick = 0.011
		elif "water" in low:
			tex_res = tex_deco if tex_deco else tex_stone
			tint = Color(0.16, 0.26, 0.28)
			sh_tint = Color(0.05, 0.09, 0.11)
			metal_sh = 0.22
			ol_thick = 0.0
		elif "sail" in low:
			tex_res = tex_deco if tex_deco else tex_wood
			tint = Color(0.92, 0.87, 0.76)
			sh_tint = Color(0.28, 0.22, 0.16)
			ol_thick = 0.010
		elif "banner" in low:
			tex_res = tex_deco if tex_deco else tex_roof
			tint = Color(0.78, 0.18, 0.16)
			sh_tint = Color(0.22, 0.06, 0.06)
			ol_thick = 0.008
		elif "roofslate" in low:
			tex_res = tex_roof if tex_roof else tex_stone
			tint = Color(0.28, 0.34, 0.38)
			sh_tint = Color(0.08, 0.09, 0.11)
		elif "roof" in low:
			tex_res = tex_roof if tex_roof else tex_stone
			tint = Color(0.62, 0.24, 0.19)
			sh_tint = Color(0.18, 0.07, 0.06)
		elif "brick" in low:
			tex_res = tex_roof if tex_roof else tex_stone
			tint = Color(0.48, 0.22, 0.19)
			sh_tint = Color(0.14, 0.06, 0.06)
		elif "wood" in low or "palmtrunk" in low:
			tex_res = tex_wood if tex_wood else tex_stone
			tint = Color(0.48, 0.31, 0.18)
			sh_tint = Color(0.14, 0.08, 0.05)
		elif "palmleaf" in low:
			tex_res = tex_deco if tex_deco else tex_wood
			tint = Color(0.32, 0.48, 0.25)
			sh_tint = Color(0.10, 0.16, 0.08)
			ol_thick = 0.008
		elif "iron" in low:
			tex_res = tex_stone
			tint = Color(0.24, 0.25, 0.28)
			sh_tint = Color(0.06, 0.06, 0.08)
			metal_sh = 0.45
			ol_thick = 0.008
		elif "sandstonedark" in low:
			tex_res = tex_stone
			tint = Color(0.70, 0.56, 0.36)
			sh_tint = Color(0.22, 0.15, 0.09)
		elif "sandstone" in low:
			tex_res = tex_stone
			tint = Color(0.88, 0.74, 0.46)
			sh_tint = Color(0.28, 0.19, 0.10)
		elif "marble" in low:
			tex_res = tex_deco if ("pilaster" in low or "cavea" in low) else tex_stone
			tint = orig_col.lerp(Color(0.90, 0.85, 0.76), 0.35)
			sh_tint = Color(0.22, 0.18, 0.15)
		elif "stonedeco" in low:
			tex_res = tex_deco if tex_deco else tex_stone
			tint = Color(0.74, 0.66, 0.55)
			sh_tint = Color(0.18, 0.14, 0.11)
		elif "stonedark" in low:
			tex_res = tex_stone
			tint = Color(0.38, 0.35, 0.32)
			sh_tint = Color(0.10, 0.09, 0.09)
		else:
			tex_res = tex_stone
			tint = Color(0.62, 0.58, 0.52)
			sh_tint = Color(0.15, 0.13, 0.12)

		var cache_key := "%s|%s|%s|%.3f|%.3f|%s" % [
			tint.to_html(false), sh_tint.to_html(false), accent_col.to_html(false),
			metal_sh, ol_thick, tex_res.resource_path if tex_res != null else ""
		]
		if style_cache.has(cache_key):
			mi.material_override = style_cache[cache_key]
			continue

		var smat := ShaderMaterial.new()
		smat.shader = LANDMARK_WOODCUT_SHADER
		smat.set_shader_parameter("albedo_tex", tex_res)
		smat.set_shader_parameter("use_texture", tex_res != null)
		smat.set_shader_parameter("albedo_tint", tint)
		smat.set_shader_parameter("shadow_tint", sh_tint)
		smat.set_shader_parameter("highlight_tint", Color(1.0, 0.94, 0.80))
		smat.set_shader_parameter("ink_color", Color(0.035, 0.022, 0.018, 1.0))
		smat.set_shader_parameter("rim_color", accent_col)
		smat.set_shader_parameter("triplanar_scale", tri_sc)
		smat.set_shader_parameter("hatch_strength", hatch_st)
		smat.set_shader_parameter("hatch_density", hatch_den)
		smat.set_shader_parameter("contour_ink_strength", 0.52)
		smat.set_shader_parameter("gouache_warmth", 0.42)
		smat.set_shader_parameter("metallic_sheen", metal_sh)
		smat.set_shader_parameter("rim_strength", 0.34)
		smat.set_shader_parameter("ao_ink_strength", 0.46)

		if ol_thick > 0.001:
			var ol := ShaderMaterial.new()
			ol.shader = LANDMARK_OUTLINE_SHADER
			ol.set_shader_parameter("outline_color", Color(0.032, 0.020, 0.016, 1.0))
			ol.set_shader_parameter("thickness", ol_thick)
			ol.set_shader_parameter("dist_scale", 0.0011)
			smat.next_pass = ol
		style_cache[cache_key] = smat
		mi.material_override = smat


func _spawn_era_monument(era: Dictionary) -> void:
	var pos: Vector3 = era["pos"]
	var m_root := Node3D.new()
	m_root.position = pos
	world_3d_root.add_child(m_root)
	era_towers.append(m_root)

	# Klikateľný pulzujúci magický kruh (predvolene rozsvietený na vybranej ére)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.08
	torus.outer_radius = 2.22
	ring.mesh = torus
	ring.position = Vector3(0, 0.06, 0)
	var ring_col := LialoTheme.mute_accent(era["border_col"], 0.45)
	ring.material_override = Toon.mat(ring_col, "", 0.0, Vector2.ONE, ring_col * 0.14)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = (ERAS_DATA.find(era) == selected_era_idx)
	m_root.add_child(ring)
	era_ring_meshes.append(ring)

	# Okultné blikotavé svetlo sviece / majáka nad každou pevnosťou
	var beacon := OmniLight3D.new()
	beacon.position = Vector3(0.0, 3.25, 0.40)
	beacon.light_color = Color(0.92, 0.78, 0.56).lerp(era["border_col"], 0.25)
	beacon.light_energy = 1.45 if (ERAS_DATA.find(era) == selected_era_idx) else 0.75
	beacon.omni_range = 8.4
	beacon.omni_attenuation = 1.40
	m_root.add_child(beacon)
	era_beacon_lights.append(beacon)

	# Golden wax-seal story badge indicating unseen era/flashback story comic
	var badge := Node3D.new()
	badge.name = "StorySealBadge3D"
	badge.position = Vector3(1.65, 1.35, 1.15)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.28
	dm.bottom_radius = 0.28
	dm.height = 0.08
	disc.mesh = dm
	disc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	disc.material_override = Toon.mat(Color(0.86, 0.22, 0.22), "", 0.0, Vector2.ONE, Color(0.95, 0.64, 0.18) * 0.45)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	badge.add_child(disc)
	var b_lbl := Label3D.new()
	b_lbl.text = "✦"
	b_lbl.font_size = 44
	b_lbl.pixel_size = 0.006
	b_lbl.modulate = Color(1.0, 0.90, 0.38)
	b_lbl.outline_size = 8
	b_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	b_lbl.position = Vector3(0.0, 0.0, 0.06)
	badge.add_child(b_lbl)
	m_root.add_child(badge)
	era_story_badges.append(badge)

	# Detailed Multi-Puff Woodcut Cumulus Storm Bank + Wax Seal Lock on Locked Eras
	var storm := Node3D.new()
	storm.name = "InkStormCloud3D"
	storm.position = Vector3(0.0, 1.95, 0.0)
	var smat := ShaderMaterial.new()
	smat.shader = INK_STORM_SHADER
	smat.set_shader_parameter("dissolve", 0.0)
	var cloud_puffs := [
		{"pos": Vector3(0.0, 0.55, 0.0),   "sc": Vector3(1.25, 0.85, 1.15)},
		{"pos": Vector3(-1.25, 0.15, 0.55), "sc": Vector3(1.05, 0.78, 1.00)},
		{"pos": Vector3(1.28, 0.22, 0.48),  "sc": Vector3(1.08, 0.80, 0.98)},
		{"pos": Vector3(-0.75, 0.35, -0.82),"sc": Vector3(1.12, 0.82, 1.05)},
		{"pos": Vector3(0.82, 0.38, -0.78), "sc": Vector3(1.06, 0.78, 1.02)},
		{"pos": Vector3(-1.55, -0.22, -0.15),"sc": Vector3(0.92, 0.68, 0.88)},
		{"pos": Vector3(1.58, -0.18, -0.20),"sc": Vector3(0.94, 0.70, 0.90)},
		{"pos": Vector3(0.0, -0.15, 1.05),  "sc": Vector3(1.10, 0.72, 0.92)},
		{"pos": Vector3(-0.62, 0.95, 0.25), "sc": Vector3(0.84, 0.66, 0.82)},
		{"pos": Vector3(0.58, 0.98, 0.18),  "sc": Vector3(0.86, 0.68, 0.84)},
		{"pos": Vector3(0.0, 1.18, -0.10),  "sc": Vector3(0.90, 0.72, 0.88)},
	]
	var shared_puff_mesh := SphereMesh.new()
	shared_puff_mesh.radius = 1.48
	shared_puff_mesh.height = 2.05
	shared_puff_mesh.radial_segments = 16
	shared_puff_mesh.rings = 8
	for cp in cloud_puffs:
		var puff := MeshInstance3D.new()
		puff.mesh = shared_puff_mesh
		puff.position = cp["pos"]
		puff.scale = cp["sc"]
		puff.material_override = smat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		storm.add_child(puff)
	MeshBatchHelper.merge_static_meshes(storm, false)
	var lock_lbl := Label3D.new()
	lock_lbl.text = "🔒"
	lock_lbl.font_size = 76
	lock_lbl.pixel_size = 0.008
	lock_lbl.outline_size = 12
	lock_lbl.outline_modulate = Color(0.06, 0.04, 0.02)
	lock_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lock_lbl.modulate = Color(0.98, 0.78, 0.28)
	lock_lbl.position = Vector3(0.0, 2.25, 0.35)
	storm.add_child(lock_lbl)
	storm.set_meta("storm_mat", smat)
	storm.visible = not Catalog.is_era_unlocked(run_profile, str(era.get("id", "antika")))
	m_root.add_child(storm)
	era_storm_clouds.append(storm)

	# Spoločný tmavý kamenný podstavec zapustený do zeme
	var base := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 1.68
	bc.bottom_radius = 1.88
	bc.height = 0.28
	bc.radial_segments = 8
	base.mesh = bc
	base.material_override = Toon.mat(Color(0.46, 0.41, 0.34), "res://assets/table/stone_floor.png", 0.035, Vector2(2.0, 2.0))
	base.position = Vector3(0, 0.14, 0)
	m_root.add_child(base)

	var era_id: String = str(era["id"])
	var glb_path := "res://assets/models/map/landmark_%s.glb" % era_id
	var loaded := false
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			var lm := packed.instantiate() as Node3D
			if lm != null:
				lm.name = "LandmarkGLB_" + era_id
				lm.position = Vector3(0.0, 0.26, 0.0)
				_apply_landmark_woodcut_style(lm, era["border_col"])
				MeshBatchHelper.merge_static_meshes(lm, true, "landmark_" + era_id)
				m_root.add_child(lm)
				loaded = true
	if not loaded:
		var fb := MeshInstance3D.new()
		var fbm := BoxMesh.new()
		fbm.size = Vector3(1.5, 1.5, 1.5)
		fb.mesh = fbm
		fb.position = Vector3(0.0, 1.0, 0.0)
		fb.material_override = Toon.mat(era["border_col"], "", 0.03)
		m_root.add_child(fb)

	# BIG bold heraldic monument title when unlocked (subtle dimmed nameplate when covered by clouds)
	var is_era_open := Catalog.is_era_unlocked(run_profile, era_id)
	var label3d := Label3D.new()
	var base_title := _tr(str(era["name"]), str(era.get("name_cs", era["name"])))
	label3d.text = ("✦ " + base_title.to_upper() + " ✦") if is_era_open else base_title
	label3d.font = _get_font(true)
	label3d.font_size = 86 if is_era_open else 48
	label3d.pixel_size = 0.0085 if is_era_open else 0.0062
	label3d.outline_size = 18 if is_era_open else 8
	label3d.outline_modulate = Color(0.05, 0.03, 0.02, 0.98)
	label3d.modulate = Color(1.0, 0.92, 0.56) if is_era_open else Color(0.72, 0.68, 0.60, 0.85)
	label3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label3d.position = Vector3(0, 0.95 if is_era_open else 0.68, 2.75)
	m_root.add_child(label3d)
	era_label3d_nodes.append({"lbl": label3d, "en": str(era["name"]), "cs": str(era.get("name_cs", era["name"])), "era_id": era_id})

func _make_book_panel_style() -> StyleBoxFlat:
	return LialoTheme.make_panel_style(LialoTheme.BG_WALNUT_DEEP, LialoTheme.BORDER_GOLD, 2, 8, 14, 11)

func _build_3d_hud() -> void:
	hud_3d_control = Control.new()
	hud_3d_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_3d_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_3d_control.theme = game_theme
	ui_layer.add_child(hud_3d_control)

	var frame_tex := Toon.tex("res://assets/map/map_frame.png")
	if frame_tex:
		var frame := TextureRect.new()
		frame.texture = frame_tex
		frame.modulate = Color(0.84, 0.77, 0.66, 1.0)
		frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud_3d_control.add_child(frame)
		map_frame_rect = frame

	# Populate floating styled Cloud Lore Text Bubbles drifting around the Chronicle Atlas
	map_cloud_bubbles = [
		{"text": _tr("✦ Sand & Riddles", "✦ Písek a hádanky"),  "era_idx": 0, "uv": Vector2(0.54, 0.72), "drift": Vector2(18.0, 9.0),  "spd": 0.65, "phase": 0.4},
		{"text": _tr("✦ Eagle's Oath", "✦ Přísaha orla"),    "era_idx": 1, "uv": Vector2(0.24, 0.56), "drift": Vector2(14.0, 11.0), "spd": 0.55, "phase": 1.6},
		{"text": _tr("✦ Crown of Iron", "✦ Železná koruna"),   "era_idx": 2, "uv": Vector2(0.26, 0.25), "drift": Vector2(16.0, 8.0),  "spd": 0.72, "phase": 2.9},
		{"text": _tr("✦ Black Sails", "✦ Černé plachty"),     "era_idx": 3, "uv": Vector2(0.70, 0.24), "drift": Vector2(15.0, 10.0), "spd": 0.60, "phase": 4.1},
		{"text": _tr("✦ Smoke & Gin", "✦ Kouř a gin"),     "era_idx": 4, "uv": Vector2(0.76, 0.48), "drift": Vector2(14.0, 9.0),  "spd": 0.58, "phase": 5.3},
		{"text": _tr("Ink & Fate Drift…", "Inkoust a osud…"), "era_idx": -1, "uv": Vector2(0.45, 0.23), "drift": Vector2(26.0, 10.0), "spd": 0.48, "phase": 0.9},
		{"text": _tr("Turn the Page…", "Otoč list…"),    "era_idx": -1, "uv": Vector2(0.58, 0.62), "drift": Vector2(24.0, 12.0), "spd": 0.44, "phase": 3.4},
		{"text": "Hic Svnt Dracones", "era_idx": -1, "uv": Vector2(0.10, 0.44), "drift": Vector2(8.0, 16.0),  "spd": 0.52, "phase": 2.1},
	]

	# Illuminated Grimoire / Open Book Chrome: calfskin leather cover, deckle page leaves,
	# recessed aperture shadow, open-book spine gutter fold, crimson silk bookmark & floating cloud bubbles!
	book_folio_fx = Control.new()
	book_folio_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	book_folio_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book_folio_fx.draw.connect(func():
		var vp := book_folio_fx.size
		if vp.x < 64.0 or vp.y < 64.0:
			return
		var t := Time.get_ticks_msec() * 0.001
		var open_u := ease(clampf(map_open_time / 0.85, 0.0, 1.0), 0.35) if map_open_active else 1.0
		var win_r := Rect2(vp.x * 0.172, vp.y * 0.145, vp.x * 0.652, vp.y * 0.713)

		# 2. Inner recessed page drop-shadow inside map window (creates deep book-page well)
		for s_i in range(6):
			var inset := float(s_i) * 6.0
			var alpha := (1.0 - float(s_i) / 6.0) * 0.24
			var r_in := Rect2(win_r.position + Vector2(inset, inset), win_r.size - Vector2(inset * 2.0, inset * 2.0))
			book_folio_fx.draw_rect(r_in, Color(0.03, 0.02, 0.015, alpha), false, 7.0)

		# Candlelight reveal veil gently lifting as folio opens
		if open_u < 0.99:
			book_folio_fx.draw_rect(win_r, Color(0.025, 0.018, 0.014, (1.0 - open_u) * 0.88))

		# 3. Open-Book Spine Gutter Shadow & Binding Thread Stitches down the center!
		var spine_x := vp.x * 0.50
		var y_top := win_r.position.y + 4.0
		var y_bot := win_r.position.y + win_r.size.y - 4.0
		for g_i in range(11):
			var d_frac := (float(g_i) - 5.0) / 5.0
			var gx := spine_x + d_frac * 24.0
			var ga := (1.0 - absf(d_frac)) * 0.20 * open_u
			book_folio_fx.draw_line(Vector2(gx, y_top), Vector2(gx, y_bot), Color(0.03, 0.02, 0.015, ga), 5.2)
		book_folio_fx.draw_line(Vector2(spine_x, y_top), Vector2(spine_x, y_bot), Color(0.08, 0.05, 0.03, 0.34 * open_u), 1.4)
		for st_y in [y_top + 18.0, y_top + 36.0, y_bot - 36.0, y_bot - 18.0]:
			book_folio_fx.draw_line(Vector2(spine_x - 8.0, st_y), Vector2(spine_x + 8.0, st_y), Color(0.32, 0.24, 0.15, 0.45 * open_u), 1.8)

		# 4. Crimson Silk Bookmark Ribbon dropping smoothly along top-right page margin
		var rib_drop := ease(clampf((map_open_time - 0.12) / 0.55, 0.0, 1.0), 0.32) if map_open_active else 1.0
		var rx := vp.x * 0.885
		var ry0 := 10.0
		var ry1 := lerpf(16.0, vp.y * 0.145 + 18.0, rib_drop)
		var sway := sin(t * 1.4) * 2.5
		var rib_poly := PackedVector2Array([
			Vector2(rx - 13.0, ry0),
			Vector2(rx + 13.0, ry0),
			Vector2(rx + 13.0 + sway, ry1 + 14.0),
			Vector2(rx + sway, ry1),
			Vector2(rx - 13.0 + sway, ry1 + 14.0),
		])
		book_folio_fx.draw_colored_polygon(rib_poly, Color(0.46, 0.08, 0.08, 0.94 * clampf(rib_drop * 1.4, 0.0, 1.0)))
		book_folio_fx.draw_polyline(rib_poly, Color(0.76, 0.56, 0.22, 0.80 * clampf(rib_drop * 1.4, 0.0, 1.0)), 1.4)

		# 5. Step-by-Step Guiding Arrows (šipky) along the Campaign Trail + Pulsing Target Arrow over the Active Monument!
		var c_pulse := 0.07 + sin(t * 5.2) * 0.015 + cos(t * 8.4) * 0.008
		book_folio_fx.draw_circle(Vector2(win_r.position.x + 28.0, win_r.position.y + win_r.size.y - 32.0), 190.0, Color(1.0, 0.66, 0.26, c_pulse * open_u))
		var df := _get_font(true)
		book_folio_fx.draw_string(df, Vector2(vp.x * 0.50 - 140.0, vp.y * 0.134), _tr("☾  CHRONICLE ATLAS  •  FOL. IV  ☽", "☾  KRONIKA SVĚTA  •  FOL. IV  ☽"), HORIZONTAL_ALIGNMENT_CENTER, 280.0, 13, Color(0.18, 0.12, 0.08, 0.78 * open_u))

		if is_instance_valid(cam_3d):
			# Draw animated directional arrows (šipky) connecting the Campaign Eras in sequence!
			for ei in range(ERAS_DATA.size() - 1):
				var p0_w: Vector3 = ERAS_DATA[ei]["pos"] + Vector3(0.0, 0.8, 0.0)
				var p1_w: Vector3 = ERAS_DATA[ei + 1]["pos"] + Vector3(0.0, 0.8, 0.0)
				if cam_3d.is_position_behind(p0_w) or cam_3d.is_position_behind(p1_w):
					continue
				var s0 := cam_3d.unproject_position(p0_w)
				var s1 := cam_3d.unproject_position(p1_w)
				var seg_v := s1 - s0
				var seg_len := seg_v.length()
				if seg_len < 36.0:
					continue
				var dir_2d := seg_v / seg_len
				var perp_2d := Vector2(-dir_2d.y, dir_2d.x)
				var is_active_leg := (ei == selected_era_idx)
				for ai in range(1, 4):
					var u_arr := fmod((float(ai) / 4.0) + t * 0.35, 1.0)
					var apt := s0.lerp(s1, clampf(u_arr, 0.18, 0.82))
					if not win_r.grow(-24.0).has_point(apt):
						continue
					var a_col := Color(1.0, 0.88, 0.32, 0.92 * open_u) if is_active_leg else Color(0.84, 0.68, 0.36, 0.52 * open_u)
					var arr_poly := PackedVector2Array([
						apt + dir_2d * 9.0,
						apt - dir_2d * 6.0 + perp_2d * 7.0,
						apt - dir_2d * 3.0,
						apt - dir_2d * 6.0 - perp_2d * 7.0,
					])
					book_folio_fx.draw_colored_polygon(arr_poly, a_col)
					book_folio_fx.draw_polyline(arr_poly + PackedVector2Array([arr_poly[0]]), Color(0.08, 0.04, 0.02, a_col.a), 1.6)
	)
	hud_3d_control.add_child(book_folio_fx)

	var needle_tex := Toon.tex("res://assets/map/compass_needle.png")
	if needle_tex:
		var n_rect := TextureRect.new()
		n_rect.texture = needle_tex
		n_rect.anchor_left = 0.847
		n_rect.anchor_top = 0.745
		n_rect.anchor_right = 0.847
		n_rect.anchor_bottom = 0.745
		n_rect.offset_left = -64
		n_rect.offset_top = -64
		n_rect.offset_right = 64
		n_rect.offset_bottom = 64
		n_rect.pivot_offset = Vector2(64, 64)
		n_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		n_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		n_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud_3d_control.add_child(n_rect)
		compass_needle_ctrl = n_rect

	var edge_dust := CPUParticles2D.new()
	edge_dust.position = Vector2(640, 360)
	edge_dust.amount = 36
	edge_dust.lifetime = 4.2
	edge_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	edge_dust.emission_rect_extents = Vector2(620, 340)
	edge_dust.direction = Vector2(0.8, -0.35)
	edge_dust.spread = 35.0
	edge_dust.gravity = Vector2.ZERO
	edge_dust.initial_velocity_min = 12.0
	edge_dust.initial_velocity_max = 28.0
	edge_dust.scale_amount_min = 2.0
	edge_dust.scale_amount_max = 4.2
	edge_dust.color = Color(0.86, 0.74, 0.46, 0.30)
	hud_3d_control.add_child(edge_dust)

	var top_panel := PanelContainer.new()
	top_panel.position = Vector2(40, 28)
	top_panel.add_theme_stylebox_override("panel", _make_book_panel_style())
	hud_3d_control.add_child(top_panel)
	map_top_panel = top_panel

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	top_panel.add_child(hbox)

	var btn_back := Button.new()
	btn_back.text = _tr("← Main Menu", "← Hlavní menu")
	btn_back.add_theme_font_size_override("font_size", 17)
	btn_back.pressed.connect(func():
		_play_sfx("ui_click")
		_play_transition_to(func(): _switch_to(ScreenState.MAIN_MENU))
	)
	hbox.add_child(btn_back)
	map_btn_back = btn_back

	var btn_guide := Button.new()
	btn_guide.text = _tr("Duel Laws", "Pravidla")
	btn_guide.visible = false
	LialoIcons.apply_button_icon(btn_guide, "scroll", 16)
	btn_guide.add_theme_font_size_override("font_size", 17)
	btn_guide.pressed.connect(func():
		_play_sfx("ui_click")
		if map_nav_modal:
			map_nav_modal.visible = false
		_open_animated_modal(map_guide_modal)
		_animate_label_handwriting(map_guide_body, 110.0)
	)
	hbox.add_child(btn_guide)
	map_btn_guide = btn_guide

	var btn_nav := Button.new()
	btn_nav.text = _tr("Wayfinder", "Ovládání")
	btn_nav.visible = false
	LialoIcons.apply_button_icon(btn_nav, "help", 16)
	btn_nav.add_theme_font_size_override("font_size", 17)
	btn_nav.pressed.connect(func():
		_play_sfx("ui_click")
		if map_guide_modal:
			map_guide_modal.visible = false
		_open_animated_modal(map_nav_modal)
	)
	hbox.add_child(btn_nav)
	map_btn_nav = btn_nav

	var btn_deck := Button.new()
	btn_deck.text = _tr("Deck", "Balíček")
	LialoIcons.apply_button_icon(btn_deck, "cards", 16)
	btn_deck.add_theme_font_size_override("font_size", 17)
	btn_deck.pressed.connect(func():
		_play_sfx("ui_click")
		_open_deck_wizard_modal(false)
	)
	hbox.add_child(btn_deck)
	map_btn_deck = btn_deck

	var btn_shop := Button.new()
	btn_shop.text = _tr("Shop", "Obchod")
	LialoIcons.apply_button_icon(btn_shop, "coin", 16)
	btn_shop.visible = true
	btn_shop.add_theme_font_size_override("font_size", 17)
	btn_shop.pressed.connect(func():
		_play_sfx("ui_click")
		_open_shop_modal(false)
	)
	hbox.add_child(btn_shop)
	map_btn_shop = btn_shop

	map_gold_lbl = Label.new()
	map_gold_lbl.text = "65"
	map_gold_lbl.add_theme_font_override("font", _get_font(true))
	map_gold_lbl.add_theme_font_size_override("font_size", 18)
	map_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
	hbox.add_child(map_gold_lbl)

	map_relics_row = HBoxContainer.new()
	map_relics_row.visible = false
	map_relics_row.add_theme_constant_override("separation", 5)
	hbox.add_child(map_relics_row)

	map_seals_btn = Button.new()
	map_seals_btn.visible = false
	map_seals_btn.text = _tr("🜲 Seals", "🜲 Pečeti")
	map_seals_btn.tooltip_text = _tr("Five Seals Ascension (I-V) & Ouroboros Endless", "Prokletí 5 Pečetí (I–V) & Ouroboros Endless")
	map_seals_btn.add_theme_font_size_override("font_size", 14)
	map_seals_btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	map_seals_btn.pressed.connect(func():
		_play_sfx("ui_click")
		open_seals_ascension_modal()
	)
	hbox.add_child(map_seals_btn)

	map_chapters_btn = Button.new()
	map_chapters_btn.visible = false
	map_chapters_btn.text = _tr("Chapters", "Kapitoly")
	map_chapters_btn.tooltip_text = _tr("Open Chronicle Chapter Navigator & Act VI Door", "Otevřít navigátor kapitol a VI. akt")
	map_chapters_btn.add_theme_font_size_override("font_size", 13)
	map_chapters_btn.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
	map_chapters_btn.pressed.connect(func():
		_play_sfx("ui_click")
		open_chapter_navigator_modal()
	)
	hbox.add_child(map_chapters_btn)

	map_quick_deck_btn = Button.new()
	map_quick_deck_btn.visible = false
	map_quick_deck_btn.text = _tr("Deck Switch", "Balíčky")
	map_quick_deck_btn.tooltip_text = _tr("Cycle saved deck presets (or open Deck Forge)", "Přepnout uložený balíček (nebo otevřít Kovárnu)")
	map_quick_deck_btn.add_theme_font_size_override("font_size", 13)
	map_quick_deck_btn.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
	map_quick_deck_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_cycle_quick_saved_deck()
	)
	hbox.add_child(map_quick_deck_btn)

	map_synergy_lbl = Label.new()
	map_synergy_lbl.visible = false
	map_synergy_lbl.name = "MapDeckSynergyPill"
	map_synergy_lbl.text = ""
	map_synergy_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(map_synergy_lbl, 12, Color(0.76, 0.92, 0.84), false, 1)
	hbox.add_child(map_synergy_lbl)

	map_resume_btn = Button.new()
	map_resume_btn.text = _tr("▶ Resume Battle", "▶ Pokračovat v bitvě")
	map_resume_btn.tooltip_text = _tr("Resume your auto-saved in-progress duel", "Obnovit rozehraný souboj přesně tam, kde jsi skončil")
	map_resume_btn.add_theme_font_size_override("font_size", 14)
	map_resume_btn.add_theme_color_override("font_color", Color(0.68, 0.86, 0.58))
	map_resume_btn.visible = not BattleRulesEngineScript.load_mid_battle().is_empty()
	map_resume_btn.pressed.connect(func():
		_play_sfx("ui_click")
		try_resume_mid_battle()
	)
	hbox.add_child(map_resume_btn)

	map_print_btn = Button.new()
	map_print_btn.text = _tr("Ultra Detailed", "Ultra Detailní")
	map_print_btn.tooltip_text = _tr("Ultra Detailed Mode", "Režim Ultra Detailní")
	map_print_btn.add_theme_font_size_override("font_size", 16)
	map_print_btn.visible = false
	map_print_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_apply_woodcut_mode(3, true)
	)
	hbox.add_child(map_print_btn)

	# World map top-right audio pill removed in v0.5.1 (managed via Options menu)

	# Dedicated ornate wooden Shop plaque on Campaign Map (top-right, clear of top_panel & compass)
	map_wooden_shop_sign = _create_wooden_sign(
		_tr("PEDDLER'S SHOP", "OBCHODNÍKŮV VŮZ"),
		1,
		false,
		Vector2(280, 72),
		30.0,
		20,
		true,
		func():
			_play_sfx("ui_click")
			_open_shop_modal(false),
		false,
		false
	)
	map_wooden_shop_sign.anchor_left = 1.0
	map_wooden_shop_sign.anchor_top = 0.0
	map_wooden_shop_sign.anchor_right = 1.0
	map_wooden_shop_sign.anchor_bottom = 0.0
	map_wooden_shop_sign.offset_left = -316.0
	map_wooden_shop_sign.offset_top = 24.0
	map_wooden_shop_sign.offset_right = -36.0
	map_wooden_shop_sign.offset_bottom = 96.0
	map_wooden_shop_sign.visible = false
	hud_3d_control.add_child(map_wooden_shop_sign)

	# Compact bottom-left Era Card (auto-hides after 3s of inactivity unless hovered)
	campaign_card_panel = PanelContainer.new()
	campaign_card_panel.anchor_left = 0.0
	campaign_card_panel.anchor_top = 1.0
	campaign_card_panel.anchor_right = 0.0
	campaign_card_panel.anchor_bottom = 1.0
	campaign_card_panel.offset_left = 28
	campaign_card_panel.offset_top = -168
	campaign_card_panel.offset_right = 418
	campaign_card_panel.offset_bottom = -24
	campaign_card_panel.add_theme_stylebox_override("panel", _make_book_panel_style())
	hud_3d_control.add_child(campaign_card_panel)

	_era_card_hide_timer = Timer.new()
	_era_card_hide_timer.wait_time = 3.0
	_era_card_hide_timer.one_shot = true
	_era_card_hide_timer.timeout.connect(func():
		if _era_card_hovered or not is_instance_valid(campaign_card_panel) or not campaign_card_panel.visible:
			return
		var g_rect := campaign_card_panel.get_global_rect()
		if g_rect.has_point(campaign_card_panel.get_global_mouse_position()):
			_era_card_hide_timer.start(1.5)
			return
		var htw := campaign_card_panel.create_tween()
		htw.tween_property(campaign_card_panel, "modulate:a", 0.0, 0.28)
		htw.tween_callback(func():
			if is_instance_valid(campaign_card_panel) and not _era_card_hovered:
				campaign_card_panel.visible = false
		)
	)
	campaign_card_panel.add_child(_era_card_hide_timer)
	campaign_card_panel.mouse_entered.connect(func():
		_era_card_hovered = true
		if is_instance_valid(_era_card_hide_timer):
			_era_card_hide_timer.stop()
		if is_instance_valid(campaign_card_panel):
			campaign_card_panel.modulate.a = 1.0
	)
	campaign_card_panel.mouse_exited.connect(func():
		_era_card_hovered = false
		if is_instance_valid(_era_card_hide_timer) and is_instance_valid(campaign_card_panel) and campaign_card_panel.visible:
			_era_card_hide_timer.start(3.0)
	)

	var cvbox := VBoxContainer.new()
	cvbox.add_theme_constant_override("separation", 6)
	campaign_card_panel.add_child(cvbox)

	campaign_title_lbl = Label.new()
	campaign_title_lbl.add_theme_font_override("font", _get_font(true))
	campaign_title_lbl.add_theme_font_size_override("font_size", 19)
	campaign_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	cvbox.add_child(campaign_title_lbl)

	campaign_desc_lbl = Label.new()
	campaign_desc_lbl.add_theme_font_size_override("font_size", 13)
	campaign_desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	campaign_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cvbox.add_child(campaign_desc_lbl)

	campaign_tier_row = HBoxContainer.new()
	campaign_tier_row.visible = false
	campaign_tier_row.add_theme_constant_override("separation", 8)
	cvbox.add_child(campaign_tier_row)

	var asc_minus := Button.new()
	asc_minus.text = "◀"
	asc_minus.custom_minimum_size = Vector2(34, 30)
	asc_minus.pressed.connect(func():
		_play_sfx("ui_click")
		var a := clampi(int(run_profile.get("ascension", 1)) - 1, 1, Catalog.MAX_ASCENSION)
		run_profile["ascension"] = a
		Catalog.save_profile(run_profile)
		_refresh_map_roguelite_hud()
		_update_campaign_card(selected_era_idx)
	)
	campaign_tier_row.add_child(asc_minus)

	asc_val_lbl = Label.new()
	asc_val_lbl.text = "Ascension 1/10"
	asc_val_lbl.add_theme_font_override("font", _get_font(true))
	asc_val_lbl.add_theme_font_size_override("font_size", 14)
	asc_val_lbl.add_theme_color_override("font_color", Color(0.74, 0.90, 1.0))
	campaign_tier_row.add_child(asc_val_lbl)

	var asc_plus := Button.new()
	asc_plus.text = "▶"
	asc_plus.custom_minimum_size = Vector2(34, 30)
	asc_plus.pressed.connect(func():
		_play_sfx("ui_click")
		var max_a := clampi(int(run_profile.get("highest_ascension", 1)), 1, Catalog.MAX_ASCENSION)
		var cur_a := int(run_profile.get("ascension", 1))
		if cur_a < max_a:
			run_profile["ascension"] = cur_a + 1
			Catalog.save_profile(run_profile)
			_refresh_map_roguelite_hud()
			_update_campaign_card(selected_era_idx)
		else:
			_play_sfx("error")
	)
	campaign_tier_row.add_child(asc_plus)

	endless_toggle_btn = Button.new()
	endless_toggle_btn.text = "∞ Epoch 6 Endless"
	endless_toggle_btn.custom_minimum_size = Vector2(180, 30)
	endless_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	endless_toggle_btn.pressed.connect(func():
		if not bool(run_profile.get("endless_unlocked", false)):
			_play_sfx("error")
			return
		_play_sfx("ui_click")
		endless_mode_selected = not endless_mode_selected
		_update_campaign_card(selected_era_idx)
	)
	campaign_tier_row.add_child(endless_toggle_btn)

	campaign_diff_btn = Button.new()
	campaign_diff_btn.visible = false
	campaign_diff_btn.text = _tr("Mode: Traveler  [Switch]", "Režim: Poutník  [Přepnout]")
	campaign_diff_btn.custom_minimum_size = Vector2(0, 32)
	campaign_diff_btn.add_theme_font_override("font", _get_font(true))
	campaign_diff_btn.add_theme_font_size_override("font_size", 15)
	campaign_diff_btn.pressed.connect(func():
		_play_sfx("ui_click")
		var cur_d := str(run_profile.get("campaign_difficulty", "traveler"))
		run_profile["campaign_difficulty"] = "classic" if cur_d == "traveler" else "traveler"
		Catalog.save_profile(run_profile)
		_refresh_map_roguelite_hud()
		_update_campaign_card(selected_era_idx)
	)
	cvbox.add_child(campaign_diff_btn)

	var c_act_row := HBoxContainer.new()
	c_act_row.add_theme_constant_override("separation", 8)
	cvbox.add_child(c_act_row)

	campaign_play_btn = Button.new()
	campaign_play_btn.custom_minimum_size = Vector2(0, 38)
	campaign_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campaign_play_btn.add_theme_font_size_override("font_size", 16)
	campaign_play_btn.pressed.connect(func():
		_play_sfx("ui_click")
		var sel_i := clampi(selected_era_idx, 0, ERAS_DATA.size() - 1)
		if endless_mode_selected:
			_play_transition_to(func():
				_launch_era_battle(sel_i)
			)
		else:
			_enter_era_region_with_zoom(sel_i)
	)
	c_act_row.add_child(campaign_play_btn)

	campaign_replay_story_btn = Button.new()
	campaign_replay_story_btn.visible = COMICS_ENABLED
	campaign_replay_story_btn.text = _tr("Story", "Příběh")
	LialoIcons.apply_button_icon(campaign_replay_story_btn, "scroll", 14)
	campaign_replay_story_btn.custom_minimum_size = Vector2(96, 38)
	campaign_replay_story_btn.add_theme_font_size_override("font_size", 13)
	campaign_replay_story_btn.pressed.connect(func():
		_play_sfx("ui_click")
		var e_sel: Dictionary = ERAS_DATA[clampi(selected_era_idx, 0, ERAS_DATA.size() - 1)]
		var cid := _get_pre_battle_story_comic_id(str(e_sel.get("id", "antika")), 0, false)
		if cid != "":
			_play_story_comic_once(cid, Callable(), true)
	)
	c_act_row.add_child(campaign_replay_story_btn)
	_build_roguelite_modals()
	_refresh_map_roguelite_hud()
	_update_campaign_card(0)

	# Centered animated modals: Rules + Second cozy Navigation popup
	_build_map_guide_modal()

func _draw_cloud_bubble(ctrl: Control, cen: Vector2, txt: String, font: Font, alpha: float, sc: float, highlight: bool) -> void:
	var txt_w := clampf(float(txt.length()) * 7.8 + 30.0, 98.0, 310.0) * sc
	var puffs := [
		{"off": Vector2(-txt_w * 0.34, 2.0) * sc,  "r": 14.5 * sc},
		{"off": Vector2(txt_w * 0.34, 2.0) * sc,   "r": 14.5 * sc},
		{"off": Vector2(-txt_w * 0.16, -8.5) * sc, "r": 16.5 * sc},
		{"off": Vector2(txt_w * 0.16, -7.5) * sc,  "r": 15.5 * sc},
		{"off": Vector2(0.0, 4.5) * sc,            "r": 16.0 * sc},
	]
	var sh_col := Color(0.04, 0.025, 0.02, 0.34 * alpha)
	for pf in puffs:
		ctrl.draw_circle(cen + (pf["off"] as Vector2) + Vector2(2.0, 4.0), float(pf["r"]) + 2.0, sh_col)
	var ink_c := Color(0.55, 0.34, 0.10, 0.92 * alpha) if highlight else Color(0.16, 0.11, 0.08, 0.85 * alpha)
	for pf in puffs:
		ctrl.draw_circle(cen + (pf["off"] as Vector2), float(pf["r"]) + 2.0, ink_c)
	var fill_c := Color(0.95, 0.90, 0.76, 0.90 * alpha) if highlight else Color(0.86, 0.81, 0.70, 0.82 * alpha)
	ctrl.draw_rect(Rect2(cen - Vector2(txt_w * 0.34, 10.5 * sc), Vector2(txt_w * 0.68, 21.0 * sc)), fill_c)
	for pf in puffs:
		ctrl.draw_circle(cen + (pf["off"] as Vector2), float(pf["r"]), fill_c)
	# Small drifting cloud-whisper tail beads
	ctrl.draw_circle(cen + Vector2(-txt_w * 0.14, 19.0 * sc), 4.2 * sc, ink_c)
	ctrl.draw_circle(cen + Vector2(-txt_w * 0.14, 19.0 * sc), 2.8 * sc, fill_c)
	ctrl.draw_circle(cen + Vector2(-txt_w * 0.21, 25.0 * sc), 2.5 * sc, ink_c)
	var txt_col := Color(0.14, 0.08, 0.05, 0.95 * alpha)
	ctrl.draw_string(font, cen + Vector2(-txt_w * 0.5, 4.5 * sc), txt, HORIZONTAL_ALIGNMENT_CENTER, txt_w, maxi(10, int(round(12.0 * sc))), txt_col)

func _play_map_opening_animations() -> void:
	# 10 Choreographed Map Opening Animations when opening the Chronicle Atlas!
	map_open_active = true
	map_open_time = 0.0

	# 1) Camera Aerial Swoop & Zoom Settle
	if is_instance_valid(cam_3d):
		cam_zoom = 1.28
		cam_3d.position = Vector3(0.0, 27.5, 16.5)

	# 2) Folio Border Scale & Fade-In
	if is_instance_valid(map_frame_rect):
		map_frame_rect.pivot_offset = map_frame_rect.size * 0.5
		map_frame_rect.scale = Vector2(1.045, 1.045)
		map_frame_rect.modulate.a = 0.2
		var ftw := map_frame_rect.create_tween().set_parallel(true)
		ftw.tween_property(map_frame_rect, "scale", Vector2.ONE, 0.56).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ftw.tween_property(map_frame_rect, "modulate:a", 1.0, 0.42)

	# 3) Top Parchment Toolbar Slide-Down
	if is_instance_valid(map_top_panel):
		map_top_panel.position = Vector2(40, -52)
		map_top_panel.modulate.a = 0.0
		var ttw := map_top_panel.create_tween().set_parallel(true)
		ttw.tween_property(map_top_panel, "position:y", 28.0, 0.46).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ttw.tween_property(map_top_panel, "modulate:a", 1.0, 0.34).set_delay(0.08)

	# 4) Bottom Era Chronicle Plaque Rise (compact 3s auto-hide)
	if is_instance_valid(campaign_card_panel):
		campaign_card_panel.visible = true
		campaign_card_panel.offset_top = -120
		campaign_card_panel.offset_bottom = 24
		campaign_card_panel.modulate.a = 0.0
		var ctw := campaign_card_panel.create_tween().set_parallel(true)
		ctw.tween_property(campaign_card_panel, "offset_top", -168.0, 0.42).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ctw.tween_property(campaign_card_panel, "offset_bottom", -24.0, 0.42).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ctw.tween_property(campaign_card_panel, "modulate:a", 1.0, 0.30).set_delay(0.12)
		if is_instance_valid(_era_card_hide_timer):
			_era_card_hide_timer.start(3.5)

	# 5) 5 Era Monuments Staggered Pop-Up
	for i in range(era_towers.size()):
		var tw_n := era_towers[i]
		if is_instance_valid(tw_n):
			tw_n.scale = Vector3(0.06, 0.06, 0.06)
			var mtw := tw_n.create_tween()
			mtw.tween_interval(0.10 + float(i) * 0.075)
			mtw.tween_property(tw_n, "scale", Vector3.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 6) 5 Floating Era Medallions Swoop-In (swoop curve smoothly blended in _process via map_open_time)
	# 7) Crimson Expedition Wax Beads Sequential Path Ripple
	for bi in range(map_trail_beads.size()):
		var bd := map_trail_beads[bi]
		if is_instance_valid(bd):
			bd.scale = Vector3(0.01, 0.01, 0.01)
			var btw := bd.create_tween()
			btw.tween_interval(0.16 + float(bi) * 0.012)
			btw.tween_property(bd, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 8) Compass Rose Calibration Spin (blended cleanly in _process via map_open_time)
	# 9) Occult Candle Beacons Flare Ignition
	for i in range(era_beacon_lights.size()):
		var bl := era_beacon_lights[i]
		if is_instance_valid(bl):
			var tgt_e := 1.35 if (i == selected_era_idx) else 0.65
			bl.light_energy = 0.0
			var ltw := bl.create_tween()
			ltw.tween_property(bl, "light_energy", tgt_e, 0.52).set_delay(0.18 + float(i) * 0.07)

	# 10) Book Folio Spine / Bookmark Ribbon / Cloud Whisper Blossom (driven in book_folio_fx via map_open_time)
	var zoom_tw := create_tween()
	zoom_tw.tween_property(self, "cam_zoom", 1.0, 0.76).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _make_modal_card_style(bg_col: Color, border_col: Color) -> StyleBoxFlat:
	return LialoTheme.make_panel_style(bg_col, border_col, 3, 14, 18, 15)

func _build_roguelite_modals() -> void:
	# 1. TRAVELING ALCHEMIST & MERCHANT SHOP MODAL
	shop_modal = PanelContainer.new()
	shop_modal.anchor_left = 0.5
	shop_modal.anchor_top = 0.5
	shop_modal.anchor_right = 0.5
	shop_modal.anchor_bottom = 0.5
	shop_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	shop_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	shop_modal.offset_left = -430
	shop_modal.offset_top = -295
	shop_modal.offset_right = 430
	shop_modal.offset_bottom = 295
	shop_modal.visible = false
	shop_modal.clip_contents = true
	shop_modal.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.08, 0.06, 0.05, 0.96), Color(0.95, 0.78, 0.30)))
	ui_layer.add_child(shop_modal)

	_shop_forge_bg_canvas = Control.new()
	_shop_forge_bg_canvas.name = "ShopForgeAnimBg"
	_shop_forge_bg_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_forge_bg_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shop_forge_bg_canvas.draw.connect(func():
		var sz := _shop_forge_bg_canvas.size
		if sz.x < 10.0 or sz.y < 10.0:
			return
		var st := float(Time.get_ticks_msec()) * 0.001
		var flick := 0.5 + 0.5 * sin(st * 5.6) * cos(st * 3.4)
		_shop_forge_bg_canvas.draw_circle(Vector2(sz.x * 0.5, sz.y * 0.14), sz.x * 0.44, Color(0.96, 0.54, 0.14, 0.05 + 0.025 * flick))
		for ei in range(28):
			var eu := fmod(st * (0.11 + float(ei % 4) * 0.03) + float(ei) * 0.089, 1.0)
			var ex := fmod(float(ei) * 149.7, sz.x) + sin(st * 2.1 + float(ei)) * 14.0
			var ey := lerpf(sz.y, 0.0, eu)
			var ea := sin(eu * PI) * 0.44
			_shop_forge_bg_canvas.draw_circle(Vector2(ex, ey), 2.3 if (ei % 3 != 0) else 1.4, Color(1.0, 0.74, 0.24, ea))
	)
	shop_modal.add_child(_shop_forge_bg_canvas)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 10)
	shop_modal.add_child(svb)

	var shdr := HBoxContainer.new()
	shdr.add_theme_constant_override("separation", 12)
	svb.add_child(shdr)

	shop_title_lbl = Label.new()
	shop_title_lbl.text = _tr("✦ RUNECASTER'S BAZAAR ✦", "✦ RUNOVÝ OBCHOD ✦")
	shop_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_title_lbl.add_theme_font_override("font", _get_font(true))
	shop_title_lbl.add_theme_font_size_override("font_size", 25)
	shop_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	shdr.add_child(shop_title_lbl)

	shop_gold_lbl = Label.new()
	shop_gold_lbl.text = "65"
	shop_gold_lbl.add_theme_font_override("font", _get_font(true))
	shop_gold_lbl.add_theme_font_size_override("font_size", 22)
	shop_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
	shdr.add_child(shop_gold_lbl)

	var shop_scroll := ScrollContainer.new()
	shop_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svb.add_child(shop_scroll)

	shop_items_box = VBoxContainer.new()
	shop_items_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_items_box.add_theme_constant_override("separation", 10)
	shop_scroll.add_child(shop_items_box)

	var s_ftr := HBoxContainer.new()
	s_ftr.alignment = BoxContainer.ALIGNMENT_END
	s_ftr.add_theme_constant_override("separation", 12)
	svb.add_child(s_ftr)

	var reroll_btn := Button.new()
	reroll_btn.text = _tr("Reroll (15 g)", "Nová nabídka (15 g)")
	LialoIcons.apply_button_icon(reroll_btn, "dice", 16)
	reroll_btn.add_theme_font_size_override("font_size", 16)
	reroll_btn.custom_minimum_size = Vector2(215, 42)
	reroll_btn.pressed.connect(func():
		_reroll_shop_offers()
	)
	s_ftr.add_child(reroll_btn)
	shop_reroll_btn = reroll_btn

	var shop_close := Button.new()
	shop_close.text = _tr("Return to Map", "Zpět na mapu")
	LialoIcons.apply_button_icon(shop_close, "check", 16)
	shop_close.add_theme_font_size_override("font_size", 16)
	shop_close.custom_minimum_size = Vector2(180, 42)
	shop_close.pressed.connect(func():
		_play_sfx("ui_click")
		_close_animated_modal(shop_modal)
		_refresh_map_roguelite_hud()
		_update_campaign_card(selected_era_idx)
		_maybe_launch_pending_deck_builder_tutorial()
	)
	s_ftr.add_child(shop_close)
	shop_close_btn = shop_close

	# 1A. 3D MARINGOTKA / PEDDLER STALL SHOP
	peddler_stall_container = SubViewportContainer.new()
	peddler_stall_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	peddler_stall_container.stretch = true
	peddler_stall_container.visible = false
	peddler_stall_container.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_layer.add_child(peddler_stall_container)

	peddler_stall_viewport = SubViewport.new()
	peddler_stall_viewport.own_world_3d = true
	peddler_stall_viewport.transparent_bg = false
	peddler_stall_viewport.msaa_3d = Viewport.MSAA_2X
	peddler_stall_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	peddler_stall_container.add_child(peddler_stall_viewport)

	peddler_stall_3d = PeddlerStall3DScript.new()
	peddler_stall_3d.buy_requested.connect(_buy_shop_offer)
	peddler_stall_3d.reroll_requested.connect(_reroll_shop_offers)
	peddler_stall_3d.close_requested.connect(_close_peddler_stall)
	peddler_stall_viewport.add_child(peddler_stall_3d)

	# 1B. DECK SCULPTING & ALCHEMY TARGET PICKER MODAL
	sculpt_modal = PanelContainer.new()
	sculpt_modal.anchor_left = 0.5
	sculpt_modal.anchor_top = 0.5
	sculpt_modal.anchor_right = 0.5
	sculpt_modal.anchor_bottom = 0.5
	sculpt_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sculpt_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	sculpt_modal.offset_left = -465
	sculpt_modal.offset_top = -310
	sculpt_modal.offset_right = 465
	sculpt_modal.offset_bottom = 310
	sculpt_modal.visible = false
	sculpt_modal.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.08, 0.06, 0.10, 0.98), Color(0.68, 0.92, 0.48)))
	ui_layer.add_child(sculpt_modal)

	var sc_vb := VBoxContainer.new()
	sc_vb.add_theme_constant_override("separation", 10)
	sculpt_modal.add_child(sc_vb)

	sculpt_title_lbl = Label.new()
	sculpt_title_lbl.text = _tr("RUNEFORGE — CARD TRANSMUTATION", "RUNOVÁ KOVÁRNA — ÚPRAVA KARET")
	sculpt_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sculpt_title_lbl.add_theme_font_override("font", _get_font(true))
	sculpt_title_lbl.add_theme_font_size_override("font_size", 24)
	sculpt_title_lbl.add_theme_color_override("font_color", Color(0.86, 0.96, 0.54))
	sc_vb.add_child(sculpt_title_lbl)

	sculpt_desc_lbl = Label.new()
	sculpt_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sculpt_desc_lbl.add_theme_font_size_override("font_size", 16)
	sculpt_desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.85))
	sc_vb.add_child(sculpt_desc_lbl)

	sculpt_suit_bar = HBoxContainer.new()
	sculpt_suit_bar.add_theme_constant_override("separation", 10)
	sculpt_suit_bar.visible = false
	sc_vb.add_child(sculpt_suit_bar)

	var suit_opts := [
		{"id": "CERVEN", "en": "Hearts", "cs": "Srdce",  "col": Color(0.96, 0.34, 0.38)},
		{"id": "ZALUD",  "en": "Acorns", "cs": "Žaludy", "col": Color(0.90, 0.72, 0.38)},
		{"id": "ZELEN",  "en": "Leaves", "cs": "Listy",  "col": Color(0.32, 0.84, 0.62)},
		{"id": "GULA",   "en": "Bells",  "cs": "Kule",   "col": Color(1.0, 0.66, 0.28)},
	]
	for so in suit_opts:
		var sbtn := Button.new()
		sbtn.text = _tr(str(so["en"]), str(so["cs"]))
		sbtn.set_meta("en_label", str(so["en"]))
		sbtn.set_meta("cs_label", str(so["cs"]))
		var crest_ic := suit_crest_cache.get(str(so["id"]), null) as Texture2D
		if crest_ic != null:
			sbtn.icon = crest_ic
			sbtn.expand_icon = true
		sbtn.custom_minimum_size = Vector2(180, 38)
		sbtn.add_theme_font_size_override("font_size", 16)
		sbtn.add_theme_color_override("font_color", so["col"])
		var target_sid: String = str(so["id"])
		sbtn.pressed.connect(func():
			_play_sfx("ui_click")
			sculpt_selected_suit = target_sid
			_rebuild_sculpt_grid()
		)
		sculpt_suit_bar.add_child(sbtn)

	var sc_scroll := ScrollContainer.new()
	sc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_vb.add_child(sc_scroll)

	sculpt_grid = GridContainer.new()
	sculpt_grid.columns = 8
	sculpt_grid.add_theme_constant_override("h_separation", 6)
	sculpt_grid.add_theme_constant_override("v_separation", 6)
	sculpt_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_scroll.add_child(sculpt_grid)

	var sc_cancel := Button.new()
	sc_cancel.text = _tr("← Back to Shop", "← Zpět do obchodu")
	sc_cancel.add_theme_font_size_override("font_size", 16)
	sc_cancel.custom_minimum_size = Vector2(220, 40)
	sc_cancel.size_flags_horizontal = Control.SIZE_SHRINK_END
	sc_cancel.pressed.connect(func():
		_play_sfx("ui_click")
		sculpt_pending_offer_idx = -1
		_close_animated_modal(sculpt_modal)
		_open_animated_modal(shop_modal)
	)
	sc_vb.add_child(sc_cancel)
	sculpt_cancel_btn = sc_cancel

	# 2. LIALO ALMANAC & CUSTOM ART CODEX MODAL
	almanac_modal = PanelContainer.new()
	almanac_modal.anchor_left = 0.5
	almanac_modal.anchor_top = 0.5
	almanac_modal.anchor_right = 0.5
	almanac_modal.anchor_bottom = 0.5
	almanac_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	almanac_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	almanac_modal.offset_left = -520
	almanac_modal.offset_top = -305
	almanac_modal.offset_right = 520
	almanac_modal.offset_bottom = 305
	almanac_modal.visible = false
	almanac_modal.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.06, 0.06, 0.10, 0.96), Color(0.55, 0.86, 1.0)))
	ui_layer.add_child(almanac_modal)

	var avb := VBoxContainer.new()
	avb.add_theme_constant_override("separation", 10)
	almanac_modal.add_child(avb)

	var ahdr := HBoxContainer.new()
	ahdr.add_theme_constant_override("separation", 8)
	avb.add_child(ahdr)

	var a_title := Label.new()
	a_title.text = _tr("LIALO GRIMOIRE", "GRIMOÁR LIALO")
	a_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_title.add_theme_font_override("font", _get_font(true))
	a_title.add_theme_font_size_override("font_size", 22)
	a_title.add_theme_color_override("font_color", Color(0.65, 0.92, 1.0))
	ahdr.add_child(a_title)
	almanac_title_lbl = a_title

	var vis_rel_cnt := Catalog.get_visible_relics().size()
	var pwr_cnt := Catalog.POWER_CARDS.size()
	var t_names_en := ["%d Power Cards" % pwr_cnt, "%d Relics" % vis_rel_cnt, "5 Classes", "6 Runeforge", "5 Swords", "Story"]
	var t_names_cs := ["%d Mocných" % pwr_cnt, "%d Relikvií" % vis_rel_cnt, "5 Tříd", "6 Kovárna", "5 Čepelí", "Příběh"]
	almanac_tab_btns.clear()
	for ti in range(t_names_en.size()):
		var tbtn := Button.new()
		tbtn.text = _tr(t_names_en[ti], t_names_cs[ti])
		tbtn.set_meta("en_label", t_names_en[ti])
		tbtn.set_meta("cs_label", t_names_cs[ti])
		tbtn.add_theme_font_size_override("font_size", 15)
		tbtn.custom_minimum_size = Vector2(108, 36)
		tbtn.pressed.connect(func():
			_play_sfx("ui_click")
			almanac_tab_idx = ti
			_rebuild_almanac_ui()
		)
		ahdr.add_child(tbtn)
		almanac_tab_btns.append(tbtn)

	var a_scroll := ScrollContainer.new()
	a_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	avb.add_child(a_scroll)

	almanac_list_box = VBoxContainer.new()
	almanac_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	almanac_list_box.add_theme_constant_override("separation", 8)
	a_scroll.add_child(almanac_list_box)

	var a_close := Button.new()
	a_close.text = _tr("Close Codex", "Zavřít grimoár")
	a_close.add_theme_font_size_override("font_size", 16)
	a_close.custom_minimum_size = Vector2(160, 40)
	a_close.size_flags_horizontal = Control.SIZE_SHRINK_END
	a_close.pressed.connect(func():
		_play_sfx("ui_click")
		_close_animated_modal(almanac_modal)
	)
	avb.add_child(a_close)
	almanac_close_btn = a_close

func _open_shop_modal(after_win: bool = false) -> void:
	shop_offers = Catalog.generate_shop_offers(run_profile, str(game_options.get("language", "en"))) if shop_offers.is_empty() else shop_offers
	if _has_bgm("shop") and active_bgm_key != "shop":
		_pre_shop_bgm_key = active_bgm_key
		_play_bgm("shop", false)
	if almanac_modal:
		almanac_modal.visible = false
	if sculpt_modal:
		sculpt_modal.visible = false
	if shop_modal:
		shop_modal.visible = false
	if is_instance_valid(peddler_stall_container) and is_instance_valid(peddler_stall_3d):
		if is_instance_valid(peddler_stall_viewport):
			peddler_stall_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if is_instance_valid(world_3d_root):
			world_3d_root.visible = false
		if is_instance_valid(_battle_3d_inst):
			_battle_3d_inst.visible = false
		peddler_stall_container.visible = true
		peddler_stall_container.move_to_front()
		peddler_stall_3d.open_shop(shop_offers, int(run_profile.get("gold", 0)), 15, after_win, _get_font(false))
	else:
		_rebuild_shop_ui(after_win)
		_open_animated_modal(shop_modal)

func _reroll_shop_offers() -> void:
	var g := int(run_profile.get("gold", 0))
	if g < 15:
		_play_sfx("error")
		return
	run_profile["gold"] = g - 15
	var rr := int(run_profile.get("shop_rerolls", 0)) + 1
	run_profile["shop_rerolls"] = rr
	var rs: Dictionary = run_profile.get("relic_scales", {})
	rs["REL_MERCHANT_LEDGER"] = rr * 18
	run_profile["relic_scales"] = rs
	shop_offers = Catalog.generate_shop_offers(run_profile, str(game_options.get("language", "en")))
	Catalog.save_profile(run_profile)
	_play_sfx("card_shuffle")
	if is_instance_valid(shop_items_box):
		var sw_tw := shop_items_box.create_tween()
		sw_tw.tween_property(shop_items_box, "modulate:a", 0.35, 0.08)
		sw_tw.tween_property(shop_items_box, "modulate:a", 1.0, 0.14)
	if is_instance_valid(peddler_stall_container) and peddler_stall_container.visible and is_instance_valid(peddler_stall_3d):
		peddler_stall_3d.refresh_offers(shop_offers, int(run_profile.get("gold", 0)), 15)
	_rebuild_shop_ui(false)
	_refresh_map_roguelite_hud()

func _close_peddler_stall() -> void:
	_play_sfx("ui_click")
	if is_instance_valid(peddler_stall_3d):
		peddler_stall_3d.close_shop()
	if is_instance_valid(peddler_stall_viewport):
		peddler_stall_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_instance_valid(peddler_stall_container):
		peddler_stall_container.visible = false
	if is_instance_valid(world_3d_root):
		world_3d_root.visible = (current_screen == ScreenState.WORLD_3D)
	if is_instance_valid(_battle_3d_inst):
		_battle_3d_inst.visible = (current_screen == ScreenState.MATCH_3D)
	_refresh_map_roguelite_hud()
	_update_campaign_card(selected_era_idx)
	if active_bgm_key == "shop":
		var ret_key := _pre_shop_bgm_key if _pre_shop_bgm_key != "" else ("lobby" if current_screen == ScreenState.MAIN_MENU else "map")
		_pre_shop_bgm_key = ""
		_play_bgm(ret_key, ret_key == "battle")
	_maybe_launch_pending_deck_builder_tutorial()

func _build_post_victory_archetype_nudge() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "PostVictoryArchetypeNudge"
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.text = _tr(
		"Try another deck archetype in the Deck Builder — Tempo, Combo, or Guard.",
		"Zkus jiný archetyp v Stavbě balíčku — Tempo, Kombo nebo Obrana."
	)
	lbl.add_theme_font_override("font", _get_font(false))
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64, 0.92))
	row.add_child(lbl)
	var btn := Button.new()
	btn.name = "ArchetypeDeckBuilderBtn"
	btn.text = _tr("Deck Builder ›", "Stavba balíčku ›")
	btn.custom_minimum_size = Vector2(128, 28)
	btn.add_theme_font_override("font", _get_font(true))
	btn.add_theme_font_size_override("font_size", 12)
	btn.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		_open_deck_wizard_modal(false)
	)
	row.add_child(btn)
	return row

func _rebuild_shop_ui(after_win: bool = false) -> void:
	if not shop_items_box or not shop_gold_lbl:
		return
	var g := int(run_profile.get("gold", 0))
	shop_gold_lbl.text = (_tr("%d Florins", "%d Zlaťáků") % g)
	if after_win and not pending_post_loss_spoils.is_empty():
		shop_title_lbl.text = _tr("CONSOLATION (+%dg • %s Crafted • Blessing ×%d)", "ÚTĚCHA (+%dg • %s ukována • Požehnání ×%d)") % [
			int(pending_post_loss_spoils.get("gold", 35)),
			str(pending_post_loss_spoils.get("upgraded_card", _tr("Card", "Karta"))),
			int(pending_post_loss_spoils.get("blessing", 1)),
		]
		pending_post_loss_spoils.clear()
	elif after_win and not last_victory_info.is_empty():
		shop_title_lbl.text = (_tr("★ VICTORY (+%d)  •  CHOOSE CARD UPGRADES ★", "★ VÍTĚZSTVÍ (+%d)  •  VYBER VYLEPŠENÍ KARET ★") % int(last_victory_info.get("gold_earned", 40)))
	else:
		shop_title_lbl.text = (_tr("✦ CARD UPGRADE FORGE (%d OFFERS) ✦", "✦ KOVÁRNA VYLEPŠENÍ KARET (%d NABÍDEK) ✦") % shop_offers.size())

	for c in shop_items_box.get_children():
		c.queue_free()

	if after_win and not last_victory_info.is_empty():
		var new_ul_raw: Variant = last_victory_info.get("new_unlocks", [])
		if new_ul_raw is Array and not (new_ul_raw as Array).is_empty():
			var ul_banner := PanelContainer.new()
			var ul_sb := _make_modal_card_style(Color(0.08, 0.12, 0.16, 0.98), Color(0.36, 0.92, 0.68))
			ul_sb.set_corner_radius_all(18)
			ul_sb.content_margin_left = 18; ul_sb.content_margin_right = 18
			ul_sb.content_margin_top = 12; ul_sb.content_margin_bottom = 12
			ul_banner.add_theme_stylebox_override("panel", ul_sb)
			var ul_vb := VBoxContainer.new()
			ul_vb.add_theme_constant_override("separation", 6)
			ul_banner.add_child(ul_vb)
			var ul_hdr := Label.new()
			ul_hdr.text = _tr("✦ NEW UNLOCK — USABLE IN CAMPAIGN & MULTIPLAYER", "✦ NOVÉ ODEMČENÍ — KAMPAŇ I MULTIPLAYER")
			ul_hdr.add_theme_font_override("font", _get_font(true))
			ul_hdr.add_theme_font_size_override("font_size", 17)
			ul_hdr.add_theme_color_override("font_color", Color(0.46, 1.0, 0.72))
			ul_vb.add_child(ul_hdr)
			var ul_items_hb := HFlowContainer.new()
			ul_items_hb.add_theme_constant_override("h_separation", 10)
			ul_items_hb.add_theme_constant_override("v_separation", 6)
			ul_vb.add_child(ul_items_hb)
			for ul_entry_v in (new_ul_raw as Array):
				if not (ul_entry_v is Dictionary):
					continue
				var ul_e: Dictionary = ul_entry_v
				var uk := str(ul_e.get("kind", ""))
				var u_name := LialoI18n.tr_field(ul_e, "name", "name_cs")
				if u_name == "":
					u_name = str(ul_e.get("id", ""))
				var u_col: Color = ul_e.get("col", Color(1.0, 0.86, 0.34))
				var kind_tag := ""
				if uk == "power_card":
					kind_tag = _tr("Power Card", "Mocná karta")
				elif uk == "relic":
					kind_tag = _tr("Relic", "Relikvie")
				elif uk == "table_relic":
					kind_tag = _tr("3D Table Relic", "3D Relikvie")
				var pill := PanelContainer.new()
				pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.06, 0.08, 0.11, 0.96), u_col, 3))
				var plbl := Label.new()
				plbl.text = "✦ %s (%s)" % [u_name, kind_tag]
				plbl.add_theme_font_override("font", _get_font(true))
				plbl.add_theme_font_size_override("font_size", 14)
				plbl.add_theme_color_override("font_color", u_col.lightened(0.24))
				pill.add_child(plbl)
				ul_items_hb.add_child(pill)
			shop_items_box.add_child(ul_banner)
		var nudge_row := _build_post_victory_archetype_nudge()
		shop_items_box.add_child(nudge_row)

	if not Catalog.has_seen_unlock_tip(run_profile, "unlock_shop"):
		var tip_card := PanelContainer.new()
		var t_sb := _make_modal_card_style(Color(0.08, 0.14, 0.10, 0.96), Color(0.42, 0.94, 0.62))
		t_sb.set_corner_radius_all(16)
		t_sb.content_margin_left = 16; t_sb.content_margin_right = 16
		t_sb.content_margin_top = 10; t_sb.content_margin_bottom = 10
		tip_card.add_theme_stylebox_override("panel", t_sb)
		var thb := HBoxContainer.new()
		thb.add_theme_constant_override("separation", 12)
		tip_card.add_child(thb)
		var tlbl := Label.new()
		tlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tlbl.text = _tr(
			"✦ FIRST TIME IN THE FORGE: Spend Florins on Power Cards & Card Class Upgrades (Mage/Knight/Merchant/Thief) to power up your deck!",
			"✦ POPRVÉ V KOVÁRNĚ: Utrať Zlaťáky za Mocné karty a Edice karet (Mág/Rytíř/Kupec/Zloděj) pro posílení balíčku!"
		)
		tlbl.add_theme_font_override("font", _get_font(true))
		tlbl.add_theme_font_size_override("font_size", 14)
		tlbl.add_theme_color_override("font_color", Color(0.76, 1.0, 0.84))
		thb.add_child(tlbl)
		var tbtn := Button.new()
		tbtn.text = _tr("Got it", "Rozumím")
		tbtn.custom_minimum_size = Vector2(108, 32)
		tbtn.add_theme_font_override("font", _get_font(true))
		tbtn.add_theme_font_size_override("font_size", 13)
		var tb_sb := _make_modal_card_style(Color(0.14, 0.28, 0.18, 0.98), Color(0.46, 0.96, 0.64))
		tb_sb.set_corner_radius_all(10)
		tbtn.add_theme_stylebox_override("normal", tb_sb)
		tbtn.add_theme_stylebox_override("hover", tb_sb)
		tbtn.pressed.connect(func():
			Catalog.mark_unlock_tip_seen(run_profile, "unlock_shop")
			tip_card.queue_free()
		)
		thb.add_child(tbtn)
		shop_items_box.add_child(tip_card)

	for i in range(shop_offers.size()):
		var off: Dictionary = shop_offers[i]
		var card_row := PanelContainer.new()
		var ocol: Color = LialoTheme.mute_accent(off.get("col", LialoTheme.BORDER_GOLD_BRIGHT), 0.42)
		var row_sb := _make_modal_card_style(LialoTheme.BG_CARD_SLOT, ocol)
		row_sb.set_corner_radius_all(22)
		row_sb.content_margin_left = 18; row_sb.content_margin_right = 18
		row_sb.content_margin_top = 14; row_sb.content_margin_bottom = 14
		card_row.add_theme_stylebox_override("panel", row_sb)
		card_row.pivot_offset = Vector2(360, 48)
		card_row.modulate.a = 0.0
		card_row.scale = Vector2(0.92, 0.92)
		var deal_tw := card_row.create_tween().set_parallel(true)
		deal_tw.tween_interval(0.055 * float(i))
		deal_tw.chain().set_parallel(true)
		deal_tw.tween_property(card_row, "modulate:a", 1.0, 0.16)
		deal_tw.tween_property(card_row, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		card_row.mouse_entered.connect(func():
			_play_sfx("ui_hover", -12.0)
			var htw := card_row.create_tween()
			htw.tween_property(card_row, "scale", Vector2(1.022, 1.022), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		card_row.mouse_exited.connect(func():
			var htw := card_row.create_tween()
			htw.tween_property(card_row, "scale", Vector2.ONE, 0.10)
		)
		shop_items_box.add_child(card_row)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 16)
		card_row.add_child(hb)

		var off_kind := str(off.get("kind", ""))
		if off_kind == "power_card" or off_kind == "relic":
			var art_p := ""
			if off_kind == "power_card":
				var pc_info := Catalog.get_power_card(str(off.get("id", "")))
				art_p = "res://assets/cards/" + str(pc_info.get("art_file", ""))
			else:
				art_p = Catalog.get_relic_art_path(str(off.get("id", "")))
			if art_p != "" and ResourceLoader.exists(art_p):
				var thumb_frame := PanelContainer.new()
				thumb_frame.custom_minimum_size = Vector2(72, 92) if off_kind == "power_card" else Vector2(76, 76)
				thumb_frame.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.08, 0.06, 0.05), ocol))
				var tex_r := TextureRect.new()
				tex_r.texture = Toon.tex(art_p) if off_kind == "relic" else load(art_p)
				tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tex_r.custom_minimum_size = Vector2(58, 84) if off_kind == "power_card" else Vector2(64, 64)
				thumb_frame.add_child(tex_r)
				hb.add_child(thumb_frame)
		elif off_kind == "table_relic":
			var tr_thumb := PanelContainer.new()
			tr_thumb.custom_minimum_size = Vector2(76, 76)
			tr_thumb.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.06, 0.05, 0.08), ocol))
			var tr_icon := LialoIcons.make_icon_rect("relic", 42, ocol.lightened(0.32))
			tr_thumb.add_child(tr_icon)
			hb.add_child(tr_thumb)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(info_vb)

		var t_lbl := Label.new()
		t_lbl.text = "%s   (%s)" % [str(off["title"]), str(off["sub"])]
		t_lbl.add_theme_font_override("font", _get_font(true))
		t_lbl.add_theme_font_size_override("font_size", 19)
		t_lbl.add_theme_color_override("font_color", ocol.lightened(0.28))
		info_vb.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = str(off["desc"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", 14)
		d_lbl.add_theme_color_override("font_color", Color(0.92, 0.89, 0.84))
		info_vb.add_child(d_lbl)

		var cost := int(off["cost"])
		var bought := bool(off.get("bought", false))
		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(160, 46)
		if bought:
			buy_btn.text = _tr("UPGRADED", "VYLEPŠENO")
			buy_btn.disabled = true
		else:
			buy_btn.text = (_tr("Upgrade (%d)", "Vylepšit (%d)") % cost)
			buy_btn.disabled = (g < cost)
			buy_btn.pressed.connect(func():
				_buy_shop_offer(i)
			)
		hb.add_child(buy_btn)

func _get_current_sculptable_cards(include_powers: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var suits := ["CERVEN", "ZELEN", "ZALUD", "GULA"]
	var ranks := ["7", "8", "9", "10", "D", "H", "K", "E"]
	var rnames := {
		"7": _tr("Seven", "Sedma"),
		"8": _tr("Eight (∞)", "Osma (∞)"),
		"9": _tr("Nine", "Devítka"),
		"10": _tr("Ten", "Desítka"),
		"D": _tr("Jack", "Spodek"),
		"H": _tr("Queen", "Svršek"),
		"K": _tr("King", "Král"),
		"E": _tr("Ace", "Eso"),
	}
	var removed: Array = run_profile.get("removed_cards", [])
	var overrides: Dictionary = run_profile.get("suit_overrides", {})
	var editions: Dictionary = run_profile.get("card_editions", {})
	for s_id in suits:
		for r_id in ranks:
			var ok := "%s_%s" % [s_id, r_id]
			if ok in removed:
				continue
			out.append({
				"is_clone": false,
				"is_power": false,
				"orig_key": ok,
				"suit": str(overrides.get(ok, s_id)),
				"rank": r_id,
				"rname": str(rnames[r_id]),
				"edition": Catalog.normalize_card_class(str(editions.get(ok, "NORMAL"))),
			})
	var added: Array = run_profile.get("added_cards", [])
	for ci in range(added.size()):
		var ac = added[ci]
		if not (ac is Dictionary):
			continue
		var rr := str(ac.get("rank", "E"))
		out.append({
			"is_clone": true,
			"is_power": false,
			"clone_idx": ci,
			"orig_key": str(ac.get("source_key", "CLONE_%d" % ci)),
			"suit": str(ac.get("suit", "CERVEN")),
			"rank": rr,
			"rname": str(rnames.get(rr, rr)),
			"edition": Catalog.normalize_card_class(str(ac.get("edition", "NORMAL"))),
		})
	if include_powers:
		var seen_pwr := {}
		for pc_id in run_profile.get("custom_cards", []):
			var pid := str(pc_id)
			if seen_pwr.has(pid):
				continue
			seen_pwr[pid] = true
			var pc := Catalog.get_power_card(pid)
			if pc.is_empty():
				continue
			out.append({
				"is_clone": false,
				"is_power": true,
				"orig_key": pid,
				"suit": str(pc["suit"]),
				"rank": "PWR",
				"rname": str(pc["name"]),
				"edition": Catalog.normalize_card_class(str(editions.get(pid, "NORMAL"))),
			})
	return out

func _open_sculpt_picker(offer_idx: int) -> void:
	sculpt_pending_offer_idx = offer_idx
	var off: Dictionary = shop_offers[offer_idx]
	var act := str(off.get("action", "remove"))
	if act == "convert_suit":
		sculpt_selected_suit = "CERVEN"
	if sculpt_title_lbl:
		sculpt_title_lbl.text = (_tr("%s — Select Target Card", "%s — Vyber kartu") % str(off["title"]).to_upper())
	if shop_modal:
		shop_modal.visible = false
	_rebuild_sculpt_grid()
	_open_animated_modal(sculpt_modal)

func _rebuild_sculpt_grid() -> void:
	if not sculpt_grid or sculpt_pending_offer_idx < 0 or sculpt_pending_offer_idx >= shop_offers.size():
		return
	for c in sculpt_grid.get_children():
		c.queue_free()
	var off: Dictionary = shop_offers[sculpt_pending_offer_idx]
	var act := str(off.get("action", "remove"))
	var cards := _get_current_sculptable_cards(act == "infuse")
	var classic_cnt := 0
	for ce in cards:
		if not bool(ce["is_power"]):
			classic_cnt += 1

	if sculpt_suit_bar:
		sculpt_suit_bar.visible = (act == "convert_suit")
	if sculpt_desc_lbl:
		var suit_sym := {
			"CERVEN": SuitIdentityRegistry.get_display_name("CERVEN", str(game_options.get("language", "en"))),
			"ZELEN": SuitIdentityRegistry.get_display_name("ZELEN", str(game_options.get("language", "en"))),
			"ZALUD": SuitIdentityRegistry.get_display_name("ZALUD", str(game_options.get("language", "en"))),
			"GULA": SuitIdentityRegistry.get_display_name("GULA", str(game_options.get("language", "en"))),
		}
		var extra := (_tr(" → Target: %s", " → Nová barva: %s") % str(suit_sym.get(sculpt_selected_suit, ""))) if act == "convert_suit" else ""
		sculpt_desc_lbl.text = _tr("%s\nClassic Pool: %d cards%s", "%s\nKlasický balíček: %d karet%s") % [str(off["desc"]), classic_cnt, extra]

	var cols := {
		"CERVEN": Color(0.96, 0.34, 0.38),
		"ZELEN": Color(0.28, 0.82, 0.58),
		"ZALUD": Color(0.90, 0.70, 0.36),
		"GULA": Color(1.0, 0.64, 0.24),
	}
	var lang_code := str(game_options.get("language", "en"))
	var cannot_remove := (act == "remove" and classic_cnt <= 12)
	for entry in cards:
		var btn := Button.new()
		var s_id := str(entry["suit"])
		var r_id := str(entry["rank"])
		var ed_id := Catalog.normalize_card_class(str(entry["edition"]))
		var tag := "*" if bool(entry["is_clone"]) else ("✦" if bool(entry["is_power"]) else "")
		var ed_loc := Catalog.get_card_class_loc(ed_id, lang_code)
		var ed_txt := ("\n[%s]" % str(ed_loc.get("name", ed_id))) if ed_id != "NORMAL" else (_tr("\n[%dc]", "\n[%d b.]") % (22 if bool(entry["is_power"]) else int({"7":7,"8":8,"9":9,"10":10,"D":12,"H":16,"K":18,"E":20}.get(r_id, 10))))
		var title_s := str(entry["rname"]).substr(0, 7) if bool(entry["is_power"]) else r_id
		btn.text = "%s%s%s" % [title_s, tag, ed_txt]
		var s_tex := SuitIdentityRegistry.get_emblem_tex(s_id, false)
		if s_tex != null:
			btn.icon = s_tex
			btn.expand_icon = true
		btn.custom_minimum_size = Vector2(106, 56)
		btn.disabled = cannot_remove and not bool(entry["is_power"])
		var bcol: Color = cols.get(s_id, Color.WHITE)
		if ed_id != "NORMAL":
			bcol = ed_loc.get("col", bcol)
		btn.add_theme_color_override("font_color", bcol.lightened(0.25))
		var e_copy: Dictionary = entry.duplicate()
		btn.pressed.connect(func():
			_confirm_sculpt_offer(sculpt_pending_offer_idx, e_copy)
		)
		sculpt_grid.add_child(btn)

func apply_alchemy_action(off: Dictionary, entry: Dictionary, target_suit: String = "CERVEN") -> String:
	var act := str(off.get("action", "remove"))
	var result_txt := _tr("Sculpted Deck", "Upraveno")
	var lang_code := str(game_options.get("language", "en"))
	var suit_disp := func(sid: String) -> String:
		return SuitIdentityRegistry.get_display_name(sid, lang_code)
	if act == "remove":
		if bool(entry["is_clone"]):
			var added: Array = run_profile.get("added_cards", [])
			var cidx := int(entry["clone_idx"])
			if cidx >= 0 and cidx < added.size():
				added.remove_at(cidx)
			run_profile["added_cards"] = added
		else:
			var rem: Array = run_profile.get("removed_cards", [])
			var ok := str(entry["orig_key"])
			if not (ok in rem):
				rem.append(ok)
			run_profile["removed_cards"] = rem
		result_txt = _tr("Removed %s %s", "Odebráno: %s %s") % [suit_disp.call(str(entry["suit"])), str(entry["rank"])]
	elif act == "clone":
		var added: Array = run_profile.get("added_cards", [])
		added.append({
			"suit": str(entry["suit"]),
			"rank": str(entry["rank"]),
			"edition": str(entry["edition"]),
			"source_key": str(entry["orig_key"]),
		})
		run_profile["added_cards"] = added
		result_txt = _tr("Cloned %s %s", "Klonováno: %s %s") % [suit_disp.call(str(entry["suit"])), str(entry["rank"])]
	elif act == "convert_suit":
		if bool(entry["is_clone"]):
			var added: Array = run_profile.get("added_cards", [])
			var cidx := int(entry["clone_idx"])
			if cidx >= 0 and cidx < added.size() and added[cidx] is Dictionary:
				added[cidx]["suit"] = target_suit
			run_profile["added_cards"] = added
		else:
			var ov: Dictionary = run_profile.get("suit_overrides", {})
			ov[str(entry["orig_key"])] = target_suit
			run_profile["suit_overrides"] = ov
		result_txt = _tr("Converted to %s %s", "Změněno na %s %s") % [suit_disp.call(target_suit), str(entry["rank"])]
	elif act == "infuse":
		var ed_id := Catalog.normalize_card_class(str(off.get("edition", "MAGE")))
		if bool(entry["is_clone"]):
			var added: Array = run_profile.get("added_cards", [])
			var cidx := int(entry["clone_idx"])
			if cidx >= 0 and cidx < added.size() and added[cidx] is Dictionary:
				added[cidx]["edition"] = ed_id
			run_profile["added_cards"] = added
		else:
			var ce: Dictionary = run_profile.get("card_editions", {})
			ce[str(entry["orig_key"])] = ed_id
			run_profile["card_editions"] = ce
		var ed_loc := Catalog.get_card_class_loc(ed_id, str(game_options.get("language", "en")))
		result_txt = _tr("Infused %s on %s %s", "Třída %s → %s %s") % [str(ed_loc.get("name", ed_id)), suit_disp.call(str(entry["suit"])), str(entry["rank"])]
	return result_txt

func _confirm_sculpt_offer(offer_idx: int, entry: Dictionary) -> void:
	if offer_idx < 0 or offer_idx >= shop_offers.size():
		return
	var off: Dictionary = shop_offers[offer_idx]
	if bool(off.get("bought", false)):
		return
	var cost := int(off["cost"])
	var g := int(run_profile.get("gold", 0))
	if g < cost:
		_play_sfx("error")
		return
	run_profile["gold"] = g - cost
	off["bought"] = true
	off["sub"] = apply_alchemy_action(off, entry, sculpt_selected_suit)
	Catalog.save_profile(run_profile)
	_play_sfx("win")
	sculpt_pending_offer_idx = -1
	if sculpt_modal:
		sculpt_modal.visible = false
	_rebuild_shop_ui(false)
	_open_animated_modal(shop_modal)
	_refresh_map_roguelite_hud()
	_update_campaign_card(selected_era_idx)

func _show_shop_toast(msg: String, col: Color = Color(0.46, 0.96, 0.62)) -> void:
	if not shop_modal:
		return
	var old_t := shop_modal.get_node_or_null("ShopToastPill")
	if old_t:
		old_t.queue_free()
	var toast := PanelContainer.new()
	toast.name = "ShopToastPill"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 95
	toast.add_theme_stylebox_override("panel", _make_pill_style(Color(0.06, 0.10, 0.08, 0.96), col, 4))
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = 18
	toast.offset_left = -220
	toast.offset_right = 220
	var lbl := Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _get_font(true))
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", col.lightened(0.25))
	toast.add_child(lbl)
	shop_modal.add_child(toast)
	var tw := toast.create_tween()
	tw.tween_interval(1.9)
	tw.tween_property(toast, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		if is_instance_valid(toast):
			toast.queue_free()
	)

func _spawn_shop_coin_burst(origin_global: Vector2, target_ctrl: Control, count: int = 18, is_forge_sparks: bool = false) -> void:
	if not is_instance_valid(shop_modal) or not shop_modal.visible:
		return
	var fx := Control.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.z_index = 96
	shop_modal.add_child(fx)
	var end_local := (target_ctrl.get_global_rect().get_center() - shop_modal.global_position) if is_instance_valid(target_ctrl) else Vector2(shop_modal.size.x * 0.85, 28.0)
	var start_local := origin_global - shop_modal.global_position
	var particles: Array[Dictionary] = []
	for pi in range(maxi(1, count)):
		var ang := randf() * TAU
		var spd := randf_range(50.0, 180.0)
		particles.append({
			"ang": ang,
			"spd": spd,
			"rad": randf_range(3.0, 5.2),
			"arc": Vector2(cos(ang), sin(ang)) * spd * 0.35,
		})
	var state := {"u": 0.0}
	fx.draw.connect(func():
		var u: float = float(state["u"])
		for p in particles:
			var pos: Vector2
			var col: Color
			if is_forge_sparks:
				pos = start_local + Vector2(cos(float(p["ang"])), sin(float(p["ang"]))) * (u * float(p["spd"])) + Vector2(0.0, u * u * 90.0)
				col = Color(1.0, 0.56, 0.16, 1.0 - u)
			else:
				var p0: Vector2 = start_local + (p["arc"] as Vector2) * sin(u * PI)
				pos = p0.lerp(end_local, u * u)
				col = Color(1.0, 0.88, 0.30, 1.0 - u * 0.4)
			fx.draw_circle(pos, float(p["rad"]) * (1.0 - u * 0.35), col)
	)
	var tw := fx.create_tween()
	tw.tween_method(func(v: float):
		state["u"] = v
		if is_instance_valid(fx):
			fx.queue_redraw()
	, 0.0, 1.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if is_instance_valid(target_ctrl):
			target_ctrl.pivot_offset = target_ctrl.size * 0.5
			var gtw := target_ctrl.create_tween()
			gtw.tween_property(target_ctrl, "scale", Vector2(1.18, 1.18), 0.08)
			gtw.tween_property(target_ctrl, "scale", Vector2.ONE, 0.14)
		if is_instance_valid(fx):
			fx.queue_free()
	)


func _buy_shop_offer(idx: int) -> void:
	if idx < 0 or idx >= shop_offers.size():
		return
	var off: Dictionary = shop_offers[idx]
	if bool(off.get("bought", false)):
		return
	var cost := int(off["cost"])
	var g := int(run_profile.get("gold", 0))
	if g < cost:
		_play_sfx("error")
		return

	var kind: String = str(off["kind"])
	if kind == "alchemy":
		_play_sfx("ui_click")
		_open_sculpt_picker(idx)
		return

	run_profile["gold"] = g - cost
	off["bought"] = true

	var oid := str(off.get("id", ""))
	if kind == "power_card":
		var cc: Array = run_profile.get("custom_cards", [])
		cc.append(oid)
		run_profile["custom_cards"] = cc
		Catalog.unlock_card(run_profile, oid)
		Catalog.unlock_power_card(run_profile, oid)
	elif kind == "table_relic":
		Catalog.grant_table_relic(run_profile, oid)
		Catalog.unlock_table_relic(run_profile, oid)
	elif kind == "relic":
		var ar: Array = run_profile.get("active_relics", [])
		if not (oid in ar):
			ar.append(oid)
		run_profile["active_relics"] = ar
		Catalog.unlock_relic(run_profile, oid)
		if oid == "REL_MERCHANT_LEDGER":
			var rs: Dictionary = run_profile.get("relic_scales", {})
			rs["REL_MERCHANT_LEDGER"] = maxi(int(rs.get("REL_MERCHANT_LEDGER", 0)), int(run_profile.get("shop_rerolls", 0)) * 18)
			run_profile["relic_scales"] = rs
	elif kind == "repair_relic":
		run_profile["broken_relics"] = []
		_show_shop_toast(_tr("Relics Repaired & Restored!", "Relikvie opraveny a obnoveny!"), Color(0.98, 0.78, 0.34))
	elif kind == "edition" or kind == "card_class":
		var ce: Dictionary = run_profile.get("card_editions", {})
		var cands := ["CERVEN_E", "ZALUD_E", "ZELEN_E", "GULA_E", "CERVEN_K", "ZELEN_K", "GULA_K", "ZALUD_K", "CERVEN_7", "ZELEN_7", "GULA_7", "ZALUD_7"]
		var chosen_k := ""
		for ck in cands:
			if not ce.has(ck):
				chosen_k = ck
				break
		if chosen_k == "":
			chosen_k = cands[randi() % cands.size()]
		ce[chosen_k] = Catalog.normalize_card_class(str(off["id"]))
		run_profile["card_editions"] = ce
		off["sub"] = _tr("Applied to %s", "Aplikováno na %s") % chosen_k
	elif kind == "sword_skin":
		var us: Array = run_profile.get("unlocked_swords", ["SWORD_IRON"])
		var sid: String = str(off["id"])
		if not (sid in us):
			us.append(sid)
		run_profile["unlocked_swords"] = us
		run_profile["equipped_sword"] = sid
	elif kind == "pack_random":
		var cc: Array = run_profile.get("custom_cards", [])
		var pool := Catalog.POWER_CARDS.duplicate()
		pool.shuffle()
		for pi in range(mini(2, pool.size())):
			cc.append(str(pool[pi]["id"]))
		run_profile["custom_cards"] = cc

	Catalog.save_profile(run_profile)
	_play_sfx("win")
	if is_instance_valid(shop_modal) and shop_modal.visible:
		var burst_orig := shop_modal.global_position + shop_modal.size * Vector2(0.75, 0.45)
		_spawn_shop_coin_burst(burst_orig, shop_gold_lbl, 18, kind == "repair_relic")
	if is_instance_valid(peddler_stall_container) and peddler_stall_container.visible and is_instance_valid(peddler_stall_3d):
		peddler_stall_3d.refresh_offers(shop_offers, int(run_profile.get("gold", 0)), 15)
		if peddler_stall_3d.has_method("play_buy_fx"):
			peddler_stall_3d.play_buy_fx(idx, kind == "repair_relic")
	_rebuild_shop_ui(false)
	_refresh_map_roguelite_hud()
	_update_campaign_card(selected_era_idx)

func _rebuild_almanac_ui() -> void:
	if not almanac_list_box:
		return
	for c in almanac_list_box.get_children():
		c.queue_free()

	var lang_code := str(game_options.get("language", "en"))
	var owned_cards: Array = run_profile.get("custom_cards", [])
	var owned_rel: Array = run_profile.get("active_relics", [])
	if almanac_tab_idx == 0:
		for pc_raw in Catalog.POWER_CARDS:
			var pc := Catalog.get_power_card_loc(str(pc_raw["id"]), lang_code)
			var cnt := 0
			for oc in owned_cards:
				if str(oc) == str(pc["id"]):
					cnt += 1
			var art_path := "res://assets/cards/" + str(pc["art_file"])
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.11, 0.10, 0.16, 0.92), pc["accent"]))
			var row_hb := HBoxContainer.new()
			row_hb.add_theme_constant_override("separation", 12)
			row.add_child(row_hb)
			if ResourceLoader.exists(art_path):
				var tr := TextureRect.new()
				tr.texture = load(art_path)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.custom_minimum_size = Vector2(46, 69)
				row_hb.add_child(tr)
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var w_tag := _tr(" [WILD]", " [DIVOKÁ]") if bool(pc.get("wild", false)) else ""
			var o_tag := (_tr(" • %d× IN DECK", " • %d× V BALÍČKU") % cnt) if cnt > 0 else _tr(" • Shop", " • Obchod")
			lbl.text = "✦ %s (%s%s, +%d %s) — %s%s\n%s" % [
				str(pc["name"]), str(pc["rarity"]), w_tag, int(pc["pts"]), _tr("pts", "b."),
				str(pc["power_line"]), o_tag, str(pc["desc"])
			]
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 15)
			lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
			row_hb.add_child(lbl)
			almanac_list_box.add_child(row)
	elif almanac_tab_idx == 1:
		var owned_tr_alm: Array = run_profile.get("table_relics", [])
		var tr_hdr := Label.new()
		tr_hdr.text = _tr("✦ ACTIVE 3D TABLETOP RELICS (Click on Table in Duel — 10 Total)", "✦ AKTIVNÍ 3D RELIKVIE NA STŮL (Klikni na stole v duelu — 10 celkem)")
		tr_hdr.add_theme_font_override("font", _get_font(true))
		tr_hdr.add_theme_font_size_override("font_size", 16)
		tr_hdr.add_theme_color_override("font_color", Color(0.54, 0.92, 1.0))
		almanac_list_box.add_child(tr_hdr)
		for tr_raw in Catalog.TABLE_RELICS:
			var tid := str(tr_raw["id"])
			var tr_l := Catalog.get_table_relic_loc(tid, lang_code)
			var eq_tr := tid in owned_tr_alm
			var trow := PanelContainer.new()
			trow.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.10, 0.09, 0.14, 0.94), tr_l["col"]))
			var tlbl := Label.new()
			tlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tlbl.text = "✦ %s [3D TABLE • %s] — %d %s\n%s" % [
				str(tr_l["name"]), str(tr_l.get("short", "USE")), int(tr_l["cost"]),
				(_tr("(ON TABLE!)", "(NA STOLE!)") if eq_tr else _tr("(Shop / Peddler)", "(Obchod / Kramář)")),
				str(tr_l["desc"])
			]
			tlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tlbl.add_theme_font_size_override("font_size", 15)
			tlbl.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
			trow.add_child(tlbl)
			almanac_list_box.add_child(trow)
		var pr_hdr := Label.new()
		pr_hdr.text = _tr("✦ PASSIVE RELICS (Automatic Scoring & Economy)", "✦ PASIVNÍ RELIKVIE (Automatické skórování a ekonomika)")
		pr_hdr.add_theme_font_override("font", _get_font(true))
		pr_hdr.add_theme_font_size_override("font_size", 16)
		pr_hdr.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36))
		almanac_list_box.add_child(pr_hdr)
		var r_scales: Dictionary = run_profile.get("relic_scales", {})
		for r_raw in Catalog.RELICS:
			var rid := str(r_raw["id"])
			if Catalog.is_relic_hidden(rid):
				continue
			var r := Catalog.get_relic_loc(rid, lang_code)
			var eq := rid in owned_rel
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.11, 0.10, 0.15, 0.92), r["col"]))
			var row_hb := HBoxContainer.new()
			row_hb.add_theme_constant_override("separation", 12)
			row.add_child(row_hb)
			var r_art_p := Catalog.get_relic_art_path(rid)
			if ResourceLoader.exists(r_art_p):
				var r_tr := TextureRect.new()
				r_tr.texture = Toon.tex(r_art_p)
				r_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				r_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				r_tr.custom_minimum_size = Vector2(54, 54)
				row_hb.add_child(r_tr)
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var scale_note := ""
			if rid == "REL_SEVEN_GRIMOIRE":
				scale_note = "  [%s: ×%.2f]" % [_tr("Now", "Teď"), 1.0 + float(r_scales.get("REL_SEVEN_GRIMOIRE", 0.0))]
			elif rid == "REL_MERCHANT_LEDGER":
				scale_note = "  [%s: +%d %s]" % [_tr("Now", "Teď"), maxi(18, int(r_scales.get("REL_MERCHANT_LEDGER", 0)) + 18), _tr("pts", "b.")]
			lbl.text = "✦ %s [%s • %s] — %d %s%s\n%s" % [
				str(r["name"]), str(r.get("category", "")), str(r["icon"]), int(r["cost"]),
				(_tr("(EQUIPPED!)", "(VYBAVENO!)") if eq else ""), scale_note, str(r["desc"])
			]
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 15)
			lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
			row_hb.add_child(lbl)
			almanac_list_box.add_child(row)
	elif almanac_tab_idx == 2:
		for ck in ["NORMAL", "MAGE", "KNIGHT", "MERCHANT", "THIEF"]:
			var ed: Dictionary = Catalog.get_card_class_loc(ck, lang_code)
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.10, 0.10, 0.16, 0.92), ed["col"]))
			var lbl := Label.new()
			lbl.text = "★ %s — %s" % [str(ed["name"]), str(ed["desc"])]
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 16)
			lbl.add_theme_color_override("font_color", ed["col"].lightened(0.25))
			row.add_child(lbl)
			almanac_list_box.add_child(row)
	elif almanac_tab_idx == 3:
		var rem_c: int = run_profile.get("removed_cards", []).size()
		var add_c: int = run_profile.get("added_cards", []).size()
		var ov_c: int = run_profile.get("suit_overrides", {}).size()
		var sum_row := PanelContainer.new()
		sum_row.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.12, 0.14, 0.12, 0.94), Color(0.68, 0.94, 0.38)))
		var sum_lbl := Label.new()
		sum_lbl.text = _tr(
			"RUNEFORGE  •  Pool: %d cards  (Removed: %d | Cloned: %d | Inked: %d)",
			"RUNOVÁ KOVÁRNA  •  Balíček: %d karet  (Odebráno: %d | Klonů: %d | Přebarveno: %d)"
		) % [32 - rem_c + add_c, rem_c, add_c, ov_c]
		sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sum_lbl.add_theme_font_size_override("font_size", 15)
		sum_lbl.add_theme_color_override("font_color", Color(0.86, 0.96, 0.56))
		sum_row.add_child(sum_lbl)
		almanac_list_box.add_child(sum_row)
		for alc_raw in Catalog.ALCHEMY_ITEMS:
			var alc := Catalog.get_alchemy_item_loc(str(alc_raw["id"]), lang_code)
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.10, 0.10, 0.14, 0.92), alc["col"]))
			var lbl := Label.new()
			lbl.text = "%s (%s) — %d\n%s" % [str(alc["name"]), str(alc["sub"]), int(alc["cost"]), str(alc["desc"])]
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 15)
			lbl.add_theme_color_override("font_color", alc["col"].lightened(0.20))
			row.add_child(lbl)
			almanac_list_box.add_child(row)
	elif almanac_tab_idx == 4:
		var owned_sw: Array = run_profile.get("unlocked_swords", ["SWORD_IRON"])
		var eq_sw: String = str(run_profile.get("equipped_sword", "SWORD_IRON"))
		for sw_raw in Catalog.SWORD_SKINS:
			var sw := Catalog.get_sword_skin_loc(str(sw_raw["id"]), lang_code)
			var is_own := str(sw["id"]) in owned_sw
			var is_eq := str(sw["id"]) == eq_sw
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.15, 0.11, 0.09, 0.94) if is_eq else Color(0.10, 0.10, 0.14, 0.92), sw["trail_col"] if is_own else Color(0.35, 0.36, 0.42)))
			var hb := HBoxContainer.new()
			row.add_child(hb)
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var st_txt := _tr("EQUIPPED", "VYBAVENO") if is_eq else (_tr("UNLOCKED", "ODEMČENO") if is_own else ("" + str(sw["cost"]) + ""))
			lbl.text = "%s   [%s]\n%s" % [str(sw["name"]).to_upper(), st_txt, str(sw["desc"])]
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 15)
			lbl.add_theme_color_override("font_color", sw["trail_col"].lightened(0.15) if is_own else Color(0.72, 0.72, 0.78))
			hb.add_child(lbl)
			if is_own and not is_eq:
				var eq_btn := Button.new()
				eq_btn.text = _tr("EQUIP BLADE", "VYBAVIT ČEPEL")
				eq_btn.custom_minimum_size = Vector2(145, 38)
				var sid: String = str(sw["id"])
				eq_btn.pressed.connect(func():
					_play_sfx("ui_click")
					run_profile["equipped_sword"] = sid
					Catalog.save_profile(run_profile)
					_rebuild_almanac_ui()
				)
				hb.add_child(eq_btn)
			almanac_list_box.add_child(row)
	else:
		# Chronicle / Story Comic Replay Gallery (all 22 scenes across 3 Waves)
		var ec_map: Dictionary = run_profile.get("era_cleared", {})
		var broken_cnt := 0
		for e_k in Catalog.ERA_ORDER:
			if bool(ec_map.get(e_k, false)):
				broken_cnt += 1
		var hdr_row := PanelContainer.new()
		hdr_row.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.14, 0.10, 0.06, 0.96), Color(0.95, 0.78, 0.34)))
		var hdr_lbl := Label.new()
		hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr_lbl.text = (
			(_tr("✦ CHRONICLE OF THE FIVE SEALS (%d / 5 Broken) — 22 Motion-Comic Chapters ✦", "✦ KRONIKA PĚTI PEČETÍ (%d / 5 Zlomeno) — 22 Komiksových kapitol ✦") % broken_cnt)
			if COMICS_ENABLED
			else (_tr("✦ CHRONICLE OF THE FIVE SEALS (%d / 5 Broken) ✦", "✦ KRONIKA PĚTI PEČETÍ (%d / 5 Zlomeno) ✦") % broken_cnt)
		)
		hdr_lbl.add_theme_font_size_override("font_size", 15)
		hdr_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
		hdr_row.add_child(hdr_lbl)
		almanac_list_box.add_child(hdr_row)

		var codex_panel := ChronicleCodexPanelScript.new()
		codex_panel.populate(run_profile, lang_code)
		codex_panel.title_equipped.connect(func(_tid: String):
			_play_sfx("ui_click")
			Catalog.save_profile(run_profile)
		)
		codex_panel.replay_comic_requested.connect(func(cid_replay: String):
			if not COMICS_ENABLED:
				return
			_play_sfx("ui_click")
			_close_animated_modal(almanac_modal)
			if is_instance_valid(comic_player):
				comic_player.play_scene(cid_replay, lang_code, true, false, false)
		)
		almanac_list_box.add_child(codex_panel)

		var comic_archive_box := VBoxContainer.new()
		comic_archive_box.name = "CodexComicArchiveBox"
		comic_archive_box.visible = COMICS_ENABLED
		comic_archive_box.add_theme_constant_override("separation", 8)
		almanac_list_box.add_child(comic_archive_box)
		var comic_rows: Array[PanelContainer] = []

		for cid_v in (StoryData.COMIC_ORDER if COMICS_ENABLED else []):
			var cid: String = str(cid_v)
			var sc: Dictionary = StoryData.get_comic_scene(cid)
			var seen := Catalog.has_seen_comic(run_profile, cid)
			var pal: Dictionary = sc.get("palette", {})
			var ac: Color = pal.get("accent", Color(0.95, 0.78, 0.34))
			var act_tag := LialoI18n.tr_field(sc, "act_tag_en", "act_tag_cs")
			if act_tag == "":
				act_tag = "STORY"
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _make_modal_card_style(Color(0.11, 0.08, 0.06, 0.94) if seen else Color(0.08, 0.07, 0.08, 0.90), ac if seen else Color(0.36, 0.34, 0.36)))
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 12)
			row.add_child(hb)
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var s_title := LialoI18n.tr_field(sc, "title_en", "title_cs")
			if s_title == "":
				s_title = cid
			var tag_s := _tr("[SEEN • REPLAY READY]", "[SHLÉDNUTO • PŘEHRÁT]") if seen else _tr("[LOCKED IN CAMPAIGN]", "[ZAMČENO V KAMPANI]")
			lbl.text = "[%s]  %s  %s" % [act_tag, s_title, tag_s]
			lbl.add_theme_font_size_override("font_size", 14)
			lbl.add_theme_color_override("font_color", ac.lightened(0.22) if seen else Color(0.68, 0.64, 0.62))
			hb.add_child(lbl)
			if seen and is_instance_valid(comic_player):
				var rbtn := Button.new()
				rbtn.text = _tr("REPLAY COMIC", "PŘEHRÁT KOMIKS")
				rbtn.custom_minimum_size = Vector2(150, 36)
				var cid_cap: String = cid
				rbtn.pressed.connect(func():
					_play_sfx("ui_click")
					_close_animated_modal(almanac_modal)
					comic_player.play_scene(cid_cap, lang_code, true, false, false)
				)
				hb.add_child(rbtn)
			row.set_meta("search_blob", ("%s %s %s" % [cid, act_tag, s_title]).to_lower())
			row.set_meta("era_id", str(sc.get("era_id", "")).to_lower())
			row.set_meta("is_seen", seen)
			comic_rows.append(row)
			comic_archive_box.add_child(row)

		codex_panel.filter_changed.connect(func(act_tab: int, sq: String, ef: String):
			if not is_instance_valid(comic_archive_box):
				return
			comic_archive_box.visible = (act_tab == 0)
			if not comic_archive_box.visible:
				return
			for cr in comic_rows:
				if not is_instance_valid(cr):
					continue
				var b_s := str(cr.get_meta("search_blob", ""))
				var e_s := str(cr.get_meta("era_id", ""))
				var sn := bool(cr.get_meta("is_seen", false))
				var q_ok := sq.is_empty() or (sq in b_s)
				var f_ok := (ef == "all" or ef == "") or (ef == "unlocked" and sn) or (ef == "locked" and not sn) or (ef == e_s) or (ef in b_s)
				cr.visible = q_ok and f_ok
		)

func _refresh_map_story_badges() -> void:
	var st_map: Dictionary = run_profile.get("era_stage", {})
	for ei in range(mini(era_story_badges.size(), ERAS_DATA.size())):
		var b := era_story_badges[ei]
		if not is_instance_valid(b):
			continue
		var e_id := str(ERAS_DATA[ei].get("id", ""))
		var st_idx := int(st_map.get(e_id, 0))
		var cid := _get_pre_battle_story_comic_id(e_id, st_idx, false)
		b.visible = (cid != "") and not Catalog.has_seen_comic(run_profile, cid)


func _refresh_map_roguelite_hud() -> void:
	_refresh_map_story_badges()
	if map_gold_lbl:
		map_gold_lbl.text = "%d g" % int(run_profile.get("gold", 0))
	if is_instance_valid(map_seals_btn):
		map_seals_btn.text = (_tr("🜲 Seal %d", "🜲 Pečeť %d") % int(run_profile.get("ascension", 1)))
	if is_instance_valid(map_resume_btn):
		map_resume_btn.visible = not BattleRulesEngineScript.load_mid_battle().is_empty()
	var syn := CampaignStopProfiles.get_deck_synergy_summary(run_profile, str(game_options.get("language", "en")))
	if is_instance_valid(map_synergy_lbl):
		map_synergy_lbl.text = str(syn.get("short_text", ""))
		map_synergy_lbl.tooltip_text = str(syn.get("tooltip", ""))
	if is_instance_valid(map_quick_deck_btn):
		map_quick_deck_btn.tooltip_text = str(syn.get("tooltip", ""))
	if map_relics_row:
		for c in map_relics_row.get_children():
			c.queue_free()
		for rel_id in run_profile.get("active_relics", []):
			if Catalog.is_relic_hidden(str(rel_id)):
				continue
			var r_info := Catalog.get_relic(str(rel_id))
			if r_info.is_empty():
				continue
			var l := Label.new()
			l.text = "[%s]" % str(r_info.get("icon", "R"))
			l.add_theme_font_size_override("font_size", 14)
			l.add_theme_color_override("font_color", r_info["col"].lightened(0.25))
			map_relics_row.add_child(l)

func _sync_modal_3d_suspension() -> void:
	var any_modal_visible := (
		(is_instance_valid(options_3d) and options_3d.visible)
		or (is_instance_valid(almanac_modal) and almanac_modal.visible)
		or (is_instance_valid(shop_modal) and shop_modal.visible)
		or (is_instance_valid(deck_modal) and deck_modal.visible)
		or (is_instance_valid(_deck_wizard_modal) and _deck_wizard_modal.visible)
		or (is_instance_valid(sculpt_modal) and sculpt_modal.visible)
		or (is_instance_valid(collection_detail_modal) and collection_detail_modal.visible)
		or (is_instance_valid(map_guide_modal) and map_guide_modal.visible)
		or (is_instance_valid(map_nav_modal) and map_nav_modal.visible)
	)
	if is_instance_valid(_campaign_world_system_inst) and is_instance_valid(_campaign_world_system_inst.globe):
		if _campaign_world_system_inst.globe.has_method("set_suspended"):
			_campaign_world_system_inst.globe.set_suspended(any_modal_visible)
	for map_node in [_regional_map_25d_inst, _pirate_ocean_map_3d_inst]:
		if is_instance_valid(map_node):
			if map_node.has_method("set_suspended"):
				map_node.set_suspended(any_modal_visible)
			else:
				var should_run: bool = (not any_modal_visible) and bool(map_node.visible)
				map_node.set_process(should_run)
				for sv in map_node.find_children("*", "SubViewport", true, false):
					(sv as SubViewport).render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if should_run else SubViewport.UPDATE_DISABLED


func _open_animated_modal(m: Control) -> void:
	if not is_instance_valid(m):
		return
	if m.has_meta("_modal_tw"):
		var old_tw = m.get_meta("_modal_tw")
		if old_tw is Tween and old_tw.is_valid():
			old_tw.kill()
	var is_fullrect := (m.anchor_left == 0.0 and m.anchor_right == 1.0 and m.anchor_top == 0.0 and m.anchor_bottom == 1.0)
	m.pivot_offset = m.size * 0.5
	m.visible = true
	_sync_modal_3d_suspension()
	if UiMotion.is_reduced_motion():
		m.scale = Vector2.ONE
		m.modulate.a = 1.0
		if is_fullrect and m.get_child_count() > 0 and m.get_child(0) is Control:
			(m.get_child(0) as Control).modulate.a = 1.0
		return
	m.scale = Vector2.ONE if is_fullrect else Vector2(0.84, 0.84)
	if is_fullrect:
		# Keep full-rect modal backdrop strictly opaque so lobby/HUD layers never bleed through during fade-in.
		m.modulate.a = 1.0
		if m.get_child_count() > 0 and m.get_child(0) is Control:
			var inner := m.get_child(0) as Control
			inner.modulate.a = 0.0
			var tw_in := m.create_tween()
			tw_in.tween_property(inner, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			m.set_meta("_modal_tw", tw_in)
		return
	m.modulate.a = 0.0
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	m.set_meta("_modal_tw", tw)

func _close_animated_modal(m: Control) -> void:
	if not is_instance_valid(m) or not m.visible:
		return
	if m.has_meta("_modal_tw"):
		var old_tw = m.get_meta("_modal_tw")
		if old_tw is Tween and old_tw.is_valid():
			old_tw.kill()
	var is_fullrect := (m.anchor_left == 0.0 and m.anchor_right == 1.0 and m.anchor_top == 0.0 and m.anchor_bottom == 1.0)
	m.pivot_offset = m.size * 0.5
	if is_fullrect:
		if m.get_child_count() > 0 and m.get_child(0) is Control:
			var inner := m.get_child(0) as Control
			var tw_out := m.create_tween()
			tw_out.tween_property(inner, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_QUAD)
			tw_out.chain().tween_callback(func():
				if is_instance_valid(m):
					m.visible = false
					m.scale = Vector2.ONE
					m.modulate.a = 1.0
				if is_instance_valid(inner):
					inner.modulate.a = 1.0
				_sync_modal_3d_suspension()
			)
			m.set_meta("_modal_tw", tw_out)
		else:
			m.visible = false
			_sync_modal_3d_suspension()
		return
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "scale", Vector2(0.88, 0.88), 0.16)
	tw.chain().tween_callback(func():
		if is_instance_valid(m):
			m.visible = false
			m.scale = Vector2.ONE
			m.modulate.a = 1.0
		_sync_modal_3d_suspension()
	)
	m.set_meta("_modal_tw", tw)

func _get_map_guide_body_text() -> String:
	return _tr(
		"1. PRŠÍ & GOAL (6 ROUNDS • 10 ♥ HP)\n   Match Suit or Rank. First to 0 cards wins the round!\n   Crossroads Shop opens after Round 3 & Round 6.\n\n" +
		"2. ABILITIES\n   • 7 (+2 Draw): If Rival has no 7, you score 3× (21 pts)!\n   • 8 (∞ Chain): Stack multiple 8s in one turn (Right-Click)!\n   • Jack: Shield  • Queen: Change Suit  • Ace: 1–3× DMG + Stun  • King: Curse\n\n" +
		"3. CARD CLASSES & VIEW\n   Mage (charges 0/2→2/2) • Knight (Mist) • Merchant (+16g) • Thief (Steal)\n   SPACE / Bottom edge raises cards. Hover props to inspect.",
		"1. PRŠÍ A CÍL (6 KOL • 10 ♥ HP)\n   Hoď stejnou barvu nebo hodnotu. Kdo vyprázdní ruku, vyhraje kolo!\n   Po 3. a 6. kole se otevře Křižovatka (Obchod).\n\n" +
		"2. SCHOPNOSTI KARET\n   • 7 (+2 lízání): Když soupeř nemá 7, získáš trojnásobek (21 b.)!\n   • 8 (∞ Řetěz): Můžeš dát více osmiček najednou (pravým tlačítkem)!\n   • Spodek: Štít  • Svršek: Změní barvu  • Eso: Omráčení + DMG  • Král: Kletba\n\n" +
		"3. TŘÍDY KARET A POHLED\n   Mág (nabíjí 0/2→2/2) • Rytíř (Mlha) • Kupec (+16g) • Zloděj (Krade)\n   MEZERNÍK zvedne karty. Najetím myši prohlédneš předměty na stole."
	)

func _animate_label_handwriting(lbl: Label, cps: float = 95.0) -> void:
	if not is_instance_valid(lbl):
		return
	var full_len := lbl.text.length()
	if full_len <= 0:
		lbl.visible_characters = -1
		return
	if lbl.has_meta("_hw_tw"):
		var old_tw = lbl.get_meta("_hw_tw")
		if old_tw is Tween and old_tw.is_valid():
			old_tw.kill()
	lbl.visible_characters = 0
	var dur := clampf(float(full_len) / maxf(25.0, cps), 0.35, 3.2)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "visible_characters", full_len, dur).set_trans(Tween.TRANS_LINEAR)
	tw.tween_callback(func():
		if is_instance_valid(lbl):
			lbl.visible_characters = -1
	)
	lbl.set_meta("_hw_tw", tw)

func _build_map_guide_modal() -> void:
	# Popup 1: Rules & Overview
	map_guide_modal = PanelContainer.new()
	map_guide_modal.set_anchors_preset(Control.PRESET_CENTER)
	map_guide_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	map_guide_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	map_guide_modal.offset_left = -380
	map_guide_modal.offset_top = -235
	map_guide_modal.offset_right = 380
	map_guide_modal.offset_bottom = 235
	map_guide_modal.visible = false
	hud_3d_control.add_child(map_guide_modal)

	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 14)
	map_guide_modal.add_child(gv)

	var g_title := Label.new()
	g_title.text = _tr("DUEL LAWS — PRŠÍ & COMBAT", "PRAVIDLA DUELU — PRŠÍ A SOUBOJ")
	g_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g_title.add_theme_font_override("font", _get_font(true))
	g_title.add_theme_font_size_override("font_size", 28)
	g_title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.36))
	gv.add_child(g_title)
	map_guide_title = g_title

	var g_body := Label.new()
	g_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g_body.add_theme_font_size_override("font_size", 17)
	g_body.add_theme_color_override("font_color", Color(0.94, 0.90, 0.82))
	g_body.text = _get_map_guide_body_text()
	gv.add_child(g_body)
	map_guide_body = g_body

	var g_btn_row := HBoxContainer.new()
	g_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	g_btn_row.add_theme_constant_override("separation", 16)
	gv.add_child(g_btn_row)

	var next_btn := Button.new()
	next_btn.custom_minimum_size = Vector2(225, 44)
	next_btn.add_theme_font_size_override("font_size", 17)
	next_btn.text = _tr("Controls & Nav →", "Ovládání →")
	next_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_close_animated_modal(map_guide_modal)
		_open_animated_modal(map_nav_modal)
	)
	g_btn_row.add_child(next_btn)
	map_guide_next_btn = next_btn

	var ok_btn := Button.new()
	ok_btn.custom_minimum_size = Vector2(175, 44)
	ok_btn.add_theme_font_size_override("font_size", 17)
	ok_btn.text = _tr("Let's Play!", "Hrajeme!")
	ok_btn.pressed.connect(func():
		_play_sfx("ui_click")
		_close_animated_modal(map_guide_modal)
	)
	g_btn_row.add_child(ok_btn)
	map_guide_ok_btn = ok_btn

	# Popup 2: Cozy Centered Animated Map & Table Navigation Popup
	map_nav_modal = PanelContainer.new()
	map_nav_modal.set_anchors_preset(Control.PRESET_CENTER)
	map_nav_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	map_nav_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	map_nav_modal.offset_left = -350
	map_nav_modal.offset_top = -205
	map_nav_modal.offset_right = 350
	map_nav_modal.offset_bottom = 205
	map_nav_modal.visible = false
	hud_3d_control.add_child(map_nav_modal)

	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 12)
	map_nav_modal.add_child(nv)

	var n_title := Label.new()
	n_title.text = _tr("WORLD & TAVERN NAVIGATION", "OVLÁDÁNÍ MAPY A STOLU")
	n_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n_title.add_theme_font_override("font", _get_font(true))
	n_title.add_theme_font_size_override("font_size", 28)
	n_title.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	nv.add_child(n_title)
	map_nav_title = n_title

	map_nav_row_widgets.clear()
	var nav_rows := [
		{"k_en": "WASD / Right Drag", "k_cs": "WASD / Pravé tlačítko", "d_en": "Pan across the 3D World Map", "d_cs": "Posun po 3D mapě světa"},
		{"k_en": "Mouse Wheel",       "k_cs": "Kolečko myši",          "d_en": "Zoom camera in or out", "d_cs": "Přiblížení / oddálení kamery"},
		{"k_en": "Click Monument",    "k_cs": "Klik na pevnost",       "d_en": "1× Select • 2× Enter Battle", "d_cs": "1× Vybrat • 2× Vstoupit do boje"},
		{"k_en": "SPACE / Bottom",    "k_cs": "MEZERNÍK / Dolní okraj","d_en": "Raise cards vs Top-Down table", "d_cs": "Zvednout karty / pohled shora"},
		{"k_en": "Hover Table Props", "k_cs": "Najetí na předmět",     "d_en": "Lifts prop & shows info", "d_cs": "Zvedne předmět a ukáže popis"},
		{"k_en": "W / R / Right-Click","k_cs": "W / R / Pravý klik",   "d_en": "[W] Play • [R] Peek • RMB 8× Combo", "d_cs": "[W] Hrát • [R] Náhled • RMB 8× řetěz"},
	]
	for pair in nav_rows:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		nv.add_child(r)
		var badge := Button.new()
		badge.disabled = true
		badge.custom_minimum_size = Vector2(250, 36)
		badge.text = _tr(str(pair["k_en"]), str(pair["k_cs"]))
		badge.add_theme_font_size_override("font_size", 16)
		badge.add_theme_color_override("font_disabled_color", Color(0.98, 0.85, 0.44))
		r.add_child(badge)
		var desc := Label.new()
		desc.text = _tr(str(pair["d_en"]), str(pair["d_cs"]))
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 17)
		desc.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
		r.add_child(desc)
		map_nav_row_widgets.append({"badge": badge, "desc": desc, "data": pair})

	var nav_close := Button.new()
	nav_close.custom_minimum_size = Vector2(215, 44)
	nav_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	nav_close.add_theme_font_size_override("font_size", 17)
	nav_close.text = _tr("Explore Map!", "Zpět na mapu!")
	nav_close.pressed.connect(func():
		_play_sfx("ui_click")
		_close_animated_modal(map_nav_modal)
	)
	nv.add_child(nav_close)
	map_nav_close_btn = nav_close

func _trigger_era_click_anim(idx: int) -> void:
	_play_sfx("ui_click", -7.0, 1.08)
	if idx >= 0 and idx < era_towers.size():
		var tw_root := era_towers[idx]
		var tw := tw_root.create_tween()
		tw.tween_property(tw_root, "scale", Vector3(1.12, 1.24, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(tw_root, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in range(era_ring_meshes.size()):
		var ring := era_ring_meshes[i]
		if not is_instance_valid(ring):
			continue
		if i == idx:
			ring.visible = true
			ring.scale = Vector3(0.65, 1.0, 0.65)
			var rtw := ring.create_tween()
			rtw.tween_property(ring, "scale", Vector3(1.45, 1.0, 1.45), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			rtw.tween_callback(func(): ring.visible = false)
		else:
			ring.visible = false

func _show_campaign_card_briefly() -> void:
	if not is_instance_valid(campaign_card_panel):
		return
	campaign_card_panel.visible = true
	campaign_card_panel.modulate.a = 1.0
	if is_instance_valid(_era_card_hide_timer) and not _era_card_hovered:
		_era_card_hide_timer.start(3.0)


func _update_campaign_card(idx: int) -> void:
	_refresh_map_story_badges()
	if idx < 0 or idx >= ERAS_DATA.size() or campaign_title_lbl == null:
		return
	var era: Dictionary = ERAS_DATA[idx]
	var e_id: String = str(era["id"])
	var stages: Array = Catalog.ERA_STAGES.get(e_id, [])
	var st_idx := clampi(int(run_profile.get("era_stage", {}).get(e_id, 0)), 0, maxi(0, stages.size() - 1))
	var st_data: Dictionary = stages[st_idx] if not stages.is_empty() else {"stage_name": era["boss"], "stage_name_cs": era.get("boss_cs", era["boss"]), "boss_desc": "", "boss_desc_cs": "", "target_mult": 1.0, "gold": 45}
	var asc := clampi(int(run_profile.get("ascension", 1)), 1, Catalog.MAX_ASCENSION)
	var max_asc := clampi(int(run_profile.get("highest_ascension", asc)), 1, Catalog.MAX_ASCENSION)
	var end_unlk := bool(run_profile.get("endless_unlocked", false))
	var lang_code := str(game_options.get("language", "en"))
	if not end_unlk:
		endless_mode_selected = false

	if asc_val_lbl:
		asc_val_lbl.text = "%s %d/%d (%.1f×)" % [_tr("Asc.", "Vzest."), asc, Catalog.MAX_ASCENSION, Catalog.get_ascension_mult(asc)]
		asc_val_lbl.tooltip_text = _tr("Unlocked up to Ascension %d", "Odemčeno do Vzestupu %d") % max_asc
	if endless_toggle_btn:
		if end_unlk:
			var ante := maxi(1, int(run_profile.get("endless_ante", 1)))
			endless_toggle_btn.disabled = false
			endless_toggle_btn.text = (_tr("∞ ENDLESS ANTE %d", "∞ NEKONEČNÉ KOLO %d") % ante) if endless_mode_selected else (_tr("∞ Epoch 6 (Ante %d)", "∞ Epocha 6 (Kolo %d)") % ante)
		else:
			endless_toggle_btn.disabled = true
			endless_toggle_btn.text = _tr("Epoch 6 Endless", "Epocha 6 Nekonečná")

	if campaign_diff_btn:
		var cur_diff := str(run_profile.get("campaign_difficulty", "traveler"))
		if cur_diff == "classic":
			campaign_diff_btn.text = _tr("Mode: Classic (Hardcore)  [Switch → Traveler]", "Režim: Klasický (Těžký)  [Přepnout]")
			campaign_diff_btn.add_theme_color_override("font_color", Color(1.0, 0.62, 0.52))
		else:
			campaign_diff_btn.text = _tr("Mode: Traveler (Easy)  [Switch → Classic]", "Režim: Poutník (Lehký)  [Přepnout]")
			campaign_diff_btn.add_theme_color_override("font_color", Color(0.58, 0.96, 0.72))

	var deck_cnt: int = 32 - int(run_profile.get("removed_cards", []).size()) + int(run_profile.get("added_cards", []).size()) + int(run_profile.get("custom_cards", []).size())
	var cur_d := str(run_profile.get("campaign_difficulty", "traveler"))
	var bless_c := int(run_profile.get("retry_blessing", 0))
	var bless_note := (_tr("  •  Blessing ×%d (+%d)", "  •  Požehnání ×%d (+%d)") % [bless_c, bless_c * 25]) if bless_c > 0 else ""
	var deck_name := _tr(str(PLAYER_DECKS[selected_deck_idx]["name"]), str(PLAYER_DECKS[selected_deck_idx].get("name_cs", PLAYER_DECKS[selected_deck_idx]["name"])))
	var era_name := _tr(str(era["name"]), str(era.get("name_cs", era["name"])))
	if endless_mode_selected and end_unlk:
		var ante := maxi(1, int(run_profile.get("endless_ante", 1)))
		var es := Catalog.get_endless_stage_data(ante, asc, lang_code)
		campaign_title_lbl.text = (_tr("∞ EPOCH 6: ANTE %d (%s)", "∞ EPOCHA 6: KOLO %d (%s)") % [ante, era_name])
		campaign_desc_lbl.text = _tr("Rival: %s   |   Goal: %d pts   |   +%dg\n✦ %s\nDeck: %s (%d • Asc. %d)", "Soupeř: %s   |   Cíl: %d b.   |   +%dg\n✦ %s\nBalíček: %s (%d • Vzest. %d)") % [
			str(es["stage_name"]),
			int(es["target_score"]),
			int(es["gold"]),
			str(es["boss_desc"]),
			deck_name,
			deck_cnt,
			asc,
		]
		campaign_play_btn.text = (_tr("PLAY ∞ ANTE %d (%d pts)", "HRÁT ∞ KOLO %d (%d b.)") % [ante, int(es["target_score"])])
	else:
		var goal_pts := Catalog.compute_target_score(e_id, st_idx, asc, 0, cur_d)
		var clr_star := " ★" if bool(run_profile.get("era_cleared", {}).get(e_id, false)) else ""
		var rival_name := _tr(str(st_data.get("stage_name", era["boss"])), str(st_data.get("stage_name_cs", era.get("boss_cs", era["boss"]))))
		var twist := _tr(str(st_data.get("boss_desc", "")), str(st_data.get("boss_desc_cs", st_data.get("boss_desc", ""))))
		var twist_line := ("✦ %s\n" % twist) if twist != "" else ""

		campaign_title_lbl.text = (_tr("%s — Stage %d/4%s", "%s — Zápas %d/4%s") % [era_name, st_idx + 1, clr_star])
		campaign_desc_lbl.text = _tr("%s  •  Goal: %d pts  •  +%dg", "%s  •  Cíl: %d b.  •  +%dg") % [
			rival_name,
			goal_pts,
			int(st_data.get("gold", 90)),
		]
		var era_unlocked := Catalog.is_era_unlocked(run_profile, e_id)
		campaign_play_btn.disabled = not era_unlocked
		if era_unlocked:
			campaign_play_btn.text = (_tr("OPEN REGION (%d/4)", "OTEVŘÍT MAPU (%d/4)") % [st_idx + 1])
		else:
			campaign_play_btn.text = _tr("🔒 LOCKED — CLEAR PREVIOUS ERA", "🔒 ZAMČENO — DOKONČI PŘEDCHOZÍ ÉRU")

func _refresh_era_storm_clouds() -> void:
	for i in range(mini(ERAS_DATA.size(), era_storm_clouds.size())):
		var storm: Node3D = era_storm_clouds[i]
		if not is_instance_valid(storm):
			continue
		var e_id: String = str(ERAS_DATA[i].get("id", "antika"))
		var unlocked := Catalog.is_era_unlocked(run_profile, e_id)
		if i < era_label3d_nodes.size():
			var lentry: Dictionary = era_label3d_nodes[i]
			var lbl3 := lentry.get("lbl") as Label3D
			if is_instance_valid(lbl3):
				var bt := _tr(str(lentry.get("en", "")), str(lentry.get("cs", "")))
				lbl3.text = ("✦ " + bt.to_upper() + " ✦") if unlocked else bt
				lbl3.font_size = 86 if unlocked else 48
				lbl3.pixel_size = 0.0085 if unlocked else 0.0062
				lbl3.outline_size = 18 if unlocked else 8
				lbl3.outline_modulate = Color(0.05, 0.03, 0.02, 0.98)
				lbl3.modulate = Color(1.0, 0.92, 0.56) if unlocked else Color(0.72, 0.68, 0.60, 0.85)
				lbl3.position = Vector3(0, 0.95 if unlocked else 0.68, 2.75)
		var smat := storm.get_meta("storm_mat", null) as ShaderMaterial
		if not unlocked:
			storm.visible = true
			if smat != null:
				smat.set_shader_parameter("dissolve", 0.0)
		elif storm.visible:
			if DisplayServer.get_name() == "headless" or smat == null or not is_inside_tree():
				storm.visible = false
			else:
				var tw := create_tween()
				tw.tween_method(func(v: float) -> void:
					if is_instance_valid(smat):
						smat.set_shader_parameter("dissolve", v)
				, 0.0, 1.0, 0.95)
				tw.tween_callback(func() -> void:
					if is_instance_valid(storm):
						storm.visible = false
				)

func _show_travel_failure_panel(era_id: String, reason: String) -> void:
	var old_layer := get_node_or_null("TravelFailureLayer")
	if old_layer != null:
		old_layer.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "TravelFailureLayer"
	layer.layer = 96
	add_child(layer)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.02, 0.01, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.name = "TravelFailurePanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(460, 0)
	LialoTheme.apply_panel(panel, LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 2, 12, 24, 20)
	backdrop.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.text = _tr("Destination Unavailable", "Cíl není dostupný")
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	LialoTheme.apply_label(title_lbl, 20, LialoTheme.TEXT_GOLD, true, 2)
	vbox.add_child(title_lbl)

	var body_lbl := Label.new()
	var clean_reason := reason.strip_edges()
	if clean_reason.is_empty():
		clean_reason = _tr("Unknown loading error.", "Neznámá chyba načítání.")
	body_lbl.text = _tr("Destination could not finish loading (%s).", "Cíl se nepodařilo načíst (%s).") % clean_reason
	body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LialoTheme.apply_label(body_lbl, 14, LialoTheme.TEXT_PARCHMENT, false, 1)
	vbox.add_child(body_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var retry_btn := Button.new()
	retry_btn.text = _tr("Retry", "Zkusit znovu")
	retry_btn.custom_minimum_size = Vector2(150, 38)
	LialoTheme.apply_button(retry_btn, LialoTheme.TEXT_GOLD, true, 14)
	retry_btn.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		if is_instance_valid(layer):
			layer.queue_free()
		var cws := _ensure_campaign_world_system()
		var lang_code := str(game_options.get("language", "en"))
		cws.begin_travel_to_region(era_id, lang_code, func(target_era_id: String) -> void:
			_open_region_map(target_era_id)
		)
	)
	btn_row.add_child(retry_btn)

	var back_btn := Button.new()
	back_btn.text = _tr("Return to Globe", "Zpět na glóbus")
	back_btn.custom_minimum_size = Vector2(170, 38)
	LialoTheme.apply_button(back_btn, LialoTheme.BORDER_GOLD, true, 14)
	back_btn.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		if is_instance_valid(layer):
			layer.queue_free()
		if is_instance_valid(_campaign_world_system_inst):
			_campaign_world_system_inst.cancel_active_travel()
		_switch_to(ScreenState.WORLD_3D)
	)
	btn_row.add_child(back_btn)

func _show_toast(msg: String) -> void:
	if hud_3d_control == null or not is_instance_valid(hud_3d_control):
		return
	var old_t := hud_3d_control.get_node_or_null("WorldToastPill")
	if old_t != null:
		old_t.queue_free()
	var toast := PanelContainer.new()
	toast.name = "WorldToastPill"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 95
	toast.add_theme_stylebox_override("panel", _make_pill_style(Color(0.14, 0.06, 0.06, 0.96), Color(0.96, 0.44, 0.32), 4))
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = 82
	toast.offset_left = -240
	toast.offset_right = 240
	var lbl := Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.80))
	toast.add_child(lbl)
	hud_3d_control.add_child(toast)
	var tw := toast.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		if is_instance_valid(toast):
			toast.queue_free()
	)

func _find_era_at_screen_pos(mouse_pos: Vector2) -> int:
	var best_idx := -1
	var best_dist := 86.0
	for i in range(ERAS_DATA.size()):
		var base_pos: Vector3 = ERAS_DATA[i]["pos"]
		for h_off in [0.4, 2.0, 4.0]:
			var world_pt := base_pos + Vector3(0.0, h_off, 0.0)
			if cam_3d.is_position_behind(world_pt):
				continue
			var d := cam_3d.unproject_position(world_pt).distance_to(mouse_pos)
			if d < best_dist:
				best_dist = d
				best_idx = i
	return best_idx

func _apply_woodcut_mode(_mode_idx: int, sync_battle: bool = true) -> void:
	woodcut_mode = 3
	if map_woodcut_mat:
		map_woodcut_mat.set_shader_parameter("print_mode", 3)
	if map_print_btn:
		map_print_btn.text = _tr("Ultra Detailed", "Ultra Detailní")
		map_print_btn.visible = false
	if sync_battle and is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("set_print_mode"):
		_battle_3d_inst.set_print_mode(3)


func _next_visual_mode(_cur_mode: int) -> int:
	return 3


func _apply_graphics_quality_all() -> void:
	var cfg := GraphicsQuality.get_effective_config(game_options)
	GraphicsQuality.apply_viewport_quality(get_viewport(), cfg)
	_apply_shadow_quality_all(int(cfg.get("shadow_quality", 2)))
	if is_instance_valid(_regional_map_25d_inst):
		var dio = _regional_map_25d_inst.get("_env_diorama")
		if is_instance_valid(dio) and dio.has_method("apply_graphics_quality"):
			dio.call("apply_graphics_quality", cfg)
	if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("apply_graphics_quality"):
		_battle_3d_inst.call("apply_graphics_quality", cfg)


func _apply_shadow_quality_all(sq: int) -> void:
	var q := clampi(sq, 0, 3)
	var sh_on := (q > 0)
	var soft := (q == 1)
	if DisplayServer.get_name() != "headless":
		RenderingServer.directional_shadow_atlas_set_size(512 if q == 0 else (1024 if q == 1 else 2048), true)
	if is_instance_valid(world_sun_light):
		world_sun_light.shadow_enabled = sh_on
		world_sun_light.shadow_blur = 2.1 if soft else (1.2 if q == 2 else 0.85)
		world_sun_light.shadow_opacity = 0.72 if soft else 0.88
	if is_instance_valid(_battle_3d_inst) and _battle_3d_inst.has_method("apply_shadow_quality"):
		_battle_3d_inst.apply_shadow_quality(q)
	if is_instance_valid(options_3d) and options_3d.has_method("apply_shadow_quality"):
		options_3d.apply_shadow_quality(q)
	if is_instance_valid(peddler_stall_3d) and peddler_stall_3d.has_method("apply_shadow_quality"):
		peddler_stall_3d.apply_shadow_quality(q)
	if is_instance_valid(_pirate_ocean_map_3d_inst) and _pirate_ocean_map_3d_inst.has_method("apply_shadow_quality"):
		_pirate_ocean_map_3d_inst.apply_shadow_quality(q)
	if is_instance_valid(_campaign_world_system_inst) and is_instance_valid(_campaign_world_system_inst.globe) and _campaign_world_system_inst.globe.has_method("apply_shadow_quality"):
		_campaign_world_system_inst.globe.apply_shadow_quality(q)
	if is_instance_valid(mp_entry) and is_instance_valid(mp_entry.get("_arena")):
		var arena = mp_entry.get("_arena")
		if arena.has_method("apply_shadow_quality"):
			arena.apply_shadow_quality(q)

func _refresh_map_ui_texts() -> void:
	if map_btn_back:
		map_btn_back.text = _tr("← Main Menu", "← Hlavní menu")
	if map_btn_guide:
		map_btn_guide.text = _tr("Duel Laws", "Pravidla")
	if map_btn_nav:
		map_btn_nav.text = _tr("Wayfinder", "Ovládání")
	if map_btn_shop:
		map_btn_shop.text = _tr("✦ Bazaar", "✦ Obchod")
	if is_instance_valid(map_wooden_shop_sign) and map_wooden_shop_sign.has_meta("label_node"):
		var w_lbl: Label = map_wooden_shop_sign.get_meta("label_node")
		if is_instance_valid(w_lbl):
			w_lbl.text = _tr("PEDDLER'S SHOP", "OBCHODNÍKŮV VŮZ")
	if map_print_btn:
		map_print_btn.tooltip_text = _tr("Cycle Visual Mode [F8]", "Přepnout vzhled [F8]")
		_apply_woodcut_mode(woodcut_mode, false)
	for el in era_label3d_nodes:
		var lbl3: Label3D = el.get("lbl")
		if is_instance_valid(lbl3):
			var eid_el := str(el.get("era_id", ""))
			var is_open := true if eid_el == "" else Catalog.is_era_unlocked(run_profile, eid_el)
			var bt := _tr(str(el.get("en", "")), str(el.get("cs", "")))
			lbl3.text = ("✦ " + bt.to_upper() + " ✦") if is_open else bt
	if map_guide_title:
		map_guide_title.text = _tr("DUEL LAWS — CARDS & COMBAT", "PRAVIDLA DUELU — PRŠÍ A SOUBOJ")
	if map_guide_body:
		map_guide_body.text = _get_map_guide_body_text()
		map_guide_body.visible_characters = -1
	if map_guide_next_btn:
		map_guide_next_btn.text = _tr("Controls & Nav →", "Ovládání →")
	if map_guide_ok_btn:
		map_guide_ok_btn.text = _tr("Let's Play!", "Hrajeme!")
	if map_nav_title:
		map_nav_title.text = _tr("WORLD & TAVERN NAVIGATION", "OVLÁDÁNÍ MAPY A STOLU")
	if map_nav_close_btn:
		map_nav_close_btn.text = _tr("Explore Map!", "Zpět na mapu!")
	for rw in map_nav_row_widgets:
		var d: Dictionary = rw.get("data", {})
		var b: Button = rw.get("badge")
		var lb: Label = rw.get("desc")
		if is_instance_valid(b):
			b.text = _tr(str(d.get("k_en", "")), str(d.get("k_cs", "")))
		if is_instance_valid(lb):
			lb.text = _tr(str(d.get("d_en", "")), str(d.get("d_cs", "")))
	if shop_reroll_btn:
		shop_reroll_btn.text = _tr("Reroll (15)", "Nová nabídka (15)")
	if shop_close_btn:
		shop_close_btn.text = _tr("Return to Map", "Zpět na mapu")
	if sculpt_cancel_btn:
		sculpt_cancel_btn.text = _tr("← Back to Shop", "← Zpět do obchodu")
	if sculpt_suit_bar:
		for ch in sculpt_suit_bar.get_children():
			if ch is Button and ch.has_meta("en_label"):
				ch.text = _tr(str(ch.get_meta("en_label")), str(ch.get_meta("cs_label")))
	if almanac_title_lbl:
		almanac_title_lbl.text = _tr("LIALO GRIMOIRE", "GRIMOÁR LIALO")
	for tb in almanac_tab_btns:
		if is_instance_valid(tb) and tb.has_meta("en_label"):
			tb.text = _tr(str(tb.get_meta("en_label")), str(tb.get_meta("cs_label")))
	if almanac_close_btn:
		almanac_close_btn.text = _tr("Close Codex", "Zavřít grimoár")
	if not shop_offers.is_empty():
		var any_bought := false
		for so in shop_offers:
			if bool(so.get("bought", false)):
				any_bought = true
				break
		if not any_bought:
			shop_offers = Catalog.generate_shop_offers(run_profile, str(game_options.get("language", "en")))
	_rebuild_shop_ui(false)
	_rebuild_almanac_ui()
	_refresh_map_roguelite_hud()
	_update_campaign_card(selected_era_idx)

func _open_dev_inspector() -> void:
	if is_instance_valid(story_dev_tool) and story_dev_tool.visible:
		story_dev_tool.call("close_tool")
	if not is_instance_valid(dev_inspector_layer):
		dev_inspector_layer = CanvasLayer.new()
		dev_inspector_layer.name = "DevInspectorLayer"
		dev_inspector_layer.layer = 98
		add_child(dev_inspector_layer)
	if not is_instance_valid(dev_inspector):
		var dev_scr := load("res://scripts/ui/dev_asset_inspector.gd") as Script
		if dev_scr != null:
			dev_inspector = dev_scr.new()
			dev_inspector_layer.add_child(dev_inspector)
	if is_instance_valid(dev_inspector):
		if dev_inspector.visible:
			dev_inspector.call("close_inspector")
		else:
			dev_inspector.call("open_inspector")


func _open_story_dev_tool() -> void:
	if is_instance_valid(dev_inspector) and dev_inspector.visible:
		dev_inspector.call("close_inspector")
	if not is_instance_valid(story_dev_layer):
		story_dev_layer = CanvasLayer.new()
		story_dev_layer.name = "StoryLoreDevToolLayer"
		story_dev_layer.layer = 99
		add_child(story_dev_layer)
	if not is_instance_valid(story_dev_tool):
		var story_scr := load("res://scripts/ui/story_lore_dev_tool.gd") as Script
		if story_scr != null:
			story_dev_tool = story_scr.new()
			story_dev_tool.connect("sfx_requested", func(sk: String): _play_sfx(sk))
			story_dev_tool.connect("comic_music_mute_requested", _set_comic_music_muted)
			story_dev_tool.connect("reset_seen_comics_requested", func():
				Catalog.reset_seen_comics(run_profile)
			)
			story_dev_tool.connect("fullscreen_comic_requested", func(scene_id: String, lang: String, auto_adv: bool):
				if is_instance_valid(comic_layer) and is_instance_valid(comic_player):
					comic_layer.layer = 105
					var restore_arr: Array[Callable] = []
					var restore_fn := func(_sid: String):
						if is_instance_valid(comic_layer):
							comic_layer.layer = 28
						if not restore_arr.is_empty() and comic_player.scene_finished.is_connected(restore_arr[0]):
							comic_player.scene_finished.disconnect(restore_arr[0])
					restore_arr.append(restore_fn)
					comic_player.scene_finished.connect(restore_fn)
					comic_player.play_scene(scene_id, lang, auto_adv, false, true)
			)
			story_dev_layer.add_child(story_dev_tool)
	if is_instance_valid(story_dev_tool):
		if story_dev_tool.visible:
			story_dev_tool.call("close_tool")
		else:
			story_dev_tool.call("open_tool", str(game_options.get("language", "cs")))


func _show_alpha_toast(msg: String, dur_sec: float = 3.2) -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_alpha_toast_layer):
		_alpha_toast_layer.queue_free()
	_alpha_toast_layer = CanvasLayer.new()
	_alpha_toast_layer.layer = 120
	add_child(_alpha_toast_layer)

	var pan := PanelContainer.new()
	pan.anchor_left = 0.5
	pan.anchor_right = 0.5
	pan.anchor_top = 0.0
	pan.anchor_bottom = 0.0
	pan.offset_left = -310
	pan.offset_top = 18
	pan.offset_right = 310
	pan.offset_bottom = 66
	pan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD_BRIGHT, 2, 10, 16, 10))
	_alpha_toast_layer.add_child(pan)

	var lbl := Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", LialoTheme.body_font())
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
	pan.add_child(lbl)

	var layer_ref := _alpha_toast_layer
	get_tree().create_timer(dur_sec).timeout.connect(func():
		if is_instance_valid(layer_ref):
			layer_ref.queue_free()
	)


func _trigger_alpha_bug_report() -> void:
	_play_sfx("ui_click")
	var res := AlphaDiagnosticsScript.capture_bug_report(self)
	if bool(res.get("ok", false)):
		_show_alpha_toast((_tr(
			"Bug report saved & copied to clipboard!\n%s", "Hlášení chyby uloženo a zkopírováno do schránky!\n%s") % str(res.get("report_path", ""))), 4.5)
	else:
		_show_alpha_toast(_tr("Could not write bug report.", "Nepodařilo se uložit hlášení chyby."), 3.0)


func _dismiss_alpha_welcome_modal() -> void:
	if is_instance_valid(_alpha_welcome_layer):
		_alpha_welcome_layer.queue_free()
		_alpha_welcome_layer = null
	game_options["alpha_welcome_seen_v02"] = true
	Catalog.save_options(game_options)
	_play_sfx("ui_click")


func _maybe_show_alpha_welcome_modal() -> void:
	if DisplayServer.get_name() == "headless" or ("--script" in OS.get_cmdline_args()):
		return
	if bool(game_options.get("alpha_welcome_seen_v02", false)):
		return
	if is_instance_valid(_alpha_welcome_layer):
		return
	_rebuild_welcome_setup_modal(false)


func _rebuild_welcome_setup_modal(show_prsi_rules: bool = false) -> void:
	if is_instance_valid(_alpha_welcome_layer):
		_alpha_welcome_layer.queue_free()
		_alpha_welcome_layer = null
	_alpha_welcome_layer = CanvasLayer.new()
	_alpha_welcome_layer.layer = 115
	add_child(_alpha_welcome_layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = LialoTheme.BG_BACKDROP
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_alpha_welcome_layer.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alpha_welcome_layer.add_child(cc)

	var pan := PanelContainer.new()
	pan.custom_minimum_size = Vector2(760, 0)
	pan.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_WALNUT, LialoTheme.BORDER_GOLD, 3, 12, 24, 20))
	cc.add_child(pan)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pan.add_child(vb)

	var title := Label.new()
	title.text = _tr("WELCOME TO LIALO — QUICK SETUP (%s)", "VÍTEJ V LIALO — RYCHLÉ NASTAVENÍ (%s)") % Catalog.ALPHA_VERSION
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", LialoTheme.display_font())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
	vb.add_child(title)

	if show_prsi_rules:
		var rules_hb := HBoxContainer.new()
		rules_hb.add_theme_constant_override("separation", 12)
		vb.add_child(rules_hb)
		var cards_data := [
			[
				_tr("1. SUIT OR RANK", "1. BARVA & HODNOTA"),
				_tr("Play a card matching the table's Suit or Rank. If you cannot play, draw 1 card.", "Polož kartu stejné barvy (Srdce, Koule, Listí, Žaludy) nebo stejné hodnoty jako vrchní karta na stole. Nemůžeš-li hrát, lízneš si 1 kartu.")
			],
			[
				_tr("2. PRŠÍ SPECIALS", "2. SPECIÁLNÍ PRŠÍ KARTY"),
				_tr("• Seven (7): Rival draws +2 (stack 7s!)\n• Ace (E): Skip turn & -1 ♥ HP\n• Queen (H): Wild — choose any suit!", "• Sedma (7): Soupeř lízne +2 (přebij Sedmou!)\n• Eso (E): Stopka & -1 ♥ HP\n• Svršek (H): Mění barvu kdykoli!")
			],
			[
				_tr("3. COMBOS & VICTORY", "3. KOMBA & VÝHRA"),
				_tr("Right-click or [E] to stage matching ranks for 2×–4× Combos! Win by hitting Target Score OR emptying your hand.", "Pravým klikem nebo [E] spoj karty stejné hodnoty do 2×–4× komba! Vyhraješ dosažením Cíle bodů NEBO vyprázdněním ruky.")
			],
		]
		for cd in cards_data:
			var cp := PanelContainer.new()
			cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cp.custom_minimum_size = Vector2(215, 160)
			cp.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(LialoTheme.BG_CARD_SLOT, LialoTheme.BORDER_BRONZE, 2, 8, 12, 10))
			var cvb := VBoxContainer.new()
			cvb.add_theme_constant_override("separation", 6)
			cp.add_child(cvb)
			var ch := Label.new()
			ch.text = str(cd[0])
			ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ch.add_theme_font_override("font", LialoTheme.display_font())
			ch.add_theme_font_size_override("font_size", 14)
			ch.add_theme_color_override("font_color", LialoTheme.TEXT_GOLD)
			cvb.add_child(ch)
			var cb := Label.new()
			cb.text = str(cd[1])
			cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cb.add_theme_font_override("font", LialoTheme.body_font())
			cb.add_theme_font_size_override("font_size", 13)
			cb.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
			cvb.add_child(cb)
			rules_hb.add_child(cp)
	else:
		var body := Label.new()
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_font_override("font", LialoTheme.body_font())
		body.add_theme_font_size_override("font_size", 14)
		body.add_theme_color_override("font_color", LialoTheme.TEXT_IVORY)
		body.text = _tr(
			"Customize your comfort before Duel 1 — every setting can be changed anytime via Options ([ESC]). Press [F12] anytime to save a bug report + screenshot.",
			"Nastav si pohodlí ještě před první bitvou — všechny volby lze kdykoli změnit v Nastavení ([ESC]). Hlášení chyb a screenshot uložíš kdykoli klávesou [F12]."
		)
		vb.add_child(body)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 8)
		vb.add_child(grid)

		var cur_lang := LialoI18n.normalize_language(str(game_options.get("language", "cs")))
		var lang_b := Button.new()
		lang_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lang_b.text = "%s: %s" % [_tr("Language", "Jazyk"), LialoI18n.get_language_label(cur_lang)]
		LialoTheme.apply_button(lang_b, LialoTheme.BORDER_BRONZE, true, 14, 6)
		lang_b.pressed.connect(func():
			var next_l := LialoI18n.get_next_language(cur_lang)
			game_options["language"] = next_l
			LialoI18n.set_language(next_l)
			Catalog.save_options(game_options)
			_refresh_options_ui(true)
			_rebuild_welcome_setup_modal(false)
		)
		grid.add_child(lang_b)

		var lt_on := bool(game_options.get("large_text_mode", false))
		var lt_b := Button.new()
		lt_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lt_b.text = _tr("Large Text HUD: ON", "Velké písmo HUD: Zapnuto") if lt_on else _tr("Large Text HUD: OFF", "Velké písmo HUD: Vypnuto")
		LialoTheme.apply_button(lt_b, LialoTheme.BORDER_BRONZE, true, 14, 6)
		lt_b.pressed.connect(func():
			var nv := not bool(game_options.get("large_text_mode", false))
			game_options["large_text_mode"] = nv
			run_profile["large_text_mode"] = nv
			Catalog.save_options(game_options)
			Catalog.save_profile(run_profile)
			_rebuild_welcome_setup_modal(false)
		)
		grid.add_child(lt_b)

		var cb_on := bool(game_options.get("colorblind_suits", false))
		var cb_b := Button.new()
		cb_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb_b.text = _tr("Colorblind Suits: ON", "Barvoslepé symboly: Zapnuto") if cb_on else _tr("Colorblind Suits: OFF", "Barvoslepé symboly: Vypnuto")
		LialoTheme.apply_button(cb_b, LialoTheme.BORDER_BRONZE, true, 14, 6)
		cb_b.pressed.connect(func():
			var nv := not bool(game_options.get("colorblind_suits", false))
			game_options["colorblind_suits"] = nv
			run_profile["colorblind_suits"] = nv
			Catalog.save_options(game_options)
			Catalog.save_profile(run_profile)
			_rebuild_welcome_setup_modal(false)
		)
		grid.add_child(cb_b)

		var cur_t := Catalog.normalize_turn_timer(int(game_options.get("turn_timer_sec", 35)))
		var tm_b := Button.new()
		tm_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tm_b.text = _tr("Turn Timer: No Limit", "Limit tahu: Bez limitu") if cur_t <= 0 else (_tr("Turn Timer: %ds", "Limit tahu: %d s") % cur_t)
		LialoTheme.apply_button(tm_b, LialoTheme.BORDER_BRONZE, true, 14, 6)
		tm_b.pressed.connect(func():
			var t_ord: Array[int] = [0, 35, 45, 60]
			var ti := (maxi(0, t_ord.find(cur_t)) + 1) % t_ord.size()
			game_options["turn_timer_sec"] = t_ord[ti]
			Catalog.save_options(game_options)
			_rebuild_welcome_setup_modal(false)
		)
		grid.add_child(tm_b)

		var cur_d := str(run_profile.get("campaign_difficulty", "traveler"))
		var diff_b := Button.new()
		diff_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var d_lbl := _tr("Difficulty: Traveler (×1.0)", "Obtížnost: Poutník (×1.0)")
		if cur_d == "classic":
			d_lbl = _tr("Difficulty: Strategist (×1.28)", "Obtížnost: Stratég (×1.28)")
		elif cur_d == "master":
			d_lbl = _tr("Difficulty: Master (×1.59)", "Obtížnost: Mistr (×1.59)")
		diff_b.text = d_lbl
		LialoTheme.apply_button(diff_b, LialoTheme.BORDER_BRONZE, true, 14, 6)
		diff_b.pressed.connect(func():
			var d_ord := ["traveler", "classic", "master"]
			var di := (maxi(0, d_ord.find(cur_d)) + 1) % d_ord.size()
			run_profile["campaign_difficulty"] = d_ord[di]
			Catalog.save_profile(run_profile)
			_update_campaign_card(selected_era_idx)
			_rebuild_welcome_setup_modal(false)
		)
		grid.add_child(diff_b)

		var vet_on := bool(game_options.get("veteran_unlock_all", false))
		var vet_b := Button.new()
		vet_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vet_b.text = _tr("Onboarding: Veteran (All Now)", "Onboarding: Veterán (Vše hned)") if vet_on else _tr("Onboarding: Paced", "Onboarding: Postupný")
		LialoTheme.apply_button(vet_b, LialoTheme.BORDER_BRONZE, true, 14, 6)
		vet_b.pressed.connect(func():
			game_options["veteran_unlock_all"] = not vet_on
			Catalog.save_options(game_options)
			_rebuild_welcome_setup_modal(false)
		)
		grid.add_child(vet_b)

	var btn_hb := HBoxContainer.new()
	btn_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hb.add_theme_constant_override("separation", 16)
	vb.add_child(btn_hb)

	var guide_btn := Button.new()
	guide_btn.text = _tr("← Back to Setup", "← Zpět na nastavení") if show_prsi_rules else _tr("How to Play Prší?", "Jak se hraje Prší?")
	guide_btn.custom_minimum_size = Vector2(220, 42)
	LialoTheme.apply_button(guide_btn, LialoTheme.BORDER_GOLD, true, 14, 8)
	guide_btn.pressed.connect(func():
		_rebuild_welcome_setup_modal(not show_prsi_rules)
	)
	btn_hb.add_child(guide_btn)

	var ok_btn := Button.new()
	ok_btn.text = _tr("Start Playing [SPACE]", "Začít hrát [SPACE]")
	ok_btn.custom_minimum_size = Vector2(240, 42)
	LialoTheme.apply_button(ok_btn, LialoTheme.BORDER_GOLD_BRIGHT, true, 15, 8)
	LialoIcons.apply_button_icon(ok_btn, "check", 16)
	ok_btn.pressed.connect(_dismiss_alpha_welcome_modal)
	btn_hb.add_child(ok_btn)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		_trigger_alpha_bug_report()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_alpha_welcome_layer) and _alpha_welcome_layer.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			_dismiss_alpha_welcome_modal()
			get_viewport().set_input_as_handled()
		return
	if Catalog.is_dev_tools_enabled():
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
			_play_sfx("ui_click")
			_open_dev_inspector()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
			_play_sfx("ui_click")
			_open_story_dev_tool()
			get_viewport().set_input_as_handled()
			return

	if current_screen == ScreenState.SPLASH:
		if event is InputEventMouseButton or event is InputEventKey:
			if event.pressed and is_instance_valid(splash_intro_node):
				if float(splash_intro_node.get("_time")) >= 0.45:
					splash_intro_node.call("skip_intro")
					get_viewport().set_input_as_handled()
				return
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
			if not splash_skipped:
				splash_skipped = true
				get_viewport().set_input_as_handled()
				_switch_to(ScreenState.MAIN_MENU)
		return

	if Catalog.is_dev_tools_enabled() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8 and current_screen == ScreenState.WORLD_3D:
		_play_sfx("ui_click")
		_apply_woodcut_mode(_next_visual_mode(woodcut_mode), true)
		return

	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if is_instance_valid(story_dev_tool) and story_dev_tool.visible:
			story_dev_tool.call("close_tool")
			get_viewport().set_input_as_handled()
			return
		if collection_detail_modal and collection_detail_modal.visible:
			_close_animated_modal(collection_detail_modal)
			get_viewport().set_input_as_handled()
			return
		if options_3d and options_3d.is_open():
			options_3d.close_3d()
			get_viewport().set_input_as_handled()
			return
		if deck_modal and deck_modal.visible:
			_close_animated_modal(deck_modal)
			get_viewport().set_input_as_handled()
			return
		if almanac_modal and almanac_modal.visible:
			_close_animated_modal(almanac_modal)
			get_viewport().set_input_as_handled()
			return

	if current_screen == ScreenState.WORLD_3D:
		if (map_guide_modal and map_guide_modal.visible) or (map_nav_modal and map_nav_modal.visible) or (shop_modal and shop_modal.visible) or (almanac_modal and almanac_modal.visible):
			if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
				_close_animated_modal(map_guide_modal)
				_close_animated_modal(map_nav_modal)
				_close_animated_modal(shop_modal)
				_close_animated_modal(almanac_modal)
				_maybe_launch_pending_deck_builder_tutorial()
			return
		# When GlobalWorldGlobe3D fronts WORLD_3D, skip legacy 3D atlas hit-testing/camera input
		if not (is_instance_valid(world_3d_root) and world_3d_root.visible):
			return
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				is_dragging_cam = event.pressed
			elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
				cam_zoom = clampf(cam_zoom - 0.08, 0.65, 1.45)
			elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				cam_zoom = clampf(cam_zoom + 0.08, 0.65, 1.45)
			elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				var hit_idx := _find_era_at_screen_pos(event.position)
				if hit_idx >= 0:
					_trigger_era_click_anim(hit_idx)
					if selected_era_idx == hit_idx:
						_enter_era_region_with_zoom(hit_idx)
					else:
						selected_era_idx = hit_idx
						_update_campaign_card(hit_idx)
						_show_campaign_card_briefly()
						var epos: Vector3 = ERAS_DATA[hit_idx]["pos"]
						cam_target_pos = Vector3(clampf(epos.x, -14.0, 14.0), 0.0, clampf(epos.z + 2.0, -12.0, 14.0))
		elif event is InputEventMouseMotion:
			if is_dragging_cam:
				cam_target_pos.x = clampf(cam_target_pos.x - event.relative.x * 0.045, -16.0, 16.0)
				cam_target_pos.z = clampf(cam_target_pos.z - event.relative.y * 0.045, -14.0, 16.0)
			else:
				hovered_era_idx = _find_era_at_screen_pos(event.position)
				if hovered_era_idx >= 0:
					_update_campaign_card(hovered_era_idx)
					_show_campaign_card_briefly()
				else:
					_update_campaign_card(selected_era_idx)

func _play_menu_entrance(full_epic: bool = true) -> void:
	for old_tw in _menu_entrance_tweens:
		if is_instance_valid(old_tw):
			old_tw.kill()
	_menu_entrance_tweens.clear()

	var all_chrome: Array[Control] = []
	for ctrl_cand in [title_logo_node, title_tagline_node, lobby_options_btn, lobby_quit_btn, lobby_legal_footer, lobby_alpha_lbl]:
		if is_instance_valid(ctrl_cand):
			all_chrome.append(ctrl_cand as Control)

	if UiMotion.is_reduced_motion():
		lobby_intro_active = false
		lobby_intro_time = 1.0
		if is_instance_valid(lobby_dark_veil):
			lobby_dark_veil.visible = false
		for ctrl in all_chrome:
			ctrl.modulate = Color.WHITE
			ctrl.scale = Vector2.ONE
			ctrl.rotation_degrees = 0.0
		for visual in menu_sign_visuals:
			if is_instance_valid(visual):
				visual.modulate = Color.WHITE
				visual.position = Vector2.ZERO
				visual.scale = Vector2.ONE
				visual.rotation_degrees = 0.0
		return

	lobby_intro_active = full_epic
	lobby_intro_time = 0.0
	lobby_intro_cards.clear()
	if full_epic:
		if is_instance_valid(lobby_sun_mat):
			lobby_sun_mat.set_shader_parameter("sun_prog", 0.0)
		if is_instance_valid(lobby_dark_veil):
			lobby_dark_veil.visible = true
			lobby_dark_veil.color.a = 1.0
	else:
		if is_instance_valid(lobby_dark_veil):
			lobby_dark_veil.visible = false

	if is_instance_valid(lobby_sun_canvas):
		lobby_sun_canvas.queue_redraw()

	var dly := 0.12 if full_epic else 0.02
	var dur := 0.48 if full_epic else 0.34

	# Unified synchronized entrance: ALL signs, title, tagline, and corner chrome appear together!
	for ctrl in all_chrome:
		ctrl.modulate = Color(1.0, 1.0, 1.0, 0.0)
		if ctrl == title_logo_node:
			if ctrl.size.x > 10.0 and ctrl.size.y > 10.0:
				ctrl.pivot_offset = ctrl.size * 0.5
			ctrl.scale = Vector2(0.94, 0.94)
			ctrl.rotation_degrees = 0.0
		var tw := ctrl.create_tween().set_parallel(true)
		tw.tween_property(ctrl, "modulate:a", 1.0, dur).set_delay(dly).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if ctrl == title_logo_node:
			tw.tween_property(ctrl, "scale", Vector2.ONE, dur).set_delay(dly).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_menu_entrance_tweens.append(tw)

	for visual in menu_sign_visuals:
		if not is_instance_valid(visual):
			continue
		if visual.size.x > 10.0 and visual.size.y > 10.0:
			visual.pivot_offset = visual.size * 0.5
		visual.modulate = Color(1.0, 1.0, 1.0, 0.0)
		visual.position = Vector2(0.0, 14.0)
		visual.scale = Vector2(0.94, 0.94)
		visual.rotation_degrees = 0.0
		var tw := visual.create_tween().set_parallel(true)
		tw.tween_property(visual, "modulate:a", 1.0, dur).set_delay(dly).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(visual, "position", Vector2.ZERO, dur).set_delay(dly).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(visual, "scale", Vector2.ONE, dur).set_delay(dly).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_menu_entrance_tweens.append(tw)

func _process(delta: float) -> void:
	if DisplayServer.get_name() != "headless" and not ("--script" in OS.get_cmdline_args()):
		var win := get_window()
		if win and win.has_focus() != window_focused:
			_on_window_focus_changed(win.has_focus())
	var t := Time.get_ticks_msec() * 0.001

	if music_enabled and active_bgm_key == "battle":
		if current_screen == ScreenState.MATCH_3D or (is_instance_valid(mp_entry) and is_instance_valid(mp_entry.get("_arena"))):
			_update_battle_music_mix(delta)

	if current_screen == ScreenState.SPLASH:
		# Defer heavy idle prewarming until MAIN_MENU so intro video decoding never drops frames.
		if not is_instance_valid(splash_intro_node):
			splash_time += delta
			if splash_time >= 5.3 and not splash_skipped:
				splash_skipped = true
				_switch_to(ScreenState.MAIN_MENU)

	elif current_screen == ScreenState.MAIN_MENU:
		if DisplayServer.get_name() != "headless" and not ("--script" in OS.get_cmdline_args()):
			_tick_idle_prewarm(delta)
		if is_instance_valid(mp_entry):
			var mpl: Variant = mp_entry.get("_lobby")
			if is_instance_valid(mpl) and (mpl as Object).has_signal("open_dev_inspector_requested") and not (mpl as Node).has_meta("_dev_sig_bound"):
				(mpl as Node).set_meta("_dev_sig_bound", true)
				(mpl as Object).connect("open_dev_inspector_requested", _open_dev_inspector)
		_update_lobby_card_animations(delta)
		var mp_lobby_vis := false
		if is_instance_valid(mp_entry):
			var mpl_node: Variant = mp_entry.get("_lobby")
			if is_instance_valid(mpl_node) and mpl_node is Control:
				mp_lobby_vis = (mpl_node as Control).visible
		var lobby_covered := (
			(is_instance_valid(options_3d) and options_3d.visible)
			or (is_instance_valid(deck_modal) and deck_modal.visible)
			or (is_instance_valid(_deck_wizard_modal) and _deck_wizard_modal.visible)
			or (is_instance_valid(almanac_modal) and almanac_modal.visible)
			or mp_lobby_vis
		)
		if not lobby_covered:
			_lobby_redraw_accum += delta
			if _lobby_redraw_accum >= 0.033:
				_lobby_redraw_accum = fmod(_lobby_redraw_accum, 0.033)
				if is_instance_valid(lobby_sun_canvas):
					lobby_sun_canvas.queue_redraw()
				if is_instance_valid(logo_aura_canvas):
					logo_aura_canvas.queue_redraw()
		var idle_blend := 1.0 if not lobby_intro_active else smoothstep(0.60, 1.05, lobby_intro_time)
		if is_instance_valid(title_logo_node) and idle_blend > 0.001:
			var bob := sin(t * 1.55) * 6.0 * idle_blend
			title_logo_node.rotation_degrees = sin(t * 0.85) * 1.35 * idle_blend
			var sc := 1.0 + sin(t * 1.9) * 0.025 * idle_blend
			title_logo_node.scale = Vector2(sc, sc)
			if not title_logo_node.has_meta("_cached_lt_init"):
				title_logo_node.set_meta("_cached_lt", title_logo_node.get_node_or_null("LogoTitle") as Control)
				title_logo_node.set_meta("_cached_ls", title_logo_node.get_node_or_null("LogoShadow") as Control)
				title_logo_node.set_meta("_cached_lt_init", true)
			var lt := title_logo_node.get_meta("_cached_lt") as Control if title_logo_node.has_meta("_cached_lt") else null
			var ls := title_logo_node.get_meta("_cached_ls") as Control if title_logo_node.has_meta("_cached_ls") else null
			if is_instance_valid(lt):
				lt.position = Vector2(0.0, bob)
				lt.self_modulate = Color(1.0 + sin(t * 2.2) * 0.05 * idle_blend, 1.0 + sin(t * 2.2) * 0.04 * idle_blend, 1.0)
			if is_instance_valid(ls):
				ls.position = Vector2(5.0, 10.0 + bob * 0.4)
		if idle_blend > 0.001:
			for visual in menu_sign_visuals:
				if not is_instance_valid(visual) or visual.get_meta("hovered", false):
					continue
				var phase: float = visual.get_meta("phase", 0.0)
				var target_rot := (sin(t * 1.35 + phase) * 1.1 + cos(t * 0.70 + phase) * 0.35) * idle_blend
				visual.rotation_degrees = lerpf(visual.rotation_degrees, target_rot, 5.0 * delta)

	elif current_screen == ScreenState.MATCH_3D:
		pass
	elif current_screen == ScreenState.WORLD_3D:
		if is_instance_valid(shop_modal) and shop_modal.visible and is_instance_valid(_shop_forge_bg_canvas):
			_shop_forge_bg_canvas.queue_redraw()
		for bi in range(era_story_badges.size()):
			var b := era_story_badges[bi]
			if is_instance_valid(b) and b.visible:
				b.position.y = 1.35 + sin(t * 2.6 + float(bi)) * 0.14
				b.rotation.y += delta * 1.4
		if is_instance_valid(map_btn_deck):
			if first_battle_tutorial_done and not Catalog.is_deck_builder_tutorial_done(run_profile):
				var dp := 1.0 + 0.06 * (0.5 + 0.5 * sin(t * 5.4))
				map_btn_deck.pivot_offset = map_btn_deck.size * 0.5
				map_btn_deck.scale = Vector2(dp, dp)
				map_btn_deck.modulate = Color(1.12, 1.06, 0.86)
			else:
				map_btn_deck.scale = Vector2.ONE
				map_btn_deck.modulate = Color.WHITE
		if map_open_active:
			map_open_time += delta
			if map_open_time >= 1.65:
				map_open_active = false
		if is_instance_valid(world_3d_root) and world_3d_root.visible and is_instance_valid(cam_pivot) and is_instance_valid(cam_3d):
			var dir := Vector3.ZERO
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
				dir.z -= 1.0
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				dir.z += 1.0
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
				dir.x -= 1.0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
				dir.x += 1.0
			if dir != Vector3.ZERO:
				cam_target_pos += dir.normalized() * 16.0 * delta
				cam_target_pos.x = clampf(cam_target_pos.x, -16.0, 16.0)
				cam_target_pos.z = clampf(cam_target_pos.z, -14.0, 16.0)

			cam_pivot.position = cam_pivot.position.lerp(cam_target_pos, 9.0 * delta)
			cam_3d.position = cam_3d.position.lerp(Vector3(0.0, 21.0 * cam_zoom, 12.5 * cam_zoom), 8.0 * delta)

			if compass_needle_ctrl:
				var pan_bias := cam_pivot.position.x * 1.8 - cam_pivot.position.z * 1.2
				var spin_left := (1.0 - ease(clampf((map_open_time - 0.12) / 0.72, 0.0, 1.0), 0.35)) if map_open_active else 0.0
				compass_needle_ctrl.rotation_degrees = pan_bias + sin(t * 0.9) * 28.0 + sin(t * 2.4) * 6.0 - spin_left * 340.0
		for i in range(era_medallions.size()):
			var med := era_medallions[i]
			if is_instance_valid(med):
				var by: float = med.get_meta("base_y", 4.05)
				var boost := 0.50 if (i == hovered_era_idx or i == selected_era_idx) else 0.0
				var med_swoop := (1.0 - ease(clampf((map_open_time - (0.14 + float(i) * 0.075)) / 0.45, 0.0, 1.0), 0.35)) if map_open_active else 0.0
				med.position.y = by + boost + med_swoop * 3.4 + sin(t * 2.1 + float(i) * 1.1) * 0.22
		for i in range(era_beacon_lights.size()):
			var bl := era_beacon_lights[i]
			if is_instance_valid(bl):
				if not map_open_active or map_open_time >= 0.75:
					var active_hi := (i == hovered_era_idx or i == selected_era_idx)
					var base_e := 1.35 if active_hi else 0.65
					bl.light_energy = base_e + sin(t * 4.4 + float(i) * 1.9) * 0.16 + cos(t * 7.8 + float(i)) * 0.08
		for ms in map_mist_sheets:
			var sn: MeshInstance3D = ms.get("node")
			if is_instance_valid(sn):
				var mbp: Vector3 = ms.get("base", Vector3.ZERO)
				var mph: float = float(ms.get("phase", 0.0))
				var mspd: float = float(ms.get("spd", 0.2))
				sn.position = mbp + Vector3(sin(t * mspd + mph) * 1.35, sin(t * 0.6 + mph) * 0.08, cos(t * mspd * 0.8 + mph) * 0.95)
		if is_instance_valid(book_folio_fx):
			book_folio_fx.queue_redraw()
		for tree in map_tree_nodes:
			if is_instance_valid(tree):
				var tp: float = tree.get_meta("sway_phase", 0.0)
				tree.rotation_degrees.z = sin(t * 1.7 + tp) * 2.2
		for cld in map_cloud_nodes:
			if is_instance_valid(cld):
				var bp: Vector3 = cld.get_meta("base_pos", Vector3.ZERO)
				var cph: float = cld.get_meta("phase", 0.0)
				var cspd: float = cld.get_meta("drift_spd", 0.4)
				cld.position = bp + Vector3(sin(t * 0.22 * cspd + cph) * 1.6, cos(t * 0.45 + cph) * 0.22, sin(t * 0.18 + cph) * 1.1)

		# Animácia prúdiacej vody v rieke cez batched MultiMeshInstance3D (pod mostami mizne, v prúde sa trbliece!)
		if is_instance_valid(world_3d_root) and world_3d_root.visible:
			var aqua_mm := world_3d_root.get_meta("river_aqua_mm", null) as MultiMesh
			var glint_mm := world_3d_root.get_meta("river_glint_mm", null) as MultiMesh
			for rp in map_river_ripples:
				var v := fmod(float(rp["v"]) + float(rp["spd"]) * delta, 0.98)
				if v < 0.02:
					v = 0.02
				rp["v"] = v
				var slot_idx := int(rp.get("slot", -1))
				var mm_target := glint_mm if bool(rp.get("is_glint", false)) else aqua_mm
				if mm_target == null or slot_idx < 0:
					continue
				var under_bridge := (v > 0.23 and v < 0.305) or (v > 0.65 and v < 0.725)
				if under_bridge:
					mm_target.set_instance_transform(slot_idx, Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0.0, -50.0, 0.0)))
					continue
				var p0 := _river_point(v)
				var p1 := _river_point(minf(0.99, v + 0.02))
				var tangent := (p1 - p0).normalized()
				var normal := Vector3(-tangent.z, 0.0, tangent.x)
				var sway := sin(t * 2.2 + float(rp["phase"])) * 0.12
				var pos := p0 + normal * (float(rp["lane"]) * 0.44 + sway)
				var yaw := atan2(tangent.x, tangent.z)
				var bs: Vector3 = rp.get("base_scale", Vector3.ONE)
				var pulse := 0.82 + 0.26 * sin(t * 3.4 + float(rp["phase"]))
				var sc := Vector3(bs.x * pulse, bs.y, bs.z * (0.9 + 0.2 * pulse))
				var basis := Basis.from_euler(Vector3(0.0, yaw, 0.0)).scaled(sc)
				mm_target.set_instance_transform(slot_idx, Transform3D(basis, pos))

		# Pasúce a pobehujúce ovečky na lúkach mapy
		for sh in map_sheep_actors:
			var sn: Node3D = sh.get("node")
			var hd: Node3D = sh.get("head")
			var lgs: Array = sh.get("legs", [])
			if not is_instance_valid(sn):
				continue
			var sph := t * float(sh["spd"]) + float(sh["phase"])
			var graze_cyc := sin(sph * 0.45)
			var move_t := sph if graze_cyc > -0.25 else (sph - 0.1)
			var rad: float = float(sh["radius"])
			var home: Vector3 = sh["home"]
			var nx := home.x + cos(sph) * rad
			var nz := home.z + sin(sph * 0.85) * rad * 0.75
			var dx := -sin(sph) * rad
			var dz := cos(sph * 0.85) * rad * 0.75 * 0.85
			var trotting := graze_cyc > -0.15
			sn.position = Vector3(nx, absf(sin(t * 7.5 + float(sh["phase"]))) * (0.045 if trotting else 0.0), nz)
			if Vector2(dx, dz).length() > 0.01:
				sn.rotation.y = atan2(dx, dz)
			if is_instance_valid(hd):
				hd.rotation_degrees.x = 34.0 if not trotting else sin(t * 4.0) * 5.0
			for li in range(lgs.size()):
				var lg: MeshInstance3D = lgs[li]
				if is_instance_valid(lg):
					var sgn := 1.0 if (li % 2 == 0) else -1.0
					lg.rotation_degrees.x = sin(t * 9.0 + float(sh["phase"])) * 24.0 * sgn if trotting else 0.0


func _ensure_rewards_modal() -> CampaignRewardsModal:
	if not is_instance_valid(_rewards_modal):
		_rewards_modal = CampaignRewardsModalScript.new()
		_rewards_modal.reward_claimed.connect(func(_prof: Dictionary):
			_refresh_map_roguelite_hud()
			if _pending_field_camp:
				_pending_field_camp = false
				var lang := str(game_options.get("language", "cs"))
				_rewards_modal.open_field_camp(run_profile, active_region_era_id, lang)
		)
		_rewards_modal.camp_finished.connect(func(_prof: Dictionary):
			_refresh_map_roguelite_hud()
		)
		_rewards_modal.seal_selected.connect(func(_lvl: int):
			_refresh_map_roguelite_hud()
		)
		_rewards_modal.endless_requested.connect(func():
			endless_mode_selected = true
			_launch_era_battle(0, false, 0)
		)
		add_child(_rewards_modal)
	return _rewards_modal


func open_match_summary_modal(won: bool, details: Dictionary) -> void:
	var lang := str(game_options.get("language", "cs"))
	if not is_instance_valid(_match_summary_overlay):
		_match_summary_overlay = BattleInspectorOverlayScript.new()
		_match_summary_overlay.retry_requested.connect(func():
			_play_sfx("ui_click")
			_launch_era_battle(_last_battle_era_idx, false, _last_battle_stage_idx)
		)
		_match_summary_overlay.edit_deck_requested.connect(func():
			_play_sfx("ui_click")
			_open_deck_wizard_modal(false)
		)
		_match_summary_overlay.continue_requested.connect(func():
			_play_sfx("ui_click")
			if _pending_act_vi_epilogue:
				_pending_act_vi_epilogue = false
				_open_act_vi_epilogue_modal(lang)
				return
			if _pending_victory_draft:
				_pending_victory_draft = false
				var rm := _ensure_rewards_modal()
				rm.open_draft_rewards(run_profile, str(details.get("era_id", "antika")), int(details.get("stage_idx", 0)), lang)
			elif _pending_field_camp:
				_pending_field_camp = false
				var rm2 := _ensure_rewards_modal()
				rm2.open_field_camp(run_profile, str(details.get("era_id", "antika")), lang)
		)
		add_child(_match_summary_overlay)
	_match_summary_overlay.show_match_summary(won, details, lang)


func _open_act_vi_epilogue_modal(lang: String) -> void:
	if not is_instance_valid(_act_vi_epilogue_modal):
		_act_vi_epilogue_modal = ActViEpilogueModalScript.new()
		_act_vi_epilogue_modal.epilogue_resolved.connect(func(_cid: String, ending_id: String):
			_play_sfx("ui_click")
			var comic_id := "COMIC_EPILOGUE_THRONE" if ending_id == "ending_throne" else "COMIC_EPILOGUE_FINALE"
			if is_instance_valid(comic_player):
				comic_player.play_scene(comic_id, str(game_options.get("language", "cs")), true, false, false)
			_populate_menu_signs()
		)
		add_child(_act_vi_epilogue_modal)
	_act_vi_epilogue_modal.open_epilogue(run_profile, lang)


func open_seals_ascension_modal() -> void:
	var lang := str(game_options.get("language", "cs"))
	_ensure_rewards_modal().open_seals_ascension(run_profile, lang)


func try_resume_mid_battle() -> bool:
	var snap := BattleRulesEngineScript.load_mid_battle()
	if snap.is_empty():
		return false
	var e_id := str(snap.get("era_id", "antika"))
	var found_idx := _find_era_data_idx(e_id)
	var found_era: Dictionary = ERAS_DATA[found_idx if found_idx >= 0 else 0]
	var bt := _ensure_battle_3d()
	if is_instance_valid(bt):
		bt.resume_mid_battle_snapshot(snap, found_era, PLAYER_DECKS[selected_deck_idx], run_profile)
		_switch_to(ScreenState.MATCH_3D)
		return true
	return false


func _exit_tree() -> void:
	if is_instance_valid(_bgm_fade_tw) and _bgm_fade_tw.is_valid():
		_bgm_fade_tw.kill()
	for p in [bgm_player, power_bgm_player, amb_player, splash_sfx_player]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for k in battle_bgm_players.keys():
		var bp: AudioStreamPlayer = battle_bgm_players[k] as AudioStreamPlayer
		if is_instance_valid(bp):
			bp.stop()
			bp.stream = null
	for sp in sfx_pool:
		if is_instance_valid(sp):
			sp.stop()
			sp.stream = null
	bgm_cache.clear()
	sfx_cache.clear()
	_bgm_paths.clear()
	_sfx_paths.clear()
	_sfx_aliases.clear()
	_sfx_missing.clear()
	card_face_cache.clear()
	Toon.clear_caches()
	LialoIcons.clear_cache()
	LialoTheme.clear_cache()
	MpAnimFx.clear_static_caches()
	BlenderVfxAnimator.clear_static_caches()
	CinematicDirector.clear_static_caches()
	load("res://scripts/fx_lib.gd").clear_static_caches()
	load("res://scripts/sword_card_animator.gd").clear_static_caches()
