extends Node3D
class_name PinataLegendsMatch

## Controlador principal de partida para "Piñata Legends" (Tug of War).
## Gestiona el temporizador de 180s, el desplazamiento diagonal de la Piñata Gigante,
## el spawn/respawn de dulces, los jugadores (J1 Pastorcito vs J2 Diablito), y el HUD en pantalla.

const CandyPickupScript := preload("res://scripts/candy_pickup.gd")
const VictoryFireworksScript := preload("res://scripts/victory_fireworks.gd")

signal score_changed(current_score: float, max_score: float)
signal match_ended(winner_team: String, message: String)

@export var max_score: float = 100.0
@export var pinata_move_speed: float = 2.5
@export var match_duration: float = 180.0
@export var candy_respawn_time: float = 4.5

@export var base_pastorcitos_pos: Vector3 = Vector3(-32.5, 2.5, 15.0)
@export var base_diablitos_pos: Vector3 = Vector3(32.5, 2.5, -15.0)
@export var tps_follow_distance: float = 4.6
@export var tps_follow_height: float = 1.65
@export var tps_shoulder_offset: float = 0.45
@export var tps_lag_speed: float = 12.0
@export var tps_rot_lag_speed: float = 16.0
@export var tps_mouse_sensitivity: float = 0.0028
@export var tps_auto_orbit_speed: float = 0.85
@export var tps_base_fov: float = 60.0
@export var tps_sprint_fov: float = 68.0
@export var cenital_zoom_levels: Array[float] = [6.5, 8.8, 11.5, 15.0, 19.5]
@export var cenital_angle_deg: float = 45.0
@export var cenital_min_angle_deg: float = 35.0
@export var cenital_max_angle_deg: float = 70.0
@export var cenital_angle_speed_deg: float = 40.0
@export var cenital_follow_speed: float = 12.0
@export var cenital_zoom_speed: float = 10.0
@export var cenital_fov: float = 52.0

@onready var pinata: Node3D = $Pinata_Objective
@onready var match_timer: Timer = $MatchTimer
@onready var base_goal_blue: Area3D = $Bases/Base_Pastorcitos/BaseGoalZone_Blue
@onready var base_goal_red: Area3D = $Bases/Base_Diablitos/BaseGoalZone_Red
@onready var overview_camera: Camera3D = $OverviewCamera3D

var current_score: float = 0.0 # < 0: Pastorcitos (Azul), > 0: Diablitos (Rojo)
var match_active: bool = true

var _tps_pivot: Node3D = null
var _tps_spring_arm: SpringArm3D = null
var _tps_camera: Camera3D = null
var _cenital_camera: Camera3D = null
var _cenital_zoom_idx: int = 1
var _cenital_current_dist: float = 8.8
var _cenital_angle_smooth: float = 45.0
var _camera_target: Node3D = null
var _last_focused_player: Node3D = null
var _camera_mode: String = "isometric" # "isometric" | "blue" | "red" | "cenital"
var _tps_yaw: float = 0.0
var _tps_pitch: float = -0.30
var _tps_yaw_smooth: float = 0.0
var _tps_pitch_smooth: float = -0.30
var _tps_mouse_delta: Vector2 = Vector2.ZERO
var _tps_recenter_active: bool = false
var _tps_recenter_target_yaw: float = 0.0
var _tps_mouse_captured: bool = false
var _blue_player: Node3D = null
var _red_player: Node3D = null

var _spawn_markers: Array[Marker3D] = []
var _active_slot_candies: Dictionary = {}
var _candies_container: Node3D
var _victory_fireworks: Node3D

var _timer_label: Label
var _p1_label: Label
var _p2_label: Label
var _pinata_bar: ProgressBar
var _banner_panel: PanelContainer
var _banner_label: Label


