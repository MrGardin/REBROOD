extends Control
const W=preload("res://menu/Widgets.gd")
const U=preload("res://scripts/BroodUI.gd")
const F=preload("res://family/Regalia.gd")
const DESIGN=Vector2(1112,646)
const PAGE=8
var slots:MutationSlotsController
var board:=Control.new()
var actions:=Control.new()
var portrait:=preload("res://scripts/QueenPortrait.gd").new()
var pet:=preload("res://mutations/Hatchling.gd").new()
var egg:=Sprite2D.new()
var draft:Dictionary
var section:=0
var time:=0.
var index:=-1
var token:Dictionary
var choices:=[]
var page:=0
var source:Dictionary
var marked:={}
var hint:=""
var child_page:=0
var by_stat:=false
var reverse_order:=false
var options:Array[Dictionary]=[]
func _ready()->void:
	hide()
	add_to_group("outfit_picker")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(board)
	board.size=DESIGN
	board.draw.connect(_paint)
	for part in [portrait,pet,egg,actions]: board.add_child(part)
	actions.size=DESIGN
	actions.mouse_filter=MOUSE_FILTER_IGNORE
	resized.connect(layout)
	layout()
func layout()->void:
	var k:=minf(size.x/1180.,size.y/710.)
	board.scale=Vector2.ONE*k
	board.position=((size-DESIGN*k)*.5).round()
	queue_redraw()
func open(slot:=-1)->void:
	index=slot
	page=0
	RunSession.sync_closet()
	child_page=0
	marked=RunSession.closet.fresh.duplicate()
	if index<0:
		for i in 10:
			if RunSession.closet.unseen(i):
				section=i
				break
		RunSession.closet.fresh.clear()
	hint=""
	draft=RunSession.family.wardrobe.duplicate(true)
	source={}
	if index>=0:
		if not slots.has_inventory_item(index) or not slots._inventory_items[index] is ModifierTile: return
		token=slots._inventory_items[index]._record
	show()
	_refresh()
	Foley.cue("open")
func close()->void:
	hide()
	options.clear()
	choices.clear()
func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton and e.pressed:
		accept_event()
		if e.button_index==MOUSE_BUTTON_RIGHT or not board.get_global_rect().has_point(e.position): close()
func _process(dt:float)->void:
	if not visible: return
	time+=dt
	if not portrait.visible: return
	var t:=fmod(time,7.)
	portrait.position=Vector2(515,276)
	portrait.rotation=.022*sin(time*2.)
	portrait.scale=Vector2.ONE*250./1110.
	portrait.doll.pose(time,time*7.,.41+.38*sin(time*1.45),0.,&"joy",Vector2(.2,.03),maxf(0.,1.-absf(t-2.)*12.),0.,.03*sin(time*2.))
	pet.position=Vector2(497,461-7*absf(sin(time*4.)))
	pet.running=.54
	egg.rotation=.084*sin(time*5.)
func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("110a1dd4"))
func _paint()->void:
	W.relief(board,Rect2(Vector2.ZERO,DESIGN),Color("724153"),U.RIM,33,11)
	board.draw_style_box(U.box(Color("2a1933"),Color("af7364"),25,3),Rect2(15,16,1082,612))
	if index>=0:
		U.stamp(board,ModifierTile.glyph(token),Rect2(55,35,86,86),4)
		U.text(board,Rect2(144,33,824,51),Genes.title(token),34,U.RIM)
		U.text(board,Rect2(145,84,822,37),Genes.description(token.kind),21)
		if choices.is_empty(): U.text(board,Rect2(97,247,916,100),LocaleManager.text("NO_CHOICES"),24,U.RIM)
	else:
		U.text(board,Rect2(286,28,523,52),LocaleManager.text("LOOK_TITLE"),33,U.RIM)
		board.draw_style_box(U.box(Color("422440"),Color("86536a"),30,3),Rect2(289,93,511,427))
		U.text(board,Rect2(318,96,450,36),LocaleManager.text("LOOK"),23,U.UP)
		if not RunSession.closet.owned.keys().any(func(key):return key.begins_with(RunSession.closet.KEYS[section]+"_")):
			U.text(board,Rect2(812,291,270,48),LocaleManager.text("GET_TRAITS"),16,U.RIM)
		U.text(board,Rect2(810,95,268,45),LocaleManager.text("PART"+str(section)),24,U.RIM)
		U.text(board,Rect2(286,516,516,32),hint if hint else LocaleManager.text("LOOK_DESC"),17)
