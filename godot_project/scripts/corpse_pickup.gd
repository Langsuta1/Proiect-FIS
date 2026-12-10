extends Area2D
class_name CorpsePickup
# corpse_pickup.gd - Interactable L2 Fallen Robot Corpse granting Laser Blaster + Mana/EP tutorial

signal corpse_looted()

const CORPSE_TEX_PATH: String = "res://assets/fallen_robot_corpse.png"
const LOOTED_TEX_PATH: String = "res://assets/fallen_robot_corpse_looted.png"

@export var show_mana_tutorial: bool = true

var is_looted: bool = false
var is_player_nearby: bool = false
var _popup_layer: CanvasLayer = null
var _popup_panel: PanelContainer = null
var _popup_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/PromptLabel

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	GameManager.keybinds_updated.connect(_refresh_prompt_text)

	_apply_texture(false)
	_refresh_prompt_text()
	if prompt_panel:
		prompt_panel.visible = false

	# If player already owns Laser Blaster (e.g., loaded save), mark corpse looted
	if _player_already_has_blaster():
		is_looted = true
		_apply_texture(true)

func _player_already_has_blaster() -> bool:
	if GameManager.main_hand.get("id", "") == "blaster":
		return true
	if GameManager.secondary_hand.get("id", "") == "blaster":
		return true
	for slot in GameManager.backpack:
		if slot is Dictionary and slot.get("id", "") == "blaster":
			return true
	return false

func _apply_texture(looted: bool) -> void:
	if not sprite:
		return
	var path: String = LOOTED_TEX_PATH if looted else CORPSE_TEX_PATH
	if ResourceLoader.exists(path):
		sprite.texture = load(path)
	queue_redraw()

func _draw() -> void:
	# Fallback crisp visual if texture hasn't been imported yet
	if sprite and sprite.texture == null:
		draw_rect(Rect2(-28, -14, 56, 28), Color(0.24, 0.27, 0.33, 1.0), true)
		draw_rect(Rect2(-28, -14, 56, 28), Color(0.22, 0.78, 1.0, 0.9), false, 1.5)
		if not is_looted:
			draw_rect(Rect2(6, -8, 18, 8), Color(0.22, 0.85, 1.0, 1.0), true)
	elif not is_looted:
		# Subtle pulsing cyan laser-core gleam on the unlooted fallen robot
		var pulse := 0.5 + 0.4 * sin(Time.get_ticks_msec() / 200.0)
		draw_circle(Vector2(10, -4), 4.0, Color(0.22, 0.88, 1.0, pulse))
		draw_circle(Vector2(10, -4), 1.8, Color(0.92, 1.0, 1.0, pulse))

func _refresh_prompt_text() -> void:
	if not prompt_label:
		return
	var key_txt: String = GameManager.get_action_binding_text("interact")
	prompt_label.text = "[%s] RIDICA LASER BLASTER" % key_txt

func _process(dt: float) -> void:
	if not is_looted:
		queue_redraw()
		if is_player_nearby and Input.is_action_just_pressed("interact"):
			_loot_corpse()
	elif _popup_layer and is_instance_valid(_popup_layer):
		_popup_timer -= dt
		if _popup_timer <= 0.0 or Input.is_action_just_pressed("attack_ranged") or Input.is_action_just_pressed("ui_accept"):
			# Wait at least 2.2s before auto-closing on fire so player reads the Mana note
			if _popup_timer <= 7.8:
				_fade_out_popup()

func _on_body_entered(body: Node2D) -> void:
	if body is Player or body.is_in_group("player"):
		is_player_nearby = true
		if prompt_panel and not is_looted:
			_refresh_prompt_text()
			prompt_panel.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body is Player or body.is_in_group("player"):
		is_player_nearby = false
		if prompt_panel:
			prompt_panel.visible = false

