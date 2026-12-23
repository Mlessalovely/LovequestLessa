class_name VillageNpcs
extends Node3D
## NPCs da vila e os lugares onde eles ficam: estufa da Mirian (com o quadro-negro),
## Pedro Erick na barraca de pães, Letícia perto da árvore e o portão do castelo.

const WOOD := Color(0.35, 0.22, 0.13)

var _t: Terrain
var _mats := {}


func build(terrain: Terrain) -> void:
	_t = terrain
	_build_greenhouse_and_hera()
	_build_tobias()
	_build_pip()
	_build_new_residents()
	_build_castle_gate()


func _mat(color: Color, unshaded := false) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), unshaded]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[key] = m
	return _mats[key]


func _glass() -> StandardMaterial3D:
	if not _mats.has("glass"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.75, 0.92, 1.0, 0.28)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		_mats["glass"] = m
	return _mats["glass"]


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _solid(parent: Node3D, size: Vector3, pos: Vector3) -> void:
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


func _build_greenhouse_and_hera() -> void:
	var a := deg_to_rad(315.0)
	var pos := Vector3(cos(a) * 41.0, 0.0, sin(a) * 41.0)
	pos.y = _t.height_at(pos.x, pos.z)

	var root := Node3D.new()
	root.position = pos
	root.rotation.y = atan2(-pos.x, -pos.z)   # a porta (+Z) fica voltada para a praça
	add_child(root)

	var w := 8.0
	var d := 5.0
	var h := 2.4
	var wood := _mat(WOOD)
	var glass := _glass()

	# Paredes de vidro (com colisão) e abertura da porta na frente.
	_box(root, Vector3(w, h, 0.06), Vector3(0, h * 0.5, -d * 0.5), glass)
	_solid(root, Vector3(w, h, 0.2), Vector3(0, h * 0.5, -d * 0.5))
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(0.06, h, d), Vector3(sx * w * 0.5, h * 0.5, 0), glass)
		_solid(root, Vector3(0.2, h, d), Vector3(sx * w * 0.5, h * 0.5, 0))
		_box(root, Vector3(3.0, h, 0.06), Vector3(sx * 2.3, h * 0.5, d * 0.5), glass)
		_solid(root, Vector3(3.0, h, 0.2), Vector3(sx * 2.3, h * 0.5, d * 0.5))

	# Estrutura de madeira.
	for sx in [-4.0, -0.8, 0.8, 4.0]:
		_box(root, Vector3(0.14, h, 0.14), Vector3(sx, h * 0.5, d * 0.5), wood)
	for sx in [-4.0, 4.0]:
		_box(root, Vector3(0.14, h, 0.14), Vector3(sx, h * 0.5, -d * 0.5), wood)
	_box(root, Vector3(w + 0.2, 0.14, 0.14), Vector3(0, h, d * 0.5), wood)
	_box(root, Vector3(w + 0.2, 0.14, 0.14), Vector3(0, h, -d * 0.5), wood)
	_box(root, Vector3(1.8, 0.12, 0.14), Vector3(0, h - 0.05, d * 0.5), wood)

	# Telhado de vidro.
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(w + 0.3, 1.5, d + 0.3)
	roof.mesh = pm
	roof.material_override = glass
	roof.position = Vector3(0, h + 0.75, 0)
	root.add_child(roof)
	_box(root, Vector3(0.1, 0.1, d + 0.3), Vector3(0, h + 1.5, 0), wood)

	# Canteiros com plantas e flores azuis brilhantes.
	var soil := _mat(Color(0.26, 0.18, 0.13))
	var leaf := _mat(Color(0.20, 0.55, 0.28))
	var leaf2 := _mat(Color(0.35, 0.65, 0.30))
	var bloom := _mat(Color(0.55, 0.92, 1.0), true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for sx in [-2.3, 2.3]:
		for zrow in [-1.4, 0.1]:
			_box(root, Vector3(2.4, 0.36, 0.9), Vector3(sx, 0.18, zrow), soil)
			for k in 5:
				var px: float = sx - 0.95 + k * 0.475
				var cone := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.0
				cm.bottom_radius = rng.randf_range(0.14, 0.22)
				cm.height = rng.randf_range(0.4, 0.7)
				cm.radial_segments = 6
				cm.rings = 1
				cone.mesh = cm
				cone.material_override = leaf if k % 2 == 0 else leaf2
				cone.position = Vector3(px, 0.36 + cm.height * 0.5, zrow + rng.randf_range(-0.2, 0.2))
				root.add_child(cone)
				if k % 2 == 1:
					var flower := MeshInstance3D.new()
					var sm := SphereMesh.new()
					sm.radius = 0.09
					sm.height = 0.18
					sm.radial_segments = 8
					sm.rings = 4
					flower.mesh = sm
					flower.material_override = bloom
					flower.position = Vector3(px, 0.36 + cm.height + 0.08, cone.position.z)
					root.add_child(flower)

	# Luz quente por dentro.
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.0, 0)
	light.light_color = Color(0.85, 1.0, 0.85)
	light.light_energy = 1.2
	light.omni_range = 9.0
	root.add_child(light)

	# Placa sobre a porta.
	var sign_label := Label3D.new()
	sign_label.text = "Estufa da Mirian"
	sign_label.font_size = 56
	sign_label.pixel_size = 0.005
	sign_label.modulate = Color(0.85, 1.0, 0.85)
	sign_label.outline_size = 10
	sign_label.position = Vector3(0, h + 0.55, d * 0.5 + 0.12)
	root.add_child(sign_label)

	# A Mirian, em frente à porta, olhando para a praça.
	var npc := Npc.new()
	var front := root.position + Basis(Vector3.UP, root.rotation.y) * Vector3(1.8, 0.0, d * 0.5 + 1.6)
	npc.position = Vector3(front.x, _t.height_at(front.x, front.z), front.z)
	npc.face_yaw = root.rotation.y
	npc.hair_style = "medium"
	npc.look = "hera"
	add_child(npc)

	_build_chalkboard(root, d, h)


