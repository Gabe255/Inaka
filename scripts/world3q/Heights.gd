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
	["vending",896,346],["bikes",1524,183],["bench",1104,960],["bench",718,1208],
	["mirror",2156,540],["aframe",1040,288],["bins",2184,826],["bikes",1832,978],
	["lamp",442,438],["lamp",1384,338],["lamp",2110,996],["lamp",306,800],
	["lamp",1228,988],["lamp",2360,236],["lamp",922,-218],["lamp",88,-146],
	["lamp",2330,1320],["lamp",2782,534],["lamp",-296,666],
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
	# Outer hedge, with district exits set inside the walkable boundary.
	for edge in [Rect2(-640,-960,3840,90),Rect2(-640,1518,3840,82),Rect2(-640,-960,65,2560),Rect2(3120,-960,80,2560)]:
		w.wall(edge)
	for lot in STOOPS:
		var p := Vector2(lot[1],lot[2])
		var building: Sprite2D = w.prop(lot[0],p)
		var width := building.texture.get_width()
		w.wall(Rect2(p-Vector2(width/2-10,134),Vector2(width-20,126)))
		w.occluders.append(building)
	for item in PLACES:
		w.prop(item[0],Vector2(item[1],item[2]))
	for t in TREES:
		w.prop("heights_cherry",Vector2(t[0],t[1]))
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
	for trail in [[16,20,18,25],[18,24,35,26],[32,26,34,33],[8,28,21,30],[20,29,22,37],[21,33,34,35],[33,31,45,33],[31,35,33,42],[29,41,44,43],[17,25,19,29],[38,20,40,32]]:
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
	w.spot(VENDOR+Vector2.DOWN*8,"Vending machine","Buy a drink",w._vend)
	w.spot(TREE+Vector2.DOWN*8,"Cherry tree","Look",w._tree_line)
	w.spot(Vector2(1152,1170),"Blossom garden","Look",w._tree_line)
	w.spot(BENCH+Vector2.DOWN*6,"Bench","Sit",func(): w._sit_at(BENCH+Vector2.DOWN*5))
	w.spot(Vector2(718,1216),"Garden bench","Sit",func(): w._sit_at(Vector2(718,1213)))
	w.spot(Vector2(2156,548),"Traffic mirror","Look",func(): w.say(["A whole street, curled up inside a little orange mirror."]))
	w.spot(Vector2(80,230),"Mori house","Look",func(): w.say(["A little nameplate by the door reads Mori."]))
	var daichi = w._npc("daichi",Vector2(1370,269),"down")
	w.spot(daichi.position,"Daichi","Talk",func(): w._talk("daichi",daichi),56)
	var fumi = w._npc("fumi",Vector2(715,365),"down")
	w.spot(fumi.position,"Grandma Fumi","Talk",func(): w._talk("fumi",fumi),56)
