extends CharacterBody2D

@export var kecepatanGerak: float = 180.0

var bolehBergerak: bool = true
var arahHadap: Vector2 = Vector2.DOWN

@onready var penandaArah: ColorRect = $PenandaArah

func _physics_process(_delta: float) -> void:
	if not bolehBergerak:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var arah := ambilInputGerak()
	velocity = arah * kecepatanGerak
	move_and_slide()

	if arah != Vector2.ZERO:
		arahHadap = arah
		perbaruiPenandaArah()

func ambilInputGerak() -> Vector2:
	var kiri := Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A)
	var kanan := Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D)
	var atas := Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W)
	var bawah := Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S)

	var gerakX := int(kanan) - int(kiri)
	var gerakY := int(bawah) - int(atas)

	return Vector2(gerakX, gerakY).normalized()

func perbaruiPenandaArah() -> void:
	if penandaArah == null:
		return
	penandaArah.position = Vector2(-4, -4) + arahHadap * 10.0