## Quadro-negro de agronomia na parede dos fundos da estufa (segredo "quadro").
func _build_chalkboard(root: Node3D, d: float, _h: float) -> void:
	var z := -d * 0.5 + 0.16
	_box(root, Vector3(2.5, 1.3, 0.08), Vector3(0, 1.3, z), _mat(WOOD))
	_box(root, Vector3(2.3, 1.1, 0.06), Vector3(0, 1.3, z + 0.03), _mat(Color(0.10, 0.20, 0.17)))
	var txt := Label3D.new()
	txt.text = "Solo  ·  Semeadura  ·  Colheita\nRotação de culturas\nBalanço hídrico\npH do solo: 6,2"
	txt.font_size = 34
	txt.pixel_size = 0.0048
	txt.modulate = Color(0.95, 0.97, 0.9)
	txt.outline_size = 0
	txt.position = Vector3(0, 1.3, z + 0.07)
	root.add_child(txt)

	var spot := Spot.new()
	spot.prompt = "Ler o quadro"
	spot.radius = 2.8
	spot.position = root.transform * Vector3(0, 0, z + 1.2)
	spot.handler = _on_chalkboard
	add_child(spot)


func _on_chalkboard(_who: Node3D) -> void:
	Spot.say(get_tree(), "egg_quadro", func() -> void: Spot.found("quadro"))


## Pedro Erick, atrás da barraca de pães (a segunda barraca da praça, a 135 graus).
func _build_tobias() -> void:
	var a := deg_to_rad(135.0)
	var stall := Vector3(cos(a) * 13.5, 0.0, sin(a) * 13.5)
	var yaw := atan2(-stall.x, -stall.z)
	var p := stall + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -1.3)
	var npc := Npc.new()
	npc.npc_id = "tobias"
	npc.display_name = "Padeiro Pedro Erick"
	npc.face_yaw = yaw
	npc.interact_radius = 3.8
	npc.skin = Color(0.70, 0.52, 0.40)
	npc.coat = Color(0.62, 0.40, 0.22)
	npc.trim = Color(0.95, 0.90, 0.80)
	npc.scarf = Color(0.80, 0.20, 0.20)
	npc.hair = Color(0.22, 0.14, 0.10)
	npc.hair_style = "short"
	npc.look = "tobias"
	npc.label_color = Color(1.0, 0.85, 0.55)
	npc.position = Vector3(p.x, _t.height_at(p.x, p.z), p.z)
	add_child(npc)


