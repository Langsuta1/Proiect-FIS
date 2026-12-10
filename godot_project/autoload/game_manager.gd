extends Node
# game_manager.gd - V9 Global Game Manager & Inventory Controller

signal player_health_changed(hp, max_hp)
signal player_energy_changed(ep, max_ep)
signal player_shield_changed(shield_hp, max_shield_hp)
signal inventory_updated()
signal weapon_swapped(primary_w, secondary_w)
signal bandage_used()
signal boss_health_changed(hp, max_hp, phase)
signal boss_defeated()
signal difficulty_changed(diff_name, diff_mult)
signal keybinds_updated()

var player_chassis: String = "standard"

# Level & Progression State
var current_level_id: String = "tutorial" # "tutorial" or "the_heap"
var unlocked_zones: Array[String] = ["the_heap"]
var heap_bandage_healed: bool = false
var heap_laser_found: bool = false

# -------------------------------------------------------------
# DIFFICULTY SYSTEM
# Scales both enemy HP and enemy damage cleanly per tier
# -------------------------------------------------------------
var difficulty_index: int = 1
var difficulty_name: String = "MEDIUM"
var difficulty_multiplier: float = 1.0
var difficulty_damage_multiplier: float = 1.0
var difficulty_fall_multiplier: float = 1.0

const DIFFICULTY_TIERS: Array = [
	{
		"id": 0,
		"name": "EASY",
		"mult": 0.75,
		"dmg_mult": 0.75,
		"fall_mult": 0.5,
		"tag": "MOD RELAXAT",
		"color": Color(0.22, 0.88, 0.55),
		"desc": "Inamici mai fragili și daune reduse. Ideal pentru explorare și acomodare cu mecanicile.",
		"quote": "HP Inamici: 75%  •  Daune: 75%  •  Fall Damage: 50%  —  Recomandat pentru explorare."
	},
	{
		"id": 1,
		"name": "MEDIUM",
		"mult": 1.0,
		"dmg_mult": 1.0,
		"fall_mult": 1.0,
		"tag": "EXPERIENȚA STANDARD",
		"color": Color(0.22, 0.78, 0.98),
		"desc": "Echilibru optim între explorare și luptă. Dificultatea recomandată pentru primul playthrough.",
		"quote": "HP Inamici: 100%  •  Daune: 100%  •  Fall Damage: 100%  —  Experiența standard SCRAPBORN."
	},
	{
		"id": 2,
		"name": "HARD",
		"mult": 1.5,
		"dmg_mult": 1.4,
		"fall_mult": 1.5,
		"tag": "PROVOCARE TACTICĂ",
		"color": Color(0.96, 0.62, 0.08),
		"desc": "Inamici mai rezistenți și lovituri mai puternice. Necesită eschive precise și folosirea scutului.",
		"quote": "HP Inamici: 150%  •  Daune: 140%  •  Fall Damage: 150%  —  Pentru jucători care vor lupte intense."
	},
	{
		"id": 3,
		"name": "NIGHTMARE",
		"mult": 2.2,
		"dmg_mult": 1.85,
		"fall_mult": 2.2,
		"tag": "PROVOCARE EXTREMĂ",
		"color": Color(0.95, 0.28, 0.32),
		"desc": "Blindaj greu și daune majore la fiecare greșeală. Recomandat doar veteranilor.",
		"quote": "HP Inamici: 220%  •  Daune: 185%  •  Fall Damage: 220%  —  Fiecare greșeală poate fi fatală."
	}
]

# -------------------------------------------------------------
# AUDIO & GAMEPLAY SETTINGS (Future-Proofed + AudioServer Bus Sync)
# -------------------------------------------------------------
var audio_master_volume: float = 85.0
var audio_sfx_volume: float = 90.0
var audio_music_volume: float = 75.0
var audio_ambience_volume: float = 80.0
var audio_master_muted: bool = false
var audio_sfx_muted: bool = false
var audio_music_muted: bool = false
var audio_ambience_muted: bool = false

var setting_auto_pickup: bool = false
var setting_screen_shake: float = 100.0 # 0% to 150%
var setting_fullscreen: bool = false

# Stats
var player_hp: float = 100.0
var player_max_hp: float = 100.0
var player_ep: float = 100.0
var player_max_ep: float = 100.0
var ep_regen_rate: float = 25.0 # 25 EP/s Core Stamina regeneration
var ep_regen_delay: float = 0.0 # Delay countdown before stamina starts regenerating
var ep_regen_delay_duration: float = 1.0 # 1.0s cooldown after using stamina / flamethrower

var player_shield: float = 50.0
var player_max_shield: float = 50.0
var shield_regen_delay: float = 3.0
var shield_regen_timer: float = 0.0
var shield_regen_rate: float = 0.15

# Hotbar & 3x3 Backpack (Matching User's Reference Layout)
var main_hand: Dictionary = {"id": "pan", "name": "Cyber Frying Pan", "type": "melee", "icon": "cyber_pan_32x32"}
var secondary_hand: Dictionary = {"id": "blaster", "name": "Laser Blaster", "type": "ranged", "icon": "laser_blaster_arm_32x32"}

var backpack: Array = [
	{"id": "bat", "name": "Reinforced Bat", "type": "melee", "icon": "metal_bat_32x32"},
	{"id": "flamethrower", "name": "Flamethrower", "type": "ranged", "icon": "flamethrower_32x32"},
	{"id": "frag", "name": "Frag Grenades", "type": "grenade", "icon": "grenade_frag_32x32", "count": 3},
	{"id": "emp", "name": "EMP Grenades", "type": "grenade", "icon": "grenade_emp_32x32", "count": 2},
	{"id": "cryo", "name": "Cryo Grenades", "type": "grenade", "icon": "grenade_cryo_32x32", "count": 2},
	{"id": "fire", "name": "Thermite Grenades", "type": "grenade", "icon": "grenade_fire_32x32", "count": 2},
	{"id": "shield_chip", "name": "Aegis Module", "type": "upgrade", "icon": "aegis_shield_32x32"},
	{},
	{}
]

