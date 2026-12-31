extends RefCounted

var steam_main: CPUParticles3D
var steam_wisps: CPUParticles3D

func build(root: Node3D, tex):
	_build_coffee_set(root, tex, Vector3(2.12, -0.128, -0.78))
	_build_pen(root, tex, Vector3(2.08, -0.12, 0.62))
	_build_glasses(root, tex, Vector3(-2.08, -0.128, 0.56))
	_build_companion_book(root, tex, Vector3(-2.15, -0.128, -0.75))
	_build_table_leaves(root)

func _lathe_mesh(profile: PackedVector2Array, segs: int = 44) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var p0 = profile[i]
		var p1 = profile[i + 1]
		var v0 = float(i) / float(profile.size() - 1)
		var v1 = float(i + 1) / float(profile.size() - 1)
		for s in segs:
			var a0 = float(s) * TAU / float(segs)
			var a1 = float(s + 1) * TAU / float(segs)
			var u0 = float(s) / float(segs)
			var u1 = float(s + 1) / float(segs)
			var q00 = Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var q10 = Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var q11 = Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			var q01 = Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(q00)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(q10)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(q11)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(q00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(q11)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(q01)
	st.generate_normals()
	return st.commit()

func _build_coffee_set(root: Node3D, tex, at: Vector3):
	var set_node = Node3D.new()
	set_node.position = at
	root.add_child(set_node)

	var coaster_mat = StandardMaterial3D.new()
	coaster_mat.albedo_texture = tex.coaster_albedo
	coaster_mat.normal_enabled = true
	coaster_mat.normal_texture = tex.coaster_normal
	coaster_mat.roughness = 0.92
	var cm = CylinderMesh.new()
	cm.top_radius = 0.56
	cm.bottom_radius = 0.56
	cm.height = 0.022
	cm.radial_segments = 36
	var coaster = MeshInstance3D.new()
	coaster.mesh = cm
	coaster.material_override = coaster_mat
	coaster.position = Vector3(0.0, 0.011, 0.0)
	set_node.add_child(coaster)

	var china = StandardMaterial3D.new()
	china.albedo_color = Color(0.95, 0.92, 0.87)
	china.roughness = 0.14
	china.metallic = 0.02
	china.clearcoat_enabled = true
	china.clearcoat = 0.92
	china.clearcoat_roughness = 0.06
	china.cull_mode = BaseMaterial3D.CULL_DISABLED

	var saucer_prof = PackedVector2Array([
		Vector2(0.005, 0.024),
		Vector2(0.24, 0.024),
		Vector2(0.29, 0.036),
		Vector2(0.47, 0.088),
		Vector2(0.50, 0.098),
		Vector2(0.495, 0.106),
		Vector2(0.455, 0.096),
		Vector2(0.27, 0.052),
		Vector2(0.005, 0.048),
	])
	var saucer = MeshInstance3D.new()
	saucer.mesh = _lathe_mesh(saucer_prof, 44)
	saucer.material_override = china
	set_node.add_child(saucer)

	var cup_prof = PackedVector2Array([
		Vector2(0.005, 0.050),
		Vector2(0.18, 0.050),
		Vector2(0.21, 0.095),
		Vector2(0.255, 0.22),
		Vector2(0.285, 0.38),
		Vector2(0.305, 0.50),
		Vector2(0.312, 0.525),
		Vector2(0.298, 0.538),
		Vector2(0.278, 0.528),
		Vector2(0.265, 0.45),
		Vector2(0.24, 0.30),
		Vector2(0.19, 0.14),
		Vector2(0.005, 0.11),
	])
	var cup = MeshInstance3D.new()
	cup.mesh = _lathe_mesh(cup_prof, 44)
	cup.material_override = china
	set_node.add_child(cup)

	var gold = StandardMaterial3D.new()
	gold.albedo_color = Color(0.84, 0.67, 0.30)
	gold.metallic = 0.96
	gold.roughness = 0.20
	var rim = MeshInstance3D.new()
	var rt = TorusMesh.new()
	rt.inner_radius = 0.296
	rt.outer_radius = 0.314
	rt.rings = 32
	rt.ring_segments = 16
	rim.mesh = rt
	rim.material_override = gold
	rim.position = Vector3(0.0, 0.531, 0.0)
	set_node.add_child(rim)

	var handle = MeshInstance3D.new()
	var ht = TorusMesh.new()
	ht.inner_radius = 0.105
	ht.outer_radius = 0.155
	ht.rings = 28
	ht.ring_segments = 14
	handle.mesh = ht
	handle.material_override = china
	handle.position = Vector3(0.31, 0.315, 0.0)
	handle.rotation_degrees = Vector3(90.0, 0.0, -8.0)
	handle.scale = Vector3(0.95, 1.0, 1.15)
	set_node.add_child(handle)

	var crema_mat = StandardMaterial3D.new()
	crema_mat.albedo_texture = tex.crema_albedo
	crema_mat.roughness = 0.06
	crema_mat.metallic = 0.08
	crema_mat.clearcoat_enabled = true
	crema_mat.clearcoat = 1.0
	crema_mat.clearcoat_roughness = 0.03
	var coffee = MeshInstance3D.new()
	var coff_m = CylinderMesh.new()
	coff_m.top_radius = 0.268
	coff_m.bottom_radius = 0.262
	coff_m.height = 0.015
	coff_m.radial_segments = 36
	coffee.mesh = coff_m
	coffee.material_override = crema_mat
	coffee.position = Vector3(0.0, 0.455, 0.0)
	set_node.add_child(coffee)

	steam_main = CPUParticles3D.new()
	var sq = QuadMesh.new()
	sq.size = Vector2(0.32, 0.36)
	var smat = StandardMaterial3D.new()
	smat.albedo_texture = tex.steam_puff
	smat.albedo_color = Color(1.0, 0.99, 0.96, 0.44)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sq.material = smat
	steam_main.mesh = sq
	steam_main.amount = 28
	steam_main.lifetime = 3.2
	steam_main.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam_main.emission_sphere_radius = 0.14
	steam_main.direction = Vector3(0.18, 1.0, 0.05)
	steam_main.spread = 14.0
	steam_main.gravity = Vector3(0.09, 0.04, 0.02)
	steam_main.initial_velocity_min = 0.18
	steam_main.initial_velocity_max = 0.32
	steam_main.position = Vector3(0.0, 0.51, 0.0)
	set_node.add_child(steam_main)

	steam_wisps = CPUParticles3D.new()
	var sq2 = QuadMesh.new()
	sq2.size = Vector2(0.55, 0.55)
	var smat2 = smat.duplicate()
	smat2.albedo_color = Color(1.0, 0.98, 0.94, 0.22)
	sq2.material = smat2
	steam_wisps.mesh = sq2
	steam_wisps.amount = 16
	steam_wisps.lifetime = 4.6
	steam_wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam_wisps.emission_sphere_radius = 0.18
	steam_wisps.direction = Vector3(0.26, 1.0, 0.08)
	steam_wisps.spread = 22.0
	steam_wisps.gravity = Vector3(0.14, 0.03, 0.04)
	steam_wisps.initial_velocity_min = 0.14
	steam_wisps.initial_velocity_max = 0.26
	steam_wisps.position = Vector3(0.04, 0.85, 0.0)
	set_node.add_child(steam_wisps)

func _build_pen(root: Node3D, tex, at: Vector3):
	var pen = Node3D.new()
	pen.position = at
	pen.rotation_degrees = Vector3(0.0, 32.0, 0.0)
	root.add_child(pen)

	var body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.10, 0.16, 0.22)
	body_mat.roughness = 0.22
	body_mat.clearcoat_enabled = true
	body_mat.clearcoat = 0.85

	var brass = StandardMaterial3D.new()
	brass.albedo_color = Color(0.82, 0.65, 0.28)
	brass.metallic = 0.95
	brass.roughness = 0.20
	brass.normal_enabled = true
	brass.normal_texture = tex.brass_normal

	var barrel = MeshInstance3D.new()
	var bm = CylinderMesh.new()
	bm.top_radius = 0.033
	bm.bottom_radius = 0.028
	bm.height = 0.86
	bm.radial_segments = 16
	barrel.mesh = bm
	barrel.material_override = body_mat
	barrel.rotation_degrees.z = 90.0
	barrel.position.y = 0.032
	pen.add_child(barrel)

	var band = MeshInstance3D.new()
	var bam = CylinderMesh.new()
	bam.top_radius = 0.036
	bam.bottom_radius = 0.036
	bam.height = 0.06
	band.mesh = bam
	band.material_override = brass
	band.rotation_degrees.z = 90.0
	band.position = Vector3(0.22, 0.032, 0.0)
	pen.add_child(band)

	var nib = MeshInstance3D.new()
	var nm = CylinderMesh.new()
	nm.top_radius = 0.004
	nm.bottom_radius = 0.026
	nm.height = 0.16
	nib.mesh = nm
	nib.material_override = brass
	nib.rotation_degrees.z = -90.0
	nib.position = Vector3(0.51, 0.028, 0.0)
	pen.add_child(nib)