## Letícia, uma criança curiosa perto da árvore da praça, que dá dicas sobre os presentes.
func _build_pip() -> void:
	var p := Vector3(8.5, 0.0, -4.0)
	p.y = _t.height_at(p.x, p.z)
	var npc := Npc.new()
	npc.npc_id = "pip"
	npc.display_name = "Letícia"
	npc.model_scale = 0.75
	npc.face_yaw = atan2(-p.x, -p.z)
	npc.skin = Color(0.85, 0.66, 0.52)
	npc.coat = Color(0.20, 0.50, 0.36)
	npc.trim = Color(0.95, 0.90, 0.70)
	npc.scarf = Color(0.85, 0.18, 0.22)
	npc.hair = Color(0.35, 0.22, 0.12)
	npc.hair_style = "short"
	npc.look = "pip"
	npc.label_color = Color(0.6, 1.0, 0.75)
	npc.position = p
	add_child(npc)


## Zenetinha (prefeita), Lindalva (cozinheira), Edmar (pescador) e Diego (guarda do castelo).
func _build_new_residents() -> void:
	_resident("dalva", "Prefeita Zenetinha", QuestGuide.DALVA, Vector3(0, 0, 0), 1.0,
		Color(0.80, 0.60, 0.48), Color(0.55, 0.12, 0.18), Color(0.95, 0.88, 0.70),
		Color(0.92, 0.80, 0.30), Color(0.55, 0.55, 0.58), Color(1.0, 0.8, 0.6), "medium")
	_resident("cora", "Vovó Lindalva", QuestGuide.CORA, Vector3(0, 0, 0), 1.0,
		Color(0.88, 0.70, 0.58), Color(0.85, 0.55, 0.25), Color(0.98, 0.95, 0.88),
		Color(0.95, 0.95, 0.9), Color(0.25, 0.13, 0.08), Color(1.0, 0.75, 0.5), "long")
	_resident("otavio", "Tio Edmar", QuestGuide.OTAVIO, Vector3(0, 0, 0), 1.0,
		Color(0.72, 0.55, 0.42), Color(0.22, 0.38, 0.55), Color(0.85, 0.85, 0.75),
		Color(0.9, 0.7, 0.2), Color(0.30, 0.22, 0.18), Color(0.6, 0.85, 1.0), "short")
	_resident("bento", "Guarda Diego", QuestGuide.BENTO, Vector3(0, 0, 0), 1.0,
		Color(0.65, 0.48, 0.38), Color(0.30, 0.32, 0.40), Color(0.80, 0.80, 0.85),
		Color(0.7, 0.15, 0.15), Color(0.12, 0.10, 0.10), Color(0.85, 0.85, 1.0), "short")
	# Moradores espalhados pelo mapa (sem missão: dão dicas e histórias).
	_resident("lia", "Maria de Jesus", QuestGuide.LIA, Vector3.ZERO, 1.0,
		Color(0.86, 0.66, 0.52), Color(0.22, 0.42, 0.28), Color(0.95, 0.90, 0.78),
		Color(0.85, 0.30, 0.25), Color(0.30, 0.18, 0.10), Color(0.7, 1.0, 0.7), "long")
	_resident("aurelio", "Vovô Geremias", QuestGuide.AURELIO, Vector3.ZERO, 1.0,
		Color(0.78, 0.60, 0.48), Color(0.50, 0.30, 0.22), Color(0.92, 0.85, 0.70),
		Color(0.90, 0.75, 0.30), Color(0.85, 0.85, 0.88), Color(1.0, 0.82, 0.6), "short")
	_resident("mel", "Camille", QuestGuide.MEL, Vector3.ZERO, 0.9,
		Color(0.90, 0.72, 0.60), Color(0.40, 0.55, 0.78), Color(0.95, 0.95, 0.98),
		Color(1.0, 0.85, 0.40), Color(0.18, 0.10, 0.08), Color(1.0, 0.75, 0.8), "pigtails")
	_build_lore_props()


