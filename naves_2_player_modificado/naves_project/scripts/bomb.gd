extends Area2D

@export var speed = 260
@export var damage = 999
@export var radius = 85.0
var owner_id : int = 0  # id del jugador que lanzó la bomba

var lifetime = 3.5

func _ready():
	add_to_group("bombs")

	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape
	add_child(collision)

	queue_redraw()

	var pulse = create_tween()
	pulse.set_loops()
	pulse.tween_property(self, "scale", Vector2(1.08, 1.08), 0.25)
	pulse.tween_property(self, "scale", Vector2(1.0, 1.0), 0.25)

func _draw():
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.35, 0.1, 0.55))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(1.0, 0.8, 0.2, 0.9), 4.0)

func _process(delta):
	position.y -= speed * delta

	lifetime -= delta
	if lifetime <= 0.0 or position.y < -radius:
		queue_free()

func _on_area_entered(area):
	if area.is_in_group("enemies"):
		if area.has_method("take_damage"):
			area.take_damage(damage, owner_id)
