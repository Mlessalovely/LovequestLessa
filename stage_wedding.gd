class_name StageWedding
extends Node3D
## Visão do casamento: um jardim nevado à noite, com um arco de flores, lanternas e pétalas.
## Vanessa e Days, de vestido, se encontram no arco. Chame `await play()` para rodar a cena.

const ORIGIN := Vector3(3000.0, 0.0, 3000.0)

var rig: StageRig

var _vanessa: CharacterModel
var _days: CharacterModel
var _speeds := {}
var _actors: Array[CharacterModel] = []


func build() -> void:
	position = ORIGIN
	_build_garden()
	_build_arch()
	_build_aisle_and_lanterns()
	_build_people()
	StageKit.fall(self, Vector3(0, 6.5, 6), Vector3(9, 0.5, 12), Color(1.0, 0.82, 0.88), 120, 0.1, 8.0)
	StageKit.fall(self, Vector3(0, 7.0, 6), Vector3(14, 0.5, 16), Color(1.0, 1.0, 1.0), 220, 0.07, 8.0)
	rig = StageRig.new()
	add_child(rig)
	rig.setup(ORIGIN + Vector3(0.0, 1.7, 19.0), ORIGIN + Vector3(0.0, 1.5, 0.0), 52.0)


func _build_garden() -> void:
	StageKit.cyl(self, 34.0, 34.0, 0.2, Vector3(0, -0.1, 6.0), StageKit.mat(Color(0.88, 0.92, 1.0)), 32)
	# árvores nevadas com luzinhas ao fundo e dos lados
	for i in 16:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (7.0 + float(i % 4) * 2.5)
		var z := -2.0 - float(i) * 1.1
		_tree(Vector3(x, 0.0, z))
	for k in 5:
		_tree(Vector3(-9.0 + k * 4.5, 0.0, -9.0))


func _tree(p: Vector3) -> void:
	var root := Node3D.new()
	root.position = p
	add_child(root)
	StageKit.cyl(root, 0.12, 0.2, 1.0, Vector3(0, 0.5, 0), StageKit.mat(Color(0.30, 0.20, 0.12)), 6)
	for i in 3:
		var r := 1.5 - 0.35 * float(i)
		StageKit.cyl(root, 0.05, r, 1.4, Vector3(0, 1.4 + 0.9 * float(i), 0), StageKit.mat(Color(0.14, 0.34, 0.26)), 8)
		StageKit.cyl(root, 0.03, r * 0.8, 0.5, Vector3(0, 1.9 + 0.9 * float(i), 0), StageKit.mat(Color(0.92, 0.95, 1.0)), 8)
	for j in 6:
		var a := TAU * float(j) / 6.0
		StageKit.ball(root, 0.06, Vector3(cos(a) * 0.9, 1.4 + 0.4 * float(j % 3), sin(a) * 0.9), StageKit.mat(Color(1.0, 0.85, 0.5), true))


func _build_arch() -> void:
	var wood := StageKit.mat(Color(0.88, 0.80, 0.70))
	for sx in [-1.5, 1.5]:
		StageKit.cyl(self, 0.09, 0.09, 3.0, Vector3(sx, 1.5, 0.0), wood, 8)
	StageKit.box(self, Vector3(3.3, 0.14, 0.14), Vector3(0, 3.0, 0), wood)
	# curva de flores: bolinhas em arco
	var pink := StageKit.mat(Color(1.0, 0.72, 0.80))
	var white := StageKit.mat(Color(1.0, 1.0, 0.96))
	var green := StageKit.mat(Color(0.22, 0.52, 0.34))
	for i in 17:
		var a := PI * float(i) / 16.0
		var p := Vector3(cos(a) * 1.55, 3.0 + sin(a) * 0.55, 0.0)
		var m: Material = pink if i % 2 == 0 else white
		StageKit.ball(self, 0.17, p, m)
		StageKit.ball(self, 0.12, p + Vector3(0, -0.06, 0.1), green, Vector3(1.3, 0.7, 1.0))
	for sx in [-1.5, 1.5]:
		for h in 6:
			StageKit.ball(self, 0.14, Vector3(sx, 0.4 + 0.5 * float(h), 0.05), pink if h % 2 == 0 else white)
	for i in 14:
		var a := PI * float(i) / 13.0
		StageKit.ball(self, 0.04, Vector3(cos(a) * 1.7, 3.0 + sin(a) * 0.75, 0.1), StageKit.mat(Color(1.0, 0.88, 0.55), true))
	StageKit.omni(self, Vector3(0, 3.2, 1.8), Color(1.0, 0.85, 0.6), 1.3, 9.0)


