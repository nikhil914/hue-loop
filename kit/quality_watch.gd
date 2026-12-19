class_name QualityWatch
extends RefCounted
## Watches play-screen frame times for the Auto graphics level. Judges the 90th percentile over
## a rolling window, never the average. Steps down one level after 3 s of slow frames, never
## steps up during a session, and on Saver offers the Simple board once (never switches silently).

const LEVELS: PackedStringArray = ["high", "balanced", "saver"]
const WINDOW: int = 180
const WARMUP: float = 2.0
const STEP_MS: float = 20.0
const STEP_AFTER: float = 3.0
const SAVER_MS: float = 33.0
const SAVER_AFTER: float = 5.0
const CHECK_EVERY: int = 15

var level: int = 0
var offered: bool = false

var _ms: PackedFloat32Array = PackedFloat32Array()
var _scratch: PackedFloat32Array = PackedFloat32Array()
var _head: int = 0
var _count: int = 0
var _warm: float = WARMUP
var _slow_for: float = 0.0
var _frames: int = 0
var _elapsed: float = 0.0


func _init(start_level: String = "high", already_offered: bool = false) -> void:
	level = maxi(0, LEVELS.find(start_level))
	offered = already_offered
	_ms.resize(WINDOW)
	_scratch.resize(WINDOW)


func level_name() -> String:
	return LEVELS[level]


## Call after a scene or stage change: the first seconds are ignored.
func restart(warmup: float = WARMUP) -> void:
	_warm = warmup
	_count = 0
	_head = 0
	_slow_for = 0.0
	_frames = 0
	_elapsed = 0.0


## Feeds one frame. Returns "step_down", "offer_simple" or "".
func push(frame_seconds: float) -> String:
	if _warm > 0.0:
		_warm -= frame_seconds
		return ""
	_ms[_head] = frame_seconds * 1000.0
	_head = (_head + 1) % WINDOW
	_count = mini(_count + 1, WINDOW)
	_frames += 1
	_elapsed += frame_seconds
	if _frames < CHECK_EVERY or _count < CHECK_EVERY * 4:
		return ""
	var dt: float = _elapsed
	_frames = 0
	_elapsed = 0.0
	var p90: float = percentile(0.9)
	var limit: float = STEP_MS if level < LEVELS.size() - 1 else SAVER_MS
	if p90 <= limit:
		_slow_for = 0.0
		return ""
	_slow_for += dt
	if level < LEVELS.size() - 1:
		if _slow_for >= STEP_AFTER:
			level += 1
			restart(1.0)
			return "step_down"
	elif not offered and _slow_for >= SAVER_AFTER:
		offered = true
		return "offer_simple"
	return ""


func percentile(q: float) -> float:
	if _count == 0:
		return 0.0
	for i: int in _count:
		_scratch[i] = _ms[i]
	for i: int in range(_count, WINDOW):
		_scratch[i] = INF
	_scratch.sort()
	return _scratch[clampi(int(ceil(q * _count)) - 1, 0, _count - 1)]
