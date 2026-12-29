class_name CharacterRig3D
extends RefCounted

## LIALO Wave E3 — True-3D Woodcut & Gouache Character Rig, Variant Profile & Material Controller.
## Renders Magister Theodoric and all 15 campaign opponents/bosses as genuine sculpted 3D meshes
## clad in object-space triplanar woodcut crosshatching, warm painterly gouache palettes,
## bold calligraphic ink outlines, signature Tier accessories / Boss regalia, and live shader FX.

const WOODCUT_SHADER := preload("res://shaders/character_3d_woodcut_gouache.gdshader")
const OUTLINE_SHADER := preload("res://shaders/handdrawn_outline_3d.gdshader")
const WISP_SHADER := preload("res://shaders/relic_ribbon_wisp.gdshader")
const Toon := preload("res://scripts/toon_style.gd")
const Presenter := preload("res://scripts/presentation/character_presenter.gd")
const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")

const TEX_SKIN := "res://assets/textures/characters_3d/char_skin_gouache_ink.png"
const TEX_CLOTH := "res://assets/textures/characters_3d/char_cloth_woodcut_ink.png"
const TEX_STEEL := "res://assets/textures/characters_3d/char_steel_woodcut_ink.png"
const TEX_GOLD := "res://assets/textures/characters_3d/char_gold_woodcut_ink.png"
const TEX_CLOAK := "res://assets/textures/characters_3d/char_cloak_soot_ink.png"
const TEX_BONE := "res://assets/textures/characters_3d/char_bone_woodcut_ink.png"

