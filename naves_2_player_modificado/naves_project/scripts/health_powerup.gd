extends Area2D

# Powerup de energía: repone vida al jugador que lo agarre.
# Igual que el de armas: flota un rato y si no lo agarrás, cae y se pierde.

@export var heal_amount = 35

var start_position: Vector2
var bob_time = 0.0
var bob_speed = 3.0
var bob_amplitude = 7.0

var hover_time = 2.8
var falling = false
var fall_speed = 0.0


func _ready():
	add_to_group("powerups")

	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 18.0
	collision.shape = shape
	add_child(collision)

	var visual = ColorRect.new()
	visual.size = Vector2(28, 28)
	visual.position = Vector2(-14, -14)
	visual.color = Color(0.2, 0.9, 0.35)
	add_child(visual)

	var cross_v = ColorRect.new()
	cross_v.size = Vector2(6, 18)
	cross_v.position = Vector2(-3, -9)
	cross_v.color = Color.WHITE
	add_child(cross_v)

	var cross_h = ColorRect.new()
	cross_h.size = Vector2(18, 6)
	cross_h.position = Vector2(-9, -3)
	cross_h.color = Color.WHITE
	add_child(cross_h)

	start_position = position


func _process(delta):
	var screensize = get_viewport_rect().size

	if not falling:
		bob_time += delta * bob_speed
		position.y = start_position.y + sin(bob_time) * bob_amplitude
		position.x = start_position.x + cos(bob_time * 0.6) * (bob_amplitude * 0.5)

		hover_time -= delta
		if hover_time <= 0.0:
			falling = true
	else:
		fall_speed = min(fall_speed + 500.0 * delta, 260.0)
		position.y += fall_speed * delta

		if position.y > screensize.y + 40:
			queue_free()


func apply_effect(player):
	if player.has_method("restore_health"):
		player.restore_health(heal_amount)

	set_process(false)
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.3, 1.3), 0.08)
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	await tween.finished
	queue_free()
