extends Node2D

@export var enemy_scene : PackedScene
@export var player_scene : PackedScene       # Nave del jugador 1
@export var player2_scene : PackedScene      # Nave del jugador 2 (si está vacía, usa player_scene)
@export var boss_scene : PackedScene         # Jefe que aparece al terminar la primera tanda
@onready var spawn_timer = $SpawnTimer

var score = 0
var base_enemies_per_wave = 10   # cantidad de naves por tanda con 1 jugador
var enemies_to_spawn_per_wave = 10
var enemies_spawned = 0
var enemies_remaining = 0
var wave_number = 1
var speed_multiplier = 1.0
var total_enemies_destroyed = 0
var game_over = false

# ---- Jefe (boss) ----
var kills_since_last_boss = 0   # naves normales destruidas desde el último jefe (o desde el inicio)
var kills_per_boss = 20         # el jefe aparece cada 20 naves destruidas
var boss_pending = false        # se puso true al llegar a 20; se dispara al terminar la tanda actual
var in_boss_wave = false
var boss_ref = null
var boss_hud_container : Control
var boss_health_bar_bg : ColorRect
var boss_health_bar_fill : ColorRect
var boss_name_label : Label

const WEAPON_NAMES = ["UN DISPARO", "DOBLE DISPARO", "TRIPLE ABANICO", "AMETRALLADORA", "ABANICO DE BOLAS", "RAYO LÁSER"]

var num_players = 1
var chosen_weapons = [1, 1]  # todos arrancan con DOBLE DISPARO
var players = []
var players_alive = 0
var player_scores = []  # puntaje individual por jugador, para saber quién mata más

# ---- HUD ----
var canvas_layer : CanvasLayer
var hud_container : Control
var score_label : Label
var wave_label : Label
var player_stat_labels = []  # [{lives, weapon, bomb}, ...] por jugador

# ---- Pantallas de flujo ----
var setup_container : Control
var game_over_container : Control

# ---- Ranking ----
const SAVE_PATH = "user://highscores.save"
const MAX_SCORES = 10
var high_scores = []  # [{"name": "AAA", "score": 0}, ...]

func _ready():
	randomize()
	spawn_timer.stop()
	_load_high_scores()
	_setup_background()

	canvas_layer = get_tree().current_scene.get_node_or_null("CanvasLayer")
	if not canvas_layer:
		canvas_layer = CanvasLayer.new()
		add_child(canvas_layer)

	var old_hud = canvas_layer.get_node_or_null("HUD")
	if old_hud:
		old_hud.queue_free()

	hud_container = Control.new()
	hud_container.name = "HUD"
	hud_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas_layer.add_child(hud_container)

	_show_title_screen()

func _process(delta):
	if game_over:
		if Input.is_key_pressed(KEY_R):
			get_tree().reload_current_scene()

func _setup_background():
	var bg = preload("res://scenes/planet_background.tscn").instantiate()
	add_child(bg)
	move_child(bg, 0)

# ================= SETUP: elegir modo y armas =================

func _clear_setup():
	if setup_container and is_instance_valid(setup_container):
		setup_container.queue_free()
	setup_container = Control.new()
	setup_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_container.add_child(setup_container)

func _make_title(text: String, y: float) -> Label:
	var screensize = get_viewport_rect().size
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.position = Vector2(screensize.x / 2 - 260, y)
	label.size = Vector2(520, 50)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func _make_button(text: String, y: float, callback: Callable) -> Button:
	var screensize = get_viewport_rect().size
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(420, 60)
	btn.position = Vector2(screensize.x / 2 - 210, y)
	btn.add_theme_font_size_override("font_size", 20)
	btn.pressed.connect(callback)
	return btn

func _show_title_screen():
	_clear_setup()
	var screensize = get_viewport_rect().size

	var title = _make_title("DANI SPACE", screensize.y / 2 - 170)
	title.add_theme_font_size_override("font_size", 60)
	title.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0))
	setup_container.add_child(title)

	var subtitle = _make_title("una odisea espacial", screensize.y / 2 - 105)
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.7, 0.9))
	setup_container.add_child(subtitle)

	setup_container.add_child(_make_button("JUGAR", screensize.y / 2 - 10, _show_mode_select))

	var hint = _make_title("Disparale a todo lo que se mueva", screensize.y / 2 + 90)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	setup_container.add_child(hint)

	# Leve pulso en el título para que la pantalla no se sienta estática
	var tween = create_tween().set_loops()
	tween.tween_property(title, "modulate:a", 0.55, 1.1)
	tween.tween_property(title, "modulate:a", 1.0, 1.1)

