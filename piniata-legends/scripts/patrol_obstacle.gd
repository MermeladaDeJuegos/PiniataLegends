extends AnimatableBody3D
class_name PatrolObstacle

## Obstáculo dinámico (Torito de fuegos artificiales) que patrulla en los corredores.
## Al chocar con un jugador, lo empuja moderadamente, le hace soltar dulces y activa
## partículas y sonido de fuegos artificiales que se detienen automáticamente tras unos segundos.

signal player_hit(player: Node3D)

enum ChargeState { PATROL, WINDUP, CHARGE, RETURN }

@export var patrol_offset: Vector3 = Vector3(0.0, 0.0, 6.0)
@export var patrol_speed: float = 1.6
@export var spin_speed: float = 2.0
@export var knockback_strength: float = 4.6
@export var hit_cooldown: float = 0.85
@export var firework_duration: float = 2.4
@export var aggro_radius: float = 7.5
@export var charge_speed: float = 14.5
@export var return_speed: float = 7.5
@export var max_charge_dist: float = 9.5
@export var charge_cooldown_time: float = 1.4

var _origin: Vector3
var _time: float = 0.0
var _recent_hits: Dictionary = {}
var _firework_timer: float = 0.0
var _state: ChargeState = ChargeState.PATROL
var _state_timer: float = 0.0
var _charge_cooldown: float = 0.0
var _return_pos: Vector3 = Vector3.ZERO
var _charge_target: Vector3 = Vector3.ZERO
var _charge_dir: Vector3 = Vector3.FORWARD
var _sparks_warm: CPUParticles3D
var _sparks_color: CPUParticles3D
var _firework_light: OmniLight3D
var _firework_audio: AudioStreamPlayer3D


## Inicializa el obstáculo, crea el sistema de fuegos artificiales compatible con Web y conecta el Area3D.
func _ready() -> void:
	add_to_group("hazards")
	_origin = position
	_return_pos = _origin
	var hazard_area := get_node_or_null("HazardArea") as Area3D
	if hazard_area and not hazard_area.body_entered.is_connected(_on_hazard_body_entered):
		hazard_area.body_entered.connect(_on_hazard_body_entered)
	_setup_fireworks_fx()


