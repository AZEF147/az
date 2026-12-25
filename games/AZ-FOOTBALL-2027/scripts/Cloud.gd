class_name Cloud
extends RefCounted
## سيرفر اللعبة المجاني (Cloudflare): أخبار، ترتيب عالمي، ونسخة احتياطية

const URL := "https://az-football-api.az-future-studio.workers.dev"

static func call_api(host: Node, path: String, body: Variant, done: Callable) -> void:
	var req := HTTPRequest.new()
	req.timeout = 12.0
	host.add_child(req)
	req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, raw: PackedByteArray):
		req.queue_free()
		var data = JSON.parse_string(raw.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
		done.call(data if code == 200 and data is Dictionary else {}))
	var err := req.request(URL + path) if body == null else req.request(URL + path, ["content-type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		req.queue_free()
		done.call({})

static func player_id() -> String:
	if not Game.settings.has("cloud_id"):
		var c := Crypto.new()
		Game.settings.cloud_id = c.generate_random_bytes(16).hex_encode()
		Game.save_settings()
	return Game.settings.cloud_id

static func score() -> Dictionary:
	var c: Dictionary = Game.career
	var rec: Array = c.get("record", [0, 0, 0])
	var me_player: bool = c.role == "player"
	var goals: int = Game.me().get("goals", 0) if me_player else 0
	var titles: int = c.get("titles", []).size()
	var who: String = Game.me().name if me_player else str(c.get("name", "المدرب"))
	return {"id": player_id(), "name": who, "role": c.role, "club": Game.my_club().name,
		"points": int(rec[0]) * 3 + int(rec[1]) + titles * 50 + goals * 2, "goals": goals, "titles": titles}

static func pack_career() -> String:
	Game.save()
	return Marshalls.variant_to_base64(Game.career)

static func unpack_career(data: String) -> bool:
	var d = Marshalls.base64_to_variant(data) # من غير كائنات
	if not (d is Dictionary and d.has("role") and d.has("squad")):
		return false
	var f := FileAccess.open(Game.SAVE, FileAccess.WRITE)
	f.store_var(d)
	f.close()
	return Game.load_career()
