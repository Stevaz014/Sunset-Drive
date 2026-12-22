class_name AudioSynth
extends Node

const SAMPLE_RATE := 22050.0

var engine_player: AudioStreamPlayer
var engine_playback: AudioStreamGeneratorPlayback
var sfx_player: AudioStreamPlayer
var sfx_playback: AudioStreamGeneratorPlayback

var phase := 0.0
var speed_ratio := 0.0
var engine_active := false
var muted := false

# Short SFX queue: {"freq": float, "end_freq": float, "dur": float, "t": float, "vol": float}
var active_sfx: Array[Dictionary] = []


func _ready() -> void:
	engine_player = AudioStreamPlayer.new()
	var eng_gen := AudioStreamGenerator.new()
	eng_gen.mix_rate = SAMPLE_RATE
	eng_gen.buffer_length = 0.1
	engine_player.stream = eng_gen
	engine_player.volume_db = -12.0
	add_child(engine_player)
	engine_player.play()
	engine_playback = engine_player.get_stream_playback()

	sfx_player = AudioStreamPlayer.new()
	var sfx_gen := AudioStreamGenerator.new()
	sfx_gen.mix_rate = SAMPLE_RATE
	sfx_gen.buffer_length = 0.1
	sfx_player.stream = sfx_gen
	sfx_player.volume_db = -6.0
	add_child(sfx_player)
	sfx_player.play()
	sfx_playback = sfx_player.get_stream_playback()


func set_engine(ratio: float, active: bool) -> void:
	speed_ratio = clampf(ratio, 0.0, 1.2)
	engine_active = active


func toggle_mute() -> bool:
	muted = not muted
	return muted


func play_countdown(go: bool) -> void:
	if go:
		_push_sfx(880.0, 880.0, 0.28, 0.25)
	else:
		_push_sfx(440.0, 440.0, 0.14, 0.2)


func play_checkpoint() -> void:
	_push_sfx(523.25, 783.99, 0.25, 0.22)


func play_near_miss() -> void:
	_push_sfx(580.0, 960.0, 0.14, 0.18)


func play_crash() -> void:
	_push_sfx(140.0, 38.0, 0.30, 0.30)


func _push_sfx(f0: float, f1: float, dur: float, vol: float) -> void:
	if muted:
		return
	active_sfx.append({"f0": f0, "f1": f1, "dur": dur, "t": 0.0, "vol": vol, "p": 0.0})


func _process(_delta: float) -> void:
	_fill_engine()
	_fill_sfx()


func _fill_engine() -> void:
	if engine_playback == null:
		return
	var frames := engine_playback.get_frames_available()
	if frames <= 0:
		return
	var freq := 46.0 + speed_ratio * 130.0
	var inc := freq / SAMPLE_RATE
	var amp := 0.18 + speed_ratio * 0.15 if (engine_active and not muted) else 0.0
	for _i in range(frames):
		phase = fmod(phase + inc, 1.0)
		var saw := (phase * 2.0 - 1.0) * 0.65 + sin(phase * TAU * 2.0) * 0.35
		var s := saw * amp
		engine_playback.push_frame(Vector2(s, s))


func _fill_sfx() -> void:
	if sfx_playback == null:
		return
	var frames := sfx_playback.get_frames_available()
	if frames <= 0:
		return
	var dt := 1.0 / SAMPLE_RATE
	for _i in range(frames):
		var mix := 0.0
		for idx in range(active_sfx.size() - 1, -1, -1):
			var fx: Dictionary = active_sfx[idx]
			fx["t"] += dt
			if fx["t"] >= fx["dur"]:
				active_sfx.remove_at(idx)
				continue
			var u: float = fx["t"] / fx["dur"]
			var f: float = lerpf(fx["f0"], fx["f1"], u)
			fx["p"] = fmod(fx["p"] + f * dt, 1.0)
			var env: float = (1.0 - u) * float(fx["vol"])
			mix += sin(fx["p"] * TAU) * env
		mix = clampf(mix, -0.8, 0.8)
		sfx_playback.push_frame(Vector2(mix, mix))