func button(key:String,rect:Rect2,title:String,fn:Callable,color:=W.OCEAN,fs:=20)->Button:
	var b:=W.make(actions,rect,key,color,fs,"",fn)
	b.caption=title
	return b
func card(key:String,rect:Rect2,tex:Texture2D,title:String,desc:String,fn:Callable,color:=W.OCEAN)->Button:
	var b:=button(key,rect,"",fn,color)
	var side:=rect.size.y-14
	W.picture_on(b,"Art",Rect2(10,6,side,side),tex)
	var w:=rect.size.x-side-28
	var x:=side+16
	if desc.is_empty():
		_line(b,"Title",x,w,rect.size.y*.5-1,title,20)
	elif rect.size.y<50:
		_line(b,"Title",x,w,16,title,16)
		_line(b,"Details",x,w,31,desc,14,U.RIM)
	else:
		var wrap:=U.FONT.get_string_size(desc,0,-1,16).x>w-6
		_line(b,"Title",x,w,18 if wrap else 22,title,20)
		if not wrap:
			_line(b,"Details",x,w,51,desc,16,U.RIM)
			return b
		# Balance two lines at a word boundary, even for long prize descriptions.
		var split:=desc.length()/2
		var best:=INF
		for i in desc.length():
			if desc[i]!=" " and LocaleManager.locale!="zh_CN": continue
			var diff:=absf(U.FONT.get_string_size(desc.left(i),0,-1,16).x-U.FONT.get_string_size(desc.substr(i+1),0,-1,16).x)
			if diff<best:
				best=diff
				split=i
		_line(b,"Details",x,w,40,desc.left(split),16,U.RIM)
		_line(b,"More",x,w,58,desc.substr(split).strip_edges(),16,U.RIM)
	return b

func _line(b:Button,key:String,x:float,w:float,y:float,words:String,fs:int,color:=U.PAPER)->void:
	while fs>11 and U.FONT.get_string_size(words,0,-1,fs).x>w-4: fs-=1
	var label:=W.label_on(b,key,Rect2(x,0,w,1),words,fs,color)
	label.position.y=roundf(y-label.get_combined_minimum_size().y*.5)

