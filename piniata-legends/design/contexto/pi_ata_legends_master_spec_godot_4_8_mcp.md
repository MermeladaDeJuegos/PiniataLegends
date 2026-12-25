# Especificación Maestra de Nivel y Sistemas: "Piñata Legends" (Godot 4.8 + Godot-MCP)

Este documento unifica la arquitectura cenital del mapa **Plaza de la Piñata (Tug of War)** con todas las mecánicas, facciones y dinámicas de **Piñata Legends** (*Pastorcitos vs. Diablitos*). Está estructurado con coordenadas exactas, jerarquía de nodos **CSG** y scripts en **GDScript 4** para que **Antigravity** construya y conecte el nivel automáticamente mediante **Godot-MCP**.

---

## 1. Resumen Ejecutivo y Facciones

* **Título:** *Piñata Legends*
* **Género / Modo:** Arena Multijugador *Tug of War* (Tira y afloja) con física cómica.
* **Equipos:**
  * **Equipo Azul (Noroeste):** *Pastorcitos* — Base ubicada en `(-35.0, 0.0, 18.0)` *(o esquina Noroeste `(-35, 0, -18)` según orientación de cámara).*
  * **Equipo Rojo (Sureste):** *Diablitos* — Base ubicada en `(35.0, 0.0, -18.0)` *(o esquina Sureste `(35, 0, 18)` según orientación de cámara).*
* **Condición de Victoria:**
  1. **Por Meta:** Desplazar la Piñata Gigante hasta la zona de entrega (`BaseGoalZone`) de tu equipo.
  2. **Por Tiempo (`MatchTimer = 180s`):** Si el reloj llega a `0`, gana el equipo hacia cuya base se encuentre más cerca la piñata (`current_score < 0` gana Azul, `> 0` gana Rojo).

---

## 2. Revisión e Integración de Mecánicas vs. Diseño del Nivel

| Mecánica | Descripción | Implementación en el Mapa (Godot 4.8) |
| :--- | :--- | :--- |
| **Dulces Crecientes (Carga & Peso)** | El jugador carga **1 dulce a la vez** sobre sus brazos. Mientras lo sostiene, el dulce **escala progresivamente** (`scale` aumenta con el tiempo), otorgando **más peso/impulso** a la piñata pero **reduciendo la velocidad** de movimiento del jugador. | Rampas amplias de **`3.0m` de ancho** para evitar atascos con dulces grandes. El diseño de flancos expone a jugadores lentos que cargan dulces gigantes. |
| **Lanzamiento Parabólico** | Los jugadores arrojan el dulce (`RigidBody3D`) en arco hacia la **Piñata Gigante** central. | **Foso Central** (`Radio = 8.0m`, profundidad `Y = -1.0m`) con **4 rampas** de entrada/salida rápida que crean una línea de visión clara para el tiro. |
| **Bamboleo y Desplazamiento (Tug of War)** | Cada dulce que entra en la piñata aplica una fuerza direccional hacia la base del lanzador e induce un **bamboleo físico** (inclinación temporal proporcional al tamaño/peso del dulce). | **Riel Diagonal (`TugOfWarRail`)** que conecta `Base_Pastorcitos` y `Base_Diablitos` pasando por el origen `(0, 0, 0)`. |
| **Combate Cuerpo a Cuerpo (Robo)** | Golpear a un rival le hace **soltar inmediatamente el dulce** que carga al suelo para que pueda ser robado. | **4 Muros de Cobertura (`CoverWalls`)** y **Plataformas Elevadas (`+2.0m`)** en los cuadrantes medios para emboscadas y rutas de escape. |
| **Obstáculos Dinámicos** | Peligros que patrullan o se activan en los pasillos principales; chocar con ellos penaliza al jugador y le hace soltar el dulce. | **4 Nodos `ObstacleSpawn`** ubicados en los corredores de flanqueo con `AnimatableBody3D` o `Area3D` en patrulla. |
| **Temporizador de Partida** | Contrarreloj de `180.0` segundos (`MatchTimer`). | Nodo `Timer` central en el nodo raíz que dispara el cierre y evalúa la distancia de la piñata. |

---

## 3. Especificación Espacial y Coordenadas (Blockout 3D)

* **Dimensiones Totales:** `80m (X) × 45m (Z)`.
* **Orientación:** Eje `+Y` arriba.

