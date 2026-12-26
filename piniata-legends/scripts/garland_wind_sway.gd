extends Node3D
class_name GarlandWindSway

## Aplica un suave balanceo por el viento a las guirnaldas de papel picado y banderines,
## pivotando alrededor de la cuerda superior que los sostiene.

@export var sway_angle_deg: float = 7.5
@export var sway_speed: float = 2.1
@export var phase_offset: float = 0.0

var _time: float = 0.0


## Inicializa la fase aleatoria para que cada guirnalda se meza de forma natural.
func _ready() -> void:
	_time = phase_offset


## Oscila suavemente la guirnalda alrededor de su eje local X (a lo largo de la cuerda).
func _process(delta: float) -> void:
	_time += delta * sway_speed
	var gust := sin(_time) * 0.72 + sin(_time * 2.3 + 1.1) * 0.28
	rotation.x = deg_to_rad(sway_angle_deg * gust)
