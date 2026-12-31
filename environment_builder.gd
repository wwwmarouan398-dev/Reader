extends RefCounted

var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var bounce_page: OmniLight3D
var bounce_ground: OmniLight3D
var sky_fill: OmniLight3D
var reflection_probe: ReflectionProbe
var dapple_rig: Node3D
var dapple_base = Vector3(6.2, 8.8, 5.4)
var pollen: CPUParticles3D
var falling_leaves: CPUParticles3D
var leaf_mat: ShaderMaterial
var grass_mat: ShaderMaterial

func build(root: Node3D, tex):
	sky_mat = ProceduralSkyMaterial.new()
	var sky = Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 1.0
	env.glow_enabled = true
	env.glow_bloom = 0.14
	env.glow_intensity = 0.45
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_density = 0.009
	env.fog_sun_scatter = 0.35
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.18
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	var we = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 58.0
	sun.shadow_blur = 1.6
	sun.shadow_bias = 0.025
	sun.shadow_normal_bias = 1.1
	root.add_child(sun)

	# Fake GI bounced fill lights (smooth mobile radiosity)
	bounce_page = OmniLight3D.new()
	bounce_page.light_color = Color(1.0, 0.90, 0.72)
	bounce_page.light_energy = 0.65
	bounce_page.omni_range = 6.5
	bounce_page.omni_attenuation = 1.4
	bounce_page.position = Vector3(0.0, 1.35, 0.35)
	bounce_page.shadow_enabled = false
	root.add_child(bounce_page)

	bounce_ground = OmniLight3D.new()
	bounce_ground.light_color = Color(0.55, 0.76, 0.32)
	bounce_ground.light_energy = 0.48
	bounce_ground.omni_range = 10.0
	bounce_ground.position = Vector3(0.0, -1.65, 1.2)
	bounce_ground.shadow_enabled = false
	root.add_child(bounce_ground)

	sky_fill = OmniLight3D.new()
	sky_fill.light_color = Color(0.66, 0.80, 1.0)
	sky_fill.light_energy = 0.55
	sky_fill.omni_range = 16.0
	sky_fill.position = Vector3(-4.5, 4.0, -3.5)
	sky_fill.shadow_enabled = false
	root.add_child(sky_fill)

	_build_table(root, tex)
	_build_terrain(root, tex)
	_build_trees(root, tex)
	_build_grass_tufts(root)
	_build_wildflowers(root)
	_build_stones(root, tex)
	_build_dapple_canopy(root, tex)
	_build_air_particles(root, tex)

	reflection_probe = ReflectionProbe.new()
	reflection_probe.size = Vector3(16.0, 9.0, 16.0)
	reflection_probe.position = Vector3(0.0, 1.6, 0.0)
	reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	reflection_probe.interior = false
	reflection_probe.blend_distance = 4.0
	reflection_probe.intensity = 1.0
	root.add_child(reflection_probe)

	set_mood(0)

func set_mood(mood: int):
	if mood == 0:
		sky_mat.sky_top_color = Color(0.24, 0.50, 0.84)
		sky_mat.sky_horizon_color = Color(0.75, 0.86, 0.94)
		sky_mat.ground_bottom_color = Color(0.16, 0.24, 0.11)
		sky_mat.ground_horizon_color = Color(0.60, 0.72, 0.58)
		sky_mat.sun_angle_max = 18.0
		sun.rotation_degrees = Vector3(-40.0, -38.0, 0.0)
		sun.light_color = Color(1.0, 0.95, 0.84)
		sun.light_energy = 1.65
		env.fog_light_color = Color(0.79, 0.87, 0.94)
		env.fog_density = 0.0085
		env.tonemap_exposure = 1.05
		bounce_page.light_color = Color(1.0, 0.92, 0.75)
		bounce_page.light_energy = 0.65
	elif mood == 1:
		sky_mat.sky_top_color = Color(0.20, 0.36, 0.68)
		sky_mat.sky_horizon_color = Color(0.95, 0.68, 0.44)
		sky_mat.ground_bottom_color = Color(0.18, 0.15, 0.08)
		sky_mat.ground_horizon_color = Color(0.76, 0.56, 0.38)
		sky_mat.sun_angle_max = 26.0
		sun.rotation_degrees = Vector3(-22.0, -58.0, 0.0)
		sun.light_color = Color(1.0, 0.76, 0.48)
		sun.light_energy = 1.9
		env.fog_light_color = Color(0.95, 0.74, 0.54)
		env.fog_density = 0.013
		env.tonemap_exposure = 1.08
		bounce_page.light_color = Color(1.0, 0.74, 0.46)
		bounce_page.light_energy = 0.85
	else:
		sky_mat.sky_top_color = Color(0.45, 0.62, 0.78)
		sky_mat.sky_horizon_color = Color(0.86, 0.90, 0.90)
		sky_mat.ground_bottom_color = Color(0.20, 0.27, 0.20)
		sky_mat.ground_horizon_color = Color(0.76, 0.82, 0.78)
		sky_mat.sun_angle_max = 24.0
		sun.rotation_degrees = Vector3(-30.0, -24.0, 0.0)
		sun.light_color = Color(0.96, 0.96, 0.90)
		sun.light_energy = 1.25
		env.fog_light_color = Color(0.86, 0.90, 0.88)
		env.fog_density = 0.021
		env.tonemap_exposure = 1.04
		bounce_page.light_color = Color(0.92, 0.95, 0.98)
		bounce_page.light_energy = 0.55

	# Align overhead canopy shadow rig directly along sun vector
	dapple_base = sun.transform.basis.z.normalized() * 11.5
	if dapple_rig != null:
		dapple_rig.position = dapple_base

