extends Node3D
class_name PinataLegendsMatch

## Controlador principal de partida para "Piñata Legends" (Tug of War).
## Gestiona el temporizador de 180s, el desplazamiento diagonal de la Piñata Gigante,
## el spawn/respawn de dulces, los jugadores (J1 Pastorcito vs J2 Diablito), y el HUD en pantalla.

const CandyPickupScript := preload("res://scripts/candy_pickup.gd")

signal score_changed(current_score: float, max_score: float)
signal match_ended(winner_team: String, message: String)

@export var max_score: float = 100.0
@export var pinata_move_speed: float = 2.5
@export var match_duration: float = 180.0
@export var candy_respawn_time: float = 4.5

@export var base_pastorcitos_pos: Vector3 = Vector3(-32.5, 2.5, 15.0)
@export var base_diablitos_pos: Vector3 = Vector3(32.5, 2.5, -15.0)

@onready var pinata: Node3D = $Pinata_Objective
@onready var match_timer: Timer = $MatchTimer
@onready var base_goal_blue: Area3D = $Bases/Base_Pastorcitos/BaseGoalZone_Blue
@onready var base_goal_red: Area3D = $Bases/Base_Diablitos/BaseGoalZone_Red

var current_score: float = 0.0 # < 0: Pastorcitos (Azul), > 0: Diablitos (Rojo)
var match_active: bool = true

var _spawn_markers: Array[Marker3D] = []
var _active_slot_candies: Dictionary = {}
var _candies_container: Node3D

var _timer_label: Label
var _p1_label: Label
var _p2_label: Label
var _pinata_bar: ProgressBar
var _banner_panel: PanelContainer
var _banner_label: Label


func _ready() -> void:
	if Engine.is_editor_hint():
		return

	_candies_container = Node3D.new()
	_candies_container.name = "CandiesContainer"
	add_child(_candies_container)

	_setup_hud()

	if match_timer:
		match_timer.wait_time = match_duration
		match_timer.one_shot = true
		if not match_timer.timeout.is_connected(_on_match_timer_timeout):
			match_timer.timeout.connect(_on_match_timer_timeout)
		match_timer.start()

	if pinata and pinata.has_signal("candy_hit"):
		if not pinata.candy_hit.is_connected(register_candy_hit):
			pinata.candy_hit.connect(register_candy_hit)

	if base_goal_blue and not base_goal_blue.body_entered.is_connected(_on_blue_goal_entered):
		base_goal_blue.body_entered.connect(_on_blue_goal_entered)
	if base_goal_red and not base_goal_red.body_entered.is_connected(_on_red_goal_entered):
		base_goal_red.body_entered.connect(_on_red_goal_entered)

	_connect_players()
	_collect_spawn_markers()
	_spawn_initial_candies()

	print("Piñata Legends iniciado: ¡Pastorcitos (Azul) vs Diablitos (Rojo)!")


func _connect_players() -> void:
	var players_node := get_node_or_null("Players")
	if players_node == null:
		return
	for child in players_node.get_children():
		if child.has_signal("candies_changed") and not child.candies_changed.is_connected(_on_player_candies_changed):
			child.candies_changed.connect(_on_player_candies_changed)
		if child.has_signal("candies_dropped") and not child.candies_dropped.is_connected(_on_player_candies_dropped):
			child.candies_dropped.connect(_on_player_candies_dropped)


func _collect_spawn_markers() -> void:
	var container := get_node_or_null("Spawners/CandySpawners")
	if container == null:
		return
	for child in container.get_children():
		if child is Marker3D:
			_spawn_markers.append(child)


func _spawn_initial_candies() -> void:
	for i in range(_spawn_markers.size()):
		_spawn_candy_at_slot(i)


func _spawn_candy_at_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _spawn_markers.size():
		return
	if _active_slot_candies.has(slot_idx) and is_instance_valid(_active_slot_candies[slot_idx]):
		return
	var candy := CandyPickupScript.new()
	candy.name = "CandyPickup_%02d" % (slot_idx + 1)
	candy.position = _spawn_markers[slot_idx].global_position
	candy.configure_spawn(slot_idx, 0.0)
	candy.collected.connect(_on_candy_collected)
	_candies_container.add_child(candy)
	_active_slot_candies[slot_idx] = candy


func _on_candy_collected(slot_idx: int) -> void:
	if slot_idx < 0:
		return
	_active_slot_candies.erase(slot_idx)
	get_tree().create_timer(candy_respawn_time).timeout.connect(func():
		if match_active and is_inside_tree():
			_spawn_candy_at_slot(slot_idx)
	)


func _on_player_candies_dropped(world_pos: Vector3, amount: int) -> void:
	for i in range(amount):
		var angle := (TAU / maxf(1.0, float(amount))) * float(i) + randf() * 0.5
		var offset := Vector3(cos(angle) * 1.8, 0.0, sin(angle) * 1.8)
		var candy := CandyPickupScript.new()
		candy.name = "DroppedCandy"
		candy.position = Vector3(
			clampf(world_pos.x + offset.x, -38.0, 38.0),
			maxf(0.5, world_pos.y),
			clampf(world_pos.z + offset.z, -20.5, 20.5)
		)
		candy.configure_spawn(-1, 0.65)
		_candies_container.add_child(candy)


