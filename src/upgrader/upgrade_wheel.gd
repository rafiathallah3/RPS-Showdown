extends Control

signal putaran_selesai

@export var radius: float = 128.0
@export var win_col: Color = Color(0.2, 0.82, 0.38, 1.0)
@export var lose_col: Color = Color(0.82, 0.22, 0.24, 1.0)
@export var rim_col: Color = Color(0.1, 0.11, 0.15, 1.0)
@export var spin_time: float = 3.0

@onready var pivot_jarum: Control = get_node_or_null("PointerPivot") as Control
@onready var label_peluang: Label = get_node_or_null("ChanceLabel") as Label

var peluang_menang: float = 0.0:
	set(nilai):
		peluang_menang = clampf(nilai, 0.0, 1.0)
		if is_node_ready() and label_peluang != null:
			label_peluang.text = "%.1f%%" % (peluang_menang * 100.0)
		queue_redraw()

var sedang_berputar: bool = false


func _ready() -> void:
	_pusatkan_pivot()
	resized.connect(_pusatkan_pivot)
	if label_peluang != null:
		label_peluang.text = "%.1f%%" % (peluang_menang * 100.0)


func _pusatkan_pivot() -> void:
	if pivot_jarum != null:
		pivot_jarum.position = size * 0.5


func _draw() -> void:
	var pusat := size * 0.5
	draw_circle(pusat, radius + 6.0, rim_col)
	draw_circle(pusat, radius, lose_col)

	if peluang_menang >= 1.0:
		draw_circle(pusat, radius, win_col)
	elif peluang_menang > 0.0:
		_gambar_irisan_pie(pusat, radius, -PI * 0.5, -PI * 0.5 + TAU * peluang_menang, win_col)

	draw_circle(pusat, radius * 0.36, rim_col)


func _gambar_irisan_pie(pusat: Vector2, r: float, sudut_awal: float, sudut_akhir: float, warna: Color) -> void:
	var titik := PackedVector2Array([pusat])
	var langkah := maxi(16, int((sudut_akhir - sudut_awal) / TAU * 72))
	for i in range(langkah + 1):
		var t := float(i) / float(langkah)
		var sudut := lerpf(sudut_awal, sudut_akhir, t)
		titik.append(pusat + Vector2(cos(sudut), sin(sudut)) * r)
	draw_colored_polygon(titik, warna)


func putar_hasil(hasil_roll: float, menang: bool) -> void:
	if sedang_berputar or pivot_jarum == null:
		return

	sedang_berputar = true
	pivot_jarum.rotation = fposmod(pivot_jarum.rotation, TAU)

	var sudut_menang := TAU * peluang_menang
	var batas := 0.03
	var sudut_henti := hasil_roll * TAU

	if peluang_menang <= 0.0:
		sudut_henti = clampf(sudut_henti, batas, TAU - batas)
	elif peluang_menang < 1.0:
		if menang:
			sudut_henti = clampf(sudut_henti, batas, maxf(batas, sudut_menang - batas))
		else:
			sudut_henti = clampf(sudut_henti, minf(sudut_menang + batas, TAU - batas), TAU - batas)

	var rotasi_target := TAU * randi_range(5, 7) + sudut_henti

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUART)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(pivot_jarum, "rotation", rotasi_target, spin_time)
	await tween.finished
	sedang_berputar = false
	putaran_selesai.emit()

