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

static var testing := false # وضع التشخيص: إعلان جوجل التجريبي (مبيكسبش)

static func set_testing(on: bool) -> void:
	testing = on
	if _plugin:
		_plugin.use(TEST_UNIT if on else UNIT)

static func status() -> String:
	if _plugin == null:
		return "الإعلانات بتشتغل في نسخة الأندرويد بس"
	var net := "النت على الموبايل: " + ("شغال ✓" if _plugin.isOnline() else "مش واصل ✗")
	if _plugin.isReady():
		return net + "\nالإعلان جاهز" + (" (تجريبي)" if testing else "")
	var e := str(_plugin.lastError())
	if e == "":
		return net + "\nالإعلان بيحمّل..."
	var code := e.get_slice(":", 0)
	var why: String = {"0": "مشكلة داخلية عند جوجل", "1": "رقم الوحدة أو إعدادها في AdMob غلط", "2": "الاتصال بسيرفر إعلانات جوجل فشل (جرّب تقفل VPN أو مانع الإعلانات أو DNS خاص)", "3": "جوجل مبعتتش إعلان للتطبيق ده (جديد أو لسه متراجعش)"}.get(code, "سبب تاني")
	return "%s\n%s\nكود جوجل %s" % [net, why, e]

## كارت ثابت في صفحة المكافآت: اتفرج واكسب، ولو مش شغال يقولك ليه
static func card(ui: Node, refresh: Callable) -> void:
	if _plugin and not _plugin.isReady():
		_plugin.retry()
	var v: VBoxContainer = ui.card(ui.box)
	ui.label(v, "إعلان بمكافأة", 24, ui.GOLD)
	var info: Label = ui.label(v, status(), 17, ui.MUTED)
	var t := Timer.new()
	t.wait_time = 2.0
	t.autostart = true
	t.timeout.connect(func(): info.text = status())
	v.add_child(t)
	var row: HBoxContainer = ui.hbox(v)
	ui.primary(ui.button("▶ شاهد إعلان واكسب", func():
		var manager: bool = Game.career.role == "manager"
		if not show(func():
				offer("m" if manager else "p", 3 if manager else 10, "مكافأة الإعلان")
				ui.last_note = grant()
				refresh.call()):
			ui.last_note = status()
			refresh.call(), row))
	ui.button("رجّع الإعلان الحقيقي" if testing else "فحص بإعلان تجريبي", func():
		set_testing(not testing)
		refresh.call(), row)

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
			ui.last_note = status()
			refresh.call(), parent)
	ui.primary(b)
