extends RefCounted
## Three small turn-based games. Randomized rounds keep their entire state in the local library.
const TITLES:={
	"delivery":["Midnight Delivery","Start at the bike. Move one street at a time. Pick up the parcels in order and return to the café."],
	"stars":["Star Squadron","Find three stranded pilots. Scan a sector to see the distance in squares to the nearest pilot, counting across and down."],
	"word":["Word Daily","Arrange the letters using the clue. Tap the last letter again to undo."]
}
const WORDS:=[
	["PLUM","Fumi keeps these in syrup."],["RAIN","A good excuse to share an umbrella."],
	["CAFE","A little place called Komorebi."],["MOON","Its reflection follows you over the river."],
	["LAMP","The first thing you turn on at dusk."],["HOME","The green door in Sakura Heights."],
	["PARK","A place for a picnic in Hoshino."]
]
const LONG_WORDS:=[
	["TRAIN","Daichi was waiting when you stepped off."],["RAMEN","Ren works over a steaming bowl of this."],
	["VINYL","A record with a groove."],["PEACH","A fuzzy fruit."],["RIVER","A ribbon of water under the bridge."]
]

static func start(id:String,hard:bool,day:int) -> Dictionary:
	var n:=5 if hard else 4
	var cells:=range(n*n)
	cells.shuffle()
	var b:={"n":n,"cells":cells,"moves":0,"won":false,"shown":[],"matched":[],"hard":hard}
	match id:
		"delivery":
			b.bike=0
			cells.erase(0)
			cells.push_back(0)
			b.cells=range(n*n)
			b.stops=cells.slice(0,5 if hard else 3)
			b.stops.append(0)
		"stars":
			b.pilots=cells.slice(0,3)
			b.cells=range(n*n)
		"word":
			var words:=LONG_WORDS if hard else WORDS
			var entry:Array=words[day%words.size()]
			b.answer=entry[0]
			b.clue=entry[1]
			b.day=day
			b.cells=range(b.answer.length())
			b.n=b.cells.size()
			b.cells.shuffle()
			if letters(b,b.cells)==b.answer:b.cells.push_back(b.cells.pop_front())
	return b

static func letters(b:Dictionary,indices:Array) -> String:
	var result:=""
	for i in indices:result+=b.answer[int(i)]
	return result

static func distance(a:int,c:int,n:int) -> int:
	return absi(a%n-c%n)+absi(a/n-c/n)

static func play(b:Dictionary,id:String,i:int) -> void:
	match id:
		"delivery":
			if distance(b.bike,i,b.n)!=1:return
			b.bike=i
			if int(b.stops[0])==i:b.stops.pop_front()
			b.won=b.stops.is_empty()
		"stars":
			if i in b.shown:return
			b.shown.append(i)
			for p in b.pilots:
				if int(p)==i:b.matched.append(i)
			b.won=b.matched.size()==3
		"word":
			if i in b.shown:
				if b.shown.back()==i:b.shown.pop_back()
				return
			b.shown.append(i)
			b.won=guess(b)==b.answer
	b.moves+=1

static func guess(b:Dictionary) -> String:
	var result:=""
	for index in b.shown:result+=b.answer[int(b.cells[index])]
	return result

static func status(b:Dictionary,id:String) -> String:
	match id:
		"delivery":return "Next stop   ·   "+("Café" if b.stops.size()==1 else str((5 if b.hard else 3)-b.stops.size()+2))
		"stars":return "%d of 3 pilots found"%b.matched.size()
		"word":return b.clue+"    "+guess(b)+"_".repeat(b.n-b.shown.size())+("    Try again" if b.shown.size()==b.n else "")
	return ""

static func caption(b:Dictionary,id:String,i:int) -> String:
	match id:
		"delivery":
			if int(b.bike)==i:return "Bike"
			if i==0:return "Café"
			for j in b.stops.size():
				if int(b.stops[j])==i:return str((5 if b.hard else 3)-b.stops.size()+2+j)
			return "·"
		"stars":
			if i in b.matched:return "Pilot"
			if i not in b.shown:return "?"
			var nearest:=100
			for p in b.pilots:nearest=mini(nearest,distance(i,p,b.n))
			return str(nearest)
		"word":return b.answer[int(b.cells[i])]+("  ✓" if i in b.shown else "")
	return ""
