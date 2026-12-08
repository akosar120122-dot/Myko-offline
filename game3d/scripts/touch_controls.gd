extends Control

signal attack_pressed
signal skill_pressed(skill_index: int)

var movement_vector := Vector2.ZERO
var joystick_touch := -1
var mouse_joystick := false
var joystick_center := Vector2.ZERO
var joystick_radius := 104.0
var knob_radius := 45.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_layout()

func _update_layout() -> void:
	var screen := get_viewport_rect().size
	joystick_center = Vector2(142.0, screen.y - 145.0)

func _input(event: InputEvent) -> void:
	var screen := get_viewport_rect().size
	_update_layout()
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < screen.x * 0.52 and event.position.y > screen.y * 0.48 and joystick_touch == -1:
				joystick_touch = event.index
				_update_move(event.position)
			elif event.position.x > screen.x * 0.55 and event.position.y > screen.y * 0.48:
				_handle_action(event.position, screen)
		elif event.index == joystick_touch:
			joystick_touch = -1
			movement_vector = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == joystick_touch:
		_update_move(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.position.x < screen.x * 0.52 and event.position.y > screen.y * 0.48:
				mouse_joystick = true
				_update_move(event.position)
			else:
				_handle_action(event.position, screen)
		else:
			mouse_joystick = false
			movement_vector = Vector2.ZERO
			queue_redraw()
	elif event is InputEventMouseMotion and mouse_joystick:
		_update_move(event.position)

func _handle_action(pos: Vector2, screen: Vector2) -> void:
	var attack_center := Vector2(screen.x - 112.0, screen.y - 112.0)
	if pos.distance_to(attack_center) <= 62.0:
		attack_pressed.emit()
		return
	var skill_one := Vector2(screen.x - 255.0, screen.y - 88.0)
	var skill_two := Vector2(screen.x - 260.0, screen.y - 205.0)
	if pos.distance_to(skill_one) <= 48.0:
		skill_pressed.emit(0)
	elif pos.distance_to(skill_two) <= 48.0:
		skill_pressed.emit(1)

func _update_move(position: Vector2) -> void:
	movement_vector = ((position - joystick_center) / joystick_radius).limit_length(1.0)
	queue_redraw()

func _draw() -> void:
	var screen := get_viewport_rect().size
	_update_layout()
	draw_circle(joystick_center, joystick_radius, Color(0.05, 0.08, 0.07, 0.48))
	draw_circle(joystick_center, joystick_radius - 8.0, Color(0.30, 0.35, 0.30, 0.34))
	draw_circle(joystick_center + movement_vector * (joystick_radius - knob_radius), knob_radius, Color(0.88, 0.91, 0.85, 0.86))
	var attack_center := Vector2(screen.x - 112.0, screen.y - 112.0)
	draw_circle(attack_center, 62.0, Color(0.65, 0.13, 0.10, 0.88))
	draw_circle(attack_center, 53.0, Color(0.83, 0.28, 0.20, 0.96))
	draw_string(ThemeDB.fallback_font, attack_center + Vector2(-35.0, 8.0), "SALDIR", HORIZONTAL_ALIGNMENT_LEFT, 72.0, 20, Color.WHITE)
	var skill_one := Vector2(screen.x - 255.0, screen.y - 88.0)
	var skill_two := Vector2(screen.x - 260.0, screen.y - 205.0)
	draw_circle(skill_one, 43.0, Color(0.16, 0.35, 0.78, 0.92))
	draw_circle(skill_two, 43.0, Color(0.48, 0.22, 0.72, 0.92))
	draw_string(ThemeDB.fallback_font, skill_one + Vector2(-24.0, 7.0), "SKILL 1", HORIZONTAL_ALIGNMENT_LEFT, 54.0, 15, Color.WHITE)
	draw_string(ThemeDB.fallback_font, skill_two + Vector2(-24.0, 7.0), "SKILL 2", HORIZONTAL_ALIGNMENT_LEFT, 54.0, 15, Color.WHITE)
