extends Node3D

const Textures = preload("res://textures.gd")
const EnvBuilder = preload("res://environment_builder.gd")
const BookProps = preload("res://book_props.gd")
const BookSystem = preload("res://book_system.gd")
const EpubParser = preload("res://epub_parser.gd")
const PostFx = preload("res://post_fx.gd")
const AudioSynth = preload("res://audio_synth.gd")

var tex
var env_b
var props
var book
var pfx
var audio

var cam: Camera3D
var yaw = 0.0
var prev_yaw = 0.0
var pitch = 0.88
var prev_pitch = 0.88
var dist = 4.6
var target_yaw = 0.0
var target_pitch = 0.88
var target_dist = 4.6

var opened = false
var busy = false
var dirn = 0
var turn = 0.0
var prev_turn = 0.0
var corner_bias = 0.0
var cur_vel = 0.0
var clock = 0.0
var status_timer = 0.0

var touches: Dictionary = {}
var touch_start = Vector2.ZERO
var moved = false
var on_page = false
var mouse_drag = false

var hud_layer: CanvasLayer
var toc_menu: PopupMenu
var view_menu: PopupMenu
var settings_panel: PanelContainer
var file_dialog: FileDialog
var status_label: Label
var page_pill: Label
var open_btn: Button
var mood = 0
var high_realism = true
var blur_on = true

func _ready():
	tex = Textures.new()
	env_b = EnvBuilder.new()
	env_b.build(self, tex)

	props = BookProps.new()
	props.build(self, tex)

	book = BookSystem.new()
	book.build(self, tex)

	cam = Camera3D.new()
	cam.fov = 44.0
	cam.near = 0.1
	cam.far = 160.0
	add_child(cam)

	pfx = PostFx.new()
	pfx.build(self)

	audio = AudioSynth.new()
	audio.build(self)

	_build_ui()
	_load_sample_book()
	_update_cam(1.0)
	_set_status("Tap the book to open, or Open Book to pick an EPUB/TXT.")

func _load_sample_book():
	var raw = FileAccess.get_file_as_string("res://sample_book.json")
	if not raw.is_empty():
		var data = JSON.parse_string(raw)
		if data is Dictionary:
			book.load_book(data)
			_rebuild_toc()
			_update_page_pill()

