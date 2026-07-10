extends Area2D

signal health_changed(new_health)
signal lives_changed(new_lives)
signal player_died
signal weapon_changed(weapon_type)
signal bomb_charge_changed(percent)
signal mega_charge_changed(percent)
signal mega_state_changed(is_active)

@export var speed = 350
@export var projectile_scene : PackedScene
@export var bomb_scene : PackedScene
@export var missile_scene : PackedScene
@export var max_health = 100
@export var max_lives = 3

# "both" = teclado + mouse (1 jugador), "keyboard" = solo teclado, "mouse" = solo mouse
@export var control_scheme : String = "both"
@export var player_id : int = 1

var health = 100
var lives = 3
var is_invincible = false
var is_launching = false
var mouse_active = false
var health_bar_bg : ColorRect
var health_bar_fill : ColorRect

# Sistema de armas: 0=Una bola, 1=Doble bola, 2=Triple bola (abanico),
# 3=Misiles teledirigidos, 4=Abanico de bolas (más bolas), 5=Rayo láser.
# Cada arma tiene un nivel que se acumula al agarrar powerups del mismo tipo.
# Nivel 1 = arma básica, Nivel 2+ = mejorada (más proyectiles, más daño, etc.)
var current_weapon = 1
var weapon_names = ["UNA BOLA", "DOBLE BOLA", "TRIPLE BOLA", "MISILES", "ABANICO BOLAS", "RAYO LÁSER"]
var weapon_fire_rates = [0.20, 0.22, 0.24, 0.30, 0.5, 0.2]
var weapon_levels = [1, 1, 1, 1, 1, 1]  # Nivel de cada arma (1 = básico)
var current_weapon_level = 1  # Nivel actual de la arma seleccionada
var laser_active_node: Area2D = null

# Bomba (arma secundaria): daño de área, tarda en cargar
var bomb_charge_time = 30.0
var bomb_charge = 30.0  # arranca cargada
var bomb_ready = true
var bomb_was_pressed = false

# Arma "GIGANTE" (tecla B / click central): tarda mucho más en cargar que la
# bomba. Al activarse, la nave crece hasta un tamaño parecido al del jefe y
# copia su forma de disparar (ráfaga en abanico + misiles teledirigidos que
# persiguen al enemigo más cercano) durante unos segundos.
var mega_charge_time = 45.0
var mega_charge = 0.0
var mega_ready = false
var mega_was_pressed = false
var is_mega_active = false
var mega_duration = 9.0
var mega_timer = 0.0
var mega_fire_toggle = false
var mega_scale_factor = 3.2
var pre_mega_sprite_scale = Vector2.ONE

@onready var screensize = get_viewport_rect().size
@onready var fire_timer = $FireTimer
@onready var sprite = $Sprite2D

func _ready():
	add_to_group("players")
	health = max_health
	lives = max_lives
	reset_position()

	health_bar_bg = ColorRect.new()
	health_bar_bg.size = Vector2(60, 10)
	health_bar_bg.position = Vector2(-30, 30)
	health_bar_bg.color = Color.BLACK
	add_child(health_bar_bg)

	health_bar_fill = ColorRect.new()
	health_bar_fill.size = Vector2(60, 10)
	health_bar_fill.position = Vector2(-30, 30)
	health_bar_fill.color = Color.GREEN
	add_child(health_bar_fill)

	health_changed.connect(_update_health_bar)

func _update_health_bar(new_health):
	var percentage = float(new_health) / float(max_health)
	health_bar_fill.size.x = 60 * percentage

func reset_position():
	if player_id == 2:
		position = Vector2(screensize.x / 2 + 120, screensize.y - 100)
	elif control_scheme == "keyboard":
		position = Vector2(screensize.x / 2 - 120, screensize.y - 100)
	else:
		position = Vector2(screensize.x / 2, screensize.y - 100)

func start_launch_animation():
	# La nave arranca bien abajo, fuera de pantalla, y "despega" subiendo
	# hasta su posición de batalla. Mientras dura, no responde a los
	# controles ni puede recibir daño, para darle tiempo al jugador a
	# ubicarse antes de que empiecen a aparecer enemigos.
	is_launching = true
	is_invincible = true

	var target_y = position.y
	position.y = screensize.y + 90

	var tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:y", target_y, 1.1)

	await tween.finished
	is_launching = false
	is_invincible = false

