extends RefCounted
## Closed profile lofts. Coordinates are height, horizontal and depth radii,
## then the X displacement of each cross-section.
static func sculpt(profile: Array, skirt := false) -> ArrayMesh:
	var rings: Array[PackedVector3Array] = []
	for i in profile.size()-1:
		var a: Vector4 = profile[maxi(0,i-1)]
		var b: Vector4 = profile[i]
		var c: Vector4 = profile[i+1]
		var d: Vector4 = profile[mini(profile.size()-1,i+2)]
		for j in (6 if i==profile.size()-2 else 5):
			var t := j/5.0
			var v := .5*(2*b+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)
			var ring := PackedVector3Array()
			for k in 64:
				var angle := TAU*k/64.0
				var hem := maxf(0,1.0-absf(v.x+1.01)*3.6) if skirt else 0.0
				var r := 1.0+.057*cos(6*angle)*hem
				ring.append(Vector3(v.w+cos(angle)*v.y*r,v.x-.034*hem*cos(6*angle),sin(angle)*v.z*r))
			rings.append(ring)
	return _join(rings,false)

static func sweet() -> ArrayMesh:
	var rings: Array[PackedVector3Array] = []
	for bevel in [Vector2(-.169,.086),Vector2(-.142,.132),Vector2(-.088,.154),
			Vector2(.088,.154),Vector2(.140,.138),Vector2(.168,.107),Vector2(.17,.084)]:
		var ring := PackedVector3Array()
		for j in 4:
			var corner := Vector2(.398 if j==0 or j==3 else -.398,.465 if j<2 else -.465)
			for k in 9:
				var p: Vector2 = corner+Vector2.from_angle((j+k/8.0)*PI*.5)*bevel.y
				ring.append(Vector3(p.x,p.y,bevel.x))
		rings.append(ring)
	return _join(rings,true)

static func _join(rings: Array[PackedVector3Array], along_z: bool) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var count := rings[0].size()
	for i in rings.size():
		for k in count:
			var v := rings[i][k]
			verts.append(v)
			var across := rings[i][(k+1)%count]-rings[i][posmod(k-1,count)]
			var up := rings[mini(i+1,rings.size()-1)][k]-rings[maxi(i-1,0)][k]
			var normal := across.cross(up) if along_z else up.cross(across)
			if i==0 or i==rings.size()-1:
				normal = (Vector3.BACK if along_z else Vector3.UP)*(-1 if i==0 else 1)
			normals.append(normal.normalized())
			if i==0: continue
			var a := (i-1)*count+k
			var b := (i-1)*count+(k+1)%count
			indices.append_array(PackedInt32Array([a,b,a+count,b,b+count,a+count]))
	var last := (rings.size()-1)*count
	for i in range(1,count-1):
		indices.append_array(PackedInt32Array([0,i+1,i,last,last+i,last+i+1]))
	# Clockwise front faces in Godot.
	if along_z:
		indices.reverse()
	else:
		for i in range(indices.size()-6*(count-2),indices.size(),3):
			var old := indices[i]
			indices[i] = indices[i+1]
			indices[i+1] = old
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func body() -> ArrayMesh:
	return sculpt([Vector4(-1.055,.018,.016,.07),Vector4(-1.04,.8,.82,.08),
		Vector4(-.96,1.22,1.04,.1), Vector4(-.82,1.26,1.08,.08),
		Vector4(-.55,1.14,1.06,.04), Vector4(.08,1.11,1.07,0),
		Vector4(.58,.99,.936,0), Vector4(.96,.703,.676,0),
		Vector4(1.18,.34,.325,0), Vector4(1.225,.009,.009,0)],true)

static func horn() -> ArrayMesh:
	return sculpt([Vector4(-.08,.12,.12,0),Vector4(.04,.214,.199,0),
		Vector4(.22,.161,.14,.015),Vector4(.41,.077,.07,.076),Vector4(.449,.006,.006,.104)])

static func haunch() -> ArrayMesh:
	return sculpt([Vector4(-.79,.05,.05,0),Vector4(-.74,.67,.53,.05),
		Vector4(-.55,.82,.77,.01),Vector4(0,.83,.82,0),
		Vector4(.54,.60,.56,-.08),Vector4(.76,.26,.23,-.124),Vector4(.8,.009,.009,-.15)])
