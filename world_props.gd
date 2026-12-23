class_name WorldProps
extends Node3D
## Tudo que decora o mundo: floresta, rochas, vila de Natal, lago e castelo.
## Árvores ficam em MultiMesh por "chunk" (bom para o navegador) e as colisões
## são formas simples agrupadas por chunk.

const CHUNK := 64.0

var _t: Terrain
var _rng := RandomNumberGenerator.new()
var _vc_mat: StandardMaterial3D
var _tree_mesh: ArrayMesh
var _chunk_bodies := {}
var _mats := {}
var _light_xf: Array[Transform3D] = []
var _light_col: Array[Color] = []
var _obstacles: Array[Vector3] = []   # (x, z, raio) de árvores e rochas

const WOOD := Color(0.35, 0.22, 0.13)
const STONE := Color(0.62, 0.66, 0.76)


func build(terrain: Terrain) -> void:
	_t = terrain
	_rng.seed = 1225
	_vc_mat = StandardMaterial3D.new()
	_vc_mat.vertex_color_use_as_albedo = true
	_vc_mat.roughness = 1.0
	_tree_mesh = _make_tree_mesh()
	_build_forest()
	_build_rocks()
	_build_village()
	_build_lake()
	_build_castle()
	_flush_lights()


# ---------------------------------------------------------------- helpers

## Verdadeiro se não há árvore ou rocha a menos de `margin` metros do ponto.
func is_clear(x: float, z: float, margin: float = 1.5) -> bool:
	for o in _obstacles:
		if Vector2(x - o.x, z - o.y).length() < o.z + margin:
			return false
	return true


## Procura, em espiral, o ponto livre mais próximo de (x, z).
func find_clear(x: float, z: float, margin: float = 1.5) -> Vector2:
	if is_clear(x, z, margin):
		return Vector2(x, z)
	for ring in range(1, 12):
		for k in 12:
			var a := TAU * float(k) / 12.0
			var px := x + cos(a) * ring * 1.5
			var pz := z + sin(a) * ring * 1.5
			if is_clear(px, pz, margin):
				return Vector2(px, pz)
	return Vector2(x, z)


