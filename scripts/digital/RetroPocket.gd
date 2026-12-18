extends VBoxContainer
## Local animated review. No network or decoder. Only ticks during playback.
const ATLAS=preload("res://assets/ui/retro_pocket.png")
const LINES:=[
	["thor","I took the Thor on the 7:12 to Minami. Two screens, one tiny seat."],
	["shift","My Shift usually wins that trip. Those orange buttons are easy to find."],
	["pocket","The old Pocket fits in my jacket. The Thor needs the whole bag."],
	["thor","But here’s the trick. Caterpillar keeps the library above the controls."],
	["thor","I put Midnight Delivery on top. I was one stop from the café…"],
	["thor","…when I looked up. Two stops past Minami. Great little machine."]
]
const STEP:=4.0
const ICONS:=["thor","shift","pocket"]
var ui:Node
var face:=TextureRect.new()
var product:=TextureRect.new()
var caption:Label
var control:Button
var time:=0.0
var beat:=-1
var line:=-1

static func art(column:int,row:int) -> AtlasTexture:
	var t:=AtlasTexture.new()
	t.atlas=ATLAS
	t.region=Rect2(column*128,row*128,128,128)
	return t

func setup(host:Node) -> void:
	ui=host
	time=clampf(ui.db.get("review_time",0),0,STEP*LINES.size())
	var scene:=HBoxContainer.new()
	scene.alignment=BoxContainer.ALIGNMENT_CENTER
	scene.add_theme_constant_override("separation",0)
	add_child(scene)
	for frame in [face,product]:
		frame.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		frame.custom_minimum_size=Vector2(192,192)
		scene.add_child(frame)
	caption=ui.label("")
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var controls:HBoxContainer=ui.row(ui.body)
	control=ui.button(controls,"Play",toggle)
	ui.button(controls,"AYO Thor",ui.open.bind("ayo"))
	ui.button(controls,"Liked" if ui.db.get("review_like",false) else "Like",func():
		ui.db.review_like=not ui.db.get("review_like",false)
		controls.get_child(2).text="Liked" if ui.db.review_like else "Like"
		ui.save())
	set_process(false)
	draw_frame()

func toggle() -> void:
	if time>=STEP*LINES.size():time=0
	set_process(not is_processing())
	draw_frame()
	ui.save()

func _process(delta:float) -> void:
	time=minf(time+delta,STEP*LINES.size())
	ui.db.review_time=time
	if time>=STEP*LINES.size():
		set_process(false)
		ui.db.review_seen=true
		ui.save()
	draw_frame()

func draw_frame() -> void:
	var index:=mini(int(time/STEP),LINES.size()-1)
	if line!=index:
		line=index
		caption.text=LINES[line][1]
		product.texture=art(ICONS.find(LINES[line][0]),1)
		if is_processing():
			ui.w._sound("blip")
			ui.save()
	var next:=int(time*5)%12 if is_processing() else 0
	if next!=beat:
		beat=next
		var pose:=2 if beat==10 or line==5 and beat>6 else beat%2
		face.texture=art(pose if not Settings.get_v("reduced_motion",false) else 0,0)
	control.text=("Pause" if is_processing() else "Replay" if time>=STEP*LINES.size() else "Play")+"    %02d / 24 s"%int(time)
