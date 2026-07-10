extends Area2D

# Misil teledirigido: al nacer busca el enemigo más cercano y lo persigue
# corrigiendo el rumbo poco a poco hasta impactarlo o salir de pantalla.

@export var speed = 380.0
@export var damage = 12
@export var turn_rate = 4.0  # qué tan rápido corrige el rumbo (radianes/seg aprox.)

var owner_id : int = 0
var direction = Vector2.UP
var target : Node2D = null


func _ready():
	rotation = direction.angle() + PI / 2
	_acquire_target()


func _acquire_target():
	var enemies = get_tree().get_nodes_in_group("enemies")
	var closest = null
	var closest_dist = INF
	for e in enemies:
		if is_instance_valid(e):
			var d = global_position.distance_to(e.global_position)
			if d < closest_dist:
				closest_dist = d
				closest = e
	target = closest


func _process(delta):
	if not target or not is_instance_valid(target):
		_acquire_target()

	if target and is_instance_valid(target):
		var desired_angle = (target.global_position - global_position).angle()
		var current_angle = direction.angle()
		var new_angle = lerp_angle(current_angle, desired_angle, clamp(turn_rate * delta, 0.0, 1.0))
		direction = Vector2.RIGHT.rotated(new_angle)

	rotation = direction.angle() + PI / 2
	position += direction * speed * delta


func _on_area_entered(area):
	if area.is_in_group("enemies"):
		area.take_damage(damage, owner_id)
		queue_free()


func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()
