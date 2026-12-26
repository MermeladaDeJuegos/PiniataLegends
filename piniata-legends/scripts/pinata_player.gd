@tool
extends CharacterBody3D
class_name PinataPlayer

const CandyProjectileScript := preload("res://scripts/candy_projectile.gd")
const PastorcitoModelScene := preload("res://Player/models/Pastorcito.fbx")
const DiablitoModelScene := preload("res://Player/models/Diablito.fbx")

const LOOPING_ANIMS := [
	"Idle",
	"Walk",
	"Run",
	"Turn_Left",
	"Turn_Right",
	"Walk_Back",
	"Fall",
	"Crouch",
	"Carry_Idle",
	"Carry_Walk",
]

@export_enum("pastorcitos", "diablitos") var team: String = "pastorcitos":
	set(value):
		team = value
		if is_inside_tree():
			_rebuild_visual()

@export var player_id: int = 1
@export var move_speed: float = 7.5
@export var sprint_multiplier: float = 1.40
@export var crouch_multiplier: float = 0.52
@export var ground_accel: float = 48.0
@export var ground_decel: float = 42.0
@export var air_accel: float = 22.0
@export var air_decel: float = 10.0
@export var rotation_speed: float = 12.0
@export var step_height: float = 0.36
@export var coyote_time_max: float = 0.14
@export var jump_buffer_max: float = 0.14
@export var jump_velocity: float = 7.6
@export var max_candies: int = 8
@export var scale_per_candy: float = 0.06
@export var melee_range: float = 2.8
@export var melee_cooldown: float = 0.78
@export var throw_cooldown: float = 0.55
@export var pastorcito_model_scale: float = 1.12
@export var pastorcito_yaw_offset_deg: float = 180.0
@export var ai_enabled: bool = false
@export var ai_aggro_range: float = 8.0
@export var ai_throw_range: float = 22.0

var carried_candies: int = 0
var _melee_timer: float = 0.0
var _throw_timer: float = 0.0
var _hazard_invuln: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _facing: Vector3 = Vector3.FORWARD
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _jump_was_pressed: bool = false
var _ai_stuck_timer: float = 0.0
var _ai_unstuck_timer: float = 0.0
var _ai_unstuck_dir: Vector3 = Vector3.ZERO
var _ai_last_pos: Vector3 = Vector3.ZERO
var _ai_aim_timer: float = 0.0
var _ai_state: String = "manual"

# Estado de animación
var _anim_player: AnimationPlayer = null
var _anim_prefix: String = ""
var _skeleton: Skeleton3D = null
var _carry_attachment: BoneAttachment3D = null
var _carried_visual: Node3D = null
var _current_anim: String = ""
var _action_lock_timer: float = 0.0
var _is_blocking: bool = false
var _is_crouching: bool = false
var _is_victory: bool = false
var _prev_yaw: float = 0.0
var _turn_anim_timer: float = 0.0
var _turn_dir: int = 0 # -1 izquierda, +1 derecha

signal candies_changed(player_id: int, team: String, count: int)
signal candies_dropped(world_pos: Vector3, amount: int)


## Configura parámetros físicos de pendientes, valida propiedades exportadas y construye el modelo 3D.
func _ready() -> void:
	add_to_group("players")
	_apply_safe_export_defaults()
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(52.0)
	floor_constant_speed = true
	floor_stop_on_slope = true
	safe_margin = 0.02
	_ensure_collision()
	_rebuild_visual()
	_facing = Vector3(1.0, 0.0, -0.5).normalized() if team == "pastorcitos" else Vector3(-1.0, 0.0, 0.5).normalized()
	_prev_yaw = rotation.y
	_update_scale()
	if not Engine.is_editor_hint():
		play_anim("Idle", 0.0, true)


## Restaura valores por defecto seguros si las propiedades exportadas quedaron en cero tras recargar el script.
func _apply_safe_export_defaults() -> void:
	if move_speed <= 0.1: move_speed = 7.5
	if sprint_multiplier <= 0.1: sprint_multiplier = 1.40
	if crouch_multiplier <= 0.05: crouch_multiplier = 0.52
	if ground_accel <= 0.1: ground_accel = 48.0
	if ground_decel <= 0.1: ground_decel = 42.0
	if air_accel <= 0.1: air_accel = 22.0
	if air_decel <= 0.1: air_decel = 10.0
	if rotation_speed <= 0.1: rotation_speed = 12.0
	if step_height <= 0.01: step_height = 0.36
	if coyote_time_max <= 0.01: coyote_time_max = 0.14
	if jump_buffer_max <= 0.01: jump_buffer_max = 0.14
	if jump_velocity <= 0.1: jump_velocity = 7.6
	if pastorcito_model_scale <= 0.05: pastorcito_model_scale = 1.12
	if pastorcito_yaw_offset_deg == 0.0: pastorcito_yaw_offset_deg = 180.0
	if ai_aggro_range <= 0.5: ai_aggro_range = 8.0
	if ai_throw_range <= 1.0: ai_throw_range = 22.0


## Crea un CollisionShape3D en forma de cápsula si el nodo aún no tiene colisión.
func _ensure_collision() -> void:
	if get_node_or_null("CollisionShape3D") == null:
		var col := CollisionShape3D.new()
		col.name = "CollisionShape3D"
		var cap := CapsuleShape3D.new()
		cap.radius = 0.45
		cap.height = 1.6
		col.shape = cap
		col.position = Vector3(0.0, 0.8, 0.0)
		add_child(col)