func _mat(color: Color, unshaded := false) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), unshaded]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, unshaded := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color, unshaded)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, color: Color, unshaded := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = height
	cm.radial_segments = 12
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = _mat(color, unshaded)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, unshaded := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = _mat(color, unshaded)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _solid_box(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	parent.add_child(body)


func _solid_cyl(parent: Node3D, radius: float, height: float, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = height
	cs.shape = s
	body.add_child(cs)
	parent.add_child(body)


func _chunk_body(x: float, z: float) -> StaticBody3D:
	var key := Vector2i(floori((x + Terrain.HALF) / CHUNK), floori((z + Terrain.HALF) / CHUNK))
	if not _chunk_bodies.has(key):
		var b := StaticBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		add_child(b)
		_chunk_bodies[key] = b
	return _chunk_bodies[key]


func _add_shape(body: StaticBody3D, shape: Shape3D, xf: Transform3D) -> void:
	var oid := body.create_shape_owner(body)
	body.shape_owner_add_shape(oid, shape)
	body.shape_owner_set_transform(oid, xf)


func _add_light(pos: Vector3, color: Color, s := 1.0) -> void:
	_light_xf.append(Transform3D(Basis().scaled(Vector3(s, s, s)), pos))
	_light_col.append(color)


func _flush_lights() -> void:
	if _light_xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	sm.radial_segments = 6
	sm.rings = 3
	mm.mesh = sm
	mm.instance_count = _light_xf.size()
	for i in _light_xf.size():
		mm.set_instance_transform(i, _light_xf[i])
		mm.set_instance_color(i, _light_col[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	mmi.material_override = m
	add_child(mmi)


# ----------------------------------------------------------- tree meshes

func _tinted(mesh: PrimitiveMesh, extent_y: float, offset: Vector3, c_bottom: Color, c_top: Color) -> Array:
	var arrays := mesh.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	cols.resize(verts.size())
	for i in verts.size():
		var t := clampf(verts[i].y / extent_y + 0.5, 0.0, 1.0)
		cols[i] = c_bottom.lerp(c_top, smoothstep(0.3, 1.0, t))
		verts[i] += offset
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	return arrays


func _cone(radius: float, height: float, y_center: float) -> Array:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 8
	cm.rings = 1
	cm.cap_top = false
	return _tinted(cm, height, Vector3(0, y_center, 0), Color(0.07, 0.25, 0.17), Color(0.92, 0.96, 1.0))


func _merge_arrays(list: Array) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for a in list:
		var base := verts.size()
		verts.append_array(a[Mesh.ARRAY_VERTEX])
		normals.append_array(a[Mesh.ARRAY_NORMAL])
		cols.append_array(a[Mesh.ARRAY_COLOR])
		var src: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for j in src:
			idx.append(j + base)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = cols
	out[Mesh.ARRAY_INDEX] = idx
	return out


func _make_tree_mesh() -> ArrayMesh:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.32
	trunk.height = 1.7
	trunk.radial_segments = 6
	trunk.rings = 1
	var trunk_col := Color(0.30, 0.20, 0.12)
	var parts: Array = []
	parts.append(_tinted(trunk, 1.7, Vector3(0, 0.85, 0), trunk_col, trunk_col))
	parts.append(_cone(1.9, 2.4, 2.4))
	parts.append(_cone(1.5, 2.2, 3.7))
	parts.append(_cone(1.0, 2.0, 4.9))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _merge_arrays(parts))
	mesh.surface_set_material(0, _vc_mat)
	return mesh


# ----------------------------------------------------------------- forest

func _build_forest() -> void:
	var shape := CylinderShape3D.new()
	shape.radius = 0.55
	shape.height = 4.0
	var noise := FastNoiseLite.new()
	noise.seed = 99
	noise.frequency = 0.012
	var chunks := {}
	var placed := 0
	var attempts := 0
	while placed < 1400 and attempts < 9000:
		attempts += 1
		var x := _rng.randf_range(-Terrain.HALF + 6.0, Terrain.HALF - 6.0)
		var z := _rng.randf_range(-Terrain.HALF + 6.0, Terrain.HALF - 6.0)
		if _t.village_dist(x, z) < Terrain.VILLAGE_RADIUS * 1.1:
			continue
		if _t.lake_dist(x, z) < Terrain.LAKE_RADIUS:
			continue
		if _t.castle_dist(x, z) < 42.0:
			continue
		if _t.clearing_dist(x, z) < Terrain.CLEARING_RADIUS + 4.0:
			continue
		var h := _t.height_at(x, z)
		if h > 30.0:
			continue
		if noise.get_noise_2d(x, z) < -0.1 and _rng.randf() > 0.06:
			continue
		var s := _rng.randf_range(0.85, 1.7)
		var sy := s * _rng.randf_range(0.9, 1.2)
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, sy, s))
		var xf := Transform3D(basis, Vector3(x, h - 0.1, z))
		var key := Vector2i(floori((x + Terrain.HALF) / CHUNK), floori((z + Terrain.HALF) / CHUNK))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(xf)
		_add_shape(_chunk_body(x, z), shape, Transform3D(Basis(), Vector3(x, h + 2.0, z)))
		_obstacles.append(Vector3(x, z, 1.2))
		placed += 1

	for key in chunks:
		var list: Array = chunks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _tree_mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


func _build_rocks() -> void:
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 2.0
	rock_mesh.radial_segments = 8
	rock_mesh.rings = 5
	var xfs: Array[Transform3D] = []
	var guard := 0
	while xfs.size() < 170 and guard < 4000:
		guard += 1
		var x := _rng.randf_range(-Terrain.HALF + 12.0, Terrain.HALF - 12.0)
		var z := _rng.randf_range(-Terrain.HALF + 12.0, Terrain.HALF - 12.0)
		if _t.village_dist(x, z) < 55.0:
			continue
		if _t.lake_dist(x, z) < Terrain.LAKE_RADIUS * 0.9:
			continue
		if _t.castle_dist(x, z) < 40.0:
			continue
		if _t.clearing_dist(x, z) < Terrain.CLEARING_RADIUS + 4.0:
			continue
		var h := _t.height_at(x, z)
		if h > 28.0:
			continue
		var s := _rng.randf_range(0.7, 2.4)
		var scl := Vector3(s, s * _rng.randf_range(0.55, 0.9), s * _rng.randf_range(0.8, 1.2))
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(scl)
		xfs.append(Transform3D(basis, Vector3(x, h + s * 0.15, z)))
		_obstacles.append(Vector3(x, z, s * 0.9))
		var sh := SphereShape3D.new()
		sh.radius = s * 0.85
		_add_shape(_chunk_body(x, z), sh, Transform3D(Basis(), Vector3(x, h + s * 0.25, z)))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = rock_mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat(Color(0.52, 0.57, 0.68))
	add_child(mmi)


# ---------------------------------------------------------------- village

func _build_village() -> void:
	_build_big_tree()
	_build_houses()
	_build_stalls()
	_build_lamps()
	_build_campfire()
	_build_signposts()


func _build_big_tree() -> void:
	var root := Node3D.new()
	add_child(root)
	var mi := MeshInstance3D.new()
	mi.mesh = _tree_mesh
	mi.scale = Vector3(3.2, 3.2, 3.2)
	root.add_child(mi)
	_solid_cyl(root, 1.4, 8.0, Vector3(0, 4.0, 0))
	_sphere(root, 0.9, Vector3(0, 19.6, 0), Color(1.0, 0.85, 0.35), true)

	var palette := [
		Color(0.95, 0.15, 0.20), Color(1.0, 0.82, 0.30), Color(0.25, 0.55, 1.0),
		Color(0.30, 0.95, 0.60), Color(1.0, 0.50, 0.85),
	]
	for i in 60:
		var y := _rng.randf_range(4.4, 17.8)
		var rad := maxf(0.4, 6.0 * (1.0 - (y - 3.9) / 15.0)) + 0.25
		var a := _rng.randf() * TAU
		_add_light(Vector3(cos(a) * rad, y, sin(a) * rad), palette[_rng.randi() % palette.size()], 2.4)
	for i in 150:
		var y := _rng.randf_range(4.2, 18.0)
		var rad := maxf(0.4, 6.0 * (1.0 - (y - 3.9) / 15.0)) + 0.2
		var a := _rng.randf() * TAU
		_add_light(Vector3(cos(a) * rad, y, sin(a) * rad), Color(1.0, 0.92, 0.65), 1.1)

	var light := OmniLight3D.new()
	light.position = Vector3(0, 7.0, 0)
	light.light_color = Color(1.0, 0.78, 0.5)
	light.light_energy = 1.8
	light.omni_range = 34.0
	root.add_child(light)

	for i in 11:
		var a := TAU * i / 11.0 + _rng.randf_range(-0.2, 0.2)
		var r := _rng.randf_range(4.0, 7.2)
		var gs := _rng.randf_range(0.7, 1.4)
		var g := Node3D.new()
		g.position = Vector3(cos(a) * r, gs * 0.5, sin(a) * r)
		g.rotation.y = _rng.randf() * TAU
		root.add_child(g)
		var gcol: Color = palette[_rng.randi() % palette.size()]
		_box(g, Vector3(gs, gs, gs), Vector3.ZERO, gcol)
		_box(g, Vector3(gs * 1.02, gs * 1.02, gs * 0.18), Vector3.ZERO, Color(1.0, 0.95, 0.8))
		_box(g, Vector3(gs * 0.18, gs * 1.02, gs * 1.02), Vector3.ZERO, Color(1.0, 0.95, 0.8))


func _build_houses() -> void:
	var walls := [
		Color(0.80, 0.66, 0.48), Color(0.70, 0.42, 0.32), Color(0.45, 0.55, 0.68),
		Color(0.50, 0.62, 0.50), Color(0.56, 0.40, 0.28),
	]
	for i in 12:
		var a := TAU * i / 12.0 + _rng.randf_range(-0.08, 0.08)
		var r := _rng.randf_range(25.0, 31.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		p.y = _t.height_at(p.x, p.z)
		var size := Vector3(_rng.randf_range(7.0, 9.5), _rng.randf_range(3.6, 4.6), _rng.randf_range(6.0, 7.5))
		_build_house(p, size, walls[i % walls.size()])


func _build_house(pos: Vector3, size: Vector3, wall: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = atan2(-pos.x, -pos.z)   # porta voltada para o centro
	add_child(root)
	var w := size.x
	var h := size.y
	var d := size.z

	_box(root, Vector3(w, h + 1.5, d), Vector3(0, (h - 1.5) * 0.5, 0), wall)
	_solid_box(root, Vector3(w, h + 1.5, d), Vector3(0, (h - 1.5) * 0.5, 0))

	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(w + 1.2, 2.4, d + 1.2)
	roof.mesh = pm
	roof.material_override = _mat(Color(0.86, 0.90, 0.97))
	roof.position = Vector3(0, h + 1.2, 0)
	root.add_child(roof)
	_box(root, Vector3(w + 1.3, 0.18, 0.18), Vector3(0, h + 0.05, d * 0.5 + 0.6), WOOD)
	_box(root, Vector3(w + 1.3, 0.18, 0.18), Vector3(0, h + 0.05, -d * 0.5 - 0.6), WOOD)

	# Porta, guirlanda e janelas acesas.
	_box(root, Vector3(1.2, 2.1, 0.15), Vector3(0, 1.05, d * 0.5 + 0.03), Color(0.25, 0.14, 0.08))
	var wreath := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22
	tm.outer_radius = 0.40
	wreath.mesh = tm
	wreath.material_override = _mat(Color(0.10, 0.40, 0.20))
	wreath.rotation_degrees = Vector3(90, 0, 0)
	wreath.position = Vector3(0, 1.75, d * 0.5 + 0.14)
	root.add_child(wreath)
	_box(root, Vector3(0.2, 0.16, 0.06), Vector3(0, 1.4, d * 0.5 + 0.16), Color(0.85, 0.1, 0.15))
	for sx in [-1.0, 1.0]:
		var wx: float = sx * w * 0.3
		_box(root, Vector3(1.15, 1.15, 0.1), Vector3(wx, h * 0.55, d * 0.5 + 0.01), WOOD)
		_box(root, Vector3(0.9, 0.9, 0.12), Vector3(wx, h * 0.55, d * 0.5 + 0.03), Color(1.0, 0.78, 0.42), true)

	# Chaminé.
	_box(root, Vector3(0.8, 1.8, 0.8), Vector3(w * 0.25, h + 1.6, -d * 0.2), STONE)
	_box(root, Vector3(0.95, 0.15, 0.95), Vector3(w * 0.25, h + 2.55, -d * 0.2), Color(0.95, 0.97, 1.0))

	# Pisca-pisca no beiral.
	var n := int(w / 0.8)
	var cols := [Color(1.0, 0.25, 0.25), Color(1.0, 0.85, 0.35), Color(0.35, 0.8, 1.0), Color(0.4, 1.0, 0.55)]
	for k in n + 1:
		var f := float(k) / float(n)
		var x := -w * 0.5 - 0.5 + (w + 1.0) * f
		var sag := -sin(f * PI) * 0.12
		_add_light(root.transform * Vector3(x, h - 0.05 + sag, d * 0.5 + 0.62), cols[k % cols.size()], 1.3)


func _build_stalls() -> void:
	var blue := Color(0.10, 0.25, 0.60)
	var red := Color(0.75, 0.10, 0.15)
	var white := Color(0.96, 0.96, 0.98)
	for i in 4:
		var a := deg_to_rad(45.0 + 90.0 * i)
		var p := Vector3(cos(a) * 13.5, 0.0, sin(a) * 13.5)
		var root := Node3D.new()
		root.position = p
		root.rotation.y = atan2(-p.x, -p.z)
		add_child(root)
		_box(root, Vector3(3.4, 1.0, 1.4), Vector3(0, 0.5, 0), Color(0.50, 0.34, 0.22))
		_solid_box(root, Vector3(3.4, 1.0, 1.4), Vector3(0, 0.5, 0))
		for sx in [-1.6, 1.6]:
			_box(root, Vector3(0.12, 2.6, 0.12), Vector3(sx, 1.3, 0.6), WOOD)
			_box(root, Vector3(0.12, 2.6, 0.12), Vector3(sx, 1.3, -0.6), WOOD)
		var stripes: Array = [blue, red, white] if i == 0 else [red, white]
		for s in 8:
			var sc: Color = stripes[s % stripes.size()]
			var st := _box(root, Vector3(0.43, 0.08, 2.0), Vector3(-1.5 + 0.43 * s, 2.75, 0.0), sc)
			st.rotation.x = 0.2
		match i:
			1:
				var bread := Color(0.74, 0.50, 0.26)
				for k in 5:
					var loaf := MeshInstance3D.new()
					var cm := CapsuleMesh.new()
					cm.radius = 0.12
					cm.height = 0.5
					loaf.mesh = cm
					loaf.material_override = _mat(bread)
					loaf.rotation_degrees = Vector3(0, 0, 90)
					loaf.position = Vector3(-1.0 + 0.4 * k, 1.14, _rng.randf_range(-0.25, 0.25))
					root.add_child(loaf)
				_box(root, Vector3(0.4, 0.5, 0.25), Vector3(1.3, 1.25, 0.0), Color(0.86, 0.78, 0.6))
			2:
				for k in 4:
					_box(root, Vector3(0.4, 0.4, 0.4), Vector3(-1.1 + 0.7 * k, 1.2, 0.0), Color(0.75, 0.15, 0.2) if k % 2 == 0 else Color(0.2, 0.5, 0.3))
			3:
				for k in 4:
					_sphere(root, 0.16, Vector3(-1.0 + 0.65 * k, 1.16, 0.0), Color(1.0, 0.85, 0.4), true)


func _build_lamps() -> void:
	for i in 8:
		var a := TAU * i / 8.0 + TAU / 16.0
		var p := Vector3(cos(a) * 18.5, 0.0, sin(a) * 18.5)
		var root := Node3D.new()
		root.position = p
		add_child(root)
		_cyl(root, 0.07, 0.10, 3.4, Vector3(0, 1.7, 0), Color(0.15, 0.13, 0.15))
		_sphere(root, 0.3, Vector3(0, 3.6, 0), Color(1.0, 0.82, 0.45), true)
		_solid_cyl(root, 0.15, 3.4, Vector3(0, 1.7, 0))


func _build_campfire() -> void:
	var root := Node3D.new()
	root.position = Vector3(10.5, 0.0, 0.0)
	add_child(root)
	for i in 8:
		var a := TAU * i / 8.0
		_sphere(root, 0.24, Vector3(cos(a) * 0.75, 0.15, sin(a) * 0.75), Color(0.45, 0.48, 0.55))
	for i in 3:
		var log_mi := _cyl(root, 0.12, 0.12, 1.2, Vector3(0, 0.3, 0), Color(0.30, 0.18, 0.10))
		log_mi.rotation_degrees = Vector3(80, i * 60.0, 0)
	_cyl(root, 0.0, 0.45, 1.1, Vector3(0, 0.85, 0), Color(1.0, 0.55, 0.15), true)
	_cyl(root, 0.0, 0.25, 0.8, Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.35), true)
	_solid_cyl(root, 1.0, 1.0, Vector3(0, 0.5, 0))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.3, 0)
	light.light_color = Color(1.0, 0.55, 0.25)
	light.light_energy = 2.0
	light.omni_range = 16.0
	root.add_child(light)


func _build_signposts() -> void:
	var targets := [
		{"text": "Lago do Inverno", "dir": Terrain.LAKE_CENTER.normalized()},
		{"text": "Castelo das Luzes", "dir": Terrain.CASTLE_CENTER.normalized()},
		{"text": "Floresta dos Sussurros", "dir": Vector2(-0.3, 1.0).normalized()},
	]
	for t in targets:
		var d: Vector2 = t["dir"]
		var p := Vector3(d.x * 46.0, 0.0, d.y * 46.0)
		p.y = _t.height_at(p.x, p.z)
		var root := Node3D.new()
		root.position = p
		root.rotation.y = atan2(-p.x, -p.z)   # texto voltado para a vila
		add_child(root)
		_box(root, Vector3(0.25, 3.0, 0.25), Vector3(0, 1.4, 0), WOOD)
		_box(root, Vector3(4.6, 1.0, 0.18), Vector3(0, 2.7, 0.1), Color(0.55, 0.38, 0.24))
		var l := Label3D.new()
		l.text = t["text"]
		l.font_size = 64
		l.pixel_size = 0.0055
		l.modulate = Color(1.0, 0.95, 0.85)
		l.outline_size = 10
		l.position = Vector3(0, 2.7, 0.21)
		root.add_child(l)
		_solid_cyl(root, 0.2, 3.0, Vector3(0, 1.4, 0))


# ------------------------------------------------------------------- lake

func _build_lake() -> void:
	var c := Terrain.LAKE_CENTER
	for i in 24:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(8.0, 46.0)
		var x := c.x + cos(a) * r
		var z := c.y + sin(a) * r
		var pm := PrismMesh.new()
		pm.size = Vector3(0.9, _rng.randf_range(1.6, 4.0), 0.9)
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = _mat(Color(0.65, 0.92, 1.0), true)
		mi.position = Vector3(x, _t.height_at(x, z) + pm.size.y * 0.4, z)
		mi.rotation = Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf() * TAU, _rng.randf_range(-0.25, 0.25))
		add_child(mi)

	# Cantinho da margem norte: banco para duas pessoas e lanternas.
	var bp := Vector3(c.x, 0.0, c.y - 47.0)
	bp.y = _t.height_at(bp.x, bp.z)
	var bench := Node3D.new()
	bench.position = bp
	bench.rotation.y = atan2(-(bp.x - c.x), -(bp.z - c.y))
	add_child(bench)
	_box(bench, Vector3(2.2, 0.12, 0.6), Vector3(0, 0.55, 0), WOOD)
	_box(bench, Vector3(2.2, 0.7, 0.1), Vector3(0, 0.95, -0.28), WOOD)
	_box(bench, Vector3(0.12, 0.55, 0.5), Vector3(-1.0, 0.27, 0), WOOD)
	_box(bench, Vector3(0.12, 0.55, 0.5), Vector3(1.0, 0.27, 0), WOOD)
	_solid_box(bench, Vector3(2.2, 1.0, 0.7), Vector3(0, 0.5, 0))
	for sx in [-2.4, 2.4]:
		_cyl(bench, 0.06, 0.08, 2.6, Vector3(sx, 1.3, 0), Color(0.15, 0.13, 0.15))
		_sphere(bench, 0.25, Vector3(sx, 2.7, 0), Color(1.0, 0.80, 0.45), true)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.6, 0)
	light.light_color = Color(1.0, 0.75, 0.45)
	light.light_energy = 1.4
	light.omni_range = 14.0
	bench.add_child(light)

	# Casinha de pescador na margem oeste.
	var hp := Vector3(c.x - 62.0, 0.0, c.y + 5.0)
	hp.y = _t.height_at(hp.x, hp.z)
	_build_house(hp, Vector3(6.0, 3.4, 5.5), Color(0.45, 0.55, 0.68))


