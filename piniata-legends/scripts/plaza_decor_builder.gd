@tool
extends Node3D
class_name PlazaDecorBuilder

## Instancia los assets 3D exportados desde RanGE (res://assets/plaza/*.fbx) para vestir
## el mapa nocturno de la Plaza del Pueblo Mexicano: perímetro cerrado con ventanas iluminadas,
## muros/columnas/árboles con normal mapping, fuentes con reflejo y agua, guirnaldas sostenidas
## por postes y árboles interactivos que sueltan hojas al chocar.

const ASSETS_DIR := "res://assets/plaza/"
const TEX_DIR := "res://assets/plaza/textures/"
const TreeLeafShakerScript := preload("res://scripts/tree_leaf_shaker.gd")
const GarlandWindSwayScript := preload("res://scripts/garland_wind_sway.gd")

var _cache: Dictionary = {}
var _stone_nrm: Texture2D
var _bark_tex: Texture2D
var _bark_nrm: Texture2D
var _foliage_tex: Texture2D
var _foliage_nrm: Texture2D


## Carga texturas compartidas y construye toda la decoración 3D del pueblo mexicano.
func _ready() -> void:
	_load_shared_textures()
	_rebuild_plaza_decor()
	_dress_pinata_and_hazards()


## Precarga los mapas normales y texturas de árboles desde res://assets/plaza/textures/.
func _load_shared_textures() -> void:
	_stone_nrm = _try_load_tex("tex_platform_stone_nrm.png")
	_bark_tex = _try_load_tex("tex_tree_bark.png")
	_bark_nrm = _try_load_tex("tex_tree_bark_nrm.png")
	_foliage_tex = _try_load_tex("tex_tree_foliage.png")
	_foliage_nrm = _try_load_tex("tex_tree_foliage_nrm.png")


## Carga una textura 2D si existe en disco.
func _try_load_tex(fname: String) -> Texture2D:
	var p := TEX_DIR + fname
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


