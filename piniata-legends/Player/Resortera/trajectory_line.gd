extends Node3D
class_name TrajectoryLine

@export var punto_de_partida : Node3D : 
	set(_punto_de_partida):
		punto_de_partida = _punto_de_partida
		if punto_de_partida.is_inside_tree():
			punto_a = punto_de_partida.global_position
		
@export var punto_de_llegada : Node3D : 
	set(_punto_de_llegada):
		punto_de_llegada = _punto_de_llegada
		if punto_de_llegada.is_inside_tree():
			punto_b = punto_de_llegada.global_position
		
@export var punto_a: Vector3 = Vector3(0, 1, 0)
@export var punto_b: Vector3 = Vector3(10, 2, 5)
@export var altura_arco: float = 4.0
@export var segmentos: int = 60
@export var color_arco: Color = Color(1, 0.8, 0.2)
@export var grosor: float = 0.08

@export var velocidad_inicial: float = 12.0
var velocidad_inicial_v3: Vector3
@export var gravedad: float = 9.8

var charging: bool = false
var charge_time: float = 0.0
var force : float = 0.0
@export var min_force: float = 5.0
@export var max_force: float = 20.0
@export var max_charge_time: float = 2.0
var pitch : float = -45 * PI / 180
@export var launch_angle: float = -45.0 : # grados 
	set(_launch_angle):
		launch_angle = _launch_angle
		pitch = launch_angle * PI / 180


#var malla_arco: MeshInstance3D
#var immediate_mesh: ImmediateMesh
#var material: StandardMaterial3D
@onready var arco: MeshInstance3D = $Arco

signal fire(_velocidad_inicial)

func _ready() -> void:
	punto_a = punto_de_partida.global_position
	punto_b = punto_de_llegada.global_position
	## Creamos el MeshInstance3D con ImmediateMesh
	#malla_arco = MeshInstance3D.new()
	#immediate_mesh = ImmediateMesh.new()
	#malla_arco.mesh = immediate_mesh
	#add_child(malla_arco)
	#
	## Material emisivo para que se vea bien
	#material = StandardMaterial3D.new()
	#material.albedo_color = color_arco
	#material.emission_enabled = true
	#material.emission = color_arco
	#material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	#material.no_depth_test = true
	#malla_arco.material_override = material
	#malla_arco.material_override = material
	#
 #   
	#malla_arco.cast_shadow = false  # la línea de trayectoria no proyecta sombra
	#
	# Marcadores visuales de A y B
	_crear_marcador(punto_a, Color.RED)
	_crear_marcador(punto_b, Color.GREEN)
	



func _unhandled_input(event: InputEvent) -> void:
	
	#if dulces.size() == 0 or !got_dulce:
	#	return
		
	if event.is_action_pressed("charge"):
		_on_button_down()
		
	if event.is_action_released("charge"):
		_on_button_up()
	
	pass

func _process(_delta: float) -> void:
	punto_a = punto_de_partida.global_position
	if charging:
		charge_time = min(charge_time + _delta, max_charge_time)
		var t := charge_time / max_charge_time
		force = lerp(min_force, max_force, t)
	

		var yaw = get_parent().get_parent().global_rotation.y + PI
		var origen = punto_de_partida.global_position
		var _basis = Basis.from_euler(Vector3(pitch, yaw, 0.0))
	
		# Dirección de lanzamiento (ten en cuenta la convención de ejes de Godot, -Z es hacia adelante)
		var direccion : Vector3 = _basis.z
		velocidad_inicial_v3 = direccion * force
	
		# Gravedad del proyecto
		#var gravedad := Vector3(0, -9.8, 0)
	
		# Calcular el tiempo de vuelo real (hasta que y regrese al nivel de origen)
		var tiempo_vuelo = _calcular_tiempo_vuelo(origen, velocidad_inicial_v3, gravedad)
	
		# Dibujar la trayectoria
		punto_de_llegada.global_position = arco.draw_trajectory_arc(origen, velocidad_inicial_v3,Vector3(0, -gravedad, 0) , 40, tiempo_vuelo)
	else:
		# Limpiar la trayectoria al soltar
		arco.immediate_mesh.clear_surfaces()
	
	#trajectory_line.punto_de_partida = global_position
	get_parent().test_label.text = "F: " + str(force) + " A:" + str(get_parent().get_parent().global_rotation.y) + " \nP: " + str(punto_de_partida.global_position) + " LL: " + str(punto_de_llegada.global_position)
	
func _calcular_tiempo_vuelo(origen: Vector3, v0: Vector3, gravedad_y: float) -> float:
	# Resolver origen.y + v0.y * t + 0.5 * gravedad_y * t² = 0
	var a := 0.5 * gravedad_y
	var b := v0.y
	var c := origen.y
	var disc := b * b - 4.0 * a * c
	if disc < 0.0:
		return 1.0
	var t1 := (-b + sqrt(disc)) / (2.0 * a)
	var t2 := (-b - sqrt(disc)) / (2.0 * a)
	return max(t1, t2)

#func draw_trajectory_arc(origen: Vector3, velocidad_inicial: Vector3, gravedad: Vector3, pasos: int = 40, tiempo_total: float = 1.5):
#	immediate_mesh.clear_surfaces()
#	
#	# Si quieres que la línea se dibuje en coordenadas locales, resta la posición global del nodo
#	# Aquí se asume que el nodo MeshInstance3D está en el origen (posición 0,0,0) o que los vértices usan coordenadas globales
#	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
#	
#	for i in range(pasos + 1):
#		var t := tiempo_total * float(i) / float(pasos)
#		var pos := origen + velocidad_inicial * t + 0.5 * gravedad * t * t
#		immediate_mesh.surface_add_vertex(pos)
#	
#	immediate_mesh.surface_end()
	