| Elemento | Tipo de Nodo | Posición `(X, Y, Z)` | Dimensiones / Radio | Notas para Godot-MCP |
| :--- | :--- | :--- | :--- | :--- |
| **Suelo Principal** | `CSGBox3D` | `(0, -0.5, 0)` | `80 × 1 × 45` | `use_collision = true`. Aplicar sustracción booleana para el foso central si se usa `CSGCombiner3D`. |
| **Foso Central** | `CSGCylinder3D` | `(0, -0.5, 0)` | `Radio = 8.0m`, `H = 2.0m` | `operation = OPERATION_SUBTRACTION` dentro del `CSGCombiner3D` o suelo a `Y = -1.0m`. |
| **4 Rampas del Foso** | `CSGBox3D` (rotadas) | `±8.5` en ejes N/S/E/O | `Ancho = 3.0m`, `Largo = 4.5m` | Inclinación suave (~13°) desde `Y = -1.0m` hasta `Y = 0.0m`. |
| **Riel Tug of War** | `CSGBox3D` | `(0, 0.05, 0)` | `Largo = 80m`, `Ancho = 1.2m` | Rotado para unir `Base_Pastorcitos` y `Base_Diablitos`. |
| **Base Pastorcitos (Azul)** | `Node3D` | `(-35, 0, -18)` | Plataforma `14 × 1 × 14` | Color azul. Contiene `BaseGoalZone_Blue` (`Area3D`) y `SpawnPoint_Blue` (`Marker3D`). |
| **Base Diablitos (Rojo)** | `Node3D` | `(35, 0, 18)` | Plataforma `14 × 1 × 14` | Color rojo. Contiene `BaseGoalZone_Red` (`Area3D`) y `SpawnPoint_Red` (`Marker3D`). |
| **Plataformas Elevadas (x2)** | `CSGBox3D` | `(-18, 1.0, 12)` y `(18, 1.0, -12)` | `10 × 2 × 8` (`+2.0m` alto) | Puntos de ventaja visual y tiro alto. Conectar con rampas de `3.0m` de ancho. |
| **Muros de Cobertura (x4)** | `CSGBox3D` | Alrededor del radio `14m` | `4.0 × 2.5 × 1.0` | Cobertura para emboscadas y esquivar tiros. |
| **Candy Spawners (Flancos)** | `Marker3D` | Zonas neutras `(-24, 0.5, 14)`, `(24, 0.5, -14)`, `(0, 0.5, ±18)` | N/A | Puntos donde aparecen dulces periódicamente. |
| **Obstacle Spawners (x4)** | `Node3D` | Corredores laterales `(±15, 0.5, ±16)` | `2.0 × 2.0 × 2.0` | Contienen obstáculos móviles (`AnimatableBody3D`) que hacen soltar dulces. |
| **Piñata Gigante** | `CharacterBody3D` | `(0, 2.5, 0)` | `Radio = 1.8m`, `H = 3.5m` | Objetivo móvil central con pivot para animación de bamboleo. |

---

## 4. Jerarquía Completa de Escena en Godot 4.8

Instrucción para **Godot-MCP**: Crear la siguiente estructura de nodos en `res://scenes/map_pinata_legends.tscn`.

```text
Map_PinataLegends (Node3D) [Script: pinata_legends_match.gd]
├── WorldEnvironment
├── DirectionalLight3D
├── MatchTimer (Timer - wait_time: 180.0, one_shot: true)
├── LevelGeometry (CSGCombiner3D - use_collision: true)
│   ├── Floor_Ground (CSGBox3D - 80x1x45)
│   ├── CentralPit_Cutout (CSGCylinder3D - Radio: 8.0, Subtraction)
│   ├── CentralPit_Floor (CSGCylinder3D - Radio: 8.2, Y: -1.0)
│   ├── Ramps_CentralPit (Node3D) [4 CSGBox3D de 3.0m de ancho]
│   ├── ElevatedPlatforms (Node3D) [2 CSGBox3D a +2.0m con rampas]
│   ├── CoverWalls (Node3D) [4 CSGBox3D de cobertura]
│   ├── TugOfWarRail (CSGBox3D - Guía visual diagonal)
│   └── Walls_Outer (Node3D) [4 muros perimetrales 80x4x1 / 1x4x45]
├── Bases (Node3D)
│   ├── Base_Pastorcitos (Node3D) @ (-35, 0, -18)
│   │   ├── BaseFloor_Blue (CSGBox3D - 14x0.2x14)
│   │   ├── BaseGoalZone_Blue (Area3D)
│   │   └── SpawnPoint_Blue (Marker3D)
│   └── Base_Diablitos (Node3D) @ (35, 0, 18)
│       ├── BaseFloor_Red (CSGBox3D - 14x0.2x14)
│       ├── BaseGoalZone_Red (Area3D)
│       └── SpawnPoint_Red (Marker3D)
├── Spawners (Node3D)
│   ├── CandySpawners (Node3D) [4-6 Marker3D en flancos]
│   └── ObstacleSpawners (Node3D) [4 nodos con AnimatableBody3D]
└── Pinata_Objective (Node3D) @ (0, 2.5, 0) [Script: pinata_objective.gd]
    ├── WobblePivot (Node3D)
    │   └── PinataMesh (CSGBox3D / CSGCylinder3D - Prototipo colorido)
    └── CandyCatchArea (Area3D - Detecta impactos de RigidBody3D)
```

