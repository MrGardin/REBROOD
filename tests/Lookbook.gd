extends Node
## Offscreen proof sheet for systems without a GPU. Reads sprite poses and the
## actual deformed body mesh. No particles, postprocessing or screen shaders.
const F=preload("res://family/Regalia.gd")
const Rig=preload("res://units/zergs/queen/rig/Doll.gd")
const Cap=preload("res://mutations/WinterCap.gd")
const Kid=preload("res://mutations/Hatchling.gd")
const SETS=[
{"head":1,"neck":1,"pet":1,"body":0,"trail":1,"egg":2},
{"head":2,"neck":3,"back":3,"tail":2,"body":1,"trail":3,"egg":2,"kid":10},
{"head":4,"neck":2,"back":1,"tail":3,"trail":4,"egg":1},
{"head":3,"face":2,"neck":3,"back":4,"egg":3,"body":2,"kid":3},
{"head":2,"face":3,"neck":1,"back":2,"body":4,"tail":1,"egg":4,"kid":7},
{"face":1,"head":2,"back":5,"tail":3,"body":2,"egg":3,"kid":5}]
var frame:=Image.create(1500,1246,false,Image.FORMAT_RGBA8)
var cache:={}
func data(tex:Texture2D)->Image:
	if not cache.has(tex):
		var img:Image=tex.get_image()
		if img.is_compressed(): img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		cache[tex]=img
	return cache[tex]
func paint(tex:Texture2D,rect:Rect2,tr:Transform2D,tint:=Color.WHITE,flip:=false)->void:
	if not tex: return
	var im:=data(tex)
	var box:=Rect2i((tr*rect).grow(2.1)).intersection(Rect2i(Vector2i.ZERO,frame.get_size()))
	var inv:=tr.affine_inverse()
	var factor:=Vector2(im.get_size())/rect.size
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			var p:Vector2=(inv*Vector2(x+.5,y+.5)-rect.position)*factor
			if flip: p.x=im.get_width()-p.x
			if p.x>=0 and p.y>=0 and p.x<im.get_width() and p.y<im.get_height():
				var c:=im.get_pixelv(Vector2i(p))*tint
				if c.a>.01: frame.set_pixel(x,y,frame.get_pixel(x,y).blend(c))
func mesh(d)->void:
	var im:=data(d.BODY)
	for n in range(0,d.indices.size(),3):
		var i:int=d.indices[n]
		var j:int=d.indices[n+1]
		var k:int=d.indices[n+2]
		var a:Vector2=d.to_global(d.points[i])
		var b:Vector2=d.to_global(d.points[j])
		var c:Vector2=d.to_global(d.points[k])
		var box:=Rect2i(Rect2(a,Vector2.ZERO).expand(b).expand(c).grow(2.1)).intersection(Rect2i(Vector2i.ZERO,frame.get_size()))
		var uv:=Transform2D(d.coords[j]-d.coords[i],d.coords[k]-d.coords[i],d.coords[i])
		var inv:=Transform2D(b-a,c-a,a).affine_inverse()
		for y in range(box.position.y,box.end.y):
			for x in range(box.position.x,box.end.x):
				var p:=inv*Vector2(x+.5,y+.5)
				if p.x>=-.0001 and p.y>=-.0001 and p.x+p.y<=1.0001:
					var u:Vector2=(uv*p)*Vector2(im.get_size())
					var col:Color=im.get_pixelv(Vector2i(u).clamp(Vector2i.ZERO,im.get_size()-Vector2i.ONE))*d.self_modulate
					frame.set_pixel(x,y,frame.get_pixel(x,y).blend(col))
func render(node:Node2D)->void:
	if not node.visible: return
	for c in node.get_children():
		if c is Node2D and c.show_behind_parent: render(c)
	if node is Rig: mesh(node)
	if node is Sprite2D and node.texture:
		paint(node.texture,node.get_rect(),node.global_transform,node.self_modulate*node.modulate,node.flip_h)
	if node is Cap:
		paint(node.texture,Rect2(-177,-331,393,337),node.global_transform)
		var pom:=AtlasTexture.new()
		pom.atlas=node.SHEET
		pom.region=node.POM
		paint(pom,Rect2(Vector2(127,-127)+node.pom_motion*.66,Vector2(112,106)),node.global_transform)
	for c in node.get_children():
		if c is Node2D and not c.show_behind_parent: render(c)
func stamp(tex:Texture2D,p:Vector2,width:float)->void:
	var s:=tex.get_size()
	var r:=s*width/maxf(s.x,s.y)
	paint(tex,Rect2(p-r*.5,r),Transform2D.IDENTITY)
func _ready()->void:
	await get_tree().process_frame
	frame.fill(Color("211528"))
	var rig:=Rig.new()
	var kid:=Kid.new()
	add_child(rig)
	add_child(kid)
	for i in SETS.size():
		var g:=Genes.new()
		if i==5: g.curses=4;g.active.rage=true
		var p:=Vector2(500*(i%3),364*floori(i/3.))
		var col:=Color(["513450","303458","453047","33284f","4e3142","382345"][i])
		for y in 350:
			var pad:=roundi(20-sqrt(400-pow(maxf(0.,absf(y-175)-155),2.)))
			frame.fill_rect(Rect2i(Vector2i(p)+Vector2i(8+pad,7+y),Vector2i(484-2*pad,1)),col.lerp(col.darkened(.37),y/350.))
		rig.dress(0,false)
		rig.adorn(SETS[i],g)
		rig.scale=Vector2.ONE*.239
		rig.position=p+Vector2(85.,23.)
		for k in 6: rig.pose(k*.12,2.2,.25,0.,&"joy",Vector2.ZERO,0.,0.,0.)
		rig.pose(.89,2.2,.25,0.,&"joy",Vector2.ZERO,0.,0.,0.)
		render(rig)
		kid.dress([0,1,32,4,16,27][i])
		kid.try_on(SETS[i],g)
		kid.scale=Vector2.ONE*.261
		kid.position=p+Vector2(78,278)
		kid.phase=.17
		kid.animate(.64)
		render(kid)
		stamp(F.shell(SETS[i]),p+Vector2(435,303),74.)
	var records:Array=[]
	for i in 6: records.append(Genes.number(i,i%4))
	for k in Genes.special()+Genes.HEX+Genes.QUEST: records.append(Genes.make(k))
	for i in records.size():
		var j:=i%12
		var pt:=Vector2(90+j*120+(120 if i>=36 else 0),781+floori(i/12.)*94)
		stamp(ModifierTile.RIMS[records[i].tier],pt,91)
		var is_gold:bool=records[i].tier==3
		stamp(ModifierTile.glyph(records[i]),pt+Vector2(0,5 if is_gold else 0),50 if is_gold else 57)
	frame.fill_rect(Rect2i(0,1119,1500,127),Color("3d2843"))
	for j in 12:
		var tex:=preload("res://game/quests/Illustration.gd").icon(j+40)
		stamp(tex,Vector2(90+j*120,1182),103.)
	var args:=OS.get_cmdline_user_args()
	print("Sheet ",frame.save_png(args[0] if args.size() else "user://Looks.png"))
	Score.shutdown(0)
