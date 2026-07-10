extends Area2D

signal destroyed(score_value)

@export var speed = 150
@export var health = 1
@export var score_value = 100
@export var projectile_scene : PackedScene
@export var fire_rate = 1.5

var fire_cooldown = 0.0
var is_flying = false  # Controla si está bajando o ya vuela suelto
var target_position = Vector2.ZERO  # Posición hacia donde vuela
var direction = Vector2.DOWN  # Dirección actual
var wander_timer = 0.0  # Timer para cambiar de dirección
var wander_interval = 2.0  # Cada cuántos segundos elige nueva posición

func _ready():
	fire_cooldown = randf_range(0.5, fire_rate)

func _process(delta):
	move(delta)
	
	# Aim at the player
	var player = get_tree().current_scene.get_node_or_null("Player")
	if player and is_instance_valid(player):
		var dir = (player.global_position - global_position).normalized()
		rotation = dir.angle() - PI/2
	
	# Handle shooting cooldown
	if fire_cooldown > 0:
		fire_cooldown -= delta
	else:
		shoot()
		fire_cooldown = fire_rate

func move(delta):
	var screensize = get_viewport_rect().size
	var player = get_tree().current_scene.get_node_or_null("Player")
	
	if not is_flying:
		# FASE 1: Bajando desde el top
		position.y += speed * delta
		direction = Vector2.DOWN
		
		# Si llegó a cierta altura dentro de la pantalla, empieza a volar suelto
		if position.y > 150:
			is_flying = true
			wander_timer = 0.0
	else:
		# FASE 2: Volando suelto por la pantalla
		wander_timer += delta
		
		# Cambiar de dirección/objetivo cada cierto tiempo
		if wander_timer >= wander_interval:
			choose_new_target(screensize)
			wander_timer = 0.0
		
		# Moverse hacia el objetivo
		direction = (target_position - position).normalized()
		position += direction * speed * delta
		
		# Rebotar suavemente en los bordes (no desaparecer)
		if position.x < 20:
			position.x = 20
			direction.x *= -1
		if position.x > screensize.x - 20:
			position.x = screensize.x - 20
			direction.x *= -1
		if position.y < 20:
			position.y = 20
			direction.y *= -1
		if position.y > screensize.y - 20:
			position.y = screensize.y - 20
			direction.y *= -1

func choose_new_target(screensize: Vector2):
	# 60% de chance de volar hacia el jugador, 40% hacia posición aleatoria
	var player = get_tree().current_scene.get_node_or_null("Player")
	
	if player and is_instance_valid(player) and randf() < 0.6:
		# Volar hacia el jugador (pero no exactamente encima)
		target_position = player.global_position + Vector2(randf_range(-100, 100), randf_range(-100, 100))
	else:
		# Volar hacia posición aleatoria en pantalla
		target_position = Vector2(
			randf_range(50, screensize.x - 50),
			randf_range(150, screensize.y - 50)
		)

func shoot():
	if projectile_scene:
		var bullet = projectile_scene.instantiate()
		
		# Find the player to set direction
		var dir = Vector2.DOWN
		var player = get_tree().current_scene.get_node_or_null("Player")
		if player and is_instance_valid(player):
			dir = (player.global_position - global_position).normalized()
		
		# Set bullet position using rotated offset
		var spawn_offset = Vector2(0, 20).rotated(rotation)
		bullet.position = position + spawn_offset
		
		if "direction" in bullet:
			bullet.direction = dir
			
		get_parent().add_child(bullet)

func take_damage(amount):
	health -= amount
	if health <= 0:
		destroyed.emit(score_value)
		queue_free()

func _on_visible_on_screen_notifier_2d_screen_exited():
	# Desactivado - Las naves ya no se eliminan al salir de pantalla
	pass

func _on_area_entered(area):
	if area.name == "Player":
		pass
