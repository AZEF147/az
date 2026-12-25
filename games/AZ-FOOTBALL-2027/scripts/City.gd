class_name City
extends RefCounted
## مدينة النادي: الملعب والأكاديمية والتدريب والكشافين ومتجر النادي (كلها بتتطور)

# [المفتاح، الاسم، الأيقونة، المكان، الفايدة]
const PLACES := [
	["stadium", "الملعب", "stadium", Vector3(0, 3.2, 0), "دخل أكبر من كل مباراة على أرضك"],
	["academy", "أكاديمية الشباب", "person", Vector3(-13, 2.4, -3), "ناشئين أقوى أول كل موسم"],
	["training", "ملعب التدريب", "cone", Vector3(11, 1.0, 8), "التدريب الأسبوعي يرفع المعنويات أكتر"],
	["scout", "شبكة الكشافين", "binoculars", Vector3(13, 2.2, -6), "سعر أقل 4% لكل مستوى"],
	["shop", "منطقة النادي", "shirt", Vector3(-3, 2.0, -13), "دخل زيادة من القمصان والمتجر"]]
const COST := [3, 6, 10, 16, 25]

static func levels() -> Dictionary:
	var c: Dictionary = Game.career
	if not c.has("fac"):
		c.fac = {"stadium": 0, "academy": 0, "training": 0, "scout": 0, "shop": 0}
	return c.fac

static func upkeep() -> int:
	var t := 0
	for k in levels():
		t += int(levels()[k])
	return maxi(1, t * 2)

static func upgrade(key: String) -> String:
	var c: Dictionary = Game.career
	var l := int(levels()[key])
	if c.role != "manager":
		return "المدير الفني والإدارة بس اللي بيطوروا المرافق"
	if l >= 5:
		return "وصلت لأعلى مستوى"
	if c.budget < COST[l]:
		return "محتاج %d مليون" % COST[l]
	Boss.money("facilities", -COST[l])
	levels()[key] = l + 1
	Game.save()
	return "تم التطوير: المستوى %d" % (l + 1)

static func open(ui: Node, chosen := "") -> void:
	ui.screen("")
	ui.rail("club", "city")
	var bg: Control = ui.layer.get_child(0)
	var view := CityView.new()
	view.ui = ui
	view.chosen = chosen
	bg.add_child(view)
	bg.move_child(view, 1) # فوق الخلفية وتحت القوايم
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.offset_left = 112
	view.offset_top = 74
