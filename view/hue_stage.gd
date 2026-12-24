class_name HueStage
extends Control
## What the game view needs from a board drawer. HueStage2D draws the flat 1.1.0 board,
## HueStage3D the workbench. The view owns the game, its clock and all input.

var game: HueGame
var colors: PackedColorArray
var pin_color: Color
## Fraction of the current belt step, 0..1, set by HueView each frame.
var frac: float = 0.0
var symbols_on_tiles: bool = false
var aim_lines: bool = true
var reduce_motion: bool = false
## The fast belt wipes a tile every few frames, so effects run shorter and lighter.
var fast: bool = false


## How long a wiped tile takes to clear. Reduce motion fades it in place.
static func wipe_seconds(calm: bool, quick: bool) -> float:
	if calm:
		return Ui.FAST
	return 0.16 if quick else 0.26


## Size of a wiped tile over its clear, 0..1: a quick punch up, then gone.
static func punch(k: float) -> float:
	if k < 0.24:
		return 1.0 + 0.16 * sin(k / 0.24 * PI * 0.5)
	var rest: float = (k - 0.24) / 0.76
	return 1.16 * (1.0 - rest * rest)


## Screen rect of a cell, in this control's coordinates.
func cell_rect(_c: Vector2i) -> Rect2:
	return Rect2()


func cell_center(c: Vector2i) -> Vector2:
	return cell_rect(c).get_center()


## True while an effect is still playing.
func is_busy() -> bool:
	return false


func add_wipe(_c: Vector2i, _colour: int) -> void:
	pass


func add_pin_pop(_c: Vector2i) -> void:
	pass


func win_burst(_text: String) -> void:
	pass


## A roller just left a lane or the tray.
func on_launch(_r: HueGame.Roller) -> void:
	pass


## A riding roller wiped a tile; n counts its wipes this lap.
func on_roller_wipe(_r: HueGame.Roller, _n: int) -> void:
	pass


## Name plate for a cleaned picture. It fades in once the last tile is gone and keeps its size.
static func draw_stamp(ci: CanvasItem, text: String, center: Vector2, area: Vector2, age: float) -> void:
	var a: float = clampf((age - 0.4) / Ui.FAST, 0.0, 1.0)
	var fs: int = int(minf(area.x / 11.0, Ui.FONT_BIG))
	var plate: Vector2 = Vector2(fs * 8.4, fs * 1.5)
	center.y = minf(center.y, area.y - plate.y * 0.5 - 4.0)
	var sb: StyleBoxFlat = Ui.box(Color(Ui.BG, 0.94 * a), int(plate.y * 0.5))
	sb.border_color = Color(Ui.GOOD, a)
	sb.set_border_width_all(4)
	ci.draw_style_box(sb, Rect2(center - plate * 0.5, plate))
	ci.draw_string(HueArt.bold_font(), Vector2(center.x - plate.x * 0.5, center.y + fs * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, plate.x, fs, Color(Ui.GOOD, a))


## The view swapped in a fresh game (restart).
func reset_game(g: HueGame) -> void:
	game = g
	queue_redraw()
