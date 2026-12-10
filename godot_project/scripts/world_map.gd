extends CanvasLayer
class_name WorldMapUI
# world_map.gd - Interactive Capsule World Map Overlay for Scrapborn
# Matches the 7-sector + Underground Tunnel + Uncharted Corrupted Zone topology.

const MAP_BG_PATH: String = "res://assets/world_map_bg.png"
const FONT_REG_PATH: String = "res://assets/ui_font.tres"
const FONT_BOLD_PATH: String = "res://assets/ui_font_bold.tres"

const CAP_U: float = 0.20

var _font_reg: Font = null
var _font_bold: Font = null
var _bg_tex: Texture2D = null
var _bg_checked: bool = false

var _is_open: bool = false
var _was_paused_before_open: bool = false
var _anim_time: float = 0.0

var _hovered_id: String = ""
var _selected_id: String = "the_heap"

# UI references
var _root_ctrl: Control = null
var _map_canvas: Control = null
var _lbl_zone_title: Label = null
var _lbl_status_badge: Label = null
var _status_pill: PanelContainer = null
var _lbl_zone_desc: Label = null
var _lbl_connections: RichTextLabel = null
var _lbl_right_hdr: Label = null
var _right_info_vbox: VBoxContainer = null

# Live Heap progress state (refreshed when map opens)
var _heap_live_active: bool = false
var _heap_progress_ratio: float = 0.0
var _heap_subzone_name: String = "Drop / L1"
var _heap_subzones: Array[String] = [
	"Drop / L1",
	"Purple Zone",
	"Slide Catwalks",
	"Pit / L2",
	"Drone Overpass",
	"Slide Foundry",
	"Scrap Canyon",
	"Boss Clearing",
]

# Cached geometry rebuilt whenever map_canvas resizes
var _cached_canvas_size: Vector2 = Vector2.ZERO
var _capsule_rect: Rect2 = Rect2()
var _capsule_outline: PackedVector2Array = PackedVector2Array()
var _region_polys: Dictionary = {} # id -> PackedVector2Array
var _biome_cache: Dictionary = {} # id -> { "fills": Array, "lines": Array }
var _heap_trail_pts: PackedVector2Array = PackedVector2Array()
var _void_shards: Array[Dictionary] = [] # { "center": Vector2, "pts": PackedVector2Array, "phase": float, "col": Color }
var _corrupted_hatches: Array[PackedVector2Array] = []
var _corrupted_scribbles: Array[PackedVector2Array] = []
var _corrupted_glitch_bars: Array[Dictionary] = [] # { "pts": PackedVector2Array, "phase": float }

# Normalized UV waypoints for the expanded The Heap mini-route trail (8 sections)
const HEAP_TRAIL_UV: Array[Vector2] = [
	Vector2(0.056, 0.342), # 0: Drop / L1
	Vector2(0.088, 0.308), # 1: Purple Zone
	Vector2(0.120, 0.258), # 2: Slide Catwalks
	Vector2(0.152, 0.306), # 3: Pit / L2
	Vector2(0.184, 0.246), # 4: Drone Overpass
	Vector2(0.214, 0.294), # 5: Slide Foundry
	Vector2(0.246, 0.244), # 6: Scrap Canyon
	Vector2(0.282, 0.276), # 7: Boss Clearing
]

# Region definitions (draw order + metadata)
const REGION_ORDER: Array[String] = [
	"the_heap",
	"new_city",
	"underground_tunnel",
	"the_ruins",
	"dunes",
	"the_void",
	"farmland",
	"the_forest",
	"uncharted",
]

const REGIONS: Dictionary = {
	"the_heap": {
		"num": "1",
		"name": "The Heap",
		"map_lines": ["1. THE HEAP"],
		"label_uv": Vector2(0.168, 0.125),
		"beacon_uv": Vector2(0.056, 0.342),
		"fill": Color(0.28, 0.19, 0.07, 0.84),
		"hover_fill": Color(0.38, 0.27, 0.10, 0.92),
		"accent": Color(1.0, 0.72, 0.18, 1.0),
		"desc": "Groapa de fier vechi unde te-ai trezit. Recupereaza provizii, invata abilitatile de baza si invinge paznicul sectorului.",
		"surface_links": ["2. New City", "6. Farmland / Farlands"],
		"tunnel_links": ["2. Underground Tunnel"],
		"is_uncharted": false,
	},
	"new_city": {
		"num": "2",
		"name": "New City",
		"map_lines": ["2. NEW CITY"],
		"label_uv": Vector2(0.45, 0.095),
		"fill": Color(0.08, 0.14, 0.22, 0.86),
		"hover_fill": Color(0.13, 0.22, 0.34, 0.94),
		"accent": Color(0.28, 0.82, 1.0, 1.0),
		"desc": "Zona cu mecanici avansate (dash, grappling) si Boss Controlor in 3 faze.",
		"surface_links": ["1. The Heap", "3. The Ruins"],
		"tunnel_links": ["2. Underground Tunnel"],
		"is_uncharted": false,
	},
	"underground_tunnel": {
		"num": "2",
		"name": "Underground Tunnel",
		"map_lines": ["2. UNDERGROUND TUNNEL"],
		"label_uv": Vector2(0.45, 0.345),
		"fill": Color(0.16, 0.08, 0.19, 0.88),
		"hover_fill": Color(0.25, 0.13, 0.30, 0.95),
		"accent": Color(0.96, 0.36, 0.80, 1.0),
		"desc": "Retea de tuneluri subterane de tranzit rapid care leaga The Heap, New City, The Ruins si The Void.",
		"surface_links": [],
		"tunnel_links": ["1. The Heap", "2. New City", "3. The Ruins", "5. The Void"],
		"is_uncharted": false,
	},
	"the_ruins": {
		"num": "3",
		"name": "The Ruins",
		"map_lines": ["3. THE RUINS"],
		"label_uv": Vector2(0.680, 0.165),
		"fill": Color(0.15, 0.13, 0.11, 0.86),
		"hover_fill": Color(0.23, 0.20, 0.16, 0.94),
		"accent": Color(0.86, 0.72, 0.48, 1.0),
		"desc": "Ruinele vechii metropole prabusite, pline de structuri instabile, relicve tehnologice si automate corupte.",
		"surface_links": ["2. New City", "4. Dunes"],
		"tunnel_links": ["2. Underground Tunnel"],
		"is_uncharted": false,
	},
	"dunes": {
		"num": "4",
		"name": "Dunes",
		"map_lines": ["4. DUNES"],
		"label_uv": Vector2(0.885, 0.47),
		"fill": Color(0.20, 0.14, 0.08, 0.86),
		"hover_fill": Color(0.30, 0.21, 0.11, 0.94),
		"accent": Color(0.96, 0.66, 0.26, 1.0),
		"desc": "Desertul industrial din marginea estica, maturat de furtuni de praf metalic si sonde de extractie abandonate.",
		"surface_links": ["3. The Ruins", "5. The Void"],
		"tunnel_links": [],
		"is_uncharted": false,
	},
	"the_void": {
		"num": "5",
		"name": "The Void",
		"map_lines": ["5. THE VOID"],
		"label_uv": Vector2(0.555, 0.605),
		"fill": Color(0.05, 0.06, 0.12, 0.90),
		"hover_fill": Color(0.10, 0.12, 0.22, 0.96),
		"accent": Color(0.56, 0.48, 0.98, 1.0),
		"desc": "Abisul central fara lumina, traversat de punti suspendate si anomalii energetice de inalta tensiune.",
		"surface_links": ["4. Dunes", "6. Farmland / Farlands"],
		"tunnel_links": ["2. Underground Tunnel"],
		"is_uncharted": false,
	},
	"farmland": {
		"num": "6",
		"name": "Farmland / Farlands",
		"map_lines": ["6. FARMLAND /", "FARLANDS"],
		"label_uv": Vector2(0.165, 0.59),
		"fill": Color(0.11, 0.14, 0.10, 0.86),
		"hover_fill": Color(0.17, 0.22, 0.15, 0.94),
		"accent": Color(0.62, 0.84, 0.42, 1.0),
		"desc": "Campuri agro-industriale degradate, sere hidroponice ruginite si utilaje autonome ramase fara control.",
		"surface_links": ["1. The Heap", "5. The Void", "7. The Forest"],
		"tunnel_links": [],
		"is_uncharted": false,
	},
	"the_forest": {
		"num": "7",
		"name": "The Forest",
		"map_lines": ["7. THE FOREST"],
		"label_uv": Vector2(0.245, 0.875),
		"fill": Color(0.06, 0.14, 0.11, 0.88),
		"hover_fill": Color(0.10, 0.22, 0.17, 0.95),
		"accent": Color(0.26, 0.86, 0.58, 1.0),
		"desc": "Padure bio-mecanica densa unde vegetatia a inghitit conductele si releele vechiului sistem.",
		"surface_links": ["6. Farmland / Farlands"],
		"tunnel_links": [],
		"is_uncharted": false,
	},
	"uncharted": {
		"num": "???",
		"name": "Zona Necunoscuta",
		"map_lines": ["???", "ZONA NECUNOSCUTA"],
		"label_uv": Vector2(0.585, 0.875),
		"fill": Color(0.04, 0.12, 0.07, 0.92),
		"hover_fill": Color(0.07, 0.18, 0.10, 0.96),
		"accent": Color(0.22, 0.92, 0.44, 1.0),
		"desc": "Sector necartografiat. Interferente severe de semnal si contaminare necunoscuta — nu exista rute sigure.",
		"surface_links": [],
		"tunnel_links": [],
		"is_uncharted": true,
	},
}

# Bidirectional arrows:
# type = "surface" (white/light-gray) or "tunnel" (magenta/pink)
# Optional "ctrl" Vector2 in UV space for curved quadratic Bezier arrow
const CONNECTIONS: Array[Dictionary] = [
	# White / light-gray surface <-> arrows
	{"a": "the_heap", "b": "new_city", "from": Vector2(0.265, 0.115), "to": Vector2(0.355, 0.115), "type": "surface"},
	{"a": "the_heap", "b": "farmland", "from": Vector2(0.155, 0.395), "to": Vector2(0.155, 0.505), "type": "surface"},
	{"a": "new_city", "b": "the_ruins", "from": Vector2(0.535, 0.115), "to": Vector2(0.625, 0.115), "type": "surface"},
	{"a": "the_ruins", "b": "dunes", "from": Vector2(0.720, 0.305), "to": Vector2(0.830, 0.305), "type": "surface"},
	{"a": "dunes", "b": "the_void", "from": Vector2(0.705, 0.600), "to": Vector2(0.820, 0.600), "type": "surface"},
	{"a": "the_void", "b": "farmland", "from": Vector2(0.285, 0.595), "to": Vector2(0.395, 0.595), "type": "surface"},
	{"a": "farmland", "b": "the_forest", "from": Vector2(0.215, 0.680), "to": Vector2(0.215, 0.785), "type": "surface"},

	# Magenta / pink Underground Tunnel <-> arrows
	{"a": "the_heap", "b": "underground_tunnel", "from": Vector2(0.270, 0.352), "to": Vector2(0.355, 0.352), "type": "tunnel"},
	{"a": "new_city", "b": "underground_tunnel", "from": Vector2(0.450, 0.200), "to": Vector2(0.450, 0.285), "type": "tunnel"},
	{"a": "underground_tunnel", "b": "the_ruins", "from": Vector2(0.545, 0.352), "to": Vector2(0.630, 0.352), "type": "tunnel"},
	{"a": "underground_tunnel", "b": "the_ruins", "from": Vector2(0.540, 0.288), "to": Vector2(0.618, 0.225), "ctrl": Vector2(0.592, 0.280), "type": "tunnel"},
	{"a": "underground_tunnel", "b": "the_void", "from": Vector2(0.450, 0.415), "to": Vector2(0.450, 0.510), "type": "tunnel"},
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("world_map")
	visible = false
	_is_open = false

	_load_resources()
	_build_ui()
	_refresh_info_bar(_selected_id)


func _load_resources() -> void:
	if ResourceLoader.exists(FONT_REG_PATH):
		_font_reg = load(FONT_REG_PATH) as Font
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH) as Font
	if _font_bold == null:
		_font_bold = _font_reg
	_try_load_map_bg()


func _try_load_map_bg() -> void:
	if _bg_tex != null:
		return
	if ResourceLoader.exists(MAP_BG_PATH):
		var loaded = load(MAP_BG_PATH)
		if loaded is Texture2D:
			_bg_tex = loaded
			_bg_checked = true
			return
	var abs_path: String = ProjectSettings.globalize_path(MAP_BG_PATH)
	if FileAccess.file_exists(abs_path):
		var img := Image.new()
		if img.load(abs_path) == OK:
			_bg_tex = ImageTexture.create_from_image(img)
			_bg_checked = true
			return
	_bg_checked = false


# -------------------------------------------------------------------------
# PUBLIC API (used by hud.gd & pause_menu.gd)
# -------------------------------------------------------------------------
func toggle_map() -> void:
	if _is_open:
		close_map()
	else:
		open_map()


