class_name StageFamily
extends Node3D
## Visão da família: uma sala aconchegante na noite de Natal, com lareira, árvore e presentes.
## Vanessa e Days no sofá, Isabela e o Lucas abrindo presentes. Use `await play()`.

const ORIGIN := Vector3(3200.0, 0.0, 3000.0)

var rig: StageRig

var _vanessa: CharacterModel
var _days: CharacterModel
var _girl: CharacterModel
var _boy: CharacterModel
var _girl_pivot: Node3D
var _boy_pivot: Node3D
var _girl_box: MeshInstance3D
var _boy_box: MeshInstance3D
var _speeds := {}
var _actors: Array[CharacterModel] = []
var _fire_light: OmniLight3D
var _flames: Array[MeshInstance3D] = []
var _t := 0.0


func build() -> void:
	position = ORIGIN
	_build_room()
	_build_fireplace()
	_build_tree_and_gifts()
	_build_sofa()
	_build_memory_extras()
	_build_people()
	StageKit.omni(self, Vector3(0, 3.0, 1.0), Color(1.0, 0.86, 0.65), 0.9, 12.0)
	rig = StageRig.new()
	add_child(rig)
	rig.setup(ORIGIN + Vector3(-3.5, 2.3, 7.5), ORIGIN + Vector3(0.0, 1.0, -1.0), 55.0)


func _build_room() -> void:
	var wall := StageKit.mat(Color(0.93, 0.86, 0.74))
	StageKit.box(self, Vector3(11.0, 0.2, 9.0), Vector3(0, -0.1, 0), StageKit.mat(Color(0.52, 0.34, 0.20)))
	StageKit.box(self, Vector3(11.0, 3.4, 0.2), Vector3(0, 1.7, -4.0), wall)
	StageKit.box(self, Vector3(0.2, 3.4, 9.0), Vector3(-5.5, 1.7, 0), wall)
	StageKit.box(self, Vector3(0.2, 3.4, 9.0), Vector3(5.5, 1.7, 0), wall)
	StageKit.box(self, Vector3(11.0, 0.2, 9.0), Vector3(0, 3.5, 0), StageKit.mat(Color(0.85, 0.78, 0.66)))
	# tapete
	StageKit.cyl(self, 2.6, 2.6, 0.03, Vector3(0.5, 0.015, 0.3), StageKit.mat(Color(0.62, 0.14, 0.18)), 24)
	StageKit.cyl(self, 2.1, 2.1, 0.035, Vector3(0.5, 0.02, 0.3), StageKit.mat(Color(0.95, 0.90, 0.80)), 24)
	# janela com neve do lado de fora
	StageKit.box(self, Vector3(2.6, 1.7, 0.06), Vector3(2.4, 1.9, -3.86), StageKit.mat(Color(0.38, 0.52, 0.80), true))
	var frame := StageKit.mat(Color(0.42, 0.28, 0.16))
	StageKit.box(self, Vector3(2.8, 0.1, 0.12), Vector3(2.4, 2.8, -3.84), frame)
	StageKit.box(self, Vector3(2.8, 0.1, 0.12), Vector3(2.4, 1.0, -3.84), frame)
	StageKit.box(self, Vector3(0.1, 1.9, 0.12), Vector3(1.05, 1.9, -3.84), frame)
	StageKit.box(self, Vector3(0.1, 1.9, 0.12), Vector3(3.75, 1.9, -3.84), frame)
	StageKit.box(self, Vector3(0.06, 1.7, 0.1), Vector3(2.4, 1.9, -3.82), frame)
	StageKit.fall(self, Vector3(2.4, 3.0, -4.3), Vector3(1.3, 0.2, 0.2), Color(1, 1, 1), 40, 0.06, 4.0)
	# guirlanda de luzes na parede do fundo
	for i in 16:
		var x := -4.8 + float(i) * 0.58
		var y := 3.05 - 0.2 * sin(PI * float(i) / 15.0)
		var c := Color(1.0, 0.85, 0.5) if i % 2 == 0 else Color(1.0, 0.45, 0.4)
		StageKit.ball(self, 0.06, Vector3(x, y, -3.85), StageKit.mat(c, true))
	# quadro na parede
	StageKit.box(self, Vector3(1.0, 0.7, 0.05), Vector3(-2.8, 2.0, -3.87), StageKit.mat(Color(0.30, 0.22, 0.16)))
	StageKit.box(self, Vector3(0.88, 0.58, 0.06), Vector3(-2.8, 2.0, -3.85), StageKit.mat(Color(0.65, 0.78, 0.92)))


