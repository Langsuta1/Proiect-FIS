extends Area2D
class_name EnemyLaser
# enemy_laser.gd - Enemy drone plasma/laser bolt targeting the player

@export var speed: float = 320.0
@export var damage: float = 12.0
@export var lifetime: float = 2.6

var direction: Vector2 = Vector2.RIGHT
var accent_color: Color = Color(1.0, 0.28, 0.12, 1.0)

var _age: float = 0.0
var _impacting: bool = false
var _impact_timer: float = 0.0
const IMPACT_DURATION: float = 0.085

func _ready() -> void:
	add_to_group("enemy_projectiles")
	body_entered.connect(_on_body_entered)
	if direction.length_squared() < 0.0001:
		direction = Vector2.RIGHT
	else:
		direction = direction.normalized()
	rotation = direction.angle()
	queue_redraw()

func _physics_process(dt: float) -> void:
	if _impacting:
		_impact_timer -= dt
		queue_redraw()
		if _impact_timer <= 0.0:
			queue_free()
		return

	_age += dt
	if _age >= lifetime:
		queue_free()
		return

	position += direction * speed * dt

func _on_body_entered(body: Node2D) -> void:
	if _impacting:
		return
	if body == null:
		return
	if body.is_in_group("enemies") or body is EnemyDrone:
		return

	if body is Player or body.is_in_group("player"):
		if body.has_method("take_damage"):
			var kb_dir: float = signf(direction.x) if absf(direction.x) > 0.05 else (1.0 if body.global_position.x >= global_position.x else -1.0)
			body.take_damage(GameManager.get_scaled_enemy_damage(damage), kb_dir)
		queue_free()
		return

	# World geometry impact: brief crisp flash, disable hitbox immediately
	_impacting = true
	_impact_timer = IMPACT_DURATION
	set_deferred("monitoring", false)
	queue_redraw()

func _draw() -> void:
	if _impacting:
		var prog: float = 1.0 - clampf(_impact_timer / IMPACT_DURATION, 0.0, 1.0)
		var alpha: float = 1.0 - prog
		var ring_r: float = 4.0 + prog * 8.0
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 14, Color(accent_color.r, accent_color.g, accent_color.b, alpha * 0.9), 2.0)
		draw_circle(Vector2.ZERO, 3.5 * alpha, Color(1.0, 0.92, 0.72, alpha))
		return

	# Glowing red-orange enemy laser beam (oriented along +X, rotated by node rotation)
	draw_line(Vector2(-11.0, 0.0), Vector2(11.0, 0.0), Color(accent_color.r, accent_color.g, accent_color.b, 0.32), 8.0)
	draw_line(Vector2(-9.5, 0.0), Vector2(9.5, 0.0), Color(accent_color.r, accent_color.g, accent_color.b, 0.92), 4.0)
	draw_line(Vector2(-7.5, 0.0), Vector2(8.5, 0.0), Color(1.0, 0.94, 0.8, 1.0), 1.6)
	draw_circle(Vector2(9.0, 0.0), 2.3, Color(1.0, 0.84, 0.5, 0.95))