const CHARACTER_3D_PROFILES := {
	"theodoric": {
		"skin": Color(0.76, 0.72, 0.62),
		"cloth": Color(0.20, 0.22, 0.26),
		"secondary": Color(0.28, 0.32, 0.36),
		"metal": Color(0.46, 0.50, 0.54),
		"gold": Color(0.84, 0.66, 0.30),
		"hair": Color(0.20, 0.18, 0.16),
		"eye": Color(0.34, 0.96, 1.0),
		"rim": Color(0.28, 0.88, 0.96),
		"scale": 1.15,
		"y_off": -0.14,
	},
	# --- ERA 0: PRAVEK UKRAINE (UPPER PALEOLITHIC) ---
	"prv_steppe_scout": {
		"model_glb": "res://assets/models/opponents/prv_steppe_scout.glb",
		"preserve_pbr_textures": true,
		"skin": Color(0.80, 0.62, 0.48),
		"cloth": Color(0.44, 0.32, 0.22),
		"secondary": Color(0.62, 0.50, 0.36),
		"metal": Color(0.46, 0.44, 0.40),
		"gold": Color(0.82, 0.74, 0.58),
		"hair": Color(0.18, 0.13, 0.10),
		"eye": Color(0.92, 0.76, 0.42),
		"rim": Color(0.90, 0.72, 0.44),
		"scale": 1.16,
		"y_off": 0.03,
	},
	"prv_young_spear_bearer": {
		"model_glb": "res://assets/models/opponents/prv_young_spear_bearer.glb",
		"preserve_pbr_textures": true,
		"skin": Color(0.84, 0.67, 0.54),
		"cloth": Color(0.52, 0.38, 0.24),
		"secondary": Color(0.36, 0.28, 0.20),
		"metal": Color(0.50, 0.46, 0.42),
		"gold": Color(0.84, 0.76, 0.60),
		"hair": Color(0.28, 0.18, 0.12),
		"eye": Color(0.86, 0.78, 0.46),
		"rim": Color(0.92, 0.68, 0.36),
		"scale": 1.14,
		"y_off": 0.03,
	},
	"prv_elder_bone_carver": {
		"model_glb": "res://assets/models/opponents/prv_elder_bone_carver.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.76, 0.60, 0.48),
		"cloth": Color(0.36, 0.26, 0.20),
		"secondary": Color(0.84, 0.78, 0.64),
		"metal": Color(0.56, 0.52, 0.46),
		"gold": Color(0.90, 0.82, 0.64),
		"hair": Color(0.68, 0.66, 0.62),
		"eye": Color(1.0, 0.78, 0.34),
		"rim": Color(0.96, 0.74, 0.36),
		"scale": 1.24,
		"y_off": 0.04,
	},
	# --- ERA I: ANTIKA ---
	"antika_khaemwaset": {
		"model_glb": "res://assets/models/opponents/opp_antika.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.82, 0.62, 0.46),
		"cloth": Color(0.84, 0.74, 0.54),
		"secondary": Color(0.68, 0.44, 0.24),
		"metal": Color(0.76, 0.56, 0.34),
		"gold": Color(0.88, 0.68, 0.28),
		"hair": Color(0.16, 0.13, 0.11),
		"eye": Color(1.0, 0.78, 0.32),
		"rim": Color(0.96, 0.72, 0.28),
		"scale": 1.14,
		"y_off": 0.03,
		"accessory_glb": "res://assets/models/opponents/variants/var_antika_khopesh_crest.glb",
		"accessory_pivot": "TorsoPivot",
		"accessory_pos": Vector3(0.0, 0.0, 0.0),
		"accessory_rot": Vector3.ZERO,
		"accessory_scale": 1.0,
	},
	"antika_amenhotep": {
		"model_glb": "res://assets/models/opponents/opp_antika.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.84, 0.66, 0.48),
		"cloth": Color(0.28, 0.40, 0.68),
		"secondary": Color(0.88, 0.80, 0.62),
		"metal": Color(0.74, 0.66, 0.48),
		"gold": Color(0.94, 0.76, 0.28),
		"hair": Color(0.16, 0.14, 0.12),
		"eye": Color(1.0, 0.82, 0.34),
		"rim": Color(0.56, 0.78, 1.0),
		"scale": 1.20,
		"y_off": 0.04,
		"accessory_glb": "res://assets/models/opponents/variants/var_antika_vizier_mitre.glb",
		"accessory_pivot": "HeadPivot",
		"accessory_pos": Vector3(0.0, 0.0, 0.0),
		"accessory_rot": Vector3.ZERO,
		"accessory_scale": 1.0,
	},
	"antika_hypatia": {
		"model_glb": "res://assets/models/opponents/antika_hypatia.glb",
		"preserve_pbr_textures": true,
		"pbr_albedo_tint": Color(0.68, 0.64, 0.58),
		"pbr_roughness_min": 0.86,
		"has_own_boss_regalia": true,
		"skin": Color(0.88, 0.72, 0.58),
		"cloth": Color(0.90, 0.86, 0.74),
		"secondary": Color(0.22, 0.58, 0.64),
		"metal": Color(0.82, 0.70, 0.36),
		"gold": Color(0.98, 0.84, 0.34),
		"hair": Color(0.24, 0.16, 0.12),
		"eye": Color(0.42, 0.94, 1.0),
		"rim": Color(0.38, 0.90, 0.96),
		"scale": 1.18,
		"y_off": 0.04,
	},
	"antika_ramesses": {
		"model_glb": "res://assets/models/opponents/opp_antika.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.84, 0.62, 0.44),
		"cloth": Color(0.78, 0.26, 0.18),
		"secondary": Color(0.24, 0.38, 0.66),
		"metal": Color(0.86, 0.68, 0.34),
		"gold": Color(0.98, 0.80, 0.28),
		"hair": Color(0.14, 0.11, 0.09),
		"eye": Color(1.0, 0.84, 0.28),
		"rim": Color(1.0, 0.78, 0.28),
		"scale": 1.26,
		"y_off": 0.05,
	},
	# --- ERA II: RIM ---
	"rim_flavius": {
		"model_glb": "res://assets/models/opponents/rim_centurion.glb",
		"preserve_pbr_textures": true,
		"skin": Color(0.84, 0.66, 0.52),
		"cloth": Color(0.46, 0.16, 0.46),
		"secondary": Color(0.84, 0.72, 0.42),
		"metal": Color(0.78, 0.68, 0.42),
		"gold": Color(0.96, 0.78, 0.26),
		"hair": Color(0.22, 0.18, 0.14),
		"eye": Color(1.0, 0.80, 0.36),
		"rim": Color(0.84, 0.52, 0.96),
		"scale": 1.18,
		"y_off": 0.04,
	},
	"rim_crixus": {
		"model_glb": "res://assets/models/opponents/rim_centurion.glb",
		"preserve_pbr_textures": true,
		"skin": Color(0.82, 0.64, 0.50),
		"cloth": Color(0.52, 0.24, 0.18),
		"secondary": Color(0.46, 0.34, 0.24),
		"metal": Color(0.68, 0.62, 0.56),
		"gold": Color(0.84, 0.64, 0.28),
		"hair": Color(0.20, 0.14, 0.10),
		"eye": Color(1.0, 0.68, 0.32),
		"rim": Color(0.96, 0.56, 0.28),
		"scale": 1.17,
		"y_off": 0.04,
	},
	"rim_cassius": {
		"model_glb": "res://assets/models/opponents/rim_centurion.glb",
		"preserve_pbr_textures": true,
		"skin": Color(0.88, 0.72, 0.58),
		"cloth": Color(0.54, 0.22, 0.44),
		"secondary": Color(0.90, 0.86, 0.78),
		"metal": Color(0.76, 0.74, 0.70),
		"gold": Color(0.95, 0.78, 0.30),
		"hair": Color(0.24, 0.19, 0.16),
		"eye": Color(1.0, 0.78, 0.38),
		"rim": Color(0.90, 0.56, 0.84),
		"scale": 1.20,
		"y_off": 0.04,
	},
	"rim_caesar": {
		"model_glb": "res://assets/models/opponents/rim_caesar.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.90, 0.74, 0.60),
		"cloth": Color(0.76, 0.18, 0.18),
		"secondary": Color(0.90, 0.84, 0.72),
		"metal": Color(0.80, 0.76, 0.70),
		"gold": Color(0.98, 0.80, 0.28),
		"hair": Color(0.26, 0.22, 0.18),
		"eye": Color(1.0, 0.82, 0.32),
		"rim": Color(1.0, 0.58, 0.28),
		"scale": 1.24,
		"y_off": 0.05,
	},
	# --- ERA III: STREDOVEK ---
	"stredovek_bohus": {
		"model_glb": "res://assets/models/opponents/stredovek_bohus.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.86, 0.68, 0.54),
		"cloth": Color(0.32, 0.48, 0.28),
		"secondary": Color(0.54, 0.36, 0.22),
		"metal": Color(0.62, 0.65, 0.68),
		"gold": Color(0.84, 0.66, 0.30),
		"hair": Color(0.32, 0.22, 0.14),
		"eye": Color(1.0, 0.76, 0.36),
		"rim": Color(0.72, 0.86, 0.46),
		"scale": 1.18,
		"y_off": 0.04,
	},
	"stredovek_enrico": {
		"model_glb": "res://assets/models/opponents/stredovek_bohus.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.88, 0.72, 0.60),
		"cloth": Color(0.62, 0.14, 0.22),
		"secondary": Color(0.18, 0.46, 0.52),
		"metal": Color(0.82, 0.72, 0.34),
		"gold": Color(0.98, 0.82, 0.30),
		"hair": Color(0.20, 0.16, 0.14),
		"eye": Color(0.44, 0.92, 0.88),
		"rim": Color(0.96, 0.72, 0.32),
		"scale": 1.18,
		"y_off": 0.04,
	},
	"stredovek_jindrich": {
		"model_glb": "res://assets/models/opponents/stredovek_bohus.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.88, 0.70, 0.56),
		"cloth": Color(0.66, 0.22, 0.22),
		"secondary": Color(0.88, 0.82, 0.72),
		"metal": Color(0.72, 0.76, 0.82),
		"gold": Color(0.94, 0.76, 0.28),
		"hair": Color(0.28, 0.18, 0.12),
		"eye": Color(1.0, 0.80, 0.34),
		"rim": Color(0.98, 0.64, 0.32),
		"scale": 1.20,
		"y_off": 0.04,
	},
	"stredovek_karel": {
		"model_glb": "res://assets/models/opponents/stredovek_karel.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.90, 0.74, 0.60),
		"cloth": Color(0.68, 0.16, 0.20),
		"secondary": Color(0.92, 0.88, 0.78),
		"metal": Color(0.76, 0.78, 0.82),
		"gold": Color(0.98, 0.80, 0.28),
		"hair": Color(0.26, 0.18, 0.12),
		"eye": Color(1.0, 0.82, 0.32),
		"rim": Color(1.0, 0.76, 0.32),
		"scale": 1.26,
		"y_off": 0.05,
	},
	# --- ERA IV: OBJAVY (PIRATI) ---
	"objavy_calico": {
		"model_glb": "res://assets/models/opponents/objavy_anne_bonny.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.82, 0.62, 0.48),
		"cloth": Color(0.26, 0.44, 0.46),
		"secondary": Color(0.72, 0.24, 0.20),
		"metal": Color(0.64, 0.66, 0.70),
		"gold": Color(0.88, 0.68, 0.28),
		"hair": Color(0.18, 0.13, 0.10),
		"eye": Color(0.96, 0.78, 0.34),
		"rim": Color(0.42, 0.88, 0.84),
		"scale": 1.18,
		"y_off": 0.04,
	},
	"objavy_bartholomew": {
		"model_glb": "res://assets/models/opponents/objavy_anne_bonny.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.84, 0.66, 0.52),
		"cloth": Color(0.22, 0.30, 0.52),
		"secondary": Color(0.88, 0.80, 0.66),
		"metal": Color(0.68, 0.72, 0.76),
		"gold": Color(0.94, 0.76, 0.28),
		"hair": Color(0.20, 0.14, 0.10),
		"eye": Color(1.0, 0.80, 0.36),
		"rim": Color(0.54, 0.80, 1.0),
		"scale": 1.20,
		"y_off": 0.04,
	},
	"objavy_norrington": {
		"model_glb": "res://assets/models/opponents/objavy_anne_bonny.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.90, 0.76, 0.66),
		"cloth": Color(0.14, 0.22, 0.44),
		"secondary": Color(0.94, 0.92, 0.86),
		"metal": Color(0.78, 0.80, 0.84),
		"gold": Color(0.98, 0.82, 0.28),
		"hair": Color(0.86, 0.84, 0.80),
		"eye": Color(0.52, 0.86, 1.0),
		"rim": Color(0.46, 0.76, 1.0),
		"scale": 1.21,
		"y_off": 0.04,
	},
	"objavy_anne_bonny": {
		"model_glb": "res://assets/models/opponents/objavy_anne_bonny.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.90, 0.72, 0.60),
		"cloth": Color(0.72, 0.18, 0.22),
		"secondary": Color(0.28, 0.26, 0.30),
		"metal": Color(0.70, 0.74, 0.78),
		"gold": Color(0.96, 0.78, 0.28),
		"hair": Color(0.62, 0.22, 0.12),
		"eye": Color(0.46, 0.96, 0.64),
		"rim": Color(0.98, 0.54, 0.32),
		"scale": 1.24,
		"y_off": 0.05,
	},
	# --- ERA V: PROHIBICIA ---
	"prohibicia_nitti": {
		"model_glb": "res://assets/models/opponents/prohibicia_capone.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.84, 0.70, 0.58),
		"cloth": Color(0.32, 0.34, 0.30),
		"secondary": Color(0.24, 0.22, 0.24),
		"metal": Color(0.56, 0.58, 0.62),
		"gold": Color(0.86, 0.68, 0.30),
		"hair": Color(0.16, 0.14, 0.12),
		"eye": Color(0.96, 0.78, 0.38),
		"rim": Color(0.82, 0.76, 0.58),
		"scale": 1.18,
		"y_off": 0.04,
	},
	"prohibicia_guzik": {
		"model_glb": "res://assets/models/opponents/prohibicia_capone.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.86, 0.72, 0.58),
		"cloth": Color(0.46, 0.26, 0.26),
		"secondary": Color(0.86, 0.80, 0.70),
		"metal": Color(0.64, 0.66, 0.70),
		"gold": Color(0.96, 0.78, 0.28),
		"hair": Color(0.22, 0.18, 0.16),
		"eye": Color(1.0, 0.82, 0.36),
		"rim": Color(0.98, 0.76, 0.36),
		"scale": 1.20,
		"y_off": 0.04,
	},
	"prohibicia_warden": {
		"model_glb": "res://assets/models/opponents/prohibicia_capone.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.82, 0.68, 0.56),
		"cloth": Color(0.20, 0.23, 0.28),
		"secondary": Color(0.42, 0.46, 0.52),
		"metal": Color(0.72, 0.76, 0.82),
		"gold": Color(0.86, 0.74, 0.36),
		"hair": Color(0.44, 0.44, 0.46),
		"eye": Color(0.56, 0.88, 1.0),
		"rim": Color(0.54, 0.78, 0.96),
		"scale": 1.21,
		"y_off": 0.04,
	},
	"prohibicia_capone": {
		"model_glb": "res://assets/models/opponents/prohibicia_capone.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.86, 0.68, 0.56),
		"cloth": Color(0.26, 0.26, 0.30),
		"secondary": Color(0.88, 0.84, 0.76),
		"metal": Color(0.66, 0.68, 0.72),
		"gold": Color(0.98, 0.80, 0.28),
		"hair": Color(0.14, 0.12, 0.11),
		"eye": Color(1.0, 0.74, 0.28),
		"rim": Color(0.98, 0.68, 0.32),
		"scale": 1.26,
		"y_off": 0.05,
	},
	# --- v0.4.2 BESPOKE EXPANSION CHARACTERS ---
	"exp_barnabas": {
		"skin": Color(0.88, 0.70, 0.56), "cloth": Color(0.68, 0.18, 0.18), "secondary": Color(0.88, 0.64, 0.22),
		"metal": Color(0.84, 0.68, 0.28), "gold": Color(0.98, 0.82, 0.26), "hair": Color(0.28, 0.20, 0.14),
		"eye": Color(1.0, 0.82, 0.32), "rim": Color(0.98, 0.76, 0.30), "scale": 1.22, "y_off": 0.04,
	},
	"exp_vaelen": {
		"model_glb": "res://assets/models/opponents/opp_antika.glb",
		"skin": Color(0.82, 0.74, 0.66), "cloth": Color(0.22, 0.26, 0.30), "secondary": Color(0.16, 0.16, 0.18),
		"metal": Color(0.76, 0.64, 0.34), "gold": Color(0.92, 0.74, 0.28), "hair": Color(0.22, 0.22, 0.24),
		"eye": Color(1.0, 0.78, 0.28), "rim": Color(0.94, 0.74, 0.34), "scale": 1.19, "y_off": 0.04,
	},
	"exp_ptolemos": {
		"model_glb": "res://assets/models/opponents/opp_antika.glb",
		"skin": Color(0.84, 0.64, 0.46), "cloth": Color(0.90, 0.84, 0.68), "secondary": Color(0.18, 0.34, 0.64),
		"metal": Color(0.82, 0.68, 0.32), "gold": Color(0.96, 0.78, 0.28), "hair": Color(0.14, 0.12, 0.10),
		"eye": Color(1.0, 0.82, 0.38), "rim": Color(0.96, 0.74, 0.30), "scale": 1.16, "y_off": 0.03,
	},
	# --- ERA: VIKINGS (NORTH SEA & FJORDS) ---
	"vikings_bjorn": {
		"model_glb": "res://assets/models/opponents/vikings_bjorn.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.88, 0.74, 0.62), "cloth": Color(0.16, 0.26, 0.36), "secondary": Color(0.46, 0.38, 0.30),
		"metal": Color(0.68, 0.74, 0.80), "gold": Color(0.82, 0.68, 0.36), "hair": Color(0.62, 0.42, 0.22),
		"eye": Color(0.54, 0.86, 1.0), "rim": Color(0.48, 0.84, 1.0), "scale": 1.18, "y_off": 0.04,
	},
	"vikings_skald_erik": {
		"model_glb": "res://assets/models/opponents/vikings_skald_erik.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.88, 0.72, 0.58), "cloth": Color(0.48, 0.18, 0.20), "secondary": Color(0.32, 0.30, 0.34),
		"metal": Color(0.72, 0.74, 0.78), "gold": Color(0.94, 0.78, 0.32), "hair": Color(0.58, 0.28, 0.16),
		"eye": Color(0.96, 0.82, 0.42), "rim": Color(0.92, 0.68, 0.36), "scale": 1.17, "y_off": 0.04,
	},
	"vikings_ulf_berserker": {
		"model_glb": "res://assets/models/opponents/vikings_ulf_berserker.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.84, 0.68, 0.54), "cloth": Color(0.24, 0.22, 0.22), "secondary": Color(0.42, 0.28, 0.18),
		"metal": Color(0.56, 0.60, 0.66), "gold": Color(0.84, 0.66, 0.30), "hair": Color(0.22, 0.16, 0.12),
		"eye": Color(1.0, 0.62, 0.28), "rim": Color(0.96, 0.52, 0.28), "scale": 1.24, "y_off": 0.05,
	},
	"vikings_astrid_jarl": {
		"model_glb": "res://assets/models/opponents/vikings_astrid_jarl.glb",
		"preserve_pbr_textures": true,
		"pbr_albedo_tint": Color(0.68, 0.62, 0.56),
		"pbr_roughness_min": 0.84,
		"has_own_boss_regalia": true,
		"skin": Color(0.92, 0.78, 0.68), "cloth": Color(0.14, 0.30, 0.46), "secondary": Color(0.74, 0.78, 0.84),
		"metal": Color(0.80, 0.86, 0.92), "gold": Color(0.98, 0.82, 0.32), "hair": Color(0.78, 0.62, 0.34),
		"eye": Color(0.48, 0.92, 1.0), "rim": Color(0.46, 0.90, 1.0), "scale": 1.26, "y_off": 0.05,
	},
	"exp_unnamed_scribe": {
		"skin": Color(0.76, 0.70, 0.62), "cloth": Color(0.16, 0.18, 0.24), "secondary": Color(0.80, 0.72, 0.54),
		"metal": Color(0.86, 0.70, 0.28), "gold": Color(1.0, 0.84, 0.30), "hair": Color(0.12, 0.12, 0.14),
		"eye": Color(1.0, 0.80, 0.28), "rim": Color(1.0, 0.80, 0.28), "scale": 1.24, "y_off": 0.04,
	},
	"exp_vexillus": {
		"model_glb": "res://assets/models/opponents/rim_centurion.glb",
		"preserve_pbr_textures": true,
		"skin": Color(0.86, 0.70, 0.56), "cloth": Color(0.46, 0.14, 0.42), "secondary": Color(0.92, 0.88, 0.76),
		"metal": Color(0.78, 0.68, 0.38), "gold": Color(0.96, 0.78, 0.28), "hair": Color(0.42, 0.40, 0.38),
		"eye": Color(1.0, 0.76, 0.34), "rim": Color(0.88, 0.50, 0.94), "scale": 1.20, "y_off": 0.04,
	},
	"exp_zdislava": {
		"skin": Color(0.90, 0.76, 0.66), "cloth": Color(0.14, 0.42, 0.28), "secondary": Color(0.92, 0.90, 0.84),
		"metal": Color(0.78, 0.80, 0.84), "gold": Color(0.96, 0.82, 0.34), "hair": Color(0.24, 0.18, 0.14),
		"eye": Color(0.48, 0.94, 0.76), "rim": Color(0.46, 0.90, 0.72), "scale": 1.18, "y_off": 0.04,
	},
	"exp_barnacle_bob": {
		"skin": Color(0.82, 0.64, 0.50), "cloth": Color(0.16, 0.26, 0.44), "secondary": Color(0.76, 0.58, 0.28),
		"metal": Color(0.74, 0.62, 0.30), "gold": Color(0.92, 0.74, 0.28), "hair": Color(0.58, 0.58, 0.56),
		"eye": Color(0.96, 0.80, 0.38), "rim": Color(0.44, 0.86, 0.84), "scale": 1.19, "y_off": 0.04,
	},
	"exp_tommy_twohats": {
		"skin": Color(0.88, 0.74, 0.62), "cloth": Color(0.22, 0.24, 0.28), "secondary": Color(0.64, 0.16, 0.18),
		"metal": Color(0.72, 0.74, 0.78), "gold": Color(0.96, 0.78, 0.30), "hair": Color(0.18, 0.15, 0.13),
		"eye": Color(1.0, 0.82, 0.36), "rim": Color(0.98, 0.74, 0.32), "scale": 1.18, "y_off": 0.04,
	},
	# --- UPCOMING CHAPTER 1 CAMPAIGN CHAMPIONS (M2/M3) ---
	"inca_yupanqui": {
		"model_glb": "res://assets/models/opponents/inca_yupanqui.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.78, 0.56, 0.42), "cloth": Color(0.64, 0.16, 0.14), "secondary": Color(0.92, 0.74, 0.24),
		"metal": Color(0.92, 0.74, 0.24), "gold": Color(0.98, 0.82, 0.28), "hair": Color(0.14, 0.11, 0.10),
		"eye": Color(1.0, 0.82, 0.30), "rim": Color(1.0, 0.80, 0.28), "scale": 1.24, "y_off": 0.05,
	},
	"samurai_kageyama": {
		"model_glb": "res://assets/models/opponents/samurai_kageyama.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.86, 0.70, 0.56), "cloth": Color(0.56, 0.14, 0.12), "secondary": Color(0.16, 0.14, 0.16),
		"metal": Color(0.24, 0.24, 0.28), "gold": Color(0.94, 0.76, 0.28), "hair": Color(0.12, 0.11, 0.12),
		"eye": Color(1.0, 0.76, 0.34), "rim": Color(0.98, 0.62, 0.46), "scale": 1.24, "y_off": 0.05,
	},
	"pacific_tama": {
		"model_glb": "res://assets/models/opponents/pacific_tama.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.74, 0.54, 0.40), "cloth": Color(0.18, 0.46, 0.38), "secondary": Color(0.54, 0.36, 0.22),
		"metal": Color(0.46, 0.78, 0.64), "gold": Color(0.88, 0.74, 0.42), "hair": Color(0.16, 0.12, 0.10),
		"eye": Color(0.42, 0.94, 0.80), "rim": Color(0.42, 0.92, 0.78), "scale": 1.20, "y_off": 0.04,
	},
	"england_engineer": {
		"model_glb": "res://assets/models/opponents/england_engineer.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.88, 0.74, 0.62), "cloth": Color(0.24, 0.20, 0.18), "secondary": Color(0.42, 0.34, 0.26),
		"metal": Color(0.82, 0.64, 0.30), "gold": Color(0.94, 0.76, 0.32), "hair": Color(0.42, 0.38, 0.34),
		"eye": Color(1.0, 0.80, 0.38), "rim": Color(0.98, 0.74, 0.36), "scale": 1.22, "y_off": 0.04,
	},
	"japan_1945_keeper": {
		"model_glb": "res://assets/models/opponents/japan_1945_keeper.glb",
		"preserve_pbr_textures": true,
		"pbr_albedo_tint": Color(0.66, 0.62, 0.56),
		"pbr_roughness_min": 0.86,
		"has_own_boss_regalia": true,
		"skin": Color(0.86, 0.72, 0.58), "cloth": Color(0.32, 0.32, 0.34), "secondary": Color(0.68, 0.66, 0.60),
		"metal": Color(0.46, 0.46, 0.48), "gold": Color(0.82, 0.68, 0.42), "hair": Color(0.56, 0.54, 0.52),
		"eye": Color(0.98, 0.84, 0.58), "rim": Color(0.94, 0.78, 0.56), "scale": 1.20, "y_off": 0.04,
	},
	"usa_2027_horologist": {
		"model_glb": "res://assets/models/opponents/usa_2027_horologist.glb",
		"preserve_pbr_textures": true,
		"has_own_boss_regalia": true,
		"skin": Color(0.88, 0.74, 0.64), "cloth": Color(0.28, 0.24, 0.20), "secondary": Color(0.18, 0.24, 0.34),
		"metal": Color(0.88, 0.72, 0.34), "gold": Color(0.98, 0.84, 0.36), "hair": Color(0.76, 0.76, 0.78),
		"eye": Color(0.68, 0.90, 1.0), "rim": Color(0.68, 0.88, 1.0), "scale": 1.24, "y_off": 0.05,
	},
}