var primary_weapon: String:
	get:
		return main_hand.get("id", "")
	set(val):
		main_hand["id"] = val

var secondary_weapon: String:
	get:
		return secondary_hand.get("id", "")
	set(val):
		secondary_hand["id"] = val

var active_grenade: String = "frag"

# Boss Fight & Inventory Checkpoint Auto-Save
var is_boss_fight_active: bool = false
var is_boss_defeated: bool = false
var saved_inventory_snapshot: Dictionary = {}
var has_boss_inventory_snapshot: bool = false
const INVENTORY_SAVE_PATH: String = "user://inventory_checkpoint.json"

# Persistent Save File System (3 Slots)
const SAVE_SLOT_COUNT: int = 3
var current_save_slot: int = 1
var pending_load_data: Dictionary = {}

const ITEM_BANDAGE: Dictionary = {
	"id": "bandage",
	"name": "Bandage",
	"type": "consumable",
	"icon": "bandage_32x32",
	"heal": 35.0,
	"count": 1
}

const ITEM_BLASTER: Dictionary = {
	"id": "blaster",
	"name": "Laser Blaster",
	"type": "ranged",
	"icon": "laser_blaster_arm_32x32"
}

const GRENADE_DROP_TEMPLATES: Array = [
	{"id": "frag", "name": "Frag Grenades", "type": "grenade", "icon": "grenade_frag_32x32", "count": 1},
	{"id": "emp", "name": "EMP Grenades", "type": "grenade", "icon": "grenade_emp_32x32", "count": 1},
	{"id": "cryo", "name": "Cryo Grenades", "type": "grenade", "icon": "grenade_cryo_32x32", "count": 1},
	{"id": "fire", "name": "Thermite Grenades", "type": "grenade", "icon": "grenade_fire_32x32", "count": 1}
]

const REBINDABLE_ACTIONS: Array = [
	{"action": "attack_melee", "label": "Atac Main Hand (Armă Principală)", "cat": "ARME & SCUT"},
	{"action": "attack_ranged", "label": "Atac Secondary Hand (Armă Secundară)", "cat": "ARME & SCUT"},
	{"action": "switch_weapon", "label": "Swap Arme (Main ↔ Secondary)", "cat": "ARME & SCUT"},
	{"action": "shield", "label": "Activare Scut Energetic Aegis", "cat": "ARME & SCUT"},
	{"action": "heal", "label": "Folosește Bandaj (Heal HP)", "cat": "ARME & SCUT"},
	{"action": "grenade", "label": "Aruncă Grenadă (Ține Apăsat Slingshot)", "cat": "GRENADE"},
	{"action": "cycle_grenade", "label": "Schimbă Tipul Grenadei (Următoarea)", "cat": "GRENADE"},
	{"action": "grenade_1", "label": "Selectează Frag Grenade", "cat": "GRENADE"},
	{"action": "grenade_2", "label": "Selectează EMP Grenade", "cat": "GRENADE"},
	{"action": "grenade_3", "label": "Selectează Cryo (Freeze) Grenade", "cat": "GRENADE"},
	{"action": "grenade_4", "label": "Selectează Thermite (Fire) Grenade", "cat": "GRENADE"},
	{"action": "interact", "label": "Grappling Hook & Pickup Item", "cat": "MIȘCARE & ABILITĂȚI"},
	{"action": "dash", "label": "Cyber Dash", "cat": "MIȘCARE & ABILITĂȚI"},
	{"action": "jump", "label": "Jump / Double Jump / Wall Jump", "cat": "MIȘCARE & ABILITĂȚI"},
	{"action": "crouch", "label": "Crouch (Ghemuire)", "cat": "MIȘCARE & ABILITĂȚI"},
	{"action": "sprint", "label": "Sprint Rapid", "cat": "MIȘCARE & ABILITĂȚI"},
	{"action": "move_left", "label": "Mișcare Stânga", "cat": "MIȘCARE & ABILITĂȚI"},
	{"action": "move_right", "label": "Mișcare Dreapta", "cat": "MIȘCARE & ABILITĂȚI"},
	{"action": "inventory", "label": "Deschide / Închide Inventarul", "cat": "MIȘCARE & ABILITĂȚI"}
]

func _ready() -> void:
	_setup_inputs()

func _setup_inputs() -> void:
	var all_actions = [
		"move_left", "move_right", "jump", "sprint", "crouch",
		"attack_melee", "attack_ranged", "switch_weapon", "inventory",
		"ui_cancel", "shield", "grenade", "cycle_grenade",
		"grenade_1", "grenade_2", "grenade_3", "grenade_4",
		"grapple", "interact", "dash", "heal", "world_map"
	]
	for act in all_actions:
		if InputMap.has_action(act):
			InputMap.action_erase_events(act)

	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_add_action("sprint", [KEY_SHIFT])
	_add_action("crouch", [KEY_S, KEY_DOWN])
	_add_mouse_action("attack_melee", MOUSE_BUTTON_LEFT)
	_add_action("attack_melee", [KEY_X])
	_add_action("attack_ranged", [KEY_Z])
	_add_action("switch_weapon", [KEY_Q])
	_add_action("inventory", [KEY_I])
	_add_action("ui_cancel", [KEY_ESCAPE])
	_add_mouse_action("shield", MOUSE_BUTTON_RIGHT)
	_add_action("shield", [KEY_F])
	_add_action("grenade", [KEY_G])
	_add_action("cycle_grenade", [KEY_T])
	_add_action("grenade_1", [KEY_1])
	_add_action("grenade_2", [KEY_2])
	_add_action("grenade_3", [KEY_3])
	_add_action("grenade_4", [KEY_4])
	_add_action("grapple", [KEY_E])
	_add_action("interact", [KEY_E])
	_add_action("dash", [KEY_C])
	_add_action("heal", [KEY_H])
	_add_action("world_map", [KEY_M])

