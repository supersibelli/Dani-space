extends Area2D

# ============================================================================
# JEFE (BOSS)
# Nave enemiga grande que aparece al terminar la primera tanda de enemigos.
# - Mucha más vida que una nave normal.
# - Dispara distinto: alterna entre una ráfaga en abanico y un disparo
#   apuntado triple, algo más difícil de esquivar que las naves comunes.
# - Mientras está vivo va soltando naves normales sin parar.
#
# PARA PONER TU PROPIA IMAGEN:
# Abrí scenes/boss.tscn en Godot, seleccioná el nodo "Sprite2D" y cambiá
# la textura por la tuya (o reemplazá directamente el archivo
# assets/sprites/boss.png por tu imagen).
# ============================================================================

signal destroyed(score_value, death_position, killer_id)
signal boss_health_changed(current_health, max_health)
signal spawn_minion

@export var speed = 90.0
@export var health = 1500
@export var score_value = 2000
@export var projectile_scene: PackedScene
@export var fire_rate = 1.1
@export var minion_spawn_interval = 3.0

var max_health_val = 1500
var last_hit_by = 0
var fire_cooldown = 0.0
var minion_timer = 0.0
var burst_toggle = false

var target_x = 0.0
var move_timer = 0.0
var move_interval = 2.5
var entered_screen = false

var health_bar_bg: ColorRect
var health_bar_fill: ColorRect

# ---- Ataque especial de separación ----
@export var split_attack_interval = 13.0
@export var split_count = 3
var split_timer = 0.0
var is_splitting = false
var fragments = []
var boss_sprite: Sprite2D


func _ready():
	add_to_group("enemies")
	add_to_group("boss")
	max_health_val = health
	fire_cooldown = 1.0

	health_bar_bg = ColorRect.new()
	health_bar_bg.size = Vector2(120, 14)
	health_bar_bg.position = Vector2(-60, -80)
	health_bar_bg.color = Color.BLACK
	add_child(health_bar_bg)

	health_bar_fill = ColorRect.new()
	health_bar_fill.size = Vector2(120, 14)
	health_bar_fill.position = Vector2(-60, -80)
	health_bar_fill.color = Color(0.85, 0.1, 0.9)
	add_child(health_bar_fill)

	boss_health_changed.emit(health, max_health_val)

	boss_sprite = get_node_or_null("Sprite2D")

	var screensize = get_viewport_rect().size
	target_x = screensize.x / 2


func _get_target_player():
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

	if not entered_screen:
		# Entra desde arriba hasta ubicarse cerca del techo
		position.y += speed * delta
		if position.y >= 130:
			position.y = 130
			entered_screen = true
		return

	# Movimiento lateral tipo "patrulla" una vez posicionado
	move_timer += delta
	if move_timer >= move_interval:
		move_timer = 0.0
		target_x = randf_range(100, screensize.x - 100)

	position.x = lerp(position.x, target_x, min(1.0, delta * 1.5))

	if is_splitting:
		return  # el ataque especial se maneja aparte, en _start_split_attack

	split_timer += delta
	if split_timer >= split_attack_interval:
		split_timer = 0.0
		_start_split_attack()
		return

	# Disparo (patrón distinto al de las naves normales)
	if fire_cooldown > 0:
		fire_cooldown -= delta
	else:
		_boss_shoot()
		fire_cooldown = fire_rate

	# Soltar naves normales continuamente mientras esté vivo
	minion_timer += delta
	if minion_timer >= minion_spawn_interval:
		minion_timer = 0.0
		spawn_minion.emit()


func _boss_shoot():
	burst_toggle = not burst_toggle
	if burst_toggle:
		_shoot_spread(5)
	else:
		_shoot_aimed_triple()


func _shoot_spread(count: int):
	if not projectile_scene:
		return
	var base_angle = PI / 2  # hacia abajo
	var spread = deg_to_rad(70)
	for i in range(count):
		var t = float(i) / float(count - 1) if count > 1 else 0.5
		var angle = base_angle - spread / 2 + spread * t
		var dir = Vector2(cos(angle), sin(angle))
		_fire_bullet(dir)


func _shoot_aimed_triple():
	if not projectile_scene:
		return
	var player = _get_target_player()
	var dir = Vector2.DOWN
	if player and is_instance_valid(player):
		dir = (player.global_position - global_position).normalized()
	_fire_bullet(dir)
	_fire_bullet(dir.rotated(deg_to_rad(14)))
	_fire_bullet(dir.rotated(deg_to_rad(-14)))


func _fire_bullet(dir: Vector2):
	var bullet = projectile_scene.instantiate()
	bullet.position = position + dir * 45
	if "direction" in bullet:
		bullet.direction = dir
	get_parent().add_child(bullet)


func _start_split_attack():
	is_splitting = true
	fire_cooldown = 1.5

	var screensize = get_viewport_rect().size
	var spread_positions = []
	for i in range(split_count):
		var t = float(i) / float(split_count - 1) if split_count > 1 else 0.5
		spread_positions.append(Vector2(lerp(90.0, screensize.x - 90.0, t), 130))

	# El cuerpo principal se desvanece: mientras dura el ataque no se lo
	# puede lastimar, solo hay que esquivar a los fragmentos.
	if boss_sprite:
		var hide_tween = create_tween()
		hide_tween.tween_property(boss_sprite, "modulate:a", 0.15, 0.25)

	fragments.clear()
	for i in range(split_count):
		var frag = Area2D.new()
		frag.set_script(load("res://scripts/boss_fragment.gd"))
		frag.global_position = global_position
		get_parent().add_child(frag)
		fragments.append(frag)

	var move_tween = create_tween().set_parallel(true)
	for i in range(fragments.size()):
		move_tween.tween_property(fragments[i], "global_position", spread_positions[i], 0.55)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await move_tween.finished

	for frag in fragments:
		if is_instance_valid(frag):
			frag.charge_warning()
	await get_tree().create_timer(0.9).timeout

	for frag in fragments:
		if is_instance_valid(frag):
			frag.fire_beam()
	await get_tree().create_timer(0.65).timeout

	for frag in fragments:
		if is_instance_valid(frag):
			frag.end_beam()

	var return_tween = create_tween().set_parallel(true)
	for frag in fragments:
		if is_instance_valid(frag):
			return_tween.tween_property(frag, "global_position", global_position, 0.5)\
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await return_tween.finished

	for frag in fragments:
		if is_instance_valid(frag):
			frag.queue_free()
	fragments.clear()

	if boss_sprite:
		var show_tween = create_tween()
		show_tween.tween_property(boss_sprite, "modulate:a", 1.0, 0.3)

	is_splitting = false


func take_damage(amount, from_id: int = 0):
	if is_splitting:
		return

	health -= amount
	if from_id != 0:
		last_hit_by = from_id

	var percentage = float(health) / float(max_health_val)
	if health_bar_fill:
		health_bar_fill.size.x = 120 * max(0.0, percentage)

	boss_health_changed.emit(max(0, health), max_health_val)

	if health <= 0:
		destroyed.emit(score_value, global_position, last_hit_by)
		queue_free()


func _on_area_entered(area):
	if area.is_in_group("players"):
		if area.has_method("take_damage"):
			area.take_damage(40)