func _show_mode_select():
	_clear_setup()
	setup_container.add_child(_make_title("DANI SPACE", 90))
	setup_container.add_child(_make_title("¿Cuántos jugadores?", 160))
	setup_container.add_child(_make_button("1 JUGADOR", 230, _on_mode_selected.bind(1)))
	setup_container.add_child(_make_button("2 JUGADORES (Teclado + Mouse)", 310, _on_mode_selected.bind(2)))

func _on_mode_selected(n: int):
	num_players = n
	chosen_weapons = [1, 1]
	_show_controls_intro()

func _show_controls_intro():
	_clear_setup()
	setup_container.add_child(_make_title("¡LISTO PARA VOLAR!", 80))

	var y = 150
	if num_players == 1:
		setup_container.add_child(_make_title("Flechas/WASD o mouse: mover", y))
		y += 40
		setup_container.add_child(_make_title("Espacio o click: disparar", y))
		y += 40
		setup_container.add_child(_make_title("Coma o click derecho: bomba", y))
		y += 40
		setup_container.add_child(_make_title("B o click central: modo GIGANTE", y))
		y += 50
	else:
		var hint1 = _make_title("P1 (teclado): flechas/WASD mover — espacio dispara — coma bomba — B gigante", y)
		hint1.add_theme_font_size_override("font_size", 15)
		hint1.add_theme_color_override("font_color", Color.CYAN)
		setup_container.add_child(hint1)
		y += 40

		var hint2 = _make_title("P2 (mouse): mover con el mouse — click izq. dispara — click der. bomba — click central gigante", y)
		hint2.add_theme_font_size_override("font_size", 15)
		hint2.add_theme_color_override("font_color", Color.CYAN)
		setup_container.add_child(hint2)
		y += 50

	var info = _make_title("Arrancás con DOBLE DISPARO. Matá naves para que caigan armas mejores y energía.", y)
	info.add_theme_font_size_override("font_size", 15)
	info.add_theme_color_override("font_color", Color.YELLOW)
	setup_container.add_child(info)
	y += 60

	setup_container.add_child(_make_button("¡EMPEZAR!", y, _start_game))

# ================= INICIO DE PARTIDA =================

func _start_game():
	if setup_container and is_instance_valid(setup_container):
		setup_container.queue_free()

	# Con 2 jugadores aparece el doble de naves enemigas por tanda que con 1.
	enemies_to_spawn_per_wave = base_enemies_per_wave * num_players

	# El cursor no debe verse dentro de la pantalla mientras se juega,
	# sin importar si se controla con teclado o mouse.
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

	_spawn_players()
	_create_gameplay_hud()
	_play_launch_sequence()

func _play_launch_sequence():
	for p in players:
		if is_instance_valid(p):
			p.start_launch_animation()

	var screensize = get_viewport_rect().size
	var launch_label = _make_title("🚀 DESPEGANDO...", screensize.y / 2 - 25)
	launch_label.add_theme_font_size_override("font_size", 30)
	launch_label.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
	hud_container.add_child(launch_label)

	await get_tree().create_timer(1.7).timeout

	var tween = create_tween()
	tween.tween_property(launch_label, "modulate:a", 0.0, 0.4)
	await tween.finished
	launch_label.queue_free()

	start_wave()

func _spawn_players():
	players.clear()
	players_alive = 0
	player_scores.clear()
	for i in range(num_players):
		player_scores.append(0)

	for i in range(num_players):
		# El jugador 1 usa siempre player_scene. El jugador 2 usa player2_scene
		# (una nave distinta) si está asignada; si no, cae de vuelta a player_scene.
		var scene_to_use = player_scene
		if i == 1 and player2_scene:
			scene_to_use = player2_scene

		var p = scene_to_use.instantiate()
		p.name = "Player%d" % (i + 1)
		p.player_id = i + 1

		if num_players == 1:
			p.control_scheme = "both"
		else:
			p.control_scheme = "keyboard" if i == 0 else "mouse"

		add_child(p)
		p.change_weapon(chosen_weapons[i])

		p.lives_changed.connect(_on_lives_changed.bind(i))
		p.player_died.connect(_on_player_died.bind(i))
		p.weapon_changed.connect(_on_weapon_changed.bind(i))
		p.bomb_charge_changed.connect(_on_bomb_charge_changed.bind(i))
		p.mega_charge_changed.connect(_on_mega_charge_changed.bind(i))
		p.mega_state_changed.connect(_on_mega_state_changed.bind(i))

		players.append(p)
		players_alive += 1