const ERA_DEFAULT_PROFILE := {
	"pravek_ua": "prv_steppe_scout",
	"antika": "antika_khaemwaset",
	"rim": "rim_crixus",
	"vikings": "vikings_bjorn",
	"stredovek": "stredovek_bohus",
	"inca": "inca_yupanqui",
	"objavy": "objavy_calico",
	"samurai": "samurai_kageyama",
	"pacific": "pacific_tama",
	"england_industrial": "england_engineer",
	"prohibicia": "prohibicia_nitti",
	"japan_1945": "japan_1945_keeper",
	"usa_2027": "usa_2027_horologist",
}


static func get_profile(char_or_era_id: String) -> Dictionary:
	var key := char_or_era_id.to_lower()
	if CHARACTER_3D_PROFILES.has(key):
		return CHARACTER_3D_PROFILES[key]
	if ERA_DEFAULT_PROFILE.has(key):
		return CHARACTER_3D_PROFILES[ERA_DEFAULT_PROFILE[key]]
	return CHARACTER_3D_PROFILES["stredovek_bohus"]


static func _set_matching_nodes_visible(head_piv: Node3D, patterns: Array[String], visible_val: bool) -> void:
	if not is_instance_valid(head_piv):
		return
	for ch in head_piv.get_children():
		if not (ch is Node3D):
			continue
		var low := str(ch.name).to_lower()
		for pat in patterns:
			if pat in low:
				(ch as Node3D).visible = visible_val
				break


