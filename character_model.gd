class_name CharacterModel
extends Node3D
## Personagem estilizada montada por código (formas simples + animação por seno).
## O modelo olha para +Z. É uma versão PROVISÓRIA, para ser trocada por um modelo
## .glb de verdade no futuro sem mexer na lógica de jogo.
##
## Corpo: quadril, cintura, ombros, pescoço, joelhos e cotovelos articulados, mãos com polegar,
## rosto com olhos, sobrancelhas, nariz, boca e orelhas. Cabelo por "estilo":
## "medium" (Vanessa), "long" (Days), "pigtails" (menina), "short" (menino), "curly" (antigo).
## Roupas extras: wear_dress (casamento), wear_cozy (casa no Natal), make_child, acessórios.

const HAIR_BLACK := Color(0.03, 0.025, 0.035)

var _t := 0.0
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _elbow_l: Node3D
var _elbow_r: Node3D
var _hand_l: Node3D
var _hand_r: Node3D
var _head: Node3D
var _mats := {}
var _weapon: Node3D
var _atk_t := -1.0
var _atk_dur := 0.3
var _atk_style := 0
var _blocking := false
var _sitting := false
var _pose := ""

var _coat_mat: StandardMaterial3D
var _trim_mat: StandardMaterial3D
var _skin := Color.WHITE
var _scarf_col := Color(0.96, 0.92, 0.84)
var _hair := HAIR_BLACK
var _coat_parts: Array[Node3D] = []     # tronco, saia, barra, cinto, fivela, gola
var _mitten_parts: Array[Node3D] = []
var _skirt_parts: Array[Node3D] = []    # saia e barra do casaco
var _belt_parts: Array[Node3D] = []
var _scarf_parts: Array[Node3D] = []
var _forearm_coat: Array[Node3D] = []
var _forearm_skin: Array[Node3D] = []
var _dress: Node3D


# ------------------------------------------------------------------ helpers

