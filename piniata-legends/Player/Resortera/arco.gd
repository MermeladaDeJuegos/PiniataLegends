extends MeshInstance3D
class_name arco

var immediate_mesh: ImmediateMesh
var arc_material: StandardMaterial3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	immediate_mesh = ImmediateMesh.new()
	mesh = immediate_mesh
	
	arc_material = StandardMaterial3D.new()
	arc_material.no_depth_test = true
	arc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc_material.albedo_color = Color(1.0, 0.5, 0.0, 0.9)  # naranja
	material_override = arc_material
	
	#cast_shadow = 0 # la línea de trayectoria no proyecta sombra
	pass # Replace with function body.

func draw_trajectory_arc(origen: Vector3, velocidad_inicial: Vector3, gravedad: Vector3, pasos: int = 40, tiempo_total: float = 1.5) -> Vector3:
	immediate_mesh.clear_surfaces()
	
	# Si quieres que la línea se dibuje en coordenadas locales, resta la posición global del nodo
	# Aquí se asume que el nodo MeshInstance3D está en el origen (posición 0,0,0) o que los vértices usan coordenadas globales
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, arc_material)
	var last_pos : Vector3 = Vector3.ZERO
	for i in range(pasos + 1):
		var t := tiempo_total * float(i) / float(pasos)
		var pos := origen + velocidad_inicial * t + 0.5 * gravedad * t * t
		immediate_mesh.surface_add_vertex(pos)
		last_pos = pos
	
	immediate_mesh.surface_end()
	return last_pos
