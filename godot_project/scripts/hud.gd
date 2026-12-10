extends CanvasLayer
# hud.gd - V9 High-Fidelity HUD with Drag & Drop Inventory matching user reference

@onready var hp_fill: ColorRect = $HUDPanel/VBox/HPContainer/HPTrack/HPFill
@onready var hp_label: Label = $HUDPanel/VBox/HPContainer/HPLabel
@onready var ep_fill: ColorRect = $HUDPanel/VBox/EPContainer/EPTrack/EPFill
@onready var ep_label: Label = $HUDPanel/VBox/EPContainer/EPLabel
@onready var shield_fill: ColorRect = $HUDPanel/VBox/ShieldContainer/ShieldTrack/ShieldFill
@onready var shield_label: Label = $HUDPanel/VBox/ShieldContainer/ShieldLabel

@onready var weapon_primary_lbl: Label = $WeaponCard/VBox/PrimaryLbl
@onready var weapon_secondary_lbl: Label = $WeaponCard/VBox/SecondaryLbl
@onready var grenade_lbl: Label = $WeaponCard/VBox/GrenadeLbl
@onready var bandage_lbl: Label = get_node_or_null("WeaponCard/VBox/BandageLbl")
@onready var map_badge_btn: Button = get_node_or_null("MapBadge")

@onready var boss_panel: Panel = $BossPanel
@onready var boss_bar: ProgressBar = $BossPanel/BossBar
@onready var boss_phase_lbl: Label = $BossPanel/PhaseLabel

@onready var inv_modal: Control = $InventoryModal
@onready var slot_main_ui: InventorySlotUI = $InventoryModal/Panel/HBox/LeftCol/SlotMain
@onready var slot_sec_ui: InventorySlotUI = $InventoryModal/Panel/HBox/LeftCol/SlotSec
@onready var backpack_grid: GridContainer = $InventoryModal/Panel/HBox/RightCol/BackpackGrid

const PauseMenuClass = preload("res://scripts/pause_menu.gd")
const WORLD_MAP_SCENE_PATH: String = "res://scenes/world_map.tscn"

var selected_slot_loc: String = ""
var selected_slot_idx: int = -1
var pause_menu: Control = null
var world_map_instance: Node = null
var _map_was_open_at_frame_start: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hud")
	layer = 100
	if boss_panel: boss_panel.visible = false
	if inv_modal: inv_modal.visible = false

	pause_menu = PauseMenuClass.new()
	add_child(pause_menu)

	_setup_map_badge()

	slot_main_ui.slot_type = "main"
	slot_main_ui.slot_index = 0

	slot_sec_ui.slot_type = "sec"
	slot_sec_ui.slot_index = 0

	GameManager.player_health_changed.connect(_on_hp_changed)
	GameManager.player_energy_changed.connect(_on_ep_changed)
	GameManager.player_shield_changed.connect(_on_shield_changed)
	GameManager.weapon_swapped.connect(_on_weapon_swapped)
	GameManager.inventory_updated.connect(_update_inventory_ui)
	GameManager.boss_health_changed.connect(_on_boss_health)
	GameManager.boss_defeated.connect(_on_boss_defeated)
	GameManager.keybinds_updated.connect(_update_hud_display)

	_setup_backpack_slots()
	_update_hud_display()

func _process(_dt: float) -> void:
	_map_was_open_at_frame_start = _is_world_map_open()

func _setup_map_badge() -> void:
	if not map_badge_btn:
		return
	map_badge_btn.focus_mode = Control.FOCUS_NONE
	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = Color(0.05, 0.09, 0.15, 0.82)
	sb_norm.border_color = Color(0.22, 0.78, 0.98, 0.65)
	sb_norm.set_border_width_all(1)
	sb_norm.set_corner_radius_all(5)
	var sb_hover := sb_norm.duplicate()
	sb_hover.bg_color = Color(0.09, 0.18, 0.28, 0.94)
	sb_hover.border_color = Color(0.35, 0.92, 1.0, 0.95)
	map_badge_btn.add_theme_stylebox_override("normal", sb_norm)
	map_badge_btn.add_theme_stylebox_override("hover", sb_hover)
	map_badge_btn.add_theme_stylebox_override("pressed", sb_hover)
	map_badge_btn.pressed.connect(func():
		if pause_menu and pause_menu.visible:
			return
		_close_inventory()
		toggle_world_map()
	)