func reset_all_keybinds_to_default() -> void:
	_setup_inputs()
	keybinds_updated.emit()

func rebind_action(action_name: String, new_event: InputEvent) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	InputMap.action_erase_events(action_name)

	if new_event is InputEventKey:
		var ev = InputEventKey.new()
		ev.keycode = new_event.keycode if new_event.keycode != 0 else new_event.physical_keycode
		InputMap.action_add_event(action_name, ev)
	elif new_event is InputEventMouseButton:
		var ev = InputEventMouseButton.new()
		ev.button_index = new_event.button_index
		InputMap.action_add_event(action_name, ev)

	# Keep "grapple" synced with "interact"
	if action_name == "interact":
		if InputMap.has_action("grapple"):
			InputMap.action_erase_events("grapple")
			for e in InputMap.action_get_events("interact"):
				InputMap.action_add_event("grapple", e)

	keybinds_updated.emit()

func get_action_binding_text(action_name: String) -> String:
	if not InputMap.has_action(action_name):
		return "NONE"
	var events = InputMap.action_get_events(action_name)
	if events.is_empty():
		return "UNBOUND"
	var names: Array[String] = []
	for ev in events:
		if ev is InputEventKey:
			var k_code = ev.keycode if ev.keycode != 0 else ev.physical_keycode
			var k_str = OS.get_keycode_string(k_code).to_upper()
			if k_str != "" and k_str not in names:
				names.append(k_str)
		elif ev is InputEventMouseButton:
			var m_str = "MOUSE " + str(ev.button_index)
			match ev.button_index:
				MOUSE_BUTTON_LEFT: m_str = "CLICK STÂNGA"
				MOUSE_BUTTON_RIGHT: m_str = "CLICK DREAPTA"
				MOUSE_BUTTON_MIDDLE: m_str = "CLICK MIJLOC"
				MOUSE_BUTTON_XBUTTON1: m_str = "MOUSE SIDE 1"
				MOUSE_BUTTON_XBUTTON2: m_str = "MOUSE SIDE 2"
			if m_str not in names:
				names.append(m_str)
		if names.size() >= 2:
			break
	return " / ".join(names) if not names.is_empty() else "CUSTOM"

func _add_action(name: String, keys: Array) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name)
	for key in keys:
		var ev = InputEventKey.new()
		ev.keycode = key
		InputMap.action_add_event(name, ev)

func _add_mouse_action(name: String, btn: int) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name)
	var ev = InputEventMouseButton.new()
	ev.button_index = btn
	InputMap.action_add_event(name, ev)

# -------------------------------------------------------------
# INVENTORY SLOT MANAGEMENT & DRAG & DROP SWAPPING
# -------------------------------------------------------------
func get_slot_item(loc: String, idx: int) -> Dictionary:
	if loc == "main":
		return main_hand.duplicate()
	elif loc == "sec":
		return secondary_hand.duplicate()
	elif loc == "backpack" and idx >= 0 and idx < backpack.size():
		return backpack[idx].duplicate()
	return {}

func set_slot_item(loc: String, idx: int, item: Dictionary) -> void:
	if loc == "main":
		main_hand = item.duplicate()
	elif loc == "sec":
		secondary_hand = item.duplicate()
	elif loc == "backpack" and idx >= 0 and idx < backpack.size():
		backpack[idx] = item.duplicate()

func clear_slot_item(loc: String, idx: int) -> void:
	if loc == "main":
		main_hand = {}
	elif loc == "sec":
		secondary_hand = {}
	elif loc == "backpack" and idx >= 0 and idx < backpack.size():
		backpack[idx] = {}
	inventory_updated.emit()
	weapon_swapped.emit(primary_weapon, secondary_weapon)

func swap_slots(loc_a: String, idx_a: int, loc_b: String, idx_b: int) -> void:
	var item_a: Dictionary = get_slot_item(loc_a, idx_a)
	var item_b: Dictionary = get_slot_item(loc_b, idx_b)

	set_slot_item(loc_a, idx_a, item_b)
	set_slot_item(loc_b, idx_b, item_a)

	if main_hand.get("type", "") == "grenade":
		active_grenade = main_hand.get("id", active_grenade)
	elif secondary_hand.get("type", "") == "grenade":
		active_grenade = secondary_hand.get("id", active_grenade)

	inventory_updated.emit()
	weapon_swapped.emit(primary_weapon, secondary_weapon)

func swap_weapons() -> void:
	var temp = main_hand.duplicate()
	main_hand = secondary_hand.duplicate()
	secondary_hand = temp
	if main_hand.get("type", "") == "grenade":
		active_grenade = main_hand.get("id", active_grenade)
	elif secondary_hand.get("type", "") == "grenade":
		active_grenade = secondary_hand.get("id", active_grenade)
	weapon_swapped.emit(primary_weapon, secondary_weapon)
	inventory_updated.emit()

# -------------------------------------------------------------
# WORLD DROP & PICKUP SYSTEM
# -------------------------------------------------------------
func spawn_world_drop(item: Dictionary, world_pos: Vector2, launch_vel: Vector2 = Vector2.ZERO, pickup_delay: float = 0.25) -> void:
	if item.is_empty():
		return
	var scene = load("res://scenes/dropped_item.tscn")
	if scene:
		var inst = scene.instantiate()
		inst.item_data = item.duplicate()
		inst.position = world_pos
		inst.drop_velocity = launch_vel
		inst.pickup_cooldown = pickup_delay
		var current_scene = get_tree().current_scene
		if current_scene:
			current_scene.call_deferred("add_child", inst)
			print("Dropped item into world:", item.get("name", "Unknown"))