func _input(event):
	if control_scheme == "keyboard":
		return  # No usa mouse para nada

	if event is InputEventMouseMotion and control_scheme in ["both", "mouse"]:
		mouse_active = true
	elif event is InputEventKey and control_scheme == "both":
		if event.pressed and (event.is_action("ui_up") or event.is_action("ui_down") or event.is_action("ui_left") or event.is_action("ui_right")):
			mouse_active = false

func _process(delta):
	if is_launching:
		return
	_handle_movement(delta)
	_handle_shooting()
	_handle_bomb(delta)
	_handle_mega(delta)

func _handle_movement(delta):
	var velocity = Vector2.ZERO
	var use_keyboard = control_scheme in ["both", "keyboard"]
	var use_mouse = control_scheme in ["both", "mouse"]

	if use_keyboard:
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
			velocity.x += 1
			mouse_active = false
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
			velocity.x -= 1
			mouse_active = false
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
			velocity.y += 1
			mouse_active = false
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
			velocity.y -= 1
			mouse_active = false

	if velocity.length() > 0:
		velocity = velocity.normalized() * speed
		position += velocity * delta
	elif use_mouse and (mouse_active or control_scheme == "mouse"):
		var target_pos = get_global_mouse_position()
		position = position.lerp(target_pos, 0.2)

	position.x = clamp(position.x, 20, screensize.x - 20)
	position.y = clamp(position.y, 20, screensize.y - 20)

func _handle_shooting():
	var want_to_shoot = false
	if control_scheme in ["both", "keyboard"]:
		if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_0):
			want_to_shoot = true
	if control_scheme in ["both", "mouse"]:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			want_to_shoot = true

	if not is_mega_active and current_weapon == 5:
		_handle_laser_weapon(want_to_shoot)
		return
	elif is_instance_valid(laser_active_node):
		_stop_laser()

	if want_to_shoot and fire_timer.is_stopped():
		shoot()

func _handle_laser_weapon(active: bool):
	if active:
		if not is_instance_valid(laser_active_node):
			laser_active_node = Area2D.new()
			laser_active_node.set_script(load("res://scripts/laser_beam.gd"))
			laser_active_node.owner_id = player_id
			get_parent().add_child(laser_active_node)
		laser_active_node.global_position = global_position
	else:
		_stop_laser()

func _stop_laser():
	if is_instance_valid(laser_active_node):
		laser_active_node.queue_free()
	laser_active_node = null

func _handle_bomb(delta):
	if not bomb_ready:
		bomb_charge += delta
		if bomb_charge >= bomb_charge_time:
			bomb_charge = bomb_charge_time
			bomb_ready = true
		bomb_charge_changed.emit(int((bomb_charge / bomb_charge_time) * 100))

	var bomb_pressed = false
	if control_scheme in ["both", "keyboard"]:
		if Input.is_key_pressed(KEY_COMMA):
			bomb_pressed = true
	if control_scheme in ["both", "mouse"]:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			bomb_pressed = true

	if bomb_pressed and not bomb_was_pressed:
		fire_bomb()
	bomb_was_pressed = bomb_pressed

func _handle_mega(delta):
	if is_mega_active:
		mega_timer -= delta
		if mega_timer <= 0.0:
			_end_mega()
		return

	if not mega_ready:
		mega_charge += delta
		if mega_charge >= mega_charge_time:
			mega_charge = mega_charge_time
			mega_ready = true
		mega_charge_changed.emit(int((mega_charge / mega_charge_time) * 100))

	var mega_pressed = false
	if control_scheme in ["both", "keyboard"]:
		if Input.is_key_pressed(KEY_B):
			mega_pressed = true
	if control_scheme in ["both", "mouse"]:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
			mega_pressed = true

	if mega_pressed and not mega_was_pressed and mega_ready:
		_activate_mega()
	mega_was_pressed = mega_pressed

