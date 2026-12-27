class_name NetLink
extends Node
## وصلة بين موبايلين على نفس الواي فاي أو الهوتسبوت، من غير إنترنت ولا سيرفر

signal got(msg: Dictionary)
signal closed

const PORT := 8787

var ws := WebSocketPeer.new()
var listener: TCPServer
var opened := false
var dead := false
var _wait := 0.0

static func local_ip() -> String:
	var other := ""
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168."):
			return ip
		if other == "" and (ip.begins_with("10.") or ip.begins_with("172.")):
			other = ip
	return other

## الكود: آخر رقمين من العنوان في 5 أرقام (أو العنوان كامل لو الشبكة مختلفة)
static func code_for(ip: String) -> String:
	var p := ip.split(".")
	if ip.begins_with("192.168."):
		return str(int(p[2]) * 256 + int(p[3])).pad_zeros(5)
	return ip

static func ip_for(code: String) -> String:
	if code.is_valid_ip_address():
		return code
	if code.length() == 5 and code.is_valid_int() and int(code) < 65536:
		return "192.168.%d.%d" % [int(code) >> 8, int(code) & 255]
	return ""

func join(code: String, role: String) -> void:
	_setup()
	if role == "host":
		listener = TCPServer.new()
		if listener.listen(PORT) != OK:
			_end.call_deferred()
		return
	var ip := ip_for(code)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--server="):
			ip = a.trim_prefix("--server=")
	if ws.connect_to_url("ws://%s:%d" % [ip, PORT]) != OK:
		_end.call_deferred()

func _setup() -> void:
	ws.inbound_buffer_size = 1 << 18
	ws.outbound_buffer_size = 1 << 18

func send(msg: Dictionary) -> void:
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))

func stop() -> void:
	dead = true
	ws.close()
	if listener:
		listener.stop()
	queue_free()

func _end() -> void:
	if not dead:
		dead = true
		closed.emit()

func _process(delta: float) -> void:
	if dead:
		return
	if listener and not opened:
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED and listener.is_connection_available():
			ws = WebSocketPeer.new()
			_setup()
			ws.accept_stream(listener.take_connection())
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			opened = true
			send({"t": "joined"})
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
