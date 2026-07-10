extends Area2D

@export var speed = 400
@export var damage = 15

var direction = Vector2.DOWN


func _ready():
	# Align projectile's rotation with its movement direction.
	# Since the default sprite texture points downwards (angle PI/2),
	# we offset the rotation by -PI/2.
	rotation = direction.angle() - PI / 2
	_apply_glow_texture()


func _apply_glow_texture():
	# En vez del cuadrado plano de antes, se genera una chispa/ascua
	# brillante (nucleo claro que se apaga hacia los bordes) y se alarga
	# un poco para que se vea como un disparo cayendo, no como un ladrillo.
	var sprite = get_node_or_null("Sprite2D")
	if not sprite:
		return

	var size = 14
	var img = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var center = Vector2(size / 2.0, size / 2.0)
	var max_r = size / 2.0

	for y in range(size):
		for x in range(size):
			var d = Vector2(x, y).distance_to(center)
			var t = clamp(1.0 - d / max_r, 0.0, 1.0)
			if t <= 0.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var core = Color(1.0, 0.85, 0.55)
			var edge = Color(0.9, 0.15, 0.1)
			var col = edge.lerp(core, t)
			col.a = pow(t, 1.5)
			img.set_pixel(x, y, col)

	sprite.texture = ImageTexture.create_from_image(img)
	sprite.modulate = Color(1, 1, 1, 1)
	sprite.scale = Vector2(1.3, 2.0)


func _process(delta):
	position += direction * speed * delta


func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()


func _on_area_entered(area):
	if area.is_in_group("players"):
		if area.has_method("take_damage"):
			area.take_damage(damage)
		queue_free()
