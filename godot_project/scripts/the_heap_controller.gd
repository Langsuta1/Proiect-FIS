extends Node2D
class_name TheHeapController
# the_heap_controller.gd - Level controller for expanded "The Heap" (~19,810 px):
# bounds, L1 heal gate, progressive checkpoints, World Map progress API,
# asset-backed prop dressing with procedural fallbacks, and camera-culled industrial detailing.

const LEVEL_LEFT: int = 0
const LEVEL_RIGHT: int = 19810
const LEVEL_TOP: int = -120
const LEVEL_BOTTOM: int = 960
const VOID_Y: float = 1080.0

const SPAWN_GROUND_POS: Vector2 = Vector2(140.0, 766.0)
const BOSS_ARENA_LEFT: float = 18850.0
const BOSS_ARENA_RIGHT: float = 19800.0
const BOSS_FLOOR_Y: float = 640.0
const BOSS_STANDING_Y: float = 581.0
const BOSS_TRIGGER_X: float = 18880.0
const BOSS_DORMANT_POS: Vector2 = Vector2(19350.0, 100.0)
const BOSS_CHECKPOINT_POS: Vector2 = Vector2(18740.0, 610.0)

const FLOOR_TILE_PATH: String = "res://assets/scrap_floor_tile.png"
const PLATFORM_TILE_PATH: String = "res://assets/scrap_platform_tile.png"
const MOUND_TEX_PATH: String = "res://assets/broken_robots_mound.png"

# New visual detailing asset contracts (loaded via ResourceLoader.exists + Image fallback)
const JUNK_LARGE_PATH: String = "res://assets/scrap_junk_pile_large.png"
const JUNK_SMALL_PATH: String = "res://assets/scrap_junk_pile_small.png"
const PROP_BARRELS_PATH: String = "res://assets/scrap_prop_barrels.png"
const PROP_MECH_HEAD_PATH: String = "res://assets/scrap_prop_mech_head.png"
const PROP_TERMINAL_PATH: String = "res://assets/scrap_prop_terminal_console.png"
const PILLAR_TEX_PATH: String = "res://assets/scrap_support_pillar.png"
const STREETLAMP_LIT_PATH: String = "res://assets/scrap_streetlamp_lit.png"
const STREETLAMP_BROKEN_PATH: String = "res://assets/scrap_streetlamp_broken.png"
const WARNING_POST_PATH: String = "res://assets/scrap_warning_post.png"
const SLIDE_DECAL_PATH: String = "res://assets/scrap_slide_ramp_decal.png"

const HEAP_SUBZONES: Array = [
	{"name": "Drop & Zona L1", "x_start": 0.0, "x_end": 620.0},
	{"name": "Zona Industriala (Purple)", "x_start": 620.0, "x_end": 2500.0},
	{"name": "Slide Catwalks", "x_start": 2500.0, "x_end": 5700.0},
	{"name": "Groapa & Zona Laser (L2)", "x_start": 5700.0, "x_end": 7800.0},
	{"name": "Drone Overpass", "x_start": 7800.0, "x_end": 11150.0},
	{"name": "Slide Foundry & Towers", "x_start": 11150.0, "x_end": 14750.0},
	{"name": "Scrap Canyon", "x_start": 14750.0, "x_end": 18850.0},
	{"name": "Boss Clearing", "x_start": 18850.0, "x_end": 19800.0},
]

# Progressive checkpoints ordered monotonically along The Heap
# {id, trigger_x, max_y, respawn, beacon_floor, toast, save_name}
const CHECKPOINTS: Array = [
	{"id": "upper", "trigger_x": 1890.0, "max_y": 465.0, "respawn": Vector2(1910.0, 426.0), "beacon_floor": Vector2(1910.0, 440.0), "toast": "", "save_name": ""},
	{"id": "pre_pit", "trigger_x": 5500.0, "max_y": 465.0, "respawn": Vector2(5560.0, 426.0), "beacon_floor": Vector2(5560.0, 440.0), "toast": "CHECKPOINT: GROAPA", "save_name": ""},
	{"id": "l2", "trigger_x": 6440.0, "max_y": 475.0, "respawn": Vector2(6460.0, 436.0), "beacon_floor": Vector2(6460.0, 450.0), "toast": "CHECKPOINT: ZONA LASER", "save_name": ""},
	{"id": "b1_start", "trigger_x": 7700.0, "max_y": 700.0, "respawn": Vector2(7740.0, 626.0), "beacon_floor": Vector2(7740.0, 640.0), "toast": "CHECKPOINT: DRONE OVERPASS", "save_name": ""},
	{"id": "b1_mid", "trigger_x": 9430.0, "max_y": 465.0, "respawn": Vector2(9460.0, 416.0), "beacon_floor": Vector2(9460.0, 430.0), "toast": "CHECKPOINT: PODUL AERIAN", "save_name": ""},
	{"id": "b2_start", "trigger_x": 10810.0, "max_y": 465.0, "respawn": Vector2(10850.0, 426.0), "beacon_floor": Vector2(10850.0, 440.0), "toast": "CHECKPOINT: SLIDE FOUNDRY", "save_name": ""},
	{"id": "b2_tower", "trigger_x": 12490.0, "max_y": 365.0, "respawn": Vector2(12520.0, 326.0), "beacon_floor": Vector2(12520.0, 340.0), "toast": "CHECKPOINT: TURNUL DE OTEL", "save_name": ""},
	{"id": "b3_start", "trigger_x": 14500.0, "max_y": 465.0, "respawn": Vector2(14540.0, 426.0), "beacon_floor": Vector2(14540.0, 440.0), "toast": "CHECKPOINT: SCRAP CANYON", "save_name": ""},
	{"id": "b3_slide", "trigger_x": 16240.0, "max_y": 475.0, "respawn": Vector2(16280.0, 436.0), "beacon_floor": Vector2(16280.0, 450.0), "toast": "CHECKPOINT: RAMPA FINALA", "save_name": ""},
	{"id": "boss", "trigger_x": 18680.0, "max_y": 700.0, "respawn": Vector2(18740.0, 610.0), "beacon_floor": Vector2(18740.0, 640.0), "toast": "CHECKPOINT SALVAT", "save_name": "The Heap — Pragul Boss"},
]

