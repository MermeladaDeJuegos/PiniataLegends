# Piñata Legends 🎉

**Piñata Legends** es un proyecto colaborativo de **Mermelada de Juegos** para la **Jam No te Hagas Rosca 2027**, desarrollado en **Godot Engine 4.8**.

Es un juego arena multijugador local estilo ***Tug of War* (Tira y Afloja)** con física cómica en el que dos equipos —**Pastorcitos (Azul)** contra **Diablitos (Rojo)**— compiten por recolectar dulces, lanzarlos a una **Piñata Gigante** suspendida en el centro de la plaza y arrastrarla hasta su propia base antes de que se acabe el tiempo.

![Arte conceptual de Plaza de la Piñata](piniata-legends/design/mapa/mapa_decorado_tug_of_war.jpeg)

---

## 🎮 Facciones y Objetivo

| Equipo | Facción | Color | Base |
| :--- | :--- | :--- | :--- |
| **Jugador 1 (J1)** | **Pastorcitos** (con halo dorado) | Azul | Esquina Suroeste (`Base_Pastorcitos`) |
| **Jugador 2 (J2)** | **Diablitos** (con cuernitos) | Rojo | Esquina Noreste (`Base_Diablitos`) |

### Condiciones de Victoria
1. **Por Meta:** Desplazar la Piñata Gigante a lo largo del riel diagonal hasta llevarla a la zona de entrega de tu equipo.
2. **Por Tiempo (`03:00`):** Al terminar los `180` segundos de partida, gana el equipo hacia cuya base se encuentre más cerca la piñata. Si está en el centro exacto, se declara **empate**.

---

## ⚙️ Mecánicas Principales

* **🍬 Recolección, Crecimiento y Peso:**
  * Los dulces aparecen periódicamente (cada `4.5s`) en los **6 puntos de spawn** distribuidos en los flancos y pasillos de la plaza.
  * Cada jugador puede cargar hasta **8 dulces** a la vez; conforme acumula dulces, **su personaje crece de tamaño** y se mueve ligeramente más lento, volviéndose un objetivo más visible y tentador para el rival.
* **🎯 Lanzamiento Parabólico a la Piñata:**
  * Al lanzar un dulce, el proyectil sigue un **arco parabólico con auto-apuntado** hacia la Piñata Gigante.
  * Cada impacto empuja la piñata a lo largo de la ruta diagonal hacia la base del lanzador y dispara un **bamboleo físico (*Spring-Damper*)** en la piñata.
* **💥 Combate Cuerpo a Cuerpo y Robo de Dulces:**
  * Los jugadores pueden embestir/golpear a su rival a corta distancia para empujarlo hacia atrás y hacerle **soltar hasta 2 dulces al suelo**, que pueden ser robados por cualquiera tras un breve instante.
* **🚧 Obstáculos Dinámicos en Patrulla:**
  * 4 obstáculos móviles patrullan los corredores laterales; chocar contra ellos empuja al jugador y le hace soltar dulces.
* **📊 HUD en Pantalla:**
  * Muestra en tiempo real los dulces cargados por **J1 Pastorcito** y **J2 Diablito**, el temporizador de `03:00`, la barra central de progreso *Tug of War*, la leyenda de controles y el banner de victoria/empate con reinicio rápido.

---

## 🗺️ Diseño de Nivel: Plaza de la Piñata

El mapa está diseñado sobre una arena simétrica de **`80m × 45m`** (`16:9`) construida en 3D con geometría **CSG** en Godot 4.8:

* **Foso Central (`Radio = 8m`, profundidad `-1.0m`):** Aloja la Piñata Gigante con **4 rampas amplias de `3.0m`** (N/S/E/O) para entradas y salidas rápidas sin atascos.
* **Riel Diagonal (*Tug of War Path*):** Guía visual que conecta `Base_Pastorcitos` y `Base_Diablitos` atravesando el centro.
* **2 Plataformas Elevadas (`+2.0m`):** Puntos altos en los cuadrantes NO y SE con rampas de `3.0m` para control visual y tiros elevados.
* **4 Muros de Cobertura:** Jardineras alrededor de la plaza central para emboscadas y rutas de escape.
* **2 Zonas Neutras de Flanqueo (NO y SE):** Plazas secundarias con fuentes, puestos de mercado y pacas de paja que concentran dulces y rutas de flanqueo.

### Plano Táctico Cenital
![Plano estructurado Tug of War](piniata-legends/design/mapa/mapa_estructurado_tug_of_war.jpeg)

### Prototipo 3D Actual (Godot 4.8)
![Captura del prototipo 3D en Godot 4.8](piniata-legends/design/mapa/captura_arena_3d.png)

---

## 🕹️ Controles

| Acción | J1 — Pastorcito (Azul) | J2 — Diablito (Rojo) |
| :--- | :--- | :--- |
| **Moverse** | `W` `A` `S` `D` | `↑` `↓` `←` `→` (Flechas) |
| **Saltar** | `Espacio` | `Enter` |
| **Lanzar Dulce** | `E` | `K` o `/` |
| **Golpear (Robo)** | `Q` | `L` o `.` |
| **Reiniciar Partida** *(al finalizar)* | `R` | `R` |

---

## 📁 Estructura del Proyecto

```text
PiniataLegends/
└── piniata-legends/
    ├── project.godot                  # Configuración principal (Godot 4.8 + Jolt Physics)
    ├── scenes/
    │   └── map_pinata_legends.tscn    # Escena principal del mapa (arranque por defecto)
    ├── scripts/
    │   ├── pinata_legends_match.gd    # Controlador de partida, HUD y spawner de dulces
    │   ├── pinata_player.gd           # Personajes J1/J2, controles, lanzamiento y combate
    │   ├── pinata_objective.gd        # Bamboleo físico y detección de impactos en la piñata
    │   ├── candy_pickup.gd            # Modelo y recolección de dulces en la arena
    │   ├── candy_projectile.gd        # Proyectil parabólico de dulce
    │   └── patrol_obstacle.gd         # Obstáculos móviles en patrulla
    └── design/
        ├── contexto/                  # Especificación maestra del juego
        └── mapa/                      # Arte conceptual, plano táctico y capturas
```

---

## 🚀 Cómo Ejecutar

1. Instala **Godot Engine 4.8** (Estándar).
2. Importa el archivo `piniata-legends/project.godot` desde el Gestor de Proyectos de Godot.
3. Presiona **F5** para iniciar directamente en `res://scenes/map_pinata_legends.tscn`.