## Limpia y regenera todos los modelos 3D modulares de la plaza alrededor del área jugable (100x64 m).
func _rebuild_plaza_decor() -> void:
	var container := get_node_or_null("GeneratedAssets")
	if container != null:
		container.free()
	container = Node3D.new()
	container.name = "GeneratedAssets"
	add_child(container)

	# 1. PERÍMETRO COMPLETO SIN HUECOS: 6 variantes de casas coloniales (algunas con ventanas iluminadas)
	var north_houses := [
		["Asset_Casa_Rosa", Vector3(-48, 0, -34.0), 0.0, 1.35, true],
		["Asset_Casa_Turquesa", Vector3(-39.5, 0, -34.2), 0.0, 1.32, false],
		["Asset_Casa_Amarilla", Vector3(-31, 0, -34.0), 0.0, 1.30, true],
		["Asset_Casa_Morada", Vector3(-22.5, 0, -34.2), 0.0, 1.32, true],
		["Asset_Casa_Terracota", Vector3(-14, 0, -34.0), 0.0, 1.28, false],
		["Asset_Casa_Crema_Alta", Vector3(-6.2, 0, -34.5), 0.0, 1.22, true],
		["Asset_Arco_Entrada", Vector3(0.5, 0, -33.2), 0.0, 1.45, false],
		["Asset_Casa_Rosa", Vector3(8.0, 0, -34.2), 0.0, 1.30, false],
		["Asset_Casa_Amarilla", Vector3(16.5, 0, -34.0), 0.0, 1.32, true],
		["Asset_Casa_Crema_Alta", Vector3(25.0, 0, -34.2), 0.0, 1.30, false],
		["Asset_Casa_Turquesa", Vector3(33.5, 0, -34.0), 0.0, 1.34, true],
		["Asset_Casa_Morada", Vector3(42.0, 0, -34.2), 0.0, 1.32, false],
		["Asset_Casa_Terracota", Vector3(49.5, 0, -34.0), 0.0, 1.30, true],
	]
	for h in north_houses:
		var node := _spawn_fbx(container, h[0], h[1], h[2], h[3])
		if node != null:
			if h[4]: _illuminate_house_windows(node)
			if String(h[0]).contains("Arco"): _apply_stone_normal_map(node)

	var south_houses := [
		["Asset_Casa_Morada", Vector3(-48, 0, 34.0), 180.0, 1.32, false],
		["Asset_Casa_Terracota", Vector3(-39.5, 0, 34.2), 180.0, 1.30, true],
		["Asset_Casa_Crema_Alta", Vector3(-31, 0, 34.0), 180.0, 1.32, false],
		["Asset_Casa_Amarilla", Vector3(-22.5, 0, 34.2), 180.0, 1.34, true],
		["Asset_Gradas_Vacias", Vector3(-13.5, 0, 32.5), 180.0, 1.25, false],
		["Asset_Casa_Rosa", Vector3(-6.5, 0, 34.5), 180.0, 1.24, true],
		["Asset_Arco_Entrada", Vector3(1.5, 0, 33.2), 180.0, 1.42, false],
		["Asset_Casa_Morada", Vector3(9.0, 0, 34.5), 180.0, 1.25, false],
		["Asset_Gradas_Vacias", Vector3(16.5, 0, 32.5), 180.0, 1.25, false],
		["Asset_Casa_Turquesa", Vector3(25.5, 0, 34.2), 180.0, 1.34, true],
		["Asset_Casa_Rosa", Vector3(34.0, 0, 34.0), 180.0, 1.32, false],
		["Asset_Casa_Amarilla", Vector3(42.5, 0, 34.2), 180.0, 1.32, true],
		["Asset_Casa_Crema_Alta", Vector3(49.5, 0, 34.0), 180.0, 1.30, true],
	]
	for h in south_houses:
		var node := _spawn_fbx(container, h[0], h[1], h[2], h[3])
		if node != null:
			if h[4]: _illuminate_house_windows(node)
			if String(h[0]).contains("Arco"): _apply_stone_normal_map(node)

	var west_east_houses := [
		["Asset_Casa_Crema_Alta", Vector3(-52.5, 0, -27.0), 90.0, 1.32, true],
		["Asset_Casa_Amarilla", Vector3(-52.5, 0, -18.5), 90.0, 1.34, false],
		["Asset_Casa_Rosa", Vector3(-52.5, 0, -10.0), 90.0, 1.32, true],
		["Asset_Casa_Turquesa", Vector3(-52.5, 0, -1.5), 90.0, 1.32, true],
		["Asset_Casa_Morada", Vector3(-52.5, 0, 7.0), 90.0, 1.32, false],
		["Asset_Casa_Terracota", Vector3(-52.5, 0, 15.5), 90.0, 1.34, true],
		["Asset_Casa_Amarilla", Vector3(-52.5, 0, 24.0), 90.0, 1.30, false],
		["Asset_Casa_Turquesa", Vector3(-52.5, 0, 31.0), 90.0, 1.25, true],
		["Asset_Casa_Terracota", Vector3(52.5, 0, -27.0), -90.0, 1.32, false],
		["Asset_Casa_Rosa", Vector3(52.5, 0, -18.5), -90.0, 1.32, true],
		["Asset_Arco_Entrada", Vector3(51.5, 0, -10.0), -90.0, 1.38, false],
		["Asset_Casa_Morada", Vector3(52.5, 0, -1.5), -90.0, 1.32, true],
		["Asset_Casa_Amarilla", Vector3(52.5, 0, 7.0), -90.0, 1.34, false],
		["Asset_Casa_Crema_Alta", Vector3(52.5, 0, 15.5), -90.0, 1.32, true],
		["Asset_Casa_Turquesa", Vector3(52.5, 0, 24.0), -90.0, 1.32, false],
		["Asset_Casa_Rosa", Vector3(52.5, 0, 31.0), -90.0, 1.25, true],
	]
	for h in west_east_houses:
		var node := _spawn_fbx(container, h[0], h[1], h[2], h[3])
		if node != null:
			if h[4]: _illuminate_house_windows(node)
			if String(h[0]).contains("Arco"): _apply_stone_normal_map(node)

	_build_perimeter_walls(container)

	# 2. PLAZA CENTRAL: puestos y muros con normal mapping despejados de todas las rampas
	_spawn_fbx(container, "Asset_Puesto_Verde", Vector3(-9.0, 0, -13.2), 25.0, 1.12, Vector3(2.8, 2.2, 1.6))
	_spawn_fbx(container, "Asset_Puesto_Rojo", Vector3(9.0, 0, -13.2), -25.0, 1.12, Vector3(2.8, 2.2, 1.6))
	_spawn_fbx(container, "Asset_Puesto_Amarillo", Vector3(-9.0, 0, 13.2), 155.0, 1.12, Vector3(2.8, 2.2, 1.6))
	_spawn_fbx(container, "Asset_Puesto_Azul", Vector3(9.0, 0, 13.2), -155.0, 1.12, Vector3(2.8, 2.2, 1.6))

	for wspec in [
		[Vector3(-15.5, 0, 2.0), 90.0, 1.10, Vector3(4.4, 1.2, 0.8)],
		[Vector3(15.5, 0, -2.0), 90.0, 1.10, Vector3(4.4, 1.2, 0.8)],
		[Vector3(-6.8, 0, -15.8), 0.0, 1.05, Vector3(4.2, 1.2, 0.8)],
		[Vector3(6.8, 0, 15.8), 0.0, 1.05, Vector3(4.2, 1.2, 0.8)],
	]:
		var wall_node := _spawn_fbx(container, "Asset_MuroPlaza_Piedra", wspec[0], wspec[1], wspec[2], wspec[3])
		if wall_node != null:
			_apply_stone_normal_map(wall_node)

	_spawn_fbx(container, "Asset_Banca_Madera", Vector3(-17.0, 0, 2.0), -90.0, 1.05, Vector3(1.8, 1.0, 0.8))
	_spawn_fbx(container, "Asset_Banca_Verde", Vector3(17.0, 0, -2.0), 90.0, 1.05, Vector3(1.8, 1.0, 0.8))

	# Faroles coloniales con luz cálida nocturna y sombras (también sostienen las guirnaldas centrales)
	var lamp_positions := [
		Vector3(-12.2, 0, -12.2), Vector3(12.2, 0, -12.2),
		Vector3(-12.2, 0, 12.2), Vector3(12.2, 0, 12.2),
		Vector3(-33.5, 0, 14.0), Vector3(33.5, 0, -14.0),
		Vector3(-25.5, 0, -16.5), Vector3(25.5, 0, 16.5),
	]
	for fp in lamp_positions:
		var lamp := _spawn_fbx(container, "Asset_Farol_Colonial", fp, 0.0, 1.15, Vector3(0.5, 3.8, 0.5))
		if lamp != null:
			_apply_stone_normal_map(lamp)
		_add_warm_lamp_light(container, fp)

	# 3. GUIRNALDAS DE PAPEL PICADO Y BANDERINES CON SOPORTES FÍSICOS (nada flotando)
	# Las 4 guirnaldas centrales se sujetan directamente de los 4 faroles centrales con cuerdas tensas
	_spawn_supported_garland(container, "Asset_PapelPicado_Guirnalda", Vector3(-12.2, 3.65, -12.2), Vector3(12.2, 3.65, -12.2), 2.8, false)
	_spawn_supported_garland(container, "Asset_PapelPicado_Guirnalda", Vector3(-12.2, 3.65, 12.2), Vector3(12.2, 3.65, 12.2), 2.8, false)
	_spawn_supported_garland(container, "Asset_Banderines_Triangulares", Vector3(-12.2, 3.65, -12.2), Vector3(-12.2, 3.65, 12.2), 2.8, false)
	_spawn_supported_garland(container, "Asset_Banderines_Triangulares", Vector3(12.2, 3.65, -12.2), Vector3(12.2, 3.65, 12.2), 2.8, false)
	# Las 2 guirnaldas de las bases cuentan con postes festivos dedicados en cada extremo
	_spawn_supported_garland(container, "Asset_PapelPicado_Guirnalda", Vector3(-43.0, 3.35, 14.5), Vector3(-31.0, 3.35, 22.5), 2.2, true)
	_spawn_supported_garland(container, "Asset_PapelPicado_Guirnalda", Vector3(31.0, 3.35, -22.5), Vector3(43.0, 3.35, -14.5), 2.2, true)

	# 4. BASE AZUL (SW) Y BASE ROJA (NE)
	_spawn_fbx(container, "Asset_CanastaDulces_Azul", Vector3(-43.5, 0.2, 24.5), 0.0, 1.35, Vector3(2.4, 1.8, 2.4))
	_spawn_fbx(container, "Asset_Carpa_Azul", Vector3(-44.5, 0.2, 16.5), 25.0, 1.15, Vector3(3.4, 3.6, 3.4))
	_spawn_fbx(container, "Asset_Puesto_Azul", Vector3(-35.5, 0.2, 26.5), 180.0, 1.10, Vector3(2.6, 2.2, 1.5))
	_spawn_fbx(container, "Asset_Caja_Dulces", Vector3(-33.5, 0.2, 22.0), 20.0, 1.15, Vector3(1.2, 0.8, 0.9))
	_spawn_fbx(container, "Asset_Barril_Madera", Vector3(-32.2, 0.2, 23.2), 0.0, 1.10, Vector3(0.9, 1.1, 0.9))

	_spawn_fbx(container, "Asset_CanastaDulces_Roja", Vector3(43.5, 0.2, -24.5), 0.0, 1.35, Vector3(2.4, 1.8, 2.4))
	_spawn_fbx(container, "Asset_Carpa_Roja", Vector3(44.5, 0.2, -16.5), -25.0, 1.15, Vector3(3.4, 3.6, 3.4))
	_spawn_fbx(container, "Asset_Puesto_Rojo", Vector3(35.5, 0.2, -26.5), 0.0, 1.10, Vector3(2.6, 2.2, 1.5))
	_spawn_fbx(container, "Asset_Regalo_Dorado", Vector3(33.2, 0.2, -22.2), 18.0, 1.20, Vector3(1.6, 1.6, 1.6))
	_spawn_fbx(container, "Asset_Caja_Madera", Vector3(31.8, 0.2, -23.8), -12.0, 1.10, Vector3(1.1, 1.0, 1.1))

	# 5. FLANCOS NW Y SE: Fuentes con reflejo de agua y chorros de partículas + puestos y pacas
	var f_nw := _spawn_fbx(container, "Asset_Fuente_Piedra", Vector3(-33.0, 0.0, -16.0), 0.0, 1.25, Vector3(4.5, 2.4, 4.5))
	if f_nw != null:
		_apply_stone_normal_map(f_nw)
	_add_fountain_water_fx(container, Vector3(-33.0, 0.0, -16.0), 1.25)

	var f_se := _spawn_fbx(container, "Asset_Fuente_Terracota", Vector3(33.0, 0.0, 16.0), 0.0, 1.25, Vector3(4.5, 2.4, 4.5))
	if f_se != null:
		_apply_stone_normal_map(f_se)
	_add_fountain_water_fx(container, Vector3(33.0, 0.0, 16.0), 1.25)

	_spawn_fbx(container, "Asset_Puesto_Amarillo", Vector3(-43.0, 0.0, -24.0), 35.0, 1.15, Vector3(2.8, 2.2, 1.6))
	_spawn_fbx(container, "Asset_Puesto_Verde", Vector3(43.0, 0.0, 24.0), -145.0, 1.15, Vector3(2.8, 2.2, 1.6))
	_spawn_fbx(container, "Asset_Paca_Apilada", Vector3(-24.0, 0.0, -23.0), 15.0, 1.15, Vector3(1.6, 1.4, 1.2))
	_spawn_fbx(container, "Asset_Paca_Apilada", Vector3(24.0, 0.0, 23.0), -15.0, 1.15, Vector3(1.6, 1.4, 1.2))
	_spawn_fbx(container, "Asset_Paca_Simple", Vector3(-22.0, 0.0, 8.0), 40.0, 1.10, Vector3(1.4, 0.8, 1.0))
	_spawn_fbx(container, "Asset_Paca_Simple", Vector3(22.0, 0.0, -8.0), -40.0, 1.10, Vector3(1.4, 0.8, 1.0))

	# 6. ÁRBOLES CON TEXTURA + NORMAL MAPPING Y CAÍDA DE HOJAS AL CHOCAR
	for tp in [
		["Asset_Arbol_Grande", Vector3(-28.0, 0, -26.0), 1.25],
		["Asset_Arbol_Mediano", Vector3(-43.0, 0, -8.0), 1.20],
		["Asset_Arbol_Grande", Vector3(28.0, 0, 26.0), 1.25],
		["Asset_Arbol_Mediano", Vector3(43.0, 0, 8.0), 1.20],
		["Asset_Arbol_Mediano", Vector3(-9.5, 0, -26.0), 1.15],
		["Asset_Arbol_Mediano", Vector3(9.5, 0, 26.0), 1.15],
	]:
		_spawn_interactive_tree(container, tp[0], tp[1], tp[2])

	for mp in [
		["Asset_Maceta_Arbusto", Vector3(-18.0, 0, -13.5)],
		["Asset_Maceta_Palma", Vector3(18.0, 0, 13.5)],
		["Asset_Maceta_Palma", Vector3(-25.0, 0, 18.0)],
		["Asset_Maceta_Arbusto", Vector3(25.0, 0, -18.0)],
	]:
		_spawn_fbx(container, mp[0], mp[1], 0.0, 1.15, Vector3(0.9, 1.2, 0.9))

	# 7. MONTAÑAS LEJANAS EN EL HORIZONTE NOCTURNO
	_build_distant_mountains(container)