func _on_button_down() -> void:
	charging = true
	charge_time = 0.0
	punto_a = punto_de_partida.global_position
	punto_de_llegada.global_position = punto_a
	punto_b = punto_de_llegada.global_position

func _on_button_up() -> void:
	charging = false
	#force = 0
	fire.emit(velocidad_inicial_v3)

#func dibujar_arco() -> void:
#	immediate_mesh.clear_surfaces()
#	if segmentos < 1:
#		return
#	
#	# Punto de control para la Bézier cuadrática 3D
#	# Se eleva en Y por encima del punto medio
#	var medio := (punto_a + punto_b) * 0.5
#	var control := Vector3(medio.x, max(punto_a.y, punto_b.y) + altura_arco, medio.z)
#	
#	immediate_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, material)
#	
#	for i in range(segmentos + 1):
#		var t := float(i) / float(segmentos)
#		var p := _bezier_cuadratica(punto_a, control, punto_b, t)
#		
#		# Tangente aproximada para orientar el "tubo"
#		var t_siguiente : float = min(t + 0.01, 1.0)
#		var t_anterior : float = max(t - 0.01, 0.0)
#		var p_ant := _bezier_cuadratica(punto_a, control, punto_b, t_anterior)
#		var p_sig := _bezier_cuadratica(punto_a, control, punto_b, t_siguiente)
#		var tangente := (p_sig - p_ant).normalized()
#		if tangente == Vector3.ZERO:
#			tangente = Vector3.FORWARD
#		
#		# Construimos un "quad" cruzado (2 triángulos por segmento)
#		# con dos vértices laterales para dar grosor visual
#		var lateral := tangente.cross(Vector3.UP).normalized() * grosor
#		if lateral == Vector3.ZERO:
#			lateral = Vector3.RIGHT * grosor
#		
#		var v1 := p - lateral
#		var v2 := p + lateral
#		
#		# Añadimos los dos vértices del segmento (tira de triángulos)
#		immediate_mesh.surface_set_color(color_arco)
#		immediate_mesh.surface_add_vertex(v1)
#		immediate_mesh.surface_set_color(color_arco)
#		immediate_mesh.surface_add_vertex(v2)
#	
#	immediate_mesh.surface_end()
#
#func dibujar_arco_fisico() -> void:
#	immediate_mesh.clear_surfaces()
#	immediate_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, material)
#	
#	# Resolvemos el ángulo de disparo para alcanzar punto_b con velocidad dada
#	var dir : Vector3 = punto_a.direction_to(punto_b)  #punto_b - punto_a
#	var d :float = punto_a.distance_to(punto_b)  #Vector2(dir.x, dir.z).length()
#	var h := dir.y
#	var v2 := velocidad_inicial * velocidad_inicial
#	var g := gravedad
#	
#	var disc := v2 * v2 - g * (g * d * d + 2.0 * h * v2)
#	if disc < 0.0:
#		push_warning("El objetivo está fuera de alcance con esa velocidad")
#		immediate_mesh.surface_end()
#		return
#	
#	# Ángulo de disparo (solución más alta / parabólica)
#	var angulo := atan2(v2 - sqrt(disc), g * d)
#	var v_horiz := Vector2(dir.x, dir.z).normalized() * velocidad_inicial * cos(angulo)
#	var v0 := Vector3(v_horiz.x, velocidad_inicial * sin(angulo), v_horiz.y)
#	
#	# Tiempo total de vuelo
#	var t_total : float = d / max(Vector2(v_horiz.x, v_horiz.y).length(), 0.001)
#	
#	var anterior := punto_a
#	for i in range(segmentos + 1):
#		var t := float(i) / float(segmentos) * t_total
#		var p := punto_a + v0 * t + Vector3(0, -0.5 * g * t * t, 0)
#		
#		var tangente := (p - anterior).normalized()
#		var lateral := tangente.cross(Vector3.UP).normalized() * grosor
#		if lateral == Vector3.ZERO:
#			lateral = Vector3.RIGHT * grosor
#		
#		immediate_mesh.surface_set_color(color_arco)
#		immediate_mesh.surface_add_vertex(p - lateral)
#		immediate_mesh.surface_set_color(color_arco)
#		immediate_mesh.surface_add_vertex(p + lateral)
#		
#		anterior = p
#	
#	immediate_mesh.surface_end()
#
#func _bezier_cuadratica(p0: Vector3, p1: Vector3, p2: Vector3, t: float) -> Vector3:
#	var u := 1.0 - t
#	return u * u * p0 + 2.0 * u * t * p1 + t * t * p2
#
func _crear_marcador(pos: Vector3, color: Color) -> void:
	var esfera := MeshInstance3D.new()
	var malla := SphereMesh.new()
	malla.radius = 0.15
	malla.height = 0.3
	esfera.mesh = malla
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	esfera.material_override = mat
	
	esfera.position = pos
	add_child(esfera)
#
#func _draw_trajectory(start_pos: Vector3, velocity: Vector3) -> void:
#	arco.global_position = start_pos
#	# Simular puntos de la parábola usando gravedad
#	var points: PackedVector3Array = []
#	var steps := 40
#	var dt := 0.08
#	var pos := start_pos
#	var vel := velocity
#	
#	for i in steps:
#		points.append(pos)
#		vel.y -= gravedad * dt
#		pos += vel * dt
#		if pos.y < 0.0:
#			break
#	
#	# Crear malla de tubo o línea usando ImmediateMesh
#	var mesh := ImmediateMesh.new()
#	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
#	for p in points:
#		mesh.surface_add_vertex(p)
#	mesh.surface_end()
#	arco.mesh = mesh