## Limpia y reconstruye la jerarquía visual del jugador (Pastorcito o Diablito) según su equipo.
func _rebuild_visual() -> void:
	var old_vis := get_node_or_null("Visual")
	if old_vis != null:
		old_vis.free()

	_anim_player = null
	_skeleton = null
	_carry_attachment = null
	_carried_visual = null
	_current_anim = ""

	var vis := Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var is_blue := (team == "pastorcitos")
	var model_scene: PackedScene = PastorcitoModelScene if is_blue else DiablitoModelScene
	if model_scene != null:
		var ring_col := Color(0.18, 0.56, 0.98, 0.85) if is_blue else Color(0.95, 0.22, 0.22, 0.85)
		_build_character_3d_visual(vis, model_scene, ring_col)
		return

	# Visual placeholder para Diablitos (Rojo)
	var main_col := Color(0.92, 0.20, 0.22)
	var accent_col := Color(0.18, 0.08, 0.12)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = main_col
	body_mat.roughness = 0.45

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = accent_col
	accent_mat.roughness = 0.35

	var body_mesh := MeshInstance3D.new()
	body_mesh.name = "BodyMesh"
	var cap_mesh := CapsuleMesh.new()
	cap_mesh.radius = 0.44
	cap_mesh.height = 1.5
	body_mesh.mesh = cap_mesh
	body_mesh.position = Vector3(0.0, 0.78, 0.0)
	body_mesh.material_override = body_mat
	vis.add_child(body_mesh)

	var visor := MeshInstance3D.new()
	visor.name = "Visor"
	var visor_box := BoxMesh.new()
	visor_box.size = Vector3(0.50, 0.18, 0.16)
	visor.mesh = visor_box
	visor.position = Vector3(0.0, 1.24, -0.38)
	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color(0.96, 0.98, 1.0)
	visor.material_override = visor_mat
	vis.add_child(visor)

	for side in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		horn.name = "Horn_%s" % ("L" if side < 0 else "R")
		var cone := CylinderMesh.new()
		cone.top_radius = 0.01
		cone.bottom_radius = 0.11
		cone.height = 0.34
		horn.mesh = cone
		horn.position = Vector3(side * 0.22, 1.66, 0.0)
		horn.rotation_degrees = Vector3(0.0, 0.0, -side * 22.0)
		horn.material_override = accent_mat
		vis.add_child(horn)


## Instancia el modelo FBX correspondiente, crea el aro de equipo y conecta esqueleto y animaciones.
func _build_character_3d_visual(vis: Node3D, model_scene: PackedScene, ring_col: Color) -> void:
	var model := model_scene.instantiate() as Node3D
	model.name = "PastorcitoModel" if team == "pastorcitos" else "DiablitoModel"
	var safe_scale := pastorcito_model_scale if pastorcito_model_scale > 0.05 else 1.12
	var safe_yaw := pastorcito_yaw_offset_deg if absf(pastorcito_yaw_offset_deg) > 0.1 else 180.0
	model.scale = Vector3.ONE * safe_scale
	model.rotation_degrees = Vector3(0.0, safe_yaw, 0.0)
	vis.add_child(model)

	# Aro discreto a nivel del suelo para identificar equipo (Azul / Rojo)
	var ring := MeshInstance3D.new()
	ring.name = "TeamRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.52
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.03, 0.0)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = ring_col
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(ring_col.r, ring_col.g, ring_col.b) * 0.5
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = ring_mat
	vis.add_child(ring)

	_anim_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_detect_anim_prefix()
	_skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skeleton == null:
		_skeleton = _find_first_skeleton(model)

	_configure_animation_loops()
	_setup_carry_socket_visual()

	if _anim_player != null:
		play_anim("Idle", 0.0, true)


## Detecta el prefijo de nombres de animación usado por el AnimationPlayer del FBX importado.
func _detect_anim_prefix() -> void:
	_anim_prefix = ""
	if _anim_player == null:
		return
	var anims := _anim_player.get_animation_list()
	if "Idle" in anims:
		_anim_prefix = ""
		return
	for full_name in anims:
		if full_name.ends_with("Carry_Idle"):
			continue
		if full_name.ends_with("|Idle") or full_name.ends_with("_Idle"):
			_anim_prefix = full_name.substr(0, full_name.length() - 4)
			return
	for full_name in anims:
		var bar_idx := full_name.find("|")
		if bar_idx >= 0:
			_anim_prefix = full_name.substr(0, bar_idx + 1)
			return


## Busca recursivamente el primer nodo Skeleton3D dentro de la jerarquía del modelo instanciado.
func _find_first_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for c in node.get_children():
		var found := _find_first_skeleton(c)
		if found != null:
			return found
	return null


## Configura el modo de repetición (loop lineal o sin loop) para todas las animaciones importadas.
func _configure_animation_loops() -> void:
	if _anim_player == null:
		return
	for short_name in LOOPING_ANIMS:
		var anim_name := _resolve_anim_name(short_name)
		if anim_name != "":
			var anim := _anim_player.get_animation(anim_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR

	for one_shot in ["Jump", "Attack_Staff", "Block_Staff", "Throw_Light", "Throw_Medium", "Throw_Heavy", "Victory"]:
		var anim_name := _resolve_anim_name(one_shot)
		if anim_name != "":
			var anim := _anim_player.get_animation(anim_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_NONE


## Adjunta un BoneAttachment3D en Carry_Socket para mostrar el bulto de dulces frente al pecho.
func _setup_carry_socket_visual() -> void:
	if _skeleton == null:
		return
	var bone_idx := _skeleton.find_bone("Carry_Socket")
	if bone_idx < 0:
		return
	_carry_attachment = BoneAttachment3D.new()
	_carry_attachment.name = "CarrySocketAttachment"
	_carry_attachment.bone_name = "Carry_Socket"
	_skeleton.add_child(_carry_attachment)

	# Dulce/bulto visual sostenido al frente del pecho cuando carried_candies > 0
	var bundle := MeshInstance3D.new()
	bundle.name = "CarriedCandyBundle"
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.30
	bundle.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.72, 0.18)
	mat.roughness = 0.25
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.58, 0.12) * 0.22
	bundle.material_override = mat
	bundle.visible = carried_candies > 0
	_carry_attachment.add_child(bundle)
	_carried_visual = bundle


