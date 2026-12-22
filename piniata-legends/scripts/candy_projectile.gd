extends RigidBody3D
class_name CandyProjectile

var team: String = "pastorcitos"
var hit_strength: float = 8.0
var _lifetime: float = 4.5
var _consumed: bool = false


## Inicializa el proyectil con equipo, posición inicial, velocidad parabólica, fuerza y física.
func setup(p_team: String, start_pos: Vector3, launch_velocity: Vector3, p_strength: float = 8.0) -> void:
	team = p_team
	hit_strength = p_strength
	global_position = start_pos
	linear_velocity = launch_velocity
	gravity_scale = 1.0
	mass = 0.4
	contact_monitor = true
	max_contacts_reported = 2
	_build_visual()


## Crea el colisionador y el modelo visual del proyectil teñido según el equipo lanzador.
func _build_visual() -> void:
	if get_node_or_null("CollisionShape3D") != null:
		return
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := SphereShape3D.new()
	shape.radius = 0.28
	col.shape = shape
	add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.44
	mesh_inst.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.65, 1.0) if team == "pastorcitos" else Color(1.0, 0.30, 0.25)
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = mat.albedo_color * 0.45
	mesh_inst.material_override = mat
	add_child(mesh_inst)

	# Envoltorios laterales del caramelo (mismo modelo que CandyPickup)
	for side in [-1.0, 1.0]:
		var wrapper := MeshInstance3D.new()
		var prism := CylinderMesh.new()
		prism.top_radius = 0.02
		prism.bottom_radius = 0.20
		prism.height = 0.26
		wrapper.mesh = prism
		wrapper.position = Vector3(side * 0.34, 0.0, 0.0)
		wrapper.rotation_degrees = Vector3(0.0, 0.0, side * 90.0)
		wrapper.material_override = mat
		add_child(wrapper)


## Descuenta el tiempo de vida del proyectil y lo elimina al expirar.
func _process(delta: float) -> void:
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()


## Marca el proyectil como consumido al impactar la piñata para evitar doble conteo y lo libera.
func consume_on_pinata() -> bool:
	if _consumed:
		return false
	_consumed = true
	queue_free()
	return true
