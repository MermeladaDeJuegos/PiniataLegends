extends RigidBody3D

var duenio : Player

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	
	if position.y < -3:
		call_deferred("queue_free")
		
	pass
