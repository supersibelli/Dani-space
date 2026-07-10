extends Area2D

# Bola de energía para el arma "ABANICO DE BOLAS". Se dibuja redonda (no
# cuadrada) generando su textura por código.

@export var speed = 480.0
@export var damage = 2
var direction = Vector2.UP
var owner_id: int = 0


func _ready():
	area_entered.connect(_on_area_entered)

	var size = 12
	var img = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var center = Vector2(size / 2.0, size / 2.0)
	for y in range(size):
		for x in range(size):
			var d = Vector2(x, y).distance_to(center)
			if d <= size / 2.0 - 0.5:
				img.set_pixel(x, y, Color(1, 1, 1, 1))
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))

	var sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.modulate = Color(0.55, 0.9, 1.0)
	add_child(sprite)

	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 5.5
	collision.shape = shape
	add_child(collision)

	var notifier = VisibleOnScreenNotifier2D.new()
	add_child(notifier)
	notifier.screen_exited.connect(func(): queue_free())


func _process(delta):
	position += direction * speed * delta


func _on_area_entered(area):
	if area.is_in_group("enemies"):
		area.take_damage(damage, owner_id)
		queue_free()
