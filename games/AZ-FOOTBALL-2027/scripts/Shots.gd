extends Node
## اختبار آلي: يلتقط صور شاشة (--shots)

func _ready() -> void:
	run.call_deferred()

func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % n)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func run() -> void:
	var ui = get_parent()
	await wait(1.0)
	await snap("1_menu")
	Game.new_career("player", 1, Game.world.leagues[1].clubs.map(func(c): return c.name).find("FC Barcelona"), "أحمد", "FW")
	ui.hub()
	await wait(0.4)
	await snap("2_talk")
	Game.answer(Game.dialogue(Game.career.talk).answers[0])
	ui.hub()
	await wait(0.4)
	await snap("3_hub")
	Game.career.trust = 80
	ui.play_career()
	var m = ui.match_node
	m.cfg["auto"] = true
	await wait(5.0)
	await snap("4_match")
	m.set_physics_process(false)
	var f := 0
	while m.replay.is_empty() and not m.done and f < 40000:
		m._physics_process(1.0 / 60.0)
		f += 1
	for i in 250:
		m._physics_process(1.0 / 60.0)
	await wait(0.3)
	await snap("5_replay")
	var result := []
	m.finished.connect(func(sc, _g): result.append_array(sc))
	while not m.done:
		m._physics_process(1.0 / 60.0)
	while result.is_empty():
		await wait(1.0)
	print("FULL MATCH RESULT ", result)
	Game.career.talk = ""
	for i in 19:
		Game.finish_round([2, 0], 1, 90)
		Game.career.talk = ""
	ui.hub()
	await wait(0.4)
	await snap("6_offers_hub")
	ui.offers()
	await wait(0.4)
	await snap("7_offers")
	get_tree().quit()