## Inicializa la partida, HUD, temporizador, señales de la piñata, cámaras y spawners de dulces.
func _ready() -> void:
	if Engine.is_editor_hint():
		return

	_candies_container = Node3D.new()
	_candies_container.name = "CandiesContainer"
	add_child(_candies_container)

	_setup_hud()

	if match_timer:
		match_timer.wait_time = match_duration
		match_timer.one_shot = true
		if not match_timer.timeout.is_connected(_on_match_timer_timeout):
			match_timer.timeout.connect(_on_match_timer_timeout)
		match_timer.start()

	if pinata and pinata.has_signal("candy_hit"):
		if not pinata.candy_hit.is_connected(register_candy_hit):
			pinata.candy_hit.connect(register_candy_hit)

	if base_goal_blue and not base_goal_blue.body_entered.is_connected(_on_blue_goal_entered):
		base_goal_blue.body_entered.connect(_on_blue_goal_entered)
	if base_goal_red and not base_goal_red.body_entered.is_connected(_on_red_goal_entered):
		base_goal_red.body_entered.connect(_on_red_goal_entered)

	_connect_players()
	_enable_default_diablito_ai()
	_apply_platform_graphics()
	_setup_cameras()
	_collect_spawn_markers()
	_spawn_initial_candies()

	_victory_fireworks = VictoryFireworksScript.new()
	_victory_fireworks.name = "VictoryFireworks"
	add_child(_victory_fireworks)

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_music"):
		am.play_music("chase")

	print("Piñata Legends iniciado: ¡Pastorcitos (Azul) vs Diablitos (Rojo)!")


## Activa la IA automática del Diablito (J2) al iniciar la partida y actualiza el HUD.
func _enable_default_diablito_ai() -> void:
	if _red_player == null:
		return
	if _red_player.has_method("set_ai_enabled"):
		_red_player.set_ai_enabled(true)
	else:
		_red_player.set("ai_enabled", true)
	_update_p2_hud_label(0)


## Detecta si se ejecuta en PC (Windows/Linux/macOS, no Web ni móvil) y activa Ambient Occlusion (SSAO).
func _apply_platform_graphics() -> void:
	var is_pc := (not OS.has_feature("web")) and (not OS.has_feature("mobile")) and (OS.get_name() in ["Windows", "Linux", "macOS"])
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null and we.environment != null:
		we.environment.ssao_enabled = is_pc
		if is_pc:
			we.environment.ssao_radius = 1.25
			we.environment.ssao_intensity = 1.65
			we.environment.ssao_power = 1.5
			we.environment.ssao_detail = 0.5


## Registra referencias a los jugadores azul y rojo y conecta sus señales de dulces.
func _connect_players() -> void:
	var players_node := get_node_or_null("Players")
	if players_node == null:
		return
	for child in players_node.get_children():
		if child.get("team") == "pastorcitos":
			_blue_player = child as Node3D
		elif child.get("team") == "diablitos":
			_red_player = child as Node3D
		if child.has_signal("candies_changed") and not child.candies_changed.is_connected(_on_player_candies_changed):
			child.candies_changed.connect(_on_player_candies_changed)
		if child.has_signal("candies_dropped") and not child.candies_dropped.is_connected(_on_player_candies_dropped):
			child.candies_dropped.connect(_on_player_candies_dropped)


## Configura el pivote orbital con SpringArm3D (TPS) y la cámara cenital, iniciando en vista isométrica.
func _setup_cameras() -> void:
	# Reutilizar o crear el pivote orbital + SpringArm3D para resolución de colisiones
	_tps_pivot = get_node_or_null("ThirdPersonPivot") as Node3D
	if _tps_pivot == null:
		_tps_pivot = Node3D.new()
		_tps_pivot.name = "ThirdPersonPivot"
		add_child(_tps_pivot)

	_tps_spring_arm = _tps_pivot.get_node_or_null("SpringArm3D") as SpringArm3D
	if _tps_spring_arm == null:
		_tps_spring_arm = SpringArm3D.new()
		_tps_spring_arm.name = "SpringArm3D"
		_tps_pivot.add_child(_tps_spring_arm)

	var arm_shape := SphereShape3D.new()
	arm_shape.radius = 0.28
	_tps_spring_arm.shape = arm_shape
	_tps_spring_arm.spring_length = tps_follow_distance
	_tps_spring_arm.collision_mask = 1
	_tps_spring_arm.margin = 0.15

	# Excluir los CollisionObject3D de ambos jugadores del raycast de la cámara
	for p in [_blue_player, _red_player]:
		if p != null and p is CollisionObject3D:
			_tps_spring_arm.add_excluded_object((p as CollisionObject3D).get_rid())

	# Mover ThirdPersonCamera3D dentro del SpringArm3D si estaba en la raíz
	var existing_cam := get_node_or_null("ThirdPersonCamera3D") as Camera3D
	if existing_cam != null and existing_cam.get_parent() != _tps_spring_arm:
		existing_cam.get_parent().remove_child(existing_cam)
		_tps_spring_arm.add_child(existing_cam)
	elif existing_cam == null:
		existing_cam = _tps_spring_arm.get_node_or_null("ThirdPersonCamera3D") as Camera3D
		if existing_cam == null:
			existing_cam = Camera3D.new()
			existing_cam.name = "ThirdPersonCamera3D"
			_tps_spring_arm.add_child(existing_cam)

	_tps_camera = existing_cam
	_tps_camera.position = Vector3.ZERO
	_tps_camera.rotation = Vector3.ZERO
	_tps_camera.fov = tps_base_fov
	_tps_camera.near = 0.1
	_tps_camera.far = 220.0

	_cenital_camera = get_node_or_null("CenitalCamera3D") as Camera3D
	if _cenital_camera == null:
		_cenital_camera = Camera3D.new()
		_cenital_camera.name = "CenitalCamera3D"
		add_child(_cenital_camera)
	_cenital_camera.fov = cenital_fov
	_cenital_camera.near = 0.1
	_cenital_camera.far = 220.0
	cenital_angle_deg = clampf(cenital_angle_deg, cenital_min_angle_deg, cenital_max_angle_deg)
	_cenital_angle_smooth = cenital_angle_deg
	_cenital_camera.rotation_degrees = Vector3(-cenital_angle_deg, 0.0, 0.0)
	_last_focused_player = _blue_player if _blue_player != null else _red_player
	set_camera_mode("isometric")


