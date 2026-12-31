class_name SwitchRow
extends Button
## Settings row: a label on the left and a drawn switch, or a value pill, on the right.

var label: String = "":
	set(v):
		label = v
		queue_redraw()
## Text of the pill; "" shows a switch.
var value: String = "":
	set(v):
		value = v
		queue_redraw()
var on: bool = false:
	set(v):
		if on == v:
			return
		on = v
		if is_inside_tree() and not Save.flag("reduce_motion", false):
			var tw: Tween = create_tween()
			tw.tween_property(self, "_k", 1.0 if on else 0.0, 0.14).set_trans(Tween.TRANS_CUBIC)
		else:
			_k = 1.0 if on else 0.0
var _k: float = 0.0:
	set(v):
		_k = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(0, Ui.BUTTON_H)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb: StyleBoxFlat = Ui.box(Color(0, 0, 0, 0), 24)
		add_theme_stylebox_override(state, sb)
	add_theme_stylebox_override("focus", Ui.focus_ring(24))


func _draw() -> void:
	var y: float = size.y * 0.5
	draw_string(get_theme_default_font(), Vector2(20, y + Ui.FONT_BODY * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 300.0, Ui.FONT_BODY, Ui.TEXT)
	if value != "":
		var f: Font = Ui.bold()
		var w: float = f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.FONT_SMALL).x + 64.0
		var pill: Rect2 = Rect2(size.x - w - 16.0, y - 38.0, w, 76.0)
		draw_style_box(Ui.scratch(Ui.PANEL_HI, 38), pill)
		draw_string(f, Vector2(pill.position.x, y + Ui.FONT_SMALL * 0.35), value, HORIZONTAL_ALIGNMENT_CENTER, w, Ui.FONT_SMALL, Ui.GOLD)
		return
	var track: Rect2 = Rect2(size.x - 148.0, y - 36.0, 132.0, 72.0)
	draw_style_box(Ui.scratch(Color(0.07, 0.04, 0.22).lerp(Ui.GO, _k), 36), track)
	var knob: Vector2 = Vector2(lerpf(track.position.x + 36.0, track.end.x - 36.0, _k), y)
	draw_circle(knob + Vector2(0, 4), 28.0, Color(0, 0, 0, 0.25), true, -1.0, true)
	draw_circle(knob, 28.0, Color.WHITE.lerp(Ui.MUTED, 0.4 * (1.0 - _k)), true, -1.0, true)
