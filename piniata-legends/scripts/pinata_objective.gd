extends Node3D
class_name PinataObjective

## Controlador físico de bamboleo (Spring-Damper) y detección de dulces para la Piñata Gigante.

signal candy_hit(team: String, weight: float)

@export var spring_stiffness: float = 25.0
@export var damping: float = 3.5
@export var max_wobble_rad: float = 0.45

@onready var wobble_pivot: Node3D = $WobblePivot
@onready var candy_catch_area: Area3D = $CandyCatchArea

var wobble_angle: float = 0.0
var wobble_velocity: float = 0.0


## Conecta el área de captura de dulces de la piñata al iniciar la escena.
func _ready() -> void:
	if candy_catch_area and not candy_catch_area.body_entered.is_connected(_on_candy_catch_body_entered):
		candy_catch_area.body_entered.connect(_on_candy_catch_body_entered)


## Simula el resorte amortiguado (spring-damper) que produce el bamboleo físico de la piñata.
func _process(delta: float) -> void:
	# Simulación de resorte (Spring Damper) para el bamboleo físico
	var spring_force: float = -spring_stiffness * wobble_angle
	var damping_force: float = -damping * wobble_velocity
	wobble_velocity += (spring_force + damping_force) * delta
	wobble_angle += wobble_velocity * delta

	if wobble_pivot:
		wobble_pivot.rotation.z = clamp(wobble_angle, -max_wobble_rad, max_wobble_rad)


## Aplica un impulso angular al bamboleo proporcional al peso y dirección del impacto.
func apply_wobble(direction: float, weight: float) -> void:
	wobble_velocity += direction * clamp(weight * 0.25, 0.8, 4.5)


## Detecta proyectiles de dulce entrantes, extrae su equipo/peso y emite la señal candy_hit.
func _on_candy_catch_body_entered(body: Node3D) -> void:
	if not (body is RigidBody3D):
		return

	if body.has_method("consume_on_pinata"):
		if not body.consume_on_pinata():
			return

	var team := "diablitos"
	if "team" in body:
		team = str(body.get("team"))
	elif body.has_meta("team"):
		team = str(body.get_meta("team"))

	var weight := 8.0
	if "hit_strength" in body:
		weight = float(body.get("hit_strength"))
	elif "candy_weight" in body:
		weight = float(body.get("candy_weight"))
	elif body.has_meta("candy_weight"):
		weight = float(body.get_meta("candy_weight"))

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx("pinata_hit")

	candy_hit.emit(team, weight)
	if not body.has_method("consume_on_pinata"):
		body.queue_free()
