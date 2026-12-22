extends CharacterBody3D


@export var SPEED = 2.0

var dulces: int = 0

@export var bases : Array[Base]


## Ejecuta el movimiento físico de la piñata/golem en cada tick de física.
func _physics_process(delta: float) -> void:
	_mueve_golem(delta)
	pass
	

## Aplica gravedad, calcula la base objetivo y ejecuta move_and_slide().
func _mueve_golem(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	selecciona_destino(delta)

	move_and_slide()


## Busca la base con más dulces recolectados y desplaza al golem hacia ella.
func selecciona_destino(delta : float):
	
	var target : Base
	var empate : bool = true
	var dulces : int = 0
	
	for itm in bases:
		if itm.equipo.DulcesRecolectados > dulces:
			dulces = itm.equipo.DulcesRecolectados
			target = itm
	
	if target == null:
		return
		
	for itm in bases:
		if itm.equipo:
			if itm.equipo.DulcesRecolectados == target.equipo.DulcesRecolectados:
				empate = true

	global_position = global_position.move_toward(
		target.global_position,
		SPEED * delta
	)

## Atajos de teclado de prueba para sumar dulces a cada equipo durante el desarrollo.
func _input(event: InputEvent) -> void:

	if event.is_action_pressed("test_equipo_amarillo"):
		for itm in bases:
			if itm.equipo.ColorEquipo == GameSettings.equipos.AMARILLO:
				itm.equipo.DulcesRecolectados += 1
				return

	if event.is_action_pressed("test_equipo_azul"):
		for itm in bases:
			if itm.equipo.ColorEquipo == GameSettings.equipos.AZUL:
				itm.equipo.DulcesRecolectados += 1
				return

	if event.is_action_pressed("test_equipo_blanco"):
		for itm in bases:
			if itm.equipo.ColorEquipo == GameSettings.equipos.BLANCO:
				itm.equipo.DulcesRecolectados += 1
				return

	if event.is_action_pressed("test_equipo_rojo"):
		for itm in bases:
			if itm.equipo.ColorEquipo == GameSettings.equipos.ROJO:
				itm.equipo.DulcesRecolectados += 1
				return

	if event.is_action_pressed("test_equipo_verde"):
		for itm in bases:
			if itm.equipo.ColorEquipo == GameSettings.equipos.VERDE:
				itm.equipo.DulcesRecolectados += 1
				return
