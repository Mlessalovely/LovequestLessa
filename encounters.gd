class_name Encounters
extends Node3D
## Inimigos do mundo: gelinhos pelos acampamentos, Flores-de-Geada na clareira, ingredientes
## da Lindalva e o Guardião da Geada, que só aparece diante do castelo quando a missão final chega lá.

const CAMPS := [
	Vector2(90.0, -70.0),
	Vector2(-90.0, -20.0),
	Vector2(60.0, 150.0),
	Vector2(-120.0, 120.0),
	Vector2(20.0, -130.0),
	Vector2(-95.0, -70.0),
	Vector2(95.0, 115.0),
]
const INGREDIENTS := [
	{"id": "ing_canela", "item": "canela", "name": "canela", "pos": Vector2(-58.0, -12.0)},
	{"id": "ing_cravo", "item": "cravo", "name": "cravo-da-índia", "pos": Vector2(-46.0, 46.0)},
	{"id": "ing_gengibre", "item": "gengibre", "name": "gengibre", "pos": Vector2(22.0, 60.0)},
]
const ORNAMENTS := [
	Vector2(52.0, -38.0), Vector2(-60.0, 48.0), Vector2(112.0, -30.0), Vector2(-35.0, -85.0),
	Vector2(-95.0, 75.0), Vector2(30.0, 95.0), Vector2(-20.0, 150.0), Vector2(-150.0, 10.0),
]
const FAR_DISTANCE := 80.0

var player: Player

var _t: Terrain
var _props: WorldProps
var _boss: Enemy
var _refill_t := 0.0
var _boss_started := false
var _acc := 0.0
var _mats := {}


func build(terrain: Terrain, props: WorldProps) -> void:
	_t = terrain
	_props = props
	_build_flowers()
	_build_ingredients()
	_build_ornaments()
	_build_clearing_guards()
	for i in CAMPS.size():
		var c: Vector2 = CAMPS[i]
		var count := 4 if c == QuestGuide.LAKE_CAMP else 2 + (i % 2)
		for k in count:
			var a := TAU * float(k) / float(count) + float(i)
			_spawn("gelinho", c + Vector2(cos(a), sin(a)) * 3.0)


func _ground(p: Vector2) -> float:
	return _t.height_at(p.x, p.y)


func _spawn(id: String, p: Vector2) -> Enemy:
	var c := _props.find_clear(p.x, p.y, 1.0)
	var e := Enemy.make(id, Vector3(c.x, _ground(c) + 0.2, c.y))
	e.position = e.spawn_pos
	add_child(e)
	return e


# ------------------------------------------------------------- Clareira

func _build_clearing_guards() -> void:
	var c := Terrain.CLEARING_CENTER
	for k in 4:
		var a := TAU * float(k) / 4.0 + 0.6
		_spawn("gelinho", c + Vector2(cos(a), sin(a)) * 9.0)


func _mat(color: Color, unshaded := false, alpha := 1.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(), unshaded, alpha]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color.r, color.g, color.b, alpha)
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[key] = m
	return _mats[key]


func _build_flowers() -> void:
	var c := Terrain.CLEARING_CENTER
	var offsets := [Vector2(6.0, 3.0), Vector2(-5.0, 6.0), Vector2(1.0, -7.0)]
	for i in offsets.size():
		var id := "flor_%d" % (i + 1)
		if GameState.is_collected(id):
			continue
		var p: Vector2 = c + offsets[i]
		var root := Node3D.new()
		root.position = Vector3(p.x, _ground(p), p.y)
		add_child(root)
		# Haste, pétalas azuis brilhantes e um halo suave.
		var stem := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.05
		cm.height = 0.5
		cm.radial_segments = 6
		cm.rings = 1
		stem.mesh = cm
		stem.material_override = _mat(Color(0.25, 0.60, 0.35))
		stem.position = Vector3(0, 0.25, 0)
		root.add_child(stem)
		for k in 6:
			var a := TAU * float(k) / 6.0
			var petal := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.11
			sm.height = 0.22
			sm.radial_segments = 8
			sm.rings = 4
			petal.mesh = sm
			petal.material_override = _mat(Color(0.55, 0.92, 1.0), true)
			petal.position = Vector3(cos(a) * 0.16, 0.54, sin(a) * 0.16)
			root.add_child(petal)
		var halo := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.55
		hm.height = 1.1
		hm.radial_segments = 10
		hm.rings = 5
		halo.mesh = hm
		halo.material_override = _mat(Color(0.5, 0.85, 1.0), true, 0.18)
		halo.position = Vector3(0, 0.5, 0)
		root.add_child(halo)

		var spot := Spot.new()
		spot.prompt = "Colher Flor-de-Geada"
		spot.radius = 2.4
		spot.handler = _pick_flower.bind(id, root)
		root.add_child(spot)