static func apply_character_mesh_visibility(root: Node3D, char_id: String) -> void:
	if not is_instance_valid(root):
		return
	var head_piv := root.find_child("HeadPivot", true, false) as Node3D
	if not is_instance_valid(head_piv):
		return
	match char_id.to_lower():
		"antika_khaemwaset":
			_set_matching_nodes_visible(head_piv, ["uraeus"], false)
		"antika_amenhotep":
			_set_matching_nodes_visible(head_piv, ["uraeus", "nemescrowncap"], false)
		"antika_hypatia":
			_set_matching_nodes_visible(head_piv, ["uraeus", "nemescrowncap", "ceremonialbeard", "beardkohlring"], false)
		"antika_ramesses":
			_set_matching_nodes_visible(head_piv, ["ceremonialbeard", "beardkohlring"], false)
		"rim_flavius":
			_set_matching_nodes_visible(head_piv, ["galea", "crestbrass", "transversehorsehaircrest", "gladiatorcheekscar"], false)
		"rim_cassius":
			_set_matching_nodes_visible(head_piv, ["galea", "crestbrass", "transversehorsehaircrest", "gladiatorcheekscar"], false)
		"rim_caesar":
			_set_matching_nodes_visible(head_piv, ["gladiatorcheekscar"], false)
		"stredovek_bohus", "stredovek_enrico":
			_set_matching_nodes_visible(head_piv, ["flutedsallet", "sallet", "visorhingepivot"], false)
		"stredovek_karel":
			_set_matching_nodes_visible(head_piv, ["knightchinbeard", "knightmustache"], false)
		"objavy_calico":
			_set_matching_nodes_visible(head_piv, ["tricorn", "tatteredplume"], false)
		"objavy_bartholomew":
			_set_matching_nodes_visible(head_piv, ["tatteredplume"], false)
		"objavy_norrington":
			_set_matching_nodes_visible(head_piv, ["corsairbeard", "corsairjawbeard", "corsairmustache", "beardbrassbead", "corsairgoldearring"], false)
		"objavy_anne_bonny":
			_set_matching_nodes_visible(head_piv, ["corsairbeard", "corsairjawbeard", "corsairmustache", "beardbrassbead", "corsairgoldearring"], false)
		"prohibicia_guzik", "prohibicia_warden":
			_set_matching_nodes_visible(head_piv, ["fedoratiltholder", "havanacigarbody", "cigar", "enforcerscar"], false)
		"prohibicia_capone":
			_set_matching_nodes_visible(head_piv, ["slickedbackhair", "havanacigarbody", "cigar", "enforcerscar"], false)


