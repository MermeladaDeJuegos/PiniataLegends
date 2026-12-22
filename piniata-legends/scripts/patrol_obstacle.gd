extends AnimatableBody3D
class_name PatrolObstacle

## Obstáculo dinámico que patrulla en los corredores de flanqueo.
## Si un jugador choca con su Area3D de impacto, lo empuja y le hace soltar dulces.

signal player_hit(player: Node3D)

@export var patrol_offset: Vector3 = Vector3(0.0, 0.0, 6.0)
@export var patrol_speed: float = 1.6
@export var spin_speed: float = 2.0

var _origin: Vector3
var _time: float = 0.0


## Guarda la posición inicial de patrulla y conecta el Area3D de peligro.
func _ready() -> void:
	_origin = position
	var hazard_area := get_node_or_null("HazardArea") as Area3D
	if hazard_area and not hazard_area.body_entered.is_connected(_on_hazard_body_entered):
		hazard_area.body_entered.connect(_on_hazard_body_entered)


## Desplaza el obstáculo en vaivén sinusoidal entre su origen y patrol_offset mientras gira sobre Y.
func _physics_process(delta: float) -> void:
	_time += delta * patrol_speed
	var t := (sin(_time) + 1.0) * 0.5
	position = _origin.lerp(_origin + patrol_offset, t)
	rotation.y += spin_speed * delta


## Empuja al jugador que toca el área de peligro y le hace soltar dulces.
func _on_hazard_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		player_hit.emit(body)
		if body.has_method("take_hit"):
			var push_dir := (body.global_position - global_position)
			push_dir.y = 0.0
			if push_dir.length() < 0.01:
				push_dir = Vector3.FORWARD
			body.take_hit(push_dir.normalized() * 11.0, 2)
		elif body.has_method("drop_candy"):
			body.drop_candy()