func _build_fireplace() -> void:
	var stone := StageKit.mat(Color(0.40, 0.36, 0.36))
	StageKit.box(self, Vector3(1.0, 2.4, 2.8), Vector3(-5.0, 1.2, -1.0), stone)
	StageKit.box(self, Vector3(0.12, 1.2, 1.7), Vector3(-4.46, 0.7, -1.0), StageKit.mat(Color(0.05, 0.03, 0.03)))
	StageKit.box(self, Vector3(1.3, 0.12, 3.1), Vector3(-4.95, 2.45, -1.0), StageKit.mat(Color(0.42, 0.28, 0.16)))
	for i in 3:
		var f := StageKit.ball(self, 0.28 - 0.04 * float(i), Vector3(-4.6, 0.45 + 0.1 * float(i), -1.0 + (float(i) - 1.0) * 0.4), StageKit.mat(Color(1.0, 0.55, 0.15), true), Vector3(1.0, 1.5, 1.0))
		_flames.append(f)
	_fire_light = StageKit.omni(self, Vector3(-3.6, 0.9, -1.0), Color(1.0, 0.6, 0.3), 1.4, 7.5)
	# meias penduradas
	for i in 4:
		var c := Color(0.8, 0.12, 0.18) if i % 2 == 0 else Color(0.2, 0.5, 0.32)
		StageKit.box(self, Vector3(0.12, 0.4, 0.2), Vector3(-4.35, 2.2, -1.9 + 0.6 * float(i)), StageKit.mat(c))


func _build_tree_and_gifts() -> void:
	var root := Node3D.new()
	root.position = Vector3(3.9, 0.0, -2.0)
	add_child(root)
	StageKit.cyl(root, 0.12, 0.16, 0.5, Vector3(0, 0.25, 0), StageKit.mat(Color(0.30, 0.20, 0.12)), 6)
	for i in 4:
		var r := 1.25 - 0.26 * float(i)
		StageKit.cyl(root, 0.04, r, 1.0, Vector3(0, 0.9 + 0.7 * float(i), 0), StageKit.mat(Color(0.12, 0.36, 0.24)), 10)
	var cols := [Color(1.0, 0.3, 0.3), Color(1.0, 0.85, 0.4), Color(0.5, 0.8, 1.0), Color(1.0, 0.6, 0.85)]
	for j in 18:
		var a := TAU * float(j) * 0.382
		var h := 0.8 + float(j % 9) * 0.3
		var rad := maxf(0.15, 1.1 - 0.35 * h * 0.5)
		StageKit.ball(root, 0.07, Vector3(cos(a) * rad, h, sin(a) * rad), StageKit.mat(cols[j % 4], true))
	var star := StageKit.ball(root, 0.2, Vector3(0, 3.65, 0), StageKit.mat(Color(1.0, 0.9, 0.4), true))
	star.scale = Vector3(1.0, 1.0, 0.5)
	StageKit.omni(root, Vector3(-0.3, 2.2, 1.2), Color(1.0, 0.85, 0.55), 1.0, 7.0)
	# presentes
	var gcols := [Color(0.8, 0.15, 0.2), Color(0.2, 0.5, 0.8), Color(0.9, 0.7, 0.2), Color(0.3, 0.6, 0.4), Color(0.7, 0.3, 0.7)]
	for k in 7:
		var sz := 0.38 + 0.12 * float(k % 3)
		var pos := Vector3(2.5 + float(k % 4) * 0.55, sz * 0.5, -0.6 + float(k / 4) * 0.7 - 1.0)
		StageKit.box(self, Vector3(sz, sz, sz), pos, StageKit.mat(gcols[k % 5]))
		StageKit.box(self, Vector3(sz + 0.02, sz + 0.02, 0.07), pos, StageKit.mat(Color(1.0, 0.95, 0.8)))


