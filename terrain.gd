class_name Terrain
extends RefCounted
## Terreno procedural: uma grade de alturas gera a malha visível e a colisão.
## Mundo de 512 m x 512 m, com vila no centro, lago a leste, castelo a noroeste
## e uma cadeia de montanhas nas bordas.

const CELL := 2.0
const SIZE := 257                     # vértices por lado
const HALF := 256.0                   # metade do mundo, em metros

const VILLAGE_CENTER := Vector2(0.0, 0.0)
const VILLAGE_RADIUS := 48.0
const LAKE_CENTER := Vector2(135.0, 70.0)
const LAKE_RADIUS := 55.0
const LAKE_LEVEL := -0.5
const CASTLE_CENTER := Vector2(-150.0, -150.0)
const CASTLE_RADIUS := 36.0
const CASTLE_HEIGHT := 9.0
const CLEARING_CENTER := Vector2(-16.0, 95.0)
const CLEARING_RADIUS := 14.0

# Trilhas de neve batida: pontos de cada caminho (x, z).
const TRAILS := [
	[Vector2(0, 0), Vector2(-10, 45), Vector2(-16, 95)],
	[Vector2(0, 0), Vector2(45, 25), Vector2(85, 45)],
	[Vector2(0, 0), Vector2(-60, -60), Vector2(-120, -120)],
]

var heights := PackedFloat32Array()

var _base := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _clear_h := 0.0


func _init() -> void:
	_base.seed = 1225
	_base.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_base.frequency = 0.006
	_base.fractal_octaves = 4
	_detail.seed = 77
	_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_detail.frequency = 0.03
	_detail.fractal_octaves = 2
	_clear_h = _base.get_noise_2d(CLEARING_CENTER.x, CLEARING_CENTER.y) * 13.0 \
		+ _detail.get_noise_2d(CLEARING_CENTER.x, CLEARING_CENTER.y) * 1.5


func village_dist(x: float, z: float) -> float:
	return Vector2(x, z).distance_to(VILLAGE_CENTER)


func lake_dist(x: float, z: float) -> float:
	return Vector2(x, z).distance_to(LAKE_CENTER)


func castle_dist(x: float, z: float) -> float:
	return Vector2(x, z).distance_to(CASTLE_CENTER)


func clearing_dist(x: float, z: float) -> float:
	return Vector2(x, z).distance_to(CLEARING_CENTER)


## Distância até a trilha mais próxima (só para pintar o chão).
func path_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 1000.0
	for trail in TRAILS:
		for i in trail.size() - 1:
			var a: Vector2 = trail[i]
			var b: Vector2 = trail[i + 1]
			var ab := b - a
			var tt := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a + ab * tt))
	return best


func height_at(x: float, z: float) -> float:
	var h := _base.get_noise_2d(x, z) * 13.0 + _detail.get_noise_2d(x, z) * 1.5

	var wv := 1.0 - smoothstep(VILLAGE_RADIUS * 0.6, VILLAGE_RADIUS * 1.5, village_dist(x, z))
	h = lerpf(h, 0.0, wv)

	var wl := 1.0 - smoothstep(LAKE_RADIUS * 0.7, LAKE_RADIUS * 1.4, lake_dist(x, z))
	h = lerpf(h, LAKE_LEVEL, wl)

	var wc := 1.0 - smoothstep(CASTLE_RADIUS * 0.7, CASTLE_RADIUS * 1.5, castle_dist(x, z))
	h = lerpf(h, CASTLE_HEIGHT, wc)

	var wcl := 1.0 - smoothstep(CLEARING_RADIUS * 0.8, CLEARING_RADIUS * 1.8, clearing_dist(x, z))
	h = lerpf(h, _clear_h, wcl)

	# Anel de montanhas que fecha o mundo.
	var r := maxf(absf(x), absf(z))
	h += smoothstep(HALF - 75.0, HALF - 6.0, r) * 60.0
	return h


func _h(xi: int, zi: int) -> float:
	return heights[clampi(zi, 0, SIZE - 1) * SIZE + clampi(xi, 0, SIZE - 1)]


func _color_at(x: float, z: float, normal_y: float) -> Color:
	var c := Color(0.88, 0.92, 0.98)
	var dl := lake_dist(x, z)
	if dl < LAKE_RADIUS:
		c = c.lerp(Color(0.55, 0.78, 0.93), 1.0 - smoothstep(LAKE_RADIUS * 0.55, LAKE_RADIUS, dl))
	var dv := village_dist(x, z)
	if dv < 16.0:
		c = c.lerp(Color(0.76, 0.80, 0.88), 1.0 - smoothstep(8.0, 16.0, dv))
	var dp := path_dist(x, z)
	if dp < 3.5:
		c = c.lerp(Color(0.74, 0.77, 0.86), (1.0 - smoothstep(1.4, 3.5, dp)) * 0.8)
	var dc := clearing_dist(x, z)
	if dc < CLEARING_RADIUS:
		c = c.lerp(Color(0.70, 0.88, 0.98), (1.0 - smoothstep(CLEARING_RADIUS * 0.5, CLEARING_RADIUS, dc)) * 0.7)
	var steep := clampf((0.82 - normal_y) / 0.25, 0.0, 1.0)
	c = c.lerp(Color(0.45, 0.50, 0.60), steep * 0.85)
	var n := _detail.get_noise_2d(x * 3.0, z * 3.0) * 0.04
	return Color(c.r + n, c.g + n, c.b + n)


func build_mesh() -> ArrayMesh:
	heights.resize(SIZE * SIZE)
	for zi in SIZE:
		for xi in SIZE:
			heights[zi * SIZE + xi] = height_at(-HALF + xi * CELL, -HALF + zi * CELL)

	var count := SIZE * SIZE
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(count)
	norms.resize(count)
	cols.resize(count)

	for zi in SIZE:
		for xi in SIZE:
			var i := zi * SIZE + xi
			var x := -HALF + xi * CELL
			var z := -HALF + zi * CELL
			var n := Vector3(
				_h(xi - 1, zi) - _h(xi + 1, zi),
				2.0 * CELL,
				_h(xi, zi - 1) - _h(xi, zi + 1)
			).normalized()
			verts[i] = Vector3(x, heights[i], z)
			norms[i] = n
			cols[i] = _color_at(x, z, n.y)

	var quads := (SIZE - 1) * (SIZE - 1)
	var idx := PackedInt32Array()
	idx.resize(quads * 6)
	var k := 0
	for zi in SIZE - 1:
		for xi in SIZE - 1:
			var a := zi * SIZE + xi
			var b := a + 1
			var c := a + SIZE
			var d := c + 1
			idx[k] = a
			idx[k + 1] = b
			idx[k + 2] = c
			idx[k + 3] = b
			idx[k + 4] = d
			idx[k + 5] = c
			k += 6

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A CollisionShape3D que receber esta forma precisa de scale = (CELL, 1, CELL).
func build_shape() -> HeightMapShape3D:
	var s := HeightMapShape3D.new()
	s.map_width = SIZE
	s.map_depth = SIZE
	s.map_data = heights
	return s