# Structural support pillars: [x, top_y, bottom_y]
const SUPPORT_PILLARS: Array = [
	[1920.0, 460.0, 780.0],
	[2450.0, 460.0, 780.0],
	[3060.0, 420.0, 530.0],
	[3210.0, 420.0, 530.0],
	[3410.0, 390.0, 530.0],
	[3620.0, 390.0, 530.0],
	[3820.0, 340.0, 760.0],
	[4060.0, 340.0, 760.0],
	[5530.0, 460.0, 760.0],
	[6460.0, 470.0, 760.0],
	[6800.0, 470.0, 760.0],
	[8100.0, 540.0, 780.0],
	[8490.0, 540.0, 780.0],
	[8710.0, 495.0, 640.0],
	[8810.0, 495.0, 640.0],
	[9030.0, 450.0, 640.0],
	[9190.0, 450.0, 640.0],
	[9440.0, 450.0, 780.0],
	[9880.0, 450.0, 780.0],
	[10130.0, 430.0, 960.0],
	[10240.0, 430.0, 960.0],
	[10470.0, 460.0, 960.0],
	[10570.0, 460.0, 960.0],
	[10800.0, 460.0, 780.0],
	[11100.0, 460.0, 780.0],
	[12500.0, 360.0, 780.0],
	[12810.0, 360.0, 780.0],
	[14500.0, 460.0, 780.0],
	[14930.0, 435.0, 570.0],
	[15110.0, 435.0, 570.0],
	[15360.0, 425.0, 570.0],
	[15560.0, 425.0, 570.0],
	[15810.0, 435.0, 570.0],
	[16010.0, 435.0, 570.0],
	[16240.0, 470.0, 780.0],
	[16470.0, 470.0, 780.0],
	[18220.0, 380.0, 640.0],
	[18540.0, 380.0, 640.0],
	[18840.0, 340.0, 640.0],
	[19770.0, 340.0, 640.0],
]

# Varied decorative ground props: [x, floor_y, kind, flip_h]
# Kinds: "junk_large", "junk_small", "barrels", "mech_head", "terminal"
const JUNK_PILES: Array = [
	[435.0, 780.0, "barrels", false],
	[615.0, 780.0, "terminal", false],
	[925.0, 780.0, "mech_head", false],
	[1065.0, 780.0, "junk_small", true],
	[1455.0, 780.0, "barrels", true],
	[2040.0, 440.0, "mech_head", false],
	[2440.0, 440.0, "terminal", true],
	[2730.0, 440.0, "junk_large", true],
	[3120.0, 530.0, "barrels", false],
	[3520.0, 530.0, "mech_head", true],
	[3890.0, 320.0, "terminal", false],
	[4720.0, 666.0, "barrels", false],
	[5060.0, 574.0, "junk_large", false],
	[6040.0, 590.0, "mech_head", true],
	[6730.0, 450.0, "terminal", false],
	[7260.0, 640.0, "junk_large", false],
	[7650.0, 640.0, "barrels", true],
	[8180.0, 520.0, "mech_head", false],
	[8720.0, 640.0, "junk_large", true],
	[9140.0, 640.0, "barrels", false],
	[9490.0, 430.0, "terminal", true],
	[9840.0, 430.0, "mech_head", false],
	[10910.0, 440.0, "barrels", false],
	[12060.0, 690.0, "junk_large", false],
	[12600.0, 340.0, "terminal", true],
	[13780.0, 600.0, "mech_head", false],
	[14290.0, 600.0, "barrels", true],
	[14920.0, 570.0, "junk_large", false],
	[15240.0, 570.0, "terminal", true],
	[15670.0, 570.0, "barrels", false],
	[16040.0, 570.0, "mech_head", true],
	[16360.0, 450.0, "junk_small", false],
	[17420.0, 680.0, "barrels", false],
	[17840.0, 640.0, "terminal", true],
	[18340.0, 640.0, "mech_head", false],
	[18620.0, 640.0, "barrels", true],
	[18920.0, 640.0, "junk_large", false],
	[19680.0, 640.0, "mech_head", true],
]

# Floor-mounted industrial streetlamp poles: [x, floor_y, is_broken, flip_h]
# Broken lamps have shattered glass and emit ZERO light.
const STREET_LAMPS: Array = [
	[245.0, 780.0, false, false],
	[570.0, 780.0, true, false],
	[990.0, 780.0, false, true],
	[1505.0, 780.0, false, false],
	[2180.0, 440.0, false, false],
	[2610.0, 440.0, true, true],
	[3140.0, 530.0, false, false],
	[3560.0, 530.0, true, true],
	[3950.0, 320.0, false, false],
	[4820.0, 666.0, true, false],
	[5560.0, 440.0, false, false],
	[6120.0, 590.0, false, true],
	[6580.0, 450.0, false, false],
	[7440.0, 640.0, true, false],
	[8290.0, 520.0, false, false],
	[8960.0, 640.0, true, true],
	[9660.0, 430.0, false, false],
	[10930.0, 440.0, false, true],
	[12240.0, 690.0, true, false],
	[12650.0, 340.0, false, false],
	[14140.0, 600.0, true, true],
	[14580.0, 440.0, false, false],
	[15040.0, 570.0, false, false],
	[15920.0, 570.0, true, true],
	[16350.0, 450.0, false, false],
	[17540.0, 680.0, true, false],
	[18260.0, 640.0, false, false],
	[18540.0, 640.0, true, true],
	[18860.0, 640.0, false, false],
	[19350.0, 640.0, false, false],
	[19740.0, 640.0, false, true],
]

# Parkour / slide landmark warning posts: [x, floor_y]
const WARNING_POSTS: Array = [
	[2860.0, 440.0],
	[3830.0, 320.0],
	[4105.0, 320.0],
	[5675.0, 440.0],
	[7780.0, 640.0],
	[11120.0, 440.0],
	[12835.0, 340.0],
	[14720.0, 440.0],
	[16495.0, 450.0],
]