func open_map() -> void:
	if _is_open:
		return
	if not _bg_checked:
		_try_load_map_bg()
	var tree := get_tree()
	if tree:
		_was_paused_before_open = tree.paused
		tree.paused = true
	_is_open = true
	visible = true
	_hovered_id = ""
	if _selected_id == "" or not REGIONS.has(_selected_id):
		_selected_id = "the_heap"
	_refresh_heap_live_progress()
	_refresh_info_bar(_selected_id)
	if _map_canvas:
		_map_canvas.queue_redraw()


func close_map() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	_hovered_id = ""
	var tree := get_tree()
	if tree:
		tree.paused = _was_paused_before_open


func is_open() -> bool:
	return _is_open


# -------------------------------------------------------------------------
# INPUT & ANIMATION
# -------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if not _is_open:
		return

	if InputMap.has_action("world_map") and event.is_action_pressed("world_map"):
		close_map()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kcode: int = event.keycode if event.keycode != 0 else event.physical_keycode
		if kcode == KEY_M or kcode == KEY_ESCAPE:
			close_map()
			get_viewport().set_input_as_handled()
			return
		# Swallow inventory toggle while map is open so modals never stack
		if event.is_action_pressed("inventory"):
			get_viewport().set_input_as_handled()
			return
	elif event.is_action_pressed("ui_cancel"):
		close_map()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _is_open:
		return
	_anim_time += delta
	if _map_canvas:
		_map_canvas.queue_redraw()


# -------------------------------------------------------------------------
# UI CONSTRUCTION
# -------------------------------------------------------------------------
func _make_stylebox(bg: Color, border: Color, border_w: int = 1, radius: int = 6, pad_x: int = 10, pad_y: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.name = "WorldMapRoot"
	_root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root_ctrl)

	# Fullscreen dark scrim
	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.015, 0.025, 0.045, 0.88)
	_root_ctrl.add_child(scrim)

	# Outer responsive margin (fits cleanly in 960x540 and scales to any viewport)
	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 18)
	outer_margin.add_theme_constant_override("margin_right", 18)
	outer_margin.add_theme_constant_override("margin_top", 12)
	outer_margin.add_theme_constant_override("margin_bottom", 12)
	_root_ctrl.add_child(outer_margin)

	# Sleek dark sci-fi modal frame
	var modal_panel := PanelContainer.new()
	modal_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	modal_panel.add_theme_stylebox_override(
		"panel",
		_make_stylebox(Color(0.035, 0.055, 0.09, 0.97), Color(0.18, 0.78, 0.62, 0.85), 2, 8, 12, 10)
	)
	outer_margin.add_child(modal_panel)

	var main_vbox := VBoxContainer.new()
	main_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_theme_constant_override("separation", 8)
	modal_panel.add_child(main_vbox)

	# --- HEADER BAR ---
	var header_panel := PanelContainer.new()
	header_panel.custom_minimum_size = Vector2(0, 36)
	header_panel.add_theme_stylebox_override(
		"panel",
		_make_stylebox(Color(0.06, 0.10, 0.16, 0.98), Color(0.18, 0.72, 0.64, 0.45), 1, 6, 12, 5)
	)
	main_vbox.add_child(header_panel)

	var hdr_hbox := HBoxContainer.new()
	hdr_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hbox.add_theme_constant_override("separation", 10)
	header_panel.add_child(hdr_hbox)

	var title_lbl := Label.new()
	title_lbl.text = "HARTA LUMII — SCRAPBORN"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font_bold:
		title_lbl.add_theme_font_override("font", _font_bold)
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color(0.92, 0.98, 0.96, 1.0))
	hdr_hbox.add_child(title_lbl)

	var hint_lbl := Label.new()
	hint_lbl.text = "[M] / [ESC] INCHIDE"
	hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_reg:
		hint_lbl.add_theme_font_override("font", _font_reg)
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.58, 0.74, 0.82, 0.95))
	hdr_hbox.add_child(hint_lbl)

	var btn_close := Button.new()
	btn_close.text = " X "
	btn_close.custom_minimum_size = Vector2(32, 24)
	btn_close.focus_mode = Control.FOCUS_NONE
	if _font_bold:
		btn_close.add_theme_font_override("font", _font_bold)
	btn_close.add_theme_font_size_override("font_size", 12)
	btn_close.add_theme_color_override("font_color", Color(1.0, 0.86, 0.86))
	btn_close.add_theme_color_override("font_hover_color", Color.WHITE)
	btn_close.add_theme_stylebox_override("normal", _make_stylebox(Color(0.24, 0.08, 0.11, 0.95), Color(0.88, 0.28, 0.34, 0.9), 1, 5, 6, 2))
	btn_close.add_theme_stylebox_override("hover", _make_stylebox(Color(0.38, 0.12, 0.16, 1.0), Color(1.0, 0.42, 0.46, 1.0), 1, 5, 6, 2))
	btn_close.add_theme_stylebox_override("pressed", _make_stylebox(Color(0.18, 0.05, 0.08, 1.0), Color.WHITE, 1, 5, 6, 2))
	btn_close.pressed.connect(close_map)
	hdr_hbox.add_child(btn_close)

	# --- INTERACTIVE MAP CANVAS ---
	var map_frame := PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.clip_contents = true
	map_frame.add_theme_stylebox_override(
		"panel",
		_make_stylebox(Color(0.03, 0.045, 0.075, 1.0), Color(0.14, 0.32, 0.36, 0.75), 1, 6, 0, 0)
	)
	main_vbox.add_child(map_frame)

	_map_canvas = Control.new()
	_map_canvas.name = "MapCanvas"
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_canvas.clip_contents = true
	_map_canvas.draw.connect(_on_map_canvas_draw)
	_map_canvas.gui_input.connect(_on_map_canvas_gui_input)
	_map_canvas.mouse_exited.connect(_on_map_canvas_mouse_exited)
	map_frame.add_child(_map_canvas)

	# --- BOTTOM INFO BAR ---
	var info_panel := PanelContainer.new()
	info_panel.custom_minimum_size = Vector2(0, 112)
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.add_theme_stylebox_override(
		"panel",
		_make_stylebox(Color(0.05, 0.08, 0.13, 0.98), Color(0.20, 0.56, 0.68, 0.65), 1, 6, 12, 8)
	)
	main_vbox.add_child(info_panel)

	var info_hbox := HBoxContainer.new()
	info_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_hbox.add_theme_constant_override("separation", 14)
	info_panel.add_child(info_hbox)

	# Left Info Column (Title, Status Pill, Description, Connected Zones)
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.45
	left_col.add_theme_constant_override("separation", 4)
	info_hbox.add_child(left_col)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	left_col.add_child(title_row)

	_lbl_zone_title = Label.new()
	if _font_bold:
		_lbl_zone_title.add_theme_font_override("font", _font_bold)
	_lbl_zone_title.add_theme_font_size_override("font_size", 14)
	_lbl_zone_title.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	title_row.add_child(_lbl_zone_title)

	_status_pill = PanelContainer.new()
	_status_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_status_pill)

	_lbl_status_badge = Label.new()
	if _font_bold:
		_lbl_status_badge.add_theme_font_override("font", _font_bold)
	_lbl_status_badge.add_theme_font_size_override("font_size", 10)
	_status_pill.add_child(_lbl_status_badge)

	_lbl_zone_desc = Label.new()
	_lbl_zone_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_zone_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font_reg:
		_lbl_zone_desc.add_theme_font_override("font", _font_reg)
	_lbl_zone_desc.add_theme_font_size_override("font_size", 11)
	_lbl_zone_desc.add_theme_color_override("font_color", Color(0.82, 0.88, 0.94))
	left_col.add_child(_lbl_zone_desc)

	_lbl_connections = RichTextLabel.new()
	_lbl_connections.bbcode_enabled = true
	_lbl_connections.fit_content = true
	_lbl_connections.scroll_active = false
	_lbl_connections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font_reg:
		_lbl_connections.add_theme_font_override("normal_font", _font_reg)
	if _font_bold:
		_lbl_connections.add_theme_font_override("bold_font", _font_bold)
	_lbl_connections.add_theme_font_size_override("normal_font_size", 10)
	_lbl_connections.add_theme_font_size_override("bold_font_size", 10)
	left_col.add_child(_lbl_connections)

	# Vertical Divider
	var vsep := ColorRect.new()
	vsep.custom_minimum_size = Vector2(1, 0)
	vsep.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vsep.color = Color(0.20, 0.42, 0.52, 0.5)
	info_hbox.add_child(vsep)

	# Right Info Column (Heap Live Progress Checklist OR Locked Intel)
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.0
	right_col.add_theme_constant_override("separation", 4)
	info_hbox.add_child(right_col)

	_lbl_right_hdr = Label.new()
	if _font_bold:
		_lbl_right_hdr.add_theme_font_override("font", _font_bold)
	_lbl_right_hdr.add_theme_font_size_override("font_size", 11)
	_lbl_right_hdr.add_theme_color_override("font_color", Color(0.26, 0.86, 0.98))
	right_col.add_child(_lbl_right_hdr)

	_right_info_vbox = VBoxContainer.new()
	_right_info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_info_vbox.add_theme_constant_override("separation", 3)
	right_col.add_child(_right_info_vbox)


# -------------------------------------------------------------------------
# GAME MANAGER SAFE READERS
# -------------------------------------------------------------------------
func _get_game_manager() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/GameManager")
	return null


func _is_zone_unlocked(zone_id: String) -> bool:
	if zone_id == "the_heap":
		return true
	if zone_id == "uncharted":
		return false
	var gm := _get_game_manager()
	if gm:
		var unlocked = gm.get("unlocked_zones")
		if unlocked is Array and unlocked.has(zone_id):
			return true
	return false


func _is_current_zone(zone_id: String) -> bool:
	# Both Tutorial and The Heap start in Sector 01: The Heap
	return zone_id == "the_heap"


func _get_gm_bool(prop_name: String) -> bool:
	var gm := _get_game_manager()
	if gm:
		var val = gm.get(prop_name)
		if val != null:
			return bool(val)
	return false


func _refresh_heap_live_progress() -> void:
	_heap_live_active = false
	_heap_progress_ratio = 0.0
	_heap_subzone_name = _heap_subzones[0] if not _heap_subzones.is_empty() else "Drop / L1"

	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return

	var ctrl: Node = tree.get_first_node_in_group("the_heap_controller")
	if ctrl == null or not ctrl.has_method("get_heap_progress"):
		return

	var player_x: float = 0.0
	var player_node: Node = tree.get_first_node_in_group("player")
	if player_node is Node2D:
		player_x = (player_node as Node2D).global_position.x
	elif player_node != null and "global_position" in player_node:
		var gp = player_node.get("global_position")
		if gp is Vector2:
			player_x = (gp as Vector2).x

	var prog = ctrl.call("get_heap_progress", player_x)
	if prog is Dictionary:
		_heap_live_active = true
		_heap_progress_ratio = clampf(float(prog.get("ratio", 0.0)), 0.0, 1.0)
		var sub_list = prog.get("subzones", null)
		if sub_list is Array and not (sub_list as Array).is_empty():
			var parsed: Array[String] = []
			for entry in (sub_list as Array):
				if entry is Dictionary and entry.has("name"):
					parsed.append(str(entry["name"]))
				else:
					parsed.append(str(entry))
			if not parsed.is_empty():
				_heap_subzones = parsed

		var sz_name: String = str(prog.get("subzone_name", ""))
		if sz_name != "":
			_heap_subzone_name = sz_name
		elif not _heap_subzones.is_empty():
			var idx: int = clampi(int(round(_heap_progress_ratio * float(_heap_subzones.size() - 1))), 0, _heap_subzones.size() - 1)
			_heap_subzone_name = _heap_subzones[idx]


# -------------------------------------------------------------------------
# CAPSULE GEOMETRY (Normalized UV -> Map Canvas Pixels)
# -------------------------------------------------------------------------
func _u_left(v: float) -> float:
	var dv: float = clampf((v - 0.5) / 0.5, -1.0, 1.0)
	return CAP_U * (1.0 - sqrt(maxf(0.0, 1.0 - dv * dv)))


func _u_right(v: float) -> float:
	var dv: float = clampf((v - 0.5) / 0.5, -1.0, 1.0)
	return 1.0 - CAP_U * (1.0 - sqrt(maxf(0.0, 1.0 - dv * dv)))


func _uv_to_px(uv: Vector2) -> Vector2:
	return Vector2(
		_capsule_rect.position.x + uv.x * _capsule_rect.size.x,
		_capsule_rect.position.y + uv.y * _capsule_rect.size.y
	)


func _append_left_arc(pts: PackedVector2Array, v_start: float, v_end: float, steps: int) -> void:
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var v: float = lerpf(v_start, v_end, t)
		pts.append(_uv_to_px(Vector2(_u_left(v), v)))


func _append_right_arc(pts: PackedVector2Array, v_start: float, v_end: float, steps: int) -> void:
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var v: float = lerpf(v_start, v_end, t)
		pts.append(_uv_to_px(Vector2(_u_right(v), v)))


