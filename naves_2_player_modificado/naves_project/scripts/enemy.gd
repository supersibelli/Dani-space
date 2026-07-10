extends Area2D

@export var speed = 150
@export var health = 6
@export var projectile_scene : PackedScene
@export var enemy_bomb_scene : PackedScene
@export var fire_rate = 1.5

# Tamaño de esta nave: 0 = chica, 1 = mediana, 2 = grande.
# Ninguna de estas llega ni de cerca al tamaño del jefe.
# La asigna world.gd al spawnearla (antes de que entre al árbol).
@export var size_tier : int = 1

signal destroyed(score_value, death_position, killer_id)
var score_value = 100
var fire_cooldown = 0.0
var max_health_val = 6
var last_hit_by = 0  # id del último jugador que le pegó (para atribuir el punto al matar)
var health_bar_bg : ColorRect
var health_bar_fill : ColorRect
var is_flying = false
var target_position = Vector2.ZERO
var direction = Vector2.DOWN
var wander_timer = 0.0
var wander_interval = 2.0
var can_drop_bombs = false
var bomb_cooldown = 0.0
var bar_width = 40.0

func _ready():
	_apply_size_tier()
	fire_cooldown = randf_range(0.5, fire_rate)
	bomb_cooldown = randf_range(2.0, 4.0)
	max_health_val = health

	health_bar_bg = ColorRect.new()
	health_bar_bg.size = Vector2(bar_width, 8)
	health_bar_bg.position = Vector2(-bar_width / 2, -30)
	health_bar_bg.color = Color.BLACK
	add_child(health_bar_bg)

	health_bar_fill = ColorRect.new()
	health_bar_fill.size = Vector2(bar_width, 8)
	health_bar_fill.position = Vector2(-bar_width / 2, -30)
	health_bar_fill.color = Color.RED
	add_child(health_bar_fill)

func _apply_size_tier():
	# Ajusta tamaño visual, colisión, vida, velocidad y puntaje según el tier.
	# El factor máximo (grande) queda bien por debajo del tamaño del jefe.
	var factor = 1.0
	match size_tier:
		0:  # chica: más rápida y débil, dispara más seguido
			factor = 0.65
			health = max(2, int(health * 0.6))
			speed *= 1.3
			score_value = int(score_value * 0.7)
			fire_rate *= 0.8
		1:  # mediana: la nave "normal" original
			factor = 1.0
		2:  # grande: lenta, resistente, dispara doble y a veces suelta bombas
			factor = 1.5
			health = int(health * 2.4)
			speed *= 0.75
			score_value = int(score_value * 2.2)
			fire_rate *= 1.2
			can_drop_bombs = true

	bar_width = 40 * factor

	var sprite = get_node_or_null("EnemyBomber")
	if sprite:
		sprite.scale *= factor

	var collision = get_node_or_null("CollisionShape2D")
	if collision and collision.shape:
		collision.shape = collision.shape.duplicate()
		collision.shape.size *= factor

func _get_target_player():
	# Busca al jugador vivo más cercano dentro del grupo "players"
	var players = get_tree().get_nodes_in_group("players")
	var closest = null
	var closest_dist = INF
	for p in players:
		if is_instance_valid(p):
			var d = global_position.distance_to(p.global_position)
			if d < closest_dist:
				closest_dist = d
				closest = p
	return closest

func _process(delta):
	var screensize = get_viewport_rect().size
	var player = _get_target_player()

	if not is_flying:
		position.y += speed * delta
		direction = Vector2.DOWN

		if position.y > 150:
			is_flying = true
			wander_timer = 0.0
	else:
		wander_timer += delta

		if wander_timer >= wander_interval:
			choose_new_target(screensize)
			wander_timer = 0.0

		direction = (target_position - position).normalized()
		position += direction * speed * delta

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

	if player and is_instance_valid(player):
		var dir = (player.global_position - global_position).normalized()
		rotation = dir.angle() - PI / 2

	if fire_cooldown > 0:
		fire_cooldown -= delta
	else:
		shoot()
		fire_cooldown = fire_rate

	if can_drop_bombs:
		if bomb_cooldown > 0:
			bomb_cooldown -= delta
		else:
			_drop_bomb()
			bomb_cooldown = randf_range(3.0, 5.0)

func choose_new_target(screensize: Vector2):
	var player = _get_target_player()

	if player and is_instance_valid(player) and randf() < 0.6:
		target_position = player.global_position + Vector2(randf_range(-100, 100), randf_range(-100, 100))
	else:
		target_position = Vector2(
			randf_range(50, screensize.x - 50),
			randf_range(150, screensize.y - 50)
		)

func shoot():
	if not projectile_scene:
		return

	var dir = Vector2.DOWN
	var player = _get_target_player()
	if player and is_instance_valid(player):
		dir = (player.global_position - global_position).normalized()

	if size_tier == 2:
		# Nave grande: dispara dos balas en abanico, más difícil de esquivar.
		for offset_deg in [-11, 11]:
			var bullet = projectile_scene.instantiate()
			var spawn_offset = Vector2(0, 20).rotated(rotation)
			bullet.position = position + spawn_offset
			if "direction" in bullet:
				bullet.direction = dir.rotated(deg_to_rad(offset_deg))
			get_parent().add_child(bullet)
	else:
		# Nave chica o mediana: un solo disparo apuntado (la chica dispara más seguido).
		var bullet = projectile_scene.instantiate()
		var spawn_offset = Vector2(0, 20).rotated(rotation)
		bullet.position = position + spawn_offset
		if "direction" in bullet:
			bullet.direction = dir
		get_parent().add_child(bullet)

func _drop_bomb():
	if not enemy_bomb_scene:
		return
	var bomb = enemy_bomb_scene.instantiate()
	bomb.position = position + Vector2(0, 20)
	get_parent().add_child(bomb)

func take_damage(amount, from_id: int = 0):
	health -= amount
	if from_id != 0:
		last_hit_by = from_id
	var percentage = float(health) / float(max_health_val)
	if health_bar_fill:
		health_bar_fill.size.x = bar_width * max(0.0, percentage)
	if health <= 0:
		destroyed.emit(score_value, global_position, last_hit_by)
		queue_free()

func _on_visible_on_screen_notifier_2d_screen_exited():
	pass

func _on_area_entered(area):
	if area.is_in_group("players"):
		queue_free()