---

## 5. Scripts Base en GDScript 4.8

### A. Controlador de Partida (`pinata_legends_match.gd`)
Adjuntar al nodo raíz `Map_PinataLegends`.

```gdscript
extends Node3D

@export var max_score: float = 100.0
@export var pinata_move_speed: float = 2.5
@export var match_duration: float = 180.0

@export var base_pastorcitos_pos: Vector3 = Vector3(-35.0, 2.5, -18.0)
@export var base_diablitos_pos: Vector3 = Vector3(35.0, 2.5, 18.0)

@onready var pinata: Node3D = $Pinata_Objective
@onready var match_timer: Timer = $MatchTimer

var current_score: float = 0.0 # < 0: Pastorcitos (Azul), > 0: Diablitos (Rojo)
var match_active: bool = true

func _ready() -> void:
	match_timer.wait_time = match_duration
	match_timer.one_shot = true
	match_timer.timeout.connect(_on_match_timer_timeout)
	match_timer.start()
	print("Piñata Legends iniciado: ¡Pastorcitos vs Diablitos!")

func _process(delta: float) -> void:
	if not match_active:
		return

	var progress: float = clamp(current_score / max_score, -1.0, 1.0)
	var target_pos: Vector3 = Vector3(0.0, 2.5, 0.0)

	if progress < 0.0:
		target_pos = target_pos.lerp(base_pastorcitos_pos, abs(progress))
	else:
		target_pos = target_pos.lerp(base_diablitos_pos, progress)

	pinata.global_position = pinata.global_position.lerp(target_pos, pinata_move_speed * delta)

	if current_score <= -max_score:
		_end_match("Pastorcitos (Azul) — ¡Llegó a la base!")
	elif current_score >= max_score:
		_end_match("Diablitos (Rojo) — ¡Llegó a la base!")

# Llamado cuando un dulce entra en la piñata
func register_candy_hit(team: String, candy_weight: float) -> void:
	if not match_active:
		return

	var direction: float = -1.0 if team == "pastorcitos" else 1.0
	current_score = clamp(current_score + (candy_weight * direction), -max_score, max_score)

	if pinata.has_method("apply_wobble"):
		pinata.apply_wobble(direction, candy_weight)

func _on_match_timer_timeout() -> void:
	if not match_active:
		return
	if current_score < 0.0:
		_end_match("Pastorcitos (Azul) — ¡Más cerca al terminar el tiempo!")
	elif current_score > 0.0:
		_end_match("Diablitos (Rojo) — ¡Más cerca al terminar el tiempo!")
	else:
		_end_match("¡EMPATE!")

func _end_match(winner_message: String) -> void:
	match_active = false
	match_timer.stop()
	print("FIN DE PARTIDA: ", winner_message)
```

### B. Controlador de Bamboleo de la Piñata (`pinata_objective.gd`)
Adjuntar al nodo `Pinata_Objective`.

```gdscript
extends Node3D

@onready var wobble_pivot: Node3D = $WobblePivot

var wobble_angle: float = 0.0
var wobble_velocity: float = 0.0
@export var spring_stiffness: float = 25.0
@export var damping: float = 3.5

func _process(delta: float) -> void:
	# Simulación de resorte (Spring Damper) para el bamboleo físico
	var spring_force: float = -spring_stiffness * wobble_angle
	var damping_force: float = -damping * wobble_velocity
	wobble_velocity += (spring_force + damping_force) * delta
	wobble_angle += wobble_velocity * delta

	wobble_pivot.rotation.z = clamp(wobble_angle, -0.45, 0.45)

func apply_wobble(direction: float, weight: float) -> void:
	wobble_velocity += direction * clamp(weight * 0.15, 0.5, 4.0)
```