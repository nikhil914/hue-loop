class_name NavBar
extends PanelContainer
## Bottom tabs. The open tab stands up on its own plate.


## items: [[id, icon, label, callable], ...]
static func make(items: Array, current: String, bottom: int) -> NavBar:
	var bar: NavBar = NavBar.new()
	var sb: StyleBoxFlat = Ui.box(Ui.PANEL_LOW, 44)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.border_width_top = 3
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12 + bottom
	bar.add_theme_stylebox_override("panel", sb)
	var row: HBoxContainer = Ui.hbox(8)
	for it: Array in items:
		var b: NavTab = NavTab.new()
		b.icon_name = it[1]
		b.label = it[2]
		b.on = str(it[0]) == current
		b.accessibility_name = "%s%s" % [it[2], ", open" if b.on else ""]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 144)
		var go: Callable = it[3]
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			Sfx.haptic("tick")
			go.call())
		row.add_child(b)
	bar.add_child(row)
	return bar


class NavTab:
	extends Button
	var icon_name: String = ""
	var label: String = ""
	var on: bool = false

	func _init() -> void:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", Ui.focus_ring())

	func _draw() -> void:
		var down: bool = get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
		var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.36)
		if on:
			draw_style_box(Ui.scratch(Ui.PANEL_HI, 32), Rect2(Vector2(4, 0), size - Vector2(8, 0)))
		elif down:
			draw_style_box(Ui.scratch(Color(1, 1, 1, 0.08), 32), Rect2(Vector2(4, 0), size - Vector2(8, 0)))
		var r: float = 38.0 if on else 32.0
		IconButton.draw_icon(self, icon_name, c, r, Ui.GOLD if on else Ui.MUTED, maxf(5.0, r * 0.2))
		draw_string(Ui.bold(), Vector2(0, size.y - 20.0), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.FONT_TINY, Ui.TEXT if on else Ui.MUTED)