func _m(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		_mats[key] = m
	return _mats[key]


func _hair_m(c: Color) -> StandardMaterial3D:
	var key := "h" + c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.4
		m.metallic_specular = 0.7
		_mats[key] = m
	return _mats[key]


func _glow(c: Color) -> StandardMaterial3D:
	var key := "g" + c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[key] = m
	return _mats[key]


func _alpha_m(c: Color) -> StandardMaterial3D:
	var key := "a" + c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


func _partm(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	return _partm(parent, mesh, pos, _m(color))


func _hair_part(parent: Node3D, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	return _partm(parent, mesh, pos, _hair_m(_hair))


func _caps(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 4
	return c


func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


func _cube(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _cyl(top: float, bottom: float, h: float, seg: int = 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


func _clear_weapon() -> void:
	if _weapon != null and is_instance_valid(_weapon):
		_weapon.queue_free()
	_weapon = null


# ------------------------------------------------------------ equipamentos

## Espada na mão direita. upgraded = Espada de Azevinho (verde e vermelha).
func add_sword(upgraded: bool) -> void:
	_clear_weapon()
	_weapon = Node3D.new()
	_hand_r.add_child(_weapon)
	_weapon.position = Vector3.ZERO
	_weapon.rotation.x = -0.9
	var blade := Color(0.55, 0.95, 0.65) if upgraded else Color(0.82, 0.88, 0.95)
	var guard := Color(0.80, 0.12, 0.18) if upgraded else Color(0.45, 0.35, 0.22)
	_part(_weapon, _cube(0.09, 0.025, 0.95), Vector3(0, 0, 0.62), blade)
	_part(_weapon, _cube(0.30, 0.05, 0.06), Vector3(0, 0, 0.14), guard)
	_part(_weapon, _cube(0.06, 0.06, 0.22), Vector3(0, 0, 0.0), Color(0.30, 0.18, 0.10))


## Cajado com orbe dourado na mão direita (Days).
func add_staff() -> void:
	_clear_weapon()
	_weapon = Node3D.new()
	_hand_r.add_child(_weapon)
	_weapon.position = Vector3.ZERO
	_part(_weapon, _cyl(0.03, 0.035, 1.9, 6), Vector3(0, 0.35, 0), Color(0.40, 0.26, 0.15))
	var orb := MeshInstance3D.new()
	orb.mesh = _ball(0.1)
	orb.material_override = _glow(Color(1.0, 0.85, 0.4))
	orb.position = Vector3(0, 1.35, 0)
	_weapon.add_child(orb)


## Buquê de flores na mão esquerda.
func add_bouquet(main: Color = Color(1.0, 0.75, 0.82), second: Color = Color(1.0, 1.0, 0.96)) -> void:
	var b := Node3D.new()
	_hand_l.add_child(b)
	b.position = Vector3(0.0, 0.02, 0.08)
	_part(b, _cyl(0.012, 0.02, 0.2, 6), Vector3(0, -0.05, 0), Color(0.25, 0.55, 0.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 9:
		var c := main if i % 2 == 0 else second
		var p := Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(0.02, 0.1), rng.randf_range(-0.05, 0.05))
		_part(b, _ball(rng.randf_range(0.035, 0.05)), p, c)
	for i in 4:
		_part(b, _ball(0.03), Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(0.0, 0.05), rng.randf_range(-0.07, 0.07)), Color(0.3, 0.62, 0.34))


## Coroa de flores na cabeça.
func add_flower_crown(a: Color = Color(1.0, 0.8, 0.85), b: Color = Color(1.0, 1.0, 0.95)) -> void:
	var crown := Node3D.new()
	_head.add_child(crown)
	for i in 12:
		var ang := TAU * float(i) / 12.0
		var col := a if i % 2 == 0 else b
		var p := Vector3(sin(ang) * 0.19, 0.115, cos(ang) * 0.185 - 0.01)
		_part(crown, _ball(0.04), p, col)
		_part(crown, _ball(0.022), p + Vector3(0, -0.02, 0), Color(0.3, 0.62, 0.34))


## Chapéu de Papai Noel.
func add_santa_hat() -> void:
	var hat := Node3D.new()
	_head.add_child(hat)
	hat.position = Vector3(0, 0.12, -0.015)
	hat.rotation.x = -0.25
	_part(hat, _cyl(0.0, 0.17, 0.3), Vector3(0, 0.15, 0), Color(0.82, 0.1, 0.15))
	_part(hat, _cyl(0.185, 0.185, 0.06), Vector3(0, 0.0, 0), Color(0.97, 0.97, 1.0))
	_part(hat, _ball(0.05), Vector3(0, 0.31, -0.04), Color(0.97, 0.97, 1.0))


## Véu longo, preso atrás da cabeça.
func add_veil() -> void:
	var veil := Node3D.new()
	_head.add_child(veil)
	_partm(veil, _cube(0.42, 0.04, 0.12), Vector3(0, 0.14, -0.1), _m(Color(1, 1, 1)))
	_partm(veil, _cube(0.44, 1.0, 0.012), Vector3(0, -0.4, -0.27), _alpha_m(Color(1, 1, 1, 0.45)))
	_partm(veil, _cube(0.3, 0.7, 0.012), Vector3(0, -0.25, -0.24), _alpha_m(Color(1, 1, 1, 0.3)))


# ------------------------------------------------- visuais dos moradores

## Aplica um "visual" pronto a um morador: chapéu, óculos, barba, avental etc.
func apply_look(kind: String) -> void:
	match kind:
		"hera":
			add_glasses(Color(0.85, 0.7, 0.3))
			add_bun(0.0, 0.12)
			add_staff()
		"tobias":
			add_chef_hat()
			add_apron(Color(0.97, 0.95, 0.9))
			add_mustache()
		"pip":
			add_beanie(Color(0.85, 0.18, 0.22))
		"dalva":
			add_glasses(Color(0.55, 0.15, 0.2))
			add_bun(0.0, 0.14)
			add_medal()
		"cora":
			add_bun(0.0, 0.14)
			add_apron(Color(0.98, 0.93, 0.85))
			add_headband(Color(0.9, 0.3, 0.3))
		"otavio":
			add_beanie(Color(0.2, 0.3, 0.45))
			add_beard(Color(0.55, 0.5, 0.45))
		"bento":
			add_helmet()
			add_shield()
		"lia":
			add_beanie(Color(0.25, 0.5, 0.3))
			add_scarf_tails()
		"aurelio":
			add_beard(Color(0.88, 0.88, 0.9))
			add_beanie(Color(0.5, 0.25, 0.2))
		"mel":
			add_headband(Color(0.4, 0.7, 0.9))
			add_bun(0.0, 0.14)


func add_glasses(color: Color) -> void:
	for sx in [-0.07, 0.07]:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.040
		tm.outer_radius = 0.048
		tm.rings = 12
		tm.ring_segments = 6
		var ring := _part(_head, tm, Vector3(sx, 0.0, 0.198), color)
		ring.rotation.x = PI * 0.5
	_part(_head, _cube(0.04, 0.008, 0.008), Vector3(0, 0.008, 0.2), color)
	for sx in [-1.0, 1.0]:
		_part(_head, _cube(0.008, 0.008, 0.2), Vector3(sx * 0.12, 0.0, 0.1), color)


func add_bun(x: float, y: float) -> void:
	_hair_part(_head, _ball(0.085), Vector3(x, 0.2 + y * 0.3, -0.1))


func add_beard(color: Color) -> void:
	var b := _part(_head, _ball(0.11), Vector3(0, -0.12, 0.09), color)
	b.scale = Vector3(1.0, 1.05, 0.7)
	var m := _part(_head, _cube(0.11, 0.025, 0.03), Vector3(0, -0.075, 0.18), color)
	m.rotation.z = 0.0


func add_mustache() -> void:
	for sx in [-1.0, 1.0]:
		var m := _hair_part(_head, _caps(0.016, 0.07), Vector3(sx * 0.03, -0.073, 0.178))
		m.rotation.z = PI * 0.5 + sx * 0.25


func add_beanie(color: Color) -> void:
	var hat := Node3D.new()
	_head.add_child(hat)
	var dome := _part(hat, _ball(0.23), Vector3(0, 0.14, -0.045), color)
	dome.scale = Vector3(1.0, 0.62, 1.0)
	var brim := _part(hat, _cyl(0.215, 0.215, 0.045), Vector3(0, 0.09, -0.045), color.lightened(0.25))
	brim.scale = Vector3(1.0, 1.0, 1.0)
	_part(hat, _ball(0.04), Vector3(0, 0.29, -0.05), color.lightened(0.5))


func add_chef_hat() -> void:
	var hat := Node3D.new()
	_head.add_child(hat)
	_part(hat, _cyl(0.19, 0.19, 0.1), Vector3(0, 0.22, -0.04), Color(0.98, 0.98, 0.98))
	var puff := _part(hat, _ball(0.21), Vector3(0, 0.36, -0.04), Color(0.98, 0.98, 0.98))
	puff.scale = Vector3(1.0, 0.8, 1.0)


func add_headband(color: Color) -> void:
	var band := _part(_head, _cyl(0.2, 0.2, 0.035), Vector3(0, 0.1, -0.01), color)
	band.scale = Vector3(1.0, 1.0, 1.02)
	_part(_head, _ball(0.04), Vector3(0.12, 0.14, 0.12), color)


func add_apron(color: Color) -> void:
	var panel := _part(self, _cube(0.34, 0.6, 0.025), Vector3(0, 0.9, 0.245), color)
	panel.rotation.x = -0.3
	_part(self, _cube(0.2, 0.26, 0.025), Vector3(0, 1.4, 0.17), color)
	var pocket := _part(self, _cube(0.12, 0.09, 0.03), Vector3(0, 0.85, 0.3), color.darkened(0.12))
	pocket.rotation.x = -0.3


func add_medal() -> void:
	_part(self, _cube(0.02, 0.2, 0.012), Vector3(0, 1.45, 0.205), Color(0.75, 0.15, 0.2))
	_part(self, _cyl(0.04, 0.04, 0.012), Vector3(0, 1.32, 0.21), Color(0.95, 0.8, 0.3)).rotation.x = PI * 0.5


func add_helmet() -> void:
	var h := Node3D.new()
	_head.add_child(h)
	var dome := _part(h, _ball(0.23), Vector3(0, 0.14, -0.045), Color(0.62, 0.64, 0.7))
	dome.scale = Vector3(1.0, 0.62, 1.0)
	_part(h, _cube(0.03, 0.05, 0.3), Vector3(0, 0.285, -0.045), Color(0.75, 0.15, 0.15))
	_part(h, _cyl(0.215, 0.215, 0.04), Vector3(0, 0.09, -0.045), Color(0.5, 0.52, 0.58))


func add_shield() -> void:
	var sh := Node3D.new()
	_arm_l.add_child(sh)
	sh.position = Vector3(-0.1, -0.5, 0.12)
	_part(sh, _cyl(0.22, 0.22, 0.03), Vector3.ZERO, Color(0.55, 0.57, 0.65)).rotation.x = PI * 0.5
	_part(sh, _ball(0.05), Vector3(0, 0, 0.03), Color(0.9, 0.75, 0.3))


func add_scarf_tails() -> void:
	for sx in [-0.1, 0.12]:
		_part(self, _cube(0.09, 0.32, 0.04), Vector3(sx, 1.42, -0.18), Color(0.85, 0.3, 0.25))


# --------------------------------------------------------- modelo .glb (malhas)

const MODEL_PATH := "res://assets/models/characters.glb"
const REQUIRED_PARTS := ["Pelvis", "Chest", "Neck", "Skirt", "Hem", "Belt", "Buckle", "Scarf", "ScarfTail", "ShoulderL", "ShoulderR",
	"ThighL", "ThighR", "ShinL", "ShinR", "UpperArmL", "UpperArmR", "ForearmCoatL", "ForearmCoatR", "ForearmSkinL", "ForearmSkinR",
	"HandL", "HandR", "MittenL", "MittenR", "Head", "HairVanessa", "HairDays"]


func _slot_mat(slot: String) -> Material:
	match slot:
		"skin":
			return _m(_skin)
		"coat":
			return _coat_mat
		"trim":
			return _trim_mat
		"scarf":
			return _m(_scarf_col)
		"hair", "brow":
			return _hair_m(_hair)
		"pants":
			return _m(Color(0.16, 0.14, 0.20))
		"boot":
			return _m(Color(0.20, 0.13, 0.10))
		"sole":
			return _m(Color(0.10, 0.08, 0.07))
		"belt":
			return _m(Color(0.30, 0.18, 0.10))
		"buckle":
			return _m(Color(0.9, 0.75, 0.3))
		"eye_white":
			return _m(Color(0.97, 0.97, 0.98))
		"iris":
			return _m(Color(0.20, 0.10, 0.06))
		"pupil", "lash":
			return _m(Color(0.03, 0.02, 0.03))
		"glint":
			return _glow(Color(1, 1, 1))
		"lips":
			return _m(Color(0.70, 0.28, 0.30))
		"blush":
			return _m(_skin.lerp(Color(0.95, 0.45, 0.45), 0.45))
		"pearl":
			return _m(Color(0.96, 0.94, 0.92))
		"nostril":
			return _m(_skin.darkened(0.3))
	return _m(_skin)


## Move uma malha do .glb para o pivô certo (as malhas vêm em coordenadas do personagem).
func _attach(parts: Dictionary, part_name: String, parent: Node3D, pivot_world: Vector3) -> MeshInstance3D:
	var mi := parts.get(part_name) as MeshInstance3D
	if mi == null:
		return null
	if mi.get_parent() != null:
		mi.get_parent().remove_child(mi)
	parent.add_child(mi)
	mi.position = -pivot_world
	mi.rotation = Vector3.ZERO
	mi.scale = Vector3.ONE
	var mesh := mi.mesh
	if mesh != null:
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i)
			var slot := (src.resource_name if src != null else "skin").rstrip("0123456789_")
			mi.set_surface_override_material(i, _slot_mat(slot))
	return mi


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _build_from_glb(style: String) -> bool:
	if not ResourceLoader.exists(MODEL_PATH):
		return false
	var res := load(MODEL_PATH)
	if res == null or not (res is PackedScene):
		return false
	var root := (res as PackedScene).instantiate() as Node3D
	if root == null:
		return false
	var parts := {}
	for c in root.get_children():
		if c is MeshInstance3D:
			parts[String(c.name).rstrip("0123456789_")] = c
	for need in REQUIRED_PARTS:
		if not parts.has(need):
			root.queue_free()
			push_warning("CharacterModel: parte '%s' não encontrada no .glb; usando modelo simples." % need)
			return false

	# Tronco e acessórios do corpo.
	for nm in ["Pelvis", "Neck", "ShoulderL", "ShoulderR"]:
		_attach(parts, nm, self, Vector3.ZERO)
	for nm in ["Chest", "Skirt", "Hem", "Belt", "Buckle"]:
		_coat_parts.append(_attach(parts, nm, self, Vector3.ZERO))
	_skirt_parts.append(parts["Skirt"] as Node3D)
	_skirt_parts.append(parts["Hem"] as Node3D)
	_belt_parts.append(parts["Belt"] as Node3D)
	_belt_parts.append(parts["Buckle"] as Node3D)
	for nm in ["Scarf", "ScarfTail"]:
		_scarf_parts.append(_attach(parts, nm, self, Vector3.ZERO))

	# Pernas (quadril em y = 0,85; joelho em y = 0,43).
	_leg_l = _pivot(self, Vector3(-0.12, 0.85, 0))
	_leg_r = _pivot(self, Vector3(0.12, 0.85, 0))
	_attach(parts, "ThighL", _leg_l, Vector3(-0.12, 0.85, 0))
	_attach(parts, "ThighR", _leg_r, Vector3(0.12, 0.85, 0))
	_knee_l = _pivot(_leg_l, Vector3(0, -0.42, 0))
	_knee_r = _pivot(_leg_r, Vector3(0, -0.42, 0))
	_attach(parts, "ShinL", _knee_l, Vector3(-0.12, 0.43, 0))
	_attach(parts, "ShinR", _knee_r, Vector3(0.12, 0.43, 0))

	# Braços (ombro em y = 1,52; cotovelo em 1,22; mão em 0,91).
	_arm_l = _pivot(self, Vector3(-0.3, 1.52, 0))
	_arm_r = _pivot(self, Vector3(0.3, 1.52, 0))
	_attach(parts, "UpperArmL", _arm_l, Vector3(-0.3, 1.52, 0))
	_attach(parts, "UpperArmR", _arm_r, Vector3(0.3, 1.52, 0))
	_elbow_l = _pivot(_arm_l, Vector3(0, -0.3, 0))
	_elbow_r = _pivot(_arm_r, Vector3(0, -0.3, 0))
	_forearm_coat.append(_attach(parts, "ForearmCoatL", _elbow_l, Vector3(-0.3, 1.22, 0)))
	_forearm_coat.append(_attach(parts, "ForearmCoatR", _elbow_r, Vector3(0.3, 1.22, 0)))
	for nm in ["ForearmSkinL", "ForearmSkinR"]:
		var side := _elbow_l if nm.ends_with("L") else _elbow_r
		var fs := _attach(parts, nm, side, Vector3(-0.3 if nm.ends_with("L") else 0.3, 1.22, 0))
		fs.visible = false
		_forearm_skin.append(fs)
	_hand_l = _pivot(_elbow_l, Vector3(0, -0.31, 0))
	_hand_r = _pivot(_elbow_r, Vector3(0, -0.31, 0))
	_attach(parts, "HandL", _hand_l, Vector3(-0.3, 0.91, 0))
	_attach(parts, "HandR", _hand_r, Vector3(0.3, 0.91, 0))
	_mitten_parts.append(_attach(parts, "MittenL", _hand_l, Vector3(-0.3, 0.91, 0)))
	_mitten_parts.append(_attach(parts, "MittenR", _hand_r, Vector3(0.3, 0.91, 0)))
	_elbow_l.rotation.x = -0.2
	_elbow_r.rotation.x = -0.2

	# Cabeça com rosto; cabelo do modelo (Vanessa/Days) ou formas simples (moradores).
	_head = _pivot(self, Vector3(0, 1.8, 0))
	_attach(parts, "Head", _head, Vector3(0, 1.8, 0))
	match style:
		"vanessa":
			_attach(parts, "HairVanessa", _head, Vector3(0, 1.8, 0))
		"days":
			_attach(parts, "HairDays", _head, Vector3(0, 1.8, 0))
		_:
			_build_hair(style)
	root.queue_free()
	return true


# ------------------------------------------------------------------- poses

## style 0 e 1: golpes laterais; 2: golpe de cima (ou conjuração).
func play_attack(style: int) -> void:
	_atk_style = style
	_atk_t = 0.0
	_atk_dur = 0.38 if style == 2 else 0.30


func set_block(value: bool) -> void:
	_blocking = value


## Pose sentada (banco). Desliga a animação de andar enquanto estiver ativa.
func set_sitting(value: bool) -> void:
	_sitting = value
	if value:
		_leg_l.rotation.x = -1.45
		_leg_r.rotation.x = -1.45
		_knee_l.rotation.x = 1.45
		_knee_r.rotation.x = 1.45
		_arm_l.rotation = Vector3(-0.6, 0.0, 0.0)
		_arm_r.rotation = Vector3(-0.6, 0.0, 0.0)
		position.y = -0.42
	else:
		_leg_l.rotation.x = 0.0
		_leg_r.rotation.x = 0.0
		_knee_l.rotation.x = 0.0
		_knee_r.rotation.x = 0.0
		_arm_l.rotation = Vector3.ZERO
		_arm_r.rotation = Vector3.ZERO
		position.y = 0.0


## Poses de cena (cerimônia, família). "" volta à animação normal.
## "bouquet": braços à frente segurando algo; "hold_l"/"hold_r": um braço estendido para dar a mão;
## "cheer": braços para cima; "open": braços à frente, abrindo um presente.
func set_pose(pose_name: String) -> void:
	_pose = pose_name


func _apply_pose() -> void:
	match _pose:
		"bouquet":
			_arm_l.rotation = Vector3(-0.95, 0.0, -0.25)
			_arm_r.rotation = Vector3(-0.95, 0.0, 0.25)
			_elbow_l.rotation.x = -1.0
			_elbow_r.rotation.x = -1.0
		"hold_l":
			_arm_l.rotation = Vector3(-0.55, 0.0, -0.45)
			_elbow_l.rotation.x = -0.35
		"hold_r":
			_arm_r.rotation = Vector3(-0.55, 0.0, 0.45)
			_elbow_r.rotation.x = -0.35
		"reach":
			_arm_l.rotation = Vector3(-1.45, 0.0, -0.12)
			_arm_r.rotation = Vector3(-1.45, 0.0, 0.12)
			_elbow_l.rotation.x = -0.12
			_elbow_r.rotation.x = -0.12
		"cheer":
			_arm_l.rotation = Vector3(-2.7, 0.0, -0.3)
			_arm_r.rotation = Vector3(-2.7, 0.0, 0.3)
			_elbow_l.rotation.x = -0.2
			_elbow_r.rotation.x = -0.2
		"open":
			_arm_l.rotation = Vector3(-1.0, 0.0, -0.2)
			_arm_r.rotation = Vector3(-1.0, 0.0, 0.2)
			_elbow_l.rotation.x = -0.8
			_elbow_r.rotation.x = -0.8


## Deixa a personagem com proporção de criança (cabeça maior). A escala do corpo é por fora.
func make_child() -> void:
	_head.scale = Vector3.ONE * 1.3
	_head.position.y = 1.74


# ----------------------------------------------------------------- roupas

func _set_visible(list: Array[Node3D], value: bool) -> void:
	for n in list:
		n.visible = value


## Vestido de casamento: saia longa em A, corpete, faixa na cintura e braços de fora.
func wear_dress(dress: Color, accent: Color) -> void:
	_set_visible(_mitten_parts, false)
	_set_visible(_coat_parts, false)
	_set_visible(_scarf_parts, false)
	_set_visible(_forearm_coat, false)
	_set_visible(_forearm_skin, true)
	_coat_mat.albedo_color = dress
	_trim_mat.albedo_color = accent
	if _dress != null and is_instance_valid(_dress):
		_dress.queue_free()
	_dress = Node3D.new()
	add_child(_dress)
	var dm := _m(dress)
	var bodice := _partm(_dress, _cyl(0.2, 0.15, 0.5), Vector3(0, 1.30, 0), dm)
	bodice.scale = Vector3(1.2, 1.0, 0.76)
	var neck_cut := _part(_dress, _ball(0.12), Vector3(0, 1.56, 0.06), _skin)
	neck_cut.scale = Vector3(1.25, 0.55, 0.75)
	var sash := _part(_dress, _cyl(0.158, 0.158, 0.06), Vector3(0, 1.05, 0), accent)
	sash.scale = Vector3(1.2, 1.0, 0.8)
	var skirt := _partm(_dress, _cyl(0.17, 0.6, 0.95, 16), Vector3(0, 0.58, 0), dm)
	skirt.scale = Vector3(1.0, 1.0, 0.95)
	var tulle := _partm(_dress, _cyl(0.2, 0.66, 0.7, 16), Vector3(0, 0.45, 0), _alpha_m(Color(dress.r, dress.g, dress.b, 0.55)))
	tulle.scale = Vector3(1.0, 1.0, 0.95)
	var hem := _part(_dress, _cyl(0.605, 0.615, 0.05, 16), Vector3(0, 0.12, 0), accent)
	hem.scale = Vector3(1.0, 1.0, 0.95)


## Roupa de casa no Natal: suéter e calça, sem saia, cinto nem cachecol.
func wear_cozy(sweater: Color, accent: Color) -> void:
	_set_visible(_mitten_parts, false)
	_set_visible(_skirt_parts, false)
	_set_visible(_belt_parts, false)
	_set_visible(_scarf_parts, false)
	_coat_mat.albedo_color = sweater
	_trim_mat.albedo_color = accent


# ------------------------------------------------------------------ corpo

func _build_leg(leg: Node3D, pants: Color, boot: Color) -> Node3D:
	_part(leg, _cyl(0.095, 0.075, 0.42), Vector3(0, -0.21, 0), pants)
	var knee := Node3D.new()
	knee.position = Vector3(0, -0.42, 0)
	leg.add_child(knee)
	_part(knee, _ball(0.078), Vector3.ZERO, pants)
	_part(knee, _cyl(0.072, 0.055, 0.4), Vector3(0, -0.2, 0), pants)
	_part(knee, _cyl(0.078, 0.068, 0.3), Vector3(0, -0.26, 0), boot)
	_partm(knee, _cyl(0.087, 0.087, 0.05), Vector3(0, -0.11, 0), _trim_mat)
	_part(knee, _cube(0.15, 0.08, 0.3), Vector3(0, -0.39, 0.06), boot)
	return knee


## Retorna o cotovelo. A mão fica em `hand_out[0]`.
func _build_arm(arm: Node3D, side: float, hand_out: Array) -> Node3D:
	_partm(arm, _cyl(0.07, 0.06, 0.3), Vector3(0, -0.15, 0), _coat_mat)
	var elbow := Node3D.new()
	elbow.position = Vector3(0, -0.3, 0)
	arm.add_child(elbow)
	_partm(elbow, _ball(0.06), Vector3.ZERO, _coat_mat)
	var f1 := _partm(elbow, _cyl(0.06, 0.05, 0.28), Vector3(0, -0.14, 0), _coat_mat)
	var f2 := _partm(elbow, _cyl(0.058, 0.058, 0.05), Vector3(0, -0.26, 0), _trim_mat)
	_forearm_coat.append(f1)
	_forearm_coat.append(f2)
	var fs := _part(elbow, _cyl(0.05, 0.04, 0.28), Vector3(0, -0.14, 0), _skin)
	fs.visible = false
	_forearm_skin.append(fs)
	var hand := Node3D.new()
	hand.position = Vector3(0, -0.31, 0)
	elbow.add_child(hand)
	var palm := _part(hand, _ball(0.055), Vector3.ZERO, _skin)
	palm.scale = Vector3(0.9, 1.1, 0.8)
	_part(hand, _ball(0.024), Vector3(-side * 0.04, 0.0, 0.035), _skin)   # polegar
	var mit := _partm(hand, _ball(0.066), Vector3(0, 0.005, 0), _trim_mat)
	mit.scale = Vector3(0.95, 1.12, 0.88)
	_mitten_parts.append(mit)
	var cuff := _partm(hand, _cyl(0.062, 0.062, 0.05), Vector3(0, 0.05, 0), _trim_mat)
	_mitten_parts.append(cuff)
	hand_out.append(hand)
	return elbow


## curly = true gera o estilo antigo cacheado; senão "medium". `style` tem prioridade:
## "medium", "long", "pigtails", "short" ou "curly".
func build(curly: bool, skin: Color, coat: Color, trim: Color, scarf: Color, hair: Color = HAIR_BLACK, style: String = "") -> void:
	_skin = skin
	_hair = hair
	_scarf_col = scarf
	if style == "":
		style = "curly" if curly else "medium"
	_coat_mat = StandardMaterial3D.new()
	_coat_mat.albedo_color = coat
	_coat_mat.roughness = 0.85
	_trim_mat = StandardMaterial3D.new()
	_trim_mat.albedo_color = trim
	_trim_mat.roughness = 0.85
	if _build_from_glb(style):
		return
	_build_procedural(curly, skin, coat, trim, scarf, hair, style)


## Versão antiga, feita só de formas simples. Fica como reserva caso o modelo .glb não carregue.
func _build_procedural(_curly: bool, skin: Color, coat: Color, trim: Color, scarf: Color, hair: Color, style: String) -> void:
	_skin = skin
	_hair = hair
	if style == "vanessa":
		style = "medium"
	elif style == "days":
		style = "long"

	_coat_mat = StandardMaterial3D.new()
	_coat_mat.albedo_color = coat
	_coat_mat.roughness = 0.85
	_trim_mat = StandardMaterial3D.new()
	_trim_mat.albedo_color = trim
	_trim_mat.roughness = 0.85
	var boot := Color(0.20, 0.13, 0.10)
	var pants := Color(0.16, 0.14, 0.20)

	# Pernas (quadril em y = 0.85, joelho articulado)
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.12, 0.85, 0)
	add_child(_leg_l)
	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.12, 0.85, 0)
	add_child(_leg_r)
	_knee_l = _build_leg(_leg_l, pants, boot)
	_knee_r = _build_leg(_leg_r, pants, boot)

	# Quadril, cintura e tronco
	var pelvis := _part(self, _ball(0.17), Vector3(0, 0.95, 0), pants)
	pelvis.scale = Vector3(1.25, 0.8, 0.85)
	var chest := _partm(self, _cyl(0.2, 0.15, 0.52), Vector3(0, 1.30, 0), _coat_mat)
	chest.scale = Vector3(1.28, 1.0, 0.78)
	_coat_parts.append(chest)
	var skirt := _partm(self, _cyl(0.17, 0.33, 0.42), Vector3(0, 0.83, 0), _coat_mat)
	skirt.scale = Vector3(1.0, 1.0, 0.92)
	var hem := _partm(self, _cyl(0.335, 0.34, 0.07), Vector3(0, 0.63, 0), _trim_mat)
	hem.scale = Vector3(1.0, 1.0, 0.92)
	var belt := _part(self, _cyl(0.157, 0.157, 0.07), Vector3(0, 1.05, 0), Color(0.30, 0.18, 0.10))
	belt.scale = Vector3(1.28, 1.0, 0.82)
	var buckle := _part(self, _cube(0.09, 0.08, 0.03), Vector3(0, 1.05, 0.13), Color(0.9, 0.75, 0.3))
	for n in [skirt, hem]:
		_coat_parts.append(n)
		_skirt_parts.append(n)
	for n in [belt, buckle]:
		_coat_parts.append(n)
		_belt_parts.append(n)

	# Pescoço e cachecol
	_part(self, _cyl(0.05, 0.056, 0.14), Vector3(0, 1.62, 0), skin)
	var sc := _part(self, _cyl(0.14, 0.19, 0.14), Vector3(0, 1.60, 0), scarf)
	sc.scale = Vector3(1.05, 1.0, 0.95)
	var tail := _part(self, _cube(0.11, 0.4, 0.05), Vector3(0.1, 1.38, 0.19), scarf)
	_scarf_parts.append(sc)
	_scarf_parts.append(tail)

	# Ombros e braços (cotovelo articulado)
	for sx in [-1.0, 1.0]:
		var sh := _partm(self, _ball(0.085), Vector3(sx * 0.26, 1.52, 0), _coat_mat)
		sh.scale = Vector3(1.0, 0.95, 0.95)
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.3, 1.52, 0)
	add_child(_arm_l)
	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.3, 1.52, 0)
	add_child(_arm_r)
	var hl: Array = []
	var hr: Array = []
	_elbow_l = _build_arm(_arm_l, -1.0, hl)
	_elbow_r = _build_arm(_arm_r, 1.0, hr)
	_hand_l = hl[0]
	_hand_r = hr[0]
	_elbow_l.rotation.x = -0.2
	_elbow_r.rotation.x = -0.2

	_build_head(skin, hair, style)


func _build_head(skin: Color, hair: Color, style: String) -> void:
	_head = Node3D.new()
	_head.position = Vector3(0, 1.8, 0)
	add_child(_head)
	var skull := _part(_head, _ball(0.19), Vector3.ZERO, skin)
	skull.scale = Vector3(0.93, 1.08, 0.97)
	var jaw := _part(_head, _ball(0.15), Vector3(0, -0.08, 0.02), skin)
	jaw.scale = Vector3(0.95, 0.85, 0.9)
	for sx in [-1.0, 1.0]:
		var ear := _part(_head, _ball(0.04), Vector3(sx * 0.178, -0.01, 0.0), skin)
		ear.scale = Vector3(0.5, 1.0, 0.8)

	# Olhos: esclera, íris, pupila e brilho; cílios e sobrancelhas.
	for sx in [-0.07, 0.07]:
		var white := _part(_head, _ball(0.036), Vector3(sx, 0.0, 0.165), Color(0.97, 0.97, 0.98))
		white.scale = Vector3(1.0, 0.85, 0.45)
		var iris := _part(_head, _ball(0.026), Vector3(sx, 0.0, 0.178), Color(0.16, 0.09, 0.06))
		iris.scale = Vector3(1.0, 1.0, 0.4)
		_part(_head, _ball(0.013), Vector3(sx, 0.0, 0.186), Color(0.02, 0.02, 0.03))
		_part(_head, _ball(0.008), Vector3(sx + 0.01, 0.012, 0.19), Color(1, 1, 1))
		_part(_head, _cube(0.075, 0.008, 0.012), Vector3(sx, 0.032, 0.172), Color(0.05, 0.04, 0.05))
		var brow := _hair_part(_head, _cube(0.07, 0.014, 0.016), Vector3(sx, 0.058, 0.168))
		brow.rotation.z = 0.12 if sx < 0.0 else -0.12
	var nose := _part(_head, _ball(0.022), Vector3(0, -0.035, 0.19), skin.lerp(Color(0.6, 0.35, 0.3), 0.12))
	nose.scale = Vector3(1.0, 0.8, 1.0)
	var lips := Color(0.68, 0.24, 0.28)
	_part(_head, _cube(0.07, 0.012, 0.02), Vector3(0, -0.092, 0.172), lips)
	for sx in [-0.04, 0.04]:
		_part(_head, _ball(0.009), Vector3(sx, -0.086, 0.17), lips)
	for sx in [-0.12, 0.12]:
		var cheek := _part(_head, _ball(0.03), Vector3(sx, -0.045, 0.16), skin.lerp(Color(0.9, 0.35, 0.35), 0.35))
		cheek.scale = Vector3(1, 0.6, 0.3)

	_build_hair(style)


## Cabelos feitos de formas simples (moradores, crianças e modelo de reserva).
func _build_hair(style: String) -> void:
	match style:
		"long":
			_hair_cap()
			_hair_fringe(true)
			_hair_back(0.7, 0.0, -0.135)
			_hair_front_locks(0.5, 0.2, -0.26, 0.12)
		"pigtails":
			_hair_cap()
			_hair_fringe(false)
			_hair_back(0.3, 0.0, -0.1)
			for sx in [-1.0, 1.0]:
				var tail := _hair_part(_head, _caps(0.06, 0.34), Vector3(sx * 0.25, -0.08, -0.03))
				tail.rotation.z = -sx * 0.45
				_part(_head, _cube(0.07, 0.05, 0.05), Vector3(sx * 0.2, 0.06, -0.02), Color(0.85, 0.12, 0.2))
		"short":
			_hair_cap()
			_hair_fringe(false)
			for i in 5:
				var a := -0.8 + 0.4 * float(i)
				_hair_part(_head, _ball(0.05), Vector3(sin(a) * 0.17, 0.2, cos(a) * 0.05 - 0.01))
		"curly":
			_build_curly_hair()
		_:
			_hair_cap()
			_hair_fringe(true)
			_hair_back(0.42, 0.0, -0.115)
			_hair_front_locks(0.3, 0.18, -0.08, 0.05)


## Calota de cabelo: cobre o topo, o fundo e as laterais, e deixa o rosto livre.
func _hair_cap() -> void:
	var cap := _hair_part(_head, _ball(0.205), Vector3(0, 0.045, -0.03))
	cap.scale = Vector3(1.0, 1.0, 1.0)


## Franja de lado (repartida): duas mechas achatadas sobre a testa.
func _hair_fringe(swept: bool) -> void:
	var a := _hair_part(_head, _ball(0.09), Vector3(-0.07, 0.105, 0.135))
	a.scale = Vector3(1.5, 0.45, 0.7)
	a.rotation.z = 0.25 if swept else 0.0
	var b := _hair_part(_head, _ball(0.085), Vector3(0.075, 0.1, 0.138))
	b.scale = Vector3(1.4, 0.45, 0.7)
	b.rotation.z = -0.15 if swept else 0.0


## Cabelo caindo atrás (comprimento em metros do corpo da mecha).
func _hair_back(length: float, x: float, z: float) -> void:
	var back := _hair_part(_head, _caps(0.17, length), Vector3(x, -0.12 - (length - 0.42) * 0.5, z))
	back.scale = Vector3(1.0, 1.0, 0.55)


func _hair_front_locks(length: float, x: float, y: float, z: float) -> void:
	for sx in [-1.0, 1.0]:
		var lock := _hair_part(_head, _caps(0.042, length), Vector3(sx * x, y, z))
		lock.rotation.z = -sx * 0.05


func _build_curly_hair() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	_hair_cap()
	for i in 46:
		var a := rng.randf() * TAU
		var elev := rng.randf_range(-0.2, 1.0)
		var back_bias := rng.randf_range(0.0, 1.0)
		var r := 0.22 + rng.randf() * 0.05
		var dir := Vector3(sin(a) * (1.0 - elev * 0.5), elev, cos(a) * (1.0 - elev * 0.5))
		if dir.z > 0.2 and elev < 0.7:
			dir.z *= 0.1                       # abre espaço para o rosto
		dir = dir.normalized()
		_hair_part(_head, _ball(rng.randf_range(0.065, 0.095)), dir * r + Vector3(0, 0.02, -0.03 * back_bias))
	for i in 20:
		var side := -1.0 if i % 2 == 0 else 1.0
		_hair_part(_head, _ball(rng.randf_range(0.065, 0.09)), Vector3(side * rng.randf_range(0.1, 0.24), rng.randf_range(-0.42, -0.06), rng.randf_range(-0.22, -0.04)))


# --------------------------------------------------------------- animação

## speed_ratio: 0 = parada, 1 = andando, ~1.8 = correndo.
func animate(delta: float, speed_ratio: float, airborne: bool) -> void:
	if _sitting:
		return
	_t += delta * (6.0 + speed_ratio * 3.0)
	var amt := clampf(speed_ratio, 0.0, 1.6)
	var swing := sin(_t) * 0.75 * amt
	var kl := 0.0
	var kr := 0.0
	var el := -0.2
	if airborne:
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, -0.5, 10.0 * delta)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.4, 10.0 * delta)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -0.8, 10.0 * delta)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -0.8, 10.0 * delta)
		kl = 0.5
		kr = 0.9
	else:
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing
		_arm_l.rotation.x = -swing * 0.9
		_arm_r.rotation.x = swing * 0.9
		kl = maxf(0.0, -cos(_t)) * 0.9 * amt
		kr = maxf(0.0, cos(_t)) * 0.9 * amt
		el = -0.2 - clampf(speed_ratio - 0.5, 0.0, 1.2) * 0.7
	_knee_l.rotation.x = kl
	_knee_r.rotation.x = kr
	_elbow_l.rotation.x = el
	_elbow_r.rotation.x = el
	_arm_l.rotation.y = 0.0
	_arm_l.rotation.z = 0.0
	_arm_r.rotation.y = 0.0
	_arm_r.rotation.z = 0.0
	if _atk_t >= 0.0:
		_atk_t += delta
		var p := clampf(_atk_t / _atk_dur, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - p, 2.0)
		match _atk_style:
			0:
				_arm_r.rotation = Vector3(lerpf(-2.6, 0.4, e), 0.0, lerpf(0.3, -0.5, e))
			1:
				_arm_r.rotation = Vector3(-1.5, lerpf(0.9, -0.9, e), lerpf(1.1, -0.9, e))
			_:
				_arm_r.rotation = Vector3(lerpf(-3.0, 0.8, e), 0.0, 0.0)
		_arm_l.rotation.x = lerpf(-0.5, 0.2, e)
		_elbow_r.rotation.x = -0.1
		if p >= 1.0:
			_atk_t = -1.0
	elif _blocking:
		_arm_l.rotation = Vector3(-1.2, 0.0, 0.5)
		_arm_r.rotation = Vector3(-1.4, 0.0, -0.4)
		_elbow_l.rotation.x = -0.6
		_elbow_r.rotation.x = -0.6
	if _pose != "":
		_apply_pose()
	if speed_ratio < 0.05 and not airborne:
		_head.rotation.z = sin(_t * 0.25) * 0.03
		position.y = sin(_t * 0.4) * 0.01
	else:
		_head.rotation.z = 0.0
		position.y = absf(sin(_t)) * 0.05 * clampf(speed_ratio, 0.0, 1.6)


## Rolamento da esquiva: progress vai de 0 a 1. Gira o corpo em torno do centro.
func set_roll(progress: float) -> void:
	if progress <= 0.0 or progress >= 1.0:
		rotation.x = 0.0
		return
	var ang := progress * TAU
	rotation.x = ang
	var center := Vector3(0, 0.9, 0)
	position = center - Basis(Vector3.RIGHT, ang) * center
