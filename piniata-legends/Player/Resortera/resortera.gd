extends Node3D
class_name Resortera

@export var min_force: float = 5.0
@export var max_force: float = 20.0
@export var max_charge_time: float = 2.0
@export var launch_angle: float = 45.0  # grados
@export var ball_scene: PackedScene    # opcional, si instancias la pelota
@export var max_dulces : int = 3

const ball_instance = preload("res://Dulces/dulce.tscn")
@onready var target: Node3D = $Target

@onready var trajectory_line: TrajectoryLine = $TrajectoryLine
@onready var test_label: Label = $Control/TestLabel

var got_dulce : bool = false

var dulces : Array[DulceRecolecta]

var dulce_recolecta : DulceRecolecta :
	set(_dulce_recolecta):
		if dulces.size() < max_dulces:
			dulce_recolecta = _dulce_recolecta
			got_dulce = true
			dulce_recolecta.global_position = global_position
			dulce_recolecta.call_deferred("reparent",self)
			dulces.append(dulce_recolecta)

#@onready var target: MeshInstance3D = $Target
#@onready var launch_button: Button = $UI/LaunchButton

var charging: bool = false
var charge_time: float = 0.0
var ball_start_pos: Vector3

var gravity : float = 9.8
var force : float 


const diana = preload("res://Player/Resortera/diana.tscn")
var blanco



func _ready() -> void:
	
	blanco = diana.instantiate()
	add_child(blanco)
	blanco.global_position = global_position
	blanco.global_position.y = 2
	
	trajectory_line.punto_de_partida = self
	trajectory_line.punto_de_llegada = target
	# Configurar línea de trayectoria
	#trajectory_line.top_level = true
	# Conectar señales del botón
	#launch_button.button_down.connect(_on_button_down)
	#launch_button.button_up.connect(_on_button_up)
	
func _carga_resortera(_dulce_recolecta : DulceRecolecta):
	dulce_recolecta=_dulce_recolecta
	
	
func _carga_ball():
	var ball = ball_instance.instantiate()
	ball.reparent(get_tree().get_first_node_in_group("Nivel"))
	ball.global_position = global_position
	if ball:
		ball_start_pos = ball.global_position
		# Congelamos la pelota inicialmente
		ball.freeze = true

func _unhandled_input(event: InputEvent) -> void:
	
	#if dulces.size() == 0 or !got_dulce:
	#	return
	#	
	#if event.is_action_pressed("charge"):
	#	_on_button_down()
	#	
	#if event.is_action_released("charge"):
	#	_on_button_up()
	#
	pass

func _process(delta: float) -> void:
	if charging:
		ball_start_pos = global_position
		charge_time = min(charge_time + delta, max_charge_time)
		_update_trajectory()
	else:
		target.global_position = global_position
		target.global_position.y = 1
	
	#trajectory_line.punto_de_partida = global_position
	test_label.text = "F: " + str(force) + " P: " + str(target.global_position)
	
	

func _on_button_down() -> void:
	charging = true
	charge_time = 0.0
	target.global_position = global_position
	target.global_position.y = 2

func _on_button_up() -> void:
	charging = false
	trajectory_line.visible = false
	target.global_position = global_position
	target.global_position.y = 1
	blanco.global_position = global_position
	blanco.global_position.y = 2
	_launch_ball()

func _get_launch_velocity() -> Vector3:
	# Fuerza según tiempo de carga
	var t := charge_time / max_charge_time
	force = lerp(min_force, max_force, t)
	
	#var direction_to_target : Vector3 = get_parent().global_position + get_parent().global_transform.basis.z * force
	var direction_to_target : Vector3 = (global_position + Vector3.FORWARD) * force
	direction_to_target.y = 0
	direction_to_target = direction_to_target.normalized()
	
	var angle_rad := deg_to_rad(launch_angle)
	#var horizontal := direction_to_target * cos(angle_rad)
	var horizontal := direction_to_target #direction_to_target * cos(global_position.angle_to(direction_to_target)) # direction_to_target * cos(global_rotation.y)
	var vertical := Vector3.UP * sin(angle_rad)
	
	target.global_position = global_position - direction_to_target
	target.global_position.y = 2
	
	trajectory_line.punto_de_partida = self
	trajectory_line.punto_de_llegada = target
	trajectory_line.velocidad_inicial = force
	
	#velocity = global_position + Vector3.FORWARD * 10
	return (horizontal + vertical).normalized() * force
	#return direction_to_target * force
	#return global_position + Vector3.FORWARD * force

func _launch_ball() -> void:
	var ball = ball_instance.instantiate()
	var nivel = get_tree().get_first_node_in_group("Nivel")
	nivel.add_child(ball)
	ball.global_position = global_position

	ball.linear_velocity = _get_launch_velocity()
	#ball.linear_velocity = trajectory_line.velocidad_inicial
	ball.angular_velocity = Vector3.ZERO
	var dulce = dulces.pop_back()
	if dulce:
		dulce.call_deferred("queue_free")
	

func _update_trajectory() -> void:
	trajectory_line.visible = true
	var velocity := _get_launch_velocity()
	
	#_draw_trajectory(target.global_position, velocity)
	#_draw_trajectory(ball_start_pos, velocity)

func _draw_trajectory(start_pos: Vector3, velocity: Vector3) -> void:
	# Simular puntos de la parábola usando gravedad
	var points: PackedVector3Array = []
	var steps := 40
	var dt := 0.08
	var pos := start_pos
	var vel := velocity
	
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


func _on_trajectory_line_fire(force: float) -> void:
	var ball = ball_instance.instantiate()
	var nivel = get_tree().get_first_node_in_group("Nivel")
	nivel.add_child(ball)
	ball.global_position = global_position
	var nV = Vector3(trajectory_line.punto_de_llegada.global_position.x,trajectory_line.punto_de_llegada.global_position.y + 2,trajectory_line.punto_de_llegada.global_position.z)
	
	ball.apply_central_impulse(nV)

	#ball.linear_velocity = trajectory_line.punto_b
	##ball.linear_velocity = trajectory_line.velocidad_inicial
	#ball.angular_velocity = Vector3.ZERO
	var dulce = dulces.pop_back()
	if dulce:
		dulce.call_deferred("queue_free")
	pass # Replace with function body.
