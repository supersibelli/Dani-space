extends Node2D

@export var enemy_scene : PackedScene
@export var powerup_scene : PackedScene
@onready var spawn_timer = $SpawnTimer
@onready var score_label = $CanvasLayer/HUD/ScoreLabel
@onready var player = $Player

var score = 0
var enemies_to_spawn_per_wave = 10
var enemies_spawned = 0
var enemies_remaining = 0
var wave_number = 1
var speed_multiplier = 1.0
var total_enemies_destroyed = 0
var game_over = false

# HUD Elements
var lives_label : Label
var weapon_label : Label
var wave_label : Label
var game_over_label : Label

func _ready():
	randomize()
	spawn_timer.stop()
	
	# Conectar señales del jugador
	if player:
		player.lives_changed.connect(_on_lives_changed)
		player.player_died.connect(_on_player_died)
		player.weapon_changed.connect(_on_weapon_changed)
	
	# Crear HUD
	_create_hud()
	start_wave()
	
	print("🎮 JUEGO INICIADO")
	print("═" * 50)

func _create_hud():
	var hud_container = $CanvasLayer/HUD
	
	# Lives Label
	lives_label = Label.new()
	lives_label.text = "❤ VIDAS: 3"
	lives_label.position = Vector2(15, 15)
	lives_label.add_theme_font_size_override("font_size", 22)
	lives_label.add_theme_color_override("font_color", Color.RED)
	hud_container.add_child(lives_label)
	
	# Weapon Label
	weapon_label = Label.new()
	weapon_label.text = "🔫 ARMA: NORMAL"
	weapon_label.position = Vector2(15, 50)
	weapon_label.add_theme_font_size_override("font_size", 18)
	weapon_label.add_theme_color_override("font_color", Color.YELLOW)
	hud_container.add_child(weapon_label)
	
	# Wave Label
	wave_label = Label.new()
	wave_label.text = "🌊 ONDA: 1"
	wave_label.position = Vector2(15, 85)
	wave_label.add_theme_font_size_override("font_size", 16)
	wave_label.add_theme_color_override("font_color", Color.CYAN)
	hud_container.add_child(wave_label)
	
	# Game Over Label (oculto por ahora)
	game_over_label = Label.new()
	game_over_label.text = "GAME OVER"
	game_over_label.position = Vector2(get_viewport_rect().size.x / 2 - 200, get_viewport_rect().size.y / 2 - 100)
	game_over_label.add_theme_font_size_override("font_size", 100)
	game_over_label.add_theme_color_override("font_color", Color.RED)
	game_over_label.visible = false
	hud_container.add_child(game_over_label)

func start_wave():
	enemies_spawned = 0
	enemies_remaining = 0
	if wave_label:
		wave_label.text = "🌊 ONDA: %d" % wave_number
	spawn_next_enemy()

func spawn_next_enemy():
	if enemies_spawned < enemies_to_spawn_per_wave:
		spawn_enemy()
		enemies_spawned += 1
		enemies_remaining += 1
		spawn_timer.start()

func _on_spawn_timer_timeout():
	spawn_timer.stop()
	if not game_over:
		spawn_next_enemy()

func spawn_enemy():
	var enemy = enemy_scene.instantiate()
	enemy.speed *= speed_multiplier
	
	var screensize = get_viewport_rect().size
	enemy.position = Vector2(randf_range(20, screensize.x - 20), -50)
	enemy.destroyed.connect(_on_enemy_destroyed)
	add_child(enemy)

func _on_enemy_destroyed(points):
	score += points
	if score_label:
		score_label.text = "SCORE: %d" % score
	
	enemies_remaining -= 1
	total_enemies_destroyed += 1
	
	# Spawnear powerup (30% de chance)
	if randf() < 0.3 and powerup_scene:
		_spawn_powerup()
	
	# Aumentar velocidad cada 10 enemigos destruidos
	if total_enemies_destroyed % 10 == 0:
		speed_multiplier += 0.2
		print("⚡ ¡10 enemigos destruidos! Velocidad: x%.1f" % speed_multiplier)
	
	# Spawn next enemy si no hemos alcanzado el límite de esta wave
	if enemies_spawned < enemies_to_spawn_per_wave:
		spawn_next_enemy()
	# Check if wave is finished
	elif enemies_remaining <= 0:
		# Next wave
		wave_number += 1
		print("━" * 50)
		print("✓ Onda %d completada. Iniciando onda %d..." % [wave_number - 1, wave_number])
		print("━" * 50)
		start_wave()

func _spawn_powerup():
	if not player or not is_instance_valid(player):
		return
	
	var powerup = powerup_scene.instantiate()
	
	# Seleccionar arma aleatoria (0-4)
	var random_weapon = randi() % 5
	powerup.weapon_type = random_weapon
	
	# Posición en medio de la pantalla
	var screensize = get_viewport_rect().size
	powerup.position = Vector2(randf_range(80, screensize.x - 80), randf_range(100, screensize.y - 150))
	
	add_child(powerup)

func _on_lives_changed(new_lives):
	if lives_label:
		lives_label.text = "❤ VIDAS: %d" % new_lives
		print("❤ Vidas restantes: %d" % new_lives)

func _on_weapon_changed(weapon_type):
	var weapon_names = ["NORMAL", "DOBLE", "TRIPLE", "LÁSER", "DISPERSIÓN"]
	if weapon_label and weapon_type < weapon_names.size():
		weapon_label.text = "🔫 ARMA: %s" % weapon_names[weapon_type]

func _on_player_died():
	game_over = true
	if game_over_label:
		game_over_label.visible = true
	
	spawn_timer.stop()
	
	print("")
	print("╔" + "═" * 48 + "╗")
	print("║ GAME OVER".ljust(49) + "║")
	print("║" + "═" * 48 + "║")
	print("║ Score final: %d".ljust(49) % score + "║")
	print("║ Enemigos destruidos: %d".ljust(49) % total_enemies_destroyed + "║")
	print("║ Ondas completadas: %d".ljust(49) % (wave_number - 1) + "║")
	print("║" + "═" * 48 + "║")
	print("║ Presiona R para reiniciar".ljust(49) + "║")
	print("╚" + "═" * 48 + "╝")
	
	await get_tree().create_timer(2.0).timeout
	_show_game_over_screen()

func _show_game_over_screen():
	var hud_container = $CanvasLayer/HUD
	var screensize = get_viewport_rect().size
	
	# Panel de fondo semi-transparente
	var panel = ColorRect.new()
	panel.color = Color(0, 0, 0, 0.85)
	panel.size = screensize
	hud_container.add_child(panel)
	
	# Información final
	var final_info = Label.new()
	final_info.text = "SCORE: %d\nENEMIGOS: %d\nONDAS: %d\n\n⌨ Presiona R para reiniciar" % [score, total_enemies_destroyed, wave_number - 1]
	final_info.position = Vector2(screensize.x / 2 - 180, screensize.y / 2 - 30)
	final_info.add_theme_font_size_override("font_size", 32)
	final_info.add_theme_color_override("font_color", Color.WHITE)
	hud_container.add_child(final_info)

func _process(delta):
	# Detectar R en cualquier momento
	if game_over and Input.is_key_pressed(KEY_R):
		print("\n🔄 Reiniciando juego...\n")
		get_tree().reload_current_scene()