func drop_item_in_world(item: Dictionary, pos: Vector2, facing: int) -> void:
	spawn_world_drop(item, Vector2(pos.x + facing * 32.0, pos.y - 12.0), Vector2(facing * 45.0, -90.0), 0.45)

func spawn_mob_loot(world_pos: Vector2, drop_chance: float = 0.85, guaranteed_drops: int = 0) -> void:
	var drops_to_spawn: Array[Dictionary] = []

	if guaranteed_drops > 0:
		drops_to_spawn.append(ITEM_BANDAGE.duplicate())
		for i in range(1, guaranteed_drops):
			if i % 2 == 1:
				var g_tmpl: Dictionary = GRENADE_DROP_TEMPLATES[randi() % GRENADE_DROP_TEMPLATES.size()]
				drops_to_spawn.append(g_tmpl.duplicate())
			else:
				drops_to_spawn.append(ITEM_BANDAGE.duplicate())
	else:
		if randf() > drop_chance:
			return
		var bandage_bias: float = 0.65 if player_hp < player_max_hp * 0.65 else 0.5
		var first_is_bandage: bool = randf() < bandage_bias
		if first_is_bandage:
			drops_to_spawn.append(ITEM_BANDAGE.duplicate())
		else:
			var g_tmpl: Dictionary = GRENADE_DROP_TEMPLATES[randi() % GRENADE_DROP_TEMPLATES.size()]
			drops_to_spawn.append(g_tmpl.duplicate())

		if randf() < 0.25:
			if first_is_bandage:
				var bonus_g: Dictionary = GRENADE_DROP_TEMPLATES[randi() % GRENADE_DROP_TEMPLATES.size()]
				drops_to_spawn.append(bonus_g.duplicate())
			else:
				drops_to_spawn.append(ITEM_BANDAGE.duplicate())

	for drop_item in drops_to_spawn:
		var offset := Vector2(randf_range(-10.0, 10.0), -10.0)
		var vel := Vector2(randf_range(-70.0, 70.0), randf_range(-190.0, -130.0))
		spawn_world_drop(drop_item, world_pos + offset, vel, 0.3)

func pickup_item(item: Dictionary) -> bool:
	if item.is_empty():
		return false

	var item_type: String = item.get("type", "")
	var item_id: String = item.get("id", "")
	var add_count: int = int(item.get("count", 1))

	if item_type == "grenade" or item_type == "consumable":
		# 1. Stack onto existing slot in backpack, main_hand, or secondary_hand
		for slot in backpack:
			if slot.get("id", "") == item_id:
				slot["count"] = int(slot.get("count", 1)) + add_count
				inventory_updated.emit()
				return true
		if main_hand.get("id", "") == item_id:
			main_hand["count"] = int(main_hand.get("count", 1)) + add_count
			inventory_updated.emit()
			return true
		if secondary_hand.get("id", "") == item_id:
			secondary_hand["count"] = int(secondary_hand.get("count", 1)) + add_count
			inventory_updated.emit()
			return true

		# 2. Place into first empty slot in 3x3 Backpack
		for i in range(backpack.size()):
			if backpack[i].is_empty():
				backpack[i] = item.duplicate()
				inventory_updated.emit()
				return true

		# 3. If backpack is full and it's a bandage while hurt, apply heal directly
		if item_id == "bandage" and player_hp < player_max_hp:
			var heal_amt := float(item.get("heal", 35.0)) * float(add_count)
			player_hp = min(player_max_hp, player_hp + heal_amt)
			heap_bandage_healed = true
			player_health_changed.emit(player_hp, player_max_hp)
			bandage_used.emit()
			return true

		# 4. Fallback to empty Secondary Hand, then Main Hand
		if secondary_hand.is_empty():
			secondary_hand = item.duplicate()
			inventory_updated.emit()
			weapon_swapped.emit(primary_weapon, secondary_weapon)
			return true
		if main_hand.is_empty():
			main_hand = item.duplicate()
			inventory_updated.emit()
			weapon_swapped.emit(primary_weapon, secondary_weapon)
			return true

		return false

	# Non-stackable weapons / modules: Main Hand -> Secondary Hand -> Backpack
	if main_hand.is_empty():
		main_hand = item.duplicate()
		inventory_updated.emit()
		weapon_swapped.emit(primary_weapon, secondary_weapon)
		return true

	if secondary_hand.is_empty():
		secondary_hand = item.duplicate()
		inventory_updated.emit()
		weapon_swapped.emit(primary_weapon, secondary_weapon)
		return true

	for i in range(backpack.size()):
		if backpack[i].is_empty():
			backpack[i] = item.duplicate()
			inventory_updated.emit()
			return true

	# Inventory is completely full!
	return false

func get_bandage_count() -> int:
	var total: int = 0
	if main_hand.get("id", "") == "bandage":
		total += int(main_hand.get("count", 1))
	if secondary_hand.get("id", "") == "bandage":
		total += int(secondary_hand.get("count", 1))
	for slot in backpack:
		if slot.get("id", "") == "bandage":
			total += int(slot.get("count", 1))
	return total