func _build_glasses(root: Node3D, tex, at: Vector3):
	var gnode = Node3D.new()
	gnode.position = at
	gnode.rotation_degrees = Vector3(0.0, -26.0, 0.0)
	root.add_child(gnode)

	var brass = StandardMaterial3D.new()
	brass.albedo_color = Color(0.76, 0.58, 0.24)
	brass.metallic = 0.94
	brass.roughness = 0.22
	brass.normal_enabled = true
	brass.normal_texture = tex.brass_normal

	var lens_mat = StandardMaterial3D.new()
	lens_mat.albedo_color = Color(0.86, 0.95, 1.0, 0.22)
	lens_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens_mat.roughness = 0.03
	lens_mat.metallic = 0.15
	lens_mat.clearcoat_enabled = true
	lens_mat.clearcoat = 1.0
	lens_mat.clearcoat_roughness = 0.02

	for sx in [-0.21, 0.21]:
		var frame = MeshInstance3D.new()
		var ft = TorusMesh.new()
		ft.inner_radius = 0.135
		ft.outer_radius = 0.152
		ft.rings = 28
		ft.ring_segments = 12
		frame.mesh = ft
		frame.material_override = brass
		frame.position = Vector3(sx, 0.022, 0.0)
		gnode.add_child(frame)

		var lens = MeshInstance3D.new()
		var lm = CylinderMesh.new()
		lm.top_radius = 0.138
		lm.bottom_radius = 0.138
		lm.height = 0.008
		lm.radial_segments = 24
		lens.mesh = lm
		lens.material_override = lens_mat
		lens.position = Vector3(sx, 0.022, 0.0)
		gnode.add_child(lens)

	var bridge = MeshInstance3D.new()
	var br = CylinderMesh.new()
	br.top_radius = 0.011
	br.bottom_radius = 0.011
	br.height = 0.14
	bridge.mesh = br
	bridge.material_override = brass
	bridge.rotation_degrees.z = 90.0
	bridge.position = Vector3(0.0, 0.022, -0.02)
	gnode.add_child(bridge)

	for sx in [-0.36, 0.36]:
		var arm = MeshInstance3D.new()
		var am = CylinderMesh.new()
		am.top_radius = 0.009
		am.bottom_radius = 0.009
		am.height = 0.56
		arm.mesh = am
		arm.material_override = brass
		arm.rotation_degrees.x = 90.0
		arm.position = Vector3(sx, 0.022, -0.28)
		gnode.add_child(arm)

