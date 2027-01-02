class_name Update
extends RefCounted
## بيسأل ملف update.json: لو فيه نسخة أحدث يظهر رسالة تبعت اللاعب لصفحة اللعبة على فيسبوك.
## علشان تعلن تحديث: غيّر رقم version في update.json (بعد ما تنزّله على الصفحة).

const URL := "https://raw.githubusercontent.com/AZEF147/az/az-football-stage1/games/AZ-FOOTBALL-2027/update.json"
const PAGE := "https://www.facebook.com/search/pages?q=Az%20football%202027"

static var _asked := false

static func newer(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q:
			return p > q
	return false

static func check(host: Node, status: Label = null) -> void:
	if status == null and (_asked or "--shots" in OS.get_cmdline_user_args()):
		return
	_asked = true
	var http := HTTPRequest.new()
	http.timeout = 10.0
	host.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			_asked = false # مفيش نت: نجرب تاني لما يرجع للقايمة
			if is_instance_valid(status):
				status.text = "مفيش اتصال، جرّب تاني"
			return
		var data = JSON.parse_string(body.get_string_from_utf8())
		if data is Dictionary and newer(str(data.get("version", "")), str(ProjectSettings.get_setting("application/config/version"))):
			popup(host, data)
		elif is_instance_valid(status):
			status.text = "انت على أحدث نسخة")
	if http.request(URL) != OK:
		http.queue_free()
		_asked = false

static func popup(host: Node, data: Dictionary) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	host.add_child(layer)
	var shade := ColorRect.new()
	shade.theme = host.theme
	shade.color = Color(0, 0, 0, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 620
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	var say := func(t: String, size: int):
		var l := Label.new()
		l.text = t
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", size)
		box.add_child(l)
	say.call("فيه تحديث جديد! (%s)" % str(data.get("version", "")), 38)
	say.call(str(data.get("message", "نزّله من صفحة Az football 2027 على فيسبوك")), 24)
	var link := str(data.get("url", PAGE))
	if not link.begins_with("https://www.facebook.com/") and not link.begins_with("https://facebook.com/"):
		link = PAGE # صفحة فيسبوك بس
	for item in [["افتح صفحة اللعبة على فيسبوك", func(): OS.shell_open(link)], ["بعدين", func(): layer.queue_free()]]:
		var b := Button.new()
		b.text = item[0]
		b.custom_minimum_size.y = 64
		b.pressed.connect(item[1])
		box.add_child(b)