func _rebuild_geometry(canvas_size: Vector2) -> void:
	_cached_canvas_size = canvas_size
	if canvas_size.x <= 10.0 or canvas_size.y <= 10.0:
		return

	# Reserve clean padding for coordinate border ticks, compass rose (top-right), and bottom legend
	var pad_x: float = maxf(32.0, canvas_size.x * 0.048)
	var pad_top: float = maxf(22.0, canvas_size.y * 0.068)
	var pad_bot: float = maxf(30.0, canvas_size.y * 0.095)
	var avail_w: float = canvas_size.x - pad_x * 2.0
	var avail_h: float = canvas_size.y - pad_top - pad_bot

	# Maintain attractive capsule aspect (~2.7 : 1) inside available area
	var target_w: float = minf(avail_w, avail_h * 2.85)
	var target_h: float = minf(avail_h, target_w / 2.55)
	var cap_x: float = (canvas_size.x - target_w) * 0.5
	var cap_y: float = pad_top + (avail_h - target_h) * 0.5
	_capsule_rect = Rect2(cap_x, cap_y, target_w, target_h)

	# Full outer capsule outline (closed loop)
	_capsule_outline = PackedVector2Array()
	_append_left_arc(_capsule_outline, 1.0, 0.0, 28)
	_capsule_outline.append(_uv_to_px(Vector2(1.0 - CAP_U, 0.0)))
	_append_right_arc(_capsule_outline, 0.0, 1.0, 28)
	_capsule_outline.append(_uv_to_px(Vector2(CAP_U, 1.0)))

	# Shared internal vertices (exact match across neighboring regions -> zero gaps)
	var t1 := Vector2(0.31, 0.0)
	var t2 := Vector2(0.58, 0.0)
	var t3 := Vector2(0.80, 0.0)
	var m1 := Vector2(0.315, 0.25)
	var m2 := Vector2(0.58, 0.25)
	var h1 := Vector2(0.32, 0.45)
	var h2 := Vector2(0.58, 0.45)
	var h3 := Vector2(0.755, 0.45)
	var d_top := Vector2(0.77, 0.24)
	var d_bot := Vector2(0.75, 0.60)
	var f1 := Vector2(0.35, 0.73)
	var v_mid := Vector2(0.56, 0.75)
	var f2 := Vector2(0.77, 0.73)
	var b1 := Vector2(0.40, 1.0)
	var b2 := Vector2(0.80, 1.0)

	_region_polys.clear()

	# 1. The Heap (top-left)
	var p_heap := PackedVector2Array()
	_append_left_arc(p_heap, 0.45, 0.0, 18)
	p_heap.append(_uv_to_px(t1))
	p_heap.append(_uv_to_px(m1))
	p_heap.append(_uv_to_px(h1))
	_region_polys["the_heap"] = p_heap

	# 2. New City (top-center, upper half)
	_region_polys["new_city"] = PackedVector2Array([
		_uv_to_px(t1), _uv_to_px(t2), _uv_to_px(m2), _uv_to_px(m1)
	])

	# 2. Underground Tunnel (top-center, lower half directly under New City)
	_region_polys["underground_tunnel"] = PackedVector2Array([
		_uv_to_px(m1), _uv_to_px(m2), _uv_to_px(h2), _uv_to_px(h1)
	])

	# 3. The Ruins (top-right)
	_region_polys["the_ruins"] = PackedVector2Array([
		_uv_to_px(t2), _uv_to_px(t3), _uv_to_px(d_top), _uv_to_px(h3), _uv_to_px(h2), _uv_to_px(m2)
	])

	# 4. Dunes (far-right crescent)
	var p_dunes := PackedVector2Array()
	_append_right_arc(p_dunes, 0.0, 1.0, 28)
	p_dunes.append(_uv_to_px(f2))
	p_dunes.append(_uv_to_px(d_bot))
	p_dunes.append(_uv_to_px(h3))
	p_dunes.append(_uv_to_px(d_top))
	_region_polys["dunes"] = p_dunes

	# 5. The Void (large center-right)
	_region_polys["the_void"] = PackedVector2Array([
		_uv_to_px(h1), _uv_to_px(h2), _uv_to_px(h3), _uv_to_px(d_bot), _uv_to_px(f2), _uv_to_px(v_mid), _uv_to_px(f1)
	])

	# 6. Farmland / Farlands (mid-left)
	var p_farm := PackedVector2Array()
	_append_left_arc(p_farm, 0.73, 0.45, 12)
	p_farm.append(_uv_to_px(h1))
	p_farm.append(_uv_to_px(f1))
	_region_polys["farmland"] = p_farm

	# 7. The Forest (bottom-left)
	var p_forest := PackedVector2Array()
	_append_left_arc(p_forest, 1.0, 0.73, 14)
	p_forest.append(_uv_to_px(f1))
	p_forest.append(_uv_to_px(b1))
	_region_polys["the_forest"] = p_forest

	# Uncharted / Corrupted Zone (bottom-right)
	var p_corrupt := PackedVector2Array([
		_uv_to_px(f1), _uv_to_px(v_mid), _uv_to_px(f2), _uv_to_px(b2), _uv_to_px(b1)
	])
	_region_polys["uncharted"] = p_corrupt

	# Build pre-clipped procedural biome silhouettes & linework for every region
	_build_all_biome_details()


# -------------------------------------------------------------------------
# PROCEDURAL BIOME DETAIL CACHE (Pre-clipped to each region polygon)
# -------------------------------------------------------------------------
func _poly_area_abs(pts: PackedVector2Array) -> float:
	var n: int = pts.size()
	if n < 3:
		return 0.0
	var area2: float = 0.0
	for i in range(n):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		area2 += a.x * b.y - b.x * a.y
	return absf(area2) * 0.5


func _cache_fill_uv(rid: String, uv_pts: Array, col: Color) -> void:
	if not _region_polys.has(rid) or uv_pts.size() < 3:
		return
	var shape := PackedVector2Array()
	for p in uv_pts:
		shape.append(_uv_to_px(p as Vector2))
	_cache_fill_px(rid, shape, col)


func _cache_fill_px(rid: String, shape: PackedVector2Array, col: Color) -> void:
	if not _region_polys.has(rid) or shape.size() < 3:
		return
	var region_poly: PackedVector2Array = _region_polys[rid]
	var bucket: Dictionary = _biome_cache[rid]
	var fills: Array = bucket["fills"]
	for clipped in Geometry2D.intersect_polygons(shape, region_poly):
		if clipped.size() >= 3 and _poly_area_abs(clipped) >= 1.5:
			fills.append({"poly": clipped, "color": col})


func _cache_line_uv(rid: String, uv_pts: Array, col: Color, width: float = 1.2) -> void:
	if not _region_polys.has(rid) or uv_pts.size() < 2:
		return
	var line := PackedVector2Array()
	for p in uv_pts:
		line.append(_uv_to_px(p as Vector2))
	_cache_line_px(rid, line, col, width)


func _cache_line_px(rid: String, line: PackedVector2Array, col: Color, width: float = 1.2) -> void:
	if not _region_polys.has(rid) or line.size() < 2:
		return
	var region_poly: PackedVector2Array = _region_polys[rid]
	var bucket: Dictionary = _biome_cache[rid]
	var lines: Array = bucket["lines"]
	for clipped in Geometry2D.intersect_polyline_with_polygon(line, region_poly):
		if clipped.size() >= 2:
			lines.append({"pts": clipped, "color": col, "width": width})


func _build_all_biome_details() -> void:
	_biome_cache.clear()
	for rid in REGION_ORDER:
		_biome_cache[rid] = {"fills": [], "lines": []}

	_build_heap_biome()
	_build_new_city_biome()
	_build_tunnel_biome()
	_build_ruins_biome()
	_build_dunes_biome()
	_build_void_biome()
	_build_farmland_biome()
	_build_forest_biome()
	_build_corrupted_pattern(_region_polys["uncharted"])


func _build_heap_biome() -> void:
	var rid := "the_heap"

	# 1. Background scrap junk mounds along the floor
	_cache_fill_uv(rid, [
		Vector2(0.01, 0.45), Vector2(0.035, 0.375), Vector2(0.068, 0.395),
		Vector2(0.095, 0.355), Vector2(0.130, 0.388), Vector2(0.165, 0.365),
		Vector2(0.205, 0.392), Vector2(0.245, 0.358), Vector2(0.285, 0.385),
		Vector2(0.318, 0.45)
	], Color(0.14, 0.09, 0.03, 0.62))
	_cache_fill_uv(rid, [
		Vector2(0.02, 0.45), Vector2(0.055, 0.405), Vector2(0.105, 0.422),
		Vector2(0.145, 0.396), Vector2(0.195, 0.418), Vector2(0.255, 0.395),
		Vector2(0.305, 0.45)
	], Color(0.09, 0.06, 0.02, 0.65))
	_cache_line_uv(rid, [
		Vector2(0.02, 0.395), Vector2(0.035, 0.375), Vector2(0.068, 0.395),
		Vector2(0.095, 0.355), Vector2(0.130, 0.388), Vector2(0.165, 0.365),
		Vector2(0.205, 0.392), Vector2(0.245, 0.358), Vector2(0.285, 0.385)
	], Color(0.85, 0.56, 0.16, 0.32), 1.1)

	# 2. Industrial jib crane boom (left-side rising tower + angled lattice boom + cable hook)
	var crane_col := Color(0.95, 0.64, 0.20, 0.34)
	var crane_dark := Color(0.12, 0.08, 0.03, 0.72)
	# Vertical mast
	_cache_fill_uv(rid, [
		Vector2(0.048, 0.44), Vector2(0.048, 0.255), Vector2(0.062, 0.255), Vector2(0.062, 0.44)
	], crane_dark)
	_cache_line_uv(rid, [Vector2(0.048, 0.44), Vector2(0.048, 0.255), Vector2(0.062, 0.255), Vector2(0.062, 0.44)], crane_col, 1.1)
	# Diagonal boom from (0.055, 0.26) up-right to (0.142, 0.175)
	_cache_line_uv(rid, [Vector2(0.040, 0.268), Vector2(0.144, 0.174)], crane_col, 1.5)
	_cache_line_uv(rid, [Vector2(0.052, 0.278), Vector2(0.144, 0.184)], crane_col, 1.1)
	# Boom lattice cross struts
	for i in range(5):
		var t0: float = float(i) / 5.0
		var t1: float = float(i + 1) / 5.0
		var a: Vector2 = Vector2(0.052, 0.264).lerp(Vector2(0.142, 0.175), t0)
		var b: Vector2 = Vector2(0.058, 0.275).lerp(Vector2(0.142, 0.184), t1)
		_cache_line_uv(rid, [a, b], crane_col, 0.9)
	# Hanging cable & hook
	_cache_line_uv(rid, [Vector2(0.136, 0.182), Vector2(0.136, 0.232)], Color(0.96, 0.72, 0.28, 0.42), 1.0)
	_cache_line_uv(rid, [Vector2(0.132, 0.232), Vector2(0.136, 0.240), Vector2(0.141, 0.234)], Color(1.0, 0.78, 0.30, 0.50), 1.1)

	# 3. Overhead catwalk girders (upper-right horizontal truss deck + support pillars)
	var girder_col := Color(0.90, 0.62, 0.22, 0.30)
	_cache_fill_uv(rid, [
		Vector2(0.175, 0.195), Vector2(0.298, 0.195), Vector2(0.298, 0.212), Vector2(0.175, 0.212)
	], Color(0.14, 0.09, 0.04, 0.60))
	_cache_line_uv(rid, [Vector2(0.175, 0.195), Vector2(0.298, 0.195)], girder_col, 1.3)
	_cache_line_uv(rid, [Vector2(0.175, 0.212), Vector2(0.298, 0.212)], girder_col, 1.1)
	for g in range(6):
		var gx0: float = lerpf(0.178, 0.294, float(g) / 6.0)
		var gx1: float = lerpf(0.178, 0.294, float(g + 1) / 6.0)
		_cache_line_uv(rid, [Vector2(gx0, 0.195), Vector2(gx1, 0.212)], girder_col, 0.9)
	# Support columns
	_cache_line_uv(rid, [Vector2(0.195, 0.212), Vector2(0.195, 0.388)], Color(0.75, 0.50, 0.18, 0.22), 1.2)
	_cache_line_uv(rid, [Vector2(0.272, 0.212), Vector2(0.272, 0.378)], Color(0.75, 0.50, 0.18, 0.22), 1.2)

	# 4. Angled conveyor ramp (lower-mid industrial ramp with roller ticks)
	var conv_col := Color(0.95, 0.68, 0.24, 0.34)
	_cache_fill_uv(rid, [
		Vector2(0.085, 0.385), Vector2(0.195, 0.320), Vector2(0.199, 0.332), Vector2(0.089, 0.397)
	], Color(0.16, 0.10, 0.04, 0.68))
	_cache_line_uv(rid, [Vector2(0.085, 0.385), Vector2(0.195, 0.320)], conv_col, 1.3)
	_cache_line_uv(rid, [Vector2(0.089, 0.397), Vector2(0.199, 0.332)], conv_col, 1.0)
	for r in range(1, 6):
		var rt: float = float(r) / 6.0
		var rp_top: Vector2 = Vector2(0.085, 0.385).lerp(Vector2(0.195, 0.320), rt)
		var rp_bot: Vector2 = Vector2(0.089, 0.397).lerp(Vector2(0.199, 0.332), rt)
		_cache_line_uv(rid, [rp_top, rp_bot], conv_col, 0.9)

	# 5. Cache The Heap's 8-section mini-route trail pixel coordinates
	_heap_trail_pts = PackedVector2Array()
	for uv in HEAP_TRAIL_UV:
		_heap_trail_pts.append(_uv_to_px(uv))


