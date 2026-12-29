extends Marker3D
class_name CandySpawn

const CandyPickupScript := preload("res://scripts/candy_pickup.gd")
const DULCE_RECOLECTA = preload("uid://d15t56mgcmryp")

@onready var timer: Timer = $Timer
@export var spawn_wait_time : float = 5.0

var has_slot : bool = false
var slot_idx : int

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	slot_idx = self.get_index()
	#_spawn_candy_at_slot(slot_idx)
	pass # Replace with function body.

func _process(_delta: float) -> void:
	#printt(name,global_position.y)
	pass

func _spawn_candy_at_slot(_slot_idx: int) -> void:
	#if slot_idx < 0 or slot_idx >= _spawn_markers.size():
	#	return
	#if _active_slot_candies.has(slot_idx) and is_instance_valid(_active_slot_candies[slot_idx]):
	#	return
	var candy := DULCE_RECOLECTA.instantiate()
	candy.name = "CandyPickup_%02d" % (slot_idx + 1)
	add_child(candy)
	candy.global_position = global_position
	candy.global_position.y = 1.5
	#candy.configure_spawn(slot_idx, 0.0)
	candy.collected.connect(_on_candy_collected)
	#_candies_container.add_child(candy)
	#_active_slot_candies[slot_idx] = candy

func _on_candy_collected(_slot_idx: int) -> void:
	if slot_idx < 0:
		return
	#_spawn_candy_at_slot(slot_idx)
	timer.start()
	
	#_active_slot_candies.erase(slot_idx)


func _on_timer_timeout() -> void:
	if GameSettings.match_active:
		_spawn_candy_at_slot(self.id)
	pass # Replace with function body.
