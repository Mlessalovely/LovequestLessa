class_name Vfx
extends RefCounted
## Efeitos visuais rápidos e baratos (bons para o navegador): números de dano,
## faíscas, anéis de impacto e aviso de golpe no chão.


static func _unshaded(color: Color, alpha_blend: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if alpha_blend:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func damage_number(parent: Node, pos: Vector3, amount: float, color: Color = Color(1.0, 0.95, 0.7)) -> void:
	var l := Label3D.new()
	l.text = str(roundi(amount))
	l.font_size = 64
	l.pixel_size = 0.008
	l.modulate = color
	l.outline_size = 12
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", pos.y + 1.3, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


static func burst(parent: Node, pos: Vector3, color: Color, amount: int = 14, speed: float = 5.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.55
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -9.0, 0.0)
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = _unshaded(color)
	p.mesh = sm
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(1.2).timeout.connect(p.queue_free)


## Anel que se expande e some (habilidade, pancada, subir de nível).
static func ring(parent: Node, pos: Vector3, radius: float, color: Color, duration: float = 0.45) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 4
	mi.mesh = tm
	var m := _unshaded(color, true)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + Vector3(0.0, 0.1, 0.0)
	mi.scale = Vector3(0.2, 0.2, 0.2)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, radius, radius), duration)
	tw.tween_property(m, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


## Disco no chão que avisa onde o golpe vai cair. Some sozinho após `duration`.
static func telegraph(parent: Node, pos: Vector3, radius: float, duration: float, color: Color = Color(1.0, 0.3, 0.25, 0.4)) -> Node3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.06
	cm.radial_segments = 32
	cm.rings = 1
	mi.mesh = cm
	var m := _unshaded(Color(color.r, color.g, color.b, 0.0), true)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + Vector3(0.0, 0.15, 0.0)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", color.a, duration)
	tw.tween_callback(mi.queue_free)
	return mi