## Resuelve el nombre completo de una animación a partir de su nombre corto y el prefijo detectado.
func _resolve_anim_name(short_name: String) -> String:
	if _anim_player == null:
		return ""
	if _anim_prefix != "":
		var prefixed := _anim_prefix + short_name
		if _anim_player.has_animation(prefixed):
			return prefixed
		# Fallback si la acción tiene prefijo Diablito_ (ej. Diablito_Rig|Diablito_Idle)
		var d_prefixed := _anim_prefix + "Diablito_" + short_name
		if _anim_player.has_animation(d_prefixed):
			return d_prefixed
	if _anim_player.has_animation(short_name):
		return short_name
	for candidate in _anim_player.get_animation_list():
		if candidate.ends_with("|" + short_name) or candidate.ends_with("_" + short_name):
			return candidate
	return ""


## Reproduce una animación por nombre corto con mezcla suave y reinicio opcional.
func play_anim(short_name: String, blend: float = 0.14, force_restart: bool = false) -> bool:
	if _anim_player == null:
		return false
	var target := _resolve_anim_name(short_name)
	if target == "":
		return false
	if not force_restart and _current_anim == short_name and _anim_player.is_playing():
		return true
	_current_anim = short_name
	_anim_player.play(target, blend)
	if force_restart:
		_anim_player.seek(0.0, true)
	return true


## Devuelve la lista completa de animaciones disponibles en el AnimationPlayer del personaje.
func get_available_animations() -> PackedStringArray:
	if _anim_player == null:
		return PackedStringArray()
	return _anim_player.get_animation_list()


## Devuelve el nombre corto de la animación que se está reproduciendo actualmente.
func get_current_anim_name() -> String:
	return _current_anim


## Activa el estado de victoria, bloquea controles y reproduce la animación de celebración.
func play_victory() -> void:
	_is_victory = true
	_action_lock_timer = 10.0
	play_anim("Victory", 0.12, true)


## Procesa movimiento relativo a cámara, inercia, rotación suave, saltos, colisiones y animaciones.
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	_melee_timer = maxf(0.0, _melee_timer - delta)
	_throw_timer = maxf(0.0, _throw_timer - delta)
	_hazard_invuln = maxf(0.0, _hazard_invuln - delta)
	_action_lock_timer = maxf(0.0, _action_lock_timer - delta)
	_turn_anim_timer = maxf(0.0, _turn_anim_timer - delta)

	if _is_victory:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		if not is_on_floor():
			velocity.y -= 20.0 * delta
		move_and_slide()
		return

	var is_tps := _is_third_person_camera_active()
	var input_vec := Vector3.ZERO
	var is_sprinting := false
	var jump_now := false
	var throw_now := false
	var melee_now := false

	if ai_enabled:
		var ai_cmd := _compute_ai_controls(delta)
		input_vec = ai_cmd["move"]
		is_sprinting = bool(ai_cmd["sprint"]) and carried_candies == 0
		jump_now = bool(ai_cmd["jump"])
		throw_now = bool(ai_cmd["throw"])
		melee_now = bool(ai_cmd["melee"])
		_is_crouching = false
		_is_blocking = false
	else:
		_ai_state = "manual"
		var raw_input := _read_raw_move_input()
		input_vec = _transform_input_to_world(raw_input, is_tps)
		is_sprinting = _read_sprint_pressed() and carried_candies == 0
		_is_crouching = _read_crouch_pressed() and is_on_floor() and carried_candies == 0
		_is_blocking = _read_block_pressed() and is_on_floor() and carried_candies == 0 and _action_lock_timer <= 0.0
		jump_now = _read_jump_pressed()
		throw_now = _read_throw_pressed()
		melee_now = _read_melee_pressed()

	# Coyote time & Jump buffering (Game Feel)
	if is_on_floor():
		_coyote_timer = coyote_time_max
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if jump_now and not _jump_was_pressed:
		_jump_buffer_timer = jump_buffer_max
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_jump_was_pressed = jump_now

	# Orientación suave mediante Slerp (en bloqueo mantiene el torso hacia la cámara)
	var moving_backward := false
	if _is_blocking and is_tps:
		var cam_fwd := _get_camera_horizontal_forward()
		if cam_fwd.length_squared() > 0.01:
			_facing = cam_fwd
			_slerp_yaw_toward(_facing, delta, rotation_speed * 1.15)
		if input_vec.length() > 0.05:
			moving_backward = input_vec.normalized().dot(_facing) < -0.35
	elif input_vec.length() > 0.05:
		if _is_blocking:
			moving_backward = input_vec.normalized().dot(_facing) < -0.35
		else:
			_facing = input_vec.normalized()
			var target_yaw := atan2(-_facing.x, -_facing.z)
			var yaw_diff := wrapf(target_yaw - rotation.y, -PI, PI)
			if absf(yaw_diff) > 1.35 and Vector2(velocity.x, velocity.z).length() < 1.8:
				_turn_dir = -1 if yaw_diff > 0.0 else 1
				_turn_anim_timer = 0.22
			_slerp_yaw_toward(_facing, delta, rotation_speed)

	# Gravedad y salto con Coyote Time + Jump Buffer
	var jumped_this_frame := false
	if not is_on_floor():
		var grav_mult := 1.28 if velocity.y < 0.0 else 1.0
		velocity.y -= 20.0 * grav_mult * delta
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not _is_crouching:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		jumped_this_frame = true
		_play_sfx("jump")

	# Inercia, aceleración y frenado suave (evita sensación rígida y jitter)
	var safe_sprint := sprint_multiplier if sprint_multiplier > 0.1 else 1.32
	var safe_crouch := crouch_multiplier if crouch_multiplier > 0.1 else 0.52
	var weight_factor := maxf(0.72, 1.0 - float(carried_candies) * 0.03)
	var speed_mult := 1.0
	if _is_crouching:
		speed_mult = safe_crouch
	elif _is_blocking:
		speed_mult = 0.55
	elif is_sprinting:
		speed_mult = safe_sprint

	var target_horiz := input_vec * (move_speed * weight_factor * speed_mult)
	var accel_rate := ground_accel if is_on_floor() else air_accel
	var decel_rate := ground_decel if is_on_floor() else air_decel
	var rate := accel_rate if input_vec.length() > 0.05 else decel_rate

	var cur_horiz := Vector2(velocity.x, velocity.z)
	var next_horiz := cur_horiz.move_toward(Vector2(target_horiz.x, target_horiz.z), rate * delta)
	velocity.x = next_horiz.x + _knockback_vel.x
	velocity.z = next_horiz.y + _knockback_vel.z
	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 28.0 * delta)

	# Step offset: subir pequeños desniveles sin atascarse
	if is_on_floor() and input_vec.length() > 0.05:
		_try_step_up(input_vec, delta)

	move_and_slide()

	if _hazard_invuln <= 0.0:
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			var collider := col.get_collider()
			if collider != null and (str(collider.name).begins_with("PatrolHazard") or str(collider.name).begins_with("HazardObstacle")):
				var push_dir := (global_position - (collider as Node3D).global_position)
				push_dir.y = 0.0
				if push_dir.length() < 0.01:
					push_dir = -_facing
				take_hit(push_dir.normalized() * 4.6, 1, true)
				break

	if throw_now and _throw_timer <= 0.0 and carried_candies > 0:
		_throw_candy()
	elif melee_now and _melee_timer <= 0.0 and carried_candies == 0:
		_perform_melee()

	_update_locomotion_animation(jumped_this_frame, is_sprinting, moving_backward)
	_prev_yaw = rotation.y