## Crea dos emisores CPUParticles3D (compatibles con exportación Web), luz de destello y audio 3D.
func _setup_fireworks_fx() -> void:
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.13
	spark_mesh.height = 0.26
	spark_mesh.radial_segments = 6
	spark_mesh.rings = 4
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mesh.material = spark_mat

	# Chispas doradas / rojas / naranjas (fuego pirotécnico principal)
	_sparks_warm = CPUParticles3D.new()
	_sparks_warm.name = "FireworkSparksWarm"
	_sparks_warm.position = Vector3(0.0, 1.25, 0.0)
	_sparks_warm.emitting = false
	_sparks_warm.amount = 44
	_sparks_warm.lifetime = 0.75
	_sparks_warm.explosiveness = 0.30
	_sparks_warm.randomness = 0.45
	_sparks_warm.mesh = spark_mesh
	_sparks_warm.direction = Vector3(0.0, 1.0, 0.0)
	_sparks_warm.spread = 68.0
	_sparks_warm.gravity = Vector3(0.0, -9.8, 0.0)
	_sparks_warm.initial_velocity_min = 4.8
	_sparks_warm.initial_velocity_max = 8.6
	_sparks_warm.scale_amount_min = 0.55
	_sparks_warm.scale_amount_max = 1.25
	var grad_warm := Gradient.new()
	grad_warm.colors = PackedColorArray([
		Color(1.0, 0.98, 0.72, 1.0),
		Color(1.0, 0.52, 0.12, 0.95),
		Color(1.0, 0.12, 0.22, 0.0),
	])
	grad_warm.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	_sparks_warm.color_ramp = grad_warm
	add_child(_sparks_warm)

	# Chispas festivas de colores (turquesa, magenta, amarillo)
	_sparks_color = CPUParticles3D.new()
	_sparks_color.name = "FireworkSparksColor"
	_sparks_color.position = Vector3(0.0, 1.35, 0.0)
	_sparks_color.emitting = false
	_sparks_color.amount = 30
	_sparks_color.lifetime = 0.85
	_sparks_color.explosiveness = 0.45
	_sparks_color.randomness = 0.55
	_sparks_color.mesh = spark_mesh
	_sparks_color.direction = Vector3(0.0, 1.0, 0.0)
	_sparks_color.spread = 80.0
	_sparks_color.gravity = Vector3(0.0, -8.2, 0.0)
	_sparks_color.initial_velocity_min = 5.5
	_sparks_color.initial_velocity_max = 9.5
	_sparks_color.scale_amount_min = 0.50
	_sparks_color.scale_amount_max = 1.15
	var grad_col := Gradient.new()
	grad_col.colors = PackedColorArray([
		Color(0.35, 0.95, 1.0, 1.0),
		Color(1.0, 0.25, 0.82, 0.95),
		Color(1.0, 0.88, 0.20, 0.0),
	])
	grad_col.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	_sparks_color.color_ramp = grad_col
	add_child(_sparks_color)

	# Destello cálido momentáneo al encenderse el torito (sin sombras para rendimiento Web)
	_firework_light = OmniLight3D.new()
	_firework_light.name = "FireworkFlash"
	_firework_light.position = Vector3(0.0, 1.6, 0.0)
	_firework_light.light_color = Color(1.0, 0.72, 0.30)
	_firework_light.light_energy = 0.0
	_firework_light.omni_range = 10.0
	_firework_light.shadow_enabled = false
	add_child(_firework_light)

	# Audio 3D de fuegos artificiales que se detiene junto con las partículas
	_firework_audio = AudioStreamPlayer3D.new()
	_firework_audio.name = "FireworkAudio"
	_firework_audio.max_distance = 52.0
	_firework_audio.unit_size = 12.0
	if ResourceLoader.exists("res://assets/audio/sfx_fireworks.wav"):
		_firework_audio.stream = load("res://assets/audio/sfx_fireworks.wav")
	add_child(_firework_audio)


## Activa partículas, destello y sonido de fuegos artificiales durante firework_duration segundos.
func trigger_fireworks() -> void:
	_firework_timer = firework_duration
	if _sparks_warm != null:
		_sparks_warm.emitting = true
	if _sparks_color != null:
		_sparks_color.emitting = true
	if _firework_light != null:
		_firework_light.light_energy = 3.2
	if _firework_audio != null and _firework_audio.stream != null:
		var eff_vol := 0.85
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			eff_vol = float(am.get("master_volume")) * float(am.get("sfx_volume"))
		if eff_vol > 0.001:
			_firework_audio.volume_db = linear_to_db(eff_vol)
			_firework_audio.pitch_scale = randf_range(0.95, 1.08)
			_firework_audio.play()


## Detiene las partículas, la luz y el sonido de fuegos artificiales cuando finaliza el temporizador.
func _stop_fireworks() -> void:
	if _sparks_warm != null:
		_sparks_warm.emitting = false
	if _sparks_color != null:
		_sparks_color.emitting = false
	if _firework_light != null:
		_firework_light.light_energy = 0.0
	if _firework_audio != null and _firework_audio.playing:
		_firework_audio.stop()


