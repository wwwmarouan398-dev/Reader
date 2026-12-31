extends RefCounted

const W = 1.45
const H = 2.02

var root: Node3D
var cover: Node3D
var title_label: Label3D
var author_label: Label3D
var left_sheet: MeshInstance3D
var right_sheet: MeshInstance3D
var leaf: MeshInstance3D
var leaf_mat: ShaderMaterial
var left_block: MeshInstance3D
var right_block: MeshInstance3D
var ribbon: MeshInstance3D

var views: Array = []
var texts: Array = []
var headers: Array = []
var footers: Array = []

var book_title = "Sunlit Meadow"
var book_author = ""
var chapters: Array = []
var pages: Array = []
var page = 0
var fs = 27
var motion_blur_enabled = true
var serif_font: FontFile
var arabic_font: FontFile

func build(parent: Node3D, tex):
	root = Node3D.new()
	root.name = "BookRoot"
	parent.add_child(root)

	_load_system_fonts()

	var leather = StandardMaterial3D.new()
	leather.albedo_texture = tex.leather_albedo
	leather.normal_enabled = true
	leather.normal_texture = tex.leather_normal
	leather.normal_scale = 0.9
	leather.roughness = 0.56
	leather.clearcoat_enabled = true
	leather.clearcoat = 0.14

	var gold = StandardMaterial3D.new()
	gold.albedo_color = Color(0.86, 0.70, 0.30)
	gold.metallic = 0.95
	gold.roughness = 0.22
	gold.normal_enabled = true
	gold.normal_texture = tex.brass_normal

	var edge_mat = StandardMaterial3D.new()
	edge_mat.albedo_texture = tex.page_edge_albedo
	edge_mat.normal_enabled = true
	edge_mat.normal_texture = tex.page_edge_normal
	edge_mat.normal_scale = 1.0
	edge_mat.roughness = 0.88

	_box(Vector3(W + 0.10, 0.048, H + 0.12), leather, Vector3(W * 0.5, -0.104, 0.0), root)
	_box(Vector3(W + 0.10, 0.048, H + 0.12), leather, Vector3(-W * 0.5, -0.104, 0.0), root)

	var spine = MeshInstance3D.new()
	var spm = CylinderMesh.new()
	spm.top_radius = 0.075
	spm.bottom_radius = 0.075
	spm.height = H + 0.12
	spm.radial_segments = 24
	spine.mesh = spm
	spine.material_override = leather
	spine.rotation_degrees.x = 90.0
	spine.position = Vector3(0.0, -0.072, 0.0)
	root.add_child(spine)

	left_block = _box(Vector3(W, 0.095, H), edge_mat, Vector3(-W * 0.5, -0.032, 0.0), root)
	right_block = _box(Vector3(W, 0.095, H), edge_mat, Vector3(W * 0.5, -0.032, 0.0), root)

	for i in 4:
		var vp = SubViewport.new()
		vp.size = Vector2i(800, 1110)
		vp.disable_3d = true
		vp.gui_disable_input = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		parent.add_child(vp)

		var bg = ColorRect.new()
		bg.color = Color(0.975, 0.945, 0.865)
		bg.size = Vector2(vp.size)
		vp.add_child(bg)

		var hdr = Label.new()
		hdr.position = Vector2(54, 28)
		hdr.size = Vector2(692, 34)
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_color_override("font_color", Color(0.46, 0.38, 0.27))
		hdr.add_theme_font_size_override("font_size", 19)
		vp.add_child(hdr)

		var rule = ColorRect.new()
		rule.color = Color(0.76, 0.67, 0.50, 0.55)
		rule.position = Vector2(56, 66)
		rule.size = Vector2(688, 2)
		vp.add_child(rule)

		var r = RichTextLabel.new()
		r.bbcode_enabled = true
		r.scroll_active = false
		r.position = Vector2(56, 84)
		r.size = Vector2(688, 940)
		r.add_theme_color_override("default_color", Color(0.14, 0.11, 0.09))
		r.add_theme_constant_override("line_separation", 8)
		if serif_font != null:
			r.add_theme_font_override("normal_font", serif_font)
		vp.add_child(r)

		var ftr = Label.new()
		ftr.position = Vector2(54, 1044)
		ftr.size = Vector2(692, 36)
		ftr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ftr.add_theme_color_override("font_color", Color(0.44, 0.36, 0.26))
		ftr.add_theme_font_size_override("font_size", 20)
		vp.add_child(ftr)

		views.append(vp)
		texts.append(r)
		headers.append(hdr)
		footers.append(ftr)

	left_sheet = _make_sheet(views[0], views[0], tex.paper_normal, 1.0)
	right_sheet = _make_sheet(views[1], views[1], tex.paper_normal, 0.0)
	leaf = _make_sheet(views[2], views[3], tex.paper_normal, 0.0)
	left_sheet.visible = false
	right_sheet.visible = false
	leaf.visible = false
	leaf_mat = leaf.material_override

	var rib_mat = StandardMaterial3D.new()
	rib_mat.albedo_color = Color(0.60, 0.09, 0.11)
	rib_mat.roughness = 0.45
	rib_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rm = PlaneMesh.new()
	rm.size = Vector2(0.068, 0.56)
	rm.subdivide_depth = 14
	ribbon = MeshInstance3D.new()
	ribbon.mesh = rm
	ribbon.material_override = rib_mat
	ribbon.position = Vector3(0.0, 0.008, H * 0.5 + 0.22)
	ribbon.rotation_degrees.x = 12.0
	root.add_child(ribbon)

	cover = Node3D.new()
	cover.position = Vector3(0.0, 0.056, 0.0)
	root.add_child(cover)
	_box(Vector3(W + 0.10, 0.048, H + 0.12), leather, Vector3(W * 0.5, 0.0, 0.0), cover)

	_box(Vector3(W - 0.18, 0.006, 0.018), gold, Vector3(W * 0.5, 0.026, -H * 0.5 + 0.14), cover)
	_box(Vector3(W - 0.18, 0.006, 0.018), gold, Vector3(W * 0.5, 0.026, H * 0.5 - 0.14), cover)
	_box(Vector3(0.018, 0.006, H - 0.28), gold, Vector3(0.14, 0.026, 0.0), cover)
	_box(Vector3(0.018, 0.006, H - 0.28), gold, Vector3(W - 0.14, 0.026, 0.0), cover)

	for cz in [-1.0, 1.0]:
		_box(Vector3(0.14, 0.056, 0.14), gold, Vector3(W - 0.01, 0.0, cz * (H * 0.5)), cover)

	title_label = Label3D.new()
	title_label.text = book_title
	title_label.font_size = 78
	title_label.pixel_size = 0.0019
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.width = 560.0
	title_label.modulate = Color(0.95, 0.80, 0.44)
	title_label.position = Vector3(W * 0.5, 0.030, -0.18)
	title_label.rotation_degrees.x = -90.0
	cover.add_child(title_label)

	author_label = Label3D.new()
	author_label.text = ""
	author_label.font_size = 38
	author_label.pixel_size = 0.0018
	author_label.modulate = Color(0.90, 0.78, 0.54)
	author_label.position = Vector3(W * 0.5, 0.030, 0.42)
	author_label.rotation_degrees.x = -90.0
	cover.add_child(author_label)

	left_block.visible = false