static func _classify_mesh_role(low_name: String, orig_col: Color, orig_metallic: float, is_theodoric: bool) -> String:
	# 1. Eyes / Pupils / Sockets
	if low_name == "eyel" or low_name == "eyer" or ("iris" in low_name and not "eyesocket" in low_name):
		return "eye_iris"
	if "pupil" in low_name:
		return "eye_pupil"
	if "sclera" in low_name:
		return "eye_sclera"
	if "eyesocket" in low_name or "orbitshadow" in low_name or "nasalshadow" in low_name or "cheekshadow" in low_name:
		return "shadow_cavity"
	if "mouthcrease" in low_name:
		return "shadow_cavity"

	# 2. Glowing emissives & gems
	if "lanterncore" in low_name or "crownscarglow" in low_name:
		return "emissive_cyan"
	if "cigarglowingember" in low_name or "ember" in low_name:
		return "emissive_ember"
	if "jewel" in low_name or "gem" in low_name or "uraeuseye" in low_name:
		return "gem"

	# 3. Hair / Beards / Eyebrows / Horsehair crest
	if "transversehorsehaircrest" in low_name:
		return "cloth_accent"
	if "hair" in low_name or "beard" in low_name or "stache" in low_name or "sculptedbrow" in low_name:
		return "hair"
	if "kohl" in low_name:
		return "kohl"
	if "scar" in low_name:
		return "scar"

	# 4. Theodoric Bone vs Dark Robe Sleeve
	if is_theodoric:
		if "sleeve" in low_name or "shroud" in low_name or "cowl" in low_name or "cloak" in low_name:
			if "clasp" in low_name or "brass" in low_name or "gold" in low_name:
				return "gold"
			if "emerald" in low_name or "gem" in low_name:
				return "gem"
			return "cloak"
		if "lantern" in low_name:
			if "brass" in low_name:
				return "gold"
			return "steel"
		if "skull" in low_name or "cranium" in low_name or "jaw" in low_name or "mandible" in low_name or "tooth" in low_name or "maxilla" in low_name or "nasal" in low_name or "cheek" in low_name or "chin" in low_name or "finger" in low_name or "thumb" in low_name or "palm" in low_name or "wrist" in low_name or "quillshaft" in low_name or "bone" in low_name:
			return "bone"

	# 4b. Felt hats & fabric hat crowns MUST be checked before royal "crown" gold check!
	if ("fedora" in low_name or "tricorn" in low_name or "nemescrown" in low_name) and not ("gold" in low_name or "trim" in low_name or "brass" in low_name or "cockade" in low_name or "ribbon" in low_name):
		return "cloak"

	# 5. Gold / Brass / Ornate Metals
	if "gold" in low_name or "brass" in low_name or "crown" in low_name or "pschent" in low_name or "laurel" in low_name or "cobra" in low_name or "uraeus" in low_name or "ankh" in low_name or "scarab" in low_name or "fibula" in low_name or "buckle" in low_name or "badge" in low_name or "ring" in low_name or "earring" in low_name or "bead" in low_name or "cufflink" in low_name or "tieclip" in low_name or "pincenez" in low_name or "ferrule" in low_name or "aquila" in low_name or "cockade" in low_name:
		if "pincenez" in low_name or "glasses" in low_name:
			return "gold_fine"
		return "gold"

	# 6. Steel / Armor / Weapons
	if "steel" in low_name or "iron" in low_name or "armor" in low_name or "cuirass" in low_name or "galea" in low_name or "sallet" in low_name or "aventail" in low_name or "chainmail" in low_name or "gauntlet" in low_name or "visor" in low_name or "gorget" in low_name or "galerus" in low_name or "blade" in low_name or "khopesh" in low_name or "vambrace" in low_name or "nib" in low_name or orig_metallic >= 0.45:
		return "steel"

	# 7. Exposed Skin (Heads, Faces, Arms, Hands)
	if "sculptedhead" in low_name or "sculptedneck" in low_name or "sculptedear" in low_name or "nosebridge" in low_name or "nostril" in low_name or "upperlip" in low_name or "lowerlip" in low_name or "handpalm" in low_name or "handfinger" in low_name or "handthumb" in low_name or "bronzearm" in low_name or "gladiatorarm" in low_name:
		if "nose" in low_name or "lip" in low_name or "ear" in low_name or "nostril" in low_name:
			return "skin_detail"
		return "skin"

	# 8. Dark Cloaks / Hats / Suits / Trenchcoats
	if "cloak" in low_name or "trench" in low_name or "coat" in low_name or "suit" in low_name or "fedora" in low_name or "tricorn" in low_name or "eyepatch" in low_name or "shroud" in low_name or "hood" in low_name or "cowl" in low_name or "noir" in low_name or "collar" in low_name:
		if "gold" in low_name or "trim" in low_name:
			return "gold"
		return "cloak"

	# 9. Plumes / Ribbons / Stripes / Lappets / Secondary cloth accents
	if "plume" in low_name or "lappet" in low_name or "stripe" in low_name or "bandana" in low_name or "tie" in low_name or "lapel" in low_name or "cuff" in low_name or "ruffled" in low_name or "ribbon" in low_name or "vane" in low_name:
		return "cloth_accent"

	if orig_col.get_luminance() < 0.22:
		return "cloak"
	return "cloth"


static func _make_woodcut_mat(tex_path: String, albedo_tint: Color, shadow_tint: Color, highlight_tint: Color, rim_col: Color, params: Dictionary = {}) -> ShaderMaterial:
	var smat := ShaderMaterial.new()
	smat.shader = WOODCUT_SHADER
	var tex_res: Texture2D = Toon.tex(tex_path)
	smat.set_shader_parameter("albedo_tex", tex_res)
	smat.set_shader_parameter("use_texture", tex_res != null)
	smat.set_shader_parameter("albedo_tint", albedo_tint)
	smat.set_shader_parameter("shadow_tint", shadow_tint)
	smat.set_shader_parameter("highlight_tint", highlight_tint)
	smat.set_shader_parameter("ink_color", Color(0.032, 0.020, 0.016, 1.0))
	smat.set_shader_parameter("rim_color", rim_col)
	smat.set_shader_parameter("emission_color", params.get("emission", Color.BLACK))
	smat.set_shader_parameter("triplanar_scale", float(params.get("triplanar_scale", 3.2)))
	smat.set_shader_parameter("hatch_strength", float(params.get("hatch_strength", 0.78)))
	smat.set_shader_parameter("hatch_density", float(params.get("hatch_density", 56.0)))
	smat.set_shader_parameter("contour_ink_strength", float(params.get("contour_ink_strength", 0.68)))
	smat.set_shader_parameter("gouache_warmth", float(params.get("gouache_warmth", 0.42)))
	smat.set_shader_parameter("metallic_sheen", float(params.get("metallic_sheen", 0.0)))
	smat.set_shader_parameter("rim_strength", float(params.get("rim_strength", 0.44)))
	smat.set_shader_parameter("ao_ink_strength", float(params.get("ao_ink_strength", 0.54)))

	var ol_thick := float(params.get("outline_thickness", 0.0028))
	if ol_thick > 0.0001:
		var ol := ShaderMaterial.new()
		ol.shader = OUTLINE_SHADER
		ol.set_shader_parameter("outline_color", Color(0.024, 0.015, 0.012, 1.0))
		ol.set_shader_parameter("thickness", ol_thick)
		ol.set_shader_parameter("dist_scale", ol_thick * 1.25)
		smat.next_pass = ol
	return smat