# Downhill slide chutes for slide_ramp_decal chevrons & animated highlights: [start_vec, end_vec]
const SLIDE_RAMPS: Array = [
	[Vector2(4120.0, 320.0), Vector2(4640.0, 574.0)],
	[Vector2(11150.0, 440.0), Vector2(11650.0, 690.0)],
	[Vector2(12860.0, 340.0), Vector2(13380.0, 600.0)],
	[Vector2(16520.0, 450.0), Vector2(17040.0, 700.0)],
]

# Catenary hanging power cables: [p1, p2, sag]
const POWER_CABLES: Array = [
	[Vector2(70.0, 260.0), Vector2(520.0, 532.0), 48.0],
	[Vector2(1770.0, 420.0), Vector2(2180.0, 315.0), 36.0],
	[Vector2(2180.0, 315.0), Vector2(2860.0, 385.0), 42.0],
	[Vector2(3130.0, 290.0), Vector2(3515.0, 260.0), 34.0],
	[Vector2(3515.0, 260.0), Vector2(3950.0, 210.0), 38.0],
	[Vector2(5560.0, 325.0), Vector2(6205.0, 240.0), 46.0],
	[Vector2(6405.0, 240.0), Vector2(6820.0, 330.0), 36.0],
	[Vector2(7440.0, 505.0), Vector2(8290.0, 395.0), 54.0],
	[Vector2(8290.0, 395.0), Vector2(9080.0, 320.0), 50.0],
	[Vector2(9080.0, 320.0), Vector2(9660.0, 310.0), 42.0],
	[Vector2(9660.0, 310.0), Vector2(10185.0, 310.0), 48.0],
	[Vector2(10185.0, 310.0), Vector2(10910.0, 320.0), 52.0],
	[Vector2(12350.0, 320.0), Vector2(12650.0, 225.0), 32.0],
	[Vector2(12650.0, 225.0), Vector2(13120.0, 340.0), 40.0],
	[Vector2(13960.0, 442.0), Vector2(14580.0, 325.0), 42.0],
	[Vector2(14580.0, 325.0), Vector2(15020.0, 330.0), 34.0],
	[Vector2(15020.0, 330.0), Vector2(15460.0, 320.0), 36.0],
	[Vector2(15460.0, 320.0), Vector2(15910.0, 330.0), 36.0],
	[Vector2(15910.0, 330.0), Vector2(16350.0, 330.0), 34.0],
	[Vector2(17540.0, 545.0), Vector2(18260.0, 500.0), 44.0],
	[Vector2(18260.0, 500.0), Vector2(18540.0, 500.0), 28.0],
	[Vector2(18540.0, 500.0), Vector2(18840.0, 465.0), 30.0],
	[Vector2(18840.0, 465.0), Vector2(19350.0, 445.0), 44.0],
	[Vector2(19350.0, 445.0), Vector2(19740.0, 465.0), 38.0],
]

# Decorative rusted horizontal pipe runs: [x1, x2, y]
const PIPE_RUNS: Array = [
	[240.0, 1740.0, 792.0],
	[1900.0, 2890.0, 452.0],
	[2950.0, 3700.0, 542.0],
	[5960.0, 6390.0, 602.0],
	[7200.0, 7770.0, 652.0],
	[8070.0, 8510.0, 532.0],
	[8570.0, 9350.0, 652.0],
	[9420.0, 9910.0, 442.0],
	[12010.0, 12320.0, 702.0],
	[13730.0, 14330.0, 612.0],
	[14780.0, 16140.0, 582.0],
	[17770.0, 19780.0, 652.0],
]

# Truss / riveted girder undersides under key floating decks: [Rect2]
const GIRDER_TRUSSES: Array = [
	Rect2(3016.0, 420.0, 230.0, 14.0),
	Rect2(3366.0, 390.0, 300.0, 14.0),
	Rect2(8670.0, 495.0, 180.0, 14.0),
	Rect2(8990.0, 450.0, 240.0, 14.0),
	Rect2(10095.0, 430.0, 180.0, 14.0),
	Rect2(10435.0, 460.0, 170.0, 14.0),
	Rect2(14880.0, 435.0, 280.0, 14.0),
	Rect2(15310.0, 425.0, 300.0, 14.0),
	Rect2(15760.0, 435.0, 300.0, 14.0),
]

@onready var player: CharacterBody2D = $Player
@onready var loot_crate: Area2D = $LootCrateL1
@onready var heal_gate: StaticBody2D = $HealGate
@onready var heal_gate_col: CollisionShape2D = $HealGate/CollisionShape2D
@onready var heal_gate_label: Label = $HealGate/GateLabel
@onready var broken_mound_sprite: Sprite2D = $BrokenRobotsMound
@onready var floating_platform_sprite: Sprite2D = $FloatingPlatform/Sprite2D
@onready var boss_crusher: Node = get_node_or_null("BossCrusher")
@onready var tut_dash: Node = get_node_or_null("TutorialDash")
@onready var tut_melee: Node = get_node_or_null("TutorialMelee")

var heal_gate_unlocked: bool = false
var _reached_checkpoints: Dictionary = {}
var _has_pillar_tex: bool = false
var _has_junk_large_tex: bool = false
var _has_junk_small_tex: bool = false
var _has_barrels_tex: bool = false
var _has_mech_head_tex: bool = false
var _has_terminal_tex: bool = false
var _has_lamp_tex: bool = false
var _has_warning_tex: bool = false
var _has_slide_decal_tex: bool = false
var _props_root: Node2D = null