func _build_new_city_biome() -> void:
	var rid := "new_city"
	# Distant skyline silhouette layer (cool deep steel-blue)
	var bg_towers: Array = [
		[0.320, 0.115, 0.022], [0.346, 0.082, 0.024], [0.376, 0.132, 0.020],
		[0.402, 0.145, 0.024], [0.432, 0.155, 0.036], [0.474, 0.140, 0.026],
		[0.506, 0.095, 0.025], [0.536, 0.072, 0.022], [0.560, 0.120, 0.018],
	]
	for t in bg_towers:
		var u0: float = t[0]
		var top_v: float = t[1]
		var w: float = t[2]
		_cache_fill_uv(rid, [
			Vector2(u0, 0.25), Vector2(u0, top_v), Vector2(u0 + w, top_v), Vector2(u0 + w, 0.25)
		], Color(0.04, 0.09, 0.16, 0.72))
		_cache_line_uv(rid, [
			Vector2(u0, 0.25), Vector2(u0, top_v), Vector2(u0 + w, top_v), Vector2(u0 + w, 0.25)
		], Color(0.24, 0.72, 0.95, 0.24), 1.0)

	# Foreground futuristic towers with beveled roofs, lit cyan strips, and antenna spires
	var fg_towers: Array = [
		{"u": 0.328, "w": 0.022, "v": 0.148, "spire": 0.042},
		{"u": 0.360, "w": 0.028, "v": 0.125, "spire": 0.052},
		{"u": 0.398, "w": 0.022, "v": 0.168, "spire": 0.025},
		{"u": 0.482, "w": 0.024, "v": 0.162, "spire": 0.032},
		{"u": 0.516, "w": 0.026, "v": 0.118, "spire": 0.055},
		{"u": 0.548, "w": 0.022, "v": 0.138, "spire": 0.036},
	]
	for tw in fg_towers:
		var u0: float = tw["u"]
		var w: float = tw["w"]
		var top_v: float = tw["v"]
		var sp: float = tw["spire"]
		_cache_fill_uv(rid, [
			Vector2(u0, 0.25), Vector2(u0, top_v + 0.012), Vector2(u0 + w * 0.25, top_v),
			Vector2(u0 + w * 0.75, top_v), Vector2(u0 + w, top_v + 0.012), Vector2(u0 + w, 0.25)
		], Color(0.03, 0.07, 0.13, 0.85))
		_cache_line_uv(rid, [
			Vector2(u0, 0.25), Vector2(u0, top_v + 0.012), Vector2(u0 + w * 0.25, top_v),
			Vector2(u0 + w * 0.75, top_v), Vector2(u0 + w, top_v + 0.012), Vector2(u0 + w, 0.25)
		], Color(0.32, 0.84, 1.0, 0.42), 1.1)
		# Antenna spire
		var mid_u: float = u0 + w * 0.5
		_cache_line_uv(rid, [Vector2(mid_u, top_v), Vector2(mid_u, maxf(0.018, top_v - sp))], Color(0.45, 0.90, 1.0, 0.58), 1.1)
		# Lit vertical cyan window stripes
		_cache_line_uv(rid, [Vector2(u0 + w * 0.35, top_v + 0.022), Vector2(u0 + w * 0.35, 0.238)], Color(0.30, 0.88, 1.0, 0.26), 1.0)
		_cache_line_uv(rid, [Vector2(u0 + w * 0.68, top_v + 0.028), Vector2(u0 + w * 0.68, 0.238)], Color(0.30, 0.88, 1.0, 0.20), 1.0)


func _build_tunnel_biome() -> void:
	var rid := "underground_tunnel"
	# Parallel subway / energy conduit rails (top & bottom tracks)
	var rail_col := Color(0.95, 0.38, 0.80, 0.32)
	var dash_col := Color(0.98, 0.58, 0.88, 0.46)
	for rv in [0.278, 0.296, 0.402, 0.420]:
		_cache_line_uv(rid, [Vector2(0.318, rv), Vector2(0.578, rv)], rail_col, 1.0)

	# Conduit rail dashes & sleeper ties
	var u_dash: float = 0.326
	while u_dash < 0.568:
		_cache_line_uv(rid, [Vector2(u_dash, 0.287), Vector2(u_dash + 0.012, 0.287)], dash_col, 1.4)
		_cache_line_uv(rid, [Vector2(u_dash, 0.411), Vector2(u_dash + 0.012, 0.411)], dash_col, 1.4)
		u_dash += 0.024

	# Arched tunnel structural ribs along the corridor
	var rib_col := Color(0.84, 0.34, 0.72, 0.32)
	for ru in [0.335, 0.372, 0.408, 0.490, 0.526, 0.562]:
		var arch := PackedVector2Array()
		for i in range(11):
			var t: float = float(i) / 10.0
			var v: float = lerpf(0.252, 0.448, t)
			var bow: float = sin(t * PI) * 0.014 * (-1.0 if ru < 0.45 else 1.0)
			arch.append(_uv_to_px(Vector2(ru + bow, v)))
		_cache_line_px(rid, arch, rib_col, 1.4)
		# Inner shadow rib
		var arch2 := PackedVector2Array()
		for p in arch:
			arch2.append(p + Vector2(2.5, 0.0))
		_cache_line_px(rid, arch2, Color(0.08, 0.03, 0.11, 0.55), 1.6)


func _build_ruins_biome() -> void:
	var rid := "the_ruins"
	var stone_dark := Color(0.08, 0.07, 0.06, 0.72)
	var stone_mid := Color(0.24, 0.20, 0.15, 0.55)
	var stone_edge := Color(0.88, 0.74, 0.50, 0.38)

	# 1. Shattered stone arch (lower-middle ruins span)
	# Left pier + broken arch springer
	_cache_fill_uv(rid, [
		Vector2(0.618, 0.448), Vector2(0.618, 0.295), Vector2(0.642, 0.275),
		Vector2(0.662, 0.280), Vector2(0.654, 0.305), Vector2(0.638, 0.315),
		Vector2(0.638, 0.448)
	], stone_dark)
	_cache_line_uv(rid, [
		Vector2(0.618, 0.448), Vector2(0.618, 0.295), Vector2(0.642, 0.275),
		Vector2(0.662, 0.280), Vector2(0.654, 0.305), Vector2(0.638, 0.315),
		Vector2(0.638, 0.448)
	], stone_edge, 1.1)
	# Right pier + broken arch springer
	_cache_fill_uv(rid, [
		Vector2(0.708, 0.448), Vector2(0.708, 0.315), Vector2(0.694, 0.302),
		Vector2(0.688, 0.282), Vector2(0.712, 0.276), Vector2(0.730, 0.295),
		Vector2(0.730, 0.448)
	], stone_dark)
	_cache_line_uv(rid, [
		Vector2(0.708, 0.448), Vector2(0.708, 0.315), Vector2(0.694, 0.302),
		Vector2(0.688, 0.282), Vector2(0.712, 0.276), Vector2(0.730, 0.295),
		Vector2(0.730, 0.448)
	], stone_edge, 1.1)

	# 2. Intact weathered upper-right stone archway
	_cache_fill_uv(rid, [
		Vector2(0.715, 0.225), Vector2(0.715, 0.088), Vector2(0.742, 0.068),
		Vector2(0.768, 0.088), Vector2(0.768, 0.225), Vector2(0.755, 0.225),
		Vector2(0.755, 0.115), Vector2(0.742, 0.102), Vector2(0.728, 0.115),
		Vector2(0.728, 0.225)
	], stone_mid)
	_cache_line_uv(rid, [
		Vector2(0.715, 0.225), Vector2(0.715, 0.088), Vector2(0.742, 0.068),
		Vector2(0.768, 0.088), Vector2(0.768, 0.225)
	], stone_edge, 1.0)

	# 3. Shattered pillars with jagged broken tops
	var pillars: Array = [
		[0.592, 0.318, 0.015, 0.335],
		[0.664, 0.365, 0.016, 0.382],
		[0.738, 0.340, 0.014, 0.358],
	]
	for pl in pillars:
		var u0: float = pl[0]
		var top_l: float = pl[1]
		var w: float = pl[2]
		var top_r: float = pl[3]
		_cache_fill_uv(rid, [
			Vector2(u0, 0.448), Vector2(u0, top_l), Vector2(u0 + w * 0.55, top_l + 0.010),
			Vector2(u0 + w, top_r), Vector2(u0 + w, 0.448)
		], stone_dark)
		_cache_line_uv(rid, [
			Vector2(u0, 0.448), Vector2(u0, top_l), Vector2(u0 + w * 0.55, top_l + 0.010),
			Vector2(u0 + w, top_r), Vector2(u0 + w, 0.448)
		], stone_edge, 1.0)

	# 4. Crisp fissure cracks & scattered rubble blocks
	_cache_line_uv(rid, [Vector2(0.625, 0.330), Vector2(0.631, 0.355), Vector2(0.624, 0.382)], Color(0.92, 0.78, 0.55, 0.42), 0.9)
	_cache_line_uv(rid, [Vector2(0.720, 0.338), Vector2(0.714, 0.364), Vector2(0.724, 0.392)], Color(0.92, 0.78, 0.55, 0.42), 0.9)
	_cache_line_uv(rid, [Vector2(0.738, 0.072), Vector2(0.744, 0.090), Vector2(0.739, 0.104)], Color(0.92, 0.78, 0.55, 0.38), 0.9)
	_cache_fill_uv(rid, [
		Vector2(0.648, 0.448), Vector2(0.654, 0.425), Vector2(0.678, 0.422), Vector2(0.696, 0.436), Vector2(0.704, 0.448)
	], stone_mid)


func _build_dunes_biome() -> void:
	var rid := "dunes"
	# Sweeping desert dune ridge curves & shaded sand-wave bands
	var dune_rows: Array = [
		{"v": 0.14, "amp": 0.032, "phase": 0.4},
		{"v": 0.27, "amp": 0.038, "phase": 1.3},
		{"v": 0.41, "amp": 0.034, "phase": 2.2},
		{"v": 0.56, "amp": 0.040, "phase": 0.9},
		{"v": 0.70, "amp": 0.036, "phase": 1.9},
		{"v": 0.84, "amp": 0.032, "phase": 2.8},
	]
	for d in dune_rows:
		var base_v: float = d["v"]
		var amp: float = d["amp"]
		var ph: float = d["phase"]
		var crest := PackedVector2Array()
		var shadow_poly := PackedVector2Array()
		var segs: int = 18
		for i in range(segs + 1):
			var t: float = float(i) / float(segs)
			var u: float = lerpf(0.745, 1.005, t)
			var v: float = base_v + sin(t * PI * 1.65 + ph) * amp - t * 0.035
			var px: Vector2 = _uv_to_px(Vector2(u, v))
			crest.append(px)
			shadow_poly.append(px)
		for i in range(segs, -1, -1):
			var t: float = float(i) / float(segs)
			var u: float = lerpf(0.745, 1.005, t)
			var v: float = base_v + sin(t * PI * 1.65 + ph) * amp - t * 0.035 + 0.055
			shadow_poly.append(_uv_to_px(Vector2(u, v)))
		_cache_fill_px(rid, shadow_poly, Color(0.11, 0.07, 0.03, 0.42))
		_cache_line_px(rid, crest, Color(0.98, 0.72, 0.30, 0.44), 1.4)
		# Subtle wind-ripple secondary curve
		var ripple := PackedVector2Array()
		for p in crest:
			ripple.append(p + Vector2(0.0, 4.5))
		_cache_line_px(rid, ripple, Color(0.92, 0.62, 0.24, 0.20), 0.9)