static func apply_handdrawn_character_style(
	root: Node3D,
	char_or_era_id: String,
	accent_col: Color = Color(1.0, 0.72, 0.26),
	out_mats: Array[ShaderMaterial] = [],
) -> void:
	if not is_instance_valid(root):
		return
	var prof := get_profile(char_or_era_id)
	var is_theodoric := (char_or_era_id.to_lower() == "theodoric")
	var rim_col: Color = prof.get("rim", accent_col)
	var eye_col: Color = prof.get("eye", accent_col)
	var role_mat_cache: Dictionary = {}

	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back() as Node
		for ch in cur.get_children():
			stack.append(ch)
		if not (cur is MeshInstance3D):
			continue
		var mi := cur as MeshInstance3D
		var low := str(mi.name).to_lower()

		# Flatten & tuck protruding chest baldric straps cleanly against torso
		if "baldric" in low or "bandolier" in low:
			mi.scale = Vector3(mi.scale.x, mi.scale.y, minf(mi.scale.z, 0.48))
			mi.position.z -= 0.012

		var src_mat: Material = mi.get_active_material(0)
		var orig_col := Color(0.72, 0.64, 0.56)
		var orig_metallic := 0.0
		if src_mat is BaseMaterial3D:
			var bm := src_mat as BaseMaterial3D
			orig_col = bm.albedo_color
			orig_metallic = bm.metallic

		var role := _classify_mesh_role(low, orig_col, orig_metallic, is_theodoric)

		# Expressive eyes / glowing emissives use clean unshaded materials without outline bloat
		if role == "eye_iris":
			if is_theodoric:
				var eye_mat := StandardMaterial3D.new()
				eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				eye_mat.albedo_color = eye_col.lerp(Color(1.0, 0.96, 0.86), 0.25)
				mi.material_override = eye_mat
			else:
				# Living human characters: warm parchment-ivory sclera + colored iris + crisp dark ink pupil!
				var sclera_m := StandardMaterial3D.new()
				sclera_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				sclera_m.albedo_color = Color(0.95, 0.91, 0.82)
				mi.material_override = sclera_m
				if mi.get_node_or_null("WoodcutIris") == null:
					var iris := MeshInstance3D.new()
					iris.name = "WoodcutIris"
					var im := SphereMesh.new()
					im.radius = 0.0084
					im.height = 0.0112
					iris.mesh = im
					iris.scale = Vector3(1.0, 1.0, 0.55)
					iris.position = Vector3(0.0, 0.0, 0.0032)
					var iris_mat := StandardMaterial3D.new()
					iris_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					iris_mat.albedo_color = eye_col.lerp(Color(0.28, 0.16, 0.08), 0.48)
					iris.material_override = iris_mat
					mi.add_child(iris)

					var pupil := MeshInstance3D.new()
					pupil.name = "WoodcutPupil"
					var pm := SphereMesh.new()
					pm.radius = 0.0052
					pm.height = 0.0070
					pupil.mesh = pm
					pupil.scale = Vector3(1.0, 1.0, 0.55)
					pupil.position = Vector3(0.0, 0.0, 0.0050)
					var pup_m := StandardMaterial3D.new()
					pup_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					pup_m.albedo_color = Color(0.02, 0.015, 0.012)
					pupil.material_override = pup_m
					mi.add_child(pupil)
			continue
		if role == "eye_pupil":
			var pup_mat := StandardMaterial3D.new()
			pup_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			pup_mat.albedo_color = Color(0.025, 0.018, 0.015)
			mi.material_override = pup_mat
			continue
		if role == "eye_sclera":
			var scl_mat := _make_woodcut_mat(TEX_SKIN, Color(0.95, 0.91, 0.82), Color(0.28, 0.22, 0.18), Color(1.0, 0.98, 0.92), rim_col, {
				"hatch_strength": 0.22, "contour_ink_strength": 0.15, "outline_thickness": 0.0, "ao_ink_strength": 0.15,
			})
			mi.material_override = scl_mat
			out_mats.append(scl_mat)
			continue
		if role == "shadow_cavity":
			var cav_mat := _make_woodcut_mat(TEX_CLOAK, Color(0.14, 0.11, 0.10), Color(0.04, 0.03, 0.03), Color(0.22, 0.18, 0.16), rim_col, {
				"hatch_strength": 0.90, "contour_ink_strength": 0.20, "outline_thickness": 0.0, "ao_ink_strength": 0.85, "rim_strength": 0.05,
			})
			mi.material_override = cav_mat
			out_mats.append(cav_mat)
			continue
		if role == "emissive_cyan":
			var lan_mat := StandardMaterial3D.new()
			lan_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lan_mat.albedo_color = Color(0.62, 0.98, 1.0)
			mi.material_override = lan_mat
			continue
		if role == "emissive_ember":
			var emb_mat := StandardMaterial3D.new()
			emb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			emb_mat.albedo_color = Color(1.0, 0.45, 0.12)
			mi.material_override = emb_mat
			continue

		var tex_path := TEX_CLOTH
		var tint := Color(0.76, 0.68, 0.58)
		var sh_tint := Color(0.14, 0.09, 0.07)
		var hi_tint := Color(1.0, 0.94, 0.80)
		var p := {
			"triplanar_scale": 3.4,
			"hatch_strength": 0.72,
			"hatch_density": 56.0,
			"contour_ink_strength": 0.64,
			"gouache_warmth": 0.42,
			"metallic_sheen": 0.0,
			"rim_strength": 0.44,
			"ao_ink_strength": 0.52,
			"outline_thickness": 0.0026,
		}

		match role:
			"skin", "skin_detail":
				tex_path = TEX_SKIN
				tint = prof["skin"].lerp(Color(0.84, 0.74, 0.62), 0.28)
				sh_tint = tint.darkened(0.66).lerp(Color(0.18, 0.12, 0.09), 0.52)
				hi_tint = Color(0.98, 0.93, 0.84)
				p["triplanar_scale"] = 4.2
				p["hatch_strength"] = 0.56
				p["hatch_density"] = 66.0
				p["contour_ink_strength"] = 0.54 if role == "skin" else 0.44
				p["gouache_warmth"] = 0.36
				p["rim_strength"] = 0.34
				p["outline_thickness"] = 0.0020 if role == "skin" else 0.0010
			"bone":
				tex_path = TEX_BONE
				tint = prof["skin"]
				sh_tint = Color(0.14, 0.13, 0.12)
				hi_tint = Color(0.96, 0.94, 0.86)
				p["triplanar_scale"] = 4.6
				p["hatch_strength"] = 0.76
				p["hatch_density"] = 68.0
				p["contour_ink_strength"] = 0.76
				p["rim_strength"] = 0.78
				p["outline_thickness"] = 0.0020
			"hair":
				tex_path = TEX_CLOTH
				tint = prof["hair"]
				sh_tint = Color(0.05, 0.035, 0.03)
				hi_tint = tint.lightened(0.32)
				p["triplanar_scale"] = 4.8
				p["hatch_strength"] = 0.88
				p["hatch_density"] = 72.0
				p["contour_ink_strength"] = 0.62
				p["outline_thickness"] = 0.0018
			"kohl":
				tex_path = TEX_CLOAK
				tint = Color(0.12, 0.11, 0.14)
				sh_tint = Color(0.03, 0.03, 0.04)
				p["outline_thickness"] = 0.0008
			"scar":
				tex_path = TEX_SKIN
				tint = Color(0.64, 0.24, 0.20)
				sh_tint = Color(0.24, 0.08, 0.06)
				p["hatch_strength"] = 0.55
				p["outline_thickness"] = 0.0009
			"gold", "gold_fine":
				tex_path = TEX_GOLD
				tint = prof["gold"]
				sh_tint = Color(0.22, 0.13, 0.05)
				hi_tint = Color(1.0, 0.96, 0.72)
				p["triplanar_scale"] = 4.4
				p["hatch_strength"] = 0.62
				p["hatch_density"] = 62.0
				p["metallic_sheen"] = 0.78
				p["rim_strength"] = 0.62
				p["outline_thickness"] = 0.0012 if role == "gold_fine" else 0.0022
			"steel":
				tex_path = TEX_STEEL
				tint = prof["metal"]
				sh_tint = Color(0.10, 0.11, 0.14)
				hi_tint = Color(0.94, 0.96, 1.0)
				p["triplanar_scale"] = 3.8
				p["hatch_strength"] = 0.80
				p["hatch_density"] = 60.0
				p["metallic_sheen"] = 0.58
				p["rim_strength"] = 0.58
				p["outline_thickness"] = 0.0026
			"gem":
				tex_path = TEX_GOLD
				tint = accent_col.lerp(Color(0.92, 0.24, 0.24), 0.35)
				sh_tint = Color(0.12, 0.04, 0.06)
				hi_tint = Color(1.0, 0.95, 0.88)
				p["metallic_sheen"] = 0.85
				p["emission"] = tint * 0.22
				p["outline_thickness"] = 0.0014
			"cloak":
				tex_path = TEX_CLOAK
				tint = prof["cloth"].lerp(orig_col, 0.22)
				# Ensure cloak reads rich & dark woodcut with readable highlights, never crushed black
				tint = Color(maxf(tint.r, 0.22), maxf(tint.g, 0.20), maxf(tint.b, 0.22))
				sh_tint = Color(0.06, 0.05, 0.06)
				hi_tint = rim_col.lerp(Color(0.90, 0.84, 0.74), 0.68)
				p["triplanar_scale"] = 2.9
				p["hatch_strength"] = 0.86
				p["hatch_density"] = 52.0
				p["contour_ink_strength"] = 0.72
				p["rim_strength"] = 0.76 if is_theodoric else 0.52
				p["outline_thickness"] = 0.0032
			"cloth_accent":
				tex_path = TEX_CLOTH
				tint = prof["secondary"].lerp(orig_col, 0.28)
				sh_tint = tint.darkened(0.68).lerp(Color(0.10, 0.07, 0.06), 0.45)
				p["triplanar_scale"] = 3.6
				p["hatch_strength"] = 0.70
				p["outline_thickness"] = 0.0024
			_:
				tex_path = TEX_CLOTH
				tint = prof["cloth"].lerp(orig_col, 0.26)
				sh_tint = tint.darkened(0.66).lerp(Color(0.11, 0.08, 0.06), 0.45)
				p["triplanar_scale"] = 3.3
				p["hatch_strength"] = 0.76
				p["outline_thickness"] = 0.0028

		var role_key := "%s|%s" % [role, str(orig_col.to_html(false))]
		var smat: ShaderMaterial = role_mat_cache.get(role_key, null)
		if smat == null:
			smat = _make_woodcut_mat(tex_path, tint, sh_tint, hi_tint, rim_col, p)
			role_mat_cache[role_key] = smat
			out_mats.append(smat)
		mi.material_override = smat