func _load_texture_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path) as Texture2D
		if loaded != null:
			return loaded
	if FileAccess.file_exists(res_path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

func _ready() -> void:
	add_to_group("the_heap_controller")
	_configure_player_bounds()
	_configure_boss_arena()
	_apply_heap_textures()
	_spawn_visual_props()
	_refresh_dynamic_prompts()

	if GameManager.has_signal("bandage_used"):
		GameManager.connect("bandage_used", _on_bandage_used)
	GameManager.player_health_changed.connect(_on_player_health_changed)
	GameManager.keybinds_updated.connect(_refresh_dynamic_prompts)

	if loot_crate and loot_crate.has_signal("crate_opened"):
		loot_crate.connect("crate_opened", _on_l1_crate_opened)

	# Unlock immediately if loaded save already healed or passed L1
	if bool(GameManager.get("heap_bandage_healed")) or (player and player.global_position.x > 520.0):
		_unlock_heal_gate(true)

	# Pre-mark checkpoints already passed when loading a mid-level save
	if player:
		for cp in CHECKPOINTS:
			if player.global_position.x >= float(cp["trigger_x"]):
				_reached_checkpoints[str(cp["id"])] = true

	# Keep upcoming bonus bandage crates unopened on mid-level save reloads
	# (LootCrate._ready marks crates open if heap_bandage_healed is true)
	_reset_upcoming_bonus_crates()

func _reset_upcoming_bonus_crates() -> void:
	for child in get_children():
		if not (child is Area2D) or not ("show_heal_tutorial" in child) or not ("is_opened" in child):
			continue
		if bool(child.get("show_heal_tutorial")):
			continue
		if player == null or player.global_position.x < child.global_position.x:
			child.set("is_opened", false)
			if child.has_method("_apply_texture"):
				child.call("_apply_texture", false)

func get_heap_progress(player_x: float) -> Dictionary:
	var ratio: float = clampf(player_x / BOSS_ARENA_LEFT, 0.0, 1.0)
	var current_name: String = str(HEAP_SUBZONES[0]["name"])
	for sz in HEAP_SUBZONES:
		if player_x >= float(sz["x_start"]):
			current_name = str(sz["name"])
	return {
		"ratio": ratio,
		"subzone_name": current_name,
		"subzones": HEAP_SUBZONES.duplicate(true)
	}

func _configure_player_bounds() -> void:
	if not player:
		return
	if player.has_method("configure_level_bounds"):
		player.call("configure_level_bounds", LEVEL_LEFT, LEVEL_RIGHT, LEVEL_TOP, LEVEL_BOTTOM, VOID_Y, false)
	else:
		var cam: Camera2D = player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.limit_left = LEVEL_LEFT
			cam.limit_right = LEVEL_RIGHT
			cam.limit_top = LEVEL_TOP
			cam.limit_bottom = LEVEL_BOTTOM
			cam.reset_smoothing()

	# Keep drop-in spawn on fresh start, but set respawn on solid ground so death never re-hurts player
	if player.global_position.x < 240.0 and "respawn_position" in player:
		player.set("respawn_position", SPAWN_GROUND_POS)

func _configure_boss_arena() -> void:
	if not boss_crusher:
		return
	if "arena_left" in boss_crusher:
		boss_crusher.set("arena_left", BOSS_ARENA_LEFT)
	if "arena_right" in boss_crusher:
		boss_crusher.set("arena_right", BOSS_ARENA_RIGHT)
	if "floor_y" in boss_crusher:
		boss_crusher.set("floor_y", BOSS_FLOOR_Y)
	if "boss_standing_y" in boss_crusher:
		boss_crusher.set("boss_standing_y", BOSS_STANDING_Y)
	if "trigger_x" in boss_crusher:
		boss_crusher.set("trigger_x", BOSS_TRIGGER_X)
	if "dormant_pos" in boss_crusher:
		boss_crusher.set("dormant_pos", BOSS_DORMANT_POS)
	if "boss_checkpoint" in boss_crusher:
		boss_crusher.set("boss_checkpoint", BOSS_CHECKPOINT_POS)

func _apply_heap_textures() -> void:
	if broken_mound_sprite and ResourceLoader.exists(MOUND_TEX_PATH):
		broken_mound_sprite.texture = load(MOUND_TEX_PATH)

	var plat_tex: Texture2D = load(PLATFORM_TILE_PATH) if ResourceLoader.exists(PLATFORM_TILE_PATH) else null
	if floating_platform_sprite and plat_tex:
		floating_platform_sprite.texture = plat_tex
		floating_platform_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		floating_platform_sprite.region_enabled = true

	var plats_root: Node = get_node_or_null("FloatingPlatforms")
	if plats_root and plat_tex:
		for plat in plats_root.get_children():
			var sp: Sprite2D = plat.get_node_or_null("Sprite2D") as Sprite2D
			if sp:
				sp.texture = plat_tex
				sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
				sp.region_enabled = true

	if ResourceLoader.exists(FLOOR_TILE_PATH):
		var floor_tex: Texture2D = load(FLOOR_TILE_PATH)
		var strips_root: Node = get_node_or_null("FloorTileStrips")
		if strips_root and floor_tex:
			for child in strips_root.get_children():
				if child is Sprite2D:
					var sp := child as Sprite2D
					sp.texture = floor_tex
					sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
					sp.region_enabled = true

func _spawn_visual_props() -> void:
	_props_root = Node2D.new()
	_props_root.name = "VisualProps"
	_props_root.z_index = -1
	add_child(_props_root)

	var pillar_tex: Texture2D = _load_texture_safe(PILLAR_TEX_PATH)
	var junk_lg_tex: Texture2D = _load_texture_safe(JUNK_LARGE_PATH)
	var junk_sm_tex: Texture2D = _load_texture_safe(JUNK_SMALL_PATH)
	var barrels_tex: Texture2D = _load_texture_safe(PROP_BARRELS_PATH)
	var mech_head_tex: Texture2D = _load_texture_safe(PROP_MECH_HEAD_PATH)
	var terminal_tex: Texture2D = _load_texture_safe(PROP_TERMINAL_PATH)
	var lamp_lit_tex: Texture2D = _load_texture_safe(STREETLAMP_LIT_PATH)
	var lamp_broken_tex: Texture2D = _load_texture_safe(STREETLAMP_BROKEN_PATH)
	var warn_tex: Texture2D = _load_texture_safe(WARNING_POST_PATH)
	var decal_tex: Texture2D = _load_texture_safe(SLIDE_DECAL_PATH)

	_has_pillar_tex = pillar_tex != null
	_has_junk_large_tex = junk_lg_tex != null
	_has_junk_small_tex = junk_sm_tex != null
	_has_barrels_tex = barrels_tex != null
	_has_mech_head_tex = mech_head_tex != null
	_has_terminal_tex = terminal_tex != null
	_has_lamp_tex = (lamp_lit_tex != null and lamp_broken_tex != null)
	_has_warning_tex = warn_tex != null
	_has_slide_decal_tex = decal_tex != null

	# 1. Structural steel support pillars (vertically tiled)
	if pillar_tex:
		for p in SUPPORT_PILLARS:
			var px: float = float(p[0])
			var top_y: float = float(p[1])
			var bot_y: float = float(p[2])
			var h: float = maxf(16.0, bot_y - top_y)
			var sp := Sprite2D.new()
			sp.texture = pillar_tex
			sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			sp.region_enabled = true
			sp.region_rect = Rect2(0.0, 0.0, 32.0, h)
			sp.position = Vector2(px, top_y + h * 0.5)
			sp.z_index = -2
			_props_root.add_child(sp)

	# 2. Varied decorative ground props (junk mounds, barrels, broken mech head, abandoned terminal)
	for jp in JUNK_PILES:
		var kind: String = str(jp[2])
		var tex: Texture2D = null
		var half_h: float = 18.0
		match kind:
			"junk_large":
				tex = junk_lg_tex
				half_h = 28.0
			"junk_small":
				tex = junk_sm_tex
				half_h = 14.0
			"barrels":
				tex = barrels_tex
				half_h = 18.0
			"mech_head":
				tex = mech_head_tex
				half_h = 22.0
			"terminal":
				tex = terminal_tex
				half_h = 25.0
		if tex:
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.flip_h = bool(jp[3])
			sp.position = Vector2(float(jp[0]), float(jp[1]) - half_h + 2.0)
			sp.z_index = -1
			_props_root.add_child(sp)

	# 3. Industrial pole-mounted streetlamps (intact lit & broken unlit)
	if lamp_lit_tex and lamp_broken_tex:
		for lp in STREET_LAMPS:
			var lx: float = float(lp[0])
			var floor_y: float = float(lp[1])
			var is_broken: bool = bool(lp[2])
			var flip_h: bool = bool(lp[3])
			var sp := Sprite2D.new()
			sp.texture = lamp_broken_tex if is_broken else lamp_lit_tex
			sp.flip_h = flip_h
			# Base of 140px tall pole sits flush on floor_y
			sp.position = Vector2(lx, floor_y - 70.0)
			sp.z_index = -1
			_props_root.add_child(sp)

	# 4. Warning posts at parkour & slide starts
	if warn_tex:
		for wp in WARNING_POSTS:
			var sp := Sprite2D.new()
			sp.texture = warn_tex
			sp.position = Vector2(float(wp[0]), float(wp[1]) - 22.0)
			sp.z_index = -1
			_props_root.add_child(sp)

	# 5. Slide ramp directional chevron decals along every downhill slide chute
	if decal_tex:
		for ramp in SLIDE_RAMPS:
			var a: Vector2 = ramp[0]
			var b: Vector2 = ramp[1]
			var angle: float = (b - a).angle()
			var normal: Vector2 = Vector2(-(b.y - a.y), b.x - a.x).normalized()
			if normal.y > 0.0:
				normal = -normal
			for frac in [0.16, 0.38, 0.60, 0.82]:
				var pos: Vector2 = a.lerp(b, frac) + normal * 6.0
				var sp := Sprite2D.new()
				sp.texture = decal_tex
				sp.position = pos
				sp.rotation = angle
				sp.z_index = 0
				_props_root.add_child(sp)

func _refresh_dynamic_prompts() -> void:
	var heal_key: String = GameManager.get_action_binding_text("heal")
	var inv_key: String = GameManager.get_action_binding_text("inventory")
	var dash_key: String = GameManager.get_action_binding_text("dash")
	var melee_key: String = GameManager.get_action_binding_text("attack_melee")

	if heal_gate_label and not heal_gate_unlocked:
		heal_gate_label.text = "VINDECA-TE [%s] / [%s]\nPENTRU A CONTINUA" % [heal_key, inv_key]

	if tut_dash:
		tut_dash.set("prompt_key", "[%s] CYBER DASH" % dash_key)
		tut_dash.set("prompt_action", "Sari + [%s] Dash in aer\npentru a trece prapastia!" % dash_key)
		var kl: Label = tut_dash.get_node_or_null("Panel/KeyLabel")
		var al: Label = tut_dash.get_node_or_null("Panel/ActionLabel")
		if kl:
			kl.text = str(tut_dash.get("prompt_key"))
		if al:
			al.text = str(tut_dash.get("prompt_action"))

	if tut_melee:
		tut_melee.set("prompt_key", "[%s]" % melee_key)
		var mkl: Label = tut_melee.get_node_or_null("Panel/KeyLabel")
		if mkl:
			mkl.text = str(tut_melee.get("prompt_key"))

func _on_l1_crate_opened() -> void:
	if GameManager.player_hp >= GameManager.player_max_hp:
		_unlock_heal_gate(false)

func _on_bandage_used() -> void:
	_unlock_heal_gate(false)

func _on_player_health_changed(hp: float, max_hp: float) -> void:
	if heal_gate_unlocked:
		return
	if loot_crate and bool(loot_crate.get("is_opened")) and hp >= max_hp:
		_unlock_heal_gate(false)

func _unlock_heal_gate(instant: bool) -> void:
	if heal_gate_unlocked:
		return
	heal_gate_unlocked = true
	if heal_gate_col:
		heal_gate_col.set_deferred("disabled", true)
	if heal_gate:
		if instant:
			heal_gate.visible = false
		else:
			if heal_gate_label:
				heal_gate_label.text = "BARIERA DEZACTIVATA!"
				heal_gate_label.add_theme_color_override("font_color", Color(0.28, 0.98, 0.58, 1.0))
			var tw := create_tween()
			tw.tween_property(heal_gate, "modulate:a", 0.0, 0.55)
			tw.tween_callback(func(): heal_gate.visible = false)
	queue_redraw()

func _physics_process(_dt: float) -> void:
	if not is_instance_valid(player):
		return

	if not heal_gate_unlocked and bool(GameManager.get("heap_bandage_healed")):
		_unlock_heal_gate(false)

	var px: float = player.global_position.x
	var py: float = player.global_position.y
	for cp in CHECKPOINTS:
		var cid: String = str(cp["id"])
		if _reached_checkpoints.has(cid):
			continue
		if px >= float(cp["trigger_x"]) and py <= float(cp["max_y"]):
			_reached_checkpoints[cid] = true
			var respawn_pt: Vector2 = cp["respawn"]
			if "respawn_position" in player:
				player.set("respawn_position", respawn_pt)
			var save_name: String = str(cp["save_name"])
			if save_name != "":
				GameManager.save_game(GameManager.current_save_slot, save_name)
			var toast: String = str(cp["toast"])
			if toast != "":
				_spawn_checkpoint_toast(respawn_pt + Vector2(0.0, -28.0), toast)

	queue_redraw()

func _spawn_checkpoint_toast(world_pos: Vector2, text_msg: String) -> void:
	var lbl := Label.new()
	lbl.text = text_msg
	lbl.position = world_pos + Vector2(-82.0, -24.0)
	lbl.z_index = 25
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.28, 0.96, 0.62, 1.0))
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y - 24.0, 1.45)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 1.45)
	tw.tween_callback(lbl.queue_free)

