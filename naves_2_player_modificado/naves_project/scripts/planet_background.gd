extends Node2D

# ============================================================================
# FONDO "SOBREVOLANDO UN PLANETA" (estilo Xenon)
# Genera por código una textura de terreno alienígena con cráteres y la hace
# scrollear sin parar hacia abajo, dando la sensación de que la nave vuela
# sobre la superficie de un planeta. No necesita ninguna imagen.
#
# Cada partida elige una paleta de colores al azar (rocoso, helado, tóxico,
# lava) para que los planetas no se vean siempre iguales.
#
# Si en algún momento preferís poner una imagen de fondo hecha por vos en vez
# de esto, lo más simple es borrar este nodo en world.gd (_setup_background)
# y poner ahí un Sprite2D/TextureRect con tu textura, animando su position.y
# de la misma forma que se hace en _process() acá abajo.
# ============================================================================

@export var scroll_speed = 45.0

var tex_height = 0.0
var layer_a: Sprite2D
var layer_b: Sprite2D
var stars_holder: Node2D

var palettes = [
	[Color(0.07, 0.04, 0.10), Color(0.14, 0.07, 0.15), Color(0.20, 0.13, 0.16), Color(0.28, 0.20, 0.18)],  # rocoso violeta (apagado)
	[Color(0.02, 0.05, 0.09), Color(0.04, 0.11, 0.17), Color(0.07, 0.17, 0.21), Color(0.14, 0.26, 0.29)],  # planeta helado (apagado)
	[Color(0.03, 0.07, 0.03), Color(0.06, 0.13, 0.05), Color(0.11, 0.19, 0.07), Color(0.19, 0.27, 0.11)],  # planeta tóxico (apagado)
	[Color(0.08, 0.02, 0.01), Color(0.16, 0.05, 0.02), Color(0.22, 0.09, 0.03), Color(0.30, 0.16, 0.05)],  # lava (apagado)
]


func _ready():
	z_index = -100
	randomize()

	var screensize = get_viewport_rect().size
	var palette = palettes[randi() % palettes.size()]
	var tex = _generate_planet_texture(160, 320, palette)

	var scale_factor = screensize.x / 160.0
	tex_height = 320.0 * scale_factor

	layer_a = Sprite2D.new()
	layer_a.texture = tex
	layer_a.centered = false
	layer_a.scale = Vector2(scale_factor, scale_factor)
	layer_a.position = Vector2(0, 0)
	add_child(layer_a)

	layer_b = Sprite2D.new()
	layer_b.texture = tex
	layer_b.centered = false
	layer_b.scale = Vector2(scale_factor, scale_factor)
	layer_b.position = Vector2(0, -tex_height)
	add_child(layer_b)

	var haze = ColorRect.new()
	haze.color = Color(0, 0, 0, 0.45)
	haze.size = screensize
	haze.position = Vector2.ZERO
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(haze)

	stars_holder = Node2D.new()
	add_child(stars_holder)
	_spawn_stars(screensize)


func _spawn_stars(screensize: Vector2):
	for i in range(45):
		var star = ColorRect.new()
		var s = randf_range(1.0, 2.5)
		star.size = Vector2(s, s)
		star.position = Vector2(randf_range(0, screensize.x), randf_range(0, screensize.y))
		star.color = Color(1, 1, 1, randf_range(0.25, 0.85))
		star.set_meta("speed", randf_range(25, 70))
		stars_holder.add_child(star)


func _process(delta):
	layer_a.position.y += scroll_speed * delta
	layer_b.position.y += scroll_speed * delta

	if layer_a.position.y >= tex_height:
		layer_a.position.y = layer_b.position.y - tex_height
	if layer_b.position.y >= tex_height:
		layer_b.position.y = layer_a.position.y - tex_height

	var screensize = get_viewport_rect().size
	for star in stars_holder.get_children():
		star.position.y += star.get_meta("speed") * delta
		if star.position.y > screensize.y:
			star.position.y = 0
			star.position.x = randf_range(0, screensize.x)


func _generate_planet_texture(width: int, height: int, palette: Array) -> ImageTexture:
	var img = Image.create_empty(width, height, false, Image.FORMAT_RGB8)

	var noise = FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = 0.02
	noise.fractal_octaves = 2

	var detail_noise = FastNoiseLite.new()
	detail_noise.seed = randi() + 1000
	detail_noise.frequency = 0.06

	for y in range(height):
		for x in range(width):
			var n = (noise.get_noise_2d(x, y) + 1.0) * 0.5
			var detail = (detail_noise.get_noise_2d(x, y) + 1.0) * 0.5

			var c: Color
			if n < 0.35:
				c = palette[0].lerp(palette[1], n / 0.35)
			elif n < 0.65:
				c = palette[1].lerp(palette[2], (n - 0.35) / 0.3)
			else:
				c = palette[2].lerp(palette[3], (n - 0.65) / 0.35)

			c = c.lerp(c * 1.1, detail * 0.15)
			img.set_pixel(x, y, c)

	var crater_count = int(width * height / 2600.0)
	for i in range(crater_count):
		var cx = randi_range(0, width - 1)
		var cy = randi_range(0, height - 1)
		var r = randi_range(3, 9)
		_draw_crater(img, cx, cy, r)

	return ImageTexture.create_from_image(img)


func _draw_crater(img: Image, cx: int, cy: int, r: int):
	var w = img.get_width()
	var h = img.get_height()
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var dist = Vector2(dx, dy).length()
			if dist > r:
				continue
			var x = cx + dx
			var y = cy + dy
			if x < 0 or x >= w or y < 0 or y >= h:
				continue
			var edge = dist / r
			var base = img.get_pixel(x, y)
			var shade = 0.8 if edge <= 0.75 else 1.12
			img.set_pixel(x, y, base * shade)
