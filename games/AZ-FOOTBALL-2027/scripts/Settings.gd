class_name Settings
extends RefCounted
## الإعدادات وسياسة الخصوصية وعن اللعبة

const OWNER := "" # اسم صاحب اللعبة في التوقيع
const QUALITY := ["خفيف", "متوسط", "عالي"]
const BUTTONS := [0.85, 1.0, 1.15]
const PRIVACY := [
	["البيانات اللي على موبايلك", "مسيرتك وإعداداتك بتتحفظ على جهازك. اللعبة مش بتطلب اسمك الحقيقي ولا رقمك ولا إيميلك ولا موقعك ولا جهات الاتصال ولا الصور."],
	["الترتيب العالمي (اختياري)", "لو ضغطت «ارفع نتيجتي» بنبعت رقم عشوائي للجهاز واسم اللاعب أو المدرب اللي كتبته في اللعبة والنادي والنقط والأهداف والألقاب. الاسم ده بيظهر لكل اللاعبين."],
	["الحفظ أونلاين (اختياري)", "لو حفظت نسخة أونلاين بنخزن بيانات المسيرة على السيرفر ومعاها كود. أي حد معاه الكود يقدر يسترجعها، فخليه ليك."],
	["اللعب مع صاحبك (اختياري)", "السيرفر بينقل اختيار الفرق وحركة الماتش والأزرار بين الموبايلين وقت اللعب، ومش بيحفظها."],
	["السيرفر", "اللعبة بتستخدم Cloudflare، وهي بتستقبل عنوان الإنترنت (IP) عشان توصل الاتصال. القائمة الرئيسية بتجيب رسالة من السيرفر لما يكون فيه نت."],
	["الإعلانات والتتبع", "مفيش إعلانات ولا أدوات تحليل أو تتبع في النسخة دي. لو ده اتغير هنحدّث الصفحة دي."],
	["مسح بياناتك", "مسح تطبيق اللعبة بيمسح اللي على الجهاز. عشان تمسح نتيجتك أو نسختك من السيرفر، كلم Az future studio."]]

static func page(ui) -> void:
	ui.screen("الإعدادات")
	var v: VBoxContainer = ui.card(ui.box)
	_choice(ui, v, "جودة الجرافيك", QUALITY[int(Game.settings.quality)], func():
		Game.settings.quality = (int(Game.settings.quality) + 1) % 3)
	_choice(ui, v, "حجم أزرار اللعب", {0.85: "صغير", 1.0: "وسط", 1.15: "كبير"}[snappedf(Game.settings.btn, 0.01)], func():
		Game.settings.btn = BUTTONS[(BUTTONS.find(snappedf(Game.settings.btn, 0.01)) + 1) % 3])
	_choice(ui, v, "الاهتزاز وقت الأهداف", "شغال" if Game.settings.vibrate else "مقفول", func():
		Game.settings.vibrate = not Game.settings.vibrate)
	ui.button("سياسة الخصوصية", func(): privacy(ui), ui.box)
	ui.button("عن اللعبة", func(): about(ui), ui.box)
	ui.button("رجوع", ui.main_menu)

static func _choice(ui, parent: Node, title: String, value: String, change: Callable) -> void:
	var row: HBoxContainer = ui.hbox(parent)
	ui.label(row, title, 22, ui.MUTED)
	ui.button(value, func():
		change.call()
		Game.save_settings()
		Game.apply_quality()
		page(ui), row)

static func privacy(ui) -> void:
	ui.screen("سياسة الخصوصية", "AZ FOOTBALL 2027  •  آخر تحديث 26 ديسمبر 2026")
	for part in PRIVACY:
		var v: VBoxContainer = ui.card(ui.box)
		ui.label(v, part[0], 22, ui.GOLD)
		ui.label(v, part[1], 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.button("رجوع", func(): page(ui))

static func about(ui) -> void:
	ui.screen("عن اللعبة")
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 230)
	ui.box.add_child(logo)
	var v: VBoxContainer = ui.card(ui.box)
	for line in ["تصميم وإنتاج", "Az future studio"] + ([OWNER] if OWNER else []) + ["الإصدار %s" % ProjectSettings.get_setting("application/config/version", "3.0"), "© 2026 جميع الحقوق محفوظة"]:
		var l: Label = ui.label(v, line, 30 if line in ["Az future studio", OWNER] else 19, ui.ACCENT if line in ["Az future studio", OWNER] else ui.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button("رجوع", func(): page(ui))
