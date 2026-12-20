extends SceneTree
## Original 2x pixel tile kit. The emissive cutout shares the building pivot.
var page: Image
var lamps: Image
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

func window(x:int,y:int,h:int,lit:bool) -> void:
	rim(x,y,34,h,CEDAR)
	block(x+2,y+2,30,h-5,"405266")
	block(x+2,y+4,30,h/2,"71979c")
	block(x+2,y+4,30,4,"a4c5bc")
	for i in 6:
		block(x+4+i*3,y+13-i*2,4,2,"bed6be")
	for j in h-6:
		var w := 3+absi(j-h*2/3)/3
		block(x+31-w,y+2+j,w,1,"d59b77")
		block(x+30-w,y+2+j,2,1,"ffdd9e")
	if lit:
		lamps.fill_rect(Rect2i(x+2,y+2,30,h-5),Color("ad5727"))
		lamps.fill_rect(Rect2i(x+3,y+4,28,4),Color("98522b"))
	for i in [11,22]:
		block(x+i,y+1,2,h-2,CEDAR)
		block(x+i,y+1,1,h-2,INK)
		lamps.fill_rect(Rect2i(x+i,y+1,2,h-2),Color.TRANSPARENT)
	block(x,y+9,34,2,INK)
	lamps.fill_rect(Rect2i(x,y+9,34,2),Color.TRANSPARENT)
	rim(x-2,y+h-1,38,4,CEDAR)
	block(x-1,y+h,36,1,"edbb88")

func ivy(x:int,y:int,n:int) -> void:
	for i in n:
		var a := x+[0,2,1,-1,-2][i%5] as int
		var b := y+3*i
		block(a-3,b,7,3,"364437")
		block(a-2,b-1,4,3,"68833e")
		block(a-2,b-1,2,1,"b4bb4d")
		if i%3==0: block(a+2,b+1,2,2,"99ab48")

func school() -> void:
	page=Image.create(280,142,false,Image.FORMAT_RGBA8)
	lamps=Image.create(280,142,false,Image.FORMAT_RGBA8)
	rim(6,18,268,120,"c27956")
	for y in range(29,134,5):
		block(7,y,266,1,"af624d")
		for x in range(9+(y%2)*7,269,14):
			block(x,y+1,1,4,"ad5e4b")
			if (x+y)%5==1: block(x+1,y+1,10,2,"dd9467")
	for y in [30,80,132]:
		rim(4,y,272,6,"985248")
		block(5,y+1,270,2,"edba85")
	for x in [9,53,97,178,222,265]:
		rim(x,34,6,99,"c88458")
		block(x+1,36,2,96,"f3c789")
	for x in [17,61,185,229]:
		window(x,41,33,x in [61,229])
		window(x,91,33,x!=61)
	for x in [105,141]: window(x,41,33,true)
	# Slate roof with seams and copper flashing.
	for i in 28:
		var inset:= (27-i)/3
		block(inset,i,280-2*inset,1,INK)
		if i>1: block(inset+2,i,276-2*inset,1,"56526a" if i%6>1 else "39394e")
		if i%6==2:block(inset+2,i,276-2*inset,1,"878298")
		if i>1:
			for x in range(14,270,13):
				block(x,i,1,1,"39394e")
				block(x+1,i,1,1,"78778a")
	rim(1,27,278,6,CEDAR)
	block(2,28,276,2,"d99768")
	rim(103,78,74,60,"453040")
	for x in [117,140]:
		rim(x,84,23,51,OAK)
		rim(x+2,86,19,36,"3c5c63")
		block(x+3,91,17,16,"598584")
		for u in [8,14]: block(x+u,87,1,34,CEDAR)
		for v in [95,106,116]:block(x+2,v,18,1,CEDAR)
		rim(x+3,124,17,8,CEDAR)
		block(x+(19 if x==117 else 2),110,2,9,BRASS)
	for x in [105,166]:
		rim(x,89,9,14,OAK)
		block(x+2,91,5,8,PAPER)
		lamps.fill_rect(Rect2i(x+1,90,7,11),Color("ffb75c"))
		rim(x,109,9,12,"fbe5ba")
		block(x+2,111,4,2,"b94b45")
		block(x+2,115,5,1,"91746b")
	rim(96,72,88,14,"2e5253")
	block(97,73,86,2,"74978a")
	block(97,82,86,2,"182f42")
	rim(130,68,20,18,"284451")
	for y in 7:
		var line:String=["11110","10001","10001","11110","10001","10001","11110"][y]
		for x in 5:
			if line[x]=="1": block(135+x*2,70+y*2,2,2,PAPER)
	for j in 2:
		rim(105-j*5,134+j*4,70+j*10,5,"a78273")
		block(106-j*5,135+j*4,68+j*10,1,"f7d6a0")
	for p in [[9,16],[16,9],[21,5],[26,3],[48,6],[55,11],[61,4],[219,5],[226,7],[233,3],[262,9],[269,18]]:
		ivy(p[0],31,p[1])
	export_tile("hall_facade",page)
	export_tile("hall_facade_lit",lamps)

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
	school()
	postcard("bike")
	postcard("bench")
	quit()