# ================= HUD DE JUEGO =================

func _create_gameplay_hud():
	player_stat_labels.clear()
	var screensize = get_viewport_rect().size

	for i in range(num_players):
		var base_y = 15 + i * 160
		var prefix = "" if num_players == 1 else "P%d " % (i + 1)

		var lives_label = Label.new()
		lives_label.text = "%s❤ VIDAS: 3" % prefix
		lives_label.position = Vector2(15, base_y)
		lives_label.add_theme_font_size_override("font_size", 20)
		lives_label.add_theme_color_override("font_color", Color.RED)
		hud_container.add_child(lives_label)

		var weapon_label = Label.new()
		weapon_label.text = "🔫 ARMA: %s" % WEAPON_NAMES[chosen_weapons[i]]
		weapon_label.position = Vector2(15, base_y + 30)
		weapon_label.add_theme_font_size_override("font_size", 16)
		weapon_label.add_theme_color_override("font_color", Color.YELLOW)
		hud_container.add_child(weapon_label)

		var bomb_label = Label.new()
		bomb_label.text = "💣 BOMBA: LISTA"
		bomb_label.position = Vector2(15, base_y + 55)
		bomb_label.add_theme_font_size_override("font_size", 16)
		bomb_label.add_theme_color_override("font_color", Color.ORANGE)
		hud_container.add_child(bomb_label)

		var points_label = Label.new()
		points_label.text = "⭐ PTS: 0"
		points_label.position = Vector2(15, base_y + 105)
		points_label.add_theme_font_size_override("font_size", 16)
		points_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
		hud_container.add_child(points_label)

		var mega_label = Label.new()
		mega_label.text = "🚀 GIGANTE: 0%"
		mega_label.position = Vector2(15, base_y + 80)
		mega_label.add_theme_font_size_override("font_size", 16)
		mega_label.add_theme_color_override("font_color", Color.GRAY)
		hud_container.add_child(mega_label)

		player_stat_labels.append({"lives": lives_label, "weapon": weapon_label, "bomb": bomb_label, "points": points_label, "mega": mega_label})

	wave_label = Label.new()
	wave_label.text = "🌊 ONDA: 1"
	wave_label.position = Vector2(15, screensize.y - 40)
	wave_label.add_theme_font_size_override("font_size", 14)
	wave_label.add_theme_color_override("font_color", Color.CYAN)
	hud_container.add_child(wave_label)

	score_label = Label.new()
	score_label.text = "SCORE: 0"
	score_label.position = Vector2(screensize.x - 250, 15)
	score_label.add_theme_font_size_override("font_size", 20)
	score_label.add_theme_color_override("font_color", Color.WHITE)
	hud_container.add_child(score_label)

# ================= OLEADAS Y ENEMIGOS =================

func start_wave():
	in_boss_wave = false
	_hide_boss_hud()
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
	spawn_next_enemy()

func spawn_enemy():
	var enemy = enemy_scene.instantiate()

	# Variedad de tamaños: la mayoría medianas, algunas chicas y algunas grandes.
	# Ninguna se acerca al tamaño del jefe.
	var roll = randf()
	if roll < 0.30:
		enemy.size_tier = 0
	elif roll < 0.75:
		enemy.size_tier = 1
	else:
		enemy.size_tier = 2

	enemy.speed *= speed_multiplier

	var screensize = get_viewport_rect().size
	enemy.position = Vector2(randf_range(20, screensize.x - 20), -50)
	enemy.destroyed.connect(_on_enemy_destroyed)
	add_child(enemy)

func _on_enemy_destroyed(points, _death_position = Vector2.ZERO, killer_id: int = 0):
	_add_score(points, killer_id)
	total_enemies_destroyed += 1

	_maybe_drop_powerup(_death_position)

	if not in_boss_wave:
		# Las naves que aparecen mientras el jefe está vivo NO suman para el
		# conteo del próximo jefe; solo cuentan las de la tanda "normal".
		kills_since_last_boss += 1
		if kills_since_last_boss > 0 and kills_since_last_boss % kills_per_boss == 0:
			speed_multiplier += 0.15
			print("¡%d naves destruidas! Las nuevas naves son un poco más rápidas (x%.2f)" % [kills_since_last_boss, speed_multiplier])
			boss_pending = true

	if in_boss_wave:
		# El jefe mismo es lo único que termina esta fase al morir.
		return

	enemies_remaining -= 1

	if enemies_spawned < enemies_to_spawn_per_wave:
		spawn_next_enemy()
	elif enemies_remaining <= 0:
		_advance_wave()