## Selecciona la animación adecuada según el estado actual y ajusta speed_scale para evitar deslizamiento.
func _update_locomotion_animation(jumped_this_frame: bool, is_sprinting: bool, moving_backward: bool) -> void:
	if _anim_player == null:
		return

	if jumped_this_frame:
		_anim_player.speed_scale = 1.0
		_action_lock_timer = 0.28
		play_anim("Jump", 0.08, true)
		return

	if _action_lock_timer > 0.0:
		_anim_player.speed_scale = 1.0
		return

	if not is_on_floor():
		_anim_player.speed_scale = 1.0
		if velocity.y < -0.5 or _current_anim != "Jump":
			play_anim("Fall", 0.14)
		return

	var horiz_speed := Vector2(velocity.x, velocity.z).length()

	if carried_candies > 0:
		if horiz_speed > 0.6:
			_anim_player.speed_scale = clampf(horiz_speed / 8.5, 0.75, 1.45)
			play_anim("Carry_Walk", 0.14)
		else:
			_anim_player.speed_scale = 1.0
			play_anim("Carry_Idle", 0.16)
		return

	if _is_blocking:
		if moving_backward and horiz_speed > 0.4:
			_anim_player.speed_scale = clampf(horiz_speed / 6.0, 0.75, 1.3)
			play_anim("Walk_Back", 0.12)
		else:
			_anim_player.speed_scale = 1.0
			play_anim("Block_Staff", 0.10)
		return

	if _is_crouching:
		_anim_player.speed_scale = 1.0
		play_anim("Crouch", 0.14)
		return

	if _turn_anim_timer > 0.0 and horiz_speed < 1.8:
		_anim_player.speed_scale = 1.0
		play_anim("Turn_Left" if _turn_dir < 0 else "Turn_Right", 0.10)
		return

	if horiz_speed > 0.6:
		if moving_backward:
			_anim_player.speed_scale = clampf(horiz_speed / 6.5, 0.75, 1.3)
			play_anim("Walk_Back", 0.12)
		elif is_sprinting or horiz_speed > move_speed * 1.08:
			_anim_player.speed_scale = clampf(horiz_speed / 10.5, 0.85, 1.40)
			play_anim("Run", 0.12)
		else:
			_anim_player.speed_scale = clampf(horiz_speed / 7.5, 0.75, 1.30)
			play_anim("Walk", 0.14)
	else:
		_anim_player.speed_scale = 1.0
		play_anim("Idle", 0.18)


## Rota suavemente el personaje hacia la dirección objetivo mediante interpolación esférica (Slerp).
func _slerp_yaw_toward(dir: Vector3, delta: float, turn_speed: float) -> void:
	var target_yaw := atan2(-dir.x, -dir.z)
	var current_quat := Quaternion(Vector3.UP, rotation.y)
	var target_quat := Quaternion(Vector3.UP, target_yaw)
	var t := 1.0 - exp(-turn_speed * delta)
	var blended := current_quat.slerp(target_quat, t)
	rotation.y = blended.get_euler().y