## O que a Vanessa fez pelo caminho aparece na sala: fotos do álbum (segredos), um varal com os
## bilhetes (se achou os 12 presentes) e mais enfeites e presentes (árvore completa).
func _build_memory_extras() -> void:
	# fotos na parede, uma por segredo descoberto
	var eggs: Array = GameState.data["eggs"]
	var slot := 0
	for id in Memories.ALBUM_ORDER:
		if not eggs.has(id):
			continue
		var tint: Color = Memories.ALBUM[id]["tint"]
		var x := -2.0 + 0.55 * float(slot)
		StageKit.box(self, Vector3(0.44, 0.54, 0.04), Vector3(x, 2.25, -3.88), StageKit.mat(Color(0.97, 0.94, 0.88)))
		StageKit.box(self, Vector3(0.36, 0.36, 0.05), Vector3(x, 2.31, -3.86), StageKit.mat(tint))
		slot += 1
	# varal de bilhetes (todos os presentes)
	if GameState.get_flag("gifts_all"):
		for i in 12:
			var x := -4.4 + 0.72 * float(i)
			var y := 2.7 - 0.12 * sin(PI * float(i) / 11.0)
			StageKit.box(self, Vector3(0.3, 0.22, 0.02), Vector3(x, y, -3.7), StageKit.mat(Color(1.0, 0.96, 0.86), false, 1.0, 0.25))
			StageKit.ball(self, 0.03, Vector3(x, y + 0.14, -3.7), StageKit.mat(Color(1.0, 0.85, 0.5), true))
		var gcols := [Color(0.8, 0.15, 0.2), Color(0.2, 0.5, 0.8), Color(0.9, 0.7, 0.2), Color(0.3, 0.6, 0.4)]
		for k in 8:
			var sz := 0.3 + 0.1 * float(k % 3)
			var pos := Vector3(1.6 + float(k % 4) * 0.48, sz * 0.5, 0.2 + float(k / 4) * 0.55)
			StageKit.box(self, Vector3(sz, sz, sz), pos, StageKit.mat(gcols[k % 4]))
			StageKit.box(self, Vector3(sz + 0.02, sz + 0.02, 0.06), pos, StageKit.mat(Color(1.0, 0.95, 0.8)))
	# árvore completa: mais enfeites e uma guirlanda dourada
	if GameState.get_flag("orn_all"):
		var root := Node3D.new()
		root.position = Vector3(3.9, 0.0, -2.0)
		add_child(root)
		for j in 14:
			var a := TAU * float(j) * 0.618
			var h := 0.9 + float(j) * 0.2
			var rad := maxf(0.2, 1.15 - 0.34 * h * 0.5)
			var col: Color = TreeDecor.PALETTE[j % TreeDecor.PALETTE.size()]
			StageKit.ball(root, 0.1, Vector3(cos(a) * rad, h, sin(a) * rad), StageKit.mat(col, false, 1.0, 1.2))
		for r in 5:
			var h2 := 1.1 + float(r) * 0.55
			StageKit.cyl(root, 1.05 - float(r) * 0.2, 1.05 - float(r) * 0.2, 0.03, Vector3(0, h2, 0), StageKit.mat(Color(1.0, 0.85, 0.4), false, 1.0, 0.6), 18)


