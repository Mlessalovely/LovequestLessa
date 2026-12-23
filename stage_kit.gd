class_name StageKit
extends RefCounted
## Pequenas funções para montar os cenários das visões do final (casamento e família).
## Os cenários ficam longe do mundo (em x=3000+), com câmera e luzes próprias.


static func mat(color: Color, unshaded := false, alpha := 1.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = 0.85
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func ball(parent: Node3D, radius: float, pos: Vector3, m: Material, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.scale = squash
	parent.add_child(mi)
	return mi


static func cyl(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, m: Material, seg: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = height
	cm.radial_segments = seg
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func omni(parent: Node3D, pos: Vector3, color: Color, energy: float, range_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.position = pos
	parent.add_child(l)
	return l


## Partículas que caem devagar (pétalas, neve).
static func fall(parent: Node3D, pos: Vector3, extents: Vector3, color: Color, amount: int, size: float, life: float = 7.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(0.2, -1.0, 0.0)
	p.spread = 25.0
	p.gravity = Vector3(0.0, -0.35, 0.0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.9
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := mat(color, true)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.mesh = q
	p.position = pos
	parent.add_child(p)
	return p


## Cria um personagem do cenário (CharacterModel já construído pelo chamador).
static func person(parent: Node3D, pos: Vector3, yaw: float) -> CharacterModel:
	var c := CharacterModel.new()
	c.position = pos
	c.rotation.y = yaw
	parent.add_child(c)
	return c


## Vanessa e Days com os mesmos traços do jogo (cabelo preto, mesmos tons de pele).
static func make_vanessa(parent: Node3D, pos: Vector3, yaw: float) -> CharacterModel:
	var c := person(parent, pos, yaw)
	c.build(false, Color(0.80, 0.62, 0.50), Color(0.75, 0.10, 0.16), Color(0.95, 0.92, 0.85), Color(0.95, 0.92, 0.85), CharacterModel.HAIR_BLACK, "vanessa")
	return c


static func make_days(parent: Node3D, pos: Vector3, yaw: float) -> CharacterModel:
	var c := person(parent, pos, yaw)
	c.build(false, Color(0.94, 0.80, 0.69), Color(0.12, 0.45, 0.30), Color(0.95, 0.90, 0.80), Color(0.85, 0.2, 0.2), CharacterModel.HAIR_BLACK, "days")
	return c