func _build_aisle_and_lanterns() -> void:
	StageKit.box(self, Vector3(2.0, 0.04, 17.0), Vector3(0, 0.02, 7.5), StageKit.mat(Color(0.98, 0.93, 0.86)))
	StageKit.box(self, Vector3(0.18, 0.05, 17.0), Vector3(-1.0, 0.04, 7.5), StageKit.mat(Color(0.78, 0.12, 0.2)))
	StageKit.box(self, Vector3(0.18, 0.05, 17.0), Vector3(1.0, 0.04, 7.5), StageKit.mat(Color(0.78, 0.12, 0.2)))
	for i in 7:
		var z := 2.5 + float(i) * 2.2
		for sx in [-2.0, 2.0]:
			StageKit.cyl(self, 0.04, 0.04, 1.5, Vector3(sx, 0.75, z), StageKit.mat(Color(0.2, 0.15, 0.12)), 6)
			StageKit.ball(self, 0.15, Vector3(sx, 1.6, z), StageKit.mat(Color(1.0, 0.82, 0.45), true))
			StageKit.ball(self, 0.22, Vector3(sx, 0.12, z), StageKit.mat(Color(1.0, 0.72, 0.8)), Vector3(1.0, 0.6, 1.0))
	# só algumas lanternas iluminam de verdade (limite de luzes no navegador)
	for z in [4.5, 8.9, 13.3]:
		StageKit.omni(self, Vector3(0, 2.0, z), Color(1.0, 0.82, 0.55), 0.9, 7.0)


func _build_people() -> void:
	_days = StageKit.make_days(self, Vector3(0.0, 0.0, -0.1), 0.0)
	_days.wear_dress(Color(0.95, 0.93, 0.86), Color(0.20, 0.50, 0.34))
	_days.add_flower_crown(Color(1.0, 0.8, 0.85), Color(1.0, 1.0, 0.95))
	_vanessa = StageKit.make_vanessa(self, Vector3(0.0, 0.0, 14.0), PI)
	_vanessa.wear_dress(Color(0.98, 0.95, 0.90), Color(0.75, 0.10, 0.16))
	_vanessa.add_veil()
	_vanessa.add_bouquet(Color(1.0, 0.75, 0.82), Color(1.0, 1.0, 0.96))
	_vanessa.set_pose("bouquet")
	_actors = [_days, _vanessa]


func _process(delta: float) -> void:
	for a in _actors:
		a.animate(delta, float(_speeds.get(a, 0.0)), false)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## Roda a cena inteira (cerca de 30 segundos). Volta quando ela termina.
func play() -> void:
	rig.activate()
	Audio.play_music("futuro", 2.0)
	# 1) a Days espera no arco, a Vanessa entra pelo corredor
	rig.move(ORIGIN + Vector3(1.2, 1.55, 9.0), ORIGIN + Vector3(0.0, 1.5, 0.0), 11.0)
	_speeds[_vanessa] = 0.55
	var walk := create_tween()
	walk.tween_property(_vanessa, "position:z", 1.25, 11.0)
	await walk.finished
	_speeds[_vanessa] = 0.0
	_vanessa.set_pose("")
	# 2) elas se encontram e dão as mãos
	rig.move(ORIGIN + Vector3(3.4, 1.55, 0.6), ORIGIN + Vector3(0.0, 1.45, 0.55), 3.5)
	await _wait(1.2)
	_vanessa.set_pose("reach")
	_days.set_pose("reach")
	Audio.sfx("gift")
	Vfx.burst(self, global_position + Vector3(0.0, 1.2, 0.6), Color(1.0, 0.9, 0.55), 22, 3.0)
	await _wait(3.0)
	# 3) as alianças brilham e elas se aproximam
	Vfx.ring(self, global_position + Vector3(0.0, 1.0, 0.6), 1.4, Color(1.0, 0.9, 0.6, 0.9), 1.2)
	rig.move(ORIGIN + Vector3(1.0, 1.5, 3.0), ORIGIN + Vector3(0.0, 1.45, 0.55), 4.0)
	var close := create_tween()
	close.set_parallel(true)
	close.tween_property(_days, "position:z", 0.15, 2.5)
	close.tween_property(_vanessa, "position:z", 0.95, 2.5)
	close.tween_property(_days, "rotation:x", 0.14, 2.5)
	close.tween_property(_vanessa, "rotation:x", 0.14, 2.5)
	await close.finished
	_vanessa.set_pose("")
	_days.set_pose("")
	Audio.sfx("secret")
	Vfx.burst(self, global_position + Vector3(0.0, 1.7, 0.55), Color(1.0, 0.6, 0.7), 26, 3.5)
	await _wait(3.5)
	# 4) a câmera sobe devagar e mostra o jardim todo
	rig.move(ORIGIN + Vector3(0.0, 4.5, 11.0), ORIGIN + Vector3(0.0, 1.8, 0.4), 6.0)
	await _wait(6.0)