# ----------------------------------------------------------------- castle
# Por enquanto é paisagem: dá para chegar até as muralhas, mas ainda não há interior.

func _build_castle() -> void:
	var c := Terrain.CASTLE_CENTER
	var root := Node3D.new()
	root.position = Vector3(c.x, Terrain.CASTLE_HEIGHT, c.y)
	root.rotation.y = atan2(-c.x, -c.y)
	add_child(root)
	var roof_red := Color(0.62, 0.12, 0.16)
	var roof_blue := Color(0.15, 0.28, 0.55)
	var glow := Color(1.0, 0.80, 0.45)

	_box(root, Vector3(16, 24, 14), Vector3(0, 10, 0), STONE)
	_solid_box(root, Vector3(16, 24, 14), Vector3(0, 10, 0))
	var keep_roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(17, 7, 15)
	keep_roof.mesh = pm
	keep_roof.material_override = _mat(roof_red)
	keep_roof.position = Vector3(0, 25.5, 0)
	root.add_child(keep_roof)

	var corners := [Vector3(-14, 0, -12), Vector3(14, 0, -12), Vector3(-14, 0, 12), Vector3(14, 0, 12)]
	for i in corners.size():
		var cp: Vector3 = corners[i]
		_cyl(root, 3.2, 3.4, 30.0, cp + Vector3(0, 13, 0), STONE)
		_solid_cyl(root, 3.4, 30.0, cp + Vector3(0, 13, 0))
		_cyl(root, 0.0, 4.4, 7.0, cp + Vector3(0, 31.5, 0), roof_blue if i % 2 == 0 else roof_red)
		for k in 4:
			_box(root, Vector3(0.7, 1.4, 0.7), cp + Vector3(0, 8.0 + k * 5.0, 3.3 * (1.0 if cp.z > 0.0 else -1.0)), glow, true)

	_box(root, Vector3(10, 9, 1.6), Vector3(-9, 3.5, 12), STONE)
	_solid_box(root, Vector3(10, 9, 1.6), Vector3(-9, 3.5, 12))
	_box(root, Vector3(10, 9, 1.6), Vector3(9, 3.5, 12), STONE)
	_solid_box(root, Vector3(10, 9, 1.6), Vector3(9, 3.5, 12))
	_box(root, Vector3(28, 9, 1.6), Vector3(0, 3.5, -12), STONE)
	_solid_box(root, Vector3(28, 9, 1.6), Vector3(0, 3.5, -12))
	for sx in [-14.0, 14.0]:
		_box(root, Vector3(1.6, 9, 24), Vector3(sx, 3.5, 0), STONE)
		_solid_box(root, Vector3(1.6, 9, 24), Vector3(sx, 3.5, 0))

	for col in 3:
		for row in 4:
			_box(root, Vector3(0.9, 1.7, 0.2), Vector3(-4.0 + col * 4.0, 6.0 + row * 4.5, 7.05), glow, true)
	_box(root, Vector3(3.2, 9.0, 0.2), Vector3(0, 14.0, 7.15), Color(0.70, 0.10, 0.16))
	_sphere(root, 0.7, Vector3(0, 17.5, 7.3), Color(1.0, 0.85, 0.35), true)

	var light := OmniLight3D.new()
	light.position = Vector3(0, 6.0, 18.0)
	light.light_color = Color(1.0, 0.78, 0.5)
	light.light_energy = 2.0
	light.omni_range = 30.0
	root.add_child(light)
