extends Node
#GameSettings

#Sistema operativo
var os_name = OS.get_name()
var match_active : bool = false

enum equipos {AMARILLO,AZUL,BLANCO,ROJO,VERDE}
const nombres = ["Amarillos","Azules", "Blancos", "Rojos", "Verdes"]