func _activate_mega():
	_stop_laser()
	mega_ready = false
	mega_charge = 0.0
	mega_charge_changed.emit(0)

	is_mega_active = true
	mega_timer = mega_duration
	mega_fire_toggle = false

	pre_mega_sprite_scale = sprite.scale
	sprite.scale = pre_mega_sprite_scale * mega_scale_factor

	var col = get_node_or_null("CollisionShape2D")
	if col and col.shape:
		col.shape = col.shape.duplicate()
		col.shape.size *= mega_scale_factor

	fire_timer.wait_time = 0.32  # dispara un poco más lento mientras es gigante

	mega_state_changed.emit(true)
	print("Jugador %d se agrandó y activó el arma del jefe" % player_id)

func _end_mega():
	is_mega_active = false

	sprite.scale = pre_mega_sprite_scale
	var col = get_node_or_null("CollisionShape2D")
	if col and col.shape:
		col.shape = col.shape.duplicate()
		col.shape.size /= mega_scale_factor

	fire_timer.wait_time = 0.2

	mega_state_changed.emit(false)
	print("Jugador %d volvió a su tamaño normal" % player_id)

func shoot():
	if is_mega_active:
		_shoot_mega()
	else:
		match current_weapon:
			0:
				_shoot_ball(1)
			1:
				_shoot_ball(2)
			2:
				_shoot_ball(3)
			3:
				_shoot_homing_missile()
			4:
				_shoot_ball_spread()
			5:
				pass  # El láser se maneja en _handle_shooting

	fire_timer.start()

func _shoot_ball(count: int):
	# Dispara 'count' bolas en formación
	# El nivel aumenta el daño: nivel 1 = 2 daño, nivel 2 = 3 daño, nivel 3 = 4 daño, etc.
	var base_damage = 2
	var damage = base_damage + (current_weapon_level - 1)
	
	if count == 1:
		# Una sola bola (centro)
		var ball = Area2D.new()
		ball.set_script(load("res://scripts/ball_projectile.gd"))
		ball.direction = Vector2.UP
		ball.owner_id = player_id
		if "damage" in ball:
			ball.damage = damage
		ball.position = position + Vector2(0, -20)
		get_parent().add_child(ball)
	elif count == 2:
		# Dos bolas (izquierda y derecha)
		var spread = 20
		for i in range(2):
			var offset = spread * (i - 0.5)
			var ball = Area2D.new()
			ball.set_script(load("res://scripts/ball_projectile.gd"))
			ball.direction = Vector2.UP
			ball.owner_id = player_id
			if "damage" in ball:
				ball.damage = damage
			ball.position = position + Vector2(offset, -20)
			get_parent().add_child(ball)
	else:
		# Tres o más bolas en abanico
		var spread = deg_to_rad(45)
		var base_angle = -PI / 2
		for i in range(count):
			var t = float(i) / float(count - 1) if count > 1 else 0.5
			var angle = base_angle - spread / 2 + spread * t
			var dir = Vector2(cos(angle), sin(angle))
			var ball = Area2D.new()
			ball.set_script(load("res://scripts/ball_projectile.gd"))
			ball.direction = dir
			ball.owner_id = player_id
			if "damage" in ball:
				ball.damage = damage
			ball.position = position + dir * 20
			get_parent().add_child(ball)

func _shoot_ball_spread():
	# Abanico de bolas - el nivel aumenta la cantidad de bolas
	var base_count = 7
	var count = base_count + (current_weapon_level - 1) * 2  # +2 bolas por nivel
	var spread = deg_to_rad(75)
	var base_angle = -PI / 2
	
	var base_damage = 2
	var damage = base_damage + (current_weapon_level - 1)
	
	for i in range(count):
		var t = float(i) / float(count - 1)
		var angle = base_angle - spread / 2 + spread * t
		var dir = Vector2(cos(angle), sin(angle))
		var ball = Area2D.new()
		ball.set_script(load("res://scripts/ball_projectile.gd"))
		ball.direction = dir
		ball.owner_id = player_id
		if "damage" in ball:
			ball.damage = damage
		ball.position = position + dir * 22
		get_parent().add_child(ball)

func _shoot_mega():
	# Alterna entre una ráfaga en abanico (como el jefe) y un misil teledirigido.
	mega_fire_toggle = not mega_fire_toggle
	if mega_fire_toggle:
		_shoot_mega_spread()
	else:
		_shoot_homing_missile()

