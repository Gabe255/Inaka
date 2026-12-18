extends RefCounted
## Authored in world pixels, with the original apartment threshold as the survey point.
const BOUNDS := Rect2(-640,-960,3840,2560)
const DOORS := {
	"room102": Vector2(583,326), "cafe": Vector2(1289,230), "danbini": Vector2(2072,902),
	"station": Vector2(-534,560), "park": Vector2(3072,432), "shopping": Vector2(2240,1480)
}
const ARRIVALS := {
	"station": Vector2(-454,560), "park": Vector2(2980,432), "shopping": Vector2(2240,1392),
	"room102": Vector2(583,352), "cafe": Vector2(1289,256), "danbini": Vector2(2072,928)
}
const BENCH := Vector2(1104,960)
const TREE := Vector2(936,892)
const VENDOR := Vector2(896,346)
const STOOPS := [
	["heights_flats",620,320], ["heights_tea",1190,224], ["heights_mart",1936,896],
	["heights_mori",80,224], ["heights_mori",1830,112], ["heights_mori",2640,64],
	["heights_mori",-144,-348], ["heights_mori",506,-512], ["heights_mori",1090,-416],
	["heights_mori",1610,-592], ["heights_mori",2260,-512], ["heights_mori",2870,-420],
	["heights_mori",-176,974], ["heights_mori",376,1152], ["heights_mori",2630,977],
	["heights_mori",1530,1450], ["heights_mori",2820,1512]
]
const PLACES := [
	["lane_cooler",896,346],["bikes",1524,183],["lane_seat",1104,960],["lane_seat",718,1208],
	["mirror",2156,540],["lane_menu",1040,288],["bins",2184,826],["bikes",1832,978],
	["lane_lamp",411,451],["lane_lamp",1440,372],["lane_lamp",2110,996],["lane_lamp",306,800],
	["lane_lamp",1228,988],["lane_lamp",2360,236],["lane_lamp",922,-218],["lane_lamp",88,-146],
	["lane_lamp",2330,1320],["lane_lamp",2782,534],["lane_lamp",-296,666],
	["pole",-60,690],["pole",746,690],["pole",1470,690],["pole",2240,566],["pole",2930,566]
]
const TREES := [
	[936,892],[340,430],[880,92],[1600,316],[208,726],[1128,1260],[1464,1004],
	[705,880],[377,-260],[1308,-190],[2036,168],[2404,1000],[2832,214],[190,1342],
	[1816,-245],[2432,-340],[350,1400],[112,880],[2352,720],[2120,1288],[1284,722]
]
var w: Node

func build(world: Node) -> void:
	w = world
	w.bounds = BOUNDS
	_ground()
	_surfaces()
	# Outer hedge, with district exits set inside the walkable boundary.
	for edge in [Rect2(-640,-960,3840,90),Rect2(-640,1518,3840,82),Rect2(-640,-960,65,2560),Rect2(3120,-960,80,2560)]:
		w.wall(edge)
	for lot in STOOPS:
		var p := Vector2(lot[1],lot[2])
		var id: String = lot[0]
		if id == "heights_mori" and p.x != 80 and int(p.x)%3 != 0:
			id = "lane_home" + str(int(p.x+p.y)%5 & 1)
		var building: Sprite2D = w.prop(id,p)
		if id=="heights_flats":
			w.windows = preload("res://scripts/world3q/WindowLights.gd").new()
			var mask: Sprite2D = building.get_meta("light")
			mask.add_child(w.windows)
			w.windows.position = mask.offset
			w.windows.setup()
		var width := building.texture.get_width()
		w.wall(Rect2(p-Vector2(width/2-10,134),Vector2(width-20,126)))
		if not building in w.occluders: w.occluders.append(building)
	for item in PLACES:
		w.prop(item[0],Vector2(item[1],item[2]))
	for t in TREES:
		_tree(Vector2(t[0],t[1]),true)
	_detail()
	_shade()
	_cables()
	for p in [Vector2(545,592),Vector2(1520,466),Vector2(1260,355),Vector2(1970,940),Vector2(212,284)]:
		w.puddles.append(w.decal("puddle",p,-9))
	_interactions()
	w._make_rain()