## Agrega muros coloniales continuos con normal mapping detrás de las casas perimetrales.
func _build_perimeter_walls(parent: Node3D) -> void:
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.46, 0.32, 0.24)
	wall_mat.roughness = 0.94
	wall_mat.metallic = 0.0
	if ResourceLoader.exists(TEX_DIR + "tex_platform_stone.png"):
		wall_mat.albedo_texture = load(TEX_DIR + "tex_platform_stone.png")
		wall_mat.uv1_triplanar = true
		wall_mat.uv1_scale = Vector3(0.25, 0.25, 0.25)
	if _stone_nrm != null:
		wall_mat.normal_enabled = true
		wall_mat.normal_scale = 1.25
		wall_mat.normal_texture = _stone_nrm

	var specs := [
		[Vector3(0, 2.4, -36.5), Vector3(114, 4.8, 1.2)],
		[Vector3(0, 2.4, 36.5), Vector3(114, 4.8, 1.2)],
		[Vector3(-55.5, 2.4, 0), Vector3(1.2, 4.8, 74)],
		[Vector3(55.5, 2.4, 0), Vector3(1.2, 4.8, 74)],
	]
	for idx in range(specs.size()):
		var mi := MeshInstance3D.new()
		mi.name = "PerimeterWall_%d" % idx
		var box := BoxMesh.new()
		box.size = specs[idx][1]
		box.material = wall_mat
		mi.mesh = box
		mi.position = specs[idx][0]
		parent.add_child(mi)


