extends Area3D
class_name TreeLeafShaker

## Detecta cuando un jugador choca contra un árbol y suelta partículas de hojas cayendo
## además de aplicar una ligera sacudida visual a la copa.

@export var tree_visual: Node3D
@export var leaf_burst_duration: float = 1.25
@export var cooldown_time: float = 0.75

var _leaf_particles: CPUParticles3D
var _burst_timer: float = 0.0
var _cooldown: float = 0.0
var _base_rot_z: float = 0.0


## Crea el emisor de hojas CPUParticles3D (compatible con Web) y conecta la señal body_entered.
func _ready() -> void:
	if tree_visual != null:
		_base_rot_z = tree_visual.rotation.z
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	_setup_leaf_particles()


## Construye partículas ligeras en forma de pequeños planos de hojas verdes y doradas.
func _setup_leaf_particles() -> void:
	_leaf_particles = CPUParticles3D.new()
	_leaf_particles.name = "FallingLeaves"
	_leaf_particles.position = Vector3(0.0, 2.7, 0.0)
	_leaf_particles.emitting = false
	_leaf_particles.amount = 26
	_leaf_particles.lifetime = 1.65
	_leaf_particles.explosiveness = 0.45
	_leaf_particles.randomness = 0.55
	_leaf_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_leaf_particles.emission_sphere_radius = 1.35
	_leaf_particles.direction = Vector3(0.0, -0.35, 0.0)
	_leaf_particles.spread = 110.0
	_leaf_particles.gravity = Vector3(0.0, -2.4, 0.0)
	_leaf_particles.initial_velocity_min = 0.8
	_leaf_particles.initial_velocity_max = 2.2
	_leaf_particles.angular_velocity_min = -180.0
	_leaf_particles.angular_velocity_max = 180.0
	_leaf_particles.damping_min = 0.6
	_leaf_particles.damping_max = 1.4

	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.14)
	var lmat := StandardMaterial3D.new()
	lmat.vertex_color_use_as_albedo = true
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lmat.roughness = 0.85
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = lmat
	_leaf_particles.mesh = quad

	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.24, 0.64, 0.20, 1.0),
		Color(0.46, 0.72, 0.22, 0.95),
		Color(0.68, 0.58, 0.18, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	_leaf_particles.color_ramp = grad
	add_child(_leaf_particles)


## Actualiza los temporizadores de caída de hojas y cooldown.
func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if _burst_timer > 0.0:
		_burst_timer -= delta
		if _burst_timer <= 0.0 and _leaf_particles != null:
			_leaf_particles.emitting = false


## Activa la caída de hojas y una breve sacudida del árbol cuando un jugador lo golpea.
func _on_body_entered(body: Node3D) -> void:
	if not (body is CharacterBody3D):
		return
	if _cooldown > 0.0:
		return
	_cooldown = cooldown_time
	_burst_timer = leaf_burst_duration
	if _leaf_particles != null:
		_leaf_particles.emitting = true
	if tree_visual != null and is_instance_valid(tree_visual):
		var tw := create_tween()
		tw.tween_property(tree_visual, "rotation:z", _base_rot_z + 0.06, 0.07)
		tw.tween_property(tree_visual, "rotation:z", _base_rot_z - 0.05, 0.08)
		tw.tween_property(tree_visual, "rotation:z", _base_rot_z, 0.09)