## Permite subir pequeños escalones verticales sin interferir con rampas inclinadas suaves.
func _try_step_up(move_dir: Vector3, delta: float) -> void:
	# Si ya estamos sobre una rampa inclinada, dejar que move_and_slide deslice suavemente
	if is_on_floor() and get_floor_normal().y < 0.985:
		return
	var motion := Vector3(move_dir.x, 0.0, move_dir.z).normalized() * maxf(0.18, Vector2(velocity.x, velocity.z).length() * delta * 1.5)
	var col := KinematicCollision3D.new()
	if not test_move(global_transform, motion, col):
		return
	# Si la superficie chocada es una rampa transitable (normal.y > 0.30), NO aplicar step-up
	if col.get_normal().y > 0.30:
		return
	var raised_transform := global_transform
	raised_transform.origin.y += step_height
	if not test_move(raised_transform, motion):
		global_position.y += step_height
		velocity.y = maxf(velocity.y, 0.0)


## Indica si la vista actual corresponde a la cámara en tercera persona (F1 o F2).
func _is_third_person_camera_active() -> bool:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("is_third_person_active"):
		return bool(scene.is_third_person_active())
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.name == "ThirdPersonCamera3D"


## Obtiene el vector frontal horizontal de la cámara activa en el plano XZ.
func _get_camera_horizontal_forward() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.FORWARD
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD


## Lee la entrada direccional cruda del jugador (WASD para J1 o Flechas para J2).
func _read_raw_move_input() -> Vector2:
	var x := 0.0
	var y := 0.0
	if player_id == 1:
		if Input.is_key_pressed(KEY_A): x -= 1.0
		if Input.is_key_pressed(KEY_D): x += 1.0
		if Input.is_key_pressed(KEY_W): y -= 1.0
		if Input.is_key_pressed(KEY_S): y += 1.0
	else:
		if Input.is_key_pressed(KEY_LEFT): x -= 1.0
		if Input.is_key_pressed(KEY_RIGHT): x += 1.0
		if Input.is_key_pressed(KEY_UP): y -= 1.0
		if Input.is_key_pressed(KEY_DOWN): y += 1.0
	var v := Vector2(x, y)
	return v.normalized() if v.length() > 1.0 else v


## Proyecta la entrada 2D del jugador al espacio 3D del mundo o relativa a la cámara en tercera persona.
func _transform_input_to_world(raw: Vector2, use_camera_relative: bool) -> Vector3:
	if raw.length_squared() < 0.0001:
		return Vector3.ZERO
	if not use_camera_relative:
		return Vector3(raw.x, 0.0, raw.y)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3(raw.x, 0.0, raw.y)
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		fwd = Vector3.FORWARD
	else:
		fwd = fwd.normalized()
	var right := cam.global_transform.basis.x
	right.y = 0.0
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	var world_vec := (right * raw.x) + (fwd * (-raw.y))
	return world_vec.normalized() if world_vec.length() > 1.0 else world_vec


## Devuelve true si el botón de salto del jugador está presionado.
func _read_jump_pressed() -> bool:
	if player_id == 1:
		return Input.is_key_pressed(KEY_SPACE)
	return Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER)


## Devuelve true si el botón de correr (sprint) del jugador está presionado.
func _read_sprint_pressed() -> bool:
	if player_id == 1:
		return Input.is_key_pressed(KEY_SHIFT)
	return Input.is_key_pressed(KEY_N)


## Devuelve true si el botón de agacharse del jugador está presionado.
func _read_crouch_pressed() -> bool:
	if player_id == 1:
		return Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL)
	return Input.is_key_pressed(KEY_M)


## Devuelve true si el botón de bloqueo con bastón/trinche está presionado.
func _read_block_pressed() -> bool:
	if player_id == 1:
		return Input.is_key_pressed(KEY_F)
	return Input.is_key_pressed(KEY_COMMA)


## Devuelve true si el botón de lanzar dulce está presionado.
func _read_throw_pressed() -> bool:
	if player_id == 1:
		return Input.is_key_pressed(KEY_E)
	return Input.is_key_pressed(KEY_K) or Input.is_key_pressed(KEY_SLASH)


## Devuelve true si el botón de ataque cuerpo a cuerpo está presionado.
func _read_melee_pressed() -> bool:
	if player_id == 1:
		return Input.is_key_pressed(KEY_Q)
	return Input.is_key_pressed(KEY_L) or Input.is_key_pressed(KEY_PERIOD)


## Intenta recolectar un dulce si no se alcanzó max_candies, actualiza escala y emite candies_changed.
func try_collect_candy() -> bool:
	if carried_candies >= max_candies:
		return false
	carried_candies += 1
	_update_scale()
	_play_sfx("pickup")
	candies_changed.emit(player_id, team, carried_candies)
	return true


## Ajusta la escala del personaje y la visibilidad/tamaño del bulto de dulces según carried_candies.
func _update_scale() -> void:
	var s := 1.0 + float(carried_candies) * scale_per_candy
	scale = Vector3(s, s, s)
	if _carried_visual != null:
		_carried_visual.visible = carried_candies > 0
		var b_scale := 0.85 + float(carried_candies) * 0.12
		_carried_visual.scale = Vector3.ONE * minf(b_scale, 1.8)


