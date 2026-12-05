extends Control

signal attack_pressed

var movement_vector := Vector2.ZERO
var joystick_touch := -1
var mouse_joystick := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	var screen := get_viewport_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < screen.x * 0.46 and event.position.y > screen.y * 0.52:
				joystick_touch = event.index
				_update_move(event.position, screen)
			elif event.position.x > screen.x * 0.70 and event.position.y > screen.y * 0.60:
				attack_pressed.emit()
		elif event.index == joystick_touch:
			joystick_touch = -1
			movement_vector = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == joystick_touch:
		_update_move(event.position, screen)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.position.x < screen.x * 0.46 and event.position.y > screen.y * 0.52:
				mouse_joystick = true
				_update_move(event.position, screen)
			elif event.position.x > screen.x * 0.70 and event.position.y > screen.y * 0.60:
				attack_pressed.emit()
		else:
			mouse_joystick = false
			movement_vector = Vector2.ZERO
			queue_redraw()
	elif event is InputEventMouseMotion and mouse_joystick:
		_update_move(event.position, screen)

func _update_move(position: Vector2, screen: Vector2) -> void:
	var center := Vector2(132.0, screen.y - 132.0)
	movement_vector = ((position - center) / 62.0).limit_length(1.0)
	queue_redraw()

func _draw() -> void:
	var screen := get_viewport_rect().size
	var center := Vector2(132.0, screen.y - 132.0)
	draw_circle(center, 78.0, Color(0.05, 0.08, 0.07, 0.42))
	draw_circle(center + movement_vector * 43.0, 34.0, Color(0.85, 0.88, 0.82, 0.72))
	var attack_center := Vector2(screen.x - 128.0, screen.y - 128.0)
	draw_circle(attack_center, 66.0, Color(0.65, 0.13, 0.10, 0.82))
	draw_circle(attack_center, 58.0, Color(0.83, 0.28, 0.20, 0.9))
	draw_string(ThemeDB.fallback_font, attack_center + Vector2(-39.0, 8.0), "SALDIR", HORIZONTAL_ALIGNMENT_LEFT, 80.0, 22, Color.WHITE)
