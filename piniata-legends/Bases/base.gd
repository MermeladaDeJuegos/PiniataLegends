@tool
extends Node3D
class_name Base

var equipo : Equipo = Equipo.new()
@onready var place_holder: MeshInstance3D = $PlaceHolder
@onready var info_label: Label3D = $InfoLabel

@export var Equipo_Seleccionado : GameSettings.equipos :
	set(_Equipo_Seleccionado):
		Equipo_Seleccionado = _Equipo_Seleccionado
		if equipo is Equipo:
			equipo.ColorEquipo = Equipo_Seleccionado
			if place_holder:
				_cambia_equipo()
		
	
## Inicializa el equipo asociado a esta base, conecta su señal de cambios y muestra el texto inicial.
func _ready() -> void:
	if equipo is Equipo:
		equipo.ColorEquipo = Equipo_Seleccionado
		self.add_child(equipo)
		equipo.cambia_info.connect(muestra_info)
		muestra_info(equipo)
	pass
	
## Actualiza en cada frame la etiqueta 3D con la información actual del equipo.
func _process(_delta: float) -> void:
		muestra_info(equipo)
	

## Duplica o crea el material del placeholder y aplica el color del equipo seleccionado.
func _cambia_equipo():
		## CAMBIO DE ESTILO SEGÚN EQUIPO SELECCIONADO

	#var mat := place_holder.material_override as StandardMaterial3D
	var mat := place_holder.get_surface_override_material(0)
	
	if mat == null:
		mat = place_holder.get_active_material(0)
		if mat == null:
			mat = StandardMaterial3D.new()
		else:
			mat.duplicate()
			
		place_holder.set_surface_override_material(0,mat)
			
	else:
		mat.duplicate()
		place_holder.set_surface_override_material(0,mat)
		
		
	if mat is BaseMaterial3D:
		mat.albedo_color = equipo.nColor
	
	
## Actualiza el Label3D de la base cuando el equipo recibe cambios en sus datos.
func muestra_info(nEquipo : Equipo):
	if equipo.Nombre == nEquipo.Nombre:
		equipo = nEquipo
		info_label.text = "Equipo: %s \n
							Dulces: %d \n
							Miembros: %d"  % [equipo.Nombre, equipo.DulcesRecolectados, equipo.NumeroDeMiembros]