## Lanza un proyectil de dulce hacia la piñata y reproduce la animación de lanzamiento según el peso.
func _throw_candy() -> void:
	if carried_candies <= 0:
		return
	var load_before := carried_candies
	var throw_anim := "Throw_Light"
	var lock_dur := 0.48
	if load_before >= 6:
		throw_anim = "Throw_Heavy"
		lock_dur = 0.95
	elif load_before >= 3:
		throw_anim = "Throw_Medium"
		lock_dur = 0.68

	carried_candies -= 1
	_throw_timer = maxf(throw_cooldown, lock_dur * 0.85)
	_action_lock_timer = lock_dur
	play_anim(throw_anim, 0.08, true)
	_play_sfx("throw")

	_update_scale()
	candies_changed.emit(player_id, team, carried_candies)

	var start_pos := global_position + Vector3(0.0, 1.35 * scale.y, 0.0) + _facing * 0.70
	var launch_vel := _facing * 12.0 + Vector3(0.0, 9.5, 0.0)

	var pinata := get_tree().current_scene.get_node_or_null("Pinata_Objective") as Node3D
	if pinata == null:
		pinata = get_tree().current_scene.get_node_or_null("PinataSystem/PinataTrack/PinataFollower/PinataBody") as Node3D
	if pinata != null:
		# Trayectoria parabólica de arco alto estilo básquetbol hacia la piñata
		var target := pinata.global_position
		var g := 9.8
		var to_target := target - start_pos
		var horiz_dist := Vector2(to_target.x, to_target.z).length()
		var arc_apex := maxf(start_pos.y, target.y) + clampf(2.6 + horiz_dist * 0.22, 3.0, 6.8)
		var h_up := maxf(0.45, arc_apex - start_pos.y)
		var h_down := maxf(0.45, arc_apex - target.y)
		var t_up := sqrt(2.0 * h_up / g)
		var t_down := sqrt(2.0 * h_down / g)
		var flight_time := maxf(0.40, t_up + t_down)
		var vx := to_target.x / flight_time
		var vz := to_target.z / flight_time
		var vy := g * t_up
		launch_vel = Vector3(vx, vy, vz)

	var proj := CandyProjectileScript.new()
	proj.name = "CandyProjectile"
	get_tree().current_scene.add_child(proj)
	proj.add_collision_exception_with(self)
	proj.setup(team, start_pos, launch_vel, 8.0)


## Ejecuta el ataque cuerpo a cuerpo con bastón/trinche y empuja a rivales dentro de melee_range.
func _perform_melee() -> void:
	_melee_timer = melee_cooldown
	_action_lock_timer = 0.62
	play_anim("Attack_Staff", 0.08, true)
	_play_sfx("hit")

	# Si no hay AnimationPlayer (Diablito), conserva la embestida visual simple
	if _anim_player == null:
		var vis := get_node_or_null("Visual") as Node3D
		if vis != null:
			var tw := create_tween()
			tw.tween_property(vis, "position:z", -0.35, 0.08)
			tw.tween_property(vis, "position:z", 0.0, 0.14)

	for other in get_tree().get_nodes_in_group("players"):
		if other == self:
			continue
		var other_p := other as PinataPlayer
		if other_p == null:
			continue
		var diff := other_p.global_position - global_position
		if diff.length() <= melee_range * maxf(1.0, scale.x * 0.85):
			var push := Vector3(diff.x, 0.0, diff.z).normalized()
			other_p.take_hit(push * 13.5, 2)


## Hace soltar dulces al jugador aplicando un impulso hacia atrás.
func drop_candy(amount: int = 2) -> void:
	var push_dir := -_facing
	take_hit(push_dir * 10.0, amount)


## Aplica retroceso moderado por impacto y suelta dulces (mitigado si el jugador está bloqueando).
func take_hit(impulse: Vector3, drop_amount: int, is_hazard: bool = false) -> void:
	if is_hazard:
		if _hazard_invuln > 0.0:
			return
		_hazard_invuln = 0.9
		var max_h := 5.2
		var horiz := Vector3(impulse.x, 0.0, impulse.z)
		if horiz.length() > max_h:
			impulse = horiz.normalized() * max_h
	elif _hazard_invuln > 0.0 and drop_amount <= 0:
		return

	var block_mult := 0.30 if _is_blocking else 1.0
	if _is_blocking:
		_play_sfx("block")
	_knockback_vel = impulse * block_mult
	var up_kick := 2.0 if is_hazard else 3.4
	velocity.y = maxf(velocity.y, up_kick * block_mult)
	var eff_drop := 0 if _is_blocking else drop_amount
	var dropped := mini(carried_candies, eff_drop)
	if dropped > 0:
		carried_candies -= dropped
		_update_scale()
		candies_changed.emit(player_id, team, carried_candies)
		candies_dropped.emit(global_position + Vector3(0.0, 0.6, 0.0), dropped)


## Activa o desactiva la IA del jugador y reinicia sus temporizadores internos.
func set_ai_enabled(enabled: bool) -> void:
	ai_enabled = enabled
	_ai_stuck_timer = 0.0
	_ai_unstuck_timer = 0.0
	_ai_aim_timer = 0.0
	_ai_last_pos = global_position
	_ai_state = "idle" if enabled else "manual"


## Devuelve el estado actual de la máquina de estados de la IA.
func get_ai_state() -> String:
	return _ai_state