func set_realism(high: bool):
	bounce_page.visible = high
	bounce_ground.visible = high
	sky_fill.visible = high
	env.glow_enabled = high
	env.fog_enabled = high
	env.adjustment_enabled = high
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	dapple_rig.visible = high
	pollen.visible = high
	falling_leaves.visible = high

func update(t: float):
	if dapple_rig != null:
		dapple_rig.position.x = dapple_base.x + sin(t * 0.45) * 0.85
		dapple_rig.position.z = dapple_base.z + cos(t * 0.37) * 0.65
		dapple_rig.rotation.y = sin(t * 0.28) * 0.14

func _build_table(root: Node3D, tex):
	var table = Node3D.new()
	table.name = "GardenTable"
	root.add_child(table)
	var rng = RandomNumberGenerator.new()
	rng.seed = 42

	var brass = StandardMaterial3D.new()
	brass.albedo_color = Color(0.72, 0.56, 0.26)
	brass.metallic = 0.92
	brass.roughness = 0.28
	brass.normal_enabled = true
	brass.normal_texture = tex.brass_normal

	var plank_count = 8
	var plank_len = 5.8
	var plank_w = 0.39
	var plank_gap = 0.022
	var start_z = -((plank_count - 1) * (plank_w + plank_gap)) * 0.5
	for i in plank_count:
		var pm = StandardMaterial3D.new()
		var tint = Color(0.92, 0.86, 0.78).darkened(rng.randf_range(0.0, 0.16))
		pm.albedo_texture = tex.wood_albedo
		pm.albedo_color = tint
		pm.normal_enabled = true
		pm.normal_texture = tex.wood_normal
		pm.normal_scale = 0.85
		pm.roughness_texture = tex.wood_roughness
		pm.roughness = 0.72
		pm.clearcoat_enabled = true
		pm.clearcoat = 0.18
		pm.clearcoat_roughness = 0.42
		pm.uv1_scale = Vector3(1.8 + rng.randf_range(-0.2, 0.2), 1.0, 1.0)
		pm.uv1_offset = Vector3(rng.randf(), rng.randf(), 0.0)

		var b = BoxMesh.new()
		b.size = Vector3(plank_len, 0.095, plank_w)
		b.subdivide_width = 8
		b.subdivide_depth = 2
		var p = MeshInstance3D.new()
		p.mesh = b
		p.material_override = pm
		p.position = Vector3(0.0, -0.175 + rng.randf_range(-0.003, 0.003), start_z + i * (plank_w + plank_gap))
		p.rotation.y = rng.randf_range(-0.002, 0.002)
		table.add_child(p)

		for side in [-1.0, 1.0]:
			var bolt = MeshInstance3D.new()
			var bm = CylinderMesh.new()
			bm.top_radius = 0.022
			bm.bottom_radius = 0.024
			bm.height = 0.014
			bm.radial_segments = 12
			bolt.mesh = bm
			bolt.material_override = brass
			bolt.position = Vector3(side * 2.42, -0.123, start_z + i * (plank_w + plank_gap))
			table.add_child(bolt)

	var dark_wood = StandardMaterial3D.new()
	dark_wood.albedo_texture = tex.wood_albedo
	dark_wood.albedo_color = Color(0.55, 0.48, 0.40)
	dark_wood.normal_enabled = true
	dark_wood.normal_texture = tex.wood_normal
	dark_wood.roughness = 0.85

	for sz in [-1.25, 1.25]:
		var apron = MeshInstance3D.new()
		var ab = BoxMesh.new()
		ab.size = Vector3(4.95, 0.24, 0.14)
		apron.mesh = ab
		apron.material_override = dark_wood
		apron.position = Vector3(0.0, -0.34, sz)
		table.add_child(apron)

	for sx in [-2.38, 2.38]:
		var cross = MeshInstance3D.new()
		var cb = BoxMesh.new()
		cb.size = Vector3(0.16, 0.24, 2.7)
		cross.mesh = cb
		cross.material_override = dark_wood
		cross.position = Vector3(sx, -0.34, 0.0)
		table.add_child(cross)

		var stretcher = MeshInstance3D.new()
		var stb = BoxMesh.new()
		stb.size = Vector3(0.14, 0.12, 2.65)
		stretcher.mesh = stb
		stretcher.material_override = dark_wood
		stretcher.position = Vector3(sx, -1.75, 0.0)
		table.add_child(stretcher)

	var center_beam = MeshInstance3D.new()
	var cbm = BoxMesh.new()
	cbm.size = Vector3(4.85, 0.12, 0.16)
	center_beam.mesh = cbm
	center_beam.material_override = dark_wood
	center_beam.position = Vector3(0.0, -1.75, 0.0)
	table.add_child(center_beam)

	for lx in [-2.38, 2.38]:
		for lz in [-1.22, 1.22]:
			var leg = MeshInstance3D.new()
			var lm = CylinderMesh.new()
			lm.top_radius = 0.125
			lm.bottom_radius = 0.095
			lm.height = 2.45
			lm.radial_segments = 24
			leg.mesh = lm
			leg.material_override = dark_wood
			leg.position = Vector3(lx, -1.42, lz)
			table.add_child(leg)

	for j in 3:
		var seat = MeshInstance3D.new()
		var sb = BoxMesh.new()
		sb.size = Vector3(4.2, 0.08, 0.28)
		seat.mesh = sb
		seat.material_override = dark_wood
		seat.position = Vector3(0.0, -1.05, -2.55 - j * 0.31)
		table.add_child(seat)
	for blx in [-1.7, 1.7]:
		for blz in [-2.6, -3.15]:
			var bleg = MeshInstance3D.new()
			var blm = BoxMesh.new()
			blm.size = Vector3(0.11, 1.65, 0.11)
			bleg.mesh = blm
			bleg.material_override = dark_wood
			bleg.position = Vector3(blx, -1.85, blz)
			table.add_child(bleg)