func _ground() -> void:
	w.paint(-20,-30,99,49,"grass")
	# Northern service lane, branching footpaths, apartment forecourt.
	for plot in [
		[-17,-10,46,-8],[46,-14,94,-12],[44,-12,46,-7],
		[8,-24,10,14],[29,-21,31,13],[44,-23,46,11],[69,-24,71,46],
		[-9,-12,0,-10],[11,-17,22,-10],[32,-15,39,-9],
		[-6,5,9,10],[9,9,29,12],[30,5,43,10],[29,10,35,13],
		[45,2,62,6],[59,-12,61,10],[70,1,90,5],[87,-12,89,10],
		[-10,20,-7,32],[8,20,10,29],[15,34,29,37],[44,19,46,44],
		[36,40,67,42],[62,16,64,29],[53,27,67,30],[70,29,89,32],[87,16,89,44]
	]:
		w.paint(plot[0],plot[1],plot[2],plot[3],"paver_a")
	for patch in [[8,12,11,13],[27,12,30,14],[43,8,47,11],[68,7,72,10],[11,13,26,13],[32,10,42,11]]:
		w.paint(patch[0],patch[1],patch[2],patch[3],"paver_b")
	# Stepped garden walk turns around the bench and rejoins the south alley.
	for trail in [[-7,31,-5,36],[-5,33,1,35],[1,32,8,34],[0,9,3,14],[32,-24,34,-14],[30,-22,37,-21],[16,20,18,25],[18,24,35,26],[32,26,34,33],[8,28,21,30],[20,29,22,37],[21,33,34,35],[33,31,45,33],[31,35,33,42],[29,41,44,43],[17,25,19,29],[38,20,40,32]]:
		w.paint(trail[0],trail[1],trail[2],trail[3],"gravel")
	for x in range(-20,100):
		var y := 16 - clampi((x-46)/2,0,4)
		w.paint(x,y-2,x,y-1,"paver_a")
		w.paint(x,y,x,y+2,"crosswalk" if x in [8,9,29,30,69,70,87,88] else "asphalt")
		w.paint(x,y+3,x,y+4,"paver_b")
		w.paint(x,y-1,x,y-1,"drain" if x in [4,28,57,75,83] else "curb_top")
		w.paint(x,y+3,x,y+3,"curb_bottom")
	for x in [-7,18,38,64,84]:
		w.paint(x,17 if x<46 else 13,x,17 if x<46 else 13,"manhole")

func _cables() -> void:
	var poles := [Vector2(-60,690),Vector2(746,690),Vector2(1470,690),Vector2(2240,566),Vector2(2930,566)]
	for i in poles.size()-1:
		for k in 2:
			var wire := Line2D.new()
			var offset := Vector2(-9+k*13,-280)
			for j in 25:
				var t := j / 24.0
				wire.add_point(poles[i].lerp(poles[i+1],t)+offset+Vector2.DOWN*sin(PI*t)*(44+7*k))
			wire.default_color = Color("#30283996")
			wire.width = 1.0
			wire.z_index = 5
			w.add_child(wire)

