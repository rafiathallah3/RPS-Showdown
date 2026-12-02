class_name BossNpc
extends Interactable
## Karakter boss yang berdiri di ruangan boss. Sprite = sheet overworld boss (format sama dengan pemain).
## Tekan E di dekatnya untuk bicara; ruangan (RoomBoss) yang menjalankan dialog lalu duel.

const PlayerScript := preload("res://src/overworld/player.gd")

var idBos: String = ""
var _sprite: AnimatedSprite2D
var _tanda: Label


func _ready() -> void:
	prompt_text = "Talk"
	super._ready()
	var zona := CollisionShape2D.new()           # jarak bicara
	var lingkar := CircleShape2D.new()
	lingkar.radius = 58.0
	zona.shape = lingkar
	add_child(zona)

	var badan := StaticBody2D.new()                # supaya pemain tidak menembus boss
	var bentuk := CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(30, 18)
	bentuk.shape = kotak
	badan.add_child(bentuk)
	add_child(badan)

	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(2, 2)
	_sprite.position = Vector2(0, -16)
	add_child(_sprite)
	if GameState.DATA_BOS.has(idBos):
		_sprite.sprite_frames = PlayerScript.buatFrames(GameState.DATA_BOS[idBos]["sheet"])
		_sprite.play("idle_down")

	_tanda = Label.new()                            # tanda "!" sebelum duel
	_tanda.text = "!"
	_tanda.add_theme_font_override("font", preload("res://assets/ui/main_menu/pixel_font_x3.fnt"))
	_tanda.add_theme_font_size_override("font_size", 36)
	_tanda.add_theme_color_override("font_color", Color(0.92, 0.22, 0.22))
	_tanda.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.06))
	_tanda.add_theme_constant_override("outline_size", 8)
	_tanda.position = Vector2(-8, -96)
	_tanda.visible = false
	add_child(_tanda)


func interact(_player: Node2D, room: Node) -> void:
	if room.has_method("mulaiBicara"):
		room.mulaiBicara()


## Boss siap bertarung: tanda "!" melompat + sprite sedikit menghentak.
func tantang() -> void:
	is_interactable = false
	set_highlighted(false)
	_tanda.visible = true
	_tanda.scale = Vector2(0.2, 0.2)
	_tanda.pivot_offset = Vector2(8, 24)
	var t := create_tween()
	t.tween_property(_tanda, "scale", Vector2(1.3, 1.3), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_tanda, "scale", Vector2.ONE, 0.1)
	var t2 := create_tween()
	t2.tween_property(_sprite, "scale", Vector2(2.3, 1.75), 0.08)
	t2.tween_property(_sprite, "scale", Vector2(2, 2), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