func _on_player_candies_changed(p_id: int, _team: String, count: int) -> void:
	if p_id == 1 and _p1_label != null:
		_p1_label.text = "J1 PASTORCITO (Azul)\nDulces: %d" % count
	elif p_id == 2 and _p2_label != null:
		_p2_label.text = "J2 DIABLITO (Rojo)\nDulces: %d" % count


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if not match_active:
		if Input.is_key_pressed(KEY_R):
			get_tree().reload_current_scene()
		return

	if match_timer != null and _timer_label != null:
		var rem := int(ceil(match_timer.time_left))
		_timer_label.text = "%02d:%02d" % [rem / 60, rem % 60]

	var progress: float = clamp(current_score / max_score, -1.0, 1.0)
	if _pinata_bar != null:
		_pinata_bar.value = (progress * 0.5 + 0.5) * 100.0

	if pinata == null:
		return

	var target_pos: Vector3 = Vector3(0.0, 2.5, 0.0)
	if progress < 0.0:
		target_pos = target_pos.lerp(base_pastorcitos_pos, abs(progress))
	else:
		target_pos = target_pos.lerp(base_diablitos_pos, progress)

	pinata.global_position = pinata.global_position.lerp(target_pos, pinata_move_speed * delta)

	if current_score <= -max_score:
		_end_match("pastorcitos", "¡GANAN LOS PASTORCITOS (AZUL)!\nPresiona R para jugar de nuevo")
	elif current_score >= max_score:
		_end_match("diablitos", "¡GANAN LOS DIABLITOS (ROJO)!\nPresiona R para jugar de nuevo")


## Llamado cuando un dulce entra en la piñata.
func register_candy_hit(team: String, candy_weight: float) -> void:
	if not match_active:
		return

	var normalized_team := team.to_lower()
	var direction: float = -1.0 if normalized_team in ["pastorcitos", "azul", "blue"] else 1.0
	current_score = clamp(current_score + (candy_weight * direction), -max_score, max_score)
	score_changed.emit(current_score, max_score)

	if pinata and pinata.has_method("apply_wobble"):
		pinata.apply_wobble(direction, candy_weight)


## Compatibilidad con el script de prototipo del mapa (add_points).
func add_points(team: String, amount: float) -> void:
	register_candy_hit(team, amount)


func _on_blue_goal_entered(body: Node3D) -> void:
	if match_active and body == pinata:
		_end_match("pastorcitos", "¡GANAN LOS PASTORCITOS (AZUL)!\nPresiona R para jugar de nuevo")


func _on_red_goal_entered(body: Node3D) -> void:
	if match_active and body == pinata:
		_end_match("diablitos", "¡GANAN LOS DIABLITOS (ROJO)!\nPresiona R para jugar de nuevo")


func _on_match_timer_timeout() -> void:
	if not match_active:
		return
	if current_score < 0.0:
		_end_match("pastorcitos", "¡GANAN LOS PASTORCITOS (AZUL)!\nPresiona R para jugar de nuevo")
	elif current_score > 0.0:
		_end_match("diablitos", "¡GANAN LOS DIABLITOS (ROJO)!\nPresiona R para jugar de nuevo")
	else:
		_end_match("empate", "¡EMPATE!\nPresiona R para jugar de nuevo")


func _end_match(winner_team: String, winner_message: String) -> void:
	match_active = false
	if match_timer:
		match_timer.stop()
	if _banner_panel != null and _banner_label != null:
		_banner_label.text = winner_message
		_banner_panel.visible = true
	print("FIN DE PARTIDA: ", winner_message)
	match_ended.emit(winner_team, winner_message)


func _setup_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)

	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 20.0
	top_bar.offset_top = 14.0
	top_bar.offset_right = -20.0
	top_bar.offset_bottom = 78.0
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_theme_constant_override("separation", 24)
	hud.add_child(top_bar)

	_p1_label = Label.new()
	_p1_label.text = "J1 PASTORCITO (Azul)\nDulces: 0"
	_p1_label.add_theme_color_override("font_color", Color(0.45, 0.78, 1.0))
	_p1_label.add_theme_font_size_override("font_size", 18)
	top_bar.add_child(_p1_label)

	var center_box := VBoxContainer.new()
	center_box.custom_minimum_size = Vector2(340.0, 56.0)
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_child(center_box)

	_timer_label = Label.new()
	_timer_label.text = "03:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 24)
	center_box.add_child(_timer_label)

	_pinata_bar = ProgressBar.new()
	_pinata_bar.min_value = 0.0
	_pinata_bar.max_value = 100.0
	_pinata_bar.value = 50.0
	_pinata_bar.show_percentage = false
	_pinata_bar.custom_minimum_size = Vector2(320.0, 18.0)
	center_box.add_child(_pinata_bar)

	_p2_label = Label.new()
	_p2_label.text = "J2 DIABLITO (Rojo)\nDulces: 0"
	_p2_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p2_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.45))
	_p2_label.add_theme_font_size_override("font_size", 18)
	top_bar.add_child(_p2_label)

	# Leyenda de controles en la parte inferior
	var controls := Label.new()
	controls.anchor_left = 0.0
	controls.anchor_right = 1.0
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -34.0
	controls.offset_bottom = -8.0
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.text = "J1 Pastorcito: WASD Mover | Espacio Saltar | E Lanzar Dulce | Q Golpear   •   J2 Diablito: Flechas Mover | Enter Saltar | K Lanzar Dulce | L Golpear"
	controls.add_theme_font_size_override("font_size", 14)
	hud.add_child(controls)

	# Banner de victoria oculto al inicio
	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	_banner_panel.anchor_left = 0.25
	_banner_panel.anchor_right = 0.75
	_banner_panel.anchor_top = 0.38
	_banner_panel.anchor_bottom = 0.62
	hud.add_child(_banner_panel)

	_banner_label = Label.new()
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override("font_size", 28)
	_banner_panel.add_child(_banner_label)