func _interactions() -> void:
	w.spot(DOORS.room102,"Room 102","Go home",func(): w.go("room102",Vector2(240,410),"up"))
	for x in [443,723]:
		w.spot(Vector2(x,326),"Room 101" if x == 443 else "Room 103","Knock",func(): w.say(["No answer. A television murmurs behind the door."]))
	w.spot(DOORS.cafe,"Café Komorebi","Enter",w._enter_cafe)
	w.spot(DOORS.danbini,"Dan-Bini","Enter",func(): w.go("danbini",Vector2(336,440),"up"))
	w.spot(DOORS.station,"Minami Station","Walk to station",func(): w.go("station",Vector2(1470,490),"left"),65)
	w.spot(DOORS.park,"Hoshino Park","Walk to park",func(): w.go("park",Vector2(72,490),"right"),65)
	w.spot(DOORS.shopping,"Shopping Lane","Walk south",func(): w.go("shopping",Vector2(760,100),"down"),65)
	w.spot(Vector2(1040,294),"Today’s menu","Read",func(): w.say(["Komorebi   /   8 am to 8 pm","Hana’s drawn a tiny cat in the foam. Below it, in smaller letters, ‘I can do the ears. Still working on the whiskers.’"]),48)
	w.spot(VENDOR+Vector2.DOWN*8,"Vending machine","Buy a drink",w._vend)
	w.spot(TREE+Vector2.DOWN*8,"Cherry tree","Look",w._tree_line)
	w.spot(Vector2(1152,1170),"Blossom garden","Look",w._tree_line)
	w.spot(BENCH+Vector2.DOWN*6,"Bench","Sit",func(): w._sit_at(BENCH+Vector2.DOWN*5))
	w.spot(Vector2(718,1216),"Garden bench","Sit",func(): w._sit_at(Vector2(718,1213)))
	w.spot(Vector2(2156,548),"Traffic mirror","Look",func(): w.say(["A whole street, curled up inside a little orange mirror."]))
	w.spot(Vector2(80,230),"Mori house","Look",func(): w.say(["A little nameplate by the door reads Mori."]))
	var daichi = w._npc("daichi",Vector2(1370,269),"down")
	w.spot(daichi.position,"Daichi","Talk",func(): w._talk("daichi",daichi),56)
	w.interactables.back().actor = daichi
	daichi.set_meta("patrol",[Vector2(1430,265),Vector2(1370,269)])
	var fumi = w._npc("fumi",Vector2(715,365),"down")
	w.spot(fumi.position,"Grandma Fumi","Talk",func(): w._talk("fumi",fumi),56)

	w.interactables.back().actor = fumi
	fumi.set_meta("patrol",[Vector2(780,392),Vector2(690,362)])
	for neighbor in [fumi,daichi]:
		neighbor.collision_layer = 2
		neighbor.collision_mask = 1

func _west_garden() -> void:
	w.decal("lane_pond",Vector2(-184,1298),-13)
	for block in [Rect2(-388,1210,398,185),Rect2(-317,1390,240,36),Rect2(-20,1250,60,102)]:
		w.wall(block)
	var koi := preload("res://scripts/world3q/Koi.gd").new()
	koi.position = Vector2(-184,1300)
	koi.z_index = -12
	w.add_child(koi)
	w.spot(Vector2(-190,1206),"Koi pond","Watch the fish",func(): w.say(["Three little mouths break the surface.","They’ve mistaken the sound of your shoes for the rattle of a feed tin."]),55)
	for pt in [[-460,1390],[-335,1500],[16,1424],[226,1095],[-390,256],[678,-683],[1624,-82],[1924,1434]]:
		_tree(Vector2(pt[0],pt[1]),true)
	for pt in [[-410,1102],[148,1488],[152,854],[-318,-76],[430,-137],[751,-136],[2160,-666],[2849,-675],[2248,197]]:
		w.prop("heights_garden",Vector2(pt[0],pt[1]))
	w.decal("lane_stairs",Vector2(1080,-588),-12)
	for x in [986,1172]: w.prop("lane_lamp",Vector2(x,-576))