func _shoot_mega_spread():
	var base_angle = -PI / 2  # hacia arriba
	var spread = deg_to_rad(55)
	var count = 5
	for i in range(count):
		var t = float(i) / float(count - 1) if count > 1 else 0.5
		var angle = base_angle - spread / 2 + spread * t
		var dir = Vector2(cos(angle), sin(angle))
		var bullet = _make_bullet(4)
		bullet.position = position + dir * 35
		if "direction" in bullet:
			bullet.direction = dir
		get_parent().add_child(bullet)

func _shoot_homing_missile():
	# Dispara misiles teledirigidos - el nivel aumenta la cantidad
	if not missile_scene:
		return
	
	var count = 1 + (current_weapon_level - 1)  # +1 misil por nivel
	
	for i in range(count):
		var missile = missile_scene.instantiate()
		missile.position = position + Vector2((i - count/2) * 20, -30)
		if "owner_id" in missile:
			missile.owner_id = player_id
		if "direction" in missile:
			missile.direction = Vector2.UP
		get_parent().add_child(missile)

func _make_bullet(damage: int) -> Node:
	var bullet = projectile_scene.instantiate()
	if "damage" in bullet:
		bullet.damage = damage
	if "owner_id" in bullet:
		bullet.owner_id = player_id
	return bullet



func fire_bomb():
	if not bomb_ready or not bomb_scene:
		return

	bomb_ready = false
	bomb_charge = 0.0
	bomb_charge_changed.emit(0)

	var bomb = bomb_scene.instantiate()
	bomb.position = position + Vector2(0, -30)
	if "owner_id" in bomb:
		bomb.owner_id = player_id
	get_parent().add_child(bomb)
	print("Jugador %d lanzó una bomba" % player_id)

func take_damage(amount):
	if is_invincible or is_mega_active:
		return

	health -= amount
	health_changed.emit(health)

	if health <= 0:
		lose_life()
	else:
		start_invincibility(1.0)

func lose_life():
	_stop_laser()
	if is_mega_active:
		_end_mega()

	lives -= 1
	lives_changed.emit(lives)

	if lives <= 0:
		player_died.emit()
		queue_free()
	else:
		health = max_health
		health_changed.emit(health)
		reset_position()
		start_invincibility(2.0)

func start_invincibility(duration):
	is_invincible = true
	var tween = create_tween()
	for i in range(int(duration * 5)):
		tween.tween_property(sprite, "modulate:a", 0.2, 0.1)
		tween.tween_property(sprite, "modulate:a", 1.0, 0.1)

	await tween.finished
	is_invincible = false

func upgrade_weapon(weapon_type: int):
	# Acumula el nivel de la arma
	if weapon_type >= 0 and weapon_type < weapon_levels.size():
		weapon_levels[weapon_type] += 1
		current_weapon_level = weapon_levels[weapon_type]
		
		# Si es la primera vez que se obtiene esta arma, la selecciona
		if weapon_levels[weapon_type] == 1:
			change_weapon(weapon_type)
		else:
			# Si ya la teníamos, actualizamos el nivel
			if current_weapon == weapon_type:
				current_weapon_level = weapon_levels[weapon_type]
				if not is_mega_active:
					fire_timer.wait_time = weapon_fire_rates[weapon_type]
				weapon_changed.emit(current_weapon)
			
		print("Jugador %d - %s nivel %d" % [player_id, weapon_names[weapon_type], weapon_levels[weapon_type]])

func change_weapon(weapon_type: int):
	if weapon_type >= 0 and weapon_type < weapon_names.size():
		if weapon_type != 5:
			_stop_laser()
		current_weapon = weapon_type
		current_weapon_level = weapon_levels[weapon_type]
		if not is_mega_active:
			fire_timer.wait_time = weapon_fire_rates[weapon_type]
		weapon_changed.emit(current_weapon)
		print("Jugador %d - Arma: %s (nivel %d)" % [player_id, weapon_names[current_weapon], current_weapon_level])

func restore_health(amount):
	health = min(max_health, health + amount)
	health_changed.emit(health)
	print("Jugador %d recuperó energía (+%d)" % [player_id, amount])

func _on_area_entered(area):
	if area.is_in_group("powerups"):
		if area.has_method("apply_effect"):
			area.apply_effect(self)

	if area.is_in_group("enemies"):
		take_damage(30)
		if area.has_method("take_damage"):
			area.take_damage(100, player_id)
