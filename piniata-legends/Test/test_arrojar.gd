extends Node3D

@export var min_force: float = 5.0
@export var max_force: float = 20.0
@export var max_charge_time: float = 2.0
@export var launch_angle: float = 45.0  # grados
@export var ball_scene: PackedScene    # opcional, si instancias la pelota

@onready var ball: RigidBody3D = $Ball
@onready var target: MeshInstance3D = $Target
@onready var trajectory_line: MeshInstance3D = $TrajectoryLine
@onready var launch_button: Button = $UI/LaunchButton

var charging: bool = false
var charge_time: float = 0.0
var ball_start_pos: Vector3

var gravity : float = 9.8
var force : float 



func _ready() -> void:
	ball_start_pos = ball.global_position
	# Congelamos la pelota inicialmente
	ball.freeze = true
	# Configurar línea de trayectoria
	trajectory_line.top_level = true
	# Conectar señales del botón
	launch_button.button_down.connect(_on_button_down)
	launch_button.button_up.connect(_on_button_up)

func _process(delta: float) -> void:
	if charging:
		charge_time = min(charge_time + delta, max_charge_time)
		_update_trajectory()
		
	if ball.position.y < -3:
		get_tree().reload_current_scene()

func _on_button_down() -> void:
	charging = true
	charge_time = 0.0

func _on_button_up() -> void:
	charging = false
	trajectory_line.visible = false
	_launch_ball()

func _get_launch_velocity() -> Vector3:
	# Fuerza según tiempo de carga
	var t := charge_time / max_charge_time
	force = lerp(min_force, max_force, t)
	
	# Dirección: hacia el objetivo en el plano XZ, con ángulo en Y
	var direction_to_target := target.global_position - ball_start_pos
	direction_to_target.y = 0
	direction_to_target = direction_to_target.normalized()
	
	var angle_rad := deg_to_rad(launch_angle)
	var horizontal := direction_to_target * cos(angle_rad)
	var vertical := Vector3.UP * sin(angle_rad)
	
	return (horizontal + vertical).normalized() * force

func _launch_ball() -> void:
	ball.freeze = false
	ball.linear_velocity = _get_launch_velocity()
	ball.angular_velocity = Vector3.ZERO
	ball.duenio = null

func _update_trajectory() -> void:
	trajectory_line.visible = true
	var velocity := _get_launch_velocity()
	_draw_trajectory(ball_start_pos, velocity)

func _draw_trajectory(start_pos: Vector3, velocity: Vector3) -> void:
	# Simular puntos de la parábola usando gravedad
	var points: PackedVector3Array = []
	var steps := 40
	var dt := 0.08
	var pos := start_pos
	var vel := velocity
	#gravity = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	
	for i in steps:
		points.append(pos)
		vel.y -= gravity * dt
		pos += vel * dt
		if pos.y < 0.0:
			break
	
	# Crear malla de tubo o línea usando ImmediateMesh
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for p in points:
		mesh.surface_add_vertex(p)
	mesh.surface_end()
	trajectory_line.mesh = mesh