func _advance_wave():
	wave_number += 1

	if boss_pending:
		boss_pending = false
		start_boss_wave()
	else:
		print("Wave %d terminada. Iniciando wave %d..." % [wave_number - 1, wave_number])
		start_wave()

# ================= JEFE (BOSS) =================

func start_boss_wave():
	if not boss_scene:
		print("⚠ No hay boss_scene asignada en World, se omite la oleada de jefe.")
		start_wave()
		return

	in_boss_wave = true
	enemies_spawned = enemies_to_spawn_per_wave
	enemies_remaining = 0

	if wave_label:
		wave_label.text = "⚠ JEFE - ONDA %d" % wave_number

	var boss = boss_scene.instantiate()
	var screensize = get_viewport_rect().size
	boss.position = Vector2(screensize.x / 2, -120)
	boss.speed *= speed_multiplier
	boss.destroyed.connect(_on_boss_destroyed)
	boss.spawn_minion.connect(_on_boss_spawn_minion)
	boss.boss_health_changed.connect(_on_boss_health_changed)
	add_child(boss)
	boss_ref = boss

	_show_boss_hud()
	print("¡Apareció el JEFE en la onda %d!" % wave_number)

func _on_boss_spawn_minion():
	# El jefe suelta naves normales continuamente mientras sigue vivo.
	spawn_enemy()

func _on_boss_health_changed(current_health, max_health):
	if boss_health_bar_fill and max_health > 0:
		var pct = clamp(float(current_health) / float(max_health), 0.0, 1.0)
		boss_health_bar_fill.size.x = 400 * pct

func _on_boss_destroyed(points, _death_position = Vector2.ZERO, killer_id: int = 0):
	_add_score(points, killer_id)
	boss_ref = null
	in_boss_wave = false
	kills_since_last_boss = 0
	_hide_boss_hud()
	print("¡Jefe derrotado!")

	# El jefe siempre deja recompensa: un arma poderosa y energía.
	_spawn_weapon_powerup(_death_position + Vector2(-30, 0), [3, 4, 5])
	_spawn_health_powerup(_death_position + Vector2(30, 0))

	wave_number += 1
	start_wave()

func _show_boss_hud():
	_hide_boss_hud()

	var screensize = get_viewport_rect().size
	boss_hud_container = Control.new()
	boss_hud_container.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_container.add_child(boss_hud_container)

	boss_name_label = Label.new()
	boss_name_label.text = "⚠ JEFE ⚠"
	boss_name_label.add_theme_font_size_override("font_size", 22)
	boss_name_label.add_theme_color_override("font_color", Color.MAGENTA)
	boss_name_label.position = Vector2(screensize.x / 2 - 200, 60)
	boss_name_label.size = Vector2(400, 30)
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_hud_container.add_child(boss_name_label)

	boss_health_bar_bg = ColorRect.new()
	boss_health_bar_bg.size = Vector2(400, 20)
	boss_health_bar_bg.position = Vector2(screensize.x / 2 - 200, 90)
	boss_health_bar_bg.color = Color.BLACK
	boss_hud_container.add_child(boss_health_bar_bg)

	boss_health_bar_fill = ColorRect.new()
	boss_health_bar_fill.size = Vector2(400, 20)
	boss_health_bar_fill.position = Vector2(screensize.x / 2 - 200, 90)
	boss_health_bar_fill.color = Color(0.85, 0.1, 0.9)
	boss_hud_container.add_child(boss_health_bar_fill)

func _hide_boss_hud():
	if boss_hud_container and is_instance_valid(boss_hud_container):
		boss_hud_container.queue_free()
	boss_hud_container = null

# ================= POWERUPS =================

const WEAPON_POWERUP_CHANCE = 0.30
const HEALTH_POWERUP_CHANCE = 0.14