## Calcula los comandos virtuales de la IA (recolectar 1 dulce, lanzar a la piñata, atacar a J1 <= 8m y evadir obstáculos/caídas).
func _compute_ai_controls(delta: float) -> Dictionary:
	var cmd := {
		"move": Vector3.ZERO,
		"sprint": false,
		"jump": false,
		"throw": false,
		"melee": false,
	}

	var target_pos := global_position
	var has_target := false
	var desired_dir := Vector3.ZERO

	# 1. Prioridad de combate: si no carga dulces y J1 está a <= 8 metros, perseguir y atacar
	var enemy := _ai_find_rival_player()
	if carried_candies == 0 and enemy != null:
		var to_enemy := enemy.global_position - global_position
		var dist_enemy := Vector2(to_enemy.x, to_enemy.z).length()
		if dist_enemy <= ai_aggro_range:
			_ai_state = "attack_rival"
			target_pos = enemy.global_position
			has_target = true
			if dist_enemy <= melee_range * 0.92:
				var aim_dir := Vector3(to_enemy.x, 0.0, to_enemy.z).normalized()
				if aim_dir.length_squared() > 0.01:
					_facing = aim_dir
					_slerp_yaw_toward(_facing, delta, rotation_speed * 1.4)
				cmd["melee"] = true
				return cmd
			cmd["sprint"] = dist_enemy > 3.6

	# 2. Prioridad de lanzamiento: al tener 1 dulce, apuntar y lanzarlo parabólicamente a la piñata
	if not has_target and carried_candies >= 1:
		var pinata := get_tree().current_scene.get_node_or_null("Pinata_Objective") as Node3D
		if pinata != null:
			_ai_state = "throw_pinata"
			var to_pinata := pinata.global_position - global_position
			var dist_pinata := Vector2(to_pinata.x, to_pinata.z).length()
			if dist_pinata <= ai_throw_range:
				var aim_dir := Vector3(to_pinata.x, 0.0, to_pinata.z).normalized()
				if aim_dir.length_squared() > 0.01:
					_facing = aim_dir
					_slerp_yaw_toward(_facing, delta, rotation_speed * 1.5)
				_ai_aim_timer += delta
				if _ai_aim_timer >= 0.12:
					_ai_aim_timer = 0.0
					cmd["throw"] = true
				return cmd
			target_pos = pinata.global_position
			has_target = true

	# 3. Prioridad de recolección: buscar el dulce más cercano (1 a la vez)
	if not has_target:
		_ai_aim_timer = 0.0
		var candy := _ai_find_nearest_candy()
		if candy != null:
			_ai_state = "seek_candy"
			target_pos = candy.global_position
			has_target = true
		else:
			_ai_state = "patrol_center"
			target_pos = Vector3(0.0, global_position.y, 0.0)
			has_target = global_position.distance_to(target_pos) > 3.5

	if not has_target:
		return cmd

	# Manejo de anti-atasco si la IA se traba contra geometría
	if _ai_unstuck_timer > 0.0:
		_ai_unstuck_timer = maxf(0.0, _ai_unstuck_timer - delta)
		desired_dir = _ai_unstuck_dir
	else:
		var to_target := target_pos - global_position
		to_target.y = 0.0
		if to_target.length_squared() < 0.04:
			return cmd
		desired_dir = to_target.normalized()

	# Esquivar obstáculos móviles (PatrolHazard)
	desired_dir = _ai_apply_hazard_avoidance(desired_dir)

	# Navegación con raycasts: detectar bajada desde plataformas, obstáculos bajos, altos y caídas
	var nav := _ai_steer_and_detect(desired_dir, target_pos)
	cmd["move"] = nav["dir"]
	cmd["jump"] = bool(nav["jump"])

	# Detector de atasco para destrabarse automáticamente
	if (cmd["move"] as Vector3).length() > 0.2:
		if global_position.distance_to(_ai_last_pos) < 0.025:
			_ai_stuck_timer += delta
			if _ai_stuck_timer > 0.55:
				_ai_stuck_timer = 0.0
				_ai_unstuck_timer = 0.50
				var side_sign := 1.0 if randf() > 0.5 else -1.0
				_ai_unstuck_dir = desired_dir.rotated(Vector3.UP, side_sign * deg_to_rad(95.0)).normalized()
				cmd["jump"] = true
		else:
			_ai_stuck_timer = maxf(0.0, _ai_stuck_timer - delta * 2.0)
	_ai_last_pos = global_position
	return cmd


## Busca al jugador rival más cercano en el grupo "players".
func _ai_find_rival_player() -> Node3D:
	var best: Node3D = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node3D):
			continue
		var d := global_position.distance_to((node as Node3D).global_position)
		if d < best_dist:
			best_dist = d
			best = node as Node3D
	return best


## Busca el CandyPickup recolectable más cercano dentro de la arena.
func _ai_find_nearest_candy() -> Node3D:
	var best: Node3D = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("candies"):
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var delay_val = node.get("pickup_delay")
		if delay_val != null and float(delay_val) > 0.0:
			continue
		var pos := (node as Node3D).global_position
		if absf(pos.x) > 49.0 or absf(pos.z) > 31.0:
			continue
		var d := global_position.distance_to(pos)
		if d < best_dist:
			best_dist = d
			best = node as Node3D
	return best


## Desvía la dirección deseada cuando un PatrolHazard se aproxima a menos de 4 metros.
func _ai_apply_hazard_avoidance(desired_dir: Vector3) -> Vector3:
	var steer := desired_dir
	for hz in get_tree().get_nodes_in_group("hazards"):
		if not is_instance_valid(hz) or not (hz is Node3D):
			continue
		var diff := global_position - (hz as Node3D).global_position
		diff.y = 0.0
		var dist := diff.length()
		if dist < 4.2 and dist > 0.01:
			var away := diff / dist
			var weight := clampf((4.2 - dist) / 4.2, 0.0, 1.0) * 1.85
			steer += away * weight
	return steer.normalized() if steer.length_squared() > 0.001 else desired_dir


