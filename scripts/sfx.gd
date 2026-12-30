extends Node
## Sound. Nothing plays until start() is called from the first tap (browsers require it).
var on := true
var started := false
var _music := AudioStreamPlayer.new()
var _voices: Array[AudioStreamPlayer] = []
var _last := {}

func _ready() -> void:
	add_child(_music)
	for i in 8:
		var v := AudioStreamPlayer.new(); add_child(v); _voices.append(v)

func start() -> void:
	if started: return
	started = true
	var m: AudioStreamOggVorbis = load("res://assets/audio/music.ogg"); m.loop = true
	_music.stream = m; _music.volume_db = -11
	if on: _music.play()

func set_on(v: bool) -> void:
	on = v
	if not started: return
	if on: _music.play()
	else:
		_music.stop()
		for p in _voices: p.stop()

func play(sound: String, pitch := 1.0, db := -7.0) -> void:
	var now := Time.get_ticks_msec()
	if not on or not started or now - int(_last.get(sound, -1000)) < 90: return
	_last[sound] = now
	for v in _voices:
		if not v.playing:
			v.stream = load("res://assets/audio/%s.wav" % sound); v.pitch_scale = pitch * randf_range(.96, 1.04); v.volume_db = db; v.play(); return