func _surfaces() -> void:
	var atlas := TileSetAtlasSource.new()
	atlas.texture = load("res://assets/world3q/lane_tiles.png")
	atlas.texture_region_size = Vector2i(32,32)
	for y in atlas.get_atlas_grid_size().y:
		for x in 8: atlas.create_tile(Vector2i(x,y))
	w.ground.tile_set.add_source(atlas,1)
	var families := ["grass","paver_a","paver_b","asphalt","gravel","grass_flowers"]
	var ids := {}
	for i in families.size(): ids[w.tile(families[i])] = i
	for cell in w.ground.get_used_cells():
		var old: Vector2i = w.ground.get_cell_atlas_coords(cell)
		if not ids.has(old): continue
		var row: int = ids[old]
		if row == 0 and sin(cell.x*0.62+cell.y*0.3)+cos(cell.y*0.8)>0.92: row = 5
		w.ground.set_cell(cell,1,Vector2i(hash(cell)%8,row))
	for cell in w.ground.get_used_cells_by_id(1):
		var row: int = w.ground.get_cell_atlas_coords(cell).y
		if row not in [1,4]: continue
		var bits := 0
		for direction in [Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP]:
			var n: Vector2i = cell+direction
			bits <<= 1
			if w.ground.get_cell_source_id(n)==1 and w.ground.get_cell_atlas_coords(n).y in [0,5]: bits |= 1
		if bits or (row==4 and hash(cell)%5==0):
			w.ground.set_cell(cell,1,Vector2i(bits%8,6+bits/8+(2 if row==1 else 0)))

func _detail() -> void:
	# Garden boundaries leave openings onto both the lane and the back path.
	w.garden = preload("res://scripts/world3q/Courtyard.gd").new()
	w.add_child(w.garden)
	w.garden.setup(w)
	_west_garden()
	# Room 102 shares its front step with Fumi’s little nursery.
	w.prop("lane_cuttings",Vector2(514,323))
	w.prop("lane_bed1",Vector2(813,325))
	w.prop("lane_bed2",Vector2(247,477))
	w.prop("bikes",Vector2(346,470))
	for patch in [Vector2(452,383),Vector2(528,427),Vector2(858,416)]:
		w.petals.append(w.decal("lane_petals",patch,-12))
	for bed in [[779,447],[1142,346],[1979,345],[2788,284],[-182,451],[948,1136]]:
		w.prop("lane_island",Vector2(bed[0],bed[1]))
	for stone in [[589,823],[761,818],[997,823],[1059,1020],[807,1101],[-187,1112],[42,1074],[1294,374]]:
		w.decal("lane_flagstones",Vector2(stone[0],stone[1]),-17)
	for bed in [[207,235],[1990,1012],[1840,1012],[844,1180],[341,1260],[2700,1090],[800,-170],[1902,-175],[2075,298],[2668,325],[2410,1230],[30,1158]]:
		w.prop("lane_bed"+str((bed[0]+bed[1])%3),Vector2(bed[0],bed[1]))
	for f in [[74,335],[-104,335],[524,128],[702,128],[1112,46],[1794,232],[2566,256],[2750,256],
			[672,-384],[102,-403],[1288,-282],[2200,-360],[2376,-360],[2810,-295],
			[960,700],[784,700],[464,718],[1092,1100],[1268,1100],[506,1286],[2612,1136],[2790,1136],
			[1750,670],[1928,670],[2106,670],[1752,1160],[1930,1160],[2108,1160]]:
		w.prop("lane_fence",Vector2(f[0],f[1]))
	for a in [["lane_post",373,333],["lane_cuttings",1018,440],["lane_pergola",1515,340],
		["lane_cuttings",1764,932],["lane_cuttings",220,229],["lane_pergola",72,398],["lane_board",904,166],["lane_parasol",1514,334],["lane_parasol",1660,346],
		["lane_shrine",1080,-778],["lane_board",2440,790],["lane_board",436,816],
		["lane_park",3024,348],["lane_station",-460,458],["lane_south",2320,1448]]:
		w.prop(a[0],Vector2(a[1],a[2]))
	for x in range(-552,3200,176):
		w.prop("heights_garden",Vector2(x,-855))
		if x<2110 or x>2360: w.prop("lane_fence",Vector2(x,1540))
	for x in [-595,3140]:
		for y in range(-810,1600,124):
			if abs(y-(560 if x<0 else 432))>100: _tree(Vector2(x,y),false)
	for pair in [[-370,242],[276,66],[985,80],[1460,-30],[1624,90],[1930,276],[2374,130],[2730,252],
		[-340,-550],[84,-320],[228,-246],[684,-552],[890,-654],[1274,-660],[1770,-393],[2018,-514],
		[2600,-300],[2770,-91],[2920,-145],[2000,-30],[1200,-740],[926,-741],
		[415,928],[822,922],[1190,830],[1310,1238],[954,1350],[120,1220],[-364,1104],
		[2450,1210],[2704,738],[2818,721],[2580,628],[3060,1110],[1680,1010],[1940,1272],[1750,1356]]:
		_tree(Vector2(pair[0],pair[1]),false)
	w.spot(Vector2(386,342),"Post box","Look",func(): w.say(["The collection times are written in pencil. Someone has drawn a tiny envelope beside Sunday."]),40)
	w.spot(Vector2(904,174),"Noticeboard","Read",func(): w.say(["Free cuttings by the courtyard. Please bring back the little blue pots.  — Fumi"]))
	w.spot(Vector2(1080,-770),"Wayside shrine","Pause",func(): w.say(["A paper crane rests under the eaves, just out of the rain."]))
	w.spot(Vector2(1514,346),"Café terrace","Sit",func(): w._sit_at(Vector2(1468,350)))
	w.spot(Vector2(436,824),"Garden map","Read",func(): w.say(["Follow the stepping stones east to the cherry trees. The southern path loops back to the shops."]))
	w.spot(Vector2(2440,798),"Community board","Read",func(): w.say(["Found by the bicycle rack — a single yellow glove. Ask at Dan-Bini."]))

