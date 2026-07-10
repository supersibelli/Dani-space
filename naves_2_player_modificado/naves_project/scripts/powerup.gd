extends Area2D

# Powerup de arma: al agarrarlo cambia el arma del jugador.
# Flota dando vueltas un rato (hover_time); si no lo agarrás en ese tiempo,
# empieza a caer hacia abajo y si sale de la pantalla se pierde para siempre.

@export var weapon_type = 1  # ver player.gd -> weapon_names (0 a 5)

var weapon_names = ["UN DISPARO", "DOBLE DISPARO", "TRIPLE ABANICO", "AMETRALLADORA", "ABANICO DE BOLAS", "RAYO LÁSER"]
var weapon_colors = [Color.YELLOW, Color.CYAN, Color.MAGENTA, Color(1.0, 0.6, 0.1), Color(0.4, 1.0, 0.6), Color(1.0, 0.2, 0.9)]

var start_position: Vector2
var bob_time = 0.0
var bob_speed = 3.0
var bob_amplitude = 7.0

var hover_time = 2.8  # cuánto tiempo flota antes de empezar a caer
var falling = false
var fall_speed = 0.0


func _ready():
	add_to_group("powerups")

	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 20.0
	collision.shape = shape
	add_child(collision)

	var visual = ColorRect.new()
	visual.size = Vector2(32, 32)
	visual.position = Vector2(-16, -16)
	visual.color = weapon_colors[weapon_type] if weapon_type < weapon_colors.size() else Color.YELLOW
	add_child(visual)

	var label = Label.new()
	label.text = weapon_names[weapon_type] if weapon_type < weapon_names.size() else "???"
	label.position = Vector2(-40, -40)
	label.size = Vector2(80, 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color.WHITE)
	add_child(label)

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
			queue_free()  # nadie la agarró, se pierde


func apply_effect(player):
	if player.has_method("change_weapon"):
		player.change_weapon(weapon_type)

	set_process(false)
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.3, 1.3), 0.08)
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	await tween.finished
	queue_free()
