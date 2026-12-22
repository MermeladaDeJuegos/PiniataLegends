extends AnimatableBody3D
class_name PatrolObstacle

## Obstáculo dinámico que patrulla en los corredores de flanqueo.
## Si un jugador choca con su Area3D de impacto, lo empuja y le hace soltar dulces.

signal player_hit(player: Node3D)

@export var patrol_offset: Vector3 = Vector3(0.0, 0.0, 6.0)
@export var patrol_speed: float = 1.6
@export var spin_speed: float = 2.0
@export var knockback_strength: float = 4.6
@export var hit_cooldown: float = 0.85

var _origin: Vector3
var _time: float = 0.0
var _recent_hits: Dictionary = {}


## Guarda la posición inicial de patrulla, añade el obstáculo al grupo "hazards" y conecta el Area3D de peligro.
func _ready() -> void:
	add_to_group("hazards")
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
	for key in _recent_hits.keys():
		_recent_hits[key] = float(_recent_hits[key]) - delta
		if float(_recent_hits[key]) <= 0.0:
			_recent_hits.erase(key)


## Empuja moderadamente al jugador que toca el área de peligro y le hace soltar dulces sin lanzarlo volando.
func _on_hazard_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		var bid := body.get_instance_id()
		if _recent_hits.has(bid):
			return
		_recent_hits[bid] = hit_cooldown
		player_hit.emit(body)
		if body.has_method("take_hit"):
			var push_dir := (body.global_position - global_position)
			push_dir.y = 0.0
			if push_dir.length() < 0.01:
				push_dir = Vector3.FORWARD
			var strength := knockback_strength if knockback_strength > 0.1 else 4.6
			body.take_hit(push_dir.normalized() * strength, 1, true)
		elif body.has_method("drop_candy"):
			body.drop_candy(1)
