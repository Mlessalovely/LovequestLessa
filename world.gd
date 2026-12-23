extends Node3D
## Cena principal do jogo: monta céu, terreno, props, moradores, segredos, presentes,
## inimigos, jogadora, companheira, interface e salvamento.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const AUTOSAVE_SECONDS := 20.0

var terrain: Terrain
var player: Player
var companion: Companion
var snow: CPUParticles3D
var hud: Hud
var props: WorldProps
var atmosphere: Atmosphere
var encounters: Encounters
var env: Environment


func _ready() -> void:
	terrain = Terrain.new()
	_build_environment()
	_build_ground()

	props = WorldProps.new()
	add_child(props)
	props.build(terrain)

	_build_lake_ice()
	var npcs := VillageNpcs.new()
	add_child(npcs)
	npcs.build(terrain)
	var secrets := Secrets.new()
	add_child(secrets)
	secrets.build(terrain, props)
	var decor := TreeDecor.new()
	add_child(decor)
	decor.terrain = terrain
	decor.build()
	var gifts := GiftField.new()
	add_child(gifts)
	gifts.build(terrain, props)
	encounters = Encounters.new()
	add_child(encounters)
	encounters.build(terrain, props)

	_spawn_characters()
	encounters.player = player
	_restore_from_save()
	_build_snow()

	atmosphere = Atmosphere.new()
	add_child(atmosphere)
	atmosphere.build(terrain, player)

	_build_ui()
	_build_autosave()
	EventBus.save_requested.connect(_save.bind(false))
	EventBus.tree_restored.connect(_on_tree_restored)
	if GameState.get_flag("tree_restored"):
		_apply_restored(false)

	var director := StoryDirector.new()
	add_child(director)
	director.player = player
	director.companion = companion
	director.terrain = terrain
	director.world = self
	director.start()

	Audio.play_music("theme", 1.5)
	Audio.start_ambient()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.04, 0.07, 0.22)
	sky_mat.sky_horizon_color = Color(0.50, 0.38, 0.56)
	sky_mat.ground_horizon_color = Color(0.50, 0.38, 0.56)
	sky_mat.ground_bottom_color = Color(0.10, 0.12, 0.25)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.36, 0.40, 0.60)
	env.fog_density = 0.0055
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	sun.light_color = Color(0.78, 0.84, 1.0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)


func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	var mi := MeshInstance3D.new()
	mi.mesh = terrain.build_mesh()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mi.material_override = m
	body.add_child(mi)

	var cs := CollisionShape3D.new()
	cs.shape = terrain.build_shape()
	cs.scale = Vector3(Terrain.CELL, 1.0, Terrain.CELL)
	body.add_child(cs)


func _build_lake_ice() -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 52.0
	cm.bottom_radius = 52.0
	cm.height = 0.05
	cm.radial_segments = 48
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.84, 0.96)
	m.roughness = 0.12
	m.metallic = 0.25
	mi.material_override = m
	mi.position = Vector3(Terrain.LAKE_CENTER.x, Terrain.LAKE_LEVEL + 0.1, Terrain.LAKE_CENTER.y)
	add_child(mi)


func _spawn_characters() -> void:
	player = Player.new()
	add_child(player)
	player.global_position = Vector3(0.0, terrain.height_at(0.0, 22.0) + 0.5, 22.0)
	player.respawn_pos = player.global_position
	player.snap_camera()

	companion = Companion.new()
	add_child(companion)
	companion.global_position = Vector3(2.0, terrain.height_at(2.0, 24.0) + 0.5, 24.0)
	companion.target = player


