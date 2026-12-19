extends GutTest


func test_hit_stop_pauses_effects_only_briefly() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.hit_stop(0.5)
	assert_almost_eq(c.advance(0.05), 0.0, 0.0001)
	assert_true(c.stopped())
	assert_almost_eq(c.advance(0.05), 0.01, 0.0001, "capped at 90 ms")
	assert_false(c.stopped())
	assert_almost_eq(c.advance(0.016), 0.016, 0.0001)


func test_trauma_decays_and_shake_is_squared() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.add_trauma(0.4)
	c.add_trauma(0.4)
	assert_almost_eq(c.trauma, 0.8, 0.0001)
	c.add_trauma(0.9)
	assert_almost_eq(c.trauma, 1.0, 0.0001)
	for i: int in 60:
		c.advance(1.0 / 30.0)
	assert_almost_eq(c.trauma, 0.0, 0.0001)
	assert_eq(c.shake(), Vector3.ZERO)
	c.add_trauma(0.5)
	c.advance(0.1)
	var s: Vector3 = c.shake()
	assert_lte(absf(s.x), c.trauma * c.trauma + 0.0001)


func test_reduce_motion_and_shake_off() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.reduce_motion = true
	c.hit_stop(0.08)
	c.add_trauma(1.0)
	assert_almost_eq(c.advance(0.02), 0.02, 0.0001)
	assert_eq(c.shake(), Vector3.ZERO)
	var d: EffectsClock = EffectsClock.new()
	d.shake_scale = EffectsClock.shake_scale_for("off")
	d.add_trauma(1.0)
	assert_eq(d.shake(), Vector3.ZERO)
	assert_almost_eq(EffectsClock.shake_scale_for("low"), 0.5, 0.0001)