func use_bandage() -> bool:
	if player_hp >= player_max_hp:
		return false

	for slot in backpack:
		if slot.get("id", "") == "bandage" and int(slot.get("count", 0)) > 0:
			var heal_amt := float(slot.get("heal", 35.0))
			player_hp = min(player_max_hp, player_hp + heal_amt)
			slot["count"] = int(slot.get("count", 1)) - 1
			if slot["count"] <= 0:
				slot.clear()
			heap_bandage_healed = true
			player_health_changed.emit(player_hp, player_max_hp)
			inventory_updated.emit()
			weapon_swapped.emit(primary_weapon, secondary_weapon)
			bandage_used.emit()
			return true

	if secondary_hand.get("id", "") == "bandage" and int(secondary_hand.get("count", 0)) > 0:
		var heal_amt := float(secondary_hand.get("heal", 35.0))
		player_hp = min(player_max_hp, player_hp + heal_amt)
		secondary_hand["count"] = int(secondary_hand.get("count", 1)) - 1
		if secondary_hand["count"] <= 0:
			secondary_hand.clear()
		heap_bandage_healed = true
		player_health_changed.emit(player_hp, player_max_hp)
		inventory_updated.emit()
		weapon_swapped.emit(primary_weapon, secondary_weapon)
		bandage_used.emit()
		return true

	if main_hand.get("id", "") == "bandage" and int(main_hand.get("count", 0)) > 0:
		var heal_amt := float(main_hand.get("heal", 35.0))
		player_hp = min(player_max_hp, player_hp + heal_amt)
		main_hand["count"] = int(main_hand.get("count", 1)) - 1
		if main_hand["count"] <= 0:
			main_hand.clear()
		heap_bandage_healed = true
		player_health_changed.emit(player_hp, player_max_hp)
		inventory_updated.emit()
		weapon_swapped.emit(primary_weapon, secondary_weapon)
		bandage_used.emit()
		return true

	return false

func grant_bandage(count: int = 1) -> bool:
	if count <= 0:
		return false
	# Merge with existing bandage stack if present
	for slot in backpack:
		if slot.get("id", "") == "bandage":
			slot["count"] = int(slot.get("count", 1)) + count
			inventory_updated.emit()
			return true
	if secondary_hand.get("id", "") == "bandage":
		secondary_hand["count"] = int(secondary_hand.get("count", 1)) + count
		inventory_updated.emit()
		return true
	if main_hand.get("id", "") == "bandage":
		main_hand["count"] = int(main_hand.get("count", 1)) + count
		inventory_updated.emit()
		return true

	var item: Dictionary = ITEM_BANDAGE.duplicate(true)
	item["count"] = count
	for i in range(backpack.size()):
		if backpack[i].is_empty():
			backpack[i] = item
			inventory_updated.emit()
			return true

	if secondary_hand.is_empty():
		secondary_hand = item
		inventory_updated.emit()
		weapon_swapped.emit(primary_weapon, secondary_weapon)
		return true
	if main_hand.is_empty():
		main_hand = item
		inventory_updated.emit()
		weapon_swapped.emit(primary_weapon, secondary_weapon)
		return true
	return false

func grant_laser_blaster() -> bool:
	var blaster: Dictionary = ITEM_BLASTER.duplicate(true)
	var placed: bool = false
	if secondary_hand.is_empty():
		secondary_hand = blaster
		placed = true
	else:
		for i in range(backpack.size()):
			if backpack[i].is_empty():
				backpack[i] = blaster
				placed = true
				break
		if not placed and main_hand.is_empty():
			main_hand = blaster
			placed = true
	if not placed:
		return false
	heap_laser_found = true
	inventory_updated.emit()
	weapon_swapped.emit(primary_weapon, secondary_weapon)
	return true

func set_active_grenade(g_id: String) -> void:
	active_grenade = g_id
	inventory_updated.emit()
	weapon_swapped.emit(primary_weapon, secondary_weapon)

func cycle_active_grenade() -> void:
	var order = ["frag", "emp", "cryo", "fire"]
	var cur_idx = order.find(active_grenade)
	for offset in range(1, 5):
		var next_id = order[(cur_idx + offset) % 4]
		if get_grenade_count(next_id) > 0:
			set_active_grenade(next_id)
			return
	set_active_grenade(order[(cur_idx + 1) % 4])

func get_grenade_count(g_id: String) -> int:
	var total: int = 0
	if main_hand.get("id", "") == g_id:
		total += int(main_hand.get("count", 1))
	if secondary_hand.get("id", "") == g_id:
		total += int(secondary_hand.get("count", 1))
	for slot in backpack:
		if slot.get("id", "") == g_id:
			total += int(slot.get("count", 1))
	return total

func use_grenade() -> bool:
	# 1. If Main Hand or Secondary Hand holds a grenade, prioritize its type
	if main_hand.get("type", "") == "grenade" and main_hand.get("count", 1) > 0:
		active_grenade = main_hand.get("id", active_grenade)
		main_hand["count"] = int(main_hand.get("count", 1)) - 1
		if main_hand["count"] <= 0:
			main_hand.clear()
		inventory_updated.emit()
		weapon_swapped.emit(primary_weapon, secondary_weapon)
		return true

	if secondary_hand.get("type", "") == "grenade" and secondary_hand.get("count", 1) > 0:
		active_grenade = secondary_hand.get("id", active_grenade)
		secondary_hand["count"] = int(secondary_hand.get("count", 1)) - 1
		if secondary_hand["count"] <= 0:
			secondary_hand.clear()
		inventory_updated.emit()
		weapon_swapped.emit(primary_weapon, secondary_weapon)
		return true

	# 2. Check backpack for active_grenade
	for slot in backpack:
		if slot.get("id", "") == active_grenade and slot.get("count", 0) > 0:
			slot["count"] -= 1
			if slot["count"] <= 0:
				slot.clear()
			inventory_updated.emit()
			weapon_swapped.emit(primary_weapon, secondary_weapon)
			return true

	# 3. Fallback: if active_grenade ran out, auto-select next available grenade in backpack
	for slot in backpack:
		if slot.get("type", "") == "grenade" and slot.get("count", 0) > 0:
			active_grenade = slot.get("id", "frag")
			slot["count"] -= 1
			if slot["count"] <= 0:
				slot.clear()
			inventory_updated.emit()
			weapon_swapped.emit(primary_weapon, secondary_weapon)
			return true

	return false

func damage_shield(amount: float) -> float:
	shield_regen_timer = shield_regen_delay
	if player_shield >= amount:
		player_shield -= amount
		player_shield_changed.emit(player_shield, player_max_shield)
		return 0.0
	else:
		var leftover = amount - player_shield
		player_shield = 0.0
		player_shield_changed.emit(player_shield, player_max_shield)
		return leftover

