class_name ClubStory
extends RefCounted
## ركن "حكاية نادي" في الواجهة: بيقلّب على أندية حقيقية بالراحة
## الألقاب القارية محسوبة لحد 2026، والشعارات مرسومة خاصة باللعبة

const PAGE_SECONDS := 7.0

# [الاسم، اللون، سنة التأسيس، أهم الألقاب، الأساطير، الحكاية]
const CLUBS := [
	["الأهلي", "#c8102e", 1907, "دوري أبطال أفريقيا ×12", "صالح سليم • محمود الخطيب • محمد أبو تريكة", "بدأت فكرته نادي لطلبة المدارس العليا، وبقى أكتر نادي متوّج في أفريقيا."],
	["الزمالك", "#d8d8d8", 1911, "دوري أبطال أفريقيا ×5", "حسن شحاتة • فاروق جعفر • شيكابالا", "اتأسس باسم قصر النيل، والفارس الأبيض فضل طرف أكبر ديربي في أفريقيا."],
	["الإسماعيلي", "#f2c200", 1924, "بطل أفريقيا 1969", "علي أبو جريشة • رضا", "الدراويش أول نادي مصري يرفع كاس أفريقيا للأندية."],
	["الترجي", "#d4a017", 1919, "دوري أبطال أفريقيا ×4", "طارق ذياب • خالد بدرة", "شيخ الأندية التونسية، خرج من حي باب سويقة وبقى قوة في القارة."],
	["الهلال", "#1d4ed8", 1957, "دوري أبطال آسيا ×4", "سامي الجابر • محمد الدعيع • ياسر القحطاني", "زعيم آسيا، من الرياض لنهائيات القارة سنة ورا سنة."],
	["ريال مدريد", "#e8e8e8", 1902, "دوري أبطال أوروبا ×15", "دي ستيفانو • راؤول • كريستيانو رونالدو", "كسب أول خمس نسخ من كاس أوروبا ورا بعض، ومن ساعتها وهو الملك."],
	["برشلونة", "#a50044", 1899, "دوري أبطال أوروبا ×5", "يوهان كرويف • ليونيل ميسي • إنييستا", "أسسه السويسري خوان جامبر، وشعاره إنه أكتر من مجرد نادي."],
	["مانشستر يونايتد", "#da291c", 1878, "دوري أبطال أوروبا ×3", "بوبي تشارلتون • جورج بست • إريك كانتونا", "قام من فاجعة ميونخ 1958، وكتب ثلاثية 1999 في آخر دقيقتين."],
	["ليفربول", "#c8102e", 1892, "دوري أبطال أوروبا ×6", "كيني دالجليش • ستيفن جيرارد • محمد صلاح", "ليلة إسطنبول 2005 قلب تلاتة صفر لبطولة، وجمهوره عمره ما سابه."],
	["أرسنال", "#ef0107", 1886, "بطل الدوري بدون هزيمة 2004", "تييري هنري • دينيس بيركامب • توني آدامز", "بدأه عمال مصنع سلاح في لندن، وعنده الموسم الذهبي من غير ولا خسارة."],
	["بايرن ميونخ", "#dc052d", 1900, "دوري أبطال أوروبا ×6", "فرانز بيكنباور • جيرد مولر • فيليب لام", "مكنة الألمان: تلات كؤوس أوروبا ورا بعض في السبعينات."],
	["ميلان", "#fb090b", 1899, "دوري أبطال أوروبا ×7", "باولو مالديني • فرانكو باريزي • فان باستن", "أسسه إنجليز في ميلانو، ودفاعه في التسعينات اتدرّس للعالم."],
	["إنتر ميلان", "#0068a8", 1908, "دوري أبطال أوروبا ×3", "جوزيبي مياتزا • خافيير زانيتي", "خرج من ميلان عشان يفتح بابه للأجانب، وعمره ما هبط من الدرجة الأولى."],
	["يوفنتوس", "#2b2b2b", 1897, "دوري أبطال أوروبا ×2", "ميشيل بلاتيني • ديل بييرو • بوفون", "طلبة في تورينو أسسوه على دكة في الشارع، وبقى السيدة العجوز."],
	["باريس سان جيرمان", "#004170", 1970, "دوري أبطال أوروبا ×2", "راي • إبراهيموفيتش • مبابي", "نادي صغير السن، استنى كتير لحد ما رفع ودنين أوروبا في 2025."],
	["أياكس", "#d2122e", 1900, "كاس أوروبا للأندية ×4", "يوهان كرويف • فان باستن • بيركامب", "مدرسة الكورة الشاملة، وأكاديميته خرّجت أجيال غيّرت اللعبة."],
	["سانتوس", "#cfcfcf", 1912, "كوبا ليبرتادوريس ×3", "بيليه • نيمار", "نادي مينا صغير في البرازيل، طلّع للعالم الملك بيليه."],
	["بوكا جونيورز", "#0b3d91", 1905, "كوبا ليبرتادوريس ×6", "مارادونا • ريكيلمي", "أسسه ولاد المهاجرين الطليان، وملعب البومبونيرا بيتهز مع جمهوره."],
]

static var index := -1
static var page := 0

static func _page_text(c: Array, p: int) -> String:
	match p:
		0: return "تأسس %d\n%s" % [c[2], c[3]]
		1: return "الأساطير\n" + c[4]
	return c[5]

static func card(ui: Node, parent: Node) -> void:
	if index < 0:
		index = randi() % CLUBS.size()
	var v: VBoxContainer = Dash.tap_card(ui, parent, "", func(): open(ui), Vector2(0, 108), Color("#f2c200"))
	var h := Dash.row(v, 10)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var txt := VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(txt)
	var holder := CenterContainer.new()
	holder.custom_minimum_size = Vector2(62, 62)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(holder)
	var head := Dash.line(txt, "", 18, Color("#f2c200"), HORIZONTAL_ALIGNMENT_RIGHT)
	var body := Dash.line(txt, "", 14, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	body.clip_text = false
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.text_direction = Control.TEXT_DIRECTION_RTL
	var fill := func():
		var c: Array = CLUBS[index]
		head.text = "حكاية نادي: " + c[0]
		body.text = _page_text(c, page)
		for k in holder.get_children():
			k.queue_free()
		holder.add_child(Crest.make(c[0], c[1], 58))
	fill.call()
	var t := Timer.new()
	t.wait_time = PAGE_SECONDS
	t.autostart = true
	t.timeout.connect(func():
		page = (page + 1) % 3
		if page == 0:
			index = (index + 1) % CLUBS.size()
		fill.call())
	v.add_child(t)

static func open(ui: Node) -> void:
	var c: Array = CLUBS[maxi(index, 0)]
	ui.screen("حكاية نادي", c[0])
	var crest := Crest.make(c[0], c[1], 130)
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui.box.add_child(crest)
	ui.text("تأسس سنة %d" % c[2], 24, Color("#f2c200"))
	ui.text("الألقاب: " + c[3], 22, Color.WHITE)
	ui.text("الأساطير: " + c[4], 20, Color.WHITE)
	ui.text(c[5], 20, Color("#9fb8d0"))
	ui.button("النادي اللي بعده", func():
		index = (index + 1) % CLUBS.size()
		page = 0
		open(ui))
	ui.button("رجوع", ui.hub)