func _terrain_height(x: float, z: float) -> float:
	var r = sqrt(x * x + z * z)
	var flat = smoothstep(5.0, 14.0, r)
	var hills = sin(x * 0.075) * cos(z * 0.068) * 3.1 + sin(x * 0.14 + z * 0.11) * 1.15
	return -2.58 + (hills + 0.65) * flat

func _build_terrain(root: Node3D, tex):
	var res = 54
	var size = 92.0
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for gz in res:
		for gx in res:
			var x0 = (float(gx) / float(res) - 0.5) * size
			var x1 = (float(gx + 1) / float(res) - 0.5) * size
			var z0 = (float(gz) / float(res) - 0.5) * size
			var z1 = (float(gz + 1) / float(res) - 0.5) * size
			var pts = [
				Vector3(x0, _terrain_height(x0, z0), z0),
				Vector3(x1, _terrain_height(x1, z0), z0),
				Vector3(x1, _terrain_height(x1, z1), z1),
				Vector3(x0, _terrain_height(x0, z1), z1),
			]
			var uvs = [
				Vector2(float(gx) / 3.0, float(gz) / 3.0),
				Vector2(float(gx + 1) / 3.0, float(gz) / 3.0),
				Vector2(float(gx + 1) / 3.0, float(gz + 1) / 3.0),
				Vector2(float(gx) / 3.0, float(gz + 1) / 3.0),
			]
			for idx in [0, 1, 2, 0, 2, 3]:
				var p = pts[idx]
				var dist = sqrt(p.x * p.x + p.z * p.z)
				var meadow_tint = Color(0.86, 0.94, 0.68).lerp(Color(0.58, 0.72, 0.42), clamp(dist / 36.0, 0.0, 1.0))
				st.set_color(meadow_tint)
				st.set_uv(uvs[idx])
				st.add_vertex(p)
	st.generate_normals()
	var gm = StandardMaterial3D.new()
	gm.vertex_color_use_as_albedo = true
	gm.albedo_texture = tex.grass_albedo
	gm.normal_enabled = true
	gm.normal_texture = tex.grass_normal
	gm.normal_scale = 1.2
	gm.roughness = 0.94
	var terr = MeshInstance3D.new()
	terr.mesh = st.commit()
	terr.material_override = gm
	terr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(terr)

