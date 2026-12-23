extends Node
## Música, ambiente e efeitos sonoros. Autoload "Audio".
## Se um arquivo de áudio faltar, o jogo continua normalmente, só sem aquele som.
## No navegador o áudio só toca depois de um clique (o menu inicial já garante isso).

const DIR := "res://assets/audio/"
const POOL_SIZE := 10
const MUSIC_DB := -9.0
const AMBIENT_DB := -17.0
const SETTINGS_PATH := "user://settings.cfg"

var sound_enabled := true

var _music: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _current_music := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	add_child(_music)
	_ambient = AudioStreamPlayer.new()
	_ambient.volume_db = AMBIENT_DB
	add_child(_ambient)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_load_settings()


func _stream(file: String) -> AudioStream:
	if _cache.has(file):
		return _cache[file]
	var path := DIR + file + ".wav"
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	_cache[file] = s
	return s


func _make_loop(s: AudioStream) -> void:
	var wav := s as AudioStreamWAV
	if wav == null or wav.format == AudioStreamWAV.FORMAT_QOA:
		return
	var bytes_per_frame := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
	if wav.stereo:
		bytes_per_frame *= 2
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	@warning_ignore("integer_division")
	wav.loop_end = wav.data.size() / bytes_per_frame


## Toca uma música em loop ("theme" ou "musicbox"), com entrada suave.
func play_music(track: String, fade_in: float = 1.5) -> void:
	if track == _current_music and _music.playing:
		return
	_current_music = track
	var s := _stream("music_" + track)
	if s == null:
		return
	_make_loop(s)
	_music.stream = s
	_music.volume_db = -40.0
	_music.play()
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", MUSIC_DB, fade_in)


func start_ambient() -> void:
	if _ambient.playing:
		return
	var s := _stream("ambient_wind")
	if s == null:
		return
	_make_loop(s)
	_ambient.stream = s
	_ambient.play()


func sfx(file: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _stream("sfx_" + file)
	if s == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func set_sound_enabled(value: bool) -> void:
	sound_enabled = value
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), not value)
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "enabled", value)
	cfg.save(SETTINGS_PATH)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		sound_enabled = bool(cfg.get_value("audio", "enabled", true))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), not sound_enabled)
