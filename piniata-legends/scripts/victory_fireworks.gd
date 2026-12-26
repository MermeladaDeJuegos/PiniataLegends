extends Node3D
class_name VictoryFireworksShow

## Espectáculo de fuegos artificiales en el cielo al ganar una partida.
## Lanza ráfagas multicolores (CPUParticles3D compatibles con Web), ilumina dinámicamente
## la escena con luces OmniLight3D y reproduce cohetes de festejo.

const PALETTE := [
	Color(1.0, 0.85, 0.22), # Dorado
	Color(1.0, 0.22, 0.45), # Rosa mexicano
	Color(0.20, 0.90, 1.0), # Turquesa
	Color(0.32, 1.0, 0.42), # Verde fiesta
	Color(1.0, 0.46, 0.14), # Naranja
	Color(0.76, 0.42, 1.0), # Morado
]

var _active: bool = false
var _spawn_timer: float = 0.0
var _audio_timer: float = 0.0
var _spark_mesh: SphereMesh
var _active_lights: Array[Dictionary] = []
var _audio_player: AudioStreamPlayer


## Prepara la malla ligera de chispas y el reproductor de sonido de cohetes festivos.
func _ready() -> void:
	_spark_mesh = SphereMesh.new()
	_spark_mesh.radius = 0.24
	_spark_mesh.height = 0.48
	_spark_mesh.radial_segments = 6
	_spark_mesh.rings = 4
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spark_mesh.material = smat

	_audio_player = AudioStreamPlayer.new()
	_audio_player.name = "VictoryFireworksAudio"
	if ResourceLoader.exists("res://assets/audio/sfx_victory_fireworks.wav"):
		_audio_player.stream = load("res://assets/audio/sfx_victory_fireworks.wav")
	add_child(_audio_player)


## Inicia el espectáculo pirotécnico de celebración con una salva inicial inmediata.
func start_show() -> void:
	_active = true
	_spawn_timer = 0.15
	_audio_timer = 0.0
	_spawn_burst(Vector3(-8.0, 18.0, -6.0), PALETTE[0])
	_spawn_burst(Vector3(9.0, 20.0, 4.0), PALETTE[1])
	_play_victory_audio()


## Detiene el lanzamiento de nuevos cohetes y el sonido de festejo.
func stop_show() -> void:
	_active = false
	if _audio_player != null and _audio_player.playing:
		_audio_player.stop()


## Lanza cohetes periódicos y atenúa dinámicamente las luces que iluminan la plaza.
func _process(delta: float) -> void:
	if _active:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = randf_range(0.55, 1.05)
			var pos := Vector3(
				randf_range(-26.0, 26.0),
				randf_range(15.0, 23.0),
				randf_range(-16.0, 16.0)
			)
			var col: Color = PALETTE[randi() % PALETTE.size()]
			_spawn_burst(pos, col)

		_audio_timer -= delta
		if _audio_timer <= 0.0:
			_audio_timer = 3.4
			_play_victory_audio()

	for i in range(_active_lights.size() - 1, -1, -1):
		var item: Dictionary = _active_lights[i]
		var light := item["light"] as OmniLight3D
		var life := float(item["life"]) - delta
		var max_life := float(item["max_life"])
		if light == null or not is_instance_valid(light) or life <= 0.0:
			if light != null and is_instance_valid(light):
				light.queue_free()
			_active_lights.remove_at(i)
		else:
			item["life"] = life
			var frac := life / max_life
			light.light_energy = 11.5 * (frac * frac)


## Crea una explosión esférica de fuegos artificiales en el cielo y su luz dinámica sobre la escena.
func _spawn_burst(world_pos: Vector3, main_col: Color) -> void:
	var burst := CPUParticles3D.new()
	burst.position = world_pos
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 54
	burst.lifetime = 1.45
	burst.explosiveness = 0.96
	burst.randomness = 0.28
	burst.mesh = _spark_mesh
	burst.direction = Vector3.UP
	burst.spread = 180.0
	burst.gravity = Vector3(0.0, -5.8, 0.0)
	burst.initial_velocity_min = 8.5
	burst.initial_velocity_max = 16.0
	burst.damping_min = 1.8
	burst.damping_max = 3.2
	burst.scale_amount_min = 0.75
	burst.scale_amount_max = 1.45

	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 0.94, 1.0),
		main_col,
		Color(main_col.r, main_col.g, main_col.b, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	burst.color_ramp = grad
	add_child(burst)

	# Limpieza automática del emisor al finalizar
	get_tree().create_timer(2.0).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)

	# Luz dinámica potente que tiñe la plaza y edificios con el destello del fuego artificial
	var light := OmniLight3D.new()
	light.position = world_pos
	light.light_color = main_col.lerp(Color.WHITE, 0.25)
	light.light_energy = 11.5
	light.omni_range = 88.0
	light.omni_attenuation = 0.85
	light.shadow_enabled = false
	add_child(light)
	_active_lights.append({"light": light, "life": 1.15, "max_life": 1.15})


## Reproduce el sonido de cohetes festivos respetando el volumen configurado en AudioManager.
func _play_victory_audio() -> void:
	if _audio_player == null or _audio_player.stream == null:
		return
	var eff_vol := 0.85
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		eff_vol = float(am.get("master_volume")) * float(am.get("sfx_volume"))
	if eff_vol <= 0.001:
		return
	_audio_player.volume_db = linear_to_db(eff_vol)
	_audio_player.pitch_scale = randf_range(0.94, 1.08)
	_audio_player.play()
