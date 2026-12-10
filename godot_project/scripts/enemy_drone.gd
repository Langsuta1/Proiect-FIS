extends CharacterBody2D
class_name EnemyDrone
# enemy_drone.gd - Patrolling flying drone with laser fire, optional orange zigzag flight & status effects

@export var patrol_distance: float = 120.0
@export var speed: float = 55.0
@export var max_hp: float = 24.0
@export var contact_damage: float = 16.0
@export var drop_chance: float = 0.85

@export var fire_rate: float = 1.0
@export var fire_range: float = 520.0
@export var laser_speed: float = 320.0
@export var laser_damage: float = 12.0

@export var zigzag_movement: bool = false
@export var zigzag_amplitude: float = 32.0
@export var zigzag_frequency: float = 0.28

const ENEMY_LASER_SCENE: PackedScene = preload("res://scenes/enemy_laser.tscn")
const ORANGE_DRONE_TEX_PATH: String = "res://assets/enemy_junk_drone_orange_strip4.png"
const TELEGRAPH_DURATION: float = 0.14

var hp: float = 24.0
var start_x: float = 0.0
var start_y: float = 0.0
var direction: int = 1
var anim_timer: float = 0.0
var is_dead: bool = false

var freeze_timer: float = 0.0
var emp_timer: float = 0.0
var burn_timer: float = 0.0
var burn_tick: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO

var _base_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
var _zigzag_time: float = 0.0
var _fire_cooldown: float = 0.6
var _telegraph_timer: float = 0.0
var _aim_dir: Vector2 = Vector2.RIGHT

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var damage_area: Area2D = $DamageArea

func _ready() -> void:
	start_x = global_position.x
	start_y = global_position.y
	_zigzag_time = 0.25 / maxf(zigzag_frequency, 0.01)
	_fire_cooldown = randf_range(0.35, 0.85)
	max_hp = max_hp * GameManager.difficulty_multiplier
	hp = max_hp
	hurtbox.add_to_group("enemies")
	damage_area.body_entered.connect(_on_damage_body_entered)
	_apply_variant_visuals()

func _apply_variant_visuals() -> void:
	if zigzag_movement:
		var orange_tex: Texture2D = null
		if ResourceLoader.exists(ORANGE_DRONE_TEX_PATH):
			orange_tex = ResourceLoader.load(ORANGE_DRONE_TEX_PATH) as Texture2D
		if orange_tex == null and FileAccess.file_exists(ORANGE_DRONE_TEX_PATH):
			var img := Image.load_from_file(ProjectSettings.globalize_path(ORANGE_DRONE_TEX_PATH))
			if img and not img.is_empty():
				orange_tex = ImageTexture.create_from_image(img)
		if orange_tex and sprite:
			sprite.texture = orange_tex
			_base_tint = Color(1.0, 1.0, 1.0, 1.0)
		else:
			_base_tint = Color(1.0, 0.55, 0.15, 1.0)
	else:
		_base_tint = Color(1.0, 1.0, 1.0, 1.0)
	if sprite:
		sprite.modulate = _base_tint

func _physics_process(dt: float) -> void:
	if is_dead:
		return

	if burn_timer > 0.0:
		burn_timer -= dt
		burn_tick += dt
		if burn_tick >= 0.5:
			burn_tick = 0.0
			take_damage(6.0, 0.0)
			if is_dead:
				return

	if freeze_timer > 0.0:
		freeze_timer -= dt
		_telegraph_timer = 0.0
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * dt)
		sprite.modulate = Color(0.4, 0.9, 1.5, 1.0)
		move_and_slide()
		queue_redraw()
		return
	elif emp_timer > 0.0:
		emp_timer -= dt
		_telegraph_timer = 0.0
		velocity = velocity.move_toward(Vector2(0, 25.0), 400.0 * dt)
		sprite.modulate = Color(0.4, 0.9, 1.5, 1.0)
		move_and_slide()
		queue_redraw()
		return

	if burn_timer <= 0.0:
		sprite.modulate = _base_tint
	else:
		sprite.modulate = Color(1.25, 0.65, 0.35, 1.0)

	if knockback_vel.length() > 5.0:
		velocity = knockback_vel
		knockback_vel = knockback_vel.move_toward(Vector2.ZERO, 500.0 * dt)
	else:
		velocity.x = direction * speed
		if zigzag_movement:
			_zigzag_time += dt
			var t_phase: float = _zigzag_time * zigzag_frequency
			var tri: float = 1.0 - 4.0 * absf(fmod(t_phase, 1.0) - 0.5)
			var target_y: float = start_y + tri * zigzag_amplitude
			var max_vy: float = maxf(4.0 * zigzag_amplitude * zigzag_frequency * 1.5, 120.0)
			velocity.y = clampf((target_y - global_position.y) / maxf(dt, 0.001), -max_vy, max_vy)
		else:
			velocity.y = sin(Time.get_ticks_msec() / 200.0) * 15.0

	if global_position.x > start_x + patrol_distance:
		direction = -1
	elif global_position.x < start_x - patrol_distance:
		direction = 1

	sprite.flip_h = (direction == -1)

	anim_timer += dt
	sprite.frame = int(anim_timer / 0.09) % 4

	move_and_slide()
	if is_on_wall():
		direction = -direction
		sprite.flip_h = (direction == -1)

	_process_shooting(dt)
	queue_redraw()

