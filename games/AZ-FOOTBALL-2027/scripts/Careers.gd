class_name Careers
extends RefCounted
## «مسيراتي»: خمس خانات، كل واحدة مسيرة لوحدها وبتتحفظ تلقائي

const ROLES := {"player": "لاعب", "manager": "مدرب"}

static func page(ui: Node, note := "") -> void:
	ui.in_career = false
	ui.screen("مسيراتي", "خمس مسيرات منفصلة، وكل واحدة بتتحفظ تلقائي")
	if note:
		ui.text(note, 21, ui.GOLD)
	for i in Game.SLOTS:
		_slot(ui, i)
	var ref := RefCareer.load_data()
	if int(ref.get("matches", 0)) > 0:
		var v: VBoxContainer = ui.card(ui.box)
		ui.label(v, "مسيرة الحكم (ليها حفظ لوحدها)  •  %d ماتش" % ref.matches, 20)
		ui.button("ادخل", func(): RefCareer.page(ui), v)
	ui.button("رجوع", ui.main_menu)

static func _slot(ui: Node, i: int) -> void:
	var d := Game.slot_data(i)
	var v: VBoxContainer = ui.card(ui.box)
	if d.is_empty():
		ui.label(v, "خانة %d  •  فاضية" % (i + 1), 22, ui.MUTED)
		ui.button("ابدأ مسيرة جديدة", ui.main_menu, v)
		return
	var club := Game.slot_club(d)
	var role: String = ROLES.get(d.role, "مدرب")
	if d.get("board_only", false):
		role = "رئيس تنفيذي" if d.get("ceo", false) else "مالك نادي"
	var who: String = d.me.name if d.role == "player" else role
	if d.role == "player":
		role = "حارس مرمى" if d.me.pos == "GK" else "لاعب"
	var now := i == Game.slot()
	ui.label(v, "خانة %d  •  %s%s" % [i + 1, who, "  (الحالية)" if now else ""], 24, ui.ACCENT if now else Color.WHITE)
	var head: String = role + "  •  " if d.role == "player" else ""
	ui.label(v, "%s%s  •  موسم %d  •  جولة %d" % [head, club.club, d.season, int(d.round) + 1], 19, ui.MUTED)
	var row: HBoxContainer = ui.hbox(v)
	ui.primary(ui.button("ادخل", func():
		Game.use_slot(i)
		if Game.load_career():
			ui.hub(), row))
	ui.button("امسح", func():
		ui.ask("تمسح المسيرة دي نهائي؟", "لأ، سيبها", "أيوه، امسح", func():
			Game.delete_slot(i)
			page(ui, "اتمسحت خانة %d" % (i + 1))), row)