func pause_ep_regen(duration: float = 1.0) -> void:
	ep_regen_delay = max(ep_regen_delay, duration)

func consume_ep(amount: float) -> bool:
	if player_ep < amount:
		return false
	player_ep -= amount
	pause_ep_regen(ep_regen_delay_duration)
	player_energy_changed.emit(player_ep, player_max_ep)
	return true

func apply_audio_settings() -> void:
	var master_lin = clamp(audio_master_volume / 100.0, 0.0001, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(master_lin))
	AudioServer.set_bus_mute(0, audio_master_muted or audio_master_volume <= 0.5)

	# Sync optional SFX / Music / Ambience buses if present in project
	for bus_info in [
		{"name": "SFX", "vol": audio_sfx_volume, "mute": audio_sfx_muted},
		{"name": "Music", "vol": audio_music_volume, "mute": audio_music_muted},
		{"name": "Ambience", "vol": audio_ambience_volume, "mute": audio_ambience_muted}
	]:
		var idx = AudioServer.get_bus_index(bus_info["name"])
		if idx >= 0:
			var lin = clamp(float(bus_info["vol"]) / 100.0, 0.0001, 1.0)
			AudioServer.set_bus_volume_db(idx, linear_to_db(lin))
			AudioServer.set_bus_mute(idx, bool(bus_info["mute"]) or float(bus_info["vol"]) <= 0.5)

func get_effective_sfx_volume_db() -> float:
	if audio_master_muted or audio_sfx_muted or audio_master_volume <= 0.5 or audio_sfx_volume <= 0.5:
		return -80.0
	var combined = (audio_master_volume / 100.0) * (audio_sfx_volume / 100.0)
	return linear_to_db(clamp(combined, 0.0001, 1.0))

func clear_fire_hazards() -> void:
	var tree := get_tree()
	if not tree:
		return
	for node in tree.get_nodes_in_group("fire_hazards"):
		if is_instance_valid(node):
			node.queue_free()

func clear_combat_hazards() -> void:
	clear_fire_hazards()
	var tree := get_tree()
	if not tree:
		return
	for node in tree.get_nodes_in_group("active_grenades"):
		if is_instance_valid(node):
			node.queue_free()

func save_inventory_checkpoint(is_boss_checkpoint: bool = true) -> void:
	saved_inventory_snapshot = {
		"main_hand": main_hand.duplicate(true),
		"secondary_hand": secondary_hand.duplicate(true),
		"backpack": backpack.duplicate(true),
		"active_grenade": active_grenade
	}
	has_boss_inventory_snapshot = is_boss_checkpoint

	var file := FileAccess.open(INVENTORY_SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(saved_inventory_snapshot))
		file.close()

func restore_inventory_checkpoint() -> bool:
	if saved_inventory_snapshot.is_empty():
		if FileAccess.file_exists(INVENTORY_SAVE_PATH):
			var file := FileAccess.open(INVENTORY_SAVE_PATH, FileAccess.READ)
			if file:
				var parsed = JSON.parse_string(file.get_as_text())
				file.close()
				if parsed is Dictionary:
					saved_inventory_snapshot = parsed

	if saved_inventory_snapshot.is_empty():
		return false

	var snap_main = saved_inventory_snapshot.get("main_hand", {})
	var snap_sec = saved_inventory_snapshot.get("secondary_hand", {})
	var snap_bp = saved_inventory_snapshot.get("backpack", [])
	main_hand = snap_main.duplicate(true) if snap_main is Dictionary else {}
	secondary_hand = snap_sec.duplicate(true) if snap_sec is Dictionary else {}

	var restored_bp: Array = []
	if snap_bp is Array:
		for slot in snap_bp:
			if slot is Dictionary:
				var slot_copy: Dictionary = slot.duplicate(true)
				if slot_copy.has("count"):
					slot_copy["count"] = int(slot_copy["count"])
				restored_bp.append(slot_copy)
			else:
				restored_bp.append({})
	while restored_bp.size() < 9:
		restored_bp.append({})
	backpack = restored_bp

	if main_hand.has("count"):
		main_hand["count"] = int(main_hand["count"])
	if secondary_hand.has("count"):
		secondary_hand["count"] = int(secondary_hand["count"])

	active_grenade = str(saved_inventory_snapshot.get("active_grenade", "frag"))
	inventory_updated.emit()
	weapon_swapped.emit(primary_weapon, secondary_weapon)
	return true

func clear_inventory_checkpoint() -> void:
	saved_inventory_snapshot.clear()
	has_boss_inventory_snapshot = false
	if FileAccess.file_exists(INVENTORY_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(INVENTORY_SAVE_PATH))

# -------------------------------------------------------------
# PERSISTENT SAVE FILE SYSTEM (3 SLOTS)
# -------------------------------------------------------------
func get_save_path(slot: int) -> String:
	return "user://scrapborn_save_%d.json" % clampi(slot, 1, SAVE_SLOT_COUNT)

func has_save_slot(slot: int) -> bool:
	return FileAccess.file_exists(get_save_path(slot))

func get_save_slot_info(slot: int) -> Dictionary:
	var path := get_save_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed
	return {}

func get_latest_save_slot() -> int:
	var latest_slot: int = 0
	var latest_unix: int = -1
	for s in range(1, SAVE_SLOT_COUNT + 1):
		var info := get_save_slot_info(s)
		if not info.is_empty():
			var ts: int = int(info.get("saved_unix", 0))
			if ts >= latest_unix:
				latest_unix = ts
				latest_slot = s
	return latest_slot

func get_first_empty_save_slot() -> int:
	for s in range(1, SAVE_SLOT_COUNT + 1):
		if not has_save_slot(s):
			return s
	return 1

