class_name Atmosphere
extends Node3D
## Céu e enfeites: estrelas, lua, aurora, bonecos de neve e o brilho da Árvore das Luzes
## restaurada. O céu acompanha a Vanessa, então nunca fica "para trás".

const AURORA_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 color_a : source_color = vec3(0.2, 1.0, 0.6);
uniform vec3 color_b : source_color = vec3(0.5, 0.3, 1.0);
uniform float speed = 0.15;
void fragment() {
	float v = 1.0 - UV.y;
	float w1 = sin(UV.x * 18.0 + TIME * speed * 6.0) * 0.5 + 0.5;
	float w2 = sin(UV.x * 7.0 - TIME * speed * 4.0 + 1.7) * 0.5 + 0.5;
	float band = smoothstep(0.0, 0.15, v) * (1.0 - smoothstep(0.3, 1.0, v));
	float s = band * (0.35 + 0.65 * w1) * (0.5 + 0.5 * w2);
	ALBEDO = mix(color_a, color_b, v) * s * 0.6;
	ALPHA = s;
}
"""

var player: Player
var terrain: Terrain

var _sky: Node3D
var _beam: MeshInstance3D
var _sparkles: CPUParticles3D
var _mats := {}


func build(t: Terrain, p: Player) -> void:
	terrain = t
	player = p
	_build_sky()
	_build_snowmen()


func _process(_delta: float) -> void:
	if _sky != null and player != null:
		_sky.global_position = Vector3(player.global_position.x, 0.0, player.global_position.z)


func _mat(color: Color, unshaded := false, alpha := 1.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(), unshaded, alpha]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color.r, color.g, color.b, alpha)
		m.roughness = 0.9
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.disable_fog = true
		_mats[key] = m
	return _mats[key]


# -------------------------------------------------------------------- céu

func _build_sky() -> void:
	_sky = Node3D.new()
	add_child(_sky)

	# Estrelas: um MultiMesh de quadradinhos que sempre olham para a câmera.
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.billboard_keep_scale = true
	sm.albedo_color = Color(1.0, 0.98, 0.9)
	sm.disable_fog = true
	quad.material = sm
	mm.mesh = quad
	mm.instance_count = 260
	for i in 260:
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.12, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var s := rng.randf_range(1.2, 3.2)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), dir * 380.0))
	var stars := MultiMeshInstance3D.new()
	stars.multimesh = mm
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.add_child(stars)

	# Lua com um halo suave.
	var moon_dir := Vector3(-0.5, 0.55, -0.67).normalized()
	var moon := MeshInstance3D.new()
	var ms := SphereMesh.new()
	ms.radius = 14.0
	ms.height = 28.0
	ms.radial_segments = 16
	ms.rings = 8
	moon.mesh = ms
	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.albedo_color = Color(0.95, 0.96, 1.0)
	mmat.disable_fog = true
	moon.material_override = mmat
	moon.position = moon_dir * 360.0
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.add_child(moon)
	var halo := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 26.0
	hs.height = 52.0
	hs.radial_segments = 16
	hs.rings = 8
	halo.mesh = hs
	halo.material_override = _mat(Color(0.75, 0.82, 1.0), true, 0.10)
	halo.position = moon.position
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.add_child(halo)

	# Aurora: três faixas ondulantes no norte.
	var shader := Shader.new()
	shader.code = AURORA_SHADER
	var specs := [
		[Vector3(-70.0, 150.0, -330.0), 0.10, Color(0.2, 1.0, 0.6), Color(0.5, 0.3, 1.0)],
		[Vector3(90.0, 175.0, -350.0), -0.18, Color(0.3, 0.9, 1.0), Color(0.9, 0.3, 0.8)],
		[Vector3(-250.0, 160.0, -200.0), 0.75, Color(0.4, 1.0, 0.5), Color(0.3, 0.5, 1.0)],
	]
	for sp in specs:
		var aq := QuadMesh.new()
		aq.size = Vector2(300.0, 80.0)
		var am := ShaderMaterial.new()
		am.shader = shader
		am.set_shader_parameter("color_a", sp[2])
		am.set_shader_parameter("color_b", sp[3])
		aq.material = am
		var ami := MeshInstance3D.new()
		ami.mesh = aq
		ami.position = sp[0]
		ami.rotation.y = sp[1]
		ami.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sky.add_child(ami)


# --------------------------------------------------------- bonecos de neve

func _build_snowmen() -> void:
	var spots := [20.0, 75.0, 160.0, 250.0]
	for deg in spots:
		var a := deg_to_rad(deg)
		var x := cos(a) * 44.0
		var z := sin(a) * 44.0
		_snowman(Vector3(x, terrain.height_at(x, z), z), atan2(-x, -z))
	_snowman(Vector3(0.0, terrain.height_at(0.0, -16.0), -16.0), 0.0)


func _snowman(pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var white := _mat(Color(0.96, 0.98, 1.0))
	var radii := [0.62, 0.45, 0.32]
	var ys := [0.55, 1.4, 2.0]
	for i in 3:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radii[i]
		sm.height = radii[i] * 2.0
		sm.radial_segments = 12
		sm.rings = 6
		mi.mesh = sm
		mi.material_override = white
		mi.position = Vector3(0, ys[i], 0)
		root.add_child(mi)
	for sx in [-0.12, 0.12]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.04
		em.height = 0.08
		em.radial_segments = 6
		em.rings = 3
		eye.mesh = em
		eye.material_override = _mat(Color(0.05, 0.05, 0.08))
		eye.position = Vector3(sx, 2.06, 0.29)
		root.add_child(eye)
	var nose := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.05
	cm.height = 0.3
	cm.radial_segments = 6
	cm.rings = 1
	nose.mesh = cm
	nose.material_override = _mat(Color(0.95, 0.5, 0.1))
	nose.rotation_degrees = Vector3(90, 0, 0)
	nose.position = Vector3(0, 2.0, 0.4)
	root.add_child(nose)
	var scarf := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.12, 0.7)
	scarf.mesh = bm
	scarf.material_override = _mat(Color(0.8, 0.12, 0.18))
	scarf.position = Vector3(0, 1.7, 0)
	root.add_child(scarf)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 2.4
	cs.shape = cyl
	cs.position = Vector3(0, 1.2, 0)
	body.add_child(cs)
	root.add_child(body)


# --------------------------------------------- Árvore das Luzes restaurada

## Acende uma coluna de luz sobre a árvore da praça. `animate` faz a luz crescer aos poucos.
func show_restored(animate: bool) -> void:
	if _beam != null:
		return
	var h := terrain.height_at(0.0, 0.0)
	_beam = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.8
	cm.bottom_radius = 2.4
	cm.height = 90.0
	cm.radial_segments = 12
	cm.rings = 1
	_beam.mesh = cm
	_beam.material_override = _mat(Color(1.0, 0.88, 0.45), true, 0.11)
	_beam.position = Vector3(0, h + 45.0, 0)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)

	_sparkles = CPUParticles3D.new()
	_sparkles.position = Vector3(0, h + 20.0, 0)
	_sparkles.amount = 80
	_sparkles.lifetime = 6.0
	_sparkles.preprocess = 6.0
	_sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparkles.emission_sphere_radius = 6.0
	_sparkles.direction = Vector3(0, -1, 0)
	_sparkles.spread = 20.0
	_sparkles.gravity = Vector3(0, -0.4, 0)
	_sparkles.initial_velocity_min = 0.5
	_sparkles.initial_velocity_max = 1.4
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.92, 0.55)
	quad.material = m
	_sparkles.mesh = quad
	add_child(_sparkles)

	if animate:
		_beam.scale = Vector3(0.01, 1.0, 0.01)
		create_tween().tween_property(_beam, "scale", Vector3.ONE, 3.0)