func _build_void_biome() -> void:
	var rid := "the_void"
	var center_uv := Vector2(0.555, 0.605)
	var center_px: Vector2 = _uv_to_px(center_uv)

	# Deep abyssal core ellipse fills
	for ring_i in range(3):
		var rx: float = _capsule_rect.size.x * (0.165 - float(ring_i) * 0.042)
		var ry: float = _capsule_rect.size.y * (0.125 - float(ring_i) * 0.032)
		var ell := PackedVector2Array()
		for s in range(28):
			var a: float = TAU * float(s) / 28.0
			ell.append(center_px + Vector2(cos(a) * rx, sin(a) * ry))
		_cache_fill_px(rid, ell, Color(0.02, 0.02, 0.06, 0.36 + float(ring_i) * 0.14))

	# Dark concentric rift arcs (broken elliptical energy arcs)
	var radii: Array = [
		[0.085, 0.064, 0.42],
		[0.132, 0.098, 0.36],
		[0.182, 0.132, 0.28],
		[0.232, 0.165, 0.20],
	]
	for idx in range(radii.size()):
		var rx: float = _capsule_rect.size.x * float(radii[idx][0])
		var ry: float = _capsule_rect.size.y * float(radii[idx][1])
		var alpha: float = float(radii[idx][2])
		var arc_col := Color(0.56, 0.46, 0.98, alpha)
		# Draw 3 broken arc segments around each concentric rift ring
		for seg_k in range(3):
			var a0: float = float(seg_k) * (TAU / 3.0) + float(idx) * 0.65
			var a1: float = a0 + 1.48
			var arc_pts := PackedVector2Array()
			for s in range(13):
				var a: float = lerpf(a0, a1, float(s) / 12.0)
				arc_pts.append(center_px + Vector2(cos(a) * rx, sin(a) * ry))
			_cache_line_px(rid, arc_pts, arc_col, 1.3 if idx < 2 else 1.0)

	# Cache floating angular shards inside The Void (animated subtly in _draw)
	_void_shards.clear()
	var shard_specs: Array = [
		{"uv": Vector2(0.395, 0.515), "sz": 7.5, "ang": 0.3, "phase": 0.0},
		{"uv": Vector2(0.455, 0.692), "sz": 6.5, "ang": 1.1, "phase": 1.2},
		{"uv": Vector2(0.648, 0.505), "sz": 8.0, "ang": -0.5, "phase": 2.4},
		{"uv": Vector2(0.708, 0.542), "sz": 6.0, "ang": 0.8, "phase": 3.5},
		{"uv": Vector2(0.682, 0.688), "sz": 7.5, "ang": -0.9, "phase": 4.2},
		{"uv": Vector2(0.515, 0.482), "sz": 5.5, "ang": 0.2, "phase": 5.1},
		{"uv": Vector2(0.372, 0.672), "sz": 6.8, "ang": 1.6, "phase": 1.9},
		{"uv": Vector2(0.618, 0.706), "sz": 5.8, "ang": -0.3, "phase": 2.9},
	]
	var void_poly: PackedVector2Array = _region_polys[rid]
	for sp in shard_specs:
		var c: Vector2 = _uv_to_px(sp["uv"])
		if not Geometry2D.is_point_in_polygon(c, void_poly):
			continue
		var s: float = float(sp["sz"])
		var ang: float = float(sp["ang"])
		var local_pts: Array[Vector2] = [
			Vector2(0.0, -s * 1.15),
			Vector2(s * 0.62, -s * 0.15),
			Vector2(s * 0.18, s * 1.05),
			Vector2(-s * 0.58, s * 0.25),
		]
		var rot_pts := PackedVector2Array()
		for lp in local_pts:
			rot_pts.append(lp.rotated(ang))
		_void_shards.append({
			"center": c,
			"pts": rot_pts,
			"phase": float(sp["phase"]),
			"col": Color(0.52, 0.44, 0.96, 0.68),
		})


func _build_farmland_biome() -> void:
	var rid := "farmland"
	# Parallel angled agricultural field furrows across the parcel
	var furrow_col := Color(0.58, 0.82, 0.38, 0.24)
	var furrow_dark := Color(0.06, 0.09, 0.05, 0.48)
	for i in range(9):
		var frac: float = float(i) / 8.0
		var v_l: float = lerpf(0.470, 0.715, frac)
		var v_r: float = lerpf(0.495, 0.738, frac)
		_cache_line_uv(rid, [Vector2(0.085, v_l), Vector2(0.345, v_r)], furrow_dark, 2.2)
		_cache_line_uv(rid, [Vector2(0.085, v_l - 0.004), Vector2(0.345, v_r - 0.004)], furrow_col, 1.0)

	# Weathered dome-topped industrial silo + low barn silhouette on the left flank
	var silo_fill := Color(0.06, 0.08, 0.05, 0.78)
	var silo_edge := Color(0.68, 0.86, 0.46, 0.45)
	# Cylindrical silo body + arched dome roof
	var silo_poly: Array[Vector2] = [
		Vector2(0.048, 0.705), Vector2(0.048, 0.552),
		Vector2(0.054, 0.532), Vector2(0.066, 0.522),
		Vector2(0.078, 0.532), Vector2(0.084, 0.552),
		Vector2(0.084, 0.705),
	]
	_cache_fill_uv(rid, silo_poly, silo_fill)
	_cache_line_uv(rid, silo_poly, silo_edge, 1.2)
	# Horizontal steel bands on silo
	for bv in [0.562, 0.598, 0.634, 0.670]:
		_cache_line_uv(rid, [Vector2(0.048, bv), Vector2(0.084, bv)], Color(0.64, 0.82, 0.44, 0.34), 1.0)
	# Adjacent pitched-roof barn/shed silhouette
	var barn_poly: Array[Vector2] = [
		Vector2(0.084, 0.705), Vector2(0.084, 0.625),
		Vector2(0.104, 0.602), Vector2(0.124, 0.625),
		Vector2(0.124, 0.705),
	]
	_cache_fill_uv(rid, barn_poly, Color(0.07, 0.10, 0.06, 0.74))
	_cache_line_uv(rid, barn_poly, Color(0.62, 0.80, 0.42, 0.38), 1.0)


func _build_forest_biome() -> void:
	var rid := "the_forest"
	# Layered dark pine-tree canopy silhouettes (back misty row + front deep-emerald row)
	var back_trees: Array = [
		[0.095, 0.815, 0.030], [0.135, 0.790, 0.032], [0.175, 0.768, 0.034],
		[0.218, 0.785, 0.032], [0.265, 0.765, 0.036], [0.312, 0.782, 0.034],
		[0.352, 0.798, 0.032],
	]
	for bt in back_trees:
		_cache_pine_tree(rid, float(bt[0]), float(bt[1]), float(bt[2]), 1.0, Color(0.03, 0.09, 0.07, 0.74), Color(0.22, 0.74, 0.48, 0.28))

	var front_trees: Array = [
		[0.115, 0.855, 0.034], [0.160, 0.838, 0.036], [0.205, 0.852, 0.032],
		[0.290, 0.842, 0.036], [0.335, 0.828, 0.038], [0.372, 0.855, 0.034],
	]
	for ft in front_trees:
		_cache_pine_tree(rid, float(ft[0]), float(ft[1]), float(ft[2]), 1.0, Color(0.02, 0.06, 0.05, 0.84), Color(0.28, 0.88, 0.58, 0.42))


func _cache_pine_tree(rid: String, cx: float, top_v: float, half_w: float, base_v: float, fill_col: Color, rim_col: Color) -> void:
	var h: float = base_v - top_v
	var t1_v: float = top_v + h * 0.34
	var t2_v: float = top_v + h * 0.66
	var tree_uv: Array[Vector2] = [
		Vector2(cx, top_v),
		Vector2(cx + half_w * 0.56, t1_v),
		Vector2(cx + half_w * 0.28, t1_v - h * 0.04),
		Vector2(cx + half_w * 0.82, t2_v),
		Vector2(cx + half_w * 0.46, t2_v - h * 0.04),
		Vector2(cx + half_w, base_v),
		Vector2(cx - half_w, base_v),
		Vector2(cx - half_w * 0.46, t2_v - h * 0.04),
		Vector2(cx - half_w * 0.82, t2_v),
		Vector2(cx - half_w * 0.28, t1_v - h * 0.04),
		Vector2(cx - half_w * 0.56, t1_v),
	]
	_cache_fill_uv(rid, tree_uv, fill_col)
	# Crisp canopy rim along upper tiers
	_cache_line_uv(rid, [
		Vector2(cx - half_w * 0.82, t2_v), Vector2(cx - half_w * 0.28, t1_v - h * 0.04),
		Vector2(cx - half_w * 0.56, t1_v), Vector2(cx, top_v),
		Vector2(cx + half_w * 0.56, t1_v), Vector2(cx + half_w * 0.28, t1_v - h * 0.04),
		Vector2(cx + half_w * 0.82, t2_v),
	], rim_col, 1.0)


func _build_corrupted_pattern(poly: PackedVector2Array) -> void:
	_corrupted_hatches.clear()
	_corrupted_scribbles.clear()
	_corrupted_glitch_bars.clear()
	if poly.size() < 3:
		return

	var min_x: float = poly[0].x
	var max_x: float = poly[0].x
	var min_y: float = poly[0].y
	var max_y: float = poly[0].y
	for p in poly:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)

	var h: float = max_y - min_y
	# Cross-angled diagonal hatch lines
	var step_a: float = 11.0
	var x: float = min_x - h
	while x <= max_x + h:
		var seg := PackedVector2Array([Vector2(x, min_y - 4.0), Vector2(x + h * 0.72, max_y + 4.0)])
		for clipped in Geometry2D.intersect_polyline_with_polygon(seg, poly):
			if clipped.size() >= 2:
				_corrupted_hatches.append(clipped)
		x += step_a
	var x2: float = min_x - h
	while x2 <= max_x + h:
		var seg2 := PackedVector2Array([Vector2(x2 + h * 0.55, min_y - 4.0), Vector2(x2, max_y + 4.0)])
		for clipped in Geometry2D.intersect_polyline_with_polygon(seg2, poly):
			if clipped.size() >= 2:
				_corrupted_hatches.append(clipped)
		x2 += step_a * 2.2

	# Multi-layered organic jagged green scribble contours
	var rows: int = 7
	for r in range(rows):
		var frac: float = (float(r) + 0.5) / float(rows)
		var base_y: float = lerpf(min_y + 4.0, max_y - 4.0, frac)
		var wave := PackedVector2Array()
		var segs: int = 38
		for s in range(segs + 1):
			var st: float = float(s) / float(segs)
			var px: float = lerpf(min_x - 4.0, max_x + 4.0, st)
			var jitter: float = sin(st * 29.0 + float(r) * 2.1) * 5.2 + cos(st * 61.0 + float(r) * 4.3) * 2.8 + sin(st * 97.0 + float(r)) * 1.4
			wave.append(Vector2(px, base_y + jitter))
		for clipped in Geometry2D.intersect_polyline_with_polygon(wave, poly):
			if clipped.size() >= 2:
				_corrupted_scribbles.append(clipped)

	# Horizontal glitch scan-bars (flickered softly at draw time)
	var glitch_specs: Array = [
		[0.42, 0.54, 0.79, 0.3],
		[0.62, 0.75, 0.81, 1.7],
		[0.44, 0.52, 0.94, 2.8],
		[0.65, 0.77, 0.92, 4.1],
		[0.48, 0.69, 0.76, 5.2],
	]
	for gs in glitch_specs:
		var gseg := PackedVector2Array([
			_uv_to_px(Vector2(float(gs[0]), float(gs[2]))),
			_uv_to_px(Vector2(float(gs[1]), float(gs[2]))),
		])
		for clipped in Geometry2D.intersect_polyline_with_polygon(gseg, poly):
			if clipped.size() >= 2:
				_corrupted_glitch_bars.append({"pts": clipped, "phase": float(gs[3])})


# -------------------------------------------------------------------------
# MOUSE INTERACTION (HOVER & CLICK)
# -------------------------------------------------------------------------
func _hit_test_region(local_pos: Vector2) -> String:
	for rid in REGION_ORDER:
		if _region_polys.has(rid):
			var poly: PackedVector2Array = _region_polys[rid]
			if poly.size() >= 3 and Geometry2D.is_point_in_polygon(local_pos, poly):
				return rid
	return ""


func _on_map_canvas_gui_input(event: InputEvent) -> void:
	if not _is_open:
		return

	if event is InputEventMouseMotion:
		var hit: String = _hit_test_region(event.position)
		if hit != _hovered_id:
			_hovered_id = hit
			_map_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hit != "" else Control.CURSOR_ARROW
			_refresh_info_bar(_hovered_id if _hovered_id != "" else _selected_id)
			_map_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit: String = _hit_test_region(event.position)
		if hit != "":
			_selected_id = hit
			_refresh_info_bar(_selected_id)
			_map_canvas.queue_redraw()


func _on_map_canvas_mouse_exited() -> void:
	if _hovered_id != "":
		_hovered_id = ""
		_map_canvas.mouse_default_cursor_shape = Control.CURSOR_ARROW
		_refresh_info_bar(_selected_id)
		_map_canvas.queue_redraw()