func _resident(id: String, label: String, p2: Vector2, _off: Vector3, scale_f: float, skin: Color, coat: Color, trim: Color, scarf: Color, hair: Color, label_color: Color, hair_style: String = "") -> void:
	var p := Vector3(p2.x, _t.height_at(p2.x, p2.y), p2.y)
	var npc := Npc.new()
	npc.npc_id = id
	npc.display_name = label
	npc.model_scale = scale_f
	npc.face_yaw = atan2(-p.x, -p.z) if id != "bento" else atan2(-p.x - 20.0, -p.z - 20.0)
	npc.skin = skin
	npc.coat = coat
	npc.trim = trim
	npc.scarf = scarf
	npc.hair = hair
	npc.hair_style = hair_style
	npc.look = id
	npc.label_color = label_color
	npc.position = p
	add_child(npc)


## Portão do castelo: o castelo ainda não tem interior, então só dá uma pista.
func _build_castle_gate() -> void:
	var c := Terrain.CASTLE_CENTER
	var yaw := atan2(-c.x, -c.y)
	var p := Vector3(c.x, Terrain.CASTLE_HEIGHT, c.y) + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, 11.0)
	var spot := Spot.new()
	spot.prompt = "Examinar o portão"
	spot.radius = 5.5
	spot.position = p
	spot.handler = _on_castle_gate
	add_child(spot)


func _on_castle_gate(_who: Node3D) -> void:
	Spot.say(get_tree(), "castelo_portao")


## Fogueira do Vovô Geremias e pontos de história no castelo.
func _build_lore_props() -> void:
	var c := QuestGuide.AURELIO + Vector2(2.2, 1.4)
	var fire := Node3D.new()
	fire.position = Vector3(c.x, _t.height_at(c.x, c.y), c.y)
	add_child(fire)
	for i in 6:
		var a := TAU * float(i) / 6.0
		var rock := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.34
		rock.mesh = sm
		rock.material_override = _mat(Color(0.4, 0.4, 0.43))
		rock.position = Vector3(cos(a) * 0.6, 0.12, sin(a) * 0.6)
		fire.add_child(rock)
	var flame := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.3
	cm.height = 0.8
	flame.mesh = cm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.55, 0.15)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.5, 0.1)
	fm.emission_energy_multiplier = 2.2
	flame.material_override = fm
	flame.position = Vector3(0, 0.45, 0)
	fire.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.3)
	light.light_energy = 1.6
	light.omni_range = 9.0
	light.position = Vector3(0, 1.0, 0)
	fire.add_child(light)

	# Pontos de história ao redor do castelo (só por fora).
	var cc := Terrain.CASTLE_CENTER
	var yaw := atan2(-cc.x, -cc.y)
	var basis := Basis(Vector3.UP, yaw)
	var spots := [
		["Ler o estandarte", Vector3(-9.0, 0.0, 12.0), "castelo_estandarte", Color(0.75, 0.15, 0.2)],
		["Examinar a estátua", Vector3(9.0, 0.0, 12.0), "castelo_estatua", Color(0.6, 0.65, 0.75)],
		["Olhar a fonte", Vector3(0.0, 0.0, 17.0), "castelo_fonte", Color(0.55, 0.8, 1.0)],
	]
	for sp in spots:
		var wp: Vector3 = Vector3(cc.x, Terrain.CASTLE_HEIGHT, cc.y) + basis * (sp[1] as Vector3)
		wp.y = _t.height_at(wp.x, wp.z)
		var post := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.7, 2.6, 0.25)
		post.mesh = bm
		post.material_override = _mat(sp[3] as Color)
		post.position = wp + Vector3(0, 1.3, 0)
		post.rotation.y = yaw
		add_child(post)
		var spot := Spot.new()
		spot.prompt = sp[0]
		spot.radius = 3.6
		spot.position = wp
		var did: String = sp[2]
		spot.handler = func(_who: Node3D) -> void: Spot.say(get_tree(), did + ("_depois" if bool(GameState.get_flag("tree_restored")) else ""))
		add_child(spot)