func _load_system_fonts():
	for p in ["/system/fonts/NotoSerif-Regular.ttf", "/system/fonts/DroidSerif-Regular.ttf"]:
		if FileAccess.file_exists(p):
			var f = FontFile.new()
			if f.load_dynamic_font(p) == OK:
				serif_font = f
				break
	for p in ["/system/fonts/NotoNaskhArabic-Regular.ttf", "/system/fonts/NotoSansArabic-Regular.ttf", "/system/fonts/DroidSansArabic.ttf"]:
		if FileAccess.file_exists(p):
			var f = FontFile.new()
			if f.load_dynamic_font(p) == OK:
				arabic_font = f
				break

func _box(sz: Vector3, mat: Material, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var b = BoxMesh.new()
	b.size = sz
	var m = MeshInstance3D.new()
	m.mesh = b
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m

func _make_sheet(front_vp: SubViewport, back_vp: SubViewport, pnorm: ImageTexture, init_k: float) -> MeshInstance3D:
	var pm = PlaneMesh.new()
	pm.size = Vector2(W, H)
	pm.center_offset = Vector3(W * 0.5, 0.0, 0.0)
	pm.subdivide_width = 64
	pm.subdivide_depth = 20

	var sh = Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D front : source_color, filter_linear_mipmap;
uniform sampler2D back : source_color, filter_linear_mipmap;
uniform sampler2D paper_n : hint_normal, filter_linear_mipmap;
uniform float k = 0.0;
uniform float curl = 0.0;
uniform float corner_bias = 0.0;
uniform float vel = 0.0;
uniform float arch_amt = 0.075;
void vertex() {
	float u = clamp(VERTEX.x / 1.45, 0.0, 1.0);
	float v_norm = clamp((VERTEX.z / 2.02) + 0.5, 0.0, 1.0);
	float arch_mask = pow(max(abs(k - 0.5) * 2.0, 0.0001), 1.4);
	float arch = sin(u * PI * 0.85) * (1.0 - u * 0.35) * arch_amt * arch_mask;
	float c_local = curl * (1.0 + corner_bias * (v_norm - 0.5) * 0.55);
	float c = c_local + (c_local >= 0.0 ? 0.0005 : -0.0005);
	float a = k * PI + c * 0.5;
	float b = a - c * u;
	NORMAL = normalize(vec3(-sin(b), cos(b), 0.0));
	float bend_x = 1.45 / c * (sin(a) - sin(b));
	float bend_y = 1.45 / c * (cos(b) - cos(a));
	float flutter = sin(u * PI) * sin(k * PI) * sin(TIME * 7.5 + v_norm * 4.0) * min(abs(vel) * 0.03, 0.04);
	VERTEX.x = bend_x;
	VERTEX.y += bend_y + arch + flutter;
}
void fragment() {
	vec2 f_uv = UV;
	vec2 b_uv = vec2(1.0 - UV.x, UV.y);
	vec3 col;
	float mb = clamp(abs(vel) * 0.006, 0.0, 0.022);
	if (mb > 0.001) {
		if (FRONT_FACING) {
			col = (texture(front, f_uv).rgb * 0.36
				+ texture(front, f_uv + vec2(mb, 0.0)).rgb * 0.22
				+ texture(front, f_uv - vec2(mb, 0.0)).rgb * 0.22
				+ texture(front, f_uv + vec2(mb * 2.0, 0.0)).rgb * 0.10
				+ texture(front, f_uv - vec2(mb * 2.0, 0.0)).rgb * 0.10);
		} else {
			col = (texture(back, b_uv).rgb * 0.36
				+ texture(back, b_uv + vec2(mb, 0.0)).rgb * 0.22
				+ texture(back, b_uv - vec2(mb, 0.0)).rgb * 0.22
				+ texture(back, b_uv + vec2(mb * 2.0, 0.0)).rgb * 0.10
				+ texture(back, b_uv - vec2(mb * 2.0, 0.0)).rgb * 0.10);
		}
	} else {
		col = FRONT_FACING ? texture(front, f_uv).rgb : texture(back, b_uv).rgb;
	}
	float edge_x = FRONT_FACING ? UV.x : (1.0 - UV.x);
	float spine_ao = mix(0.68, 1.0, smoothstep(0.0, 0.18, edge_x));
	ALBEDO = col * spine_ao;
	NORMAL_MAP = texture(paper_n, UV * 3.0).rgb;
	NORMAL_MAP_DEPTH = 0.28;
	ROUGHNESS = 0.88;
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("front", front_vp.get_texture())
	mat.set_shader_parameter("back", back_vp.get_texture())
	mat.set_shader_parameter("paper_n", pnorm)
	mat.set_shader_parameter("k", init_k)
	mat.set_shader_parameter("curl", 0.0)
	mat.set_shader_parameter("vel", 0.0)
	mat.set_shader_parameter("corner_bias", 0.0)

	var o = MeshInstance3D.new()
	o.mesh = pm
	o.material_override = mat
	o.position = Vector3(0.0, 0.021, 0.0)
	root.add_child(o)
	return o

func load_book(data: Dictionary):
	book_title = str(data.get("title", "Book")).strip_edges()
	book_author = str(data.get("author", "")).strip_edges()
	chapters = data.get("chapters", [])
	if chapters.is_empty():
		chapters = [{"title": "Empty", "blocks": ["No text content found."]}]
	title_label.text = book_title.left(42)
	author_label.text = book_author.left(34)
	page = 0
	paginate()

func paginate():
	pages = []
	var ratio = pow(27.0 / float(max(fs, 12)), 1.9)
	var budget = int(clamp(960.0 * ratio, 260.0, 2200.0))
	for ci in chapters.size():
		var ch = chapters[ci]
		var ch_title = str(ch.get("title", "Chapter " + str(ci + 1)))
		var hdr_bb = "[b]" + ch_title.replace("[", "[lb]") + "[/b]"
		var cur = hdr_bb
		var blocks = ch.get("blocks", [])
		for bi in blocks.size():
			var b = str(blocks[bi])
			if b.length() > budget:
				var words = b.split(" ")
				var seg = ""
				for w in words:
					if seg.length() + w.length() + 1 > budget:
						if cur.length() > 0 and cur != hdr_bb:
							pages.append([ci, cur, ch_title])
							cur = seg
						else:
							pages.append([ci, cur + "\n\n" + seg, ch_title])
							cur = ""
						seg = w
					else:
						seg = w if seg.is_empty() else seg + " " + w
				if not seg.is_empty():
					if cur.is_empty():
						cur = seg
					else:
						cur += "\n\n" + seg
			elif cur.length() + b.length() > budget and cur.length() > 20:
				pages.append([ci, cur, ch_title])
				cur = b
			else:
				cur += "\n\n" + b
		if not cur.strip_edges().is_empty():
			pages.append([ci, cur, ch_title])
	if pages.is_empty():
		pages.append([0, "Empty book.", "Book"])
	page = clampi(page - (page % 2), 0, max(0, pages.size() - 1))
	show_pages()

func _is_arabic(s: String) -> bool:
	var count = min(s.length(), 220)
	for i in count:
		var code = s.unicode_at(i)
		if code >= 0x0600 and code <= 0x06FF:
			return true
	return false

func fill(slot: int, page_idx: int):
	var r: RichTextLabel = texts[slot]
	var hdr: Label = headers[slot]
	var ftr: Label = footers[slot]
	if page_idx < 0 or page_idx >= pages.size():
		hdr.text = ""
		ftr.text = ""
		r.text = ""
		views[slot].render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	var entry = pages[page_idx]
	var txt = str(entry[1])
	var ch_title = str(entry[2])
	var rtl = _is_arabic(txt)
	r.text_direction = Control.TEXT_DIRECTION_RTL if rtl else Control.TEXT_DIRECTION_LTR
	if rtl and arabic_font != null:
		r.add_theme_font_override("normal_font", arabic_font)
	elif serif_font != null:
		r.add_theme_font_override("normal_font", serif_font)
	var size = fs
	for key in ["normal", "bold", "italics", "bold_italics"]:
		r.add_theme_font_size_override(key + "_font_size", size)
	r.text = txt
	hdr.text = ch_title.left(44)
	ftr.text = "— " + str(page_idx + 1) + " / " + str(pages.size()) + " —"
	views[slot].render_target_update_mode = SubViewport.UPDATE_ONCE

func show_pages():
	fill(0, page)
	fill(1, page + 1)
	_update_stacks()

func _update_stacks():
	var total = max(1, pages.size())
	var prog = clamp(float(page) / float(total), 0.04, 0.96)
	var lh = max(0.025, 0.115 * prog)
	var rh = max(0.025, 0.115 * (1.0 - prog))
	left_block.scale.y = lh / 0.095
	left_block.position.y = -0.08 + lh * 0.5
	right_block.scale.y = rh / 0.095
	right_block.position.y = -0.08 + rh * 0.5
	left_sheet.position.y = -0.08 + lh + 0.004
	right_sheet.position.y = -0.08 + rh + 0.004
	leaf.position.y = max(left_sheet.position.y, right_sheet.position.y) + 0.005

func set_leaf_state(k: float, curl: float, vel: float, corner_bias: float):
	leaf_mat.set_shader_parameter("k", k)
	leaf_mat.set_shader_parameter("curl", curl)
	leaf_mat.set_shader_parameter("vel", vel if motion_blur_enabled else 0.0)
	leaf_mat.set_shader_parameter("corner_bias", corner_bias)

func update_ribbon(t: float, opened: bool):
	if ribbon != null:
		ribbon.visible = opened
		ribbon.rotation_degrees.z = sin(t * 1.4) * 3.5

func set_open_visual(opened: bool):
	left_sheet.visible = opened
	right_sheet.visible = opened
	left_block.visible = opened
	right_block.visible = true
	if opened:
		_update_stacks()
