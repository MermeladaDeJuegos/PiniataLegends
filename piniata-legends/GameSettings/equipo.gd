extends Node
class_name Equipo

var Nombre: String
var NumeroDeMiembros: int
var DulcesRecolectados: int
var ColorEquipo : GameSettings.equipos :
	set(_ColorEquipo):
		ColorEquipo = _ColorEquipo
		asignar_color(ColorEquipo)
		
var nColor : Color

signal cambia_info

# Constructor
func _init(nombre: String = "Sin nombre", miembros: int = 0, dulces: int = 0, colorequipo : GameSettings.equipos = GameSettings.equipos.BLANCO) -> void:
	Nombre = nombre
	NumeroDeMiembros = miembros
	DulcesRecolectados = dulces
	ColorEquipo = colorequipo

# Método para mostrar la info del equipo
func mostrar_info() -> Equipo:
	cambia_info.emit(self)
	print("Equipo: %s | Miembros: %d | Dulces: %d | Color: %d"  % [Nombre, NumeroDeMiembros, DulcesRecolectados, ColorEquipo])
	return self

# Métodos útiles para modificar las propiedades
func agregar_miembro() -> void:
	NumeroDeMiembros += 1
	mostrar_info()

func sumar_dulces(cantidad: int = 1) -> void:
	DulcesRecolectados += cantidad
	mostrar_info()
	
	
func asignar_color(colorequipo : GameSettings.equipos) -> Color:
	match colorequipo:
		GameSettings.equipos.AMARILLO : 
			nColor = Color.YELLOW
			Nombre = GameSettings.nombres[0]
		GameSettings.equipos.AZUL : 
			nColor = Color.BLUE
			Nombre = GameSettings.nombres[1]
		GameSettings.equipos.BLANCO : 
			nColor = Color.WHITE
			Nombre = GameSettings.nombres[2]
		GameSettings.equipos.ROJO : 
			nColor = Color.RED
			Nombre = GameSettings.nombres[3]
		GameSettings.equipos.VERDE : 
			nColor = Color.GREEN
			Nombre = GameSettings.nombres[4]
	
	mostrar_info()
		
	return nColor