func _build_trees(root: Node3D, tex):
	var bark = StandardMaterial3D.new()
	bark.albedo_texture = tex.bark_albedo
	bark.normal_enabled = true
	bark.normal_texture = tex.bark_normal
	bark.normal_scale = 1.35
	bark.roughness = 0.95
	bark.uv1_scale = Vector3(1.5, 4.0, 1.0)

	var lsh = Shader.new()
	lsh.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform float wind_strength = 0.16;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.45 + wp.x * 0.42 + wp.z * 0.36);
	float flutter = sin(TIME * 3.8 + wp.x * 2.1 + VERTEX.y * 2.4) * 0.035;
	float hmask = clamp((VERTEX.y + 1.0) * 0.5, 0.0, 1.0);
	VERTEX.x += (gust * wind_strength + flutter) * hmask;
	VERTEX.z += (cos(TIME * 1.1 + wp.z * 0.4) * wind_strength * 0.55) * hmask;
}
void fragment() {
	vec4 c = texture(leaf_tex, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = c.rgb;
	ROUGHNESS = 0.62;
	BACKLIGHT = c.rgb * vec3(0.55, 0.72, 0.24);
}
"""
	leaf_mat = ShaderMaterial.new()
	leaf_mat.shader = lsh
	leaf_mat.set_shader_parameter("leaf_tex", tex.leaf_cluster)

	var rng = RandomNumberGenerator.new()
	rng.seed = 9001
	var tree_root = Node3D.new()
	tree_root.name = "Forest"
	root.add_child(tree_root)

	for i in 26:
		var is_outer = i >= 11
		var ring_idx = i - 11 if is_outer else i
		var ring_total = 15 if is_outer else 11
		var angle = float(ring_idx) * TAU / float(ring_total) + rng.randf_range(-0.18, 0.18)
		var radius = rng.randf_range(17.5, 29.0) if is_outer else rng.randf_range(9.8, 14.5)
		var px = cos(angle) * radius
		var pz = sin(angle) * radius
		var py = _terrain_height(px, pz)
		var scale_h = rng.randf_range(0.9, 1.45)

		var tnode = Node3D.new()
		tnode.position = Vector3(px, py - 0.18, pz)
		tnode.rotation.y = rng.randf() * TAU
		tree_root.add_child(tnode)

		var trunk_h = 5.4 * scale_h
		var tr = MeshInstance3D.new()
		var trm = CylinderMesh.new()
		trm.top_radius = 0.19 * scale_h
		trm.bottom_radius = 0.42 * scale_h
		trm.height = trunk_h
		trm.radial_segments = 14
		tr.mesh = trm
		tr.material_override = bark
		tr.position = Vector3(0.0, trunk_h * 0.5, 0.0)
		tr.rotation.z = rng.randf_range(-0.07, 0.07)
		tnode.add_child(tr)

		for rfi in 3:
			var rfa = float(rfi) * TAU / 3.0 + rng.randf_range(-0.3, 0.3)
			var flare = MeshInstance3D.new()
			var fm = CylinderMesh.new()
			fm.top_radius = 0.11 * scale_h
			fm.bottom_radius = 0.24 * scale_h
			fm.height = 1.15 * scale_h
			fm.radial_segments = 8
			flare.mesh = fm
			flare.material_override = bark
			flare.position = Vector3(cos(rfa) * 0.28 * scale_h, 0.42 * scale_h, sin(rfa) * 0.28 * scale_h)
			flare.rotation = Vector3(sin(rfa) * 0.35, 0.0, -cos(rfa) * 0.35)
			tnode.add_child(flare)

		var limbs = 4 if is_outer else 5
		for bi in limbs:
			var ba = float(bi) * TAU / float(limbs) + rng.randf_range(-0.35, 0.35)
			var by = rng.randf_range(trunk_h * 0.56, trunk_h * 0.88)
			var blen = rng.randf_range(2.2, 3.6) * scale_h
			var br = MeshInstance3D.new()
			var bm = CylinderMesh.new()
			bm.top_radius = 0.06 * scale_h
			bm.bottom_radius = 0.14 * scale_h
			bm.height = blen
			bm.radial_segments = 8
			br.mesh = bm
			br.material_override = bark
			var dir = Vector3(cos(ba), 0.72, sin(ba)).normalized()
			br.position = Vector3(0.0, by, 0.0) + dir * (blen * 0.45)
			var tilt_axis = Vector3.UP.cross(dir)
			if tilt_axis.length() > 0.01:
				br.rotate(tilt_axis.normalized(), acos(clamp(Vector3.UP.dot(dir), -1.0, 1.0)))
			tnode.add_child(br)

			var tip_pos = Vector3(0.0, by, 0.0) + dir * (blen * 0.88)
			_add_leaf_fan(tnode, tip_pos, rng.randf_range(3.0, 4.3) * scale_h, rng)
			var mid_pos = Vector3(0.0, by, 0.0) + dir * (blen * 0.56) + Vector3(0.0, 0.4, 0.0)
			_add_leaf_fan(tnode, mid_pos, rng.randf_range(2.4, 3.3) * scale_h, rng)

		_add_leaf_fan(tnode, Vector3(0.0, trunk_h + 0.9 * scale_h, 0.0), rng.randf_range(3.8, 5.2) * scale_h, rng)
		_add_leaf_fan(tnode, Vector3(0.5 * scale_h, trunk_h + 0.2 * scale_h, -0.4 * scale_h), rng.randf_range(3.2, 4.0) * scale_h, rng)

func _add_leaf_fan(parent: Node3D, pos: Vector3, card_sz: float, rng: RandomNumberGenerator):
	for fi in 3:
		var qm = QuadMesh.new()
		qm.size = Vector2(card_sz, card_sz)
		var card = MeshInstance3D.new()
		card.mesh = qm
		card.material_override = leaf_mat
		card.position = pos + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.35, 0.35))
		card.rotation = Vector3(rng.randf_range(-0.5, 0.5), float(fi) * PI / 3.0 + rng.randf_range(-0.2, 0.2), rng.randf_range(-0.3, 0.3))
		parent.add_child(card)

func _build_grass_tufts(root: Node3D):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bi in 3:
		var a = float(bi) * TAU / 3.0
		var dx = cos(a)
		var dz = sin(a)
		var px = -dz * 0.045
		var pz = dx * 0.045
		var tip = Vector3(dx * 0.14, 0.52, dz * 0.14)
		st.set_color(Color(0.14, 0.28, 0.06))
		st.add_vertex(Vector3(-px, 0.0, -pz))
		st.set_color(Color(0.14, 0.28, 0.06))
		st.add_vertex(Vector3(px, 0.0, pz))
		st.set_color(Color(0.42, 0.62, 0.18))
		st.add_vertex(tip)
	st.generate_normals()
	var tuft_mesh = st.commit()

	var gsh = Shader.new()
	gsh.code = """shader_type spatial;
render_mode cull_disabled;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp(VERTEX.y * 2.0, 0.0, 1.0);
	float sway = sin(TIME * 1.9 + wp.x * 0.55 + wp.z * 0.48) * 0.14 * h * h;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.45;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.72;
}
"""
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = gsh

	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tuft_mesh
	mm.instance_count = 1300
	var rng = RandomNumberGenerator.new()
	rng.seed = 31415
	for i in mm.instance_count:
		var ang = rng.randf() * TAU
		var rad = sqrt(rng.randf()) * 21.0 + 2.6
		var gx = cos(ang) * rad
		var gz = sin(ang) * rad
		var gy = _terrain_height(gx, gz)
		var sc = rng.randf_range(0.65, 1.55)
		var basis = Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.45), sc))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(gx, gy - 0.04, gz)))

	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = grass_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

func _build_wildflowers(root: Node3D):
	var fm = SphereMesh.new()
	fm.radius = 0.055
	fm.height = 0.04
	fm.radial_segments = 6
	fm.rings = 4
	var fmat = StandardMaterial3D.new()
	fmat.albedo_color = Color(0.98, 0.88, 0.34)
	fmat.roughness = 0.65
	fmat.emission_enabled = true
	fmat.emission = Color(0.95, 0.78, 0.22)
	fmat.emission_energy_multiplier = 0.12

	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = fm
	mm.instance_count = 180
	var rng = RandomNumberGenerator.new()
	rng.seed = 2718
	for i in mm.instance_count:
		var ang = rng.randf() * TAU
		var rad = rng.randf_range(3.5, 18.0)
		var fx = cos(ang) * rad
		var fz = sin(ang) * rad
		var fy = _terrain_height(fx, fz) + rng.randf_range(0.24, 0.48)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(fx, fy, fz)))
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = fmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

func _build_stones(root: Node3D, tex):
	var smat = StandardMaterial3D.new()
	smat.albedo_texture = tex.stone_albedo
	smat.normal_enabled = true
	smat.normal_texture = tex.stone_normal
	smat.roughness = 0.90
	var rng = RandomNumberGenerator.new()
	rng.seed = 655
	for i in 12:
		var ang = rng.randf() * TAU
		var rad = rng.randf_range(4.8, 16.0)
		var sx = cos(ang) * rad
		var sz = sin(ang) * rad
		var sy = _terrain_height(sx, sz)
		var sm = SphereMesh.new()
		sm.radius = rng.randf_range(0.32, 0.78)
		sm.height = sm.radius * rng.randf_range(0.7, 1.1)
		sm.radial_segments = 14
		sm.rings = 8
		var s = MeshInstance3D.new()
		s.mesh = sm
		s.material_override = smat
		s.position = Vector3(sx, sy + sm.height * 0.14, sz)
		s.scale = Vector3(rng.randf_range(0.85, 1.4), 0.72, rng.randf_range(0.85, 1.35))
		s.rotation.y = rng.randf() * TAU
		root.add_child(s)

func _build_dapple_canopy(root: Node3D, tex):
	dapple_rig = Node3D.new()
	dapple_rig.position = dapple_base
	root.add_child(dapple_rig)
	var dmat = StandardMaterial3D.new()
	dmat.albedo_texture = tex.leaf_cluster
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	dmat.alpha_scissor_threshold = 0.45
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 8:
		var qm = QuadMesh.new()
		qm.size = Vector2(3.6, 3.6)
		var card = MeshInstance3D.new()
		card.mesh = qm
		card.material_override = dmat
		card.position = Vector3((float(i % 4) - 1.5) * 2.1, floor(float(i) / 4.0) * 0.65, sin(float(i) * 2.3) * 1.8)
		card.rotation_degrees = Vector3(82.0 + float(i % 3) * 6.0, float(i) * 44.0, 0.0)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		dapple_rig.add_child(card)

func _build_air_particles(root: Node3D, tex):
	pollen = CPUParticles3D.new()
	var qm = QuadMesh.new()
	qm.size = Vector2(0.055, 0.055)
	var pmat = StandardMaterial3D.new()
	pmat.albedo_texture = tex.sun_mote
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = pmat
	pollen.mesh = qm
	pollen.amount = 36
	pollen.lifetime = 8.0
	pollen.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	pollen.emission_box_extents = Vector3(5.0, 2.2, 4.5)
	pollen.direction = Vector3(1.0, 0.15, 0.25)
	pollen.spread = 35.0
	pollen.gravity = Vector3(0.03, -0.008, 0.01)
	pollen.initial_velocity_min = 0.08
	pollen.initial_velocity_max = 0.22
	pollen.position = Vector3(0.0, 1.8, 0.0)
	root.add_child(pollen)

	falling_leaves = CPUParticles3D.new()
	var lq = QuadMesh.new()
	lq.size = Vector2(0.18, 0.10)
	var lm = StandardMaterial3D.new()
	lm.albedo_color = Color(0.55, 0.62, 0.20)
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.roughness = 0.7
	lq.material = lm
	falling_leaves.mesh = lq
	falling_leaves.amount = 10
	falling_leaves.lifetime = 9.5
	falling_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	falling_leaves.emission_box_extents = Vector3(6.5, 1.0, 5.5)
	falling_leaves.direction = Vector3(1.0, -0.45, 0.35)
	falling_leaves.spread = 28.0
	falling_leaves.gravity = Vector3(0.18, -0.14, 0.04)
	falling_leaves.initial_velocity_min = 0.35
	falling_leaves.initial_velocity_max = 0.65
	falling_leaves.angular_velocity_min = -45.0
	falling_leaves.angular_velocity_max = 45.0
	falling_leaves.position = Vector3(-2.0, 4.8, 0.0)
	root.add_child(falling_leaves)