func _pick_flower(_who: Node3D, id: String, root: Node3D) -> void:
	if not Quests.is_active(Quests.MAIN_QUEST):
		EventBus.toast.emit("Uma flor azul que brilha no frio. A Mirian deve saber algo sobre ela.")
		return
	GameState.mark_collected(id)
	GameState.add_item("flor_geada")
	Audio.sfx("pickup")
	EventBus.toast.emit("Você colheu: Flor-de-Geada")
	Quests.add_progress(Quests.MAIN_QUEST, "flores")
	root.queue_free()


# ------------------------------------------------------- ingredientes (Lindalva)

func _build_ingredients() -> void:
	for ing in INGREDIENTS:
		var id: String = ing["id"]
		if GameState.is_collected(id):
			continue
		var c := _props.find_clear(ing["pos"].x, ing["pos"].y, 1.5)
		var root := Node3D.new()
		root.position = Vector3(c.x, _ground(c), c.y)
		add_child(root)
		# Uma trouxinha de pano amarrada, com um brilho quente para chamar a atenção.
		var bag := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.24
		sm.height = 0.42
		sm.radial_segments = 8
		sm.rings = 4
		bag.mesh = sm
		bag.material_override = _mat(Color(0.72, 0.52, 0.30))
		bag.position = Vector3(0, 0.22, 0)
		root.add_child(bag)
		var tie := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.05
		tm.bottom_radius = 0.09
		tm.height = 0.14
		tm.radial_segments = 6
		tm.rings = 1
		tie.mesh = tm
		tie.material_override = _mat(Color(0.8, 0.2, 0.2))
		tie.position = Vector3(0, 0.46, 0)
		root.add_child(tie)
		var glow := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.6
		gm.height = 1.2
		gm.radial_segments = 10
		gm.rings = 5
		glow.mesh = gm
		glow.material_override = _mat(Color(1.0, 0.8, 0.4), true, 0.16)
		glow.position = Vector3(0, 0.4, 0)
		root.add_child(glow)
		var spot := Spot.new()
		spot.prompt = "Pegar " + String(ing["name"])
		spot.radius = 2.4
		spot.handler = _pick_ingredient.bind(ing, root)
		root.add_child(spot)


func _pick_ingredient(_who: Node3D, ing: Dictionary, root: Node3D) -> void:
	if not Quests.is_active("biscoitos"):
		EventBus.toast.emit("Uma trouxinha de %s. Parece que alguém na vila precisa disso." % ing["name"])
		return
	GameState.mark_collected(ing["id"])
	GameState.add_item(ing["item"])
	Audio.sfx("pickup")
	EventBus.toast.emit("Você pegou: " + String(ing["name"]))
	Quests.add_progress("biscoitos", "ingredientes")
	root.queue_free()


# ------------------------------------------- enfeites da árvore (Zenetinha)

func _build_ornaments() -> void:
	var cols := TreeDecor.PALETTE
	for i in ORNAMENTS.size():
		var id := "orn_%d" % i
		if GameState.is_collected(id):
			continue
		var pos: Vector2 = ORNAMENTS[i]
		var c := _props.find_clear(pos.x, pos.y, 1.5)
		var root := Node3D.new()
		root.position = Vector3(c.x, _ground(c), c.y)
		add_child(root)
		var col: Color = cols[i % cols.size()]
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.56
		sm.radial_segments = 10
		sm.rings = 5
		ball.mesh = sm
		ball.material_override = _mat(col, true)
		ball.position = Vector3(0, 0.5, 0)
		root.add_child(ball)
		var glow := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.8
		gm.height = 1.6
		gm.radial_segments = 10
		gm.rings = 5
		glow.mesh = gm
		glow.material_override = _mat(col, true, 0.18)
		glow.position = Vector3(0, 0.55, 0)
		root.add_child(glow)
		var beam := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.07
		bm.bottom_radius = 0.07
		bm.height = 9.0
		bm.radial_segments = 6
		bm.rings = 1
		beam.mesh = bm
		beam.material_override = _mat(col, true, 0.22)
		beam.position = Vector3(0, 4.5, 0)
		root.add_child(beam)
		var spot := Spot.new()
		spot.prompt = "Pegar enfeite"
		spot.radius = 2.4
		spot.handler = _pick_ornament.bind(id, root)
		root.add_child(spot)