# -------------------------------------------------------------------------
# INFO BAR UPDATE
# -------------------------------------------------------------------------
func _refresh_info_bar(zone_id: String) -> void:
	if not REGIONS.has(zone_id):
		zone_id = "the_heap"
	var data: Dictionary = REGIONS[zone_id]
	var unlocked: bool = _is_zone_unlocked(zone_id)
	var is_curr: bool = _is_current_zone(zone_id)
	var is_uncharted: bool = bool(data.get("is_uncharted", false))

	# Title
	if is_uncharted:
		_lbl_zone_title.text = "???  //  ZONA NECUNOSCUTA"
	else:
		_lbl_zone_title.text = "%s.  %s" % [str(data["num"]), str(data["name"]).to_upper()]

	# Status Badge
	if is_curr:
		_lbl_status_badge.text = "● ZONA CURENTA"
		_lbl_status_badge.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
		_status_pill.add_theme_stylebox_override("panel", _make_stylebox(Color(0.26, 0.18, 0.04, 0.95), Color(1.0, 0.72, 0.18, 0.95), 1, 4, 8, 2))
	elif unlocked:
		_lbl_status_badge.text = "● DEBLOCAT"
		_lbl_status_badge.add_theme_color_override("font_color", Color(0.75, 1.0, 0.88))
		_status_pill.add_theme_stylebox_override("panel", _make_stylebox(Color(0.06, 0.24, 0.16, 0.95), Color(0.22, 0.88, 0.56, 0.95), 1, 4, 8, 2))
	elif is_uncharted:
		_lbl_status_badge.text = "◈ NECUNOSCUT"
		_lbl_status_badge.add_theme_color_override("font_color", Color(0.45, 0.98, 0.62))
		_status_pill.add_theme_stylebox_override("panel", _make_stylebox(Color(0.05, 0.18, 0.09, 0.95), Color(0.22, 0.82, 0.42, 0.85), 1, 4, 8, 2))
	else:
		_lbl_status_badge.text = "■ BLOCAT"
		_lbl_status_badge.add_theme_color_override("font_color", Color(0.96, 0.62, 0.64))
		_status_pill.add_theme_stylebox_override("panel", _make_stylebox(Color(0.22, 0.08, 0.10, 0.95), Color(0.78, 0.28, 0.34, 0.85), 1, 4, 8, 2))

	# Description
	_lbl_zone_desc.text = str(data["desc"])

	# Connections BBCode
	var surface_links: Array = data["surface_links"]
	var tunnel_links: Array = data["tunnel_links"]
	var parts: PackedStringArray = PackedStringArray()
	if not surface_links.is_empty():
		parts.append("[color=#dce6f2]Suprafata:[/color] [color=#9cd8f5]%s[/color]" % ", ".join(surface_links))
	if not tunnel_links.is_empty():
		parts.append("[color=#f562c8]Tunel Subteran:[/color] [color=#f7a6e0]%s[/color]" % ", ".join(tunnel_links))
	if parts.is_empty():
		_lbl_connections.text = "[color=#6ea87e]CONEXIUNI: Nicio ruta cartografiata.[/color]"
	else:
		_lbl_connections.text = "[color=#8899aa]CONEXIUNI:[/color]  " + "   |   ".join(parts)

	# Right Column Content
	for child in _right_info_vbox.get_children():
		child.queue_free()

	if zone_id == "the_heap":
		_lbl_right_hdr.text = "PROGRES SECTOR 01 — THE HEAP"
		_lbl_right_hdr.add_theme_color_override("font_color", Color(1.0, 0.76, 0.24))

		_add_heap_subzone_row()

		var healed: bool = _get_gm_bool("heap_bandage_healed")
		var laser_found: bool = _get_gm_bool("heap_laser_found")
		var boss_done: bool = _get_gm_bool("is_boss_defeated")

		_add_checklist_row("Bandaj folosit (Vindecare HP)", healed)
		_add_checklist_row("Laser Blaster recuperat", laser_found)
		_add_checklist_row("Boss The Crusher invins", boss_done)
	elif is_uncharted:
		_lbl_right_hdr.text = "ANALIZA SENZORI // EROARE"
		_lbl_right_hdr.add_theme_color_override("font_color", Color(0.28, 0.92, 0.48))
		_add_info_line("• Semnal radar perturbat de radiatii necunoscute.", Color(0.58, 0.84, 0.66))
		_add_info_line("• Acces interzis — fara puncte de intrare detectate.", Color(0.58, 0.84, 0.66))
	else:
		_lbl_right_hdr.text = "INTEL SECTOR // ACCES BLOCAT"
		_lbl_right_hdr.add_theme_color_override("font_color", Color(0.52, 0.78, 0.96))
		_add_info_line("• Termina sectorul curent (The Heap) pentru a avansa.", Color(0.76, 0.84, 0.92))
		if not tunnel_links.is_empty():
			_add_info_line("• Conectat la reteaua magenta Underground Tunnel.", Color(0.96, 0.56, 0.86))
		else:
			_add_info_line("• Accesibil doar pe rutele de suprafata (<->).", Color(0.76, 0.84, 0.92))


func _add_heap_subzone_row() -> void:
	var pct: int = clampi(int(round(_heap_progress_ratio * 100.0)), 0, 100)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)

	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 6)

	var lbl_sub := Label.new()
	lbl_sub.text = "Sub-zona: %s" % _heap_subzone_name
	lbl_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_sub.clip_text = true
	if _font_bold:
		lbl_sub.add_theme_font_override("font", _font_bold)
	lbl_sub.add_theme_font_size_override("font_size", 10)
	lbl_sub.add_theme_color_override("font_color", Color(0.32, 0.94, 1.0))
	top_row.add_child(lbl_sub)

	var lbl_pct := Label.new()
	lbl_pct.text = "%d%% progres" % pct
	if _font_bold:
		lbl_pct.add_theme_font_override("font", _font_bold)
	lbl_pct.add_theme_font_size_override("font_size", 10)
	lbl_pct.add_theme_color_override("font_color", Color(1.0, 0.82, 0.34))
	top_row.add_child(lbl_pct)
	box.add_child(top_row)

	# Slim tactical progress bar
	var bar_bg := Control.new()
	bar_bg.custom_minimum_size = Vector2(0, 5)
	bar_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var track := ColorRect.new()
	track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.color = Color(0.08, 0.14, 0.22, 0.95)
	bar_bg.add_child(track)

	var fill := ColorRect.new()
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(_heap_progress_ratio, 0.02 if _heap_live_active else 0.0, 1.0)
	fill.color = Color(0.24, 0.90, 1.0, 0.95)
	bar_bg.add_child(fill)
	box.add_child(bar_bg)

	_right_info_vbox.add_child(box)


func _add_checklist_row(label_text: String, done: bool) -> void:
	var lbl := Label.new()
	lbl.text = ("[✓]  " if done else "[ ]  ") + label_text
	if _font_reg:
		lbl.add_theme_font_override("font", _font_reg)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override(
		"font_color",
		Color(0.30, 0.96, 0.60) if done else Color(0.72, 0.78, 0.86)
	)
	_right_info_vbox.add_child(lbl)


func _add_info_line(text_val: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font_reg:
		lbl.add_theme_font_override("font", _font_reg)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", col)
	_right_info_vbox.add_child(lbl)


# -------------------------------------------------------------------------
# CUSTOM MAP RENDERING (_on_map_canvas_draw)
# -------------------------------------------------------------------------
func _on_map_canvas_draw() -> void:
	var sz: Vector2 = _map_canvas.size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return
	if sz != _cached_canvas_size:
		_rebuild_geometry(sz)

	var active_id: String = _hovered_id if _hovered_id != "" else _selected_id

	# 1. Backdrop (world_map_bg.png if present, radar grid, coordinate border ticks)
	_draw_backdrop(sz)

	# 2. Outer ambient glow behind the rounded capsule
	_draw_capsule_outer_glow()

	# 3. Region fills, procedural biome artwork, & subtle region glow borders
	for rid in REGION_ORDER:
		_draw_region(rid, rid == _hovered_id, rid == _selected_id)

	# 4. Internal crisp sector divider seams
	_draw_internal_borders()

	# 5. Glowing weathered green/teal rounded capsule outer perimeter
	_draw_capsule_perimeter()

	# 6. Bidirectional connections (white surface <-> and magenta tunnel <->)
	for conn in CONNECTIONS:
		var highlighted: bool = (active_id != "" and (conn["a"] == active_id or conn["b"] == active_id))
		_draw_connection_arrow(conn, highlighted)

	# 7. The Heap 8-section mini-route trail + live pulsing "YOU ARE HERE" beacon
	_draw_heap_route_trail(sz)

	# 8. Region labels & lock badges
	for rid in REGION_ORDER:
		_draw_region_label(rid, rid == _hovered_id, rid == _selected_id)

	# 9. Cartographic compass rose (N/E/S/W) in top-right corner
	_draw_compass_rose(sz)

	# 10. Clean bottom legend strip
	_draw_legend(sz)


func _draw_backdrop(sz: Vector2) -> void:
	# Base dark slate fill
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.025, 0.040, 0.068, 1.0), true)

	# Optional art backdrop texture (world_map_bg.png)
	if _bg_tex:
		_map_canvas.draw_texture_rect(_bg_tex, Rect2(Vector2.ZERO, sz), false, Color(0.86, 0.92, 0.96, 0.72))

	# Crisp radar range rings centered on the map
	var center := sz * 0.5
	for r in [95.0, 175.0, 265.0, 365.0]:
		_map_canvas.draw_arc(center, r, 0.0, TAU, 72, Color(0.16, 0.48, 0.54, 0.11), 1.0, true)

	# Minor + major tactical radar grid lines
	var minor_col := Color(0.14, 0.42, 0.48, 0.06)
	var major_col := Color(0.18, 0.56, 0.62, 0.12)
	var cross_col := Color(0.24, 0.76, 0.72, 0.24)
	var minor_step: float = 28.0
	var gx_idx: int = 1
	var gx: float = minor_step
	while gx < sz.x:
		var is_major: bool = (gx_idx % 3 == 0)
		_map_canvas.draw_line(Vector2(gx, 0.0), Vector2(gx, sz.y), major_col if is_major else minor_col, 1.0)
		gx += minor_step
		gx_idx += 1

	var gy_idx: int = 1
	var gy: float = minor_step
	while gy < sz.y:
		var is_major: bool = (gy_idx % 3 == 0)
		_map_canvas.draw_line(Vector2(0.0, gy), Vector2(sz.x, gy), major_col if is_major else minor_col, 1.0)
		gy += minor_step
		gy_idx += 1

	# Crisp crosshair ticks at major grid intersections
	var step_maj: float = minor_step * 3.0
	var mx: float = step_maj
	while mx < sz.x - 16.0:
		var my: float = step_maj
		while my < sz.y - 24.0:
			_map_canvas.draw_line(Vector2(mx - 3.0, my), Vector2(mx + 3.0, my), cross_col, 1.0)
			_map_canvas.draw_line(Vector2(mx, my - 3.0), Vector2(mx, my + 3.0), cross_col, 1.0)
			my += step_maj
		mx += step_maj

	# Coordinate border ticks & cartographic indices (A..H along top, 01..04 along left)
	_draw_coordinate_border_ticks(sz)

	# Crisp corner technical brackets
	var b_col := Color(0.22, 0.80, 0.66, 0.55)
	var bl: float = 14.0
	_map_canvas.draw_line(Vector2(5, 5), Vector2(5 + bl, 5), b_col, 1.5)
	_map_canvas.draw_line(Vector2(5, 5), Vector2(5, 5 + bl), b_col, 1.5)
	_map_canvas.draw_line(Vector2(sz.x - 5, 5), Vector2(sz.x - 5 - bl, 5), b_col, 1.5)
	_map_canvas.draw_line(Vector2(sz.x - 5, 5), Vector2(sz.x - 5, 5 + bl), b_col, 1.5)
	_map_canvas.draw_line(Vector2(5, sz.y - 5), Vector2(5 + bl, sz.y - 5), b_col, 1.5)
	_map_canvas.draw_line(Vector2(5, sz.y - 5), Vector2(5, sz.y - 5 - bl), b_col, 1.5)
	_map_canvas.draw_line(Vector2(sz.x - 5, sz.y - 5), Vector2(sz.x - 5 - bl, sz.y - 5), b_col, 1.5)
	_map_canvas.draw_line(Vector2(sz.x - 5, sz.y - 5), Vector2(sz.x - 5, sz.y - 5 - bl), b_col, 1.5)


