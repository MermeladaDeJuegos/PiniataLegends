extends Node
#GameInput


var joypads := Input.get_connected_joypads()
var IsLocalMultiplayer : bool = false
@export var player_id : int = 0
@export var deadzone: float = 0.2


func _ready():
	Input.joy_connection_changed.connect(_on_joy_connection_changed)

func _on_joy_connection_changed(device: int, connected: bool):
	if connected:
		print("Gamepad conectado, ID: ", device)
	else:
		print("Gamepad desconectado, ID: ", device)
		
## Lee la entrada direccional cruda del jugador (WASD para J1 o Flechas para J2).
func _read_raw_move_input(_player_id : int) -> Vector2:
	var x := 0.0
	var y := 0.0
	
	if joypads.size() > 0:
		
		# --- Leer joystick izquierdo ---
		x = Input.get_joy_axis(_player_id, JOY_AXIS_LEFT_X)
		y = Input.get_joy_axis(_player_id, JOY_AXIS_LEFT_Y)

		# Aplicar zona muerta
		if abs(x) < deadzone:
			x = 0.0
		if abs(y) < deadzone:
			y = 0.0
			
	else:
		#var input_dir := Vector2(input_x, input_y)
		if _player_id == 0:
			if Input.is_key_pressed(KEY_A): x -= 1.0
			if Input.is_key_pressed(KEY_D): x += 1.0
			if Input.is_key_pressed(KEY_W): y -= 1.0
			if Input.is_key_pressed(KEY_S): y += 1.0
		else:
			if IsLocalMultiplayer:
				if _player_id > 0:
					if Input.is_key_pressed(KEY_LEFT): x -= 1.0
					if Input.is_key_pressed(KEY_RIGHT): x += 1.0
					if Input.is_key_pressed(KEY_UP): y -= 1.0
					if Input.is_key_pressed(KEY_DOWN): y += 1.0
		
	var v := Vector2(x, y)
	
		
	if v.length() > 1.0: 
		v = v.normalized() 
	
	return v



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
func _read_jump_pressed(_player_id : int) -> bool:
	if joypads.size() > 0:
		# --- Salto (botón A del gamepad) ---
		return Input.is_joy_button_pressed(_player_id, JOY_BUTTON_A)

	if _player_id == 0:
		return Input.is_key_pressed(KEY_SPACE)
		
	return Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER)


## Devuelve true si el botón de correr (sprint) del jugador está presionado.
func _read_sprint_pressed(_player_id : int) -> bool:
	if _player_id == 0:
		return Input.is_key_pressed(KEY_SHIFT)
	return Input.is_key_pressed(KEY_N)


## Devuelve true si el botón de agacharse del jugador está presionado.
func _read_crouch_pressed(_player_id : int) -> bool:
	if _player_id == 0:
		return Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL)
	return Input.is_key_pressed(KEY_M)


## Devuelve true si el botón de bloqueo con bastón/trinche está presionado.
func _read_block_pressed(_player_id : int) -> bool:
	if _player_id == 0:
		return Input.is_key_pressed(KEY_F)
	return Input.is_key_pressed(KEY_COMMA)


## Devuelve true si el botón de lanzar dulce está presionado.
func _read_throw_pressed(_player_id : int) -> bool:
	if _player_id == 0:
		return Input.is_key_pressed(KEY_E)
	return Input.is_key_pressed(KEY_K) or Input.is_key_pressed(KEY_SLASH)


## Devuelve true si el botón de ataque cuerpo a cuerpo está presionado.
func _read_melee_pressed(_player_id : int) -> bool:
	if player_id == 0:
		return Input.is_key_pressed(KEY_Q)
	return Input.is_key_pressed(KEY_L) or Input.is_key_pressed(KEY_PERIOD)
