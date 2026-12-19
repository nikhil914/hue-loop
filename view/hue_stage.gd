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
func on_launch() -> void:
	pass


## A riding roller wiped a tile; n counts its wipes this lap.
func on_roller_wipe(_r: HueGame.Roller, _n: int) -> void:
	pass


## The view swapped in a fresh game (restart).
func reset_game(g: HueGame) -> void:
	game = g
	queue_redraw()
