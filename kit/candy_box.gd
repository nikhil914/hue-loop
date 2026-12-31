class_name CandyBox
extends StyleBox
## Raised button face: a dark lip under a rounded face with a lit top half.
## Pressed boxes draw the face lower, so the button sinks the moment it is touched.

var face: Color = Color.WHITE
var lip_color: Color = Color.BLACK
var lip: int = 12
var radius: int = 34
var down: bool = false
## Strength of the lit top half, 0..1.
var shine: float = 0.16
var edge: Color = Color(0, 0, 0, 0)

var _flat: StyleBoxFlat = StyleBoxFlat.new()


static func make(face_color: Color, pressed: bool = false, lip_h: int = 12, r: int = 34) -> CandyBox:
	var b: CandyBox = CandyBox.new()
	b.face = face_color
	b.lip_color = face_color.darkened(0.42)
	b.down = pressed
	b.lip = lip_h
	b.radius = r
	b.content_margin_left = 28
	b.content_margin_right = 28
	# The label follows the face.
	b.content_margin_top = 8 + (lip_h - 3 if pressed else 0)
	b.content_margin_bottom = 8 + (3 if pressed else lip_h)
	return b


func _draw(item: RID, rect: Rect2) -> void:
	var sink: float = lip - 3.0 if down else 0.0
	var top: Rect2 = Rect2(rect.position + Vector2(0, sink), Vector2(rect.size.x, rect.size.y - lip))
	_box(item, Rect2(rect.position + Vector2(0, sink), Vector2(rect.size.x, rect.size.y - sink)), lip_color, radius)
	_flat.border_color = edge
	_flat.set_border_width_all(6 if edge.a > 0.0 else 0)
	_box(item, top, face, radius)
	_flat.set_border_width_all(0)
	if shine > 0.0 and not down:
		var gloss: Rect2 = Rect2(top.position + Vector2(8, 6), Vector2(top.size.x - 16, top.size.y * 0.44))
		_box(item, gloss, Color(1, 1, 1, shine), maxi(radius - 8, 4))


func _box(item: RID, rect: Rect2, color: Color, r: int) -> void:
	_flat.bg_color = color
	_flat.set_corner_radius_all(r)
	_flat.draw(item, rect)
