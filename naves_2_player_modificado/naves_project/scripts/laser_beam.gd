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

	# Crear el haz principal con degradado
	var visual = ColorRect.new()
	visual.size = Vector2(beam_width, beam_length)
	visual.position = Vector2(-beam_width / 2.0, -beam_length)
	visual.color = Color(0.45, 1.0, 1.0, 0.7)
	
	# Efecto de pulso con timer
	var pulse_timer = Timer.new()
	pulse_timer.wait_time = 0.1
	pulse_timer.timeout.connect(func():
		visual.color.a = 0.7 + randf() * 0.1
	)
	pulse_timer.start()
	add_child(pulse_timer)
	
	add_child(visual)

	# Glow exterior más brillante
	var glow = ColorRect.new()
	glow.size = Vector2(beam_width * 2.5, beam_length)
	glow.position = Vector2(-beam_width * 1.25, -beam_length)
	glow.color = Color(0.45, 1.0, 1.0, 0.25)
	add_child(glow)
	move_child(glow, 0)
	
	# Glow interior (centro brillante)
	var inner_glow = ColorRect.new()
	inner_glow.size = Vector2(beam_width * 0.6, beam_length)
	inner_glow.position = Vector2(-beam_width * 0.3, -beam_length)
	inner_glow.color = Color(1.0, 1.0, 1.0, 0.4)
	add_child(inner_glow)
	move_child(inner_glow, 1)
	
	# Partículas de energía (opcional - se crean por código)
	_create_energy_particles()

func _create_energy_particles():
	var timer = Timer.new()
	timer.wait_time = 0.05
	timer.timeout.connect(func():
		var particle = ColorRect.new()
		particle.size = Vector2(randf_range(2, 4), randf_range(2, 4))
		particle.position = Vector2(randf_range(-beam_width/2, beam_width/2), randf_range(-beam_length, 0))
		particle.color = Color(1.0, 1.0, 1.0, randf() * 0.6 + 0.2)
		add_child(particle)
		
		var move_timer = Timer.new()
		move_timer.wait_time = 0.3
		move_timer.timeout.connect(func():
			particle.queue_free()
		)
		add_child(move_timer)
		move_timer.start()
	)
	add_child(timer)
	timer.start()


func _process(delta):
	tick_timer -= delta
	if tick_timer <= 0.0:
		tick_timer = tick_interval
		_apply_damage()


func _apply_damage():
	for area in get_overlapping_areas():
		if area.is_in_group("enemies") and area.has_method("take_damage"):
			area.take_damage(damage_per_tick, owner_id)