## Controla la máquina de estados del torito: patrulla normal, impulso de embestida y regreso al origen.
func _physics_process(delta: float) -> void:
	_charge_cooldown = maxf(0.0, _charge_cooldown - delta)

	match _state:
		ChargeState.PATROL:
			_time += delta * patrol_speed
			var t := (sin(_time) + 1.0) * 0.5
			position = _origin.lerp(_origin + patrol_offset, t)
			rotation.x = lerpf(rotation.x, 0.0, minf(1.0, 10.0 * delta))
			rotation.y += spin_speed * delta

			if _charge_cooldown <= 0.0:
				var target_player := _find_close_player()
				if target_player != null:
					_begin_charge_windup(target_player)

		ChargeState.WINDUP:
			_state_timer -= delta
			var target_yaw := atan2(_charge_dir.x, _charge_dir.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, 18.0 * delta))
			rotation.x = lerpf(rotation.x, -0.15, minf(1.0, 14.0 * delta))
			if _state_timer <= 0.0:
				_state = ChargeState.CHARGE
				_state_timer = 0.85

		ChargeState.CHARGE:
			_state_timer -= delta
			var to_goal := _charge_target - position
			to_goal.y = 0.0
			rotation.x = lerpf(rotation.x, 0.16, minf(1.0, 16.0 * delta))
			var step := charge_speed * delta
			if to_goal.length() <= step or _state_timer <= 0.0:
				position = Vector3(_charge_target.x, _origin.y, _charge_target.z)
				_state = ChargeState.RETURN
			else:
				position += to_goal.normalized() * step

		ChargeState.RETURN:
			var to_back := _return_pos - position
			to_back.y = 0.0
			rotation.x = lerpf(rotation.x, 0.0, minf(1.0, 10.0 * delta))
			if to_back.length() > 0.15:
				var back_dir := to_back.normalized()
				var back_yaw := atan2(back_dir.x, back_dir.z)
				rotation.y = lerp_angle(rotation.y, back_yaw, minf(1.0, 12.0 * delta))
				position = position.move_toward(_return_pos, return_speed * delta)
			else:
				position = _return_pos
				_charge_cooldown = charge_cooldown_time
				_state = ChargeState.PATROL

	for key in _recent_hits.keys():
		_recent_hits[key] = float(_recent_hits[key]) - delta
		if float(_recent_hits[key]) <= 0.0:
			_recent_hits.erase(key)

	if _firework_timer > 0.0:
		_firework_timer -= delta
		if _firework_light != null:
			_firework_light.light_energy = 2.2 + 1.4 * absf(sin(Time.get_ticks_msec() * 0.025))
		if _firework_timer <= 0.0:
			_firework_timer = 0.0
			_stop_fireworks()


## Fija el objetivo de la embestida hacia el jugador cercano y guarda la posición para regresar.
func _begin_charge_windup(target_player: Node3D) -> void:
	var parent_3d := get_parent() as Node3D
	var local_target: Vector3 = parent_3d.to_local(target_player.global_position) if parent_3d != null else target_player.global_position
	local_target.y = _origin.y
	var diff := local_target - position
	diff.y = 0.0
	if diff.length() < 0.25:
		return
	_return_pos = position
	_charge_dir = diff.normalized()
	var lunge_dist := minf(diff.length() + 1.8, max_charge_dist)
	_charge_target = _return_pos + _charge_dir * lunge_dist
	_charge_target.y = _origin.y
	_state = ChargeState.WINDUP
	_state_timer = 0.22


## Busca un jugador dentro de aggro_radius al mismo nivel del suelo para iniciar una embestida.
func _find_close_player() -> Node3D:
	var best: Node3D = null
	var best_dist := aggro_radius
	for node in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var p := node as Node3D
		if absf(p.global_position.y - global_position.y) > 1.4:
			continue
		var d_self := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		if d_self <= best_dist:
			best_dist = d_self
			best = p
	return best


## Empuja moderadamente al jugador que toca el torito, le hace soltar dulces y enciende los fuegos artificiales.
func _on_hazard_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		var bid := body.get_instance_id()
		if _recent_hits.has(bid):
			return
		_recent_hits[bid] = hit_cooldown
		player_hit.emit(body)
		trigger_fireworks()
		if _state == ChargeState.CHARGE:
			_state = ChargeState.RETURN
		if body.has_method("take_hit"):
			var push_dir := (body.global_position - global_position)
			push_dir.y = 0.0
			if push_dir.length() < 0.01:
				push_dir = Vector3.FORWARD
			var strength := knockback_strength if knockback_strength > 0.1 else 4.6
			body.take_hit(push_dir.normalized() * strength, 1, true)
		elif body.has_method("drop_candy"):
			body.drop_candy(1)