## Gestiona el cambio de cámaras (F1-F4), captura/centrado de mouse en TPS y zoom con la rueda.
func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1:
				set_camera_mode("blue")
			KEY_F2:
				set_camera_mode("red")
			KEY_F3:
				set_camera_mode("isometric")
			KEY_F4:
				set_camera_mode("cenital")
			KEY_F5:
				toggle_p2_ai()
			KEY_F10:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
			KEY_V:
				if is_third_person_active():
					_recenter_tps_camera()
			KEY_ESCAPE:
				if is_third_person_active():
					_set_mouse_captured(not _tps_mouse_captured)
	elif _camera_mode == "cenital":
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_step_cenital_zoom(-1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_step_cenital_zoom(1)
	elif is_third_person_active():
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not _tps_mouse_captured:
				_set_mouse_captured(true)
			elif event.button_index == MOUSE_BUTTON_MIDDLE and event.pressed:
				_recenter_tps_camera()
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
				tps_follow_distance = clampf(tps_follow_distance - 0.45, 2.8, 8.5)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
				tps_follow_distance = clampf(tps_follow_distance + 0.45, 2.8, 8.5)
		elif event is InputEventMouseMotion:
			if _tps_mouse_captured or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
				_tps_mouse_delta += event.relative
				_tps_recenter_active = false


## Cambia el nivel de zoom de la cámara cenital avanzando o retrocediendo en cenital_zoom_levels.
func _step_cenital_zoom(delta_idx: int) -> void:
	if cenital_zoom_levels.is_empty():
		return
	_cenital_zoom_idx = clampi(_cenital_zoom_idx + delta_idx, 0, cenital_zoom_levels.size() - 1)


## Devuelve el índice actual de zoom de la cámara cenital.
func get_cenital_zoom_level() -> int:
	return _cenital_zoom_idx


## Devuelve la distancia/altura objetivo correspondiente al nivel de zoom cenital activo.
func get_cenital_target_height() -> float:
	if cenital_zoom_levels.is_empty():
		return 7.5
	return cenital_zoom_levels[clampi(_cenital_zoom_idx, 0, cenital_zoom_levels.size() - 1)]


## Activa o libera la captura del cursor del ratón para la cámara en tercera persona.
func _set_mouse_captured(captured: bool) -> void:
	_tps_mouse_captured = captured
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


## Inicia una reorientación suave de la cámara TPS detrás de la espalda del jugador objetivo.
func _recenter_tps_camera() -> void:
	if _camera_target == null:
		return
	var forward_dir := -_camera_target.global_transform.basis.z
	forward_dir.y = 0.0
	if forward_dir.length_squared() > 0.001:
		forward_dir = forward_dir.normalized()
		_tps_recenter_target_yaw = atan2(-forward_dir.x, -forward_dir.z)
		_tps_recenter_active = true


## Indica si está activa la vista en tercera persona (azul o rojo).
func is_third_person_active() -> bool:
	return _camera_mode == "blue" or _camera_mode == "red"


## Devuelve el modo de cámara activo ("isometric", "blue", "red" o "cenital").
func get_camera_mode() -> String:
	return _camera_mode


## Cambia entre vista isométrica (F3), tercera persona azul/rojo (F1/F2) y cenital (F4).
func set_camera_mode(mode: String) -> void:
	_camera_mode = mode
	_tps_mouse_delta = Vector2.ZERO
	_tps_recenter_active = false
	if mode == "blue" and _blue_player != null and _tps_camera != null:
		_camera_target = _blue_player
		_last_focused_player = _blue_player
		_init_tps_angles_for_target(_camera_target)
		_snap_tps_camera_to_target()
		_tps_camera.current = true
		if overview_camera != null:
			overview_camera.current = false
		if _cenital_camera != null:
			_cenital_camera.current = false
		_set_mouse_captured(true)
	elif mode == "red" and _red_player != null and _tps_camera != null:
		_camera_target = _red_player
		_last_focused_player = _red_player
		_init_tps_angles_for_target(_camera_target)
		_snap_tps_camera_to_target()
		_tps_camera.current = true
		if overview_camera != null:
			overview_camera.current = false
		if _cenital_camera != null:
			_cenital_camera.current = false
		_set_mouse_captured(true)
	elif mode == "cenital" and _cenital_camera != null:
		var focus := _last_focused_player if is_instance_valid(_last_focused_player) else (_blue_player if _blue_player != null else _red_player)
		if focus != null:
			_camera_target = focus
			_last_focused_player = focus
			_cenital_current_dist = get_cenital_target_height()
			cenital_angle_deg = clampf(cenital_angle_deg, cenital_min_angle_deg, cenital_max_angle_deg)
			_cenital_angle_smooth = cenital_angle_deg
			_snap_cenital_camera_to_target()
			_cenital_camera.current = true
			if overview_camera != null:
				overview_camera.current = false
			if _tps_camera != null:
				_tps_camera.current = false
			_set_mouse_captured(false)
			return
		set_camera_mode("isometric")
	else:
		_camera_mode = "isometric"
		_camera_target = null
		if overview_camera != null:
			overview_camera.current = true
		if _tps_camera != null:
			_tps_camera.current = false
		if _cenital_camera != null:
			_cenital_camera.current = false
		_set_mouse_captured(false)


## Calcula la posición 3D de la cámara cenital según distancia y ángulo de inclinación.
func _compute_cenital_cam_pos(target: Node3D, dist: float, angle_deg: float) -> Vector3:
	var scale_y := maxf(1.0, target.scale.y)
	var eff_dist := dist * scale_y
	var rad := deg_to_rad(angle_deg)
	var pivot := target.global_position + Vector3(0.0, 0.9 * scale_y, 0.0)
	return pivot + Vector3(0.0, eff_dist * sin(rad), eff_dist * cos(rad))


## Posiciona instantáneamente la cámara cenital sobre el objetivo sin interpolación inicial.
func _snap_cenital_camera_to_target() -> void:
	if _cenital_camera == null or _camera_target == null:
		return
	var scale_y := maxf(1.0, _camera_target.scale.y)
	var look_pt := _camera_target.global_position + Vector3(0.0, 0.9 * scale_y, 0.0)
	_cenital_camera.global_position = _compute_cenital_cam_pos(_camera_target, _cenital_current_dist, _cenital_angle_smooth)
	_cenital_camera.look_at(look_pt, Vector3.UP)
	_cenital_camera.reset_physics_interpolation()


## Actualiza ángulo (teclas 8/9), zoom y seguimiento suave de la cámara cenital en cada tick de física.
func _update_cenital_camera(delta: float) -> void:
	if _cenital_camera == null or _camera_target == null or not is_instance_valid(_camera_target):
		return
	# Teclas 8 y 9 ajustan el ángulo cenital dentro del límite [35°, 70°]
	var angle_dir := 0.0
	if Input.is_key_pressed(KEY_8) or Input.is_key_pressed(KEY_KP_8):
		angle_dir -= 1.0
	if Input.is_key_pressed(KEY_9) or Input.is_key_pressed(KEY_KP_9):
		angle_dir += 1.0
	if absf(angle_dir) > 0.0:
		cenital_angle_deg = clampf(cenital_angle_deg + angle_dir * cenital_angle_speed_deg * delta, cenital_min_angle_deg, cenital_max_angle_deg)

	_cenital_angle_smooth = lerpf(_cenital_angle_smooth, cenital_angle_deg, 1.0 - exp(-12.0 * delta))
	var target_dist := get_cenital_target_height()
	_cenital_current_dist = lerpf(_cenital_current_dist, target_dist, 1.0 - exp(-cenital_zoom_speed * delta))

	var scale_y := maxf(1.0, _camera_target.scale.y)
	var look_pt := _camera_target.global_position + Vector3(0.0, 0.9 * scale_y, 0.0)
	var desired_pos := _compute_cenital_cam_pos(_camera_target, _cenital_current_dist, _cenital_angle_smooth)
	var pos_t := 1.0 - exp(-cenital_follow_speed * delta)
	_cenital_camera.global_position = _cenital_camera.global_position.lerp(desired_pos, pos_t)
	_cenital_camera.look_at(look_pt, Vector3.UP)


## Inicializa yaw y pitch de la cámara TPS detrás de la dirección hacia donde mira el jugador.
func _init_tps_angles_for_target(target: Node3D) -> void:
	var forward_dir := -target.global_transform.basis.z
	forward_dir.y = 0.0
	if forward_dir.length_squared() < 0.001:
		forward_dir = Vector3.FORWARD
	else:
		forward_dir = forward_dir.normalized()
	_tps_yaw = atan2(-forward_dir.x, -forward_dir.z)
	_tps_pitch = -0.30
	_tps_yaw_smooth = _tps_yaw
	_tps_pitch_smooth = _tps_pitch


## Calcula la posición del pivote sobre el hombro del jugador considerando escala y modo bloqueo.
func _compute_tps_pivot_pos(target: Node3D, yaw: float) -> Vector3:
	var scale_y := maxf(1.0, target.scale.y)
	var is_blocking := bool(target.get("_is_blocking")) if target.get("_is_blocking") != null else false
	var shoulder_mult := 1.45 if is_blocking else 1.0
	var right_vec := Vector3(cos(yaw), 0.0, -sin(yaw))
	return target.global_position + Vector3(0.0, tps_follow_height * scale_y, 0.0) + right_vec * (tps_shoulder_offset * shoulder_mult * scale_y)


## Coloca instantáneamente el pivote y SpringArm3D sobre el objetivo al activar la vista TPS.
func _snap_tps_camera_to_target() -> void:
	if _tps_pivot == null or _camera_target == null:
		return
	_tps_pivot.global_position = _compute_tps_pivot_pos(_camera_target, _tps_yaw)
	_tps_pivot.rotation = Vector3(_tps_pitch, _tps_yaw, 0.0)
	_tps_pivot.reset_physics_interpolation()
	if _tps_spring_arm != null:
		_tps_spring_arm.spring_length = tps_follow_distance * maxf(1.0, _camera_target.scale.y)


## Actualiza órbita con mouse, lag exponencial, auto-órbita y FOV dinámico de la cámara TPS.
func _update_tps_camera(delta: float) -> void:
	if _tps_pivot == null or _tps_camera == null or _camera_target == null or not is_instance_valid(_camera_target):
		return
	if _camera_mode == "isometric":
		return

	# 1. Aplicar rotación del mouse acumulada en este tick de física (cero stutter)
	if _tps_mouse_delta.length_squared() > 0.0:
		_tps_yaw -= _tps_mouse_delta.x * tps_mouse_sensitivity
		_tps_pitch = clampf(_tps_pitch - _tps_mouse_delta.y * tps_mouse_sensitivity, -1.05, 0.28)
		_tps_mouse_delta = Vector2.ZERO
	elif _tps_recenter_active:
		_tps_yaw = lerp_angle(_tps_yaw, _tps_recenter_target_yaw, 1.0 - exp(-10.0 * delta))
		_tps_pitch = lerpf(_tps_pitch, -0.30, 1.0 - exp(-8.0 * delta))
		if absf(wrapf(_tps_yaw - _tps_recenter_target_yaw, -PI, PI)) < 0.02:
			_tps_recenter_active = false
	else:
		# Reorientación asistida sutil al caminar lateralmente sin mover el mouse
		var strafe_input := 0.0
		if _camera_mode == "blue":
			if Input.is_key_pressed(KEY_A): strafe_input -= 1.0
			if Input.is_key_pressed(KEY_D): strafe_input += 1.0
		elif _camera_mode == "red":
			if Input.is_key_pressed(KEY_LEFT): strafe_input -= 1.0
			if Input.is_key_pressed(KEY_RIGHT): strafe_input += 1.0
		if absf(strafe_input) > 0.05:
			_tps_yaw -= strafe_input * tps_auto_orbit_speed * delta

	# 2. Suavizado exponencial de rotación y posición del pivote (lag cinematográfico sin jitter)
	var rot_t := 1.0 - exp(-tps_rot_lag_speed * delta)
	_tps_yaw_smooth = lerp_angle(_tps_yaw_smooth, _tps_yaw, rot_t)
	_tps_pitch_smooth = lerpf(_tps_pitch_smooth, _tps_pitch, rot_t)
	_tps_pivot.rotation = Vector3(_tps_pitch_smooth, _tps_yaw_smooth, 0.0)

	var pos_t := 1.0 - exp(-tps_lag_speed * delta)
	var desired_pivot := _compute_tps_pivot_pos(_camera_target, _tps_yaw_smooth)
	_tps_pivot.global_position = _tps_pivot.global_position.lerp(desired_pivot, pos_t)

	# 3. Encuadre dinámico (FOV y distancia del SpringArm según velocidad / bloqueo / caída)
	var scale_y := maxf(1.0, _camera_target.scale.y)
	var target_vel := Vector3.ZERO
	if _camera_target is CharacterBody3D:
		target_vel = (_camera_target as CharacterBody3D).velocity
	var horiz_speed := Vector2(target_vel.x, target_vel.z).length()
	var is_blocking := bool(_camera_target.get("_is_blocking")) if _camera_target.get("_is_blocking") != null else false

	var target_fov := tps_base_fov
	var target_dist := tps_follow_distance * scale_y
	if is_blocking:
		target_fov = tps_base_fov - 6.0
		target_dist = tps_follow_distance * 0.72 * scale_y
	elif horiz_speed > 8.6 or target_vel.y < -3.0:
		target_fov = tps_sprint_fov
		target_dist = tps_follow_distance * 1.14 * scale_y

	var frame_t := 1.0 - exp(-7.0 * delta)
	_tps_camera.fov = lerpf(_tps_camera.fov, target_fov, frame_t)
	if _tps_spring_arm != null:
		_tps_spring_arm.spring_length = lerpf(_tps_spring_arm.spring_length, target_dist, frame_t)


## Recopila los Marker3D de CandySpawners para gestionar la aparición de dulces en el mapa.
func _collect_spawn_markers() -> void:
	var container := get_node_or_null("Spawners/CandySpawners")
	if container == null:
		return
	for child in container.get_children():
		if child is Marker3D:
			_spawn_markers.append(child)


## Genera un dulce inicial en cada punto de spawn registrado.
func _spawn_initial_candies() -> void:
	for i in range(_spawn_markers.size()):
		_spawn_candy_at_slot(i)


## Instancia un CandyPickup en el slot indicado si no existe ya uno activo en ese punto.
func _spawn_candy_at_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _spawn_markers.size():
		return
	if _active_slot_candies.has(slot_idx) and is_instance_valid(_active_slot_candies[slot_idx]):
		return
	var candy := CandyPickupScript.new()
	candy.name = "CandyPickup_%02d" % (slot_idx + 1)
	candy.position = _spawn_markers[slot_idx].global_position
	candy.configure_spawn(slot_idx, 0.0)
	candy.collected.connect(_on_candy_collected)
	_candies_container.add_child(candy)
	_active_slot_candies[slot_idx] = candy


## Programa el respawn de un dulce tras candy_respawn_time segundos cuando un slot es recolectado.
func _on_candy_collected(slot_idx: int) -> void:
	if slot_idx < 0:
		return
	_active_slot_candies.erase(slot_idx)
	get_tree().create_timer(candy_respawn_time).timeout.connect(func():
		if match_active and is_inside_tree():
			_spawn_candy_at_slot(slot_idx)
	)


## Esparce en el suelo los dulces soltados por un jugador al recibir un golpe.
func _on_player_candies_dropped(world_pos: Vector3, amount: int) -> void:
	for i in range(amount):
		var angle := (TAU / maxf(1.0, float(amount))) * float(i) + randf() * 0.5
		var offset := Vector3(cos(angle) * 1.8, 0.0, sin(angle) * 1.8)
		var candy := CandyPickupScript.new()
		candy.name = "DroppedCandy"
		candy.position = Vector3(
			clampf(world_pos.x + offset.x, -47.0, 47.0),
			maxf(0.5, world_pos.y),
			clampf(world_pos.z + offset.z, -29.0, 29.0)
		)
		candy.configure_spawn(-1, 0.65)
		_candies_container.add_child(candy)


## Alterna la inteligencia artificial del Jugador 2 (Diablito rojo) y actualiza el HUD.
func toggle_p2_ai() -> void:
	if _red_player == null:
		return
	var cur := bool(_red_player.get("ai_enabled"))
	var next_state := not cur
	if _red_player.has_method("set_ai_enabled"):
		_red_player.set_ai_enabled(next_state)
	else:
		_red_player.set("ai_enabled", next_state)
	var count := int(_red_player.get("carried_candies")) if _red_player.get("carried_candies") != null else 0
	_update_p2_hud_label(count)
	print("IA Jugador 2 (Diablito): ", "ACTIVADA" if next_state else "DESACTIVADA")


## Actualiza el texto del HUD del Jugador 2 mostrando dulces y si la IA está activa.
func _update_p2_hud_label(count: int) -> void:
	if _p2_label == null:
		return
	var ai_on := _red_player != null and bool(_red_player.get("ai_enabled"))
	var tag := " [IA ON]" if ai_on else " [IA OFF]"
	_p2_label.text = "J2 DIABLITO (Rojo)%s\nDulces: %d" % [tag, count]


## Actualiza la etiqueta del HUD con la cantidad de dulces que carga J1 o J2.
func _on_player_candies_changed(p_id: int, _team: String, count: int) -> void:
	if p_id == 1 and _p1_label != null:
		_p1_label.text = "J1 PASTORCITO (Azul)\nDulces: %d" % count
	elif p_id == 2:
		_update_p2_hud_label(count)


## Actualiza en el tick de física la cámara activa (cenital o tercera persona).
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _camera_mode == "cenital":
		_update_cenital_camera(delta)
	elif is_third_person_active():
		_update_tps_camera(delta)


## Actualiza el reloj, la barra de progreso, el desplazamiento de la piñata y verifica victoria.
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if not match_active:
		if Input.is_key_pressed(KEY_R):
			get_tree().reload_current_scene()
		return

	if match_timer != null and _timer_label != null:
		var rem := int(ceil(match_timer.time_left))
		_timer_label.text = "%02d:%02d" % [rem / 60, rem % 60]

	var progress: float = clamp(current_score / max_score, -1.0, 1.0)
	if _pinata_bar != null:
		_pinata_bar.value = (progress * 0.5 + 0.5) * 100.0

	if pinata == null:
		return

	var target_pos: Vector3 = Vector3(0.0, 2.5, 0.0)
	if progress < 0.0:
		target_pos = target_pos.lerp(base_pastorcitos_pos, abs(progress))
	else:
		target_pos = target_pos.lerp(base_diablitos_pos, progress)

	pinata.global_position = pinata.global_position.lerp(target_pos, pinata_move_speed * delta)

	if current_score <= -max_score:
		_end_match("pastorcitos", "¡GANAN LOS PASTORCITOS (AZUL)!\nPresiona R para jugar de nuevo")
	elif current_score >= max_score:
		_end_match("diablitos", "¡GANAN LOS DIABLITOS (ROJO)!\nPresiona R para jugar de nuevo")


## Llamado cuando un dulce entra en la piñata.
func register_candy_hit(team: String, candy_weight: float) -> void:
	if not match_active:
		return

	var normalized_team := team.to_lower()
	var direction: float = -1.0 if normalized_team in ["pastorcitos", "azul", "blue"] else 1.0
	current_score = clamp(current_score + (candy_weight * direction), -max_score, max_score)
	score_changed.emit(current_score, max_score)

	if pinata and pinata.has_method("apply_wobble"):
		pinata.apply_wobble(direction, candy_weight)


## Compatibilidad con el script de prototipo del mapa (add_points).
## Compatibilidad con llamadas externas para sumar puntos a un equipo.
func add_points(team: String, amount: float) -> void:
	register_candy_hit(team, amount)


## Finaliza la partida a favor de Pastorcitos si la piñata alcanza la zona de meta azul.
func _on_blue_goal_entered(body: Node3D) -> void:
	if match_active and body == pinata:
		_end_match("pastorcitos", "¡GANAN LOS PASTORCITOS (AZUL)!\nPresiona R para jugar de nuevo")


## Finaliza la partida a favor de Diablitos si la piñata alcanza la zona de meta roja.
func _on_red_goal_entered(body: Node3D) -> void:
	if match_active and body == pinata:
		_end_match("diablitos", "¡GANAN LOS DIABLITOS (ROJO)!\nPresiona R para jugar de nuevo")


## Decide al ganador o empate cuando el temporizador de la partida llega a cero.
func _on_match_timer_timeout() -> void:
	if not match_active:
		return
	if current_score < 0.0:
		_end_match("pastorcitos", "¡GANAN LOS PASTORCITOS (AZUL)!\nPresiona R para jugar de nuevo")
	elif current_score > 0.0:
		_end_match("diablitos", "¡GANAN LOS DIABLITOS (ROJO)!\nPresiona R para jugar de nuevo")
	else:
		_end_match("empate", "¡EMPATE!\nPresiona R para jugar de nuevo")


## Detiene la partida, muestra el banner ganador y activa la animación de victoria en el equipo ganador.
func _end_match(winner_team: String, winner_message: String) -> void:
	match_active = false
	if match_timer:
		match_timer.stop()
	if _banner_panel != null and _banner_label != null:
		_banner_label.text = winner_message
		_banner_panel.visible = true
	var players_node := get_node_or_null("Players")
	if players_node != null:
		for child in players_node.get_children():
			if child.has_method("play_victory") and child.get("team") == winner_team:
				child.play_victory()
	if _victory_fireworks != null and _victory_fireworks.has_method("start_show"):
		_victory_fireworks.start_show()
	print("FIN DE PARTIDA: ", winner_message)
	match_ended.emit(winner_team, winner_message)


## Construye dinámicamente el CanvasLayer del HUD con marcadores, barra, leyenda y banner final.
func _setup_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)

	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 20.0
	top_bar.offset_top = 14.0
	top_bar.offset_right = -20.0
	top_bar.offset_bottom = 78.0
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_theme_constant_override("separation", 24)
	hud.add_child(top_bar)

	_p1_label = Label.new()
	_p1_label.text = "J1 PASTORCITO (Azul)\nDulces: 0"
	_p1_label.add_theme_color_override("font_color", Color(0.45, 0.78, 1.0))
	_p1_label.add_theme_font_size_override("font_size", 18)
	top_bar.add_child(_p1_label)

	var center_box := VBoxContainer.new()
	center_box.custom_minimum_size = Vector2(340.0, 56.0)
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_child(center_box)

	_timer_label = Label.new()
	_timer_label.text = "03:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 24)
	center_box.add_child(_timer_label)

	_pinata_bar = ProgressBar.new()
	_pinata_bar.min_value = 0.0
	_pinata_bar.max_value = 100.0
	_pinata_bar.value = 50.0
	_pinata_bar.show_percentage = false
	_pinata_bar.custom_minimum_size = Vector2(320.0, 18.0)
	center_box.add_child(_pinata_bar)

	_p2_label = Label.new()
	_p2_label.text = "J2 DIABLITO (Rojo) [IA OFF]\nDulces: 0"
	_p2_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p2_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.45))
	_p2_label.add_theme_font_size_override("font_size", 18)
	top_bar.add_child(_p2_label)

	# Leyenda de controles en la parte inferior
	var controls := Label.new()
	controls.anchor_left = 0.0
	controls.anchor_right = 1.0
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -34.0
	controls.offset_bottom = -8.0
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.text = "J1: WASD | Shift | C | F | Esp | E | Q  •  F1 Azul | F2 Rojo | F3 Iso | F4 Cenital (8/9) | F5 IA J2 | F10 Menú"
	controls.add_theme_font_size_override("font_size", 14)
	hud.add_child(controls)

	# Banner de victoria oculto al inicio
	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	_banner_panel.anchor_left = 0.25
	_banner_panel.anchor_right = 0.75
	_banner_panel.anchor_top = 0.38
	_banner_panel.anchor_bottom = 0.62
	hud.add_child(_banner_panel)

	_banner_label = Label.new()
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override("font_size", 28)
	_banner_panel.add_child(_banner_label)
