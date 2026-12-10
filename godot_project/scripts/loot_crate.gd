extends Area2D
class_name LootCrate
# loot_crate.gd - Interactable L1 Bandage Crate with [E] prompt & Inventory/Heal tutorial banner

signal crate_opened()

const CLOSED_TEX_PATH: String = "res://assets/loot_crate_closed.png"
const OPEN_TEX_PATH: String = "res://assets/loot_crate_open.png"

@export var bandage_amount: int = 1
@export var show_heal_tutorial: bool = true

var is_opened: bool = false
var is_player_nearby: bool = false
var _popup_layer: CanvasLayer = null
var _popup_panel: PanelContainer = null
var _popup_title_lbl: Label = null
var _popup_body_lbl: Label = null
var _popup_hint_lbl: Label = null
var _popup_dismissed: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/PromptLabel

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	GameManager.keybinds_updated.connect(_refresh_prompt_text)

	if GameManager.has_signal("bandage_used"):
		GameManager.connect("bandage_used", _on_player_healed)
	GameManager.player_health_changed.connect(_on_health_changed)

	_apply_texture(false)
	_refresh_prompt_text()
	if prompt_panel:
		prompt_panel.visible = false

	# If player already completed L1 heal (e.g., loaded save), reflect opened state cleanly
	if bool(GameManager.get("heap_bandage_healed")):
		is_opened = true
		_apply_texture(true)

func _apply_texture(opened: bool) -> void:
	if not sprite:
		return
	var path: String = OPEN_TEX_PATH if opened else CLOSED_TEX_PATH
	if ResourceLoader.exists(path):
		sprite.texture = load(path)
	queue_redraw()

func _draw() -> void:
	# Fallback crisp visual if texture hasn't been imported yet
	if sprite and sprite.texture == null:
		var body_col := Color(0.28, 0.36, 0.42, 1.0) if not is_opened else Color(0.18, 0.22, 0.26, 1.0)
		draw_rect(Rect2(-20, -16, 40, 32), body_col, true)
		draw_rect(Rect2(-20, -16, 40, 32), Color(0.22, 0.88, 0.56, 1.0), false, 2.0)
		if not is_opened:
			draw_rect(Rect2(-3, -8, 6, 16), Color(0.22, 0.96, 0.56, 1.0), true)
			draw_rect(Rect2(-8, -3, 16, 6), Color(0.22, 0.96, 0.56, 1.0), true)
	elif not is_opened:
		# Subtle pulsing medical beacon above closed crate
		var pulse := 0.45 + 0.35 * sin(Time.get_ticks_msec() / 240.0)
		draw_circle(Vector2(0, -21), 3.0, Color(0.25, 0.98, 0.58, pulse))

func _refresh_prompt_text() -> void:
	if not prompt_label:
		return
	var key_txt: String = GameManager.get_action_binding_text("interact")
	prompt_label.text = "[%s] DESCHIDE CUTIA" % key_txt

func _process(_dt: float) -> void:
	if not is_opened:
		queue_redraw()
		if is_player_nearby and Input.is_action_just_pressed("interact"):
			_open_crate()
	elif _popup_layer and not _popup_dismissed:
		if Input.is_action_just_pressed("ui_accept"):
			_close_tutorial_popup()

func _on_body_entered(body: Node2D) -> void:
	if body is Player or body.is_in_group("player"):
		is_player_nearby = true
		if prompt_panel and not is_opened:
			_refresh_prompt_text()
			prompt_panel.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body is Player or body.is_in_group("player"):
		is_player_nearby = false
		if prompt_panel:
			prompt_panel.visible = false

func _open_crate() -> void:
	if is_opened:
		return
	is_opened = true
	if prompt_panel:
		prompt_panel.visible = false
	_apply_texture(true)

	# Grant bandage via GameManager contract (with safe fallback)
	if GameManager.has_method("grant_bandage"):
		GameManager.call("grant_bandage", bandage_amount)
	else:
		var b: Dictionary = GameManager.ITEM_BANDAGE.duplicate()
		b["count"] = bandage_amount
		GameManager.pickup_item(b)

	# Pop-open visual punch
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "scale", Vector2(1.18, 0.84), 0.07)
		tw.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_spawn_floating_feedback("+%d BANDAJ OBTINUT!" % bandage_amount)
	crate_opened.emit()

	if show_heal_tutorial:
		_show_inventory_heal_tutorial()

