extends Area3D
class_name CandyPickup

@export var bob_amplitude: float = 0.16
@export var bob_speed: float = 3.2
@export var spin_speed: float = 2.2
@export var pickup_delay: float = 0.0

var _base_y: float = 0.5
var _elapsed: float = 0.0
var _spawn_index: int = -1

signal collected(spawn_index: int)


## Registra la altura base, añade el dulce al grupo "candies", conecta la colisión y genera la malla visual.
func _ready() -> void:
	add_to_group("candies")
	_base_y = position.y
	body_entered.connect(_on_body_entered)
	_build_visual()


## Configura el índice del punto de spawn, el retraso de recogida y el color del caramelo.
func configure_spawn(spawn_index: int, delay: float = 0.0, tint: Color = Color(1.0, 0.35, 0.65)) -> void:
	_spawn_index = spawn_index
	pickup_delay = delay
	set_meta("candy_tint", tint)


## Construye la colisión esférica y los meshes procedurales del caramelo con sus envoltorios.
func _build_visual() -> void:
	if get_node_or_null("Visual") != null:
		return
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := SphereShape3D.new()
	shape.radius = 0.65
	col.shape = shape
	add_child(col)

	var visual := Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	var palette := [
		Color(1.0, 0.35, 0.65),
		Color(0.28, 0.88, 0.45),
		Color(1.0, 0.78, 0.18),
		Color(0.25, 0.78, 1.0),
		Color(0.98, 0.52, 0.18),
	]
	var tint: Color = get_meta("candy_tint", palette[randi() % palette.size()])

	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = tint * 0.25

	var body := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.42
	body.mesh = sphere
	body.material_override = mat
	visual.add_child(body)

	# Envoltorios laterales del caramelo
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
		visual.add_child(wrapper)


## Anima la flotación vertical y rotación continua del caramelo y descuenta el delay inicial.
func _process(delta: float) -> void:
	_elapsed += delta
	if pickup_delay > 0.0:
		pickup_delay = maxf(0.0, pickup_delay - delta)
	var visual := get_node_or_null("Visual") as Node3D
	if visual != null:
		visual.position.y = sin(_elapsed * bob_speed) * bob_amplitude
		visual.rotation.y += spin_speed * delta


## Entrega el dulce al jugador que entra en el área, emite collected y libera el nodo.
func _on_body_entered(body: Node3D) -> void:
	if pickup_delay > 0.0:
		return
	if body.has_method("try_collect_candy"):
		if body.try_collect_candy():
			collected.emit(_spawn_index)
			queue_free()
