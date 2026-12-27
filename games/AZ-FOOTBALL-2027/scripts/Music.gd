class_name Music
extends RefCounted
## أغنية اللعبة: شغالة في القوايم وبتقف وقت الماتش

static var _player: AudioStreamPlayer

static func play() -> void:
	if _player == null:
		var stream: AudioStreamWAV = load("res://audio/theme.wav")
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate) - 1
		_player = AudioStreamPlayer.new()
		_player.stream = stream
		Game.get_tree().root.add_child.call_deferred(_player)
	refresh.call_deferred()

static func refresh() -> void:
	if _player == null or not _player.is_inside_tree():
		return
	var level := float(Game.settings.get("vol_music", 60)) / 100.0
	_player.volume_db = linear_to_db(maxf(level, 0.0001))
	if level <= 0.0:
		_player.stop()
	elif not _player.playing:
		_player.play()

static func stop() -> void:
	if _player and _player.playing:
		_player.stop()
