extends GutTest


func test_button_press_goes_back_once() -> void:
	for start: int in [1000, 3000, 5000]:
		var gate: BackGate = BackGate.new()
		assert_true(gate.request(start))
		gate.key(true, start + 1)
		gate.key(false, start + 90)
		assert_false(gate.request(start + 91))


func test_key_event_may_come_first_and_the_press_may_be_long() -> void:
	var gate: BackGate = BackGate.new()
	for start: int in [1000, 4000, 7000]:
		gate.key(true, start)
		assert_true(gate.request(start + 1))
		assert_false(gate.request(start + 900))
		gate.key(false, start + 901)


func test_repeated_button_presses_each_count() -> void:
	var gate: BackGate = BackGate.new()
	var went: int = 0
	for i: int in 6:
		var t: int = 1000 + i * 400
		went += int(gate.request(t))
		gate.key(true, t + 1)
		gate.key(false, t + 80)
		went += int(gate.request(t + 81))
	assert_eq(went, 6)


func test_swipes_each_count() -> void:
	var gate: BackGate = BackGate.new()
	for t: int in [1000, 1500, 2000, 9000]:
		assert_true(gate.request(t))


func test_key_only_presses_each_count() -> void:
	var gate: BackGate = BackGate.new()
	for t: int in [1000, 2000, 3000]:
		gate.key(true, t)
		assert_true(gate.request(t + 1))
		gate.key(false, t + 80)