func _maybe_drop_powerup(pos: Vector2):
	var roll = randf()
	if roll < WEAPON_POWERUP_CHANCE:
		_spawn_weapon_powerup(pos)
	elif roll < WEAPON_POWERUP_CHANCE + HEALTH_POWERUP_CHANCE:
		_spawn_health_powerup(pos)

func _spawn_weapon_powerup(pos: Vector2, forced_pool: Array = []):
	var p = Area2D.new()
	p.set_script(load("res://scripts/powerup.gd"))
	# Preferimos que caigan las armas nuevas y más poderosas antes que las básicas.
	var pool = forced_pool if forced_pool.size() > 0 else [1, 2, 3, 3, 4, 4, 5, 5]
	p.weapon_type = pool[randi() % pool.size()]
	p.position = pos
	add_child(p)

func _spawn_health_powerup(pos: Vector2):
	var p = Area2D.new()
	p.set_script(load("res://scripts/health_powerup.gd"))
	p.position = pos
	add_child(p)

# ================= PUNTAJE =================

func _add_score(points: int, shooter_id: int):
	score += points
	if score_label:
		score_label.text = "SCORE: %d" % score

	if shooter_id >= 1 and shooter_id <= player_scores.size():
		player_scores[shooter_id - 1] += points
		_update_player_score_label(shooter_id - 1)

func _update_player_score_label(player_index: int):
	if player_index < 0 or player_index >= player_stat_labels.size():
		return
	var stats = player_stat_labels[player_index]
	if stats.has("points"):
		stats["points"].text = "⭐ PTS: %d" % player_scores[player_index]

# ================= SEÑALES DE JUGADORES =================

func _on_lives_changed(new_lives, player_index):
	var stats = player_stat_labels[player_index]
	var prefix = "" if num_players == 1 else "P%d " % (player_index + 1)
	stats["lives"].text = "%s❤ VIDAS: %d" % [prefix, new_lives]

func _on_weapon_changed(weapon_type, player_index):
	var stats = player_stat_labels[player_index]
	if weapon_type < WEAPON_NAMES.size():
		stats["weapon"].text = "🔫 ARMA: %s" % WEAPON_NAMES[weapon_type]

func _on_bomb_charge_changed(percent, player_index):
	var stats = player_stat_labels[player_index]
	if percent >= 100:
		stats["bomb"].text = "💣 BOMBA: LISTA"
		stats["bomb"].add_theme_color_override("font_color", Color.ORANGE)
	else:
		stats["bomb"].text = "💣 BOMBA: %d%%" % percent
		stats["bomb"].add_theme_color_override("font_color", Color.GRAY)

func _on_mega_charge_changed(percent, player_index):
	var stats = player_stat_labels[player_index]
	if percent >= 100:
		stats["mega"].text = "🚀 GIGANTE: LISTA (B)"
		stats["mega"].add_theme_color_override("font_color", Color.MAGENTA)
	else:
		stats["mega"].text = "🚀 GIGANTE: %d%%" % percent
		stats["mega"].add_theme_color_override("font_color", Color.GRAY)

func _on_mega_state_changed(is_active, player_index):
	var stats = player_stat_labels[player_index]
	if is_active:
		stats["mega"].text = "🚀 GIGANTE: ¡ACTIVO!"
		stats["mega"].add_theme_color_override("font_color", Color(0.7, 0.2, 1.0))
	else:
		stats["mega"].text = "🚀 GIGANTE: 0%"
		stats["mega"].add_theme_color_override("font_color", Color.GRAY)

func _on_player_died(player_index):
	players_alive -= 1
	print("Jugador %d eliminado" % (player_index + 1))
	if players_alive <= 0:
		_trigger_game_over()

# ================= GAME OVER Y RANKING =================

func _trigger_game_over():
	game_over = true
	spawn_timer.stop()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	print("===== GAME OVER =====")
	print("Score final: %d" % score)

	await get_tree().create_timer(1.5).timeout

	if _is_high_score(score):
		_show_name_entry()
	else:
		_show_final_screen()

func _is_high_score(final_score: int) -> bool:
	if final_score <= 0:
		return false
	if high_scores.size() < MAX_SCORES:
		return true
	return final_score > high_scores[high_scores.size() - 1]["score"]