func _get_or_create_world_map() -> Node:
	if is_instance_valid(world_map_instance):
		return world_map_instance
	var existing := get_tree().get_first_node_in_group("world_map")
	if is_instance_valid(existing):
		world_map_instance = existing
		return world_map_instance
	if not ResourceLoader.exists(WORLD_MAP_SCENE_PATH):
		return null
	var map_scene = load(WORLD_MAP_SCENE_PATH)
	if not map_scene:
		return null
	world_map_instance = map_scene.instantiate()
	if world_map_instance is CanvasLayer and world_map_instance.layer <= layer:
		world_map_instance.layer = layer + 10
	add_child(world_map_instance)
	return world_map_instance

func _is_world_map_open() -> bool:
	if not is_instance_valid(world_map_instance):
		return false
	if world_map_instance.has_method("is_open"):
		return bool(world_map_instance.is_open())
	return bool(world_map_instance.get("visible"))

func toggle_world_map() -> void:
	var wm := _get_or_create_world_map()
	if not is_instance_valid(wm):
		return
	if not _is_world_map_open():
		_close_inventory()
	if wm.has_method("toggle_map"):
		wm.toggle_map()
	elif "visible" in wm:
		wm.visible = not wm.visible

func open_world_map() -> void:
	var wm := _get_or_create_world_map()
	if not is_instance_valid(wm):
		return
	_close_inventory()
	if wm.has_method("open_map"):
		wm.open_map()
	elif wm.has_method("toggle_map") and not _is_world_map_open():
		wm.toggle_map()

func close_world_map() -> void:
	if not is_instance_valid(world_map_instance):
		return
	if world_map_instance.has_method("close_map"):
		world_map_instance.close_map()
	elif "visible" in world_map_instance:
		world_map_instance.visible = false

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if (pause_menu and pause_menu.visible) or _is_world_map_open():
			return
		_toggle_inventory()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.is_pressed() and not event.is_echo() and event.keycode == KEY_ESCAPE):
		if _is_world_map_open():
			close_world_map()
			get_viewport().set_input_as_handled()
		elif inv_modal and inv_modal.visible:
			_close_inventory()
			get_viewport().set_input_as_handled()
		elif pause_menu:
			if pause_menu.visible:
				pause_menu.close_pause_menu()
			else:
				pause_menu.open_pause_menu()
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	var is_map_press: bool = false
	if InputMap.has_action("world_map") and event.is_action_pressed("world_map"):
		is_map_press = true
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and event.keycode == KEY_M:
		is_map_press = true

	if is_map_press:
		if pause_menu and pause_menu.visible:
			return
		# If world_map already closed itself on this frame's event, do not re-open it
		if _map_was_open_at_frame_start and not _is_world_map_open():
			get_viewport().set_input_as_handled()
			return
		_close_inventory()
		toggle_world_map()
		get_viewport().set_input_as_handled()

func _toggle_inventory() -> void:
	if inv_modal:
		inv_modal.visible = not inv_modal.visible
		selected_slot_loc = ""
		selected_slot_idx = -1
		if inv_modal.visible:
			_update_inventory_ui()

func _close_inventory() -> void:
	if inv_modal and inv_modal.visible:
		inv_modal.visible = false
		selected_slot_loc = ""
		selected_slot_idx = -1

func _setup_backpack_slots() -> void:
	if not backpack_grid: return
	for child in backpack_grid.get_children():
		child.queue_free()

	var slot_scene = preload("res://scenes/inventory_slot_ui.tscn")
	for i in range(9):
		var slot_inst = slot_scene.instantiate()
		slot_inst.slot_type = "backpack"
		slot_inst.slot_index = i
		backpack_grid.add_child(slot_inst)

func _update_inventory_ui() -> void:
	_update_hud_display()
	if not inv_modal or not inv_modal.visible:
		return

	# Update Main Hand Slot
	slot_main_ui.update_slot(GameManager.main_hand, selected_slot_loc == "main")

	# Update Secondary Hand Slot
	slot_sec_ui.update_slot(GameManager.secondary_hand, selected_slot_loc == "sec")

	# Update Backpack 3x3 Grid
	var slots = backpack_grid.get_children()
	for i in range(slots.size()):
		var slot_ctrl = slots[i] as InventorySlotUI
		if slot_ctrl and i < GameManager.backpack.size():
			var is_sel = (selected_slot_loc == "backpack" and selected_slot_idx == i)
			slot_ctrl.update_slot(GameManager.backpack[i], is_sel)

