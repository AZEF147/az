class_name OfferCard
extends RefCounted
## كارت عرض: النادي بشعاره، الدوري، الراتب، والشروط، ورسالة من النادي

static func quote(strength: int, rating: int) -> String:
	if rating >= strength - 4:
		return ["«عايزينك تقود الفريق من أول يوم»", "«انت القطعة الناقصة عندنا»"][strength % 2]
	if rating >= strength - 12:
		return ["«هتنافس على مكانك، والملعب هو الحكم»", "«محتاجينك في التدوير ومع الوقت الأساسي»"][strength % 2]
	return ["«مشروعنا إننا نطوّرك خطوة بخطوة»", "«اتعلم من الكبار وهتاخد فرصتك»"][strength % 2]

static func role_for(strength: int, rating: int) -> String:
	return Game.ROLES[0 if rating >= strength - 4 else (1 if rating >= strength - 12 else 2)]

## rows: [[العنوان، القيمة], ...]
static func make(ui, parent: Node, club: Dictionary, league: String, tag: String, big: String, rows: Array, note: String, action: String, cb: Callable) -> void:
	var v: VBoxContainer = ui.card(parent)
	var holder: Control = v.get_parent()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = holder.get_theme_stylebox("panel").duplicate()
	sb.border_color = Color(club.color)
	sb.border_width_top = 7
	holder.add_theme_stylebox_override("panel", sb)
	ui.label(v, tag, 15, ui.CYAN)
	var crest := CenterContainer.new()
	crest.add_child(Crest.make(club.name, club.color, 92))
	v.add_child(crest)
	ui.label(v, club.name, 23, Color.WHITE).add_theme_font_override("font", load("res://fonts/bold.tres"))
	var stars := clampi(int((int(club.str) - 56) / 7.0) + 1, 1, 5)
	ui.label(v, "%s  •  %s%s" % [league, "★".repeat(stars), "☆".repeat(5 - stars)], 16, ui.MUTED)
	var money: Label = ui.label(v, big, 30, ui.ACCENT)
	money.add_theme_font_override("font", load("res://fonts/bold.tres"))
	for r in rows:
		var line: HBoxContainer = ui.hbox(v)
		var k: Label = ui.label(line, r[0], 16, ui.MUTED, false)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(gap)
		ui.label(line, str(r[1]), 17, Color.WHITE, false)
	ui.label(v, note, 16, ui.GOLD)
	ui.primary(ui.button(action, cb, v))