func _show_name_entry():
	var screensize = get_viewport_rect().size

	game_over_container = Control.new()
	game_over_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_container.add_child(game_over_container)

	var panel = ColorRect.new()
	panel.color = Color(0, 0, 0, 0.85)
	panel.size = screensize
	game_over_container.add_child(panel)

	var title = _make_title("¡RÉCORD NUEVO!", screensize.y / 2 - 160)
	title.add_theme_color_override("font_color", Color.YELLOW)
	game_over_container.add_child(title)

	var score_txt = _make_title("SCORE: %d" % score, screensize.y / 2 - 110)
	game_over_container.add_child(score_txt)

	var hint = _make_title("Escribí tus iniciales (3 letras) y presioná ENTER", screensize.y / 2 - 60)
	hint.add_theme_font_size_override("font_size", 16)
	game_over_container.add_child(hint)

	var line_edit = LineEdit.new()
	line_edit.max_length = 3
	line_edit.position = Vector2(screensize.x / 2 - 80, screensize.y / 2)
	line_edit.custom_minimum_size = Vector2(160, 50)
	line_edit.add_theme_font_size_override("font_size", 32)
	line_edit.placeholder_text = "AAA"
	game_over_container.add_child(line_edit)
	line_edit.grab_focus()

	line_edit.text_changed.connect(func(new_text):
		var upper = new_text.to_upper()
		if upper != new_text:
			line_edit.text = upper
			line_edit.caret_column = upper.length()
	)

	var confirm_btn = _make_button("CONFIRMAR", screensize.y / 2 + 70, func():
		var final_name = line_edit.text.strip_edges()
		if final_name == "":
			final_name = "AAA"
		_add_high_score(final_name, score)
		game_over_container.queue_free()
		_show_final_screen()
	)
	game_over_container.add_child(confirm_btn)

	line_edit.text_submitted.connect(func(_t):
		confirm_btn.pressed.emit()
	)

func _show_final_screen():
	var screensize = get_viewport_rect().size

	game_over_container = Control.new()
	game_over_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_container.add_child(game_over_container)

	var panel = ColorRect.new()
	panel.color = Color(0, 0, 0, 0.85)
	panel.size = screensize
	game_over_container.add_child(panel)

	var title = _make_title("GAME OVER", 50)
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color.RED)
	game_over_container.add_child(title)

	var info = _make_title("SCORE: %d   |   ONDAS: %d" % [score, wave_number - 1], 115)
	info.add_theme_font_size_override("font_size", 18)
	game_over_container.add_child(info)

	var rank_title_y = 160

	if num_players > 1:
		var best_index = 0
		for i in range(player_scores.size()):
			if player_scores[i] > player_scores[best_index]:
				best_index = i

		var comparison = ""
		for i in range(player_scores.size()):
			var tag = " 🏆" if player_scores[i] == player_scores[best_index] else ""
			comparison += "P%d: %d%s   " % [i + 1, player_scores[i], tag]

		var comparison_label = _make_title(comparison, 150)
		comparison_label.add_theme_font_size_override("font_size", 18)
		comparison_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
		game_over_container.add_child(comparison_label)
		rank_title_y = 195

	var rank_title = _make_title("TOP 10", rank_title_y)
	rank_title.add_theme_font_size_override("font_size", 22)
	rank_title.add_theme_color_override("font_color", Color.CYAN)
	game_over_container.add_child(rank_title)

	var y = rank_title_y + 40
	for i in range(high_scores.size()):
		var entry = high_scores[i]
		var row = Label.new()
		row.text = "%2d.  %s    %d" % [i + 1, entry["name"], entry["score"]]
		row.add_theme_font_size_override("font_size", 20)
		row.add_theme_color_override("font_color", Color.WHITE)
		row.position = Vector2(screensize.x / 2 - 120, y)
		game_over_container.add_child(row)
		y += 32

	var restart_hint = _make_title("Presioná R para reiniciar", screensize.y - 60)
	restart_hint.add_theme_font_size_override("font_size", 18)
	restart_hint.add_theme_color_override("font_color", Color.GREEN)
	game_over_container.add_child(restart_hint)

# ================= PERSISTENCIA DEL RANKING =================

func _load_high_scores():
	high_scores = []
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var content = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(content)
	if typeof(parsed) == TYPE_ARRAY:
		high_scores = parsed

func _save_high_scores():
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(high_scores))
		file.close()

func _add_high_score(player_name: String, final_score: int):
	high_scores.append({"name": player_name, "score": final_score})
	high_scores.sort_custom(func(a, b): return a["score"] > b["score"])
	if high_scores.size() > MAX_SCORES:
		high_scores.resize(MAX_SCORES)
	_save_high_scores()
