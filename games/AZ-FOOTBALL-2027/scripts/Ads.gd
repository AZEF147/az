class_name Ads
extends RefCounted
## إعلان بمكافأة (AdMob): اللاعب يختار يتفرج عشان يضاعف المكافأة
## TEST = false: الوحدة الحقيقية. خليها true وإنت بتجرب كتير.
## ومتضغطش على إعلاناتك بنفسك عشان الحساب ما يتقفلش.

const TEST := false
const UNIT := "ca-app-pub-7003615921265819/3614677765"
const TEST_UNIT := "ca-app-pub-3940256099942544/5224354917"

static var _plugin: Object = null
static var _on_reward := Callable()

static func start() -> void:
	if _plugin or not Engine.has_singleton("AzAds"):
		return
	_plugin = Engine.get_singleton("AzAds")
	_plugin.connect("closed", _closed)
	_plugin.start(TEST_UNIT if TEST else UNIT)

## الإعلانات شغالة في نسخة الأندرويد بس
static func available() -> bool:
	return _plugin != null

static func ready() -> bool:
	return _plugin != null and _plugin.isReady()

static func show(on_reward: Callable) -> bool:
	if not ready():
		if _plugin:
			_plugin.retry()
		return false
	_on_reward = on_reward
	_plugin.show()
	return true

static func _closed(earned: bool) -> void:
	var cb := _on_reward
	_on_reward = Callable()
	if earned and cb.is_valid():
		cb.call_deferred()

# ---------- المكافآت اللي ينفع تتضاعف ----------
## kind: "m" ميزانية المدرب بالمليون، "p" رصيد اللاعب بالألف
static func offer(kind: String, amount: int, why: String) -> void:
	if amount > 0:
		Game.career["ad_offer"] = {"kind": kind, "amount": amount, "why": why}

static func pending() -> Dictionary:
	return Game.career.get("ad_offer", {})

static func grant() -> String:
	var o := pending()
	if o.is_empty():
		return ""
	var n := int(o.amount)
	var out := ""
	if o.kind == "m":
		Boss.money("gifts", n)
		out = "المكافأة اتضاعفت: +%d مليون" % n
	else:
		Game.me().money += n
		out = "المكافأة اتضاعفت: +%d ألف" % n
	Game.career["ad_offer"] = {}
	Game.save()
	return out

## زرار "شاهد إعلان وضاعف" — بيظهر بس لو فيه مكافأة مستنية
static func button(ui: Node, parent: Node, refresh: Callable) -> void:
	var o := pending()
	if o.is_empty() or not available():
		return
	var unit := "مليون" if o.kind == "m" else "ألف"
	var b: Button = ui.button("▶ شاهد إعلان وضاعف %s (+%d %s)" % [o.why, int(o.amount), unit], func():
		if not show(func():
				ui.last_note = grant()
				refresh.call()):
			ui.last_note = "الإعلان لسه بيحمّل، جرّب كمان شوية (محتاج نت)"
			refresh.call(), parent)
	ui.primary(b)
