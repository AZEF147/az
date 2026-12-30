class_name Settings
extends RefCounted
## الإعدادات وسياسة الخصوصية وعن اللعبة

const OWNER := "" # اسم صاحب اللعبة في التوقيع
const QUALITY := ["خفيف", "متوسط", "عالي"]
const BUTTONS := [0.85, 1.0, 1.15]
const PRIVACY := [
	["بياناتك", "اللعبة مش بتطلب رقمك ولا إيميلك ولا موقعك ولا صورك. مسيرتك بتتحفظ على موبايلك."],
	["اللعب مع صاحبك", "من غير إنترنت ومن غير سيرفر: الموبايلين بيتوصلوا ببعض على نفس الواي فاي أو الهوتسبوت."],
	["الإعلانات", "فيه إعلانات اختيارية من Google AdMob: مبتظهرش غير لو دوست «شاهد إعلان وضاعف». جوجل ممكن تجمع معرّف الإعلانات ومعلومات عن الجهاز عشان تعرضها."],
	["مسح بياناتك", "امسح التطبيق وكل بياناتك بتتمسح معاه."]]
const PRIVACY_URL := "https://github.com/AZEF147/az/blob/az-football-stage1/games/AZ-FOOTBALL-2027/PRIVACY.md"
const GUIDE := [
	["مسيرة لاعب", "تبدأ عندك 17 سنة في أكاديمية، تعمل اختبار وييجيلك عروض. اتمرن، اقنع المدرب، اختار وكيلك، وانقل لأندية أكبر لحد المنتخب والألقاب."],
	["مسيرة مدير فني", "اختار نادي، ظبط التشكيلة والخطة، بيع واشتري، جدد العقود، صعّد من الأكاديمية، ولو نجحت هتجيلك عروض وتقدر تشتري النادي."],
	["مسيرة حكم", "تبدأ درجة تالتة، تتحرك قريب من الكورة، وتقرر: خطأ ولا إنذار ولا طرد ولا تسلل. القرارات الصح بترقّيك لحد كأس العالم."],
	["كأس العالم", "اختار منتخب بلدك والعب البطولة لحد النهائي."],
	["مباراة ودية", "ماتش سريع بأي فريقين."],
	["العب مع صاحبك", "على نفس الواي فاي أو هوتسبوت: واحد يعمل أوضة، والتاني يدخل بالكود."],
	["التحكم", "العصاية على الشمال للحركة. على اليمين: تمرير، تسديد (طوّل الضغطة تزيد القوة)، بينية، عرضية، مهارة، وجري. ولما الكرة مع الخصم الأزرار بتتحول لضغط وزحلقة."],
	["الماتش", "فيه حكم وإنذارات وطرد وضربات ثابتة، وتقدر تغير الكاميرا أو تتخطى الماتش. آخر الماتش تقرير بالتقييمات وأفضل لاعب."]]

static func page(ui) -> void:
	ui.screen("الإعدادات")
	var back := func():
		if ui.in_career:
			ui.hub()
		else:
			ui.main_menu()
	ui.button("‹ رجوع", back, ui.box)
	var v: VBoxContainer = ui.card(ui.box)
	var comfy: bool = Game.settings.btn >= 1.14 and int(Game.settings.level) == 0 and Game.settings.speed < 0.9
	_choice(ui, v, "وضع مريح: أزرار أكبر ولعب أهدى", "شغال" if comfy else "مقفول", func():
		Game.settings.btn = 1.0 if comfy else 1.15
		Game.settings.speed = 1.0 if comfy else 0.85
		Game.settings.level = 0)
	_choice(ui, v, "مستوى اللعب", ["سهل", "عادي", "صعب"][int(Game.settings.level)], func():
		Game.settings.level = (int(Game.settings.level) + 1) % 3)
	var snd: VBoxContainer = ui.card(ui.box)
	ui.label(snd, "الصوت", 24, ui.GOLD)
	_choice(ui, snd, "التعليق الصوتي", "شغال" if Game.settings.voice else "مقفول", func():
		Game.settings.voice = not Game.settings.voice
		Voice.speak("أهلاً بيكم في إيه زد فوتبول", true))
	_slider(ui, snd, "صوت المعلق", "vol_voice")
	_slider(ui, snd, "صوت الجمهور", "vol_crowd")
	_slider(ui, snd, "صوت المؤثرات", "vol_sfx")
	var count := Voice.voices().size()
	if count > 1:
		_choice(ui, snd, "صوت المعلق على موبايلك", "غيّر الصوت واسمعه (%d متاح)" % count, func():
			Voice.next_voice()
			Voice.speak("جووووول! يا سلام على الهدف", true))
	if Game.settings.voice and not Voice.available():
		ui.label(snd, "مفيش صوت عربي على الموبايل ده. نزّله من إعدادات الموبايل: تحويل النص إلى كلام ← العربية.", 16, ui.GOLD)
	_choice(ui, v, "سرعة اللعب", {0.85: "هادية", 1.0: "عادية", 1.15: "سريعة", 1.3: "أسرع"}[snappedf(Game.settings.speed, 0.01)], func():
		Game.settings.speed = [0.85, 1.0, 1.15, 1.3][([0.85, 1.0, 1.15, 1.3].find(snappedf(Game.settings.speed, 0.01)) + 1) % 3])
	_choice(ui, v, "الجرافيك", QUALITY[int(Game.settings.quality)], func():
		Game.settings.quality = (int(Game.settings.quality) + 1) % 3
		Game.settings.lite_level = 0)
	if Game.lite_level() > 0:
		ui.label(v, "اللعبة خففت الرسم لوحدها عشان موبايلك (درجة %d من 3). غيّر الجرافيك لو عاوز ترجّعه." % Game.lite_level(), 16, ui.GOLD)
	_choice(ui, v, "وقت الماتش والجو", ["تلقائي", "نهار مشمس", "ليل بالكشافات", "مطر", "غروب"][int(Game.settings.weather) + 1], func():
		Game.settings.weather = (int(Game.settings.weather) + 2) % 5 - 1)
	_choice(ui, v, "حجم أزرار اللعب", {0.85: "صغير", 1.0: "وسط", 1.15: "كبير"}[snappedf(Game.settings.btn, 0.01)], func():
		Game.settings.btn = BUTTONS[(BUTTONS.find(snappedf(Game.settings.btn, 0.01)) + 1) % 3])
	_choice(ui, v, "الاهتزاز وقت الأهداف", "شغال" if Game.settings.vibrate else "مقفول", func():
		Game.settings.vibrate = not Game.settings.vibrate)
	ui.button("ازاي تلعب وأطوار اللعبة", func(): guide(ui), ui.box)
	ui.button("سياسة الخصوصية", func(): privacy(ui), ui.box)
	ui.button("حول اللعبة", func(): about(ui), ui.box)
	ui.button("رجوع", back)
	ui.button("خروج من اللعبة", func(): ui.ask("تخرج من اللعبة؟", "لأ، كمّل", "اخرج", func():
		Game.save_settings()
		ui.get_tree().quit()), ui.box)