func _build_sofa() -> void:
	var wine := StageKit.mat(Color(0.48, 0.14, 0.20))
	StageKit.box(self, Vector3(3.4, 0.5, 1.15), Vector3(-0.8, 0.25, -2.75), wine)
	StageKit.box(self, Vector3(3.4, 0.95, 0.28), Vector3(-0.8, 0.85, -3.25), wine)
	for sx in [-2.5, 0.9]:
		StageKit.box(self, Vector3(0.22, 0.75, 1.15), Vector3(sx, 0.4, -2.75), wine)
	StageKit.box(self, Vector3(0.7, 0.45, 0.12), Vector3(-0.8, 0.9, -3.05), StageKit.mat(Color(0.95, 0.88, 0.75)))
	# mesinha com duas canecas
	StageKit.cyl(self, 0.5, 0.5, 0.08, Vector3(-0.8, 0.4, -0.9), StageKit.mat(Color(0.40, 0.26, 0.15)), 14)
	StageKit.cyl(self, 0.07, 0.07, 0.4, Vector3(-0.8, 0.2, -0.9), StageKit.mat(Color(0.40, 0.26, 0.15)), 6)
	for sx in [-0.95, -0.65]:
		StageKit.cyl(self, 0.07, 0.06, 0.12, Vector3(sx, 0.5, -0.9), StageKit.mat(Color(0.95, 0.95, 0.9)), 8)


func _build_people() -> void:
	_vanessa = StageKit.make_vanessa(self, Vector3(-1.6, 0.0, -2.65), 0.0)
	_vanessa.wear_cozy(Color(0.74, 0.12, 0.18), Color(0.95, 0.92, 0.85))
	_vanessa.set_sitting(true)
	_days = StageKit.make_days(self, Vector3(-0.0, 0.0, -2.65), 0.0)
	_days.wear_cozy(Color(0.18, 0.46, 0.32), Color(0.95, 0.90, 0.80))
	_days.set_sitting(true)

	var skin := Color(0.87, 0.71, 0.59)
	_girl_pivot = Node3D.new()
	_girl_pivot.position = Vector3(2.4, 0.0, 0.2)
	_girl_pivot.rotation.y = 0.25
	add_child(_girl_pivot)
	_girl = CharacterModel.new()
	_girl.scale = Vector3.ONE * 0.62
	_girl_pivot.add_child(_girl)
	_girl.build(false, skin, Color(0.85, 0.18, 0.28), Color(0.95, 0.92, 0.85), Color(0.95, 0.92, 0.85), CharacterModel.HAIR_BLACK, "pigtails")
	_girl.make_child()
	_girl.wear_cozy(Color(0.85, 0.18, 0.28), Color(0.95, 0.92, 0.85))
	_girl.add_santa_hat()
	_girl_box = StageKit.box(_girl_pivot, Vector3(0.3, 0.3, 0.3), Vector3(0.0, 0.62, 0.42), StageKit.mat(Color(0.9, 0.2, 0.25)))
	StageKit.box(_girl_box, Vector3(0.32, 0.32, 0.06), Vector3.ZERO, StageKit.mat(Color(1.0, 0.95, 0.8)))

	_boy_pivot = Node3D.new()
	_boy_pivot.position = Vector3(1.3, 0.0, 0.8)
	_boy_pivot.rotation.y = -0.2
	add_child(_boy_pivot)
	_boy = CharacterModel.new()
	_boy.scale = Vector3.ONE * 0.58
	_boy_pivot.add_child(_boy)
	_boy.build(false, skin, Color(0.20, 0.42, 0.70), Color(0.95, 0.92, 0.85), Color(0.95, 0.92, 0.85), CharacterModel.HAIR_BLACK, "short")
	_boy.make_child()
	_boy.wear_cozy(Color(0.20, 0.42, 0.70), Color(0.95, 0.92, 0.85))
	_boy_box = StageKit.box(_boy_pivot, Vector3(0.28, 0.28, 0.28), Vector3(0.0, 0.58, 0.4), StageKit.mat(Color(0.25, 0.5, 0.85)))
	StageKit.box(_boy_box, Vector3(0.3, 0.3, 0.06), Vector3.ZERO, StageKit.mat(Color(1.0, 0.95, 0.8)))
	_actors = [_vanessa, _days, _girl, _boy]