func _refresh()->void:
	for c in actions.get_children():
		actions.remove_child(c)
		c.queue_free()
	for c in [portrait,pet,egg]: c.visible=index<0
	board.queue_redraw()
	if index>=0:
		_prize()
		return
	portrait.preview(draft,RunSession.family)
	pet.dress(preload("res://mutations/Styles.gd").mask(ElementInventory.get_equipped_elements()),ElementInventory.active_skin(ElementInventory.get_equipped_elements()))
	pet.try_on(draft,RunSession.family)
	pet.scale=Vector2.ONE*.257
	egg.texture=F.shell(draft)
	egg.scale=Vector2.ONE*74./egg.texture.get_height()
	egg.position=Vector2(618,460)
	var closet=RunSession.closet
	for i in 10:
		var key:String=closet.KEYS[i]
		var n:int=draft.get(key,0)
		var tab:=card(key,Rect2(37,39+i*49,232,43),F.badge(i,n),LocaleManager.text("PART"+str(i)),F.label(i,n),_section.bind(i),W.GREEN if i==section else Color("603653"))
		for id in marked:
			if id.begins_with(key+"_"):
				W.picture_on(tab,"New",Rect2(200,7,26,26),preload("res://art/morph/quest/14.png"))
				break
	var pick:String=closet.KEYS[section]
	var owned:Array[int]=[]
	for n in (11 if section==9 else F.LABELS[section].size()+1):
		if closet.allowed(section,n): owned.append(n)
	child_page=clampi(child_page,0,(owned.size()-1)/6)
	var start:=child_page*6
	for j in mini(6,owned.size()-start):
		var n:int=owned[j+start]
		var item:=card("Pick"+str(n),Rect2(818,148+j*60,250,51),F.badge(section,n),F.label(section,n,true),"",_choose.bind(pick,n),W.GREEN if draft.get(pick,0)==n else W.OCEAN)
		if marked.has(closet.code(section,n)):
			W.picture_on(item,"New",Rect2(219,1,28,28),preload("res://art/morph/quest/14.png"))
	if owned.size()>6: button("NextKids",Rect2(820,510,246,36),LocaleManager.text("MORE_LOOK"),_kids,W.BERRY,17)
	button("Reset",Rect2(433,558,206,48),LocaleManager.text("LOOK_RESET"),_reset,W.WALNUT)
	button("Apply",Rect2(841,558,224,48),LocaleManager.text("LOOK_APPLY"),_apply,W.GREEN,23)
	button("Back",Rect2(39,558,231,48),LocaleManager.text("LOOK_CANCEL"),close,W.WALNUT)

func _choose(k:String,n:int)->void:
	var i:int=RunSession.closet.KEYS.find(k)
	if i<0 or not RunSession.closet.allowed(i,n): return
	draft[k]=n
	marked.erase(RunSession.closet.code(i,n))
	_refresh()
func _kids()->void:
	child_page=1-child_page
	_refresh()
func _section(i:int)->void:
	section=i
	child_page=0
	_refresh()
func _reset()->void:
	draft={}
	_refresh()
func _apply()->void:
	RunSession.configure_family(draft)
	Foley.cue("collect")
	close()
func _place(j:int)->Rect2:
	return Rect2(48+513*(j%2),169+91*floori(j/2.),501,78)
func _navigation(fn:Callable)->void:
	button("Back",Rect2(414,552,284,51),LocaleManager.text("BACK"),fn,W.WALNUT)
	if choices.size()<=PAGE: return
	if page>0: button("Prev",Rect2(49,552,191,51),LocaleManager.text("GOPREV"),_page.bind(-1))
	if (page+1)*PAGE<choices.size(): button("Next",Rect2(868,552,191,51),LocaleManager.text("GONEXT"),_page.bind(1))
	W.label_on(actions,"Page",Rect2(711,552,143,51),"%d / %d"%[page+1,ceili(float(choices.size())/PAGE)],22)
func _page(step:int)->void:
	page+=step
	_refresh()
func _gift_pool()->Array:
	# Three distinct options. Rare traits dominate early, even after winning a spin.
	var u:=MutationSockets.progress(RunSession.current_wave)
	var tiers:=[Genes.RARE.duplicate(),Genes.EPIC.duplicate(),Genes.GOLD.duplicate()]
	var pool:=[]
	for i in 3:
		var p:=randf()
		var tier:=2 if p<lerpf(.004,.12,u) else (1 if p<lerpf(.05,.48,u) else 0)
		var options_left:Array=tiers[tier]
		pool.append(options_left.pop_at(randi_range(0,options_left.size()-1)))
	return pool

