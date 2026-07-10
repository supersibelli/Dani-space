extends SceneTree

func _init():
	var dir = DirAccess.open("res://")
	if not dir.dir_exists("assets/sprites"):
		dir.make_dir_recursive("assets/sprites")
	
	generate_player_sprite()
	generate_enemy_scout_sprite()
	generate_enemy_fighter_sprite()
	generate_enemy_bomber_sprite()
	
	print("Assets generated successfully.")
	quit()

func generate_player_sprite():
	var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0)) # Transparent
	
	# Simple Delta Wing Shape
	for y in range(8, 28):
		var width = (y - 8)
		for x in range(16 - width, 16 + width):
			img.set_pixel(x, y, Color(0.2, 0.6, 1.0)) # Light Blue
	
	# Cockpit
	for y in range(12, 18):
		img.set_pixel(15, y, Color(1, 1, 1))
		img.set_pixel(16, y, Color(1, 1, 1))
		
	img.save_png("res://assets/sprites/player.png")

func generate_enemy_scout_sprite():
	var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	# Small diamond shape
	for i in range(8):
		for x in range(16 - i, 16 + i):
			img.set_pixel(x, 8 + i, Color(0.2, 1.0, 0.2)) # Green
			img.set_pixel(x, 24 - i, Color(0.2, 1.0, 0.2))
			
	img.save_png("res://assets/sprites/enemy_scout.png")

func generate_enemy_fighter_sprite():
	var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	# H-shape fighter
	for y in range(8, 24):
		img.set_pixel(8, y, Color(1.0, 0.2, 0.2)) # Red
		img.set_pixel(24, y, Color(1.0, 0.2, 0.2))
	for x in range(8, 25):
		img.set_pixel(x, 16, Color(1.0, 0.2, 0.2))
		
	img.save_png("res://assets/sprites/enemy_fighter.png")

func generate_enemy_bomber_sprite():
	var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	# Large chunky ship
	for y in range(6, 26):
		for x in range(6, 26):
			img.set_pixel(x, y, Color(0.6, 0.2, 1.0)) # Purple
			
	img.save_png("res://assets/sprites/enemy_bomber.png")