func _build_ui():
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 3
	add_child(hud_layer)

	var top_panel = PanelContainer.new()
	var bar_style = StyleBoxFlat.new()
	bar_style.bg_color = Color(0.11, 0.09, 0.08, 0.68)
	bar_style.corner_radius_top_left = 18
	bar_style.corner_radius_top_right = 18
	bar_style.corner_radius_bottom_left = 18
	bar_style.corner_radius_bottom_right = 18
	bar_style.content_margin_left = 10
	bar_style.content_margin_right = 10
	bar_style.content_margin_top = 6
	bar_style.content_margin_bottom = 6
	top_panel.add_theme_stylebox_override("panel", bar_style)
	top_panel.position = Vector2(14, 14)
	hud_layer.add_child(top_panel)

	var bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	top_panel.add_child(bar)

	_add_btn(bar, "Open Book", _open_file_picker, 128)
	_add_btn(bar, "Chapters", func(): toc_menu.popup_centered(Vector2i(620, 440)), 112)
	_add_btn(bar, "A-", func(): _resize_text(-3), 58)
	_add_btn(bar, "A+", func(): _resize_text(3), 58)
	_add_btn(bar, "View", func(): view_menu.popup_centered(Vector2i(320, 260)), 80)
	_add_btn(bar, "Graphics", func(): settings_panel.visible = not settings_panel.visible, 108)
	open_btn = _add_btn(bar, "Open", func(): set_open(not opened), 88)

	page_pill = Label.new()
	page_pill.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	page_pill.offset_left = 20
	page_pill.offset_top = -48
	page_pill.offset_right = 680
	page_pill.offset_bottom = -12
	page_pill.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86, 0.94))
	page_pill.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	page_pill.add_theme_constant_override("shadow_offset_x", 1)
	page_pill.add_theme_constant_override("shadow_offset_y", 1)
	page_pill.add_theme_font_size_override("font_size", 20)
	hud_layer.add_child(page_pill)

	status_label = Label.new()
	status_label.position = Vector2(18, 82)
	status_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82, 0.95))
	status_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	status_label.add_theme_constant_override("shadow_offset_x", 1)
	status_label.add_theme_constant_override("shadow_offset_y", 1)
	status_label.add_theme_font_size_override("font_size", 18)
	hud_layer.add_child(status_label)

	toc_menu = PopupMenu.new()
	toc_menu.add_theme_font_size_override("font_size", 22)
	toc_menu.index_pressed.connect(_jump_chapter)
	hud_layer.add_child(toc_menu)

	view_menu = PopupMenu.new()
	view_menu.add_theme_font_size_override("font_size", 22)
	view_menu.add_item("Reading View")
	view_menu.add_item("Close-Up Page")
	view_menu.add_item("Cinematic Side & Coffee")
	view_menu.add_item("Meadow Overview")
	view_menu.index_pressed.connect(_apply_view_preset)
	hud_layer.add_child(view_menu)

	settings_panel = PanelContainer.new()
	var sp_style = bar_style.duplicate()
	sp_style.bg_color = Color(0.11, 0.09, 0.08, 0.88)
	sp_style.content_margin_left = 18
	sp_style.content_margin_right = 18
	sp_style.content_margin_top = 14
	sp_style.content_margin_bottom = 14
	settings_panel.add_theme_stylebox_override("panel", sp_style)
	settings_panel.position = Vector2(14, 114)
	settings_panel.visible = false
	hud_layer.add_child(settings_panel)

	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	settings_panel.add_child(v)

	var lbl_g = Label.new()
	lbl_g.text = "Lighting, Post-FX & Reading Options"
	lbl_g.add_theme_font_size_override("font_size", 20)
	lbl_g.add_theme_color_override("font_color", Color(0.98, 0.86, 0.62))
	v.add_child(lbl_g)

	var mood_row = HBoxContainer.new()
	mood_row.add_theme_constant_override("separation", 6)
	v.add_child(mood_row)
	_add_btn(mood_row, "Sunny Day", func(): _set_mood(0), 118)
	_add_btn(mood_row, "Golden Hour", func(): _set_mood(1), 130)
	_add_btn(mood_row, "Misty Morning", func(): _set_mood(2), 140)

	var chk_real = CheckButton.new()
	chk_real.text = "High Realism (GI Bounce, Haze, Glow, Dappled Trees)"
	chk_real.button_pressed = true
	chk_real.add_theme_font_size_override("font_size", 18)
	chk_real.toggled.connect(func(on):
		high_realism = on
		env_b.set_realism(on)
		pfx.set_active(on)
	)
	v.add_child(chk_real)

	var chk_blur = CheckButton.new()
	chk_blur.text = "Motion Blur (Camera Orbit & Fast Page Flips)"
	chk_blur.button_pressed = true
	chk_blur.add_theme_font_size_override("font_size", 18)
	chk_blur.toggled.connect(func(on):
		blur_on = on
		pfx.motion_blur_enabled = on
		book.motion_blur_enabled = on
	)
	v.add_child(chk_blur)

	var chk_snd = CheckButton.new()
	chk_snd.text = "Serene Wind & Paper Flip Audio"
	chk_snd.button_pressed = true
	chk_snd.add_theme_font_size_override("font_size", 18)
	chk_snd.toggled.connect(func(on): audio.set_muted(not on))
	v.add_child(chk_snd)

	var size_row = HBoxContainer.new()
	size_row.add_theme_constant_override("separation", 10)
	v.add_child(size_row)
	var sl_lbl = Label.new()
	sl_lbl.text = "Text Size:"
	sl_lbl.add_theme_font_size_override("font_size", 18)
	size_row.add_child(sl_lbl)
	var slider = HSlider.new()
	slider.min_value = 18
	slider.max_value = 42
	slider.step = 1
	slider.value = book.fs
	slider.custom_minimum_size = Vector2(220, 32)
	slider.value_changed.connect(func(val):
		if not busy and not book.pages.is_empty():
			var cur_ch = book.pages[book.page][0]
			book.fs = int(val)
			book.paginate()
			_jump_chapter(cur_ch)
	)
	size_row.add_child(slider)

	var tip_lbl = Label.new()
	tip_lbl.text = "Tip: If Download is empty, allow All files access in App Info > Permissions."
	tip_lbl.add_theme_font_size_override("font_size", 14)
	tip_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.74))
	v.add_child(tip_lbl)

	var close_s = _add_btn(v, "Hide Panel", func(): settings_panel.visible = false, 140)
	close_s.size_flags_horizontal = Control.SIZE_SHRINK_END

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.use_native_dialog = false
	file_dialog.filters = PackedStringArray([
		"*.epub ; EPUB Books",
		"*.txt ; Plain Text",
		"*.md ; Markdown",
		"*.html ; HTML",
		"*.json ; Book JSON",
	])
	if DirAccess.dir_exists_absolute("/storage/emulated/0/Download"):
		file_dialog.current_dir = "/storage/emulated/0/Download"
	elif DirAccess.dir_exists_absolute("/storage/emulated/0/Documents"):
		file_dialog.current_dir = "/storage/emulated/0/Documents"
	elif DirAccess.dir_exists_absolute("/sdcard/Download"):
		file_dialog.current_dir = "/sdcard/Download"
	file_dialog.file_selected.connect(_on_file_selected)
	hud_layer.add_child(file_dialog)