## Ilumina cálidamente los cristales de las ventanas de una casa colonial seleccionada.
func _illuminate_house_windows(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				var mname := mat.resource_name.to_lower() if mat != null else ""
				if mname.contains("window") or mname.contains("glass") or mname.contains("vidrio"):
					var glow := StandardMaterial3D.new()
					glow.albedo_color = Color(1.0, 0.88, 0.52)
					glow.roughness = 0.25
					glow.emission_enabled = true
					glow.emission = Color(1.0, 0.74, 0.30)
					glow.emission_energy_multiplier = 1.85
					mi.set_surface_override_material(s, glow)
	for c in node.get_children():
		_illuminate_house_windows(c)


## Aplica el mapa normal de piedra/cantera a muros, columnas y arcos importados.
func _apply_stone_normal_map(node: Node) -> void:
	if _stone_nrm == null:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var dup := mat.duplicate() as StandardMaterial3D
					dup.normal_enabled = true
					dup.normal_scale = 1.15
					dup.normal_texture = _stone_nrm
					dup.uv1_triplanar = true
					dup.uv1_scale = Vector3(0.4, 0.4, 0.4)
					mi.set_surface_override_material(s, dup)
	for c in node.get_children():
		_apply_stone_normal_map(c)


## Añade agua reflectante y partículas de chorro/salpicadura compatibles con Web a cada fuente.
func _add_fountain_water_fx(parent: Node3D, base_pos: Vector3, scale_mult: float) -> void:
	var fx := Node3D.new()
	fx.name = "FountainWaterFX"
	fx.position = base_pos
	parent.add_child(fx)

	# Superficie de agua con reflejo especular brillante
	var pool := MeshInstance3D.new()
	pool.name = "WaterSurface"
	var disc := CylinderMesh.new()
	disc.top_radius = 1.65 * scale_mult
	disc.bottom_radius = 1.65 * scale_mult
	disc.height = 0.06
	disc.radial_segments = 24
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.16, 0.62, 0.86, 0.84)
	wmat.roughness = 0.05
	wmat.metallic = 0.42
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.clearcoat_enabled = true
	wmat.clearcoat = 0.85
	wmat.clearcoat_roughness = 0.06
	disc.material = wmat
	pool.mesh = disc
	pool.position = Vector3(0.0, 0.58 * scale_mult, 0.0)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(pool)

	# Partículas de agua cayendo en arco desde la copa superior de la fuente
	var spray := CPUParticles3D.new()
	spray.name = "WaterSpray"
	spray.position = Vector3(0.0, 1.85 * scale_mult, 0.0)
	spray.emitting = true
	spray.amount = 36
	spray.lifetime = 0.92
	spray.randomness = 0.25
	spray.direction = Vector3(0.0, 1.0, 0.0)
	spray.spread = 42.0
	spray.gravity = Vector3(0.0, -9.2, 0.0)
	spray.initial_velocity_min = 2.1
	spray.initial_velocity_max = 3.2

	var drop := SphereMesh.new()
	drop.radius = 0.07
	drop.height = 0.14
	drop.radial_segments = 6
	drop.rings = 4
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.vertex_color_use_as_albedo = true
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = dmat
	spray.mesh = drop

	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.82, 0.96, 1.0, 0.92),
		Color(0.45, 0.84, 1.0, 0.72),
		Color(0.75, 0.95, 1.0, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	spray.color_ramp = grad
	fx.add_child(spray)


## Coloca una guirnalda colgando EXACTAMENTE debajo de la cuerda, con postes y balanceo por viento.
func _spawn_supported_garland(parent: Node3D, asset_name: String, start_pt: Vector3, end_pt: Vector3, scale_mult: float, build_poles: bool) -> void:
	var mid := (start_pt + end_pt) * 0.5
	var diff := end_pt - start_pt
	var yaw_rad := atan2(-diff.z, diff.x)
	var yaw_deg := rad_to_deg(yaw_rad)

	# Pivote sobre la cuerda para que el papel picado cuelgue hacia abajo y se meza con el viento
	var g := _load_fbx_instance(asset_name)
	if g != null:
		var top_y := _get_mesh_max_y(g, Transform3D.IDENTITY)
		if top_y < -100.0:
			top_y = 2.6
		var sy := 1.25
		var pivot := Node3D.new()
		pivot.name = asset_name + "_SwayPivot"
		pivot.position = mid
		pivot.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
		pivot.set_script(GarlandWindSwayScript)
		pivot.set("sway_angle_deg", 8.0)
		pivot.set("sway_speed", randf_range(1.8, 2.5))
		pivot.set("phase_offset", randf() * TAU)
		parent.add_child(pivot)

		# Ajustar offset vertical para que el borde superior del papel picado cuelgue justo desde la altura de los soportes
		g.position = Vector3(0.0, -top_y * sy + 0.02, 0.0)
		g.scale = Vector3(scale_mult, sy, sy)
		_tune_web_materials(g)
		pivot.add_child(g)

	# Postes festivos de madera si la guirnalda no se amarra a faroles existentes
	if build_poles:
		var pole_mat := StandardMaterial3D.new()
		pole_mat.albedo_color = Color(0.32, 0.20, 0.12)
		pole_mat.roughness = 0.88
		if _bark_nrm != null:
			pole_mat.normal_enabled = true
			pole_mat.normal_texture = _bark_nrm
		for pt in [start_pt, end_pt]:
			var pole := MeshInstance3D.new()
			pole.name = "GarlandPole"
			var pm := CylinderMesh.new()
			pm.top_radius = 0.09
			pm.bottom_radius = 0.12
			pm.height = pt.y + 0.35
			pm.radial_segments = 8
			pm.material = pole_mat
			pole.mesh = pm
			pole.position = Vector3(pt.x, (pt.y + 0.35) * 0.5, pt.z)
			parent.add_child(pole)

			var sb := StaticBody3D.new()
			sb.position = Vector3(pt.x, pt.y * 0.5, pt.z)
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(0.35, pt.y, 0.35)
			cs.shape = b
			sb.add_child(cs)
			parent.add_child(sb)


## Calcula la altura máxima local (eje Y) aplicando las transformaciones internas del FBX.
func _get_mesh_max_y(node: Node, acc_xform: Transform3D) -> float:
	var xform := acc_xform
	if node is Node3D:
		xform = acc_xform * (node as Node3D).transform
	var max_y := -INF
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var taabb: AABB = xform * mi.mesh.get_aabb()
			max_y = maxf(max_y, taabb.end.y)
	for c in node.get_children():
		max_y = maxf(max_y, _get_mesh_max_y(c, xform))
	return max_y


## Coloca un árbol con texturas y normal mapping en tronco/copa y detector de choque para hojas cayendo.
func _spawn_interactive_tree(parent: Node3D, asset_name: String, pos: Vector3, uni_scale: float) -> void:
	var inst := _spawn_fbx(parent, asset_name, pos, randf() * 360.0, uni_scale, Vector3(1.2, 3.2, 1.2))
	if inst == null:
		return
	_apply_tree_textures(inst)

	var shaker := TreeLeafShakerScript.new()
	shaker.name = asset_name + "_LeafTrigger"
	shaker.position = pos
	shaker.tree_visual = inst
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.25
	cyl.height = 2.6
	col.shape = cyl
	col.position = Vector3(0.0, 1.3, 0.0)
	shaker.add_child(col)
	parent.add_child(shaker)


## Aplica texturas y normal maps de corteza y follaje a las mallas del árbol.
func _apply_tree_textures(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var dup := mat.duplicate() as StandardMaterial3D
					var mname := mat.resource_name.to_lower()
					var is_bark := mname.contains("wood") or mname.contains("bark") or mname.contains("trunk") or dup.albedo_color.r > dup.albedo_color.g
					if is_bark and _bark_tex != null:
						dup.albedo_texture = _bark_tex
						dup.normal_enabled = _bark_nrm != null
						dup.normal_texture = _bark_nrm
						dup.normal_scale = 1.3
					elif _foliage_tex != null:
						dup.albedo_texture = _foliage_tex
						dup.normal_enabled = _foliage_nrm != null
						dup.normal_texture = _foliage_nrm
						dup.normal_scale = 1.2
					dup.uv1_triplanar = true
					dup.uv1_scale = Vector3(0.55, 0.55, 0.55)
					dup.roughness = 0.86
					dup.metallic = 0.0
					mi.set_surface_override_material(s, dup)
	for c in node.get_children():
		_apply_tree_textures(c)


## Añade una luz cálida con sombras y un foco brillante a cada farol colonial de la plaza.
func _add_warm_lamp_light(parent: Node3D, base_pos: Vector3) -> void:
	var light := OmniLight3D.new()
	light.name = "FarolLight"
	light.position = base_pos + Vector3(0.0, 3.65, 0.0)
	light.light_color = Color(1.0, 0.72, 0.36)
	light.light_energy = 2.8
	light.omni_range = 20.0
	light.omni_attenuation = 1.35
	light.shadow_enabled = true
	light.shadow_bias = 0.08
	parent.add_child(light)

	var bulb := MeshInstance3D.new()
	bulb.name = "FarolBulb"
	bulb.position = base_pos + Vector3(0.0, 3.55, 0.0)
	var sph := SphereMesh.new()
	sph.radius = 0.22
	sph.height = 0.44
	sph.radial_segments = 8
	sph.rings = 4
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.88, 0.56)
	sph.material = bmat
	bulb.mesh = sph
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bulb)


