extends Node
## Short synthesised tones and haptic pulses. Both respect the saved settings.

const MIX_RATE: int = 22050
const VOLUME_DB: float = -10.0
const PLAYERS: int = 6
## name: [start Hz, end Hz, seconds]
const TONES: Dictionary = {
	"tap": [720.0, 640.0, 0.05],
	"good": [520.0, 880.0, 0.12],
	"bad": [220.0, 140.0, 0.18],
	"win": [440.0, 1320.0, 0.45],
	"lose": [330.0, 110.0, 0.5],
	"coin": [990.0, 1480.0, 0.08],
	"warn": [660.0, 620.0, 0.14],
	"star": [880.0, 1175.0, 0.12],
	"pop": [600.0, 300.0, 0.08],
}
## Haptic patterns: [ms per pulse, amplitude 0..1, pulses, seconds between pulses]. Never over 30 ms.
const HAPTICS: Dictionary = {
	"tick": [12, 0.35, 1, 0.0],
	"select": [15, 0.5, 1, 0.0],
	"thud": [25, 0.8, 1, 0.0],
	"success": [12, 0.5, 3, 0.07],
	"error": [20, 0.7, 2, 0.09],
}
const MAX_PULSE_MS: int = 30
const PITCH_SPREAD: float = 0.03

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	for key: String in TONES:
		var t: Array = TONES[key]
		_streams[key] = _make_tone(float(t[0]), float(t[1]), float(t[2]))
	for i: int in PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)


## Plays a tone. Repeats get a small random pitch spread so they never sound stamped out.
func play(name: String, pitch: float = 1.0) -> void:
	if not Save.sound_on() or not _streams.has(name):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = clampf(pitch * randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD), 0.25, 4.0)
	p.play()


## Pitch n semitones up, for chains: one step per hit, capped at an octave.
static func semitone(n: int) -> float:
	return pow(2.0, clampi(n, 0, 12) / 12.0)


## Plays a named haptic pattern when vibration is on.
func haptic(name: String) -> void:
	if not Save.haptics_on() or not HAPTICS.has(name):
		return
	var h: Array = HAPTICS[name]
	var ms: int = mini(int(h[0]), MAX_PULSE_MS)
	var amp: float = float(h[1])
	_pulse(ms, amp)
	for k: int in range(1, int(h[2])):
		get_tree().create_timer(float(h[3]) * k).timeout.connect(_pulse.bind(ms, amp))


func _pulse(ms: int, amp: float) -> void:
	Input.vibrate_handheld(ms, amp)


func _make_tone(from_hz: float, to_hz: float, seconds: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * seconds)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i: int in count:
		var k: float = float(i) / float(count)
		var hz: float = lerpf(from_hz, to_hz, k)
		phase += TAU * hz / MIX_RATE
		var env: float = minf(1.0, k * 40.0) * (1.0 - k)
		var s: float = (sin(phase) * 0.7 + signf(sin(phase)) * 0.15) * env
		# Soft click on top of the body tone for the first few milliseconds.
		var tick: float = float(i) / MIX_RATE
		if tick < 0.008:
			s += sin(float(i) * 12.9898) * 0.22 * (1.0 - tick / 0.008)
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = bytes
	return wav