func _add_btn(parent: Control, label: String, cb: Callable, min_w: int) -> Button:
	var b = Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(min_w, 48)
	b.add_theme_font_size_override("font_size", 18)
	var st = StyleBoxFlat.new()
	st.bg_color = Color(0.24, 0.18, 0.13, 0.85)
	st.corner_radius_top_left = 10
	st.corner_radius_top_right = 10
	st.corner_radius_bottom_left = 10
	st.corner_radius_bottom_right = 10
	b.add_theme_stylebox_override("normal", st)
	var sth = st.duplicate()
	sth.bg_color = Color(0.38, 0.27, 0.17, 0.95)
	b.add_theme_stylebox_override("hover", sth)
	b.add_theme_stylebox_override("pressed", sth)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _open_file_picker():
	OS.request_permissions()
	file_dialog.popup_centered_ratio(0.92)

func _on_file_selected(path: String):
	_set_status("Loading: " + path.get_file() + " ...")
	await get_tree().process_frame
	var res = EpubParser.load_book_from_file(path)
	if res.has("error"):
		_set_status("Error: " + str(res.get("error")))
		return
	book.load_book(res)
	_rebuild_toc()
	_update_page_pill()
	set_open(true)
	_set_status("Loaded \"" + book.book_title.left(36) + "\" (" + str(book.pages.size()) + " pages)")

func _rebuild_toc():
	toc_menu.clear()
	for ci in book.chapters.size():
		var c = book.chapters[ci]
		toc_menu.add_item(str(c.get("title", "Chapter " + str(ci + 1))).left(52))

func _jump_chapter(ci: int):
	for i in book.pages.size():
		if book.pages[i][0] == ci:
			book.page = i - (i % 2)
			break
	book.show_pages()
	_update_page_pill()
	if not opened:
		set_open(true)

func _resize_text(delta: int):
	if busy or book.pages.is_empty():
		return
	var cur_ch = book.pages[book.page][0]
	book.fs = clampi(book.fs + delta, 18, 42)
	book.paginate()
	_jump_chapter(cur_ch)
	_set_status("Text size: " + str(book.fs))

func _set_mood(m: int):
	mood = m
	env_b.set_mood(m)
	pfx.set_mood(m)
	if env_b.reflection_probe != null:
		env_b.reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE

func _apply_view_preset(idx: int):
	if idx == 0:
		target_yaw = 0.0; target_pitch = 0.90; target_dist = 4.4
	elif idx == 1:
		target_yaw = 0.0; target_pitch = 1.18; target_dist = 2.75
	elif idx == 2:
		target_yaw = 0.68; target_pitch = 0.36; target_dist = 4.3
	else:
		target_yaw = -0.55; target_pitch = 0.44; target_dist = 8.4

func _set_status(msg: String):
	if status_label != null:
		status_label.text = msg
		status_label.modulate.a = 1.0
		status_timer = 5.5

func _update_page_pill():
	if page_pill != null:
		var total = max(1, book.pages.size())
		var p1 = book.page + 1
		var p2 = min(book.page + 2, total)
		page_pill.text = book.book_title.left(24) + "  •  p." + str(p1) + "-" + str(p2) + " / " + str(total)

func set_open(o: bool):
	if busy or o == opened:
		return
	busy = true
	opened = o
	open_btn.text = "Close" if opened else "Open"
	if opened:
		book.left_sheet.visible = false
		book.right_sheet.visible = true
		book.left_block.visible = false
		audio.play_page_flip(0.75)
	else:
		audio.play_cover_thud()
	var t = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(book.cover, "rotation:z", PI if o else 0.0, 0.85)
	t.parallel().tween_property(book.cover, "position:y", -0.095 if o else 0.056, 0.85)
	await t.finished
	book.set_open_visual(o)
	busy = false

func begin_turn(d: int):
	if busy or dirn != 0:
		return
	if (d > 0 and book.page + 2 >= book.pages.size()) or (d < 0 and book.page < 2):
		return
	dirn = d
	book.fill(2, book.page + 1 if d > 0 else book.page - 1)
	book.fill(3, book.page + 2 if d > 0 else book.page)
	turn = 0.0
	prev_turn = 0.0
	book.set_leaf_state(0.0 if d > 0 else 1.0, 0.0, 0.0, corner_bias)
	book.leaf.visible = true
	book.fill(1 if d > 0 else 0, book.page + 3 if d > 0 else book.page - 2)
	audio.play_page_flip(1.0)

