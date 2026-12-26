extends RefCounted
## An equipped socket is still owned. Rebuild from committed inventory only,
## so a drag preview cannot revoke a trait or trigger another notification.
const KEYS=["head","face","neck","back","body","tail","trail","pet","egg","kid"]
const SOURCES=[
	["tune haste copy tiara","damage rage","dragon heavy","clock copy gear"],
	["maw hunger candy","dodge","mirror candy","bubble butterfly"],
	["health_regen plush","rose honey mother","heavy max_health"],
	["heavy seed","hunger nectar_q gear","wing butterfly","rage damage","mother factory"],
	["overload spark","nectar_q honey","slime bubble galaxy","feed luck dice","glass"],
	["double dna bond","haste wing","maw dna"],
	["bubble dodge","health_regen honey","overload spark","candy rage","vortex mirror"],
	["only maw pearl","tune phoenix purse treasure","pearl glutton"],
	["summon_rate mother","barren heavy","wing clock nectar_q hour","mother hive twins"],
	["tune haste copy tiara","mirror candy","health_regen butterfly plush","damage seed","mother double","clock copy gear","wing butterfly","haste dna","dragon heavy"]]
var owned:={}
var fresh:={}
func sync(bag:MutationSockets)->void:
	var inventory:={}
	var all:=bag.loose.values()+bag.reserve
	for id in bag.attachments:
		inventory[String(id)]=true
		all.append_array(bag.attachments[id].values())
	for r in all: inventory[String(r.parameter if r.kind=="gain" else r.kind)]=true
	var next:={}
	for i in KEYS.size():
		for j in SOURCES[i].size():
			for src in SOURCES[i][j].split(" "):
				if inventory.has(src):
					var key:=code(i,j+(2 if i==9 else 1))
					next[key]=true
					if not owned.has(key): fresh[key]=true
					break
	owned=next
	for key in fresh.keys():
		if not owned.has(key): fresh.erase(key)
func code(i:int,n:int)->String:
	return KEYS[i]+"_"+str(n)
func allowed(i:int,n:int)->bool:
	return n==0 or (i==9 and n==1) or owned.has(code(i,n))
func validate(d:Dictionary)->Dictionary:
	var safe:={}
	for i in KEYS.size():
		var n:int=d.get(KEYS[i],0)
		if n>0 and allowed(i,n): safe[KEYS[i]]=n
	return safe
func unseen(i:int)->bool:
	for key in fresh:
		if key.begins_with(KEYS[i]+"_"): return true
	return false