## Se a jogadora escolheu "Continuar", leva Vanessa e Days para onde ela parou.
func _restore_from_save() -> void:
	if not GameState.continue_requested:
		return
	GameState.continue_requested = false
	var p: Dictionary = GameState.data["player"]
	if not (p.has("x") and p.has("z")):
		return
	var limit := Terrain.HALF - 4.0
	var x := clampf(float(p["x"]), -limit, limit)
	var z := clampf(float(p["z"]), -limit, limit)
	# Usa a altura do terreno para nunca reaparecer dentro do chão.
	player.global_position = Vector3(x, terrain.height_at(x, z) + 0.6, z)
	player.yaw = float(p.get("yaw", 0.0))
	player.snap_camera()
	companion.global_position = player.global_position + Vector3(1.8, 0.5, 1.8)


func _build_snow() -> void:
	snow = CPUParticles3D.new()
	snow.add_to_group("snow")
	snow.amount = 700
	snow.lifetime = 8.0
	snow.preprocess = 8.0
	snow.local_coords = false
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(26.0, 0.5, 26.0)
	snow.direction = Vector3(0.1, -1.0, 0.0)
	snow.spread = 12.0
	snow.gravity = Vector3(0.0, -0.5, 0.0)
	snow.initial_velocity_min = 1.8
	snow.initial_velocity_max = 3.2
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1, 1, 1, 0.9)
	quad.material = m
	snow.mesh = quad
	add_child(snow)


func _build_ui() -> void:
	hud = Hud.new()
	hud.player = player
	hud.terrain = terrain
	add_child(hud)

	# O gerenciador vem ANTES da caixa de diálogo: assim a caixa recebe a tecla E primeiro.
	var interaction := InteractionManager.new()
	interaction.player = player
	interaction.hud = hud
	add_child(interaction)
	var dialogue := DialogueBox.new()
	add_child(dialogue)
	interaction.dialogue = dialogue

	var pause := PauseMenu.new()
	pause.quit_to_menu.connect(_on_quit_to_menu)
	pause.opened.connect(_on_pause_opened)
	add_child(pause)

	# Diário (Tab), mapa (M) e tela final. Entram depois da pausa para receber o Esc primeiro.
	var journal := Journal.new()
	journal.player = player
	add_child(journal)
	var map_screen := MapScreen.new()
	map_screen.player = player
	map_screen.terrain = terrain
	add_child(map_screen)
	var album := AlbumScreen.new()
	album.player = player
	add_child(album)
	add_child(EndingScreen.new())


func _build_autosave() -> void:
	var timer := Timer.new()
	timer.wait_time = AUTOSAVE_SECONDS
	timer.autostart = true
	timer.timeout.connect(_save.bind(false))
	add_child(timer)


## Grava a posição atual e o estado do jogo. announce = mostra "Progresso salvo".
func _save(announce: bool = true) -> void:
	if player == null:
		return
	var pos := player.global_position
	GameState.data["player"] = {
		"x": snappedf(pos.x, 0.01),
		"y": snappedf(pos.y, 0.01),
		"z": snappedf(pos.z, 0.01),
		"yaw": snappedf(player.yaw, 0.001),
	}
	var ok := SaveManager.save_game()
	if announce and hud != null:
		hud.show_toast("Progresso salvo" if ok else "Não foi possível salvar")


func _notification(what: int) -> void:
	# Fechar a janela ou trocar de aba também salva (no navegador, perda de foco).
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_save(false)


func _process(_delta: float) -> void:
	if snow and player:
		snow.global_position = player.global_position + Vector3(0.0, 14.0, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	# Primeiro clique captura o mouse (o navegador exige um gesto da jogadora).
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
			and not get_tree().paused and not GameState.ui_block:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Árvore das Luzes restaurada: coluna de luz, menos neve e céu um pouco mais quente.
func _apply_restored(animate: bool) -> void:
	atmosphere.show_restored(animate)
	snow.amount = 350
	env.ambient_light_energy = 1.1
	env.fog_light_color = Color(0.52, 0.46, 0.62)


func _on_tree_restored() -> void:
	_apply_restored(true)


func _on_pause_opened() -> void:
	_save(true)


func _on_quit_to_menu() -> void:
	_save(false)
	get_tree().change_scene_to_file(MENU_SCENE)
