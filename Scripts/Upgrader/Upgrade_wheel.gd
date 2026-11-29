extends Control

signal spin_finished 

@export var radius: float = 128.0
@export var win_col: Color = Color(0.2, 0.82, 0.38, 1.0)
@export var lose_col: Color = Color(0.82, 0.22, 0.24, 1.0)
@export var rim_col: Color = Color(0.1, 0.11, 0.15, 1.0)
@export var spin_time: float = 3.0 

@onready var pointer_pivot: Control = $PointerPivot
@onready var chance_label: Label = $ChanceLabel 

var win_chance: float = 0.0: 
	set(value): 
		win_chance = clampf(value, 0.0, 1.0)
		if is_node_ready(): 
			chance_label.text = "%.1f%%" % (win_chance * 100.0)
		queue_redraw() 

var is_spin: bool = false 

func _ready() -> void: 
	pointer_pivot.position = size * 0.5
	chance_label.text = "0.0%"
	
func _draw() -> void: 
	var center := size * 0.5 
	draw_circle(center, radius + 6.0, rim_col)
	draw_circle(center, radius, lose_col)
	
	if win_chance >= 1.0: 
		draw_circle(center, radius, win_col)
	elif win_chance > 0.0: 
		draw_pie_slice(center, radius, -PI * 0.5, -PI * 0.5 + TAU * win_chance, win_col)
	
	draw_circle(center, radius * 0.36, rim_col)
	
func draw_pie_slice(center: Vector2, r: float, start_angle: float, end_angle: float, color: Color) -> void: 
	var points := PackedVector2Array([center])
	var steps := maxi(16, int((end_angle - start_angle) / TAU * 72))
	for i in range(steps + 1): 
		var t := float(i) / float(steps)
		var angle := lerpf(start_angle, end_angle, t)
		points.append(center + Vector2(cos(angle), sin(angle)) *r)
	draw_colored_polygon(points, color)
	
func spin_result(roll: float, won: bool) -> void: 
	if is_spin: 
		return 
	
	is_spin = true 
	pointer_pivot.rotation = fposmod(pointer_pivot.rotation, TAU)
	
	var win_angle := TAU * win_chance
	var margin := 0.03
	var land_angle := roll * TAU
	
	if win_chance < 1.0: 
		if won: 
			land_angle = clampf(land_angle, margin, maxf(margin, win_angle - margin))
		else: 
			land_angle = clampf(land_angle, minf(win_angle + margin, TAU - margin), TAU - margin)
	
	var target_rotation := TAU * randi_range(5, 7) + land_angle
	
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUART)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(pointer_pivot, "rotation", target_rotation, spin_time)
	await tween.finished
	is_spin = false
	spin_finished.emit()
			
	
	
