extends CharacterBody2D

@export var moveSpeed: float = 200.0

func _physics_process(_delta: float) -> void:
	var inputDirection := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = inputDirection * moveSpeed
	move_and_slide()
