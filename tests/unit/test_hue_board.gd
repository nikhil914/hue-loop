extends GutTest

const LETTERS: String = "rgb"


func _board(rows: Array) -> HueBoard:
	return HueBoard.from_rows(PackedStringArray(rows), LETTERS)


func test_parses_letters_and_size() -> void:
	var b: HueBoard = _board(["rg.", "b.r"])
	assert_eq(b.w, 3)
	assert_eq(b.h, 2)
	assert_eq(b.at(Vector2i(0, 0)), 0)
	assert_eq(b.at(Vector2i(1, 0)), 1)
	assert_eq(b.at(Vector2i(2, 0)), HueBoard.EMPTY)
	assert_eq(b.at(Vector2i(0, 1)), 2)
	assert_eq(b.tiles_left(), 4)


func test_stop_count() -> void:
	assert_eq(_board(["rrr", "rrr"]).stop_count(), 10)


func test_bottom_stops_look_up() -> void:
	var b: HueBoard = _board(["rgb", "...", "..."])
	assert_eq(b.stop_line(1)[0], Vector2i(1, 2))
	assert_eq(b.first_visible(1), Vector2i(1, 0))


func test_right_stops_look_left_from_bottom_row_up() -> void:
	var b: HueBoard = _board(["r..", "...", ".g."])
	assert_eq(b.stop_line(3)[0], Vector2i(2, 2))
	assert_eq(b.first_visible(3), Vector2i(1, 2))
	assert_eq(b.first_visible(5), Vector2i(0, 0))


func test_top_stops_look_down_from_right() -> void:
	var b: HueBoard = _board(["...", "..b", "g.."])
	assert_eq(b.stop_line(6)[0], Vector2i(2, 0))
	assert_eq(b.first_visible(6), Vector2i(2, 1))
	assert_eq(b.first_visible(8), Vector2i(0, 2))


func test_left_stops_look_right_from_top() -> void:
	var b: HueBoard = _board([".r.", "...", "..g"])
	assert_eq(b.stop_line(9)[0], Vector2i(0, 0))
	assert_eq(b.first_visible(9), Vector2i(1, 0))
	assert_eq(b.first_visible(10), Vector2i(-1, -1))
	assert_eq(b.first_visible(11), Vector2i(2, 2))


func test_pin_blocks_until_neighbours_clear() -> void:
	var b: HueBoard = _board(["r#g"])
	assert_eq(b.at(Vector2i(1, 0)), HueBoard.PIN)
	b.clear_cell(Vector2i(0, 0))
	assert_eq(b.at(Vector2i(1, 0)), HueBoard.PIN)
	b.clear_cell(Vector2i(2, 0))
	assert_eq(b.at(Vector2i(1, 0)), HueBoard.EMPTY)


func test_lonely_pin_vanishes_at_start() -> void:
	var b: HueBoard = _board(["r.", ".#"])
	assert_eq(b.at(Vector2i(1, 1)), HueBoard.EMPTY)


func test_colour_counts() -> void:
	var counts: Dictionary = _board(["rrg", "b#r"]).colour_counts()
	assert_eq(counts[0], 3)
	assert_eq(counts[1], 1)
	assert_eq(counts[2], 1)
