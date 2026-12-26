extends Node
var n := 0
var errors := 0

func check(ok: bool, label: String) -> void:
	n+=1
	if not ok:
		push_error(label)
		errors+=1

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	get_viewport().push_input(e,true)
	e.pressed = false
	get_viewport().push_input(e,true)

func click(b: Control, which := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.position = b.get_global_rect().get_center()
	e.pressed = true
	get_viewport().push_input(e,true)
	e.pressed = false
	get_viewport().push_input(e,true)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var title = preload("res://menu/Title.tscn").instantiate()
	get_tree().root.add_child(title)
	get_tree().current_scene=title
	await get_tree().process_frame
	var pup = title.pup
	var lm = LocaleManager
	var seen := {}
	for j in 560:
		pup._process(.05)
		seen[pup.pose]=true
		check(Rect2(0,0,1232,706).encloses(pup.get_rect()),"seal bounds")
		check(not pup.get_rect().intersects(title.buttons.START.get_rect()),"seal vs start")
	check(seen.size()==5,"all gestures")
	pup.route=0
	pup._process(0)
	for lang in lm.LANGS:
		lm._select_locale(lang)
		var lines := {}
		for j in 18:
			click(pup)
			check(pup.index==j and pup.talking>5,"seal responds")
			var line := lm.text("PUP"+str(j))
			lines[line]=true
			check(line.split("\n").size()==2,"speech")
			await get_tree().process_frame
		check(lines.size()==18,"new joke per click")
		click(title.book)
		var book = title.guide
		check(book!=null and title.art.reading and not title.buttons.START.visible,"open")
		if not book: break
		var start: float = title.art.clock
		check(book.entries.size()==59,"whole catalogue")
		for i in 59:
			var entry: Dictionary = book.entries[i]
			check(entry.name!="" and entry.icon and entry.picture and entry.lines.size()>0 and entry.lines.size()<=4,"illustrated "+entry.name)
			check(not "{" in " ".join(entry.lines) and not "DESC_" in " ".join(entry.lines),"copy")
			check(book.page==i,"turn")
			await get_tree().process_frame
			key(KEY_RIGHT)
		check(title.art.clock>start and book.page==0,"animation and wrap")
		click(book.get_node("Prev"))
		check(book.page==58,"reverse")
		click(book.get_node("ELEM"))
		check(book.page==7,"second chapter")
		click(book.get_node("Index10"))
		check(book.page==10,"index")
		click(book,MOUSE_BUTTON_WHEEL_DOWN)
		check(book.page==11,"wheel")
		key(KEY_ESCAPE)
		check(title.guide==null and title.buttons.START.visible,"close")
		await get_tree().process_frame
	lm._select_locale("ru")
	click(title.buttons.START)
	await get_tree().scene_changed
	await get_tree().process_frame
	get_tree().current_scene.cards[0].pressed.emit()
	await get_tree().scene_changed
	var game = get_tree().current_scene
	game.forage.forced=0
	var q = game.forage
	var wm = game.wave_manager
	await get_tree().create_timer(6.5).timeout
	check(q.intro!=null and q.elapsed==0 and wm.get_wave_time_left()==37 and game.enemy_spawner._elapsed==0,"unlimited time")
	key(KEY_ESCAPE)
	check(lm.page=="pause" and lm.panel.has_node("QuestCard") and not q.intro.visible,"pause during reading")
	click(lm.panel.get_node("SETTINGS"))
	lm._select_locale("zh_CN")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(q.intro.visible and q.intro.begin.caption==lm.text("BEGIN") and not get_tree().paused,"resume intro")
	click(q.intro.begin)
	check(not q.intro,"button starts wave")
	await get_tree().create_timer(.4).timeout
	check(wm.get_wave_time_left()<37 and q.elapsed>0,"time advances")
	game.queen.position=q.field.global_position
	q._process(.02)
	key(KEY_ESCAPE)
	check(lm.panel.get_node("QuestCard").found==q.count and q.count>0,"pause progress")
	key(KEY_ESCAPE)
	q.start(2,41)
	key(KEY_W)
	check(not q.intro and game.can_process(),"movement starts wave")
	q.start(3,46)
	key(KEY_SPACE)
	check(not q.intro and game.can_process(),"space starts wave")
	Score._shop_track()
	for i in 6:
		check(Score.current==Score.SHOPS[i%3],"record changes")
		Score._ended(Score.current)
	Score.players.market.seek(95.32)
	await get_tree().create_timer(.32).timeout
	check(Score.current=="bazaar","automatic overlap in a long shop")
	print("FAMILY CHECKS ",n," failures=",errors)
	Score.shutdown(1 if errors else 0)