func _spawn_floating_feedback(text_msg: String) -> void:
	var lbl := Label.new()
	lbl.text = text_msg
	lbl.position = Vector2(-68, -42)
	lbl.z_index = 20
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.28, 0.98, 0.58, 1.0))
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y - 26.0, 1.1)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 1.1)
	tw.tween_callback(lbl.queue_free)

func _show_inventory_heal_tutorial() -> void:
	if _popup_layer and is_instance_valid(_popup_layer):
		return

	var inv_key: String = GameManager.get_action_binding_text("inventory")
	var heal_key: String = GameManager.get_action_binding_text("heal")

	_popup_layer = CanvasLayer.new()
	_popup_layer.layer = 90
	add_child(_popup_layer)

	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_layer.add_child(anchor)

	_popup_panel = PanelContainer.new()
	_popup_panel.anchor_left = 0.5
	_popup_panel.anchor_right = 0.5
	_popup_panel.offset_left = -245.0
	_popup_panel.offset_right = 245.0
	_popup_panel.offset_top = 18.0
	_popup_panel.offset_bottom = 148.0
	_popup_panel.mouse_filter = Control.MOUSE_FILTER_PASS

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.13, 0.93)
	sb.border_color = Color(0.24, 0.92, 0.58, 0.95)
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

	_popup_title_lbl = Label.new()
	_popup_title_lbl.text = "TUTORIAL INVENTAR & VINDECARE  [+1 BANDAJ]"
	_popup_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_title_lbl.add_theme_font_size_override("font_size", 13)
	_popup_title_lbl.add_theme_color_override("font_color", Color(0.28, 0.98, 0.6, 1.0))
	vbox.add_child(_popup_title_lbl)

	_popup_body_lbl = Label.new()
	_popup_body_lbl.text = (
		"• Apasa [%s] pentru a deschide Inventarul (muta obiectele prin drag & drop).\n" % inv_key
		+ "• Foloseste Bandajul pentru a-ti reface HP-ul pierdut la cadere:\n"
		+ "   apasa [%s] rapid SAU Click Dreapta (RMB) pe Bandaj in Inventar!" % heal_key
	)
	_popup_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_body_lbl.add_theme_font_size_override("font_size", 11)
	_popup_body_lbl.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0, 1.0))
	vbox.add_child(_popup_body_lbl)

	_popup_hint_lbl = Label.new()
	_popup_hint_lbl.text = "Vindeca-te pentru a dezactiva bariera energetica din fata!"
	_popup_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_hint_lbl.add_theme_font_size_override("font_size", 10)
	_popup_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25, 1.0))
	vbox.add_child(_popup_hint_lbl)

	_popup_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_popup_panel, "modulate:a", 1.0, 0.22)

func _on_player_healed() -> void:
	_mark_tutorial_complete()

func _on_health_changed(hp: float, max_hp: float) -> void:
	if is_opened and hp >= max_hp:
		_mark_tutorial_complete()

func _mark_tutorial_complete() -> void:
	if not _popup_layer or not is_instance_valid(_popup_layer) or _popup_dismissed:
		return
	_popup_dismissed = true
	if _popup_title_lbl:
		_popup_title_lbl.text = "SISTEME REPARATE — BARIERA DEZACTIVATA!"
	if _popup_hint_lbl:
		_popup_hint_lbl.text = "Drum liber spre Zona Industriala!"
		_popup_hint_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.6, 1.0))
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_popup_panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(_close_tutorial_popup)

func _close_tutorial_popup() -> void:
	_popup_dismissed = true
	if _popup_layer and is_instance_valid(_popup_layer):
		_popup_layer.queue_free()
		_popup_layer = null