func _process_shooting(dt: float) -> void:
	if fire_rate <= 0.0 or is_dead:
		_telegraph_timer = 0.0
		return

	var tree := get_tree()
	if not tree:
		return
	var player := tree.get_first_node_in_group("player") as Node2D
	if not is_instance_valid(player) or GameManager.player_hp <= 0.0:
		_telegraph_timer = 0.0
		return

	var to_player: Vector2 = player.global_position - global_position
	var dist: float = to_player.length()
	if dist > fire_range:
		_telegraph_timer = 0.0
		_fire_cooldown = maxf(_fire_cooldown - dt, 0.2)
		return

	if dist > 0.01:
		_aim_dir = to_player / dist

	if _telegraph_timer > 0.0:
		_telegraph_timer -= dt
		if _telegraph_timer <= 0.0:
			_fire_laser(_aim_dir)
			var fire_interval: float = 1.0 / maxf(fire_rate, 0.05)
			_fire_cooldown = maxf(0.05, fire_interval - TELEGRAPH_DURATION)
	else:
		_fire_cooldown -= dt
		if _fire_cooldown <= 0.0:
			_telegraph_timer = TELEGRAPH_DURATION

func _fire_laser(dir: Vector2) -> void:
	if not ENEMY_LASER_SCENE:
		return
	var tree := get_tree()
	var spawn_parent: Node = tree.current_scene if (tree and tree.current_scene) else get_parent()
	if not spawn_parent:
		return

	var laser := ENEMY_LASER_SCENE.instantiate()
	var aim := dir.normalized() if dir.length_squared() > 0.0001 else Vector2(direction, 0.0)
	laser.global_position = global_position + aim * 12.0
	laser.direction = aim
	laser.speed = laser_speed
	laser.damage = laser_damage
	laser.rotation = aim.angle()
	if zigzag_movement:
		laser.accent_color = Color(1.0, 0.45, 0.08, 1.0)
	spawn_parent.add_child(laser)

func _draw() -> void:
	if freeze_timer > 0.0:
		var rect = Rect2(Vector2(-15, -15), Vector2(30, 30))
		draw_rect(rect, Color(0.35, 0.85, 1.0, 0.45), true)
		draw_rect(rect, Color(0.85, 0.98, 1.0, 0.9), false, 1.5)
		return
	elif emp_timer > 0.0:
		var t = Time.get_ticks_msec() / 45.0
		draw_line(Vector2(-12, -8 + sin(t) * 4), Vector2(12, 6 - cos(t) * 4), Color(0.3, 0.95, 1.0, 0.95), 1.8)
		return

	if zigzag_movement:
		var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 75.0)
		var thruster_pos := Vector2(-float(direction) * 6.0, 9.0)
		draw_circle(thruster_pos, 5.5 * pulse, Color(1.0, 0.48, 0.08, 0.38))
		draw_circle(thruster_pos, 2.5 * pulse, Color(1.0, 0.82, 0.32, 0.85))

	if burn_timer > 0.0:
		var t = Time.get_ticks_msec() / 70.0
		draw_circle(Vector2(sin(t) * 6.0, -8.0), 4.5, Color(1.0, 0.45, 0.05, 0.75))

	if _telegraph_timer > 0.0:
		var prog: float = 1.0 - clampf(_telegraph_timer / TELEGRAPH_DURATION, 0.0, 1.0)
		var muzzle: Vector2 = _aim_dir * 12.0
		var glow_col: Color = Color(1.0, 0.52, 0.1, 0.55 + 0.35 * prog) if zigzag_movement else Color(1.0, 0.25, 0.12, 0.55 + 0.35 * prog)
		draw_line(muzzle, muzzle + _aim_dir * (10.0 + prog * 14.0), Color(glow_col.r, glow_col.g, glow_col.b, 0.45), 1.5)
		draw_circle(muzzle, 6.5 - prog * 2.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.45))
		draw_circle(muzzle, 2.2 + prog * 1.6, Color(1.0, 0.95, 0.78, 0.95))

func _on_damage_body_entered(body: Node2D) -> void:
	if freeze_timer > 0.0 or emp_timer > 0.0:
		return
	if body is Player:
		var kb_dir = 1.0 if body.global_position.x > global_position.x else -1.0
		body.take_damage(GameManager.get_scaled_enemy_damage(contact_damage), kb_dir)

func apply_grenade_effect(g_type: String, blast_pos: Vector2, falloff: float) -> void:
	var dir = (global_position - blast_pos).normalized()
	if dir.length_squared() == 0: dir = Vector2.RIGHT
	match g_type:
		"cryo":
			freeze_timer = max(freeze_timer, 2.5 * falloff)
		"emp":
			emp_timer = max(emp_timer, 3.2 * falloff)
		"fire", "fire_pool":
			burn_timer = max(burn_timer, 3.0)
		"frag":
			knockback_vel = dir * 240.0 * falloff

func take_damage(amount: float, knockback: float = 0.0) -> void:
	if is_dead:
		return
	hp -= amount
	if knockback != 0.0:
		knockback_vel.x = knockback * 160.0
	modulate = Color(1, 0.3, 0.3)
	var t = create_tween()
	t.tween_property(self, "modulate", Color(1, 1, 1), 0.15)
	if hp <= 0.0:
		is_dead = true
		GameManager.spawn_mob_loot(global_position, drop_chance)
		queue_free()