## Genera una cordillera de montañas lejanas en silueta nocturna alrededor del pueblo.
func _build_distant_mountains(parent: Node3D) -> void:
	var m_root := Node3D.new()
	m_root.name = "DistantMountains"
	parent.add_child(m_root)

	var mat_near := StandardMaterial3D.new()
	mat_near.albedo_color = Color(0.07, 0.09, 0.17)
	mat_near.roughness = 1.0
	mat_near.metallic = 0.0

	var mat_far := StandardMaterial3D.new()
	mat_far.albedo_color = Color(0.05, 0.07, 0.14)
	mat_far.roughness = 1.0
	mat_far.metallic = 0.0

	var count := 24
	for i in range(count):
		var ang := (float(i) / float(count)) * TAU
		var radius := 102.0 + 18.0 * sin(float(i) * 2.3)
		var height := 26.0 + 22.0 * absf(sin(float(i) * 1.7 + 0.5))
		var base_r := 20.0 + 12.0 * absf(cos(float(i) * 1.3))

		var peak := MeshInstance3D.new()
		peak.name = "Mountain_%02d" % i
		var cone := CylinderMesh.new()
		cone.top_radius = 1.8 + 2.5 * absf(sin(float(i) * 3.1))
		cone.bottom_radius = base_r
		cone.height = height
		cone.radial_segments = 7
		cone.rings = 1
		cone.material = mat_near if (i % 2 == 0) else mat_far
		peak.mesh = cone
		peak.position = Vector3(cos(ang) * radius, height * 0.42 - 3.0, sin(ang) * radius)
		peak.rotation_degrees.y = float(i) * 27.0
		peak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m_root.add_child(peak)


