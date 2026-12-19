extends Node3D
class_name dulce


@onready var timer: Timer = $Timer


@export var tamaño_maximo : float = 2
@export var velocidad_crecimiento : float = 0.1
@export var offset : Vector3 = Vector3(0.0,0.0,0.0)
@export var velocidad : float = 100
var direccion :Vector3 = Vector3(1.0,0.0,0.0)

enum Estado {
	SUELO,
	AVENTADO,
	LEVANTADO,
}

var estado_actual : Estado = Estado.SUELO

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	if estado_actual == Estado.AVENTADO:
		position+= direccion*(velocidad*delta)
	
#Cuando un body de tipo player colisiona con un dulce y lo levanta
func agarrado(_body):
	if _body is Player:
		estado_actual = Estado.LEVANTADO
		timer.start()
		global_position = _body.global_position + offset
		call_deferred("reparent",_body)
		
		
#Para cuando le pegan al jugador y suelta el dulce
func soltado():	
	var parent = get_tree().current_scene
	estado_actual = Estado.SUELO
	global_position = global_position*1.25
	call_deferred("reparent",parent)
#Para lanzar el caramelo
func  arrojado(_direccion:Vector3):
	var parent = get_tree().current_scene
	estado_actual = Estado.AVENTADO
	direccion = _direccion
	call_deferred("reparent",parent)
	pass

#timer que hace crecer el dulce hasta el tamaño maximo 
func _on_timer_timeout() -> void:
	if estado_actual == Estado.LEVANTADO:
		if scale.x >= tamaño_maximo:
			return
		scale+= Vector3(velocidad_crecimiento,velocidad_crecimiento,velocidad_crecimiento)
		timer.start()

func _on_area_3d_body_entered(body: Node3D) -> void:
	
	if estado_actual == Estado.SUELO:
		agarrado(body)
		
		
