extends Control

## Menú principal de Piñata Legends con navegación a mapas, opciones (Audio, Gráficos, Controles) y Créditos.

var _main_panel: Control
var _options_panel: Control
var _credits_panel: Control


## Inicializa el menú principal, reproduce la música de posada y libera el cursor del ratón.
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_ui()
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_music"):
		am.play_music("menu")


## Construye el fondo festivo, botones principales, panel de opciones con pestañas y panel de créditos.
func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.14, 0.08, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Guirnalda superior estilo papel picado
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_bottom = 22.0
	top_bar.add_theme_constant_override("separation", 0)
	add_child(top_bar)
	for col in [
		Color(0.95, 0.25, 0.55), Color(0.98, 0.78, 0.16), Color(0.16, 0.72, 0.78),
		Color(0.96, 0.46, 0.14), Color(0.24, 0.80, 0.42), Color(0.58, 0.28, 0.86),
	]:
		var flag := ColorRect.new()
		flag.color = col
		flag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_child(flag)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# --- PANEL PRINCIPAL ---
	_main_panel = PanelContainer.new()
	_main_panel.custom_minimum_size = Vector2(480.0, 390.0)
	center.add_child(_main_panel)

	var m_box := VBoxContainer.new()
	m_box.alignment = BoxContainer.ALIGNMENT_CENTER
	m_box.add_theme_constant_override("separation", 14)
	var m_pad := MarginContainer.new()
	m_pad.add_theme_constant_override("margin_left", 28)
	m_pad.add_theme_constant_override("margin_right", 28)
	m_pad.add_theme_constant_override("margin_top", 24)
	m_pad.add_theme_constant_override("margin_bottom", 24)
	m_pad.add_child(m_box)
	_main_panel.add_child(m_pad)

	var title := Label.new()
	title.text = "PIÑATA LEGENDS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.22))
	m_box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "¡Pastorcitos vs Diablitos en la Plaza del Pueblo!"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.95, 0.88, 0.78))
	m_box.add_child(subtitle)

	m_box.add_child(_make_button("Jugar — Plaza del Pueblo Mexicano", _on_play_plaza_pressed))
	m_box.add_child(_make_button("Opciones (Audio / Gráficos / Controles)", _on_options_pressed))
	m_box.add_child(_make_button("Créditos", _on_credits_pressed))
	m_box.add_child(_make_button("Salir", _on_quit_pressed))

	# --- PANEL OPCIONES ---
	_options_panel = _build_options_panel()
	_options_panel.visible = false
	center.add_child(_options_panel)

	# --- PANEL CRÉDITOS ---
	_credits_panel = _build_credits_panel()
	_credits_panel.visible = false
	center.add_child(_credits_panel)