func _sanitize_item_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var copy: Dictionary = (raw as Dictionary).duplicate(true)
	if copy.has("count"):
		copy["count"] = int(copy["count"])
	if copy.has("heal"):
		copy["heal"] = float(copy["heal"])
	return copy

func _sanitize_backpack(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for slot in raw:
			out.append(_sanitize_item_dict(slot))
	while out.size() < 9:
		out.append({})
	if out.size() > 9:
		out.resize(9)
	return out

func save_game(slot: int = -1, custom_zone: String = "") -> bool:
	var target_slot: int = clampi(slot if slot > 0 else current_save_slot, 1, SAVE_SLOT_COUNT)
	current_save_slot = target_slot

	var player_pos := Vector2(140.0, 515.0) if current_level_id == "the_heap" else Vector2(80.0, 750.0)
	var respawn_pos := Vector2(140.0, 750.0) if current_level_id == "the_heap" else Vector2(80.0, 750.0)
	var tree := get_tree()
	if tree:
		var player = tree.get_first_node_in_group("player")
		if is_instance_valid(player):
			player_pos = player.global_position
			if "respawn_position" in player:
				respawn_pos = player.respawn_position

	# If saving during an active boss fight, save safe pre-boss checkpoint & pre-boss inventory
	var save_main := main_hand.duplicate(true)
	var save_sec := secondary_hand.duplicate(true)
	var save_bp := backpack.duplicate(true)
	var save_grenade := active_grenade
	if is_boss_fight_active:
		player_pos = respawn_pos
		if not saved_inventory_snapshot.is_empty():
			save_main = _sanitize_item_dict(saved_inventory_snapshot.get("main_hand", save_main))
			save_sec = _sanitize_item_dict(saved_inventory_snapshot.get("secondary_hand", save_sec))
			save_bp = _sanitize_backpack(saved_inventory_snapshot.get("backpack", save_bp))
			save_grenade = str(saved_inventory_snapshot.get("active_grenade", save_grenade))

	var zone_name := custom_zone
	if zone_name == "":
		if current_level_id == "the_heap":
			if is_boss_defeated:
				zone_name = "The Heap — Crusher Titan Învins"
			else:
				zone_name = "The Heap"
		else:
			if is_boss_defeated:
				zone_name = "Crusher Titan Învins"
			elif respawn_pos.x >= 4000.0 or player_pos.x >= 4000.0:
				zone_name = "Arena Crusher Titan"
			elif respawn_pos.x >= 2650.0 or player_pos.x >= 2650.0:
				zone_name = "Prăpastia de Acid"
			else:
				zone_name = "Sector 01 — Scrapyard"

	var payload: Dictionary = {
		"version": 2,
		"slot": target_slot,
		"level_id": current_level_id,
		"unlocked_zones": unlocked_zones.duplicate(),
		"heap_bandage_healed": heap_bandage_healed,
		"heap_laser_found": heap_laser_found,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"saved_unix": int(Time.get_unix_time_from_system()),
		"zone_name": zone_name,
		"player_pos": {"x": player_pos.x, "y": player_pos.y},
		"respawn_pos": {"x": respawn_pos.x, "y": respawn_pos.y},
		"player_hp": player_hp,
		"player_max_hp": player_max_hp,
		"player_ep": player_ep,
		"player_shield": player_shield,
		"player_chassis": player_chassis,
		"difficulty_index": difficulty_index,
		"difficulty_name": difficulty_name,
		"boss_defeated": is_boss_defeated,
		"main_hand": save_main,
		"secondary_hand": save_sec,
		"backpack": save_bp,
		"active_grenade": save_grenade
	}

	var file := FileAccess.open(get_save_path(target_slot), FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	print("Game saved to Slot %d (%s)" % [target_slot, zone_name])
	return true

func delete_save_slot(slot: int) -> void:
	var path := get_save_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func set_difficulty_tier(tier_idx: int) -> void:
	if tier_idx < 0 or tier_idx >= DIFFICULTY_TIERS.size():
		return
	var tier = DIFFICULTY_TIERS[tier_idx]
	difficulty_index = tier_idx
	difficulty_name = tier["name"]
	difficulty_multiplier = float(tier["mult"])
	difficulty_damage_multiplier = float(tier.get("dmg_mult", tier["mult"]))
	difficulty_fall_multiplier = float(tier.get("fall_mult", 1.0))
	difficulty_changed.emit(difficulty_name, difficulty_multiplier)

func start_new_game(slot_index: int = -1, level_id: String = "tutorial", tier_idx: int = -1) -> void:
	if tier_idx >= 0:
		set_difficulty_tier(tier_idx)
	current_level_id = level_id if level_id in ["tutorial", "the_heap"] else "tutorial"
	current_save_slot = clampi(slot_index if slot_index > 0 else get_first_empty_save_slot(), 1, SAVE_SLOT_COUNT)
	pending_load_data.clear()
	reset_run_state()
	var init_zone := "The Heap" if current_level_id == "the_heap" else "Sector 01 — Scrapyard"
	save_game(current_save_slot, init_zone)
	get_tree().paused = false
	var target_scene := "res://scenes/main_the_heap.tscn" if current_level_id == "the_heap" else "res://scenes/main.tscn"
	get_tree().change_scene_to_file(target_scene)

func start_the_heap(slot_index: int = -1, tier_idx: int = -1) -> void:
	start_new_game(slot_index, "the_heap", tier_idx)

func load_game(slot: int) -> bool:
	var data := get_save_slot_info(slot)
	if data.is_empty():
		return false

	current_save_slot = clampi(slot, 1, SAVE_SLOT_COUNT)
	current_level_id = str(data.get("level_id", "tutorial"))
	if current_level_id not in ["tutorial", "the_heap"]:
		current_level_id = "tutorial"
	heap_bandage_healed = bool(data.get("heap_bandage_healed", false))
	heap_laser_found = bool(data.get("heap_laser_found", false))
	unlocked_zones = ["the_heap"]
	var raw_zones = data.get("unlocked_zones", [])
	if raw_zones is Array and not raw_zones.is_empty():
		var cleaned_zones: Array[String] = []
		for z in raw_zones:
			var zs := str(z)
			if zs != "" and zs not in cleaned_zones:
				cleaned_zones.append(zs)
		if not cleaned_zones.is_empty():
			unlocked_zones = cleaned_zones

	is_boss_fight_active = false
	clear_inventory_checkpoint()

	set_difficulty_tier(int(data.get("difficulty_index", 0)))
	player_max_hp = float(data.get("player_max_hp", 100.0))
	player_hp = clampf(float(data.get("player_hp", player_max_hp)), 1.0, player_max_hp)
	player_ep = clampf(float(data.get("player_ep", player_max_ep)), 0.0, player_max_ep)
	player_shield = clampf(float(data.get("player_shield", player_max_shield)), 0.0, player_max_shield)
	player_chassis = str(data.get("player_chassis", "standard"))
	is_boss_defeated = bool(data.get("boss_defeated", false))

	main_hand = _sanitize_item_dict(data.get("main_hand", {}))
	secondary_hand = _sanitize_item_dict(data.get("secondary_hand", {}))
	backpack = _sanitize_backpack(data.get("backpack", []))
	active_grenade = str(data.get("active_grenade", "frag"))

	var default_x: float = 140.0 if current_level_id == "the_heap" else 80.0
	var p_pos = data.get("player_pos", {"x": default_x, "y": 750.0})
	var r_pos = data.get("respawn_pos", {"x": default_x, "y": 750.0})
	pending_load_data = {
		"player_pos": Vector2(float(p_pos.get("x", default_x)), float(p_pos.get("y", 750.0))),
		"respawn_pos": Vector2(float(r_pos.get("x", default_x)), float(r_pos.get("y", 750.0)))
	}

	inventory_updated.emit()
	weapon_swapped.emit(primary_weapon, secondary_weapon)
	get_tree().paused = false
	var target_scene := "res://scenes/main_the_heap.tscn" if current_level_id == "the_heap" else "res://scenes/main.tscn"
	get_tree().change_scene_to_file(target_scene)
	return true

func return_to_main_menu(save_before_exit: bool = true) -> void:
	if save_before_exit:
		save_game(current_save_slot)
	is_boss_fight_active = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func reset_run_state() -> void:
	is_boss_fight_active = false
	is_boss_defeated = false
	heap_bandage_healed = false
	heap_laser_found = false
	clear_inventory_checkpoint()
	player_hp = player_max_hp
	player_ep = player_max_ep
	player_shield = player_max_shield
	ep_regen_delay = 0.0
	shield_regen_timer = 0.0
	active_grenade = "frag"
	if current_level_id == "the_heap":
		main_hand = {}
		secondary_hand = {}
		backpack = [{}, {}, {}, {}, {}, {}, {}, {}, {}]
	else:
		main_hand = {"id": "pan", "name": "Cyber Frying Pan", "type": "melee", "icon": "cyber_pan_32x32"}
		secondary_hand = {"id": "blaster", "name": "Laser Blaster", "type": "ranged", "icon": "laser_blaster_arm_32x32"}
		backpack = [
			{"id": "bat", "name": "Reinforced Bat", "type": "melee", "icon": "metal_bat_32x32"},
			{"id": "flamethrower", "name": "Flamethrower", "type": "ranged", "icon": "flamethrower_32x32"},
			{"id": "frag", "name": "Frag Grenades", "type": "grenade", "icon": "grenade_frag_32x32", "count": 3},
			{"id": "emp", "name": "EMP Grenades", "type": "grenade", "icon": "grenade_emp_32x32", "count": 2},
			{"id": "cryo", "name": "Cryo Grenades", "type": "grenade", "icon": "grenade_cryo_32x32", "count": 2},
			{"id": "fire", "name": "Thermite Grenades", "type": "grenade", "icon": "grenade_fire_32x32", "count": 2},
			{"id": "shield_chip", "name": "Aegis Module", "type": "upgrade", "icon": "aegis_shield_32x32"},
			{},
			{}
		]
	player_health_changed.emit(player_hp, player_max_hp)
	player_energy_changed.emit(player_ep, player_max_ep)
	player_shield_changed.emit(player_shield, player_max_shield)
	inventory_updated.emit()
	weapon_swapped.emit(primary_weapon, secondary_weapon)

func get_scaled_enemy_damage(base_damage: float) -> float:
	return base_damage * difficulty_damage_multiplier

func get_scaled_fall_damage(base_damage: float) -> float:
	return base_damage * difficulty_fall_multiplier

func apply_difficulty_and_reset_level(tier_idx: int) -> void:
	if tier_idx < 0 or tier_idx >= DIFFICULTY_TIERS.size():
		return
	set_difficulty_tier(tier_idx)
	reset_run_state()
	get_tree().paused = false
	get_tree().reload_current_scene()

func restart_current_level() -> void:
	reset_run_state()
	get_tree().paused = false
	get_tree().reload_current_scene()

func _process(dt: float) -> void:
	# Core Stamina / Energy Regeneration (Paused while firing or just after using stamina!)
	if ep_regen_delay > 0.0:
		ep_regen_delay -= dt
	elif player_ep < player_max_ep:
		player_ep = min(player_max_ep, player_ep + (ep_regen_rate * dt))
		player_energy_changed.emit(player_ep, player_max_ep)

	# Shield Regeneration
	if shield_regen_timer > 0.0:
		shield_regen_timer -= dt
	elif player_shield < player_max_shield:
		player_shield = min(player_max_shield, player_shield + (player_max_shield * shield_regen_rate * dt))
		player_shield_changed.emit(player_shield, player_max_shield)