static func _slider(ui, parent: Node, title: String, key: String) -> void:
	var row: HBoxContainer = ui.hbox(parent)
	var l: Label = ui.label(row, title, 20, ui.MUTED)
	l.custom_minimum_size.x = 220
	var bar := HSlider.new()
	bar.max_value = 100
	bar.step = 5
	bar.value = Game.settings[key]
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 44
	bar.value_changed.connect(func(value):
		Game.settings[key] = int(value)
		Game.save_settings())
	row.add_child(bar)

static func _choice(ui, parent: Node, title: String, value: String, change: Callable) -> void:
	var row: HBoxContainer = ui.hbox(parent)
	ui.label(row, title, 22, ui.MUTED)
	ui.button(value, func():
		change.call()
		Game.save_settings()
		Game.apply_quality()
		page(ui), row)

static func privacy(ui) -> void:
	ui.screen("سياسة الخصوصية", "AZ FOOTBALL 2027  •  آخر تحديث 29 ديسمبر 2026")
	ui.button("‹ رجوع", func(): page(ui), ui.box)
	_parts(ui, PRIVACY)
	var link: VBoxContainer = ui.card(ui.box)
	ui.label(link, "رابط سياسة الخصوصية", 22, ui.GOLD)
	ui.label(link, PRIVACY_URL, 15, ui.MUTED)
	var row: HBoxContainer = ui.hbox(link)
	ui.button("افتح الرابط", func(): OS.shell_open(PRIVACY_URL), row)
	ui.button("انسخ الرابط", func(): DisplayServer.clipboard_set(PRIVACY_URL), row)
	ui.button("رجوع", func(): page(ui))

static func guide(ui) -> void:
	ui.screen("ازاي تلعب", "أطوار اللعبة والتحكم")
	ui.button("‹ رجوع", func(): page(ui), ui.box)
	_parts(ui, GUIDE)
	ui.button("رجوع", func(): page(ui))

static func _parts(ui, list: Array) -> void:
	for part in list:
		var v: VBoxContainer = ui.card(ui.box)
		ui.label(v, part[0], 22, ui.GOLD)
		ui.label(v, part[1], 19)

static func about(ui) -> void:
	ui.screen("حول اللعبة")
	ui.button("‹ رجوع", func(): page(ui), ui.box)
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 230)
	ui.box.add_child(logo)
	var story: VBoxContainer = ui.card(ui.box)
	for text in ["AZ FOOTBALL 2027 لعبة مقدمة من شركة Az future studio، اتعملت لكل واحد بيحب الكورة وبيحلم يعيشها من جوا الملعب ومن برا.",
			"هنا تقدر تبدأ لاعب أو حارس من أول تمرينة وتطلع سلمة سلمة، أو تقف على الخط مدرب، أو تدير نادي مالك أو رئيس تنفيذي، أو تمسك الصفارة حكم.",
			"هدفنا في Az future studio نقدم لعبة عربية بشكل حلو وتعليق بلغتنا، وكل تحديث بنضيف فيه جديد من ملاحظاتكم. شكراً إنكم بتلعبوها."]:
		var t: Label = ui.label(story, text, 21, Color.WHITE)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.text_direction = Control.TEXT_DIRECTION_RTL
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v: VBoxContainer = ui.card(ui.box)
	for line in ["تصميم وإنتاج", "Az future studio"] + ([OWNER] if OWNER else []) + ["الإصدار %s" % ProjectSettings.get_setting("application/config/version", "3.0"), "© 2026 جميع الحقوق محفوظة"]:
		var l: Label = ui.label(v, line, 30 if line in ["Az future studio", OWNER] else 19, ui.ACCENT if line in ["Az future studio", OWNER] else ui.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button("رجوع", func(): page(ui))
