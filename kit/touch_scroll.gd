class_name TouchScroll
extends ScrollContainer
## Vertical page that follows a finger wherever the drag starts.
## Buttons and panels stop touches by default, which leaves the page dead under them. Here they
## pass the drag on, and the page takes over once the finger has moved past the wobble of a tap.

const WOBBLE: int = 24


func _init(content: Control = null) -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_deadzone = WOBBLE
	if content != null:
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(content)


func _ready() -> void:
	pass_touches(self)


## Lets drags through every control under n. Call again after adding rows to a page on show.
static func pass_touches(n: Node) -> void:
	for c: Node in n.get_children():
		if c is Control and (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		pass_touches(c)


## Goes to a kept position once the page has its size.
func restore(at: int) -> void:
	await get_tree().process_frame
	if is_inside_tree():
		scroll_vertical = at