func _process(delta: float) -> void:
	_t += delta
	for a in _actors:
		a.animate(delta, float(_speeds.get(a, 0.0)), false)
	if _fire_light != null:
		_fire_light.light_energy = 1.3 + 0.25 * sin(_t * 9.0) + 0.15 * sin(_t * 17.0)
	for i in _flames.size():
		_flames[i].scale = Vector3(1.0, 1.4 + 0.3 * sin(_t * 8.0 + float(i) * 1.7), 1.0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _hop(model_pivot: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(model_pivot, "position:y", model_pivot.position.y + 0.35, 0.18)
	tw.tween_property(model_pivot, "position:y", model_pivot.position.y, 0.22)


## Roda a cena inteira (cerca de 35 segundos). Volta quando ela termina.
func play() -> void:
	rig.activate()
	Audio.play_music("futuro", 2.0)
	# 1) panorâmica da sala
	rig.move(ORIGIN + Vector3(0.5, 2.1, 6.5), ORIGIN + Vector3(0.5, 1.0, -0.8), 6.0)
	await _wait(5.0)
	# 2) Isabela abre um presente
	_girl.set_pose("open")
	_girl.rotation.x = 0.22
	await _wait(1.0)
	_girl_box.visible = false
	Audio.sfx("gift")
	Vfx.burst(self, global_position + Vector3(2.7, 0.7, 0.0), Color(1.0, 0.85, 0.5), 22, 3.5)
	await _wait(0.8)
	_girl.set_pose("cheer")
	_girl.rotation.x = 0.0
	_hop(_girl_pivot)
	await _wait(1.8)
	# 3) o menino abre o dele
	rig.move(ORIGIN + Vector3(2.6, 1.6, 3.6), ORIGIN + Vector3(1.8, 0.8, 0.3), 3.0)
	_boy.set_pose("open")
	_boy.rotation.x = 0.22
	await _wait(2.0)
	_boy_box.visible = false
	Audio.sfx("gift")
	Vfx.burst(self, global_position + Vector3(1.4, 0.7, 0.7), Color(0.6, 0.85, 1.0), 22, 3.5)
	await _wait(0.8)
	_boy.set_pose("cheer")
	_boy.rotation.x = 0.0
	_hop(_boy_pivot)
	await _wait(2.0)
	# 4) as duas no sofá se olham, sorrindo
	rig.move(ORIGIN + Vector3(-0.8, 1.7, 1.6), ORIGIN + Vector3(-0.8, 1.2, -2.7), 4.0)
	var turn := create_tween()
	turn.set_parallel(true)
	turn.tween_property(_vanessa, "rotation:y", -0.45, 1.5)
	turn.tween_property(_days, "rotation:y", 0.45, 1.5)
	await _wait(4.5)
	Audio.sfx("secret")
	Vfx.burst(self, global_position + Vector3(-0.8, 1.8, -2.5), Color(1.0, 0.6, 0.7), 18, 2.5)
	await _wait(2.0)
	# 5) as crianças correm até elas e a família fica junta
	_girl.set_pose("")
	_boy.set_pose("")
	_speeds[_girl] = 0.8
	_speeds[_boy] = 0.8
	_girl_pivot.rotation.y = PI * 0.85
	_boy_pivot.rotation.y = PI * 0.8
	var run := create_tween()
	run.set_parallel(true)
	run.tween_property(_girl_pivot, "position", Vector3(-1.5, 0.0, -1.35), 2.2)
	run.tween_property(_boy_pivot, "position", Vector3(-0.1, 0.0, -1.35), 2.4)
	rig.move(ORIGIN + Vector3(-0.8, 1.8, 3.4), ORIGIN + Vector3(-0.8, 1.1, -2.2), 4.0)
	await _wait(2.6)
	_speeds[_girl] = 0.0
	_speeds[_boy] = 0.0
	_girl_pivot.rotation.y = 0.15
	_boy_pivot.rotation.y = -0.15
	_girl.set_pose("cheer")
	_hop(_girl_pivot)
	_vanessa.rotation.y = 0.0
	_days.rotation.y = 0.0
	Vfx.burst(self, global_position + Vector3(-0.8, 1.6, -2.2), Color(1.0, 0.9, 0.6), 30, 3.0)
	await _wait(5.0)
