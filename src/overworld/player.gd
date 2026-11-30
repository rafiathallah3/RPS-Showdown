extends CharacterBody2D

@export var moveSpeed: float = 200.0

var bolehBergerak: bool = true

func _physics_process(_delta: float) -> void:
	if not bolehBergerak:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var inputDirection := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = inputDirection * moveSpeed
	move_and_slide()
