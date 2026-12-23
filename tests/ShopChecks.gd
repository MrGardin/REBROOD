extends Node

const MS = preload("res://shop/modifiers/MutationSockets.gd")
const Style = preload("res://mutations/Styles.gd")
var failures := 0
var shop
var panel


func check(ok: bool, why: String) -> void:
	if not ok:
		failures+=1
		push_error(why)

func check_card(data: ElementData, rec: Dictionary, face := -1) -> void:
	var edge := get_viewport().get_visible_rect().size
	for p in [Vector2.ZERO,edge,Vector2(edge.x,0),Vector2(0,edge.y)]:
		panel.show_info(p,shop._get_scale_factor(),data,rec,face,face<0)
		check(Rect2(Vector2.ZERO,edge).encloses(panel.get_global_rect()),panel.title+" outside")
	check(panel.body_size()>=15,panel.title+" small")
	var copy := " ".join(panel.rows).to_lower()
	check(copy.length()>5 and copy.length()<145,panel.title+" length")
	for term in ["кокон","радиус","подиум","накоплено","база","сейчас","кружки"," / "]:
		check(not term in copy,"Unclear "+panel.title)
	if rec.is_empty() and data and data.element_id==&"curse":
		check("20%" in copy and "3 с" in copy and "удар" in copy,"Chance and duration")

func _ready() -> void:
	seed(122)
	var args := OS.get_cmdline_user_args()
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1360,768) if args.is_empty() else Vector2i(int(args[0]),int(args[1]))
	await get_tree().process_frame
	RunSession.start_new_run()
	RunSession.finish_wave(1,{})
	shop=preload("res://shop/Shop.tscn").instantiate()
	shop.configure_embedded_shop(self)
	add_child(shop)
	panel=shop._inspect
	var ctrl: MutationSlotsController=shop._slots_controller
	shop.set_process(false)
	await get_tree().process_frame
	var cat := ElementInventory.get_catalog()
	check(cat.size()==13,"catalog")
	for data in cat:
		check_card(data,{})
		print(panel.title," ",panel.body_size()," ", " ".join(panel.rows))
	for tier in [0,2,3]:
		for i in 4:
			var record := MS.roll(1)
			record.tier=tier
			record.parameter=MS.PARAMETERS[i]
			record.value=MS.STEP[i]*[1,1,2,4][tier]
			check_card(null,record)
			check(panel.value.get_slice(" ",0)==BroodUI.signed_amount(record.value) and panel.tint==BroodUI.UP,"amount")
	var gain := MS.roll(1)
	gain.parameter=&"damage"
	gain.value=0.08
	var arrow := gain.duplicate()
	arrow.tier=1
	arrow.kind="double"
	var feed := arrow.duplicate()
	feed.kind="feed"
	check_card(null,arrow)
	check_card(null,feed)
	check(BroodUI.change(-1)==BroodUI.DOWN,"negative")
	for mask in 128:
		var items := []
		for j in 7:
			if mask & (1<<j): items.append(ElementInventory.find_element(Style.IDS[j]))
		check(Style.mask(items)==mask,"mask")
		if mask & ~32: check(Style.form(mask,null)!=null,"art")
	var types := [{},gain,arrow,feed]
	for n in 1024:
		var ring := {}
		for face in 5:
			var t: Dictionary = types[(n>>(2*face))&3]
			if not t.is_empty(): ring[face]=t.duplicate()
		var pairs := MS.links(ring)
		var selected := []
		for src in 5:
			if not ring.has(src) or ring[src].kind!="double": continue
			var dst := -1
			for step in range(1,5):
				var j := (src+step)%5
				if ring.has(j) and ring[j].kind!="double" and not j in selected:
					dst=j
					break
			check(pairs.get(src,-1)==dst,"pair "+str(n))
			if dst>=0: selected.append(dst)
		var trial := MS.new()
		trial.equipped.append(&"fire")
		trial.attachments[&"fire"]=ring
		var result := trial.resolve()
		var factor := 1.0
		for j in ring:
			if ring[j].kind=="feed": factor+=0.2 if j in selected else 0.1
		for j in ring:
			if ring[j].kind=="gain":
				check(is_equal_approx(result.amounts[j],0.08*factor*(2 if j in selected else 1)),"gain "+str(n))
	print("128 masks, 1024 socket arrangements")
	panel.hide()
	await shop._on_reset_pressed()
	await shop._purchase_element(0)
	check(ctrl.has_inventory_item(0),"purchase")
	var slot: int = ElementInventory.unlock_order()[0]
	ctrl._start_drag(0,true)
	await ctrl._finish_drag(false,ctrl._slots[slot].get_global_rect().get_center())
	var host := ctrl._slot_items[slot]
	var id := ctrl._icon_id(host)
	check(id!=&"" and id in RunSession.mutation_sockets.equipped,"equip")
	for k in 5:
		var r: Dictionary=[arrow,gain,feed,arrow,feed][k]
		await ctrl.add_purchased_modifier(r.duplicate(),shop._modifier_cards[0])
		ctrl._start_drag(0,true)
		await ctrl._finish_drag(false,ctrl._face_center(host,k))
		var hit := ctrl.inspect_at(ctrl._face_center(host,k))
		check(hit.get("face",-1)==k,"socket "+str(k))
	var live := RunSession.mutation_sockets.faces(id)
	check(live.size()==5,"five faces")
	check_card(ElementInventory.find_element(id),live[1],1)
	check(panel.value=="+0,208" and live[1].growth==0.0,"preview "+panel.value)
	var mouse := InputEventMouseButton.new()
	mouse.position=ctrl._face_center(host,0)
	mouse.pressed=true
	mouse.button_index=MOUSE_BUTTON_LEFT
	ctrl._input(mouse)
	await ctrl._finish_drag(false,ctrl._face_center(host,2))
	check(live[2].kind=="double" and live[0].kind=="feed","swap")
	await ctrl._on_upgrade_pressed()
	check(ctrl._unlocked_count==4,"upgrade")
	var plan := RunSession.settle_shop()
	check(not plan.is_empty() and RunSession.settle_shop().is_empty(),"settlement once")
	var harvest := preload("res://shop/modifiers/Harvest.gd").new()
	add_child(harvest)
	await harvest.play(plan,ctrl,shop._totals)
	harvest.queue_free()
	check(is_equal_approx(MS.current().damage,4+plan.delta.damage),"settlement total")
	for k in Foley.bank:
		var wav: AudioStreamWAV=Foley.bank[k]
		check(wav!=null and wav.get_length()>0 and wav.loop_mode==0,"sound "+k)
	check(AudioServer.get_bus_index("Music")==-1 and not DirAccess.dir_exists_absolute("res://audio/music"),"music")
	await shop.play_exit()
	shop.queue_free()
	await get_tree().create_timer(0.85).timeout
	print("SHOP CHECKS ",get_viewport().get_visible_rect().size," failures=",failures)
	get_tree().quit(1 if failures else 0)
