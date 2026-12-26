extends Node

## Gestor global de audio (música mexicana de pastorela y SFX) y preferencias de gráficos/audio.

const SETTINGS_PATH := "user://piniata_settings.cfg"

var master_volume: float = 0.85
var music_volume: float = 0.70
var sfx_volume: float = 0.90
var fullscreen_enabled: bool = false
var vsync_enabled: bool = true
var msaa_level: int = 1 # 0=Off, 1=2x, 2=4x
var shadows_quality: int = 1 # 0=Bajo, 1=Medio, 2=Alto

var next_scene_to_load: String = "res://scenes/plaza_pueblo_mexicano.tscn"

var _music_player: AudioStreamPlayer
var _current_track: String = ""
var _music_streams: Dictionary = {}
var _sfx_streams: Dictionary = {}


## Inicializa el reproductor de música, precarga pistas/SFX y aplica las preferencias guardadas.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	_preload_audio()
	load_settings()
	apply_audio_settings()
	apply_graphics_settings()


## Precarga los archivos WAV de música y efectos de sonido desde res://assets/audio/.
func _preload_audio() -> void:
	var music_paths := {
		"menu": "res://assets/audio/music_menu_posada.wav",
		"chase": "res://assets/audio/music_pastorela_chase.wav",
	}
	for k in music_paths.keys():
		if ResourceLoader.exists(music_paths[k]):
			_music_streams[k] = load(music_paths[k])

	var sfx_paths := {
		"jump": "res://assets/audio/sfx_jump.wav",
		"throw": "res://assets/audio/sfx_throw.wav",
		"hit": "res://assets/audio/sfx_hit.wav",
		"block": "res://assets/audio/sfx_block.wav",
		"pickup": "res://assets/audio/sfx_pickup.wav",
		"pinata_hit": "res://assets/audio/sfx_pinata_hit.wav",
		"ui_click": "res://assets/audio/sfx_ui_click.wav",
		"fireworks": "res://assets/audio/sfx_fireworks.wav",
		"victory_fireworks": "res://assets/audio/sfx_victory_fireworks.wav",
	}
	for k in sfx_paths.keys():
		if ResourceLoader.exists(sfx_paths[k]):
			_sfx_streams[k] = load(sfx_paths[k])


## Inicia la pista de música indicada ("menu" o "chase") en bucle continuo.
func play_music(track_name: String) -> void:
	if _current_track == track_name and _music_player.playing:
		return
	if not _music_streams.has(track_name):
		return
	_current_track = track_name
	_music_player.stream = _music_streams[track_name]
	_update_music_volume()
	_music_player.play()


## Detiene la música actual.
func stop_music() -> void:
	_current_track = ""
	if _music_player != null:
		_music_player.stop()


## Reinicia la pista de música automáticamente al terminar para mantener el loop.
func _on_music_finished() -> void:
	if _current_track != "" and _music_player.stream != null:
		_music_player.play()


## Reproduce un efecto de sonido corto con ligera variación de pitch para dinamismo.
func play_sfx(sfx_name: String, pitch_jitter: float = 0.06) -> void:
	if not _sfx_streams.has(sfx_name):
		return
	var eff_vol := master_volume * sfx_volume
	if eff_vol <= 0.001:
		return
	var p := AudioStreamPlayer.new()
	p.stream = _sfx_streams[sfx_name]
	p.volume_db = linear_to_db(eff_vol)
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## Actualiza el volumen del reproductor de música y del bus Master.
func apply_audio_settings() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(0.0001, master_volume)))
		AudioServer.set_bus_mute(master_idx, master_volume <= 0.001)
	_update_music_volume()


## Recalcula los decibelios del reproductor de música según music_volume.
func _update_music_volume() -> void:
	if _music_player == null:
		return
	if music_volume <= 0.001:
		_music_player.volume_db = -80.0
	else:
		_music_player.volume_db = linear_to_db(music_volume) - 3.0


## Aplica las preferencias de pantalla completa, VSync, MSAA 3D y calidad de sombras.
func apply_graphics_settings() -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_enabled else DisplayServer.WINDOW_MODE_WINDOWED
	)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	)
	var vp := get_viewport()
	if vp != null:
		match msaa_level:
			0: vp.msaa_3d = Viewport.MSAA_DISABLED
			1: vp.msaa_3d = Viewport.MSAA_2X
			_: vp.msaa_3d = Viewport.MSAA_4X
		match shadows_quality:
			0: vp.positional_shadow_atlas_size = 1024
			1: vp.positional_shadow_atlas_size = 2048
			_: vp.positional_shadow_atlas_size = 4096


## Guarda las opciones de audio y gráficos en user://piniata_settings.cfg.
func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("graphics", "fullscreen", fullscreen_enabled)
	cfg.set_value("graphics", "vsync", vsync_enabled)
	cfg.set_value("graphics", "msaa", msaa_level)
	cfg.set_value("graphics", "shadows", shadows_quality)
	cfg.save(SETTINGS_PATH)


## Carga las opciones guardadas si existe el archivo de configuración.
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master", 0.85))
	music_volume = float(cfg.get_value("audio", "music", 0.70))
	sfx_volume = float(cfg.get_value("audio", "sfx", 0.90))
	fullscreen_enabled = bool(cfg.get_value("graphics", "fullscreen", false))
	vsync_enabled = bool(cfg.get_value("graphics", "vsync", true))
	msaa_level = int(cfg.get_value("graphics", "msaa", 1))
	shadows_quality = int(cfg.get_value("graphics", "shadows", 1))


## Inicia la transición a una escena objetivo mostrando primero la pantalla de carga.
func goto_scene_with_loading(scene_path: String) -> void:
	next_scene_to_load = scene_path
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")
