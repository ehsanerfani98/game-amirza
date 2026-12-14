extends Node

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	var names := ["select", "correct", "extra_word", "wrong", "win", "shuffle", "hint"]
	for n in names:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(sfx_name: String, pitch_scale: float = 1.0) -> void:
	if not GameData.sound_enabled:
		return
	if not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.pitch_scale = pitch_scale
	p.play()
