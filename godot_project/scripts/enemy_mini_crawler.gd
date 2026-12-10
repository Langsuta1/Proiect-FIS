extends CharacterBody2D
class_name EnemyMiniCrawler
# enemy_mini_crawler.gd - Smaller, faster scrap crawler variant for The Heap (I2 encounter)

@export var patrol_distance: float = 130.0
@export var speed: float = 70.0
@export var max_hp: float = 18.0
@export var contact_damage: float = 12.0
@export var drop_chance: float = 0.75

const BASE_TINT: Color = Color(1.08, 0.82, 0.58, 1.0)

var hp: float = 18.0
var start_x: float = 0.0
var direction: int = 1
var anim_timer: float = 0.0
var is_dead: bool = false

# Grenade Status Timers
var freeze_timer: float = 0.0
var emp_timer: float = 0.0
var burn_timer: float = 0.0
var burn_tick: float = 0.0
var knockback_vel_x: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var damage_area: Area2D = $DamageArea

func _ready() -> void:
	start_x = global_position.x
	max_hp = max_hp * GameManager.difficulty_multiplier
	hp = max_hp
	if sprite:
		sprite.modulate = BASE_TINT
	if hurtbox:
		hurtbox.add_to_group("enemies")
	if damage_area:
		damage_area.body_entered.connect(_on_damage_body_entered)

func _physics_process(dt: float) -> void:
	if not is_on_floor():
		velocity.y += 850.0 * dt

	# Status Effect Timers
	if burn_timer > 0.0:
		burn_timer -= dt
		burn_tick += dt
		if burn_tick >= 0.5:
			burn_tick = 0.0
			take_damage(6.0, 0.0)

	if freeze_timer > 0.0:
		freeze_timer -= dt
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * dt)
		sprite.modulate = Color(0.4, 0.9, 1.5, 1.0)
		move_and_slide()
		queue_redraw()
		return
	elif emp_timer > 0.0:
		emp_timer -= dt
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * dt)
		sprite.modulate = Color(0.5, 0.9, 1.4, 1.0)
		move_and_slide()
		queue_redraw()
		return

	if burn_timer <= 0.0:
		sprite.modulate = BASE_TINT

	if abs(knockback_vel_x) > 5.0:
		velocity.x = knockback_vel_x
		knockback_vel_x = move_toward(knockback_vel_x, 0.0, 520.0 * dt)
	else:
		velocity.x = direction * speed

	if global_position.x > start_x + patrol_distance:
		direction = -1
	elif global_position.x < start_x - patrol_distance:
		direction = 1

	sprite.flip_h = (direction == -1)

	anim_timer += dt
	sprite.frame = int(anim_timer / 0.085) % 4

	move_and_slide()
	queue_redraw()

func _draw() -> void:
	if freeze_timer > 0.0:
		var rect = Rect2(Vector2(-11, -10), Vector2(22, 18))
		draw_rect(rect, Color(0.35, 0.85, 1.0, 0.45), true)
		draw_rect(rect, Color(0.85, 0.98, 1.0, 0.9), false, 1.5)
	elif emp_timer > 0.0:
		var t = Time.get_ticks_msec() / 45.0
		draw_line(Vector2(-9, -4 + sin(t) * 3), Vector2(9, 3 - cos(t) * 3), Color(0.3, 0.95, 1.0, 0.95), 1.6)
	elif burn_timer > 0.0:
		var t = Time.get_ticks_msec() / 70.0
		draw_circle(Vector2(sin(t) * 4.5, -6.0), 3.5, Color(1.0, 0.45, 0.05, 0.75))

func _on_damage_body_entered(body: Node2D) -> void:
	if freeze_timer > 0.0 or emp_timer > 0.0:
		return
	if body is Player:
		var kb_dir = 1.0 if body.global_position.x > global_position.x else -1.0
		body.take_damage(GameManager.get_scaled_enemy_damage(contact_damage), kb_dir)

func apply_grenade_effect(g_type: String, blast_pos: Vector2, falloff: float) -> void:
	var dir = sign(global_position.x - blast_pos.x)
	if dir == 0:
		dir = 1.0
	match g_type:
		"cryo":
			freeze_timer = max(freeze_timer, 2.5 * falloff)
		"emp":
			emp_timer = max(emp_timer, 2.8 * falloff)
		"fire", "fire_pool":
			burn_timer = max(burn_timer, 3.0)
		"frag":
			knockback_vel_x = dir * 240.0 * falloff
			velocity.y = -150.0 * falloff

func take_damage(amount: float, knockback: float = 0.0) -> void:
	if is_dead:
		return
	hp -= amount
	if knockback != 0.0:
		knockback_vel_x = knockback * 165.0
	modulate = Color(1, 0.3, 0.3)
	var t = create_tween()
	t.tween_property(self, "modulate", Color(1, 1, 1), 0.14)
	if hp <= 0.0:
		is_dead = true
		GameManager.spawn_mob_loot(global_position, drop_chance)
		queue_free()