func drag_turn(v: float):
	cur_vel = (v - prev_turn) * 60.0
	prev_turn = v
	turn = v
	var k_val = v if dirn > 0 else (1.0 - v)
	var curl_val = sin(v * PI) * 1.35 * float(dirn)
	book.set_leaf_state(k_val, curl_val, cur_vel, corner_bias)

func end_turn(done: bool):
	if busy or dirn == 0:
		return
	busy = true
	var t = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_method(drag_turn, turn, 1.0 if done else 0.0, 0.52)
	await t.finished
	if done:
		book.page += dirn * 2
	book.show_pages()
	_update_page_pill()
	await get_tree().process_frame
	book.leaf.visible = false
	dirn = 0
	cur_vel = 0.0
	busy = false

func _hit_book_plane(screen_pos: Vector2) -> Vector3:
	var p = Plane(Vector3.UP, 0.025).intersects_ray(cam.project_ray_origin(screen_pos), cam.project_ray_normal(screen_pos))
	return p if p != null else Vector3(99.0, 0.0, 99.0)

func _unhandled_input(e: InputEvent):
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
			if touches.size() == 1:
				touch_start = e.position
				moved = false
				var p = _hit_book_plane(e.position)
				on_page = opened and abs(p.x) < book.W and abs(p.z) < book.H * 0.52
				if on_page:
					corner_bias = clamp(p.z / (book.H * 0.5), -1.0, 1.0)
			else:
				moved = true
		else:
			touches.erase(e.index)
			if not touches.is_empty() or busy:
				return
			if dirn != 0:
				end_turn(turn > 0.24)
			elif not moved:
				var hp = _hit_book_plane(e.position)
				if not opened and hp.x > -0.2 and hp.x < book.W + 0.2 and abs(hp.z) < book.H * 0.56:
					set_open(true)
				elif on_page:
					begin_turn(1 if hp.x > 0.0 else -1)
					if dirn != 0:
						end_turn(true)
	elif e is InputEventScreenDrag:
		if touches.size() > 1:
			var before = touches.values()
			touches[e.index] = e.position
			var after = touches.values()
			var d0 = max(before[0].distance_to(before[1]), 1.0)
			var d1 = max(after[0].distance_to(after[1]), 1.0)
			target_dist = clamp(target_dist * d0 / d1, 1.8, 14.0)
			return
		touches[e.index] = e.position
		if e.position.distance_to(touch_start) > 12.0:
			moved = true
		if not moved:
			return
		if on_page:
			var dx = e.position.x - touch_start.x
			if dirn == 0:
				begin_turn(1 if dx < 0.0 else -1)
			if dirn != 0 and not busy:
				var prog = clamp(-dx * float(dirn) / max(get_viewport().get_visible_rect().size.x * 0.48, 100.0), 0.0, 1.0)
				drag_turn(prog)
		else:
			target_yaw -= e.relative.x * 0.0068
			target_pitch = clamp(target_pitch + e.relative.y * 0.0052, 0.10, 1.50)
	elif e is InputEventMouseButton and touches.is_empty():
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_dist = clamp(target_dist - 0.35, 1.8, 14.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_dist = clamp(target_dist + 0.35, 1.8, 14.0)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			mouse_drag = e.pressed
	elif e is InputEventMouseMotion and mouse_drag and touches.is_empty():
		target_yaw -= e.relative.x * 0.006
		target_pitch = clamp(target_pitch + e.relative.y * 0.005, 0.10, 1.50)

func _update_cam(weight: float):
	yaw = lerp(yaw, target_yaw, weight)
	pitch = lerp(pitch, target_pitch, weight)
	dist = lerp(dist, target_dist, weight)
	var focus = Vector3(0.0 if opened else book.W * 0.5, 0.05, 0.0)
	var off = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.position = focus + off
	cam.look_at(focus, Vector3.UP)

func _process(delta: float):
	clock += delta
	_update_cam(min(delta * 8.5, 1.0))

	if status_timer > 0.0:
		status_timer -= delta
		if status_timer < 1.2 and status_label != null:
			status_label.modulate.a = clamp(status_timer / 1.2, 0.0, 1.0)

	var dyaw = yaw - prev_yaw
	var dpitch = pitch - prev_pitch
	prev_yaw = yaw
	prev_pitch = pitch
	pfx.update_blur(dyaw * 0.45, -dpitch * 0.45)

	env_b.update(clock)
	book.update_ribbon(clock, opened)
	audio.update()
