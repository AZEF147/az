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
	Game.new_career("manager", 0, 0, "", "")
	ui.hub()
	await wait(0.5)
	await snap("2_hub")
	ui.play_career()
	ui.match_node.cfg["auto"] = true
	await wait(5.0)
	await snap("3_match")
	var result := []
	ui.match_node.finished.connect(func(sc, _g): result.append_array(sc))
	while not ui.match_node.done:
		ui.match_node._physics_process(1.0 / 60.0)
	while result.is_empty():
		await wait(1.0)
	print("FULL MATCH RESULT ", result)
	await wait(0.5)
	await snap("4_after")
	Game.new_career("player", 5, 1, "لاعب تجربة", "FW")
	for i in 30:
		if not Game.season_over():
			Game.finish_round(Game.sim_score(70, 70), 0)
	ui.table()
	await wait(0.5)
	await snap("5_table")
	Game.next_season()
	print("SEASON OK ", Game.career.season)
	get_tree().quit()
