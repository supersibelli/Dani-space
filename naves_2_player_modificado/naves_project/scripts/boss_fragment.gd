extends Area2D

# Fragmento del jefe durante el ataque especial de separación. Vuela a una
# posición, "carga" una columna de energía (parpadeo de aviso para que el
# jugador pueda esquivar a tiempo) y después la dispara de verdad, haciendo
# daño a quien se quede parado adentro.

var beam_width = 70.0
var beam_damage = 22
var warning_rect: ColorRect
var beam_rect: ColorRect
var beam_active = false
var tick_timer = 0.0


func _ready():
	monitoring = false
	monitorable = false

	var sprite = Sprite2D.new()
	sprite.texture = load("res://assets/sprites/boss.png")
	sprite.scale = Vector2(0.045, 0.045)
	add_child(sprite)


func charge_warning():
	var screensize = get_viewport_rect().size
	warning_rect = ColorRect.new()
	warning_rect.size = Vector2(beam_width, screensize.y)
	warning_rect.position = Vector2(-beam_width / 2.0, 0)
	warning_rect.color = Color(1, 0.2, 0.2, 0.0)
	add_child(warning_rect)
	move_child(warning_rect, 0)

	var tween = create_tween().set_loops(5)
	tween.tween_property(warning_rect, "color:a", 0.42, 0.09)
	tween.tween_property(warning_rect, "color:a", 0.12, 0.09)


func fire_beam():
	if warning_rect and is_instance_valid(warning_rect):
		warning_rect.queue_free()
		warning_rect = null

	var screensize = get_viewport_rect().size

	var collision = CollisionShape2D.new()
	collision.name = "BeamCollision"
	var shape = RectangleShape2D.new()
	shape.size = Vector2(beam_width, screensize.y)
	collision.shape = shape
	collision.position = Vector2(0, screensize.y / 2.0)
	add_child(collision)
	monitoring = true

	beam_rect = ColorRect.new()
	beam_rect.size = Vector2(beam_width, screensize.y)
	beam_rect.position = Vector2(-beam_width / 2.0, 0)
	beam_rect.color = Color(1.0, 0.35, 0.35, 0.8)
	add_child(beam_rect)
	move_child(beam_rect, 0)

	beam_active = true
	tick_timer = 0.0


func _process(delta):
	if not beam_active:
		return
	tick_timer -= delta
	if tick_timer <= 0.0:
		tick_timer = 0.25
		for area in get_overlapping_areas():
			if area.is_in_group("players") and area.has_method("take_damage"):
				area.take_damage(beam_damage)


func end_beam():
	beam_active = false
	monitoring = false
	if beam_rect and is_instance_valid(beam_rect):
		beam_rect.queue_free()
		beam_rect = null
	var col = get_node_or_null("BeamCollision")
	if col:
		col.queue_free()
