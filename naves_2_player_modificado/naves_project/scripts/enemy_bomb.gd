extends Area2D

# Bomba que sueltan las naves enemigas grandes. Cae despacio y hace daño de
# área a cualquier jugador que toque su radio.

@export var speed = 140.0
@export var damage = 20
@export var radius = 55.0

var lifetime = 4.5


func _ready():
	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape
	add_child(collision)

	# Esfera de energía brillante (núcleo claro que se apaga hacia el borde)
	# en vez del cuadrado plano de antes.
	var tex_size = 28
	var img = Image.create_empty(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var center = Vector2(tex_size / 2.0, tex_size / 2.0)
	var max_r = tex_size / 2.0
	for y in range(tex_size):
		for x in range(tex_size):
			var d = Vector2(x, y).distance_to(center)
			var t = clamp(1.0 - d / max_r, 0.0, 1.0)
			if t <= 0.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var core = Color(1.0, 0.78, 0.35)
			var edge = Color(0.85, 0.15, 0.05)
			var col = edge.lerp(core, t)
			col.a = pow(t, 1.3) * 0.9
			img.set_pixel(x, y, col)

	var sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	var base_scale = Vector2(radius * 2.0 / tex_size, radius * 2.0 / tex_size)
	sprite.scale = base_scale
	add_child(sprite)

	# Pulso constante para que se vea como algo vivo/peligroso, no estático.
	var pulse = create_tween().set_loops()
	pulse.tween_property(sprite, "scale", base_scale * 1.18, 0.32)
	pulse.tween_property(sprite, "scale", base_scale, 0.32)


func _process(delta):
	position.y += speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

	var screensize = get_viewport_rect().size
	if position.y > screensize.y + 60:
		queue_free()


func _on_area_entered(area):
	if area.is_in_group("players"):
		if area.has_method("take_damage"):
			area.take_damage(damage)
		queue_free()