## Reemplaza las mallas placeholder de Pinata_Objective y de los PatrolHazard por los modelos FBX de RanGE.
func _dress_pinata_and_hazards() -> void:
	var root := get_parent()
	if root == null:
		return

	var wobble := root.get_node_or_null("Pinata_Objective/WobblePivot")
	if wobble != null and wobble.get_node_or_null("PinataBurro3D") == null:
		for c in wobble.get_children():
			if c is CSGShape3D:
				c.visible = false
		var p_inst := _load_fbx_instance("Asset_Pinata_Burro")
		if p_inst != null:
			p_inst.name = "PinataBurro3D"
			p_inst.scale = Vector3.ONE * 1.35
			p_inst.position = Vector3(0.0, -0.65, 0.0)
			_tune_web_materials(p_inst)
			wobble.add_child(p_inst)

	var obs_root := root.get_node_or_null("Spawners/ObstacleSpawners")
	if obs_root != null:
		for sp in obs_root.get_children():
			var hz := sp.get_node_or_null("PatrolHazard")
			if hz != null and hz.get_node_or_null("Torito3D") == null:
				var hm := hz.get_node_or_null("HazardMesh")
				if hm != null:
					hm.visible = false
				var t_inst := _load_fbx_instance("Asset_Torito_Obstaculo")
				if t_inst != null:
					t_inst.name = "Torito3D"
					t_inst.scale = Vector3.ONE * 1.15
					t_inst.position = Vector3(0.0, -0.85, 0.0)
					_tune_web_materials(t_inst)
					hz.add_child(t_inst)


