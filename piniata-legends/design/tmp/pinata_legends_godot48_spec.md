# Documento de Diseño de Nivel y Especificación Técnica: "Piñata Legends" (Godot 4.8 + Godot-MCP)

Este documento integra la distribución arquitectónica de la arena con las reglas, facciones, mecánicas y dinámicas de **Piñata Legends** para que **Antigravity** construya el nivel y sus sistemas base en **Godot 4.8** mediante **Godot-MCP**.

---

## 1. Visión General del Juego ("Piñata Legends")

* **Facciones / Jugadores:**
  * **Equipo Azul (Noroeste):** *Pastorcitos*.
  * **Equipo Rojo (Sureste):** *Diablitos*.
* **Objetivo Principal:** Recolectar dulces esparcidos por la arena, arrojarlos a la **Piñata Gigante** central, entre más dulces un equipo arroje correctamente dentro de la piñata, la piñata se acercará más a su base, inclinar su bamboleo/peso cada que caiga correctamente un dulce dentro de la piñata y **llevar la piñata hasta tu base** antes de que termine el **temporizador**.
* **Componentes Core:**
  1. **Arena (Nivel):** Plataformas elevadas, rampas, muros de cobertura y obstáculos dinámicos/estáticos.
  2. **Piñata:** Objetivo central físico/dinámico con sistema de bamboleo y desplazamiento hacia la base ganadora.
  3. **Dulces:** Ítems recolectables que crecen sobre los brazos del jugador al cargarlos conforme pasa el tiempo y sirven como munición/peso al arrojarlos.

---

## 2. Mecánicas y Dinámicas Integradas en el Nivel

| Elemento | Mecánica / Dinámica | Impacto en el Diseño del Mapa (Godot 4.8) |
| :--- | :--- | :--- |
| **Recolectar y Cargar Dulces** | El jugador recoge un dulce a la vez sobre sus brazos, al recoger un dulce en los brazos, el dulce **crece de escala** (`scale` aumenta progresivamente conforme pasa el tiempo "pesa más", en su nivel maximo permite que el personaje aún pueda moverse pero más lento). | Las rampas (`3.0m` ancho) y accesos permiten el paso de personajes con los dulces grandes, pero un jugador con un dulce muy grande es un blanco más fácil. |
| **Arrojar Dulces a la Piñata** | Lanzamiento parabólico (`RigidBody3D`) hacia la piñata. | El foso central (`Radio 8.0m`, `Y = -1.0m`) crea una zona de tiro abierta con 4 rampas de entrada/salida rápida. |
| **Bamboleo de Piñata y Objetivo** | Cada dulce impactado genera impulso y **bamboleo**; la piñata se desplaza por un riel o física hacia la base del equipo que más dulces le arroje. | Existen **Zonas de Entrega / Meta (`BaseGoalZone`)** en ambas bases (`Base_Pastorcitos` y `Base_Diablitos`) para detectar la llegada de la piñata. |
| **Golpear y Soltar Dulces** | Los jugadores pueden golpearse cuerpo a cuerpo para hacer que el rival **suelte el dulce que traen actualmente** cargado al suelo. | Los **4 muros de cobertura** y las **plataformas altas (`+2.0m`)** sirven para emboscadas o huir tras robar dulces. |
| **Esquivar Obstáculos** | Obstáculos adicionales en los pasillos principales que penalizan o hacen soltar dulces al chocar. | Se añaden **4 nodos `ObstacleSpawn` / obstáculos móviles** en los corredores laterales. |
| **Temporizador** | Partida contrarreloj (ej. `180s`). Si el tiempo acaba antes de que la piñata llegue a una base, gana el bando hacia el que esté más cercana. | Nodo `MatchTimer` (`Timer`) centralizado en el controlador del nivel. |
