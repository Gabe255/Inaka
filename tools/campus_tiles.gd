extends SceneTree
## Original 2x postcards. For the exterior use tools/hall_pixels.py.
var page: Image

const INK := "392734"
const OAK := "945043"
const CEDAR := "673b38"
const BRASS := "eeac5e"
const PAPER := "fff0c4"

func block(x:int,y:int,w:int,h:int,ink:String) -> void:
	page.fill_rect(Rect2i(x,y,w,h),Color(ink))

func rim(x:int,y:int,w:int,h:int,ink:String) -> void:
	block(x,y,w,h,INK)
	block(x+1,y+1,w-2,h-2,ink)

func export_tile(id:String, img:Image) -> void:
	var size := img.get_size()*2
	img.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
	assert(img.save_png("res://assets/world3q/"+id+".png")==OK)

func postcard(subject:String) -> void:
	page=Image.create(30,22,false,Image.FORMAT_RGBA8)
	rim(0,0,30,22,PAPER)
	block(2,2,26,11,"98c5cd")
	block(2,13,26,6,"b7b661")
	block(21,4,4,4,"fff4b7")
	if subject=="bench":
		for x in [8,20]:block(x,10,2,7,CEDAR)
		for y in [9,12,14]:block(6,y,18,2,OAK)
		block(12,14,5,1,"f2ba6d")
	else:
		for x in [4,17]:
			rim(x+1,11,6,7,INK)
			rim(x,12,8,5,"edbf79")
		for i in 6:
			block(8+i,14-i,2,1,"ac4533")
			block(15+i,9+i,2,1,"ac4533")
		block(11,8,10,1,INK)
		rim(18,5,7,5,"b57539")
	block(14,1,3,2,"cd4942")
	export_tile("hall_card_"+subject,page)

func _init() -> void:

	postcard("bike")
	postcard("bench")
	quit()