func _build_companion_book(root: Node3D, tex, at: Vector3):
	var b = Node3D.new()
	b.position = at
	b.rotation_degrees = Vector3(0.0, 18.0, 0.0)
	root.add_child(b)

	var cover_m = StandardMaterial3D.new()
	cover_m.albedo_texture = tex.leather_albedo
	cover_m.albedo_color = Color(0.24, 0.36, 0.25)
	cover_m.normal_enabled = true
	cover_m.normal_texture = tex.leather_normal
	cover_m.roughness = 0.62

	var edge_m = StandardMaterial3D.new()
	edge_m.albedo_texture = tex.page_edge_albedo
	edge_m.normal_enabled = true
	edge_m.normal_texture = tex.page_edge_normal
	edge_m.roughness = 0.85

	var cb = MeshInstance3D.new()
	var cbm = BoxMesh.new()
	cbm.size = Vector3(0.76, 0.14, 1.08)
	cb.mesh = cbm
	cb.material_override = cover_m
	cb.position = Vector3(0.0, 0.07, 0.0)
	b.add_child(cb)

	var pg = MeshInstance3D.new()
	var pgm = BoxMesh.new()
	pgm.size = Vector3(0.72, 0.105, 1.02)
	pg.mesh = pgm
	pg.material_override = edge_m
	pg.position = Vector3(0.022, 0.07, 0.0)
	b.add_child(pg)

func _build_table_leaves(root: Node3D):
	var positions = [Vector3(-1.82, -0.123, -0.12), Vector3(1.75, -0.123, 0.18), Vector3(2.42, -0.123, 1.15)]
	var cols = [Color(0.58, 0.42, 0.14), Color(0.32, 0.48, 0.16), Color(0.68, 0.34, 0.12)]
	for i in positions.size():
		var lm = StandardMaterial3D.new()
		lm.albedo_color = cols[i]
		lm.roughness = 0.72
		lm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var q = QuadMesh.new()
		q.size = Vector2(0.24, 0.12)
		var leaf = MeshInstance3D.new()
		leaf.mesh = q
		leaf.material_override = lm
		leaf.position = positions[i]
		leaf.rotation_degrees = Vector3(-90.0, float(i) * 67.0 + 18.0, 0.0)
		root.add_child(leaf)
