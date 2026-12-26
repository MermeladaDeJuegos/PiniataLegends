extends Node3D
class_name DulceRecolecta

var IsCandyCollected : bool = false
signal	collected

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body is Player:
		body.resortera._carga_resortera(self)
		IsCandyCollected = true
		collected.emit(self)
		
	
	pass # Replace with function body.
