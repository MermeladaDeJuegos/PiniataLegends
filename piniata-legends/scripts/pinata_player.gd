@tool
extends CharacterBody3D
class_name PinataPlayer

const CandyProjectileScript := preload("res://scripts/candy_projectile.gd")

@export_enum("pastorcitos", "diablitos") var team: String = "pastorcitos":
	set(value):
		team = value
		if is_inside_tree():
			_rebuild_visual()

@export var player_id: int = 1
@export var move_speed: float = 11.0
@export var jump_velocity: float = 7.6
@export var max_candies: int = 8
@export var scale_per_candy: float = 0.14
@export var melee_range: float = 2.8
@export var melee_cooldown: float = 0.55
@export var throw_cooldown: float = 0.28

var carried_candies: int = 0
var _melee_timer: float = 0.0
var _throw_timer: float = 0.0
var _hazard_invuln: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _facing: Vector3 = Vector3.FORWARD

signal candies_changed(player_id: int, team: String, count: int)
signal candies_dropped(world_pos: Vector3, amount: int)


func _ready() -> void:
	add_to_group("players")
	_ensure_collision()
	_rebuild_visual()
	_facing = Vector3(1.0, 0.0, -0.5).normalized() if team == "pastorcitos" else Vector3(-1.0, 0.0, 0.5).normalized()
	_update_scale()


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


func _rebuild_visual() -> void:
	var old_vis := get_node_or_null("Visual")
	if old_vis != null:
		old_vis.queue_free()

	var vis := Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var is_blue := (team == "pastorcitos")
	var main_col := Color(0.18, 0.52, 0.96) if is_blue else Color(0.92, 0.20, 0.22)
	var accent_col := Color(0.98, 0.85, 0.25) if is_blue else Color(0.18, 0.08, 0.12)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = main_col
	body_mat.roughness = 0.45

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = accent_col
	accent_mat.roughness = 0.35

	# Cuerpo cápsula
	var body_mesh := MeshInstance3D.new()
	body_mesh.name = "BodyMesh"
	var cap_mesh := CapsuleMesh.new()
	cap_mesh.radius = 0.44
	cap_mesh.height = 1.5
	body_mesh.mesh = cap_mesh
	body_mesh.position = Vector3(0.0, 0.78, 0.0)
	body_mesh.material_override = body_mat
	vis.add_child(body_mesh)

	# Visor / Ojos frontales (mira hacia -Z local)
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

	if is_blue:
		# Halo dorado de Pastorcito
		var halo := MeshInstance3D.new()
		halo.name = "Halo"
		var torus := TorusMesh.new()
		torus.inner_radius = 0.24
		torus.outer_radius = 0.36
		halo.mesh = torus
		halo.position = Vector3(0.0, 1.72, 0.0)
		accent_mat.emission_enabled = true
		accent_mat.emission = accent_col * 0.4
		halo.material_override = accent_mat
		vis.add_child(halo)
	else:
		# Cuernitos de Diablito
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


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	_melee_timer = maxf(0.0, _melee_timer - delta)
	_throw_timer = maxf(0.0, _throw_timer - delta)
	_hazard_invuln = maxf(0.0, _hazard_invuln - delta)

	var input_vec := _read_move_input()
	if input_vec.length() > 0.05:
		_facing = input_vec.normalized()
		var target_yaw := atan2(-_facing.x, -_facing.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 14.0))

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	elif _read_jump_pressed():
		velocity.y = jump_velocity

	# Velocidad ligeramente más pesada si cargas muchos dulces
	var weight_factor := maxf(0.72, 1.0 - float(carried_candies) * 0.03)
	var desired_horiz := input_vec * (move_speed * weight_factor) + _knockback_vel
	velocity.x = desired_horiz.x
	velocity.z = desired_horiz.z
	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * delta)

	move_and_slide()

	# Checar colisión con obstáculos de peligro (PatrolHazard / HazardObstacle)
	if _hazard_invuln <= 0.0:
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			var collider := col.get_collider()
			if collider != null and (str(collider.name).begins_with("PatrolHazard") or str(collider.name).begins_with("HazardObstacle")):
				var push_dir := (global_position - (collider as Node3D).global_position)
				push_dir.y = 0.0
				if push_dir.length() < 0.01:
					push_dir = -_facing
				take_hit(push_dir.normalized() * 11.0, 2)
				_hazard_invuln = 0.9
				break

	if _read_throw_pressed() and _throw_timer <= 0.0:
		_throw_candy()

	if _read_melee_pressed() and _melee_timer <= 0.0:
		_perform_melee()


