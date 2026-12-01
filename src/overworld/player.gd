extends CharacterBody2D
## Kontrol gerak pemain 2D (WASD) untuk ruangan eksplorasi dan Chance Room.

@export var moveSpeed: float = 200.0

var bolehBergerak: bool = true


func _physics_process(_delta: float) -> void:
	if not bolehBergerak:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var arahInput := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = arahInput * moveSpeed
	move_and_slide()