func _draw_coordinate_border_ticks(sz: Vector2) -> void:
	var font_sub: Font = _font_reg if _font_reg else ThemeDB.fallback_font
	var tick_col := Color(0.24, 0.64, 0.68, 0.36)
	var maj_tick_col := Color(0.32, 0.80, 0.78, 0.56)
	var lbl_col := Color(0.46, 0.72, 0.76, 0.64)

	# Top & bottom ruler graduations
	var cols_x: int = 8
	var left_m: float = 34.0
	var right_m: float = sz.x - 76.0
	if right_m > left_m + 60.0:
		for i in range(cols_x + 1):
			var tx: float = lerpf(left_m, right_m, float(i) / float(cols_x))
			_map_canvas.draw_line(Vector2(tx, 0.0), Vector2(tx, 6.0), maj_tick_col, 1.2)
			_map_canvas.draw_line(Vector2(tx, sz.y - 22.0), Vector2(tx, sz.y - 18.0), tick_col, 1.0)
			if i < cols_x:
				var mid_x: float = lerpf(left_m, right_m, (float(i) + 0.5) / float(cols_x))
				_map_canvas.draw_line(Vector2(mid_x, 0.0), Vector2(mid_x, 3.5), tick_col, 1.0)
				var ch: String = char(65 + i) # A..H
				_map_canvas.draw_string(font_sub, Vector2(mid_x - 3.0, 12.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, lbl_col)

	# Left & right ruler graduations
	var rows_y: int = 4
	var top_m: float = 22.0
	var bot_m: float = sz.y - 28.0
	if bot_m > top_m + 40.0:
		for j in range(rows_y + 1):
			var ty: float = lerpf(top_m, bot_m, float(j) / float(rows_y))
			_map_canvas.draw_line(Vector2(0.0, ty), Vector2(6.0, ty), maj_tick_col, 1.2)
			_map_canvas.draw_line(Vector2(sz.x - 6.0, ty), Vector2(sz.x, ty), tick_col, 1.0)
			if j < rows_y:
				var mid_y: float = lerpf(top_m, bot_m, (float(j) + 0.5) / float(rows_y))
				_map_canvas.draw_line(Vector2(0.0, mid_y), Vector2(3.5, mid_y), tick_col, 1.0)
				_map_canvas.draw_string(font_sub, Vector2(7.0, mid_y + 3.0), "0%d" % (j + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, lbl_col)


func _draw_compass_rose(sz: Vector2) -> void:
	var font_b: Font = _font_bold if _font_bold else ThemeDB.fallback_font
	var c := Vector2(sz.x - 38.0, 38.0)
	var r: float = 14.5

	# Subtle dark backing disc & outer degree ring
	_map_canvas.draw_circle(c, r + 5.5, Color(0.02, 0.045, 0.08, 0.78))
	_map_canvas.draw_arc(c, r + 3.5, 0.0, TAU, 36, Color(0.22, 0.68, 0.70, 0.45), 1.1, true)
	_map_canvas.draw_arc(c, r * 0.55, 0.0, TAU, 24, Color(0.18, 0.54, 0.60, 0.30), 0.9, true)

	# Minor diagonal ticks (NE, NW, SE, SW)
	for k in range(4):
		var a: float = PI * 0.25 + float(k) * (PI * 0.5)
		var d := Vector2(cos(a), sin(a))
		_map_canvas.draw_line(c + d * (r * 0.45), c + d * (r * 0.88), Color(0.32, 0.72, 0.76, 0.48), 1.0, true)

	# 4-point cardinal star needles (N highlighted in cyan/gold, E/S/W in slate-teal)
	var hw: float = 3.2
	# North (bright cyan + amber highlight)
	_map_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(hw, 0.0), c]), Color(0.28, 0.92, 1.0, 0.95))
	_map_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -r), c, c + Vector2(-hw, 0.0)]), Color(1.0, 0.78, 0.26, 0.92))
	# South
	_map_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, r), c + Vector2(hw, 0.0), c + Vector2(-hw, 0.0)]), Color(0.34, 0.58, 0.66, 0.72))
	# East & West
	_map_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(r, 0.0), c + Vector2(0.0, hw), c + Vector2(0.0, -hw)]), Color(0.36, 0.64, 0.72, 0.76))
	_map_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, 0.0), c + Vector2(0.0, hw), c + Vector2(0.0, -hw)]), Color(0.36, 0.64, 0.72, 0.76))
	_map_canvas.draw_circle(c, 2.0, Color(0.92, 0.98, 1.0, 0.95))

	# Cardinal labels (N / E / S / W)
	var fs: int = 8
	var n_col := Color(0.42, 0.96, 1.0, 0.98)
	var card_col := Color(0.64, 0.82, 0.88, 0.86)
	_map_canvas.draw_string(font_b, Vector2(c.x - 3.0, c.y - r - 6.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, n_col)
	_map_canvas.draw_string(font_b, Vector2(c.x - 2.6, c.y + r + 12.0), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, card_col)
	_map_canvas.draw_string(font_b, Vector2(c.x + r + 6.0, c.y + 3.0), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, card_col)
	_map_canvas.draw_string(font_b, Vector2(c.x - r - 13.5, c.y + 3.0), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, card_col)


func _draw_capsule_outer_glow() -> void:
	if _capsule_outline.size() < 4:
		return
	var pulse: float = 0.85 + 0.15 * sin(_anim_time * 2.2)
	_map_canvas.draw_polyline(_capsule_outline, Color(0.12, 0.72, 0.48, 0.10 * pulse), 16.0, true)
	_map_canvas.draw_polyline(_capsule_outline, Color(0.16, 0.82, 0.56, 0.18 * pulse), 9.0, true)


func _draw_region(rid: String, is_hover: bool, is_selected: bool) -> void:
	if not _region_polys.has(rid):
		return
	var poly: PackedVector2Array = _region_polys[rid]
	if poly.size() < 3:
		return
	var data: Dictionary = REGIONS[rid]
	var fill_col: Color = data["hover_fill"] if is_hover else data["fill"]

	# Special subtle glow pulse on The Heap (unlocked & current zone)
	if rid == "the_heap":
		var p: float = 0.5 + 0.5 * sin(_anim_time * 3.0)
		fill_col = fill_col.lerp(Color(0.36, 0.28, 0.10, 0.90), p * 0.22)

	_map_canvas.draw_colored_polygon(poly, fill_col)

	# Draw pre-clipped procedural biome fills & linework inside this region
	if _biome_cache.has(rid):
		var bucket: Dictionary = _biome_cache[rid]
		var boost: float = 1.18 if (is_hover or is_selected) else 1.0
		for f_item in bucket["fills"]:
			var fc: Color = f_item["color"]
			_map_canvas.draw_colored_polygon(f_item["poly"], fc)
		for l_item in bucket["lines"]:
			var lc: Color = l_item["color"]
			lc.a = minf(1.0, lc.a * boost)
			_map_canvas.draw_polyline(l_item["pts"], lc, float(l_item["width"]), true)

	# Animated floating shards in 5. The Void
	if rid == "the_void":
		for sh in _void_shards:
			var bob: float = sin(_anim_time * 1.8 + float(sh["phase"])) * 2.4
			var base_c: Vector2 = (sh["center"] as Vector2) + Vector2(0.0, bob)
			var pts_local: PackedVector2Array = sh["pts"]
			var world_pts := PackedVector2Array()
			for lp in pts_local:
				world_pts.append(base_c + lp)
			_map_canvas.draw_colored_polygon(world_pts, Color(0.10, 0.08, 0.22, 0.88))
			var closed_sh := PackedVector2Array(world_pts)
			closed_sh.append(world_pts[0])
			_map_canvas.draw_polyline(closed_sh, sh["col"], 1.1, true)

	# Uncharted / Corrupted Zone green hatching + organic scribbled contours + glitch scan-bars
	if rid == "uncharted":
		var hatch_col := Color(0.16, 0.68, 0.34, 0.30 if not is_hover else 0.44)
		for seg in _corrupted_hatches:
			_map_canvas.draw_polyline(seg, hatch_col, 1.1, true)
		var scribble_alpha: float = 0.44 + 0.14 * sin(_anim_time * 3.2)
		var scrib_col := Color(0.24, 0.88, 0.44, scribble_alpha)
		for wave in _corrupted_scribbles:
			_map_canvas.draw_polyline(wave, scrib_col, 1.5, true)
		for gb in _corrupted_glitch_bars:
			var g_pulse: float = maxf(0.0, sin(_anim_time * 4.5 + float(gb["phase"])))
			if g_pulse > 0.35:
				_map_canvas.draw_polyline(gb["pts"], Color(0.36, 1.0, 0.56, (g_pulse - 0.35) * 0.72), 2.0, true)

	# Subtle biome glow border for every region + active highlight rings
	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	var accent: Color = data["accent"]

	# Ambient region edge glow
	_map_canvas.draw_polyline(closed, Color(accent.r, accent.g, accent.b, 0.14), 3.6, true)

	if rid == "the_heap":
		var glow_a: float = 0.55 + 0.35 * sin(_anim_time * 3.4)
		_map_canvas.draw_polyline(closed, Color(0.24, 0.90, 1.0, glow_a * 0.45), 5.0, true)
		_map_canvas.draw_polyline(closed, Color(1.0, 0.74, 0.22, 0.92), 2.2, true)

	if is_selected:
		_map_canvas.draw_polyline(closed, Color(accent.r, accent.g, accent.b, 0.34), 5.5, true)
		_map_canvas.draw_polyline(closed, accent.lightened(0.15), 2.2, true)
	elif is_hover:
		_map_canvas.draw_polyline(closed, Color(0.88, 0.96, 1.0, 0.85), 2.0, true)


func _get_heap_beacon_pos() -> Vector2:
	if _heap_trail_pts.is_empty():
		return _uv_to_px(REGIONS["the_heap"]["beacon_uv"])
	if _heap_trail_pts.size() == 1:
		return _heap_trail_pts[0]
	var seg_f: float = clampf(_heap_progress_ratio, 0.0, 1.0) * float(_heap_trail_pts.size() - 1)
	var idx0: int = clampi(int(floor(seg_f)), 0, _heap_trail_pts.size() - 2)
	var frac: float = clampf(seg_f - float(idx0), 0.0, 1.0)
	return _heap_trail_pts[idx0].lerp(_heap_trail_pts[idx0 + 1], frac)


func _draw_heap_route_trail(sz: Vector2) -> void:
	if _heap_trail_pts.size() < 2:
		return

	var b_pos: Vector2 = _get_heap_beacon_pos()
	var seg_f: float = clampf(_heap_progress_ratio, 0.0, 1.0) * float(_heap_trail_pts.size() - 1)
	var reached_idx: int = clampi(int(floor(seg_f)), 0, _heap_trail_pts.size() - 1)

	# Full route dark backdrop + unvisited amber-slate line
	_map_canvas.draw_polyline(_heap_trail_pts, Color(0.04, 0.02, 0.01, 0.85), 4.0, true)
	_map_canvas.draw_polyline(_heap_trail_pts, Color(0.76, 0.56, 0.26, 0.55), 1.6, true)

	# Completed route segment glowing cyan-gold up to live player beacon
	if _heap_progress_ratio > 0.005:
		var done_pts := PackedVector2Array()
		for i in range(reached_idx + 1):
			done_pts.append(_heap_trail_pts[i])
		if done_pts[done_pts.size() - 1].distance_to(b_pos) > 0.5:
			done_pts.append(b_pos)
		if done_pts.size() >= 2:
			_map_canvas.draw_polyline(done_pts, Color(0.24, 0.92, 1.0, 0.35), 4.5, true)
			_map_canvas.draw_polyline(done_pts, Color(1.0, 0.84, 0.32, 0.95), 2.0, true)

	# Draw the 8 section waypoint dots (Drop/L1 .. Boss Clearing)
	var last_i: int = _heap_trail_pts.size() - 1
	for i in range(_heap_trail_pts.size()):
		var pt: Vector2 = _heap_trail_pts[i]
		var is_boss_node: bool = (i == last_i)
		var is_reached: bool = (float(i) <= seg_f + 0.05)

		if is_boss_node:
			# Boss Clearing hazard diamond / target ring
			var boss_col := Color(1.0, 0.30, 0.24, 0.95)
			_map_canvas.draw_circle(pt, 4.4, Color(0.16, 0.03, 0.03, 0.92))
			_map_canvas.draw_arc(pt, 4.8, 0.0, TAU, 16, boss_col, 1.4, true)
			_map_canvas.draw_circle(pt, 2.0, boss_col)
		elif is_reached:
			_map_canvas.draw_circle(pt, 3.2, Color(0.06, 0.14, 0.18, 0.95))
			_map_canvas.draw_circle(pt, 2.3, Color(1.0, 0.82, 0.28, 0.98))
		else:
			_map_canvas.draw_circle(pt, 2.8, Color(0.10, 0.08, 0.05, 0.92))
			_map_canvas.draw_arc(pt, 2.8, 0.0, TAU, 12, Color(0.86, 0.66, 0.32, 0.72), 1.1, true)

	# Pulsing "YOU ARE HERE" beacon at live interpolated position
	var wave_t: float = fmod(_anim_time * 0.85, 1.0)
	var ring_r: float = lerpf(4.5, 19.0, wave_t)
	var ring_a: float = (1.0 - wave_t) * 0.85
	_map_canvas.draw_arc(b_pos, ring_r, 0.0, TAU, 28, Color(0.24, 0.94, 1.0, ring_a), 1.8, true)

	var wave_t2: float = fmod(_anim_time * 0.85 + 0.5, 1.0)
	var ring_r2: float = lerpf(4.5, 19.0, wave_t2)
	var ring_a2: float = (1.0 - wave_t2) * 0.65
	_map_canvas.draw_arc(b_pos, ring_r2, 0.0, TAU, 28, Color(1.0, 0.76, 0.22, ring_a2), 1.5, true)

	var core_pulse: float = 4.2 + 0.9 * sin(_anim_time * 5.0)
	_map_canvas.draw_circle(b_pos, core_pulse + 2.6, Color(0.22, 0.90, 1.0, 0.35))
	_map_canvas.draw_circle(b_pos, core_pulse, Color(1.0, 0.78, 0.20, 1.0))
	_map_canvas.draw_circle(b_pos, 2.0, Color(1.0, 1.0, 1.0, 1.0))

	# Compact "YOU ARE HERE" pill clamped cleanly within canvas bounds
	var font_use: Font = _font_bold if _font_bold else ThemeDB.fallback_font
	var y_txt := "YOU ARE HERE"
	var y_fs: int = 8
	var y_sz: Vector2 = font_use.get_string_size(y_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, y_fs)
	var pill_w: float = y_sz.x + 10.0
	var pill_h: float = 14.0
	var px: float = clampf(b_pos.x - pill_w * 0.5, 10.0, sz.x - pill_w - 10.0)
	var py: float = b_pos.y + 9.0
	var pill_r := Rect2(px, py, pill_w, pill_h)
	_map_canvas.draw_rect(pill_r, Color(0.04, 0.12, 0.18, 0.94), true)
	_map_canvas.draw_rect(pill_r, Color(0.26, 0.92, 1.0, 0.92), false, 1.1)
	_map_canvas.draw_string(
		font_use,
		Vector2(px + 5.0, py + 10.5),
		y_txt,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		y_fs,
		Color(0.94, 0.99, 1.0, 1.0)
	)


func _draw_internal_borders() -> void:
	var seam_col := Color(0.42, 0.56, 0.62, 0.72)
	var shadow_col := Color(0.01, 0.02, 0.04, 0.75)

	# Shared internal divider lines
	var lines: Array[PackedVector2Array] = [
		# Left spine (Heap/Farmland/Forest <-> Center)
		PackedVector2Array([_uv_to_px(Vector2(0.31, 0.0)), _uv_to_px(Vector2(0.315, 0.25)), _uv_to_px(Vector2(0.32, 0.45)), _uv_to_px(Vector2(0.35, 0.73)), _uv_to_px(Vector2(0.40, 1.0))]),
		# New City / Underground Tunnel horizontal divider
		PackedVector2Array([_uv_to_px(Vector2(0.315, 0.25)), _uv_to_px(Vector2(0.58, 0.25))]),
		# Center / Ruins vertical divider
		PackedVector2Array([_uv_to_px(Vector2(0.58, 0.0)), _uv_to_px(Vector2(0.58, 0.45))]),
		# Mid-horizontal divider (Heap/Tunnel/Ruins <-> Farmland/Void)
		PackedVector2Array([_uv_to_px(Vector2(_u_left(0.45), 0.45)), _uv_to_px(Vector2(0.32, 0.45)), _uv_to_px(Vector2(0.58, 0.45)), _uv_to_px(Vector2(0.755, 0.45))]),
		# Lower horizontal divider (Farmland/Void <-> Forest/Corrupted)
		PackedVector2Array([_uv_to_px(Vector2(_u_left(0.73), 0.73)), _uv_to_px(Vector2(0.35, 0.73)), _uv_to_px(Vector2(0.56, 0.75)), _uv_to_px(Vector2(0.77, 0.73))]),
		# Right crescent divider (Ruins/Void/Corrupted <-> Dunes)
		PackedVector2Array([_uv_to_px(Vector2(0.80, 0.0)), _uv_to_px(Vector2(0.77, 0.24)), _uv_to_px(Vector2(0.755, 0.45)), _uv_to_px(Vector2(0.75, 0.60)), _uv_to_px(Vector2(0.77, 0.73)), _uv_to_px(Vector2(0.80, 1.0))]),
	]

	for line in lines:
		_map_canvas.draw_polyline(line, shadow_col, 4.0, true)
		_map_canvas.draw_polyline(line, seam_col, 1.6, true)


func _draw_capsule_perimeter() -> void:
	if _capsule_outline.size() < 4:
		return
	# Weathered glowing green/teal outer border matching the green perimeter of the sketch
	_map_canvas.draw_polyline(_capsule_outline, Color(0.05, 0.14, 0.11, 0.95), 6.5, true)
	_map_canvas.draw_polyline(_capsule_outline, Color(0.18, 0.78, 0.54, 0.94), 3.4, true)
	_map_canvas.draw_polyline(_capsule_outline, Color(0.52, 0.98, 0.78, 0.68), 1.2, true)


func _draw_connection_arrow(conn: Dictionary, highlighted: bool) -> void:
	var p_from: Vector2 = _uv_to_px(conn["from"])
	var p_to: Vector2 = _uv_to_px(conn["to"])
	var is_tunnel: bool = (conn["type"] == "tunnel")

	var main_col: Color
	var glow_col: Color
	if is_tunnel:
		main_col = Color(1.0, 0.44, 0.86, 1.0) if highlighted else Color(0.95, 0.32, 0.76, 0.94)
		glow_col = Color(0.96, 0.24, 0.74, 0.45 if highlighted else 0.26)
	else:
		main_col = Color(1.0, 1.0, 1.0, 1.0) if highlighted else Color(0.88, 0.92, 0.96, 0.92)
		glow_col = Color(0.55, 0.88, 1.0, 0.36 if highlighted else 0.14)

	var line_w: float = 2.6 if highlighted else 2.0
	var head_len: float = 7.5 if highlighted else 6.5
	var head_w: float = 4.6 if highlighted else 4.0

	var pts: PackedVector2Array
	var dir_start: Vector2
	var dir_end: Vector2

	if conn.has("ctrl"):
		var p_ctrl: Vector2 = _uv_to_px(conn["ctrl"])
		pts = PackedVector2Array()
		var steps: int = 12
		for i in range(steps + 1):
			var t: float = float(i) / float(steps)
			var inv: float = 1.0 - t
			pts.append(inv * inv * p_from + 2.0 * inv * t * p_ctrl + t * t * p_to)
		dir_start = (pts[0] - pts[1]).normalized()
		dir_end = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
	else:
		pts = PackedVector2Array([p_from, p_to])
		dir_start = (p_from - p_to).normalized()
		dir_end = (p_to - p_from).normalized()

	# Trim shaft slightly so arrowheads stay razor sharp
	var shaft := PackedVector2Array(pts)
	shaft[0] = p_from - dir_start * (head_len * 0.65)
	shaft[shaft.size() - 1] = p_to - dir_end * (head_len * 0.65)

	# Dark shadow + colored glow + crisp shaft
	_map_canvas.draw_polyline(shaft, Color(0.01, 0.02, 0.04, 0.80), line_w + 3.2, true)
	_map_canvas.draw_polyline(shaft, glow_col, line_w + 2.6, true)
	_map_canvas.draw_polyline(shaft, main_col, line_w, true)

	# Both arrowheads (<->)
	_draw_arrowhead(p_from, dir_start, head_len, head_w, main_col)
	_draw_arrowhead(p_to, dir_end, head_len, head_w, main_col)


func _draw_arrowhead(tip: Vector2, dir: Vector2, length: float, half_w: float, col: Color) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var base := tip - dir * length
	var p1 := base + perp * half_w
	var p2 := base - perp * half_w
	# Dark outline behind triangle
	var s_base := tip - dir * (length + 1.2)
	var shadow_tri := PackedVector2Array([tip + dir * 1.0, s_base + perp * (half_w + 1.2), s_base - perp * (half_w + 1.2)])
	_map_canvas.draw_colored_polygon(shadow_tri, Color(0.01, 0.02, 0.04, 0.82))
	_map_canvas.draw_colored_polygon(PackedVector2Array([tip, p1, p2]), col)


func _draw_padlock_icon(top_left: Vector2, col: Color, scale_f: float = 1.0) -> void:
	var bw: float = 7.0 * scale_f
	var bh: float = 5.4 * scale_f
	var sh_r: float = 2.4 * scale_f
	var cx: float = top_left.x + bw * 0.5
	var body_y: float = top_left.y + sh_r + 1.4 * scale_f
	# Shackle arch
	_map_canvas.draw_arc(Vector2(cx, body_y), sh_r, PI, TAU, 10, col, 1.3 * scale_f, true)
	# Lock body
	_map_canvas.draw_rect(Rect2(top_left.x, body_y, bw, bh), col, true)
	# Dark keyhole dot
	_map_canvas.draw_circle(Vector2(cx, body_y + bh * 0.5), 1.0 * scale_f, Color(0.03, 0.05, 0.08, 0.95))


func _draw_region_label(rid: String, is_hover: bool, is_selected: bool) -> void:
	var data: Dictionary = REGIONS[rid]
	var center: Vector2 = _uv_to_px(data["label_uv"])
	var lines: Array = data["map_lines"]
	var unlocked: bool = _is_zone_unlocked(rid)
	var is_curr: bool = _is_current_zone(rid)
	var is_uncharted: bool = bool(data.get("is_uncharted", false))

	var font_use: Font = _font_bold if _font_bold else ThemeDB.fallback_font
	var font_sub: Font = _font_reg if _font_reg else font_use
	var f_size: int = 12 if rid == "the_heap" or rid == "the_void" else 11
	if rid == "underground_tunnel":
		f_size = 9

	var text_col: Color
	if is_curr:
		text_col = Color(1.0, 0.94, 0.72, 1.0)
	elif is_uncharted:
		text_col = Color(0.46, 0.96, 0.60, 0.98)
	elif is_hover or is_selected:
		text_col = Color(0.96, 0.99, 1.0, 1.0)
	else:
		text_col = Color(0.76, 0.83, 0.90, 0.92)

	# Dark readability pill behind Uncharted label so it pops over the green scribbles
	if is_uncharted:
		var pill_rect := Rect2(center - Vector2(68.0, 17.0), Vector2(136.0, 34.0))
		_map_canvas.draw_rect(pill_rect, Color(0.02, 0.06, 0.04, 0.86), true)
		_map_canvas.draw_rect(pill_rect, Color(0.22, 0.80, 0.42, 0.58), false, 1.0)

	# Draw main region name lines
	var line_h: float = float(f_size) + 3.0
	var total_h: float = float(lines.size()) * line_h
	var start_y: float = center.y - total_h * 0.5 + float(f_size) * 0.82

	for i in range(lines.size()):
		var txt: String = str(lines[i])
		var sz_txt: Vector2 = font_use.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_size)
		var pos := Vector2(center.x - sz_txt.x * 0.5, start_y + float(i) * line_h)
		_map_canvas.draw_string(font_use, pos + Vector2(1.0, 1.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_size, Color(0.0, 0.0, 0.0, 0.90))
		_map_canvas.draw_string(font_use, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_size, text_col)

	# Crisp padlock + BLOCAT badge for locked zones (2..7)
	if not unlocked and not is_uncharted:
		var tag := "BLOCAT"
		var tag_size: int = 8
		var t_sz: Vector2 = font_sub.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size)
		var total_w: float = 9.0 + t_sz.x
		var ty: float = start_y + float(lines.size()) * line_h + 1.0
		var tx: float = center.x - total_w * 0.5
		var lock_col := Color(0.76, 0.52, 0.56, 0.84)
		_draw_padlock_icon(Vector2(tx, ty - 7.5), lock_col, 0.82)
		_map_canvas.draw_string(font_sub, Vector2(tx + 10.0, ty + 1.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size, Color(0.0, 0.0, 0.0, 0.78))
		_map_canvas.draw_string(font_sub, Vector2(tx + 9.0, ty), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size, Color(0.68, 0.74, 0.82, 0.82))


func _draw_mini_double_arrow(p0: Vector2, p1: Vector2, col: Color) -> void:
	_map_canvas.draw_line(p0 + Vector2(3.0, 0.0), p1 - Vector2(3.0, 0.0), col, 1.8, true)
	_map_canvas.draw_colored_polygon(PackedVector2Array([p0, p0 + Vector2(4.2, -2.6), p0 + Vector2(4.2, 2.6)]), col)
	_map_canvas.draw_colored_polygon(PackedVector2Array([p1, p1 + Vector2(-4.2, -2.6), p1 + Vector2(-4.2, 2.6)]), col)


func _draw_legend(sz: Vector2) -> void:
	var font_sub: Font = _font_reg if _font_reg else ThemeDB.fallback_font
	var fs: int = 9

	# Sleek translucent cartographic legend bar at the bottom of the map frame
	var bar_h: float = 19.0
	_map_canvas.draw_rect(Rect2(0.0, sz.y - bar_h, sz.x, bar_h), Color(0.02, 0.035, 0.06, 0.84), true)
	_map_canvas.draw_line(Vector2(0.0, sz.y - bar_h), Vector2(sz.x, sz.y - bar_h), Color(0.18, 0.44, 0.50, 0.35), 1.0)

	var y: float = sz.y - 6.0
	var x: float = 14.0
	var gap: float = 18.0

	# Item 1: ● Zona Curenta
	_map_canvas.draw_circle(Vector2(x + 4.0, y - 3.2), 4.6, Color(0.24, 0.90, 1.0, 0.28))
	_map_canvas.draw_circle(Vector2(x + 4.0, y - 3.2), 3.3, Color(1.0, 0.76, 0.20, 1.0))
	var t1 := "Zona Curenta"
	_map_canvas.draw_string(font_sub, Vector2(x + 12.0, y), t1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.98, 0.88, 0.62, 0.95))
	x += 12.0 + font_sub.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap

	# Item 2: ↔ Ruta Suprafata
	_draw_mini_double_arrow(Vector2(x, y - 3.2), Vector2(x + 18.0, y - 3.2), Color(0.92, 0.96, 1.0, 0.96))
	var t2 := "Ruta Suprafata"
	_map_canvas.draw_string(font_sub, Vector2(x + 23.0, y), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.86, 0.92, 0.98, 0.92))
	x += 23.0 + font_sub.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap

	# Item 3: ↔ Tunel Subteran
	_draw_mini_double_arrow(Vector2(x, y - 3.2), Vector2(x + 18.0, y - 3.2), Color(0.96, 0.38, 0.82, 0.98))
	var t3 := "Tunel Subteran"
	_map_canvas.draw_string(font_sub, Vector2(x + 23.0, y), t3, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.98, 0.66, 0.90, 0.95))
	x += 23.0 + font_sub.get_string_size(t3, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap

	# Item 4: 🔒 Blocat
	_draw_padlock_icon(Vector2(x, y - 8.2), Color(0.92, 0.56, 0.60, 0.95), 0.95)
	var t4 := "Blocat"
	_map_canvas.draw_string(font_sub, Vector2(x + 11.0, y), t4, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.94, 0.68, 0.72, 0.94))

	# Subtle interaction hint on right side
	var click_hint := "Click / Hover pe sector pentru detalii"
	var h_sz: Vector2 = font_sub.get_string_size(click_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	if sz.x - h_sz.x - 14.0 > x + 65.0:
		_map_canvas.draw_string(font_sub, Vector2(sz.x - h_sz.x - 14.0, y), click_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.56, 0.70, 0.80, 0.82))
