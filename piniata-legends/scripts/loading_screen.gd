extends Control

## Pantalla de carga con progreso asíncrono (ResourceLoader) y consejos de juego.

const TIPS := [
	"Consejo: Presiona F1, F2, F3 o F4 para cambiar entre cámara tercera persona, isométrica y cenital.",
	"Consejo: Activa la IA del Jugador 2 en cualquier momento presionando F5.",
	"Consejo: Usa F (J1) o Coma (J2) para bloquear golpes con tu bastón o trinche y no soltar dulces.",
	"Consejo: En vista cenital (F4), usa la rueda del ratón para hacer zoom y 8/9 para inclinar el ángulo.",
	"Consejo: ¡Cuidado con los Toritos festivos! Te empujan y hacen soltar tus dulces.",
]

var _target_path: String = "res://scenes/plaza_pueblo_mexicano.tscn"
var _progress_bar: ProgressBar
var _status_label: Label
var _min_display_time: float = 0.65
var _elapsed: float = 0.0
var _progress_arr: Array = []


## Construye la interfaz visual de la pantalla de carga e inicia la carga asíncrona de la escena.
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var am := get_node_or_null("/root/AudioManager")
	if am != null and str(am.get("next_scene_to_load")) != "":
		_target_path = str(am.get("next_scene_to_load"))

	_build_ui()
	ResourceLoader.load_threaded_request(_target_path)


## Crea los controles visuales (fondo festivo, título, barra de progreso y consejo aleatorio).
func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.07, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Banda superior festiva de papel picado
	var banner := HBoxContainer.new()
	banner.anchor_left = 0.0
	banner.anchor_right = 1.0
	banner.offset_bottom = 18.0
	banner.add_theme_constant_override("separation", 0)
	add_child(banner)
	for col in [Color(0.95, 0.25, 0.55), Color(0.98, 0.78, 0.16), Color(0.16, 0.72, 0.78), Color(0.96, 0.46, 0.14), Color(0.58, 0.28, 0.86)]:
		var strip := ColorRect.new()
		strip.color = col
		strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		banner.add_child(strip)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560.0, 220.0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var title := Label.new()
	title.text = "PIÑATA LEGENDS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.24))
	box.add_child(title)

	_status_label = Label.new()
	_status_label.text = "Preparando la plaza del pueblo..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 18)
	box.add_child(_status_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.custom_minimum_size = Vector2(520.0, 28.0)
	box.add_child(_progress_bar)

	var tip := Label.new()
	tip.text = TIPS[randi() % TIPS.size()]
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_color_override("font_color", Color(0.92, 0.86, 0.76))
	tip.add_theme_font_size_override("font_size", 15)
	box.add_child(tip)


## Consulta el estado de carga en segundo plano y cambia a la escena cuando está lista.
func _process(delta: float) -> void:
	_elapsed += delta
	var status := ResourceLoader.load_threaded_get_status(_target_path, _progress_arr)
	var pct := 0.0
	if _progress_arr.size() > 0:
		pct = float(_progress_arr[0]) * 100.0
	var display_pct := minf(pct, (_elapsed / maxf(0.1, _min_display_time)) * 100.0)
	if _progress_bar != null:
		_progress_bar.value = lerpf(_progress_bar.value, maxf(display_pct, 10.0), minf(1.0, delta * 10.0))

	if status == ResourceLoader.THREAD_LOAD_LOADED and _elapsed >= _min_display_time:
		if _progress_bar != null:
			_progress_bar.value = 100.0
		var packed := ResourceLoader.load_threaded_get(_target_path) as PackedScene
		if packed != null:
			get_tree().change_scene_to_packed(packed)
	elif status == ResourceLoader.THREAD_LOAD_FAILED:
		if _status_label != null:
			_status_label.text = "Error al cargar la escena. Regresando al menú..."
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
