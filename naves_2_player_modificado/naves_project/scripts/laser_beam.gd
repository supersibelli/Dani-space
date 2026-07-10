extends Area2D

# Rayo láser continuo del arma "RAYO LÁSER". Mientras se mantiene apretado el
# disparo, este nodo sigue vivo pegado a la nave y hace daño por tick a todo
# lo que toque, en vez de disparar balas sueltas.

@export var damage_per_tick = 4
@export var tick_interval = 0.09
@export var beam_length = 900.0
@export var beam_width = 36.0

var owner_id: int = 0
var tick_timer = 0.0


func _ready():
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(beam_width, beam_length)
	collision.shape = shape
	collision.position = Vector2(0, -beam_length / 2.0)
	add_child(collision)

	var visual = ColorRect.new()
	visual.size = Vector2(beam_width, beam_length)
	visual.position = Vector2(-beam_width / 2.0, -beam_length)
	visual.color = Color(0.45, 1.0, 1.0, 0.7)
	add_child(visual)

	var glow = ColorRect.new()
	glow.size = Vector2(beam_width * 2.2, beam_length)
	glow.position = Vector2(-beam_width * 1.1, -beam_length)
	glow.color = Color(0.45, 1.0, 1.0, 0.18)
	add_child(glow)
	move_child(glow, 0)


func _process(delta):
	tick_timer -= delta
	if tick_timer <= 0.0:
		tick_timer = tick_interval
		_apply_damage()


func _apply_damage():
	for area in get_overlapping_areas():
		if area.is_in_group("enemies") and area.has_method("take_damage"):
			area.take_damage(damage_per_tick, owner_id)
