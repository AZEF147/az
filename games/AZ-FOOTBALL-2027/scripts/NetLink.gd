class_name NetLink
extends Node
## وصلة أونلاين بين لاعبين من خلال أوضة على السيرفر

signal got(msg: Dictionary)
signal closed

const URL := "wss://az-football-rooms.az-future-studio.workers.dev"

var ws := WebSocketPeer.new()
var opened := false
var dead := false
var _wait := 0.0

static func server() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--server="):
			return a.trim_prefix("--server=")
	return URL

func join(code: String, role: String) -> void:
	ws.inbound_buffer_size = 1 << 18
	ws.outbound_buffer_size = 1 << 18
	if ws.connect_to_url("%s/room/%s?role=%s" % [server(), code, role]) != OK:
		_end.call_deferred()

func send(msg: Dictionary) -> void:
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))

func stop() -> void:
	dead = true
	ws.close()
	queue_free()

func _end() -> void:
	if not dead:
		dead = true
		closed.emit()

func _process(delta: float) -> void:
	if dead:
		return
	ws.poll()
	var state := ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		opened = true
	while ws.get_available_packet_count() > 0 and not dead:
		var d = JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if d is Dictionary:
			got.emit(d)
	if state == WebSocketPeer.STATE_CLOSED:
		_end()
	elif not opened:
		_wait += delta
		if _wait > 12.0:
			_end()