func _read_move_input() -> Vector3:
	var x := 0.0
	var z := 0.0
	if player_id == 1:
		if Input.is_key_pressed(KEY_A): x -= 1.0
		if Input.is_key_pressed(KEY_D): x += 1.0
		if Input.is_key_pressed(KEY_W): z -= 1.0
		if Input.is_key_pressed(KEY_S): z += 1.0
	else:
		if Input.is_key_pressed(KEY_LEFT): x -= 1.0
		if Input.is_key_pressed(KEY_RIGHT): x += 1.0
		if Input.is_key_pressed(KEY_UP): z -= 1.0
		if Input.is_key_pressed(KEY_DOWN): z += 1.0
	var v := Vector3(x, 0.0, z)
	return v.normalized() if v.length() > 1.0 else v


func _read_jump_pressed() -> bool:
	if player_id == 1:
		return Input.is_key_pressed(KEY_SPACE)
	return Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER)


func _read_throw_pressed() -> bool:
	if player_id == 1:
		return Input.is_key_pressed(KEY_E)
	return Input.is_key_pressed(KEY_K) or Input.is_key_pressed(KEY_SLASH)


func _read_melee_pressed() -> bool:
	if player_id == 1:
		return Input.is_key_pressed(KEY_Q)
	return Input.is_key_pressed(KEY_L) or Input.is_key_pressed(KEY_PERIOD)


func try_collect_candy() -> bool:
	if carried_candies >= max_candies:
		return false
	carried_candies += 1
	_update_scale()
	candies_changed.emit(player_id, team, carried_candies)
	return true


func _update_scale() -> void:
	var s := 1.0 + float(carried_candies) * scale_per_candy
	scale = Vector3(s, s, s)


func _throw_candy() -> void:
	if carried_candies <= 0:
		return
	carried_candies -= 1
	_throw_timer = throw_cooldown
	_update_scale()
	candies_changed.emit(player_id, team, carried_candies)

	var start_pos := global_position + Vector3(0.0, 1.45 * scale.y, 0.0) + _facing * 0.7
	var launch_vel := _facing * 15.0 + Vector3(0.0, 7.5, 0.0)

	# Auto-apuntado parabólico hacia la piñata de la escena
	var pinata := get_tree().current_scene.get_node_or_null("Pinata_Objective") as Node3D
	if pinata == null:
		pinata = get_tree().current_scene.get_node_or_null("PinataSystem/PinataTrack/PinataFollower/PinataBody") as Node3D
	if pinata != null:
		var target := pinata.global_position
		var to_target := target - start_pos
		var horiz := Vector3(to_target.x, 0.0, to_target.z)
		var dist := horiz.length()
		var flight_time := clampf(dist / 22.0, 0.42, 1.35)
		var vx := to_target.x / flight_time
		var vz := to_target.z / flight_time
		var vy := (to_target.y + 0.5 * 9.8 * flight_time * flight_time) / flight_time
		launch_vel = Vector3(vx, vy, vz)

	var proj := CandyProjectileScript.new()
	proj.name = "CandyProjectile"
	get_tree().current_scene.add_child(proj)
	proj.setup(team, start_pos, launch_vel, 8.0)


func _perform_melee() -> void:
	_melee_timer = melee_cooldown
	# Pequeña animación visual de embestida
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


func drop_candy(amount: int = 2) -> void:
	var push_dir := -_facing
	take_hit(push_dir * 10.0, amount)


func take_hit(impulse: Vector3, drop_amount: int) -> void:
	if _hazard_invuln > 0.0 and drop_amount <= 0:
		return
	_knockback_vel = impulse
	velocity.y = maxf(velocity.y, 3.8)
	var dropped := mini(carried_candies, drop_amount)
	if dropped > 0:
		carried_candies -= dropped
		_update_scale()
		candies_changed.emit(player_id, team, carried_candies)
		candies_dropped.emit(global_position + Vector3(0.0, 0.6, 0.0), dropped)