func _tree(p: Vector2, cherry: bool) -> void:
	var tree: Sprite2D = w.prop("lane_camphor",p)
	tree.set_meta("cherry",cherry)
	w.grove.append(tree)
	if cherry: w.petals.append(w.decal("lane_petals",p+Vector2(-12,16),-12))

func _shade() -> void:
	for node in w.ysort.get_children():
		if not node is Sprite2D: continue
		var width: float = node.texture.get_width()
		var shadow: Sprite2D = w.decal("lane_shade",node.position+Vector2(0,-4),-15)
		shadow.scale = Vector2(maxf(width*1.45,64)/192,clampf(width*0.45,25,115)/128)
		w.shadows.append(shadow)
	for item in PLACES:
		if item[0]=="lane_lamp":
			var point := Vector2(item[1],item[2])
			_glow(point,0.86)
			var halo := Sprite2D.new()
			halo.texture = load("res://assets/world3q/lane_halo.png")
			halo.position = point-Vector2(0,156)
			halo.scale = Vector2(0.66,1.0)
			halo.use_parent_material = true
			w.lights_root.add_child(halo)
	for p in DOORS.values(): _glow(p+Vector2.DOWN*10,1.1)
	_glow(VENDOR,0.72,Color("#63e5ff"))
	_glow(Vector2(1114,244),0.73)
	_glow(Vector2(1508,339),0.64)
	_glow(Vector2(1870,904),0.84,Color("#99e9ff"))
	_glow(Vector2(1080,-775),0.75)

func _glow(p: Vector2, strength: float, hue := Color.WHITE) -> void:
	var light := Sprite2D.new()
	light.position = p
	light.modulate = hue
	light.modulate.a = 0.70
	light.texture = load("res://assets/world3q/lane_pool.png")
	light.scale = Vector2(1.45,1.32)*strength
	light.use_parent_material = true
	w.lights_root.add_child(light)
	var reflection: Sprite2D = w.decal("lane_glint",p+Vector2.DOWN*62,-11)
	reflection.modulate = hue
	w.reflections.append(reflection)