func _on_slot_ui_clicked(loc: String, idx: int) -> void:
	var clicked_item = GameManager.get_slot_item(loc, idx)
	if clicked_item.get("type", "") == "grenade":
		GameManager.set_active_grenade(clicked_item.get("id", "frag"))

	if selected_slot_loc == "":
		selected_slot_loc = loc
		selected_slot_idx = idx
	else:
		if selected_slot_loc == loc and selected_slot_idx == idx:
			selected_slot_loc = ""
			selected_slot_idx = -1
		else:
			GameManager.swap_slots(selected_slot_loc, selected_slot_idx, loc, idx)
			selected_slot_loc = ""
			selected_slot_idx = -1
	_update_inventory_ui()

func _update_hud_display() -> void:
	var hp_pct = clamp(GameManager.player_hp / GameManager.player_max_hp, 0.0, 1.0)
	var ep_pct = clamp(GameManager.player_ep / GameManager.player_max_ep, 0.0, 1.0)
	var shield_pct = clamp(GameManager.player_shield / GameManager.player_max_shield, 0.0, 1.0)

	if hp_fill: hp_fill.size.x = 180.0 * hp_pct
	if hp_label: hp_label.text = "ARMOR: " + str(int(GameManager.player_hp)) + " / " + str(int(GameManager.player_max_hp))

	if ep_fill: ep_fill.size.x = 180.0 * ep_pct
	if ep_label: ep_label.text = "CORE STAMINA: " + str(int(GameManager.player_ep)) + " / " + str(int(GameManager.player_max_ep))

	if shield_fill: shield_fill.size.x = 180.0 * shield_pct
	if shield_label: shield_label.text = "SHIELD: " + str(int(GameManager.player_shield)) + " / " + str(int(GameManager.player_max_shield))

	var m_name: String = "UNARMED" if GameManager.main_hand.is_empty() else str(GameManager.main_hand.get("name", "UNARMED"))
	var s_name: String = "EMPTY" if GameManager.secondary_hand.is_empty() else str(GameManager.secondary_hand.get("name", "EMPTY"))
	if weapon_primary_lbl: weapon_primary_lbl.text = "MAIN HAND: " + m_name.to_upper()
	if weapon_secondary_lbl: weapon_secondary_lbl.text = "SECONDARY: " + s_name.to_upper()
	if grenade_lbl:
		var g_cnt = GameManager.get_grenade_count(GameManager.active_grenade)
		var g_key = GameManager.get_action_binding_text("grenade")
		var c_key = GameManager.get_action_binding_text("cycle_grenade")
		grenade_lbl.text = "GRENADE [" + g_key + " / " + c_key + "]: " + GameManager.active_grenade.to_upper() + " (x" + str(g_cnt) + ")"
	if bandage_lbl:
		var b_cnt = GameManager.get_bandage_count()
		var h_key = GameManager.get_action_binding_text("heal")
		bandage_lbl.text = "BANDAGE [" + h_key + "]: x" + str(b_cnt)

func _on_hp_changed(_hp: float, _mx: float) -> void: _update_hud_display()
func _on_ep_changed(_ep: float, _mx: float) -> void: _update_hud_display()
func _on_shield_changed(_sh: float, _mx: float) -> void: _update_hud_display()
func _on_weapon_swapped(_p: String, _s: String) -> void: _update_hud_display()

func _on_boss_health(curr: float, mx: float, phase: int) -> void:
	if boss_panel:
		boss_panel.visible = true
		boss_bar.max_value = mx
		boss_bar.value = curr
		if boss_phase_lbl:
			var p_title = "PHASE 2 - ENRAGED CRUSHER" if phase == 2 else "PHASE 1 - COMPACTOR OVERLOAD"
			boss_phase_lbl.text = p_title + " (" + str(int(ceil(curr))) + " / " + str(int(mx)) + " HP)"

func _on_boss_defeated() -> void:
	if boss_panel:
		boss_bar.value = 0.0
		if boss_phase_lbl:
			boss_phase_lbl.text = "★ VICTORY! THE CRUSHER TITAN DEFEATED! ★"
			boss_phase_lbl.add_theme_color_override("font_color", Color(0.25, 1.0, 0.45, 1.0))