## Merges static sub-meshes independently inside each articulated pivot while strictly preserving
## animated facial/visor/eye nodes (EyeL/R, SculptedBrow_L/R, VisorHingePivot_L/R, JawRoot).
## Eliminates ~150-240 redundant draw calls per multi-part opponent GLB in GL Compatibility.
static func batch_static_pivot_meshes(root: Node3D) -> void:
	if not is_instance_valid(root):
		return
	var anim_pivots: Array[String] = [
		"TorsoPivot", "HeadPivot", "ArmLPivot", "ArmRPivot",
		"JawRoot", "EyeL", "EyeR", "SculptedBrow_L", "SculptedBrow_R",
		"VisorHingePivot_L", "VisorHingePivot_R", "GhostLanternHolder",
	]
	MeshBatchHelper.merge_pivoted_meshes(root, anim_pivots, true)


static func attach_variant_accessory(
	root: Node3D,
	char_id: String,
	load_glb_fn: Callable,
	accent_col: Color,
	out_mats: Array[ShaderMaterial] = [],
) -> Node3D:
	if not is_instance_valid(root):
		return null
	var prof := get_profile(char_id)
	var acc_path := str(prof.get("accessory_glb", ""))
	if acc_path == "":
		return null
	var acc_glb := load_glb_fn.call(acc_path, true) as Node3D
	if acc_glb == null:
		return null
	acc_glb.name = "VariantAccessory_" + char_id
	acc_glb.position = prof.get("accessory_pos", Vector3.ZERO)
	acc_glb.rotation_degrees = prof.get("accessory_rot", Vector3.ZERO)
	acc_glb.scale = Vector3.ONE * float(prof.get("accessory_scale", 1.0))

	var piv_name := str(prof.get("accessory_pivot", "TorsoPivot"))
	var target_piv := root.find_child(piv_name, true, false) as Node3D
	if not is_instance_valid(target_piv):
		target_piv = root
	target_piv.add_child(acc_glb)
	apply_handdrawn_character_style(acc_glb, char_id, accent_col, out_mats)
	return acc_glb