## Evalúa raycasts frontales, bajada inteligente desde plataformas y evasión de muros/caídas.
func _ai_steer_and_detect(desired_dir: Vector3, target_pos: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	if space == null:
		return {"dir": desired_dir, "jump": false}

	var dir := desired_dir
	var want_jump := false
	var on_elevated := global_position.y > 0.65
	var want_descend := on_elevated and (target_pos.y < global_position.y - 0.55)

	# 0. Si está arriba de una plataforma y su objetivo está abajo, priorizar bajar por rampa o salto seguro
	if want_descend:
		var ramp_dir := _ai_find_platform_descent_dir(space, dir)
		if ramp_dir.length_squared() > 0.01:
			dir = ramp_dir

	# 1. Comprobar suelo adelante (permite bajar plataformas <= 2.8m dentro de la arena sin atascarse)
	if not _ai_has_safe_ground_ahead(space, dir, 1.55, want_descend):
		if _ai_has_safe_ground_ahead(space, dir, 2.85, want_descend):
			want_jump = true
		else:
			var safe_dir := _ai_find_clear_direction(space, dir, want_descend)
			if safe_dir.length_squared() > 0.01:
				dir = safe_dir
			else:
				return {"dir": -dir * 0.5, "jump": false}

	# 2. Comprobar obstáculo frontal a altura baja (0.45 m) y alta (1.45 m), ignorando rampas transitables
	var low_hit := _ai_raycast(space, global_position + Vector3(0.0, 0.45, 0.0), dir, 1.75)
	if not low_hit.is_empty():
		var hit_normal := low_hit["normal"] as Vector3
		if hit_normal.y < 0.45:
			var high_hit := _ai_raycast(space, global_position + Vector3(0.0, 1.45, 0.0), dir, 1.85)
			if high_hit.is_empty():
				# Obstáculo bajo saltable (paca, escalón, muro bajo)
				want_jump = true
			else:
				# Muro u obstáculo alto: rodear por el ángulo libre más cercano
				var clear_dir := _ai_find_clear_direction(space, dir, want_descend)
				if clear_dir.length_squared() > 0.01:
					dir = clear_dir

	return {"dir": dir, "jump": want_jump}


## Busca alrededor una rampa descendente cuando la IA está arriba de una plataforma y quiere bajar.
func _ai_find_platform_descent_dir(space: PhysicsDirectSpaceState3D, preferred_dir: Vector3) -> Vector3:
	var best_dir := Vector3.ZERO
	var best_score := -INF
	for i in range(8):
		var ang := float(i) * (TAU / 8.0)
		var cand := Vector3(cos(ang), 0.0, sin(ang))
		var probe := global_position + cand * 2.0 + Vector3(0.0, 0.8, 0.0)
		var hit := _ai_raycast(space, probe, Vector3.DOWN, 4.0)
		if hit.is_empty():
			continue
		var drop := global_position.y - (hit["position"] as Vector3).y
		var nrm := hit["normal"] as Vector3
		# Detectar rampa (pendiente inclinada o descenso gradual entre 0.15 m y 1.35 m)
		if (nrm.y < 0.98 and drop > 0.08) or (drop >= 0.20 and drop <= 1.35):
			var align := cand.dot(preferred_dir)
			var score := align + 1.2
			if score > best_score:
				best_score = score
				best_dir = cand
	return best_dir


## Lanza un raycast desde origin en dirección dir excluyendo al propio personaje.
func _ai_raycast(space: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, length: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * length, 1, [get_rid()])
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_ray(query)


## Comprueba si existe suelo seguro a la distancia indicada (evita abismos, permite bajar plataformas).
func _ai_has_safe_ground_ahead(space: PhysicsDirectSpaceState3D, dir: Vector3, forward_dist: float, allow_platform_drop: bool = false) -> bool:
	var probe_xy := global_position + dir * forward_dist
	if absf(probe_xy.x) > 48.0 or absf(probe_xy.z) > 30.0:
		return false
	var probe_top := probe_xy + Vector3(0.0, 0.9, 0.0)
	var hit := _ai_raycast(space, probe_top, Vector3.DOWN, 5.0)
	if hit.is_empty():
		return false
	var hit_y := (hit["position"] as Vector3).y
	var max_drop := 2.85 if allow_platform_drop else 2.25
	return (global_position.y - hit_y) <= max_drop


## Reproduce un efecto de sonido a través del autoload AudioManager si está disponible.
func _play_sfx(sfx_name: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx(sfx_name)


## Busca la mejor dirección alternativa libre de muros y con suelo seguro probando ángulos laterales.
func _ai_find_clear_direction(space: PhysicsDirectSpaceState3D, base_dir: Vector3, allow_platform_drop: bool = false) -> Vector3:
	for deg in [40.0, -40.0, 75.0, -75.0, 115.0, -115.0, 160.0]:
		var cand := base_dir.rotated(Vector3.UP, deg_to_rad(deg)).normalized()
		if not _ai_has_safe_ground_ahead(space, cand, 1.55, allow_platform_drop):
			continue
		var hit := _ai_raycast(space, global_position + Vector3(0.0, 0.85, 0.0), cand, 2.0)
		if hit.is_empty() or (hit["normal"] as Vector3).y > 0.45:
			return cand
	return Vector3.ZERO