func _draw() -> void:
	var t_sec: float = Time.get_ticks_msec() / 1000.0
	var font: Font = ThemeDB.fallback_font
	var cam_x: float = player.global_position.x if is_instance_valid(player) else 480.0
	var vis_min_x: float = cam_x - 1050.0
	var vis_max_x: float = cam_x + 1050.0

	# 1. Rusted horizontal industrial pipe runs (camera-culled)
	for pr in PIPE_RUNS:
		var x1: float = float(pr[0])
		var x2: float = float(pr[1])
		if x2 < vis_min_x or x1 > vis_max_x:
			continue
		var py: float = float(pr[2])
		var cx1: float = maxf(x1, vis_min_x)
		var cx2: float = minf(x2, vis_max_x)
		draw_line(Vector2(cx1, py), Vector2(cx2, py), Color(0.26, 0.19, 0.15, 0.85), 5.0)
		draw_line(Vector2(cx1, py - 1.5), Vector2(cx2, py - 1.5), Color(0.46, 0.34, 0.24, 0.65), 1.5)
		var joint_x: float = ceilf(cx1 / 120.0) * 120.0
		while joint_x <= cx2:
			draw_rect(Rect2(joint_x - 3.0, py - 4.0, 6.0, 8.0), Color(0.18, 0.14, 0.12, 0.95), true)
			joint_x += 120.0

	# 2. Procedural fallback for support pillars if PNG not yet imported
	if not _has_pillar_tex:
		for p in SUPPORT_PILLARS:
			var px: float = float(p[0])
			if px < vis_min_x or px > vis_max_x:
				continue
			var top_y: float = float(p[1])
			var bot_y: float = float(p[2])
			draw_rect(Rect2(px - 14.0, top_y, 28.0, bot_y - top_y), Color(0.14, 0.16, 0.2, 0.92), true)
			draw_rect(Rect2(px - 14.0, top_y, 28.0, bot_y - top_y), Color(0.32, 0.27, 0.22, 0.85), false, 1.5)
			var sy: float = top_y + 8.0
			while sy < bot_y - 20.0:
				draw_line(Vector2(px - 11.0, sy), Vector2(px + 11.0, sy + 20.0), Color(0.26, 0.22, 0.18, 0.75), 1.5)
				draw_line(Vector2(px + 11.0, sy), Vector2(px - 11.0, sy + 20.0), Color(0.26, 0.22, 0.18, 0.75), 1.5)
				sy += 28.0

	# 3. Procedural fallbacks for ground props & warning posts if PNGs not yet loaded
	if not (_has_junk_large_tex and _has_junk_small_tex and _has_barrels_tex and _has_mech_head_tex and _has_terminal_tex):
		for jp in JUNK_PILES:
			var jx: float = float(jp[0])
			if jx < vis_min_x or jx > vis_max_x:
				continue
			var kind: String = str(jp[2])
			var has_it: bool = (kind == "junk_large" and _has_junk_large_tex) \
				or (kind == "junk_small" and _has_junk_small_tex) \
				or (kind == "barrels" and _has_barrels_tex) \
				or (kind == "mech_head" and _has_mech_head_tex) \
				or (kind == "terminal" and _has_terminal_tex)
			if has_it:
				continue
			var jy: float = float(jp[1])
			var w: float = 56.0 if kind == "junk_large" else 28.0
			var h: float = 34.0 if kind == "junk_large" else 22.0
			var poly := PackedVector2Array([
				Vector2(jx - w, jy),
				Vector2(jx - w * 0.65, jy - h * 0.7),
				Vector2(jx - w * 0.1, jy - h),
				Vector2(jx + w * 0.45, jy - h * 0.78),
				Vector2(jx + w, jy),
			])
			draw_colored_polygon(poly, Color(0.22, 0.17, 0.14, 0.95))
			draw_polyline(poly, Color(0.45, 0.33, 0.23, 0.85), 1.5)

	if not _has_warning_tex:
		for wp in WARNING_POSTS:
			var wx: float = float(wp[0])
			if wx < vis_min_x or wx > vis_max_x:
				continue
			var wy: float = float(wp[1])
			draw_rect(Rect2(wx - 3.0, wy - 42.0, 6.0, 42.0), Color(0.24, 0.25, 0.28, 1.0), true)
			draw_rect(Rect2(wx - 11.0, wy - 42.0, 22.0, 14.0), Color(0.95, 0.68, 0.12, 0.95), true)
			draw_rect(Rect2(wx - 11.0, wy - 42.0, 22.0, 14.0), Color(0.08, 0.08, 0.1, 1.0), false, 1.5)

	# 4. Riveted girder trusses under floating catwalks & bridges (camera-culled)
	for r in GIRDER_TRUSSES:
		if r.position.x + r.size.x < vis_min_x or r.position.x > vis_max_x:
			continue
		draw_rect(r, Color(0.12, 0.14, 0.18, 0.95), true)
		draw_rect(r, Color(0.32, 0.36, 0.42, 0.85), false, 1.5)
		var tx: float = r.position.x + 4.0
		var end_x: float = r.position.x + r.size.x - 14.0
		while tx < end_x:
			draw_line(Vector2(tx, r.position.y + 1.0), Vector2(tx + 14.0, r.position.y + r.size.y - 1.0), Color(0.24, 0.28, 0.34, 0.85), 1.5)
			draw_line(Vector2(tx + 14.0, r.position.y + 1.0), Vector2(tx, r.position.y + r.size.y - 1.0), Color(0.24, 0.28, 0.34, 0.85), 1.5)
			tx += 22.0

	# 5. Hanging catenary power cables (camera-culled)
	for cb in POWER_CABLES:
		var p1: Vector2 = cb[0]
		var p2: Vector2 = cb[1]
		if maxf(p1.x, p2.x) < vis_min_x or minf(p1.x, p2.x) > vis_max_x:
			continue
		var sag: float = float(cb[2]) + sin(t_sec * 1.4 + p1.x * 0.01) * 2.0
		var pts := PackedVector2Array()
		for i in range(9):
			var u: float = float(i) / 8.0
			var pt: Vector2 = p1.lerp(p2, u)
			pt.y += 4.0 * sag * u * (1.0 - u)
			pts.append(pt)
		draw_polyline(pts, Color(0.08, 0.1, 0.14, 0.88), 2.2)
		draw_polyline(pts, Color(0.24, 0.28, 0.34, 0.45), 1.0)

	# 6. Animated glowing slide chevrons along all 4 downhill slide chutes
	for ramp in SLIDE_RAMPS:
		var a: Vector2 = ramp[0]
		var b: Vector2 = ramp[1]
		if b.x < vis_min_x or a.x > vis_max_x:
			continue
		var dir: Vector2 = (b - a).normalized()
		var nrm: Vector2 = Vector2(-dir.y, dir.x)
		if nrm.y > 0.0:
			nrm = -nrm
		# Brushed slide guide rail line
		draw_line(a + nrm * 2.0, b + nrm * 2.0, Color(0.95, 0.62, 0.14, 0.72), 2.5)
		for idx in range(5):
			var frac: float = fmod(0.1 + float(idx) * 0.2 + t_sec * 0.35, 0.95)
			var c: Vector2 = a.lerp(b, frac) + nrm * 11.0
			var tip: Vector2 = c + dir * 10.0
			var w1: Vector2 = c - dir * 5.0 + nrm * 6.0
			var w2: Vector2 = c - dir * 5.0 - nrm * 6.0
			var alpha: float = 0.45 + 0.45 * sin(t_sec * 6.0 - float(idx) * 0.9)
			draw_polyline(PackedVector2Array([w1, tip, w2]), Color(1.0, 0.68, 0.16, alpha), 2.2)

	# 7. Warm flickering amber light halos ONLY for intact pole-mounted streetlamps
	# (Broken lamps have shattered lanterns and emit NO light!)
	for lp in STREET_LAMPS:
		var lx: float = float(lp[0])
		if lx < vis_min_x or lx > vis_max_x:
			continue
		var floor_y: float = float(lp[1])
		var is_broken: bool = bool(lp[2])
		var flip_h: bool = bool(lp[3])
		var arm_dx: float = -11.0 if flip_h else 11.0
		var pole_x: float = lx + (8.0 if flip_h else -8.0)
		var bulb_pt := Vector2(lx + arm_dx, floor_y - 107.0)
		if not _has_lamp_tex:
			draw_line(Vector2(pole_x, floor_y), Vector2(pole_x, floor_y - 124.0), Color(0.2, 0.23, 0.29, 0.95), 4.0)
			draw_line(Vector2(pole_x, floor_y - 124.0), Vector2(bulb_pt.x, floor_y - 124.0), Color(0.26, 0.28, 0.34, 0.95), 2.5)
			draw_rect(Rect2(bulb_pt.x - 5.0, bulb_pt.y - 6.0, 10.0, 12.0), Color(0.16, 0.18, 0.22, 0.95) if is_broken else Color(0.95, 0.72, 0.26, 0.95), true)
		if is_broken:
			continue
		var flicker: float = 0.78 + 0.16 * sin(t_sec * 7.5 + lx * 0.03) + 0.06 * sin(t_sec * 19.0 + floor_y)
		draw_circle(bulb_pt, 54.0, Color(1.0, 0.62, 0.18, 0.06 * flicker))
		draw_circle(bulb_pt, 26.0, Color(1.0, 0.74, 0.28, 0.13 * flicker))
		draw_circle(bulb_pt, 5.0, Color(1.0, 0.92, 0.6, 0.88 * flicker))

	# 8. Zone 1 Drop-In Chute industrial framing rails (x=70 & x=210)
	if vis_min_x <= 240.0:
		draw_rect(Rect2(60, 180, 20, 440), Color(0.14, 0.16, 0.2, 0.96), true)
		draw_rect(Rect2(200, 180, 20, 440), Color(0.14, 0.16, 0.2, 0.96), true)
		draw_rect(Rect2(60, 180, 20, 440), Color(0.42, 0.34, 0.24, 0.9), false, 2.0)
		draw_rect(Rect2(200, 180, 20, 440), Color(0.42, 0.34, 0.24, 0.9), false, 2.0)

		# Fallback Broken Robot Mound silhouette if PNG isn't imported yet
		if broken_mound_sprite and broken_mound_sprite.texture == null:
			var mound_poly := PackedVector2Array([
				Vector2(84, 780), Vector2(102, 750), Vector2(130, 740),
				Vector2(158, 744), Vector2(182, 756), Vector2(196, 780)
			])
			draw_colored_polygon(mound_poly, Color(0.32, 0.24, 0.18, 1.0))
			draw_polyline(mound_poly, Color(0.55, 0.42, 0.3, 1.0), 2.0)

	# 9. L1 Heal Gate Glowing Energy Laser Barrier (x = 520, y = 540..780)
	if not heal_gate_unlocked and vis_min_x <= 560.0 and vis_max_x >= 480.0:
		var pulse: float = 0.65 + 0.3 * sin(t_sec * 8.0)
		draw_line(Vector2(520, 540), Vector2(520, 780), Color(1.0, 0.28, 0.16, pulse * 0.45), 14.0)
		draw_line(Vector2(520, 540), Vector2(520, 780), Color(1.0, 0.48, 0.18, pulse), 4.0)
		draw_line(Vector2(520, 540), Vector2(520, 780), Color(1.0, 0.92, 0.65, pulse), 1.5)
		draw_rect(Rect2(508, 532, 24, 12), Color(0.18, 0.2, 0.24, 1.0), true)
		draw_rect(Rect2(508, 772, 24, 10), Color(0.18, 0.2, 0.24, 1.0), true)

	# 10. Zone 1 Barricade Steel Lintel Beam (x = 1592..1628, y = 420..716)
	if vis_min_x <= 1650.0 and vis_max_x >= 1570.0:
		draw_rect(Rect2(1592, 420, 36, 296), Color(0.13, 0.15, 0.19, 1.0), true)
		draw_rect(Rect2(1592, 420, 36, 296), Color(0.32, 0.36, 0.42, 1.0), false, 2.0)
		for gy in range(440, 705, 28):
			draw_line(Vector2(1596, gy), Vector2(1624, gy + 16), Color(0.24, 0.28, 0.34, 0.8), 2.0)

	# 11. Gauntlet B3 Barricade Steel Lintel (x = 15762..15798, y = 435..506)
	if vis_min_x <= 15830.0 and vis_max_x >= 15740.0:
		draw_rect(Rect2(15762, 435, 36, 71), Color(0.13, 0.15, 0.19, 1.0), true)
		draw_rect(Rect2(15762, 435, 36, 71), Color(0.32, 0.36, 0.42, 1.0), false, 2.0)
		for gy in range(444, 498, 22):
			draw_line(Vector2(15766, gy), Vector2(15794, gy + 12), Color(0.24, 0.28, 0.34, 0.8), 2.0)

	# 12. Zone 2 Overhead Dash-Gap Steel Bulkhead Beam (shifted +3200 -> x = 6200..6410, y = 217..397)
	if vis_min_x <= 6450.0 and vis_max_x >= 6160.0:
		draw_rect(Rect2(6200, 217, 210, 180), Color(0.11, 0.14, 0.19, 1.0), true)
		draw_rect(Rect2(6200, 217, 210, 180), Color(0.36, 0.44, 0.52, 1.0), false, 2.0)
		for gy in range(237, 385, 36):
			draw_line(Vector2(6204, gy), Vector2(6406, gy), Color(0.18, 0.22, 0.28, 0.9), 2.0)
		for gx in range(6212, 6400, 32):
			draw_line(Vector2(gx, 221), Vector2(gx + 18, 393), Color(0.22, 0.28, 0.35, 0.75), 2.0)
		draw_line(Vector2(6202, 395), Vector2(6408, 395), Color(0.95, 0.65, 0.12, 0.85), 2.5)

	# Fallback Floating Platform visual if PNG isn't imported yet
	if floating_platform_sprite and floating_platform_sprite.texture == null:
		if vis_min_x <= 6240.0 and vis_max_x >= 6100.0:
			draw_rect(Rect2(6120, 490, 96, 20), Color(0.24, 0.29, 0.35, 1.0), true)
			draw_rect(Rect2(6120, 490, 96, 20), Color(0.22, 0.78, 0.96, 0.9), false, 2.0)

	# 13. Checkpoint Beacons along The Heap (NO red boss delimitation line!)
	var cp_pulse: float = 0.55 + 0.4 * sin(t_sec * 5.0)
	for cp in CHECKPOINTS:
		var cid: String = str(cp["id"])
		if cid == "upper":
			continue
		var bf: Vector2 = cp["beacon_floor"]
		if bf.x < vis_min_x or bf.x > vis_max_x:
			continue
		var reached: bool = _reached_checkpoints.has(cid)
		var cp_col := Color(0.24, 0.96, 0.58, 0.95) if reached else Color(0.22, 0.76, 0.98, 0.82)
		draw_rect(Rect2(bf.x - 6.0, bf.y - 46.0, 12.0, 46.0), Color(0.16, 0.2, 0.26, 1.0), true)
		draw_rect(Rect2(bf.x - 6.0, bf.y - 46.0, 12.0, 46.0), cp_col, false, 1.5)
		draw_circle(Vector2(bf.x, bf.y - 52.0), 5.5, Color(cp_col.r, cp_col.g, cp_col.b, cp_pulse))
		if font:
			draw_string(font, Vector2(bf.x - 32.0, bf.y - 64.0), "CHECKPOINT", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, cp_col)

	# 14. Natural Atmospheric Steel Overhead Arch Frame at Boss Clearing (NO red warning line!)
	if vis_max_x >= 18780.0:
		draw_rect(Rect2(18825.0, 326.0, 960.0, 18.0), Color(0.12, 0.14, 0.18, 0.92), true)
		draw_rect(Rect2(18825.0, 326.0, 960.0, 18.0), Color(0.32, 0.34, 0.38, 0.75), false, 1.5)
		for bx in range(18845, 19765, 40):
			draw_line(Vector2(bx, 328.0), Vector2(bx + 24.0, 342.0), Color(0.24, 0.26, 0.3, 0.7), 1.5)

	# 15. Subtle drifting ambient dust & foundry embers (camera-local, zero allocations)
	var base_cell: int = int(floorf(cam_x / 90.0))
	for i in range(base_cell - 7, base_cell + 8):
		var seed_v: float = float(i) * 1.6180339
		var px: float = float(i) * 90.0 + fmod(t_sec * (14.0 + fmod(absf(seed_v * 17.0), 12.0)) + seed_v * 53.0, 90.0)
		var py: float = 220.0 + fmod(absf(sin(seed_v * 3.7)) * 480.0 + sin(t_sec * 0.9 + seed_v) * 24.0, 520.0)
		var is_ember: bool = (i % 3 == 0) and (px > 10700.0)
		var p_col := Color(1.0, 0.56, 0.16, 0.42) if is_ember else Color(0.75, 0.78, 0.84, 0.22)
		draw_circle(Vector2(px, py), 1.8 if is_ember else 1.4, p_col)