func _prize()->void:
	var k:String=token.kind
	var bag:=slots._sockets
	choices=[]
	options=slots.copy_options()
	if k in ["mother","gear"] and (k=="mother" or slots._unlocked_count>=slots.SLOT_COUNT) or (k=="bubble" and not source.is_empty()):
		for i in 6:
			if k=="bubble" and source.parameter==MutationSockets.PARAMETERS[i]: continue
			choices.append({"stat":i,"record":source,"name":Genes.stat(i),"icon":ModifierTile.ICONS[MutationSockets.PARAMETERS[i]]})
	elif k in ["candy","gear"]:
		choices.append({"name":LocaleManager.text("USE_ONE"),"icon":ModifierTile.glyph(token)})
	elif k in ["dna","pearl","wing"]:
		if not token.has("draw"):
			var pool:=_gift_pool()
			if k=="dna":
				pool.erase("bond")
				pool.push_front("bond")
			if k=="wing":
				var missing:=ElementInventory.get_catalog().filter(func(e):return not ElementInventory.is_owned(e.element_id))
				missing.shuffle()
				if not missing.is_empty(): pool=missing
			token.draw=pool.slice(0,3)
		for item in token.draw:
			if item is ElementData:
				if not ElementInventory.is_owned(item.element_id):
					choices.append({"mutation":item,"name":LocaleManager.text("TITLE_"+item.element_id),"icon":item.icon})
			else:
				choices.append({"gift":item,"name":LocaleManager.text("ITEM_"+item),"sub":Genes.description(item),"icon":ModifierTile.glyph(Genes.make(item))})
		if choices.is_empty():
			token.erase("draw")
			_prize()
			return
	elif k=="overload":
		for id in bag.attachments:
			if not bag.faces(id).values().any(func(x):return x.kind=="gain"): continue
			choices.append({"host":id,"name":LocaleManager.text("TITLE_"+id),"icon":ElementInventory.find_element(id).icon})
	else:
		options.sort_custom(_precedes)
		button("BY_RARITY",Rect2(258,122,286,34),LocaleManager.text("BY_GRADE"),_sort.bind(false),W.GREEN if not by_stat else W.OCEAN,17)
		button("BY_STAT",Rect2(555,122,286,34),LocaleManager.text("BY_PARAM"),_sort.bind(true),W.GREEN if by_stat else W.OCEAN,17)
		for x in options:
			var r:Dictionary=x.record
			if r.tier>=3 and k in ["seed","plush"]: continue
			if k=="plush":
				var both:=options.filter(func(o):return not is_same(o.record,r) and o.record.parameter==r.parameter and o.record.tier==r.tier)
				if both.is_empty(): continue
				x.partner=both[0].record
			x.name=Genes.title(r)+"  +"+U.num(r.value+r.growth*.1)
			x.sub=Genes.grade(r.tier)+"   •   "+(LocaleManager.text("STORED") if x.has("reserve") else (LocaleManager.text("BAG_NAME") if x.id==&"" else LocaleManager.text("TITLE_"+x.id)))+"  "+str(x.slot)
			x.icon=ModifierTile.glyph(r)
			choices.append(x)
	page=clampi(page,0,maxi(0,ceili(choices.size()/float(PAGE))-1))
	for j in mini(PAGE,choices.size()-page*PAGE):
		var a:Dictionary=choices[page*PAGE+j]
		card("Source"+str(j),_place(j),a.icon,a.name,a.get("sub",""),_redeem.bind(a))
	_navigation(close)
func _redeem(choice:Dictionary)->void:
	if token.kind=="bubble" and source.is_empty():
		source=choice.record
		page=0
		_refresh()
	elif slots.redeem(index,token,choice): close()
func _sort(stat:bool)->void:
	reverse_order=not reverse_order if by_stat==stat else false
	by_stat=stat
	page=0
	_refresh()
func _precedes(a:Dictionary,b:Dictionary)->bool:
	var x:Dictionary=a.record
	var y:Dictionary=b.record
	var i:=MutationSockets.PARAMETERS.find(x.parameter)
	var j:=MutationSockets.PARAMETERS.find(y.parameter)
	if by_stat and i!=j: return i>j if reverse_order else i<j
	if x.tier!=y.tier: return x.tier<y.tier if reverse_order and not by_stat else x.tier>y.tier
	if i!=j: return i<j
	return x.growth>y.growth
func _retranslate_interface()->void:
	if visible: _refresh()
