extends RefCounted
## Turn-based games serialize between moves. A board needs no active scene or timer.
const Arcade=preload("res://scripts/digital/Arcade.gd")
const TITLES := {
	"stars":Arcade.TITLES.stars,
	"delivery":Arcade.TITLES.delivery,
	"word":Arcade.TITLES.word,
	"garden":["Garden Squad","Water a plot and its neighbors. Get every flower blooming at once."],
	"rush":["Block Rush","Slide a tile into the gap. Put the numbers in order, leaving the last space empty."],
	"pairs":["Pocket Creatures","Remember where the animals hide. Find every pair."]
}
static func nearby(i:int,n:int) -> Array:
	var cells:=[i]
	if i%n>0:cells.append(i-1)
	if i%n<n-1:cells.append(i+1)
	if i>=n:cells.append(i-n)
	if i<n*(n-1):cells.append(i+n)
	return cells

static func start(id:String,hard:bool) -> Dictionary:
	if id in Arcade.TITLES:return Arcade.start(id,hard,Clock.day_index())
	var n:=4 if hard or id=="pairs" else 3
	var board:={"n":n,"cells":[],"moves":0,"won":false,"shown":[],"matched":[],"hard":hard}
	for i in n*n:
		match id:
			"garden":board.cells.append(1)
			"rush":board.cells.append(i+1)
			"pairs":board.cells.append(i%8)
	if id=="pairs":
		board.cells.shuffle()
		return board
	# Reverse legal moves from a win so every puzzle has a solution.
	var gap:=n*n-1
	var previous:=-1
	for step in (40 if hard else 12):
		if id=="garden":
			water(board,randi_range(0,n*n-1))
		else:
			var options:=nearby(gap,n)
			options.erase(gap)
			options.erase(previous)
			previous=gap
			gap=options.pick_random()
			slide(board,gap)
	if solved(board,id):
		if id=="garden":water(board,0)
		else:slide(board,n*n-2)
	return board

static func water(b:Dictionary,i:int) -> void:
	for j in nearby(i,b.n):b.cells[j]=1-int(b.cells[j])

static func slide(b:Dictionary,i:int) -> bool:
	var gap:int=b.cells.find(int(b.n)*int(b.n))
	if gap==i or gap not in nearby(i,b.n):return false
	b.cells[gap]=b.cells[i]
	b.cells[i]=int(b.n)*int(b.n)
	return true

static func solved(b:Dictionary,id:String) -> bool:
	if id=="pairs":return b.matched.size()==16
	for i in b.cells.size():
		if int(b.cells[i])!=(1 if id=="garden" else i+1):return false
	return true

static func play(b:Dictionary,id:String,i:int) -> void:
	if b.won or i<0 or i>=b.cells.size():return
	if id in Arcade.TITLES:
		Arcade.play(b,id,i)
		return
	match id:
		"garden":water(b,i)
		"rush":
			if not slide(b,i):return
		"pairs":
			if i in b.matched:return
			if b.shown.size()==2:b.shown.clear()
			if i in b.shown:return
			b.shown.append(i)
			if b.shown.size()==2 and b.cells[b.shown[0]]==b.cells[i]:
				b.matched.append_array(b.shown)
				b.shown.clear()
	b.moves+=1
	b.won=solved(b,id)
