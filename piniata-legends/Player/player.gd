extends CharacterBody3D
class_name Player

## Velocidad de movimiento
@export var speed: float = 5.0
## Velocidad de rotación (radianes/segundo)
@export var rotation_speed: float = 8.0
## Gravedad
@export var gravity: float = 9.8
## Fuerza de salto
@export var jump_velocity: float = 4.5
## Zona muerta del stick analógico
@export var deadzone: float = 0.2
## ¿Rotar el personaje hacia la dirección de movimiento?
@export var rotate_to_movement: bool = true

#@onready var camera_pivot: Node3D = $CameraPivot  # Opcional: si tienes una cámara hija

@export var base: Base

## Lee el stick analógico del gamepad, aplica gravedad/salto y mueve al jugador en el plano horizontal.
@onready var resortera: Resortera = $Resortera




func _physics_process(delta: float) -> void:
	
	# --- Gravedad ---
	if not is_on_floor():
		velocity.y -= gravity * delta

	# --- Salto (botón A del gamepad) ---
	if Input.is_joy_button_pressed(0, JOY_BUTTON_A) and is_on_floor():
		velocity.y = jump_velocity

	# --- Leer joystick izquierdo ---
	var input_x := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var input_y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)

	# Aplicar zona muerta
	if abs(input_x) < deadzone:
		input_x = 0.0
	if abs(input_y) < deadzone:
		input_y = 0.0

	var input_dir := Vector2(input_x, input_y)

	# Limitar magnitud a 1 (evita velocidad diagonal aumentada)
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()

	# --- Calcular dirección en el mundo ---
	var direction := Vector3(input_dir.x, 0.0, input_dir.y)

	if direction != Vector3.ZERO:
		direction = direction.normalized()

		# Aplicar velocidad
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed

		# Rotar el personaje hacia la dirección de movimiento
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta)
	else:
		# Frenado suave
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()
	
	
	
	
	
#	# --- Gravedad ---
#	if not is_on_floor():
#		velocity.y -= gravity * delta
#
#	# --- Salto (botón A / Cruz en gamepad, o Espacio) ---
#	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
#		velocity.y = jump_velocity
#
#	# --- Leer input del gamepad ---
#	var input_dir := _get_gamepad_input()
#
#	# --- Calcular dirección relativa a la cámara ---
#	var direction := Vector3.ZERO
#	if input_dir != Vector2.ZERO:
#		# Dirección en espacio local del personaje (o cámara si la hay)
#		direction = Vector3(input_dir.x, 0.0, input_dir.y).normalized()
#		direction = direction.rotated(Vector3.UP, rotation.y)
#
#	# --- Aplicar velocidad horizontal ---
#	if direction != Vector3.ZERO:
#		velocity.x = direction.x * speed
#		velocity.z = direction.z * speed
#		
#		# Rotar el personaje hacia la dirección de movimiento
#		if rotate_to_movement:
#			var target_angle := atan2(direction.x, direction.z)
#			rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta)
#	else:
#		# Fricción / frenado
#		velocity.x = move_toward(velocity.x, 0, speed)
#		velocity.z = move_toward(velocity.z, 0, speed)
#
#	move_and_slide()
#
#
### Lee input del gamepad (sticks + cruceta) y teclado
### Devuelve un Vector2 (x = horizontal, y = vertical) normalizado
#func _get_gamepad_input() -> Vector2:
#	var input := Vector2.ZERO
#
#	# --- Stick izquierdo (axes 0 y 1) ---
#	var stick_x := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
#	var stick_y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
#
#	# Aplicar zona muerta
#	if abs(stick_x) < deadzone:
#		stick_x = 0.0
#	if abs(stick_y) < deadzone:
#		stick_y = 0.0
#
#	input.x += stick_x
#	input.y += stick_y
#
#	# --- Cruceta (D-Pad) ---
#	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
#		input.x -= 1.0
#	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
#		input.x += 1.0
#	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP):
#		input.y -= 1.0
#	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN):
#		input.y += 1.0
#
#	# --- Teclado (opcional, usando ui_*) ---
#	input.x += Input.get_axis("ui_left", "ui_right")
#	input.y += Input.get_axis("ui_up", "ui_down")
#
#	# Limitar magnitud a 1 (evita velocidad diagonal aumentada)
#	if input.length() > 1.0:
#		input = input.normalized()
#
#	return input
