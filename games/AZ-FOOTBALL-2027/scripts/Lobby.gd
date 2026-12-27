class_name Lobby
extends RefCounted
## ماتش مع صاحبك من غير إنترنت: واحد يعمل أوضة، والتاني على نفس الشبكة يدخل بالكود

static func pick(ui, parent: Node) -> Array:
	var row: HBoxContainer = ui.hbox(parent)
	var leagues := OptionButton.new()
	var clubs := OptionButton.new()
	for o in [clubs, leagues]:
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		o.custom_minimum_size.y = 52
		o.clip_text = true
		row.add_child(o)
	for l in Game.world.leagues:
		leagues.add_item(str(l.name))
	var fill := func(i: int):
		clubs.clear()
		for c in Game.world.leagues[i].clubs:
			clubs.add_item(str(c.name))
	leagues.item_selected.connect(fill)
	fill.call(0)
	return [leagues, clubs]

static func team(li: int, ci: int) -> Dictionary:
	var c: Dictionary = Game.world.leagues[clampi(li, 0, Game.world.leagues.size() - 1)].clubs[ci]
	return {"name": c.name, "color": c.color, "squad": Game.squad_from(c.players, int(c.str)), "formation": "4-4-2", "tactic": 1}

static func drop(ui) -> void:
	if is_instance_valid(ui.net_link):
		ui.net_link.stop()
	ui.net_link = null

static func page(ui, note := "") -> void:
	drop(ui)
	Game.reset_world()
	ui.in_career = false
	ui.screen("ماتش مع صاحبك", "من غير إنترنت: وصّلوا الموبايلين على نفس الواي فاي، أو واحد يفتح هوتسبوت والتاني يدخل عليه")
	if note:
		ui.text(note, 22, ui.GOLD)
	var mine: VBoxContainer = ui.card(ui.box)
	ui.label(mine, "اختار فريقك", 22, ui.GOLD)
	var chosen := pick(ui, mine)
	var row: HBoxContainer = ui.hbox(mine)
	var field := LineEdit.new()
	ui.primary(ui.button("اعمل أوضة", func(): host(ui, chosen[0].selected, chosen[1].selected), row))
	field.placeholder_text = "كود الأوضة"
	field.max_length = 15
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	ui.button("ادخل", func():
		var code := field.text.strip_edges()
		if NetLink.ip_for(code) != "":
			guest(ui, code, chosen[0].selected, chosen[1].selected)
		else:
			page(ui, "اكتب الكود اللي ظاهر عند صاحبك"), row)
	ui.button("رجوع", ui.main_menu)

static func waiting(ui, title: String, sub: String) -> void:
	ui.screen(title, sub)
	ui.button("إلغاء", func(): page(ui))

static func host(ui, li: int, ci: int) -> void:
	var ip := NetLink.local_ip()
	if ip == "" and not "--shots" in OS.get_cmdline_user_args():
		page(ui, "شغّل الواي فاي أو الهوتسبوت الأول")
		return
	var code := NetLink.code_for(ip)
	var link := NetLink.new()
	ui.add_child(link)
	ui.net_link = link
	waiting(ui, code, "ابعت الكود ده لصاحبك واستناه")
	link.closed.connect(func():
		if ui.net_link == link and ui.match_node == null:
			page(ui, "الوصلة اتقطعت، جرّب تاني"))
	link.got.connect(func(d):
		if d.get("t") == "hello" and ui.match_node == null:
			var start := {"t": "start", "teams": [team(li, ci), team(int(d.li), int(d.ci))], "seed": randi(), "weather": randi() % 4}
			link.send(start)
			play(ui, link, start, true))
	link.join(code, "host")

static func guest(ui, code: String, li: int, ci: int) -> void:
	var link := NetLink.new()
	ui.add_child(link)
	ui.net_link = link
	waiting(ui, "بندخل الأوضة " + code, "ثواني…")
	link.closed.connect(func():
		if ui.net_link == link and ui.match_node == null:
			page(ui, "مش لاقيين الأوضة. اتأكدوا إنكم على نفس الشبكة والكود صح"))
	link.got.connect(func(d):
		if d.get("t") == "joined":
			link.send({"t": "hello", "li": li, "ci": ci})
		elif d.get("t") == "left" and ui.match_node == null:
			page(ui, "صاحب الأوضة خرج")
		elif d.get("t") == "start" and ui.match_node == null:
			play(ui, link, d, false))
	link.join(code, "guest")

static func play(ui, link: NetLink, start: Dictionary, is_host: bool) -> void:
	var cfg := {"teams": start.teams, "human": 0 if is_host else 1, "lock": false, "minutes": 5, "weather": int(start.weather),
		"seed": int(start.seed), "net": "host" if is_host else "guest", "link": link}
	ui.start_match(cfg, func(_s, _g):
		ui.match_node = null
		page(ui))