## Crea un botón estilizado con sonido de clic automático.
func _make_button(label_text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(360.0, 44.0)
	btn.add_theme_font_size_override("font_size", 17)
	btn.pressed.connect(func():
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_sfx"):
			am.play_sfx("ui_click", 0.03)
		callback.call()
	)
	return btn


## Construye el panel de opciones con pestañas de Audio, Gráficos y Controles.
func _build_options_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640.0, 470.0)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 24)
	pad.add_theme_constant_override("margin_right", 24)
	pad.add_theme_constant_override("margin_top", 20)
	pad.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(pad)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 14)
	pad.add_child(root_box)

	var hdr := Label.new()
	hdr.text = "OPCIONES"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 28)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.84, 0.22))
	root_box.add_child(hdr)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(tabs)

	var am := get_node_or_null("/root/AudioManager")

	# Pestaña 1: Audio
	var audio_tab := VBoxContainer.new()
	audio_tab.name = "Audio"
	audio_tab.add_theme_constant_override("separation", 14)
	tabs.add_child(audio_tab)
	audio_tab.add_child(_make_slider_row("Volumen General", am.master_volume if am else 0.85, func(val: float):
		if am:
			am.master_volume = val
			am.apply_audio_settings()
	))
	audio_tab.add_child(_make_slider_row("Música (Pastorela)", am.music_volume if am else 0.70, func(val: float):
		if am:
			am.music_volume = val
			am.apply_audio_settings()
	))
	audio_tab.add_child(_make_slider_row("Efectos (SFX)", am.sfx_volume if am else 0.90, func(val: float):
		if am:
			am.sfx_volume = val
			am.apply_audio_settings()
	))

	# Pestaña 2: Gráficos
	var gfx_tab := VBoxContainer.new()
	gfx_tab.name = "Gráficos"
	gfx_tab.add_theme_constant_override("separation", 14)
	tabs.add_child(gfx_tab)

	var fs_chk := CheckButton.new()
	fs_chk.text = "Pantalla Completa"
	fs_chk.button_pressed = am.fullscreen_enabled if am else false
	fs_chk.toggled.connect(func(on: bool):
		if am:
			am.fullscreen_enabled = on
			am.apply_graphics_settings()
	)
	gfx_tab.add_child(fs_chk)

	var vs_chk := CheckButton.new()
	vs_chk.text = "Sincronización Vertical (VSync)"
	vs_chk.button_pressed = am.vsync_enabled if am else true
	vs_chk.toggled.connect(func(on: bool):
		if am:
			am.vsync_enabled = on
			am.apply_graphics_settings()
	)
	gfx_tab.add_child(vs_chk)

	var msaa_row := HBoxContainer.new()
	var msaa_lbl := Label.new()
	msaa_lbl.text = "Antialiasing (MSAA 3D):"
	msaa_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msaa_row.add_child(msaa_lbl)
	var msaa_opt := OptionButton.new()
	msaa_opt.add_item("Desactivado", 0)
	msaa_opt.add_item("2x MSAA", 1)
	msaa_opt.add_item("4x MSAA", 2)
	msaa_opt.selected = am.msaa_level if am else 1
	msaa_opt.item_selected.connect(func(idx: int):
		if am:
			am.msaa_level = idx
			am.apply_graphics_settings()
	)
	msaa_row.add_child(msaa_opt)
	gfx_tab.add_child(msaa_row)

	var sh_row := HBoxContainer.new()
	var sh_lbl := Label.new()
	sh_lbl.text = "Calidad de Sombras:"
	sh_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh_row.add_child(sh_lbl)
	var sh_opt := OptionButton.new()
	sh_opt.add_item("Baja", 0)
	sh_opt.add_item("Media", 1)
	sh_opt.add_item("Alta", 2)
	sh_opt.selected = am.shadows_quality if am else 1
	sh_opt.item_selected.connect(func(idx: int):
		if am:
			am.shadows_quality = idx
			am.apply_graphics_settings()
	)
	sh_row.add_child(sh_opt)
	gfx_tab.add_child(sh_row)

	# Pestaña 3: Controles
	var ctrl_tab := ScrollContainer.new()
	ctrl_tab.name = "Controles"
	tabs.add_child(ctrl_tab)
	var ctrl_lbl := Label.new()
	ctrl_lbl.text = (
		"JUGADOR 1 — PASTORCITO (AZUL)\n"
		+ "  WASD: Moverse  |  Shift: Correr  |  Espacio: Saltar  |  C/Ctrl: Agacharse\n"
		+ "  Q: Atacar con bastón  |  F: Bloquear  |  E: Lanzar dulce\n\n"
		+ "JUGADOR 2 — DIABLITO (ROJO)\n"
		+ "  Flechas: Moverse  |  N: Correr  |  Enter: Saltar  |  M: Agacharse\n"
		+ "  L / .: Atacar con trinche  |  Coma (,): Bloquear  |  K / /: Lanzar dulce\n\n"
		+ "CÁMARAS E IA\n"
		+ "  F1: Tercera persona Azul  |  F2: Tercera persona Rojo\n"
		+ "  F3: Vista Isométrica  |  F4: Vista Cenital 45° (8/9 ángulo, Rueda zoom)\n"
		+ "  F5: Activar/Desactivar IA del Jugador 2  |  M / Esc: Menú en partida"
	)
	ctrl_lbl.add_theme_font_size_override("font_size", 14)
	ctrl_tab.add_child(ctrl_lbl)

	root_box.add_child(_make_button("Guardar y Volver", _on_options_back_pressed))
	return panel


## Crea una fila de etiqueta + HSlider + porcentaje para las opciones de audio.
func _make_slider_row(title: String, initial_val: float, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = title
	lbl.custom_minimum_size = Vector2(180.0, 0.0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = initial_val
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.text = "%d%%" % int(round(initial_val * 100.0))
	val_lbl.custom_minimum_size = Vector2(48.0, 0.0)
	row.add_child(val_lbl)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = "%d%%" % int(round(v * 100.0))
		on_change.call(v)
	)
	return row


## Construye el panel de créditos del juego.
func _build_credits_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 380.0)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 28)
	pad.add_theme_constant_override("margin_right", 28)
	pad.add_theme_constant_override("margin_top", 24)
	pad.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(pad)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	pad.add_child(box)

	var hdr := Label.new()
	hdr.text = "CRÉDITOS"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 30)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.84, 0.22))
	box.add_child(hdr)

	var txt := Label.new()
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	txt.text = (
		"PIÑATA LEGENDS\n\n"
		+ "Inspirado en la tradición mexicana de las Pastorelas y Posadas.\n\n"
		+ "Modelado 3D y Animación: RanGE Engine\n"
		+ "Motor de Juego y Lógica: Godot Engine 4\n"
		+ "Música y Diseño Sonoro: Tema festivo de Pastorela y SFX originales\n\n"
		+ "¡Gracias por jugar!"
	)
	txt.add_theme_font_size_override("font_size", 16)
	box.add_child(txt)

	box.add_child(_make_button("Volver al Menú", _on_credits_back_pressed))
	return panel


## Carga el mapa de la Plaza del Pueblo Mexicano pasando por la pantalla de carga.
func _on_play_plaza_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("goto_scene_with_loading"):
		am.goto_scene_with_loading("res://scenes/plaza_pueblo_mexicano.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/plaza_pueblo_mexicano.tscn")


## Muestra el panel de opciones.
func _on_options_pressed() -> void:
	_main_panel.visible = false
	_options_panel.visible = true


## Guarda las opciones modificadas y regresa al menú principal.
func _on_options_back_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("save_settings"):
		am.save_settings()
	_options_panel.visible = false
	_main_panel.visible = true


## Muestra el panel de créditos.
func _on_credits_pressed() -> void:
	_main_panel.visible = false
	_credits_panel.visible = true


## Regresa del panel de créditos al menú principal.
func _on_credits_back_pressed() -> void:
	_credits_panel.visible = false
	_main_panel.visible = true


## Cierra la aplicación limpiamente.
func _on_quit_pressed() -> void:
	get_tree().quit()