## Ajusta materiales importados de FBX para evitar brillos excesivos y asegurar compatibilidad Web.
func _tune_web_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var dup := mat.duplicate() as StandardMaterial3D
					dup.roughness = maxf(dup.roughness, 0.80)
					dup.metallic = minf(dup.metallic, 0.12)
					mi.set_surface_override_material(s, dup)
	for child in node.get_children():
		_tune_web_materials(child)


## Carga (con caché) e instancia una escena FBX desde res://assets/plaza/.
func _load_fbx_instance(asset_name: String) -> Node3D:
	var path := ASSETS_DIR + asset_name + ".fbx"
	if not _cache.has(path):
		if not ResourceLoader.exists(path):
			return null
		_cache[path] = load(path)
	var packed := _cache[path] as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Node3D


## Coloca un asset FBX en el contenedor, ajusta sus materiales para Web y opcionalmente añade colisión.
func _spawn_fbx(parent: Node3D, asset_name: String, pos: Vector3, yaw_deg: float, uni_scale: float = 1.0, col_size: Vector3 = Vector3.ZERO) -> Node3D:
	var inst := _load_fbx_instance(asset_name)
	if inst == null:
		return null
	inst.position = pos
	inst.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	inst.scale = Vector3.ONE * uni_scale
	_tune_web_materials(inst)
	parent.add_child(inst)

	if col_size != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.name = asset_name + "_Col"
		sb.position = pos + Vector3(0.0, col_size.y * 0.5, 0.0)
		sb.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = col_size
		cs.shape = box
		sb.add_child(cs)
		parent.add_child(sb)
	return inst
