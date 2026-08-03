extends Node

var enabled: bool = true
var volume_db: float = -10.0
var _streams: Dictionary = {}

func _ready() -> void:
	_build_streams()

func _build_streams() -> void:
	_streams["birth"] = _make_tone(520.0, 0.08, 0.25)
	_streams["death"] = _make_tone(180.0, 0.14, 0.35)
	_streams["disaster"] = _make_tone(90.0, 0.22, 0.45)
	_streams["tool"] = _make_tone(760.0, 0.04, 0.15)
	_streams["building"] = _make_tone(420.0, 0.1, 0.3)
	_streams["trade"] = _make_tone(640.0, 0.07, 0.22)

func play_event(event_id: String) -> void:
	if not enabled or not _streams.has(event_id):
		return
	var player := AudioStreamPlayer.new()
	player.stream = _streams[event_id]
	player.volume_db = volume_db
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)

func set_enabled(value: bool) -> void:
	enabled = value

func _make_tone(freq: float, duration: float, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var sample_count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in sample_count:
		var t: float = float(i) / float(sample_rate)
		var envelope: float = 1.0 - (t / duration)
		var sample: float = sin(TAU * freq * t) * volume * envelope
		var value: int = int(clampf(sample, -1.0, 1.0) * 32767.0)
		data[i * 2] = value & 0xFF
		data[i * 2 + 1] = (value >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream
