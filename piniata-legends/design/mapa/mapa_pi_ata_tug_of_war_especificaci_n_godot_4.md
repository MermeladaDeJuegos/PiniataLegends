# Documentación de Diseño de Nivel: Plaza de la Piñata (Tug of War)

Este documento contiene la especificación técnica cenital, la estructura de escena 3D utilizando primitivas básicas (**CSG**) y el script base en **GDScript 4** para prototipar rápidamente el mapa *Plaza de la Piñata*. Está optimizado para ser interpretado por herramientas de asistencia o integración **MCP** en Godot Engine.

---

## 1. Descripción del Mapa (Level Design Schematic)

* **Nombre del Mapa:** Plaza de la Piñata (*Tug of War*)
* **Perspectiva de Referencia:** Cenital / *Orthographic Top-Down* (90°)
* **Dimensiones Sugeridas:** `80m × 45m` (proporción rectangular `16:9`)
* **Sistema de Coordenadas y Ejes (Godot 3D):**
  * **Centro `(0, 0, 0)`:** Plaza Central circular con la Piñata suspendida/móvil.
  * **Esquina Inferior Izquierda `(-35, 0, 18)`:** **Base Azul** (*Spawn* del equipo azul y zona de anotación/depósito de dulces).
  * **Esquina Superior Derecha `(35, 0, -18)`:** **Base Roja** (*Spawn* del equipo rojo y zona de anotación/depósito de dulces).
  * **Diagonal Principal:** Vía o riel del *Tug of War* que conecta directamente ambas bases pasando por el origen `(0, 0, 0)`.
  * **Zonas de Flanqueo (Esquinas Superior Izquierda e Inferior Derecha):** Áreas neutras con mercados, fuentes y arboledas que funcionan como *Candy Spawns* (puntos de aparición de dulces) y coberturas para el control del mapa.

---

## 2. Jerarquía de Nodos en Godot 4 (3D Prototype Template)

Esta estructura utiliza nodos **CSG (*Constructive Solid Geometry*)** para levantar un *blockout* 3D funcional con geometría básica (cubos y cilindros) en segundos.

```text
Map_PiñataTugOfWar (Node3D)
├── WorldEnvironment
├── DirectionalLight3D
├── LevelGeometry (Node3D)
│   ├── Floor_Ground (CSGBox3D - 80x1x45)
│   ├── CentralPlaza (CSGCylinder3D - Radio 12m)
│   ├── TugOfWarRail (CSGBox3D - Riel diagonal que conecta las esquinas)
│   ├── Base_Blue (Node3D) @ (-35, 0, 18)
│   │   ├── BaseFloor (CSGBox3D - Material Azul)
│   │   ├── GoalZone (Area3D - Depósito de caramelos)
│   │   └── SpawnPoint_Blue (Marker3D)
│   ├── Base_Red (Node3D) @ (35, 0, -18)
│   │   ├── BaseFloor (CSGBox3D - Material Rojo)
│   │   ├── GoalZone (Area3D - Depósito de caramelos)
│   │   └── SpawnPoint_Red (Marker3D)
│   ├── Obstacles (Node3D)
│   │   ├── MarketStalls (CSGBoxes - Coberturas)
│   │   ├── Fountains (CSGCylinders - Obstáculos circulares)
│   │   └── Walls_Outer (CSGBoxes - Bordes del mapa)
│   └── CandySpawners (Node3D) [Puntos de spawn de dulces en los flancos]
└── Piñata_Objective (CharacterBody3D o RigidBody3D) @ (0, 1.5, 0)
    ├── PiñataMesh (CSGBox3D/CSGCylinder3D - Prototipo temporal)
    └── Area3D_CaptureZone
```

---

## 3. Script de Prototipo en Godot (GDScript 4)

Adjunta este script (`pinata_tug_of_war_map.gd`) al nodo raíz `Map_PiñataTugOfWar` para gestionar la lógica básica de interpolación de la piñata y las condiciones de victoria.

```gdscript
# pinata_tug_of_war_map.gd
extends Node3D

@export var pinata_speed: float = 2.0
@export var base_blue_pos: Vector3 = Vector3(-35.0, 1.0, 18.0)
@export var base_red_pos: Vector3 = Vector3(35.0, 1.0, -18.0)
@export var win_distance_threshold: float = 3.0

@onready var pinata = $Piñata_Objective

var current_score: float = 0.0 # < 0 hacia Base Azul, > 0 hacia Base Roja
var max_score: float = 100.0   # Umbral de victoria

func _ready() -> void:
	print("Mapa Piñata Tug-of-War Inicializado.")
	reset_match()

func _process(delta: float) -> void:
	# El progreso se define entre -1.0 (Azul) y 1.0 (Rojo)
	var progress = clamp(current_score / max_score, -1.0, 1.0)
	
	# Mover la piñata a lo largo de la ruta diagonal
	var target_pos = Vector3.ZERO
	if progress < 0.0:
		target_pos = Vector3.ZERO.lerp(base_blue_pos, abs(progress))
	else:
		target_pos = Vector3.ZERO.lerp(base_red_pos, progress)
	
	# Interpolación de movimiento
	pinata.global_position = pinata.global_position.lerp(target_pos, pinata_speed * delta)
	
	# Verificar condiciones de victoria
	check_victory_conditions()

# Función para que los equipos sumen puntos tirando dulces
func add_points(team: String, amount: float) -> void:
	if team == "blue":
		current_score -= amount # Empuja hacia base azul (-35, 18)
	elif team == "red":
		current_score += amount # Empuja hacia base roja (35, -18)
	
	current_score = clamp(current_score, -max_score, max_score)

func check_victory_conditions() -> void:
	if current_score <= -max_score:
		print("¡EQUIPO AZUL GANÓ! La piñata llegó a su base.")
		set_process(false)
	elif current_score >= max_score:
		print("¡EQUIPO ROJO GANÓ! La piñata llegó a su base.")
		set_process(false)

func reset_match() -> void:
	current_score = 0.0
	pinata.global_position = Vector3.ZERO
	set_process(true)
```