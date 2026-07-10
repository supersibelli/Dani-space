extends Area2D

@export var speed = 600
@export var damage = 1
var direction = Vector2.UP
var owner_id : int = 0  # id del jugador que disparó esta bala (para sumar el punto a quien mata)

func _process(delta):
	position += direction * speed * delta

func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()

func _on_area_entered(area):
	if area.is_in_group("enemies"):
		area.take_damage(damage, owner_id)
		queue_free()