func _pick_ornament(_who: Node3D, id: String, root: Node3D) -> void:
	if Quests.is_done(TreeDecor.QUEST):
		EventBus.toast.emit("A árvore já está toda enfeitada.")
		return
	if Quests.state(TreeDecor.QUEST) == "inactive":
		Quests.start(TreeDecor.QUEST)
		EventBus.toast.emit("Nova missão: Enfeites para a Árvore. Pendure-os na árvore da praça.")
	GameState.mark_collected(id)
	GameState.add_item(TreeDecor.ITEM)
	Audio.sfx("pickup")
	EventBus.toast.emit("Você pegou um enfeite (%d). Pendure na árvore da praça." % GameState.item_count(TreeDecor.ITEM))
	root.queue_free()


# ----------------------------------------------------------------- chefe

## O Guardião só desperta quando a jogadora chega ao pátio depois de ajudar o Guarda Diego:
## ele sobe do chão, fala e só então a luta começa.
func _try_boss_intro(p: Vector3) -> void:
	if _boss_started:
		return
	var q := Quests.FINAL_QUEST
	if not Quests.is_active(q):
		return
	if not Quests.objective_done(q, "castelo") or not Quests.objective_done(q, "estrada"):
		return
	if Quests.objective_done(q, "guardiao"):
		return
	if Vector2(p.x, p.z).distance_to(QuestGuide.ARENA) > 30.0:
		return
	_boss_started = true
	_boss = _spawn(Quests.GUARDIAN_ID, QuestGuide.ARENA)
	_boss.begin_intro()
	EventBus.toast.emit("O chão do pátio começa a tremer...")
	await get_tree().create_timer(3.2).timeout
	var tries := 0
	while is_inside_tree() and not Spot.say(get_tree(), "guardiao_intro", _on_intro_done):
		await get_tree().create_timer(0.4).timeout
		tries += 1
		if tries > 25:
			_on_intro_done()
			return


func _on_intro_done() -> void:
	if _boss != null and is_instance_valid(_boss) and not _boss.is_dead():
		_boss.end_intro()


## Garante que as missões de "afastar gelinhos" sempre tenham inimigos suficientes no mundo:
## se faltarem, 2 novos aparecem no acampamento do lago (só quando a jogadora está longe).
func _ensure_gelinhos(p: Vector3) -> void:
	var need := 0
	for qid in [Quests.LANTERN_QUEST, "gelinhos_estrada"]:
		if Quests.is_active(qid) and not Quests.objective_done(qid, "gelinhos"):
			need = maxi(need, QuestData.target(qid, "gelinhos") - Quests.progress(qid, "gelinhos"))
	if need <= 0:
		return
	var alive := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		var en := n as Enemy
		if en != null and not en.is_dead() and en.type_id == "gelinho":
			alive += 1
	if alive >= need + 1:
		return
	var c := QuestGuide.LAKE_CAMP
	if Vector2(p.x, p.z).distance_to(c) < 45.0:
		return
	for k in 2:
		var a := TAU * float(k) / 2.0 + randf() * 3.0
		_spawn("gelinho", c + Vector2(cos(a), sin(a)) * 3.0)


func _process(delta: float) -> void:
	# Inimigos muito longe ficam parados: poupa processamento no navegador.
	_acc += delta
	if _acc < 0.6 or player == null:
		return
	_acc = 0.0
	var p := player.global_position
	_try_boss_intro(p)
	_refill_t += 0.6
	if _refill_t >= 6.0:
		_refill_t = 0.0
		_ensure_gelinhos(p)
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead():
			continue
		var far := Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length() > FAR_DISTANCE
		e.set_physics_process(not far)
		e.set_process(not far)
		e.visible = not far
