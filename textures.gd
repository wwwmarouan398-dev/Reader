extends RefCounted

var wood_albedo: ImageTexture
var wood_normal: ImageTexture
var wood_roughness: ImageTexture
var leather_albedo: ImageTexture
var leather_normal: ImageTexture
var paper_albedo: ImageTexture
var paper_normal: ImageTexture
var page_edge_albedo: ImageTexture
var page_edge_normal: ImageTexture
var bark_albedo: ImageTexture
var bark_normal: ImageTexture
var grass_albedo: ImageTexture
var grass_normal: ImageTexture
var stone_albedo: ImageTexture
var stone_normal: ImageTexture
var leaf_cluster: ImageTexture
var crema_albedo: ImageTexture
var brass_normal: ImageTexture
var coaster_albedo: ImageTexture
var coaster_normal: ImageTexture
var steam_puff: ImageTexture
var sun_mote: ImageTexture

func _init():
	_build_wood()
	_build_leather()
	_build_paper()
	_build_page_edges()
	_build_bark()
	_build_grass()
	_build_stone()
	_build_leaf_cluster()
	_build_crema()
	_build_brass()
	_build_coaster()
	_build_particles()

func _make_noise(freq: float, seed_val: int, octaves: int = 4, fractal_type: int = FastNoiseLite.FRACTAL_FBM, noise_type: int = FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> FastNoiseLite:
	var n = FastNoiseLite.new()
	n.noise_type = noise_type
	n.fractal_type = fractal_type
	n.fractal_octaves = octaves
	n.frequency = freq
	n.seed = seed_val
	return n

func _build_wood():
	var w = 256
	var h = 256
	var n1 = _make_noise(0.015, 11, 5)
	var n2 = _make_noise(0.06, 23, 3)
	var alb = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hgt = Image.create(w, h, false, Image.FORMAT_L8)
	var rgh = Image.create(w, h, false, Image.FORMAT_L8)
	for y in h:
		for x in w:
			var nx = float(x) / float(w)
			var ny = float(y) / float(h)
			var warp = n1.get_noise_2d(nx * 60.0, ny * 60.0) * 18.0
			var grain = sin((ny * 26.0 + warp * 0.25) * PI) * 0.5 + 0.5
			var fine = n2.get_noise_2d(nx * 14.0, ny * 180.0) * 0.5 + 0.5
			var knot_d = Vector2(nx - 0.34, (ny - 0.52) * 3.0).length()
			var knot = clamp(1.0 - knot_d * 8.5, 0.0, 1.0)
			var g = clamp(grain * 0.55 + fine * 0.45 - knot * 0.42, 0.0, 1.0)
			var base_col = Color(0.28, 0.16, 0.08).lerp(Color(0.56, 0.35, 0.17), g)
			base_col = base_col.lerp(Color(0.18, 0.10, 0.05), knot * 0.65)
			alb.set_pixel(x, y, base_col)
			var hv = clamp(g * 0.72 + fine * 0.28 - knot * 0.2, 0.0, 1.0)
			hgt.set_pixel(x, y, Color(hv, hv, hv, 1.0))
			var rv = clamp(0.42 + (1.0 - g) * 0.34 + knot * 0.15, 0.28, 0.88)
			rgh.set_pixel(x, y, Color(rv, rv, rv, 1.0))
	alb.generate_mipmaps()
	hgt.bump_map_to_normal_map(4.2)
	hgt.generate_mipmaps()
	rgh.generate_mipmaps()
	wood_albedo = ImageTexture.create_from_image(alb)
	wood_normal = ImageTexture.create_from_image(hgt)
	wood_roughness = ImageTexture.create_from_image(rgh)

func _build_leather():
	var n = _make_noise(0.16, 37, 4, FastNoiseLite.FRACTAL_FBM, FastNoiseLite.TYPE_CELLULAR)
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var img_h = n.get_seamless_image(256, 256)
	var alb = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var v = 1.0 - img_h.get_pixel(x, y).r
			var col = Color(0.22, 0.06, 0.04).lerp(Color(0.40, 0.13, 0.07), clamp(v * 0.9, 0.0, 1.0))
			alb.set_pixel(x, y, col)
	alb.generate_mipmaps()
	img_h.bump_map_to_normal_map(3.5)
	img_h.generate_mipmaps()
	leather_albedo = ImageTexture.create_from_image(alb)
	leather_normal = ImageTexture.create_from_image(img_h)

func _build_paper():
	var n = _make_noise(0.22, 53, 3)
	var img_h = n.get_seamless_image(256, 256)
	var alb = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var v = img_h.get_pixel(x, y).r
			var laid = 0.03 if (y % 8 == 0) else 0.0
			var c = Color(0.95, 0.91, 0.81).lerp(Color(0.99, 0.97, 0.91), v)
			c = c.darkened(laid)
			alb.set_pixel(x, y, c)
	alb.generate_mipmaps()
	img_h.bump_map_to_normal_map(1.1)
	img_h.generate_mipmaps()
	paper_albedo = ImageTexture.create_from_image(alb)
	paper_normal = ImageTexture.create_from_image(img_h)

func _build_page_edges():
	var w = 128
	var h = 256
	var alb = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hgt = Image.create(w, h, false, Image.FORMAT_L8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 77
	for y in h:
		var line_v = 0.72 + sin(float(y) * 1.45) * 0.12 + rng.randf_range(-0.14, 0.14)
		line_v = clamp(line_v, 0.45, 1.0)
		var c = Color(0.76, 0.67, 0.50).lerp(Color(0.97, 0.93, 0.82), line_v)
		for x in w:
			var edge_shade = 0.96 + 0.04 * sin(float(x) * 0.15)
			alb.set_pixel(x, y, c * edge_shade)
			hgt.set_pixel(x, y, Color(line_v, line_v, line_v, 1.0))
	alb.generate_mipmaps()
	hgt.bump_map_to_normal_map(3.2)
	hgt.generate_mipmaps()
	page_edge_albedo = ImageTexture.create_from_image(alb)
	page_edge_normal = ImageTexture.create_from_image(hgt)

func _build_bark():
	var n = _make_noise(0.08, 101, 5)
	var alb = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var hgt = Image.create(256, 256, false, Image.FORMAT_L8)
	for y in 256:
		for x in 256:
			var nx = float(x) / 256.0
			var ny = float(y) / 256.0
			var v = clamp(n.get_noise_2d(nx * 140.0, ny * 26.0) * 0.5 + 0.5, 0.001, 1.0)
			var furrow = pow(v, 1.35)
			var c = Color(0.14, 0.10, 0.06).lerp(Color(0.35, 0.25, 0.15), furrow)
			alb.set_pixel(x, y, c)
			hgt.set_pixel(x, y, Color(furrow, furrow, furrow, 1.0))
	alb.generate_mipmaps()
	hgt.bump_map_to_normal_map(7.0)
	hgt.generate_mipmaps()
	bark_albedo = ImageTexture.create_from_image(alb)
	bark_normal = ImageTexture.create_from_image(hgt)

func _build_grass():
	var n = _make_noise(0.07, 131, 4)
	var img_h = n.get_seamless_image(256, 256)
	var alb = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var v = img_h.get_pixel(x, y).r
			var c = Color(0.16, 0.30, 0.08).lerp(Color(0.36, 0.52, 0.14), v)
			alb.set_pixel(x, y, c)
	alb.generate_mipmaps()
	img_h.bump_map_to_normal_map(4.5)
	img_h.generate_mipmaps()
	grass_albedo = ImageTexture.create_from_image(alb)
	grass_normal = ImageTexture.create_from_image(img_h)

func _build_stone():
	var n = _make_noise(0.09, 151, 4)
	var img_h = n.get_seamless_image(128, 128)
	var alb = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var v = img_h.get_pixel(x, y).r
			var c = Color(0.28, 0.29, 0.26).lerp(Color(0.56, 0.55, 0.50), v)
			if v > 0.68:
				c = c.lerp(Color(0.27, 0.38, 0.15), (v - 0.68) * 1.4)
			alb.set_pixel(x, y, c)
	alb.generate_mipmaps()
	img_h.bump_map_to_normal_map(4.0)
	img_h.generate_mipmaps()
	stone_albedo = ImageTexture.create_from_image(alb)
	stone_normal = ImageTexture.create_from_image(img_h)

func _build_leaf_cluster():
	var sz = 256
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng = RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 120:
		var t = float(i) / 120.0
		var px = int(lerp(128.0, 132.0 + sin(t * 4.0) * 10.0, t))
		var py = int(lerp(244.0, 56.0, t))
		for ox in range(-2, 3):
			if px + ox >= 0 and px + ox < sz and py >= 0 and py < sz:
				img.set_pixel(px + ox, py, Color(0.24, 0.17, 0.08, 1.0))
	for k in 26:
		var cx = 128.0 + rng.randf_range(-74.0, 74.0)
		var cy = 126.0 + rng.randf_range(-82.0, 76.0)
		if Vector2(cx - 128.0, cy - 128.0).length() > 96.0:
			continue
		var angle = atan2(cy - 140.0, cx - 128.0) + rng.randf_range(-0.6, 0.6)
		var len_l = rng.randf_range(34.0, 54.0)
		var wid_l = rng.randf_range(16.0, 26.0)
		var shade = rng.randf_range(0.0, 1.0)
		var c_base = Color(0.08, 0.22, 0.05).lerp(Color(0.24, 0.44, 0.10), shade)
		var c_tip = c_base.lerp(Color(0.38, 0.56, 0.14), rng.randf_range(0.2, 0.7))
		var cos_a = cos(angle)
		var sin_a = sin(angle)
		var min_x = max(0, int(cx - len_l - 8))
		var max_x = min(sz - 1, int(cx + len_l + 8))
		var min_y = max(0, int(cy - len_l - 8))
		var max_y = min(sz - 1, int(cy + len_l + 8))
		for py in range(min_y, max_y + 1):
			for px in range(min_x, max_x + 1):
				var dx = float(px) - cx
				var dy = float(py) - cy
				var lx = dx * cos_a + dy * sin_a
				var ly = -dx * sin_a + dy * cos_a
				var u = lx / len_l
				if u < -0.5 or u > 0.5:
					continue
				var profile = sin((u + 0.5) * PI)
				var wobble = 1.0 + 0.12 * sin((u + 0.5) * PI * 6.0)
				var half_w = wid_l * 0.5 * profile * wobble
				if abs(ly) <= half_w:
					var edge_t = abs(ly) / max(half_w, 0.01)
					var col = c_base.lerp(c_tip, u + 0.5)
					if edge_t < 0.08:
						col = col.lightened(0.18)
					elif edge_t > 0.85:
						col = col.darkened(0.16)
					col.a = 1.0
					img.set_pixel(px, py, col)
	img.generate_mipmaps()
	leaf_cluster = ImageTexture.create_from_image(img)

func _build_crema():
	var sz = 192
	var n = _make_noise(0.06, 88, 4)
	var alb = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in sz:
		for x in sz:
			var dx = (float(x) / float(sz) - 0.5) * 2.0
			var dy = (float(y) / float(sz) - 0.5) * 2.0
			var r = sqrt(dx * dx + dy * dy)
			var ang = atan2(dy, dx)
			var swirl = n.get_noise_2d(cos(ang + r * 3.5) * 35.0, sin(ang + r * 3.5) * 35.0) * 0.5 + 0.5
			var ring = smoothstep(0.62, 0.96, r)
			var col = Color(0.16, 0.07, 0.03).lerp(Color(0.55, 0.31, 0.12), clamp(swirl * 0.72 + ring * 0.55, 0.0, 1.0))
			if r > 0.88:
				col = col.lerp(Color(0.76, 0.52, 0.28), (r - 0.88) * 3.2)
			alb.set_pixel(x, y, col)
	alb.generate_mipmaps()
	crema_albedo = ImageTexture.create_from_image(alb)

func _build_brass():
	var n = _make_noise(0.25, 211, 2)
	var hgt = Image.create(128, 128, false, Image.FORMAT_L8)
	for y in 128:
		for x in 128:
			var v = clamp(n.get_noise_2d(float(x) * 0.4, float(y) * 5.0) * 0.5 + 0.5, 0.0, 1.0)
			hgt.set_pixel(x, y, Color(v, v, v, 1.0))
	hgt.bump_map_to_normal_map(1.0)
	hgt.generate_mipmaps()
	brass_normal = ImageTexture.create_from_image(hgt)

func _build_coaster():
	var n = _make_noise(0.28, 307, 3)
	var img_h = n.get_seamless_image(128, 128)
	var alb = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var v = img_h.get_pixel(x, y).r
			var c = Color(0.45, 0.30, 0.17).lerp(Color(0.68, 0.50, 0.31), v)
			alb.set_pixel(x, y, c)
	alb.generate_mipmaps()
	img_h.bump_map_to_normal_map(3.5)
	img_h.generate_mipmaps()
	coaster_albedo = ImageTexture.create_from_image(alb)
	coaster_normal = ImageTexture.create_from_image(img_h)

func _build_particles():
	var sz = 64
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var n = _make_noise(0.08, 409, 3)
	for y in sz:
		for x in sz:
			var d = Vector2((float(x) / sz - 0.5) * 2.0, (float(y) / sz - 0.5) * 2.0).length()
			var puff = clamp(1.0 - d, 0.0001, 1.0)
			var wisp = n.get_noise_2d(float(x), float(y)) * 0.25 + 0.85
			var a = pow(puff, 2.0) * clamp(wisp, 0.0, 1.0) * 0.38
			img.set_pixel(x, y, Color(1.0, 0.99, 0.96, a))
	steam_puff = ImageTexture.create_from_image(img)

	var ms = 32
	var mimg = Image.create(ms, ms, false, Image.FORMAT_RGBA8)
	for y in ms:
		for x in ms:
			var md = Vector2((float(x) / ms - 0.5) * 2.0, (float(y) / ms - 0.5) * 2.0).length()
			var ma = pow(clamp(1.0 - md, 0.0001, 1.0), 2.5)
			mimg.set_pixel(x, y, Color(1.0, 0.95, 0.72, ma * 0.85))
	sun_mote = ImageTexture.create_from_image(mimg)