func _loot_corpse() -> void:
	if is_looted:
		return
	is_looted = true
	if prompt_panel:
		prompt_panel.visible = false
	_apply_texture(true)

	# Grant Laser Blaster via GameManager contract (with safe fallback)
	if GameManager.has_method("grant_laser_blaster"):
		GameManager.call("grant_laser_blaster")
	else:
		var blaster_item: Dictionary = {
			"id": "blaster",
			"name": "Laser Blaster",
			"type": "ranged",
			"icon": "laser_blaster_arm_32x32"
		}
		if GameManager.secondary_hand.is_empty():
			GameManager.secondary_hand = blaster_item
			GameManager.inventory_updated.emit()
			GameManager.weapon_swapped.emit(GameManager.primary_weapon, GameManager.secondary_weapon)
		else:
			GameManager.pickup_item(blaster_item)

	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(0.5, 1.4, 1.8, 1.0), 0.08)
		tw.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.2)

	_spawn_floating_feedback("LASER BLASTER OBTINUT!")
	corpse_looted.emit()

	if show_mana_tutorial:
		_show_laser_mana_tutorial()

func _spawn_floating_feedback(text_msg: String) -> void:
	var lbl := Label.new()
	lbl.text = text_msg
	lbl.position = Vector2(-84, -44)
	lbl.z_index = 20
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.25, 0.88, 1.0, 1.0))
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y - 28.0, 1.2)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 1.2)
	tw.tween_callback(lbl.queue_free)

func _show_laser_mana_tutorial() -> void:
	if _popup_layer and is_instance_valid(_popup_layer):
		return

	var ranged_key: String = GameManager.get_action_binding_text("attack_ranged")
	var melee_key: String = GameManager.get_action_binding_text("attack_melee")
	var swap_key: String = GameManager.get_action_binding_text("switch_weapon")

	_popup_layer = CanvasLayer.new()
	_popup_layer.layer = 90
	add_child(_popup_layer)
	_popup_timer = 10.0

	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_layer.add_child(anchor)

	_popup_panel = PanelContainer.new()
	_popup_panel.anchor_left = 0.5
	_popup_panel.anchor_right = 0.5
	_popup_panel.offset_left = -255.0
	_popup_panel.offset_right = 255.0
	_popup_panel.offset_top = 18.0
	_popup_panel.offset_bottom = 152.0
	_popup_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	sb.border_color = Color(0.22, 0.82, 1.0, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_popup_panel.add_theme_stylebox_override("panel", sb)
	anchor.add_child(_popup_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	_popup_panel.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.text = "ARMA NOUA: LASER BLASTER & CONSUM MANA (EP)"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", Color(0.26, 0.88, 1.0, 1.0))
	vbox.add_child(title_lbl)

	var body_lbl := Label.new()
	body_lbl.text = (
		"• Apasa [%s] pentru a trage cu Laser Blaster (sau [%s] pentru swap + %s).\n" % [ranged_key, swap_key, melee_key]
		+ "• Tinteste liber in orice directie cu cursorul mouse-ului!\n"
		+ "• CONSUM MANA / ENERGIE (EP): Fiecare lovitura Laser consuma 12 EP\n"
		+ "   din bara albastra de Energie (se regenereaza automat dupa 1s)."
	)
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_size_override("font_size", 11)
	body_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
	vbox.add_child(body_lbl)

	var hint_lbl := Label.new()
	hint_lbl.text = "Ideal impotriva dronelor zburatoare care urmeaza!"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 10)
	hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.28, 1.0))
	vbox.add_child(hint_lbl)

	_popup_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_popup_panel, "modulate:a", 1.0, 0.22)

func _fade_out_popup() -> void:
	if not _popup_layer or not is_instance_valid(_popup_layer):
		return
	var layer_ref := _popup_layer
	_popup_layer = null
	if _popup_panel and is_instance_valid(_popup_panel):
		var tw := create_tween()
		tw.tween_property(_popup_panel, "modulate:a", 0.0, 0.3)
		tw.tween_callback(layer_ref.queue_free)
	else:
		layer_ref.queue_free()