static func build_theodoric_3d_rig(
	load_glb_fn: Callable,
	out_mats: Array[ShaderMaterial] = [],
	include_wisps: bool = true,
) -> Dictionary:
	var rig_root := Node3D.new()
	rig_root.name = "Theodoric3DRig"

	var torso := Node3D.new()
	torso.name = "TorsoPivot"
	rig_root.add_child(torso)

	var shroud_glb := load_glb_fn.call("res://assets/models/ghost_shroud.glb", false) as Node3D
	if shroud_glb:
		shroud_glb.name = "GhostShroudGLB"
		torso.add_child(shroud_glb)

	# Soft eerie core inside hood throat cavity
	var core_mi := MeshInstance3D.new()
	core_mi.name = "GhostHoodVoidCore"
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.072
	core_mesh.height = 0.18
	core_mi.mesh = core_mesh
	core_mi.position = Vector3(0.0, 0.56, 0.01)
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(0.02, 0.05, 0.07)
	core_mi.material_override = core_mat
	torso.add_child(core_mi)

	# HeadPivot & sculpted Skull + Jaw + Glowing Cyan Eyes (matching blender_generate_ghost_v2.py)
	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0.0, 0.675, 0.048)
	torso.add_child(head)

	var skull_glb := load_glb_fn.call("res://assets/models/ghost_skull.glb", false) as Node3D
	if skull_glb:
		skull_glb.name = "GhostSkullGLB"
		head.add_child(skull_glb)

	var jaw_root := Node3D.new()
	jaw_root.name = "JawRoot"
	jaw_root.position = Vector3(0.0, -0.034, 0.014)
	jaw_root.rotation_degrees = Vector3(6.0, 0.0, 0.0)
	head.add_child(jaw_root)
	var jaw_glb := load_glb_fn.call("res://assets/models/ghost_jaw.glb", false) as Node3D
	if jaw_glb:
		jaw_glb.name = "GhostJawGLB"
		jaw_root.add_child(jaw_glb)

	var eye_l := MeshInstance3D.new()
	eye_l.name = "EyeL"
	var em := SphereMesh.new()
	em.radius = 0.0115
	em.height = 0.018
	eye_l.mesh = em
	eye_l.position = Vector3(-0.0245, 0.008, 0.051)
	head.add_child(eye_l)

	var eye_r := MeshInstance3D.new()
	eye_r.name = "EyeR"
	eye_r.mesh = em
	eye_r.position = Vector3(0.0245, 0.008, 0.051)
	head.add_child(eye_r)

	# Right Hand + Spectral Lantern + Cyan Flame Light
	var arm_r := Node3D.new()
	arm_r.name = "ArmRPivot"
	arm_r.position = Vector3(0.15, 0.48, 0.06)
	arm_r.set_meta("holds_lantern", true)
	torso.add_child(arm_r)

	var hand_r_glb := load_glb_fn.call("res://assets/models/ghost_hand_r.glb", false) as Node3D
	if hand_r_glb:
		hand_r_glb.name = "GhostHandRGLB"
		arm_r.add_child(hand_r_glb)

	var lan_holder := Node3D.new()
	lan_holder.name = "GhostLanternHolder"
	lan_holder.position = Vector3(0.038, -0.178, 0.215)
	arm_r.add_child(lan_holder)
	var lantern_glb := load_glb_fn.call("res://assets/models/ghost_lantern.glb", false) as Node3D
	if lantern_glb:
		lantern_glb.name = "GhostLanternGLB"
		lan_holder.add_child(lantern_glb)

	var lan_orb := MeshInstance3D.new()
	lan_orb.name = "LanternCoreFlame"
	var om := SphereMesh.new()
	om.radius = 0.026
	om.height = 0.056
	lan_orb.mesh = om
	lan_orb.position = Vector3(0.0, 0.02, 0.0)
	var om_mat := StandardMaterial3D.new()
	om_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om_mat.albedo_color = Color(0.66, 0.98, 1.0)
	lan_orb.material_override = om_mat
	lan_holder.add_child(lan_orb)

	var lan_light := OmniLight3D.new()
	lan_light.name = "TheodoricLanternOmni"
	lan_light.light_color = Color(0.36, 0.88, 0.94)
	lan_light.light_energy = 0.82
	lan_light.omni_range = 1.45
	lan_light.position = Vector3(0.0, 0.02, 0.0)
	lan_holder.add_child(lan_light)

	# Contact shadow disc grounding seated torso behind the oak table edge
	var shadow_disc := MeshInstance3D.new()
	shadow_disc.name = "TheodoricTableContactShadow"
	var sd_mesh := CylinderMesh.new()
	sd_mesh.top_radius = 0.28
	sd_mesh.bottom_radius = 0.32
	sd_mesh.height = 0.02
	shadow_disc.mesh = sd_mesh
	shadow_disc.position = Vector3(0.0, 0.14, 0.04)
	var sd_mat := StandardMaterial3D.new()
	sd_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sd_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sd_mat.albedo_color = Color(0.02, 0.015, 0.015, 0.58)
	shadow_disc.material_override = sd_mat
	torso.add_child(shadow_disc)

	# Left Hand + Ornate Feathered Calligraphy Quill
	var arm_l := Node3D.new()
	arm_l.name = "ArmLPivot"
	arm_l.position = Vector3(-0.15, 0.48, 0.05)
	torso.add_child(arm_l)

	var hand_l_glb := load_glb_fn.call("res://assets/models/ghost_hand_l.glb", false) as Node3D
	if hand_l_glb:
		hand_l_glb.name = "GhostHandLGLB"
		arm_l.add_child(hand_l_glb)

	var quill_glb := load_glb_fn.call("res://assets/models/opponents/variants/var_theodoric_quill.glb", true) as Node3D
	if quill_glb:
		quill_glb.name = "TheodoricQuillGLB"
		quill_glb.position = Vector3(-0.072, -0.148, 0.238)
		quill_glb.rotation_degrees = Vector3(-28.0, 22.0, -44.0)
		quill_glb.scale = Vector3.ONE * 1.12
		arm_l.add_child(quill_glb)

	# Style entire True-3D Theodoric hierarchy in woodcut & gouache + cyan spectral rim
	apply_handdrawn_character_style(rig_root, "theodoric", Color(0.28, 0.88, 0.96), out_mats)
	# Keep GhostHoodVoidCore & LanternCoreFlame crisp unshaded after traversal
	core_mi.material_override = core_mat
	lan_orb.material_override = om_mat

	# Subtle orbiting spectral ink soul wisps
	var wisps: Array[MeshInstance3D] = []
	if include_wisps:
		var wisp_mat := ShaderMaterial.new()
		wisp_mat.shader = WISP_SHADER
		var wisp_atlas := Toon.tex("res://assets/vfx/relic_ink_particles_atlas.png")
		if wisp_atlas:
			wisp_mat.set_shader_parameter("atlas_tex", wisp_atlas)
		wisp_mat.set_shader_parameter("wisp_color", Color(0.28, 0.88, 0.96, 0.56))
		for wi in range(8):
			var wm := MeshInstance3D.new()
			var wqm := QuadMesh.new()
			wqm.size = Vector2(0.022, 0.095)
			wqm.subdivide_depth = 4
			wm.mesh = wqm
			wm.material_override = wisp_mat
			wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wm.set_meta("rad", 0.26 + fmod(float(wi) * 0.037, 0.14))
			wm.set_meta("phase", float(wi) * (TAU / 8.0))
			wm.set_meta("spd", 0.65 + fmod(float(wi) * 0.13, 0.45))
			wm.set_meta("base_sc", 0.85 + fmod(float(wi) * 0.09, 0.35))
			rig_root.add_child(wm)
			wisps.append(wm)

	return {
		"root": rig_root,
		"torso": torso,
		"head": head,
		"jaw": jaw_root,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"eye_l": eye_l,
		"eye_r": eye_r,
		"wisps": wisps,
	}


## Discovers optional articulation pivots (neck, shoulders, brows) on a rig hierarchy.
static func build_pivot_options(rig_root: Node3D) -> Dictionary:
	var opts := {}
	if not is_instance_valid(rig_root):
		return opts
	var neck := rig_root.find_child("NeckPivot", true, false) as Node3D
	if neck == null:
		neck = rig_root.find_child("Neck", true, false) as Node3D
	var sh_l := rig_root.find_child("ShoulderLPivot", true, false) as Node3D
	if sh_l == null:
		sh_l = rig_root.find_child("ShoulderL", true, false) as Node3D
	var sh_r := rig_root.find_child("ShoulderRPivot", true, false) as Node3D
	if sh_r == null:
		sh_r = rig_root.find_child("ShoulderR", true, false) as Node3D
	if is_instance_valid(neck):
		opts["neck"] = neck
	if is_instance_valid(sh_l):
		opts["shoulder_l"] = sh_l
	if is_instance_valid(sh_r):
		opts["shoulder_r"] = sh_r
	return opts


## Stateless one-shot form for tools and previews. Live scenes use a persistent
## CharacterPresenter registered with CombatPresentationDirector; both write through it.
static func animate_character_rig(
	torso: Node3D,
	head: Node3D,
	arm_l: Node3D,
	arm_r: Node3D,
	eye_l: Node3D,
	eye_r: Node3D,
	t: float,
	delta: float,
	is_nervous: bool,
	play_anim_t: float,
	recoil_t: float,
	char_id: String = "theodoric",
	reaction_state: Dictionary = {},
) -> Dictionary:
	var presenter := Presenter.new("preview", char_id)
	presenter.bind_pivots(torso, head, arm_l, arm_r, eye_l, eye_r, build_pivot_options(torso))
	presenter.nervous = is_nervous
	var states := Presenter.State.State
	var outcome := str(reaction_state.get("outcome", ""))
	if outcome != "":
		presenter.fsm.request(states.VICTORY if outcome == "rival_victory" else states.DEFEAT)
	elif recoil_t > 0.0:
		presenter.fsm.request(states.HIT, recoil_t)
	elif play_anim_t > 0.0:
		presenter.fsm.request(states.ATTACK, 1.0)
		presenter.fsm.remaining = clampf(play_anim_t, 0.0, 1.0)
	elif bool(reaction_state.get("is_thinking", false)):
		presenter.fsm.set_base(states.THINKING)
	# tick() advances time, so evaluate at the requested instant and ease by delta.
	presenter.preview_pose(delta, t)
	return presenter.get_pose().duplicate()
