extends Node
const F=preload("res://family/Regalia.gd")
var n:=0
var errors:=0
func check(ok:bool,label:String)->void:
	n+=1
	if not ok:
		push_error(label)
		errors+=1
func _ready()->void:
	await get_tree().process_frame
	RunSession.start_new_run()
	seed(49256)
	var g:=RunSession.family
	var board:=RunSession.mutation_sockets
	var good_runs:=0
	var early_gold:=0
	var late_gold:=0
	for trial in 10000:
		var lucky:=false
		for offer in 9:
			var gift:=MutationSockets.offer(1+floori(offer/3.))
			if gift.tier in [2,3]: lucky=true
			if gift.tier==3: early_gold+=1
			if MutationSockets.offer(15).tier==3: late_gold+=1
		if lucky: good_runs+=1
	print("First three shops, no rerolls, 10000 runs: ",good_runs," with epic or legendary. Gold per 90000 early/late: ",early_gold," / ",late_gold)
	check(good_runs>2200 and good_runs<3800 and early_gold>0 and late_gold>early_gold*8,"rarity curve")
	for i in Genes.REWARDS.size():
		RunSession.shop_pending=true
		RunSession.family.quest=i
		RunSession.current_wave=i+2
		RunSession.prize_wave=i+1
		var prize:=RunSession.claim_spin()
		RunSession.family.quest=-1
		var award:=RunSession.award_hat()
		check(prize.size()==3 and prize.all(func(r):return r==award.orb) and award.orb.kind==Genes.REWARDS[i] and RunSession.award_hat().is_empty(),"reserved spin "+str(i))
	RunSession.start_new_run()
	g=RunSession.family
	seed(49256)
	var variants:={}
	var types:={}
	for j in 30000:
		var r:=MutationSockets.offer(1+j%16)
		var key:String=r.parameter if r.kind=="gain" else r.kind
		types[key]=true
		variants[key+str(r.tier)]=true
	check(variants.size()==52 and types.size()==34,"all shop variants")
	check(Genes.BOOK.size()==40,"40 special entries")
	for k in Genes.BOOK:
		var pic:=ModifierTile.glyph(Genes.make(k))
		check(pic!=null and pic.get_width()>0,k)
		if pic is AtlasTexture: check(Rect2(Vector2.ZERO,pic.atlas.get_size()).encloses(pic.region),k+" rect")
	board.equipped.assign([&"fire"])
	for i in 21:
		var recipe:Array=Genes.LINKS[i]
		board.attachments.fire={4:Genes.number(recipe[0],1),0:Genes.make("bond"),2:Genes.number(recipe[1],1)}
		g.scan(board,MutationSockets.current())
		check(g.pairs.size()==1 and g.link(i),"recipe "+str(i))
	for i in 13:
		var id:StringName=Genes.IDS[i]
		board.equipped.assign([id])
		var ring:={}
		for j in 3: ring[j]=Genes.number(Genes.NEED[i],0)
		board.attachments[id]=ring
		g.scan(board,MutationSockets.current())
		check(g.evo(i) and g.evolved.size()==1,"evolution "+str(i))
		ring.erase(1)
		g.scan(board,MutationSockets.current())
		check(g.evolved.is_empty(),"evolution removed")
	var test:=MutationSockets.new()
	test.equipped.assign([&"fire"])
	test.attachments.fire={0:Genes.make("tiara"),1:Genes.number(4,2),2:Genes.make("feed"),3:Genes.make("double"),4:Genes.number(5,1)}
	var plan:=test.resolve(false)
	check(plan.delta.dodge==3 and plan.delta.haste==4 and test.faces(&"fire")[1].growth==0,"no extra growth")
	plan=test.resolve()
	check(test.faces(&"fire")[1].growth==12,"growth in tenths")
	var dummy:=preload("res://mutations/Hatchling.gd").new()
	add_child(dummy)
	for mask in 128:
		dummy.dress(mask)
		for j in 11:
			dummy.try_on({"kid":j,"body":2},g)
			dummy.animate(.03)
			check(dummy.mask==mask and dummy.body.texture!=null and dummy.far.visible==bool(mask&1),"mask preserved")
	dummy.free()
	RunSession.start_new_run()
	RunSession.finish_wave(1,{})
	var shop=preload("res://shop/Shop.tscn").instantiate()
	shop.configure_embedded_shop(self)
	add_child(shop)
	await get_tree().process_frame
	var w=shop.wardrobe
	var c:MutationSlotsController=shop._slots_controller
	g=RunSession.family
	w.open()
	w._choose("head",2)
	check(not w.draft.has("head"),"empty inventory blocks crest")
	w.close()
	for key in Genes.BOOK: board.reserve.append(Genes.make(key))
	for i in 6: board.reserve.append(Genes.number(i,0))
	w.open()
	var total:=0
	for i in 9:
		w._section(i)
		for j in F.LABELS[i].size():
			w._choose(F.KEYS[i],j+1)
			w._process(.1)
			total+=1
			check(w.portrait.doll.jewels.look[F.KEYS[i]]==j+1,"preview")
	check(total==36 and g.wardrobe.get("head",0)==0,"preview isolated")
	w._apply()
	check(g.wardrobe.head==4 and g.wardrobe.pet==3,"apply")
	for k in Genes.QUEST:
		ElementInventory.set_mutation_slot_state([],[],3)
		board.loose.clear()
		board.reserve.clear()
		board.attachments.clear()
		var a:=Genes.number(2,1)
		a.growth=9
		board.loose[0]=Genes.make(k)
		board.loose[1]=a
		board.loose[2]=a.duplicate()
		if k=="overload":
			board.attachments.fire={0:Genes.number(4,2),1:Genes.make("feed")}
		c.refresh()
		w.open(0)
		check(not w.choices.is_empty(),k+" choices")
		check(w.index==0 and not w.actions.has_node("Theme"),"no appearance tab")
		w._redeem(w.choices[0])
		if k=="bubble": w._redeem(w.choices[0])
		check(not w.visible,k+" redeemed")
		check(RunSession.family.wardrobe==RunSession.closet.validate(RunSession.family.wardrobe),"consumed traits")
		match k:
			"copy": check(board.loose[0].growth==9,"growth copied")
			"seed": check(board.loose[1].tier==2,"upgraded")
			"overload": check(g.extra.dodge==3 and board.attachments.fire[0].growth==0,"repeat")
			"bubble": check(board.loose[1].parameter==&"damage" and board.loose[1].growth==3,"stat conversion")
			"gear": check(c._unlocked_count==4,"unlock")
			"candy": check(g.free==3,"rerolls")
			"mother": check(board.loose.size()==4,"two gifts")
			"plush": check(board.loose.size()==1,"merged")
			"wing": check(ElementInventory.get_owned_ids().size()==1,"free mutation")
			"dna": check(board.loose[0].kind=="bond","bond")
			"nectar_q": check(board.loose[1].growth==39,"nectar")
		await get_tree().process_frame
	var owned:=ElementInventory.get_owned_ids()
	check(owned.size()==1,"one free mutation")
	var id_:StringName=owned[0]
	var host_slot:int=ElementInventory.unlock_order()[0]
	var ids:Array[StringName]=ElementInventory.get_game_slot_ids()
	ids[host_slot]=id_
	ElementInventory.set_mutation_slot_state([],ids,4)
	board.attachments[id_]={0:Genes.make("rage"),1:Genes.number(5,3),2:Genes.make("bond"),3:Genes.number(4,2)}
	c.refresh()
	shop._on_slots_changed()
	check(g.has("rage") and g.link(12),"socket activation")
	await get_tree().process_frame
	shop._inspect.show_info(Vector2(80,80),1.,ElementInventory.find_element(id_),board.faces(id_)[2],2,false)
	check(shop._inspect.value==LocaleManager.text("PAIR12"),"preview recipe")
	shop._inspect.hide()
	var mouse:=InputEventMouseButton.new()
	mouse.position=c._face_center(c._slot_items[host_slot],0)
	mouse.button_index=MOUSE_BUTTON_RIGHT
	mouse.pressed=true
	c._input(mouse)
	check(not g.has("rage") and g.link(12),"remove curse and preserve link")
	check(board.loose.values().any(func(r):return r.kind=="rage"),"removed orb in bag")
	shop.free()
	RunSession.start_new_run()
	g=RunSession.family
	check(g.extra.dodge==0 and g.free==0 and g.favorite.is_empty() and g.wardrobe.get("pet")==null,"run reset")
	var queen=preload("res://units/zergs/queen/Queen.tscn").instantiate()
	add_child(queen)
	var stats=queen.get_node("QueenRuntimeStats")
	var view=queen.get_node("Visual")
	var spawner=queen.get_node("SwarmSpawner")
	for i in 21: g.pairs[i]=true
	for i in 13: g.evolved[i]=true
	for k in Genes.HEX: g.active[k]=true
	g.curses=8
	g.stages=[3,3,3,3,3,3]
	g.leaders=[0,1]
	for i in 10:
		RunSession.configure_family(F.random_look())
		view._process(.1)
		g.tick(queen,stats,.1,true)
		stats.heal(12)
		stats.take_damage(19)
		g.hit(Vector2.ZERO,g.damage(8.,Vector2.ONE))
		check(view.doll.jewels.pins.has("horns"),"demon")
	for j in 2:
		var egg:=GrubletBirthEffect.new()
		add_child(egg)
		egg.setup(preload("res://units/zergs/grublet/Grublet.tscn"))
		egg.play()
		egg._spawn_grublet_at(Vector2(200,200))
		egg.queue_free()
	check(get_tree().get_node_count_in_group("grublets")==1 and g.charge==1.,"one growing grublet")
	for u in get_tree().get_nodes_in_group("grublets"): u.queue_free()
	g.active.clear()
	g.curses=0
	g.pairs.clear()
	RunSession.configure_family({})
	check(not view.doll.jewels.pins.has("horns"),"demon cleared")
	spawner.suspended=true
	queen.queue_free()
	await get_tree().create_timer(2.7).timeout
	print("GENES CHECKS ",n," failures=",errors)
	Score.shutdown(1 if errors else 0)
