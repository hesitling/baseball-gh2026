extends Node
## godot --headless --path . res://screens/story/tests/portrait_regression_test.tscn

var _failures := 0

func _ready() -> void:
	get_window().size = Vector2i(1380, 810)
	get_tree().set_meta("debug_skip_homework", true)
	var story: Control = load("res://screens/story/scenes/story_screen.tscn").instantiate()
	add_child(story)
	await get_tree().create_timer(0.2).timeout
	Dialogic.paused = true
	var player := DialogicResourceUtil.get_character_resource("player")
	var chenjie := DialogicResourceUtil.get_character_resource("chenjie")
	var huangyao := DialogicResourceUtil.get_character_resource("huangyao")
	var mystery := DialogicResourceUtil.get_character_resource("mystery")
	await Dialogic.Portraits.leave_all_characters("Instant Out", 0.0)
	await get_tree().process_frame
	Dialogic.Portraits.portraits["mystery"] = {"joined": false}
	story.call("_sync_portraits", player, "def")
	await get_tree().create_timer(0.05).timeout
	for speaker in [chenjie, huangyao, chenjie, huangyao]:
		story.call("_sync_portraits", speaker, "def")
		await get_tree().create_timer(0.05).timeout
		var joined := Dialogic.Portraits.get_joined_characters()
		_check(joined.size() == 2 and player in joined and speaker in joined,
			"only protagonist and current right-side speaker should be joined")
		var right_count := 0
		for node: Node in Dialogic.Styles.get_layout_node().find_children("*", "Node2D", true, false):
			if node.has_meta("character") and node.get_meta("character") in [chenjie, huangyao] and node.is_inside_tree():
				right_count += 1
		_check(right_count == 1, "right-side portrait nodes must not overlap")
		print("[CHECK] speaker=", speaker.display_name, " joined=", joined.size())
	var shared_node: Node = Dialogic.Portraits.get_character_node(huangyao)
	var repeated_joins := [0]
	var on_joined := func(_info: Dictionary) -> void: repeated_joins[0] += 1
	Dialogic.Portraits.character_joined.connect(on_joined)
	for speaker in [mystery, player, huangyao, mystery, huangyao]:
		story.call("_sync_portraits", speaker, "def")
		await get_tree().create_timer(0.05).timeout
		_check(Dialogic.Portraits.get_character_node(huangyao) == shared_node,
			"mystery and huangyao reuse the same portrait node")
		_check(not Dialogic.Portraits.is_character_joined(mystery), "mystery does not create a duplicate portrait")
	_check(repeated_joins[0] == 0, "identity changes do not replay entrance animations")
	_check(mystery.display_name == "？？？" and huangyao.display_name == "黄瑶", "dialogue identities remain distinct")
	Dialogic.Portraits.character_joined.disconnect(on_joined)
	await Dialogic.Portraits.leave_all_characters("Instant Out", 0.0)
	await get_tree().process_frame
	story.call("_sync_portraits", mystery, "def")
	await get_tree().create_timer(0.05).timeout
	_check(Dialogic.Portraits.is_character_joined(huangyao), "first mystery line uses huangyao portrait")
	shared_node = Dialogic.Portraits.get_character_node(huangyao)
	story.call("_sync_portraits", huangyao, "def")
	await get_tree().create_timer(0.05).timeout
	_check(Dialogic.Portraits.get_character_node(huangyao) == shared_node, "revealing huangyao does not reenter")
	story.call("_sync_portraits", chenjie, "confused")
	await get_tree().create_timer(0.05).timeout
	_check(Dialogic.Portraits.portraits["chenjie"].portrait == "confused", "portrait expression updates")
	story.call("_sync_portraits", null, "")
	_check(Dialogic.Portraits.is_character_joined(chenjie), "narration preserves portraits")
	await Dialogic.Portraits.leave_all_characters("Instant Out", 0.0)
	await get_tree().process_frame
	_check(Dialogic.Portraits.get_joined_characters().is_empty(), "leave all removes joined characters")
	story.call("_sync_portraits", chenjie, "def")
	await get_tree().create_timer(0.05).timeout
	Dialogic.paused = false
	story.get("_story_adapter").start_timeline_at(story.get("TEXT_SIX_AND_CHAPTER_EIGHT"), "chapter_eight")
	await get_tree().create_timer(0.1).timeout
	_check(not Dialogic.Portraits.is_character_joined(chenjie) and not Dialogic.Portraits.is_character_joined(huangyao),
		"classroom characters leave when corridor scene starts")
	await get_tree().create_timer(0.8).timeout
	_check(story.get("_chapter_eight_playing"), "corridor signal reached after background transition")
	_check(not Dialogic.Portraits.is_character_joined(chenjie) and not Dialogic.Portraits.is_character_joined(huangyao),
		"classroom characters stay absent during corridor dialogue")
	print("[RESULT] ", "PASS" if _failures == 0 else "FAIL", " failures=", _failures)
	get_tree().quit(0 if _failures == 0 else 1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
