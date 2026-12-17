"""Original 2 px street sprites. Run from the project root with Pillow 10+."""
from pathlib import Path
from random import Random
from math import hypot
from PIL import Image, ImageDraw, ImageFont
import json

root = Path("assets/world3q")
meta = json.loads((root/"world3q.json").read_text())
rand = Random(216)
pick, ri = rand.choice, rand.randint
ink, plum, pine, peach = "#382f42", "#674754", "#2f5151", "#ffcc96"
ivory, gold, wood, red = "#fff0c5", "#efaa59", "#925540", "#c35149"


def begin(w,h):
    global art,d
    art = Image.new("RGBA",(w,h))
    d = ImageDraw.Draw(art)
    d.fontmode = "1"


def box(x,y,w,h,c,e=None):
    d.rectangle((x,y,x+w-1,y+h-1),c,e)


def dot(x,y,r,s,c,e=None):
    d.ellipse((x-r,y-s,x+r,y+s),c,e)


def ln(points,c,n=1):
    d.line(points,c,n)


def png(name, foot=None, occlude=False, lit=False, scale=2):
    w,h = art.size
    art.resize((w*scale,h*scale), Image.Resampling.NEAREST).save(root/(name+".png"))
    if foot is not None:
        meta["props"][name] = dict(size=[w*scale,h*scale],foot=foot,lit=lit,occluder=occlude,
            interact=None,label=name,license="Original INAKA pixel artwork (tools/lanes.py)")


# Irregular tiered crowns with leaf pairs and small openings.
greens = ["#34464a","#36584f","#46715a","#668749","#92aa55","#c9cb70"]
seasons = [greens, ["#573646","#88414a","#bb5840","#d87b38","#edae42","#ffda70"],
           ["#44485c","#555969","#708293","#96adbb","#c3d6d4","#f5f0df"],
           ["#704154","#984865","#bf627a","#e68d96","#ffb5ae","#ffdfc4"]]


def crown(x,y,r,p):
    for i in range(4):
        for j in range(10):
            u = x + ri(-r,r)-i
            v = y + ri(-r,r)//2 - i*r//4
            a = ri(r//3,r*2//3)
            dot(u,v,a,a*3//4,p[i+1],p[i] if i==0 else None)
    for i in range(r*3):
        u,v = x+ri(-r-2,r-1),y+ri(-r,r//2)
        c = p[ri(3,4)+(v<y-r//3)]
        ln((u-2,v-1,u,v+1,u+2,v-2),c)
        box(u+2,v-2,2,1,c)


for index,pal in enumerate(seasons):
    begin(126,140)
    for col,width in [(ink,14),("#68424a",11),("#965e48",6),("#bd8056",2)]:
        ln((60,133,66,101,59,82,62,43),col,width)
        ln((64,107,43,92,27,58),col,max(1,width-5))
        ln((61,96,91,79,99,48),col,max(1,width-6))
    for i in [-1,1]:
        ln((61,123,61+i*14,136,61+i*21,137),ink,5)
        ln((61,122,61+i*14,134,61+i*20,136),"#92583c",3)
    for x,y,r in [(31,87,14),(88,84,16),(57,76,20),(18,66,11),(108,60,11),(37,53,19),(82,52,21),(64,36,17),(55,23,10)]:
        crown(x,y,r,pal)
    # Underplanting ties the flare of the roots into the verge.
    for x,y in [(46,134),(71,134),(81,133),(39,131),(52,136)]:
        crown(x,y,5,pal if index==2 else greens)
    for x in [41,48,74,78]: dot(x,132+ri(-3,2),1,1,ivory)
    png(["lane_camphor","lane_maple","lane_snow","lane_blossom"][index],[-14,-12,28,12],True)


def flowers(x,y,colors):
    for i in range(4):
        a,b=x+ri(-6,6),y+ri(-5,2)
        ln((a,b,a+1,y+7),"#4b6442")
        c=pick(colors)
        box(a-2,b,5,2,c)
        box(a-1,b-1,3,4,c)
        box(a,b,1,1,gold)


for n,palette in enumerate([[ivory,"#e78d8d"],["#9793c6","#e8bdeb"],[ivory,"#ffc35d"]]):
    begin(64,36)
    box(1,24,62,12,"#9e7264",ink)
    for x in range(2,63,10):
        box(x,27,9,7,"#cb8f6c",wood)
    box(0,23,64,4,"#efbe8c",plum)
    for x in [12,28,49]:
        crown(x,19,8,greens)
    for x in [9,22,39,53]:
        flowers(x,14+ri(-4,3),palette)
    png("lane_bed"+str(n),[-62,-18,124,18])

begin(72,54)
for x in [15,57]:
    box(x,10,4,43,wood,ink)
box(2,8,68,30,wood,ink)
box(5,10,62,25,"#d3a877",plum)
for x,y,c in [(8,13,ivory),(26,11,"#b4d0ba"),(46,15,peach)]:
    box(x,y,15,17,c,wood)
    for i in range(3):
        box(x+3,y+6+i*3,ri(6,10),1,plum)
    dot(x+7,y+2,1,1,red)
d.polygon((0,7,6,0,65,0,71,7,71,9,0,9),pine,ink)
box(1,6,69,1,"#8da5a2")
png("lane_board",[-64,-10,128,10],True)

begin(32,54)
box(12,25,8,28,"#757079",ink)
box(14,28,2,23,"#b3a7a1")
box(3,6,26,26,red,ink)
box(4,8,21,22,"#e96652")
box(5,11,22,5,plum,ink)
box(1,3,30,6,red,ink)
box(3,4,24,1,peach)
box(11,19,9,1,ivory)
box(11,22,9,1,ivory)
box(15,22,1,6,ivory)
png("lane_post",[-18,-10,36,10],True)

begin(74,73)
for x in [10,62]:
    box(x,45,4,27,wood,ink)
    box(x-4,48,12,3,gold,plum)
dot(36,54,26,7,wood,ink)
dot(36,52,25,6,"#d49366",plum)
box(35,8,3,47,wood,ink)
for x in [23,46]:
    dot(x,53,5,2,ivory)
    box(x-3,47,7,6,peach,ink)
    dot(x,47,3,1,wood,plum)
for j in range(6):
    x=j*12
    d.polygon((35,4,x,27,x,32,x+5,34,x+11,32,x+12,27,38,4),red if j%2==0 else ivory,plum)
    ln((x,28,x+10,28),peach)
dot(36,4,3,3,wood,ink)
png("lane_parasol",[-58,-34,116,34],True)

begin(92,42)
for x in range(2,90,15):
    box(x,22,6,20,wood,ink)
    box(x+1,23,2,18,"#c0835b")
for y in [21,32]:
    box(0,y,92,5,"#bb7e57",ink)
    box(1,y+1,90,1,peach)
for x in [15,39,65,79]:
    crown(x,18,9,greens)
png("lane_fence",[-88,-18,176,18],True)

# A tiny neighborhood shrine with a bell and braided cord.
begin(76,93)
for y in [85,80,75]:
    box(7,y,62,6,"#817379",ink)
    box(8,y+1,60,1,"#d3bea4")
box(14,27,48,48,wood,ink)
box(21,30,34,42,"#463043",ink)
for x in [15,55]:
    box(x,25,6,50,red,ink)
    box(x+1,27,1,46,peach)
for x in [24,48]:
    box(x,47,4,15,ivory)
    dot(x+2,44,2,4,gold)
box(10,62,56,5,"#b06543",ink)
d.polygon([0,24,11,23,38,3,65,23,75,24,70,30,6,30],pine,ink)
ln([1,24,15,24,38,8,61,24,74,24],"#89a098",2)
dot(37,30,5,5,gold,ink)
for y in range(34,55,3):
    ln([35,y,39,y+2],peach,3)
box(34,53,7,7,red,plum)
png("lane_shrine",[-58,-32,116,32],True)

# Pocket-sized wayfinding signs, legible at the standard zoom.
for name,title,arrow in [("station","STATION","<"),("park","PARK",">"),("south","SHOPS","v")]:
    begin(56,57)
    box(26,18,4,39,wood,ink)
    box(0,3,56,18,pine,ink)
    d.text((28,12),arrow+" "+title if arrow=="<" else title+" "+arrow,anchor="mm",fill=ivory,font=ImageFont.load_default(9))
    png("lane_"+name,[-6,-6,12,6],True)

# Shaded hand-set roof and timber entrance with a round lattice window.
for j in range(2):
    begin(178,148)
    wall = ["#e8cfaa","#bb8070"][j]
    roof = ["#545b6c","#49716a"][j]
    box(8,31,162,115,wall,ink)
    for x in range(9,170,7):
        box(x,95,6,48,wood,plum)
        box(x+1,96,1,46,"#c98b63")
    for x in [9,33,100,164]:
        box(x,33,5,111,wood,plum)
    box(44,78,46,67,plum,ink)
    for x in range(46,89,4):
        box(x,80,3,61,"#d3a371",ink)
    for y in [86,100,114,130]:
        box(45,y,44,2,wood)
    dot(131,88,23,23,wood,ink)
    dot(131,88,20,20,"#567174",ink)
    for a in range(-15,19,6):
        b=int((400-a*a)**.5)
        ln([131+a,88-b,131+a,88+b],plum,2)
    for a in [-7,6]:
        box(112,88+a,39,2,wood)
    box(36,70,62,7,roof,ink)
    for y in range(13):
        x=24-y*2
        box(x,3+y*4,178-2*x,6,roof,ink)
        for a in range(x+2,176-x,7):
            box(a,4+y*4,2,3,"#82818a")
    box(2,55,174,5,wood,ink)
    box(3,56,172,1,peach)
    for x in [24,99]:
        ln((x,60,x,85),plum)
        dot(x,87,6,10,red,ink)
        for i in [81,85,89,93]: box(x-4,i,9,1,"#f88f66")
    png("lane_home"+str(j),[-168,-26,336,26],True,True)
    begin(178,148)
    dot(131,88,19,19,(255,151,66,90))
    for x in [24,99]: dot(x,87,5,9,(255,150,68,180))
    png("lane_home"+str(j)+"_lit")

# Dappled shade, pools of light and a reflected stripe on wet pavement.
for name,c in [("pool",(255,157,66)),("shade",(48,37,64)),("halo",(255,176,84))]:
    begin(96,64)
    for y in range(64):
        for x in range(96):
            r=hypot((x-48)/48,(y-32)/32)
            a=int(max(0,1-r*r)**2*(140 if name!="shade" else 88))
            art.putpixel((x,y),(*c,a))
    png("lane_"+name)
begin(52,60)
for y in range(1,57,2):
    x=ri(0,12)+int(y*.15)
    box(x,y,52-2*x,ri(1,2),(255,191,113,ri(30,105)))
png("lane_glint")

# Six surface families, eight variations per family. Use coherent patches at runtime.
begin(128,160)
for j,c in enumerate(["#93ad65","#d9b99b","#bba899","#797786","#dbbb86","#91ad68"]):
    for i in range(8):
        x,y=i*16,j*16
        box(x,y,16,16,c)
        if j in (0,5):
            for k in range(5 if j==5 else 2):
                a,b=x+ri(2,12),y+ri(3,14)
                ln((a-1,b-2,a,b,a+2,b-3),pick(["#779858","#b3bc6a","#83a25b"]))
                if j==5 and i%2: box(a+2,b-3,2,1,pick([ivory,peach,"#eb9890"]))
        if j in (1,2):
            mortar=["#bf9f88","#a28e85"][j-1]
            for b in [0,8]:
                box(x,y+b,16,1,mortar)
                box(x+(8 if b else 0),y+b,1,8,mortar)
                box(x+2,y+b+1,ri(6,14),1,["#e9caac","#ccbbaa"][j-1])
            if i==4: ln((x+1,y+8,x+6,y+10,x+8,y+8),mortar)
        if j in (3,4):
            box(x+ri(0,12),y+ri(1,14),3,1,"#837f8b" if j==3 else "#eccb93")
            if i==3: box(x+8,y+4,2,1,"#656473" if j==3 else "#c99c71")
# Path fringe masks keyed by the grass neighbours, in two surface colours.
for style in range(2):
    for bits in range(16):
        x,y=(bits%8)*16,96+style*32+(bits//8)*16
        box(x,y,16,16,"#dbbb86" if style==0 else "#d9b99b")
        for k in range(16):
            if bits==0:
                if style==0 and k in (3,9):
                    u=x+ri(2,9)
                    box(u,y+k+1,6,4,"#be956a")
                    box(u,y+k,6,4,"#e8ce9b")
                continue
            for i in range(4):
                if not bits & (1<<i): continue
                a,b=[(k,0),(15,k),(k,15),(0,k)][i]
                u,v=[(0,1),(-1,0),(0,-1),(1,0)][i]
                length = ri(1,4) if style==0 else ri(0,2)
                for j in range(length+1):
                    box(x+a+u*j,y+b+v*j,1,1,"#a29457" if j==length else pick(["#93ad65","#93ad65","#a6b968"]))
png("lane_tiles")

begin(30,93)
box(12,19,6,72,pine,ink)
box(13,23,1,64,"#739387")
for y,w in [(89,16),(84,12),(77,10),(25,12),(21,20)]:
    box(15-w//2,y,w,4,pine,ink)
    box(16-w//2,y,w-2,1,"#968b71")
box(7,8,16,14,peach,ink)
for x in [10,17]:
    box(x,9,3,11,ivory)
d.polygon([1,9,6,7,13,2,16,2,22,7,28,9,28,10,1,10],pine,ink)
dot(15,2,2,2,gold,ink)
png("lane_lamp",[-11,-8,22,8],True,True)
begin(30,93)
box(8,11,14,10,"#ffb556")
png("lane_lamp_lit")

begin(58,37)
for x in [6,47]:
    box(x,8,5,28,pine,ink)
for y in [3,9,15,21,25]:
    box(2,y,54,6,wood,ink)
    box(3,y+1,52,2,"#da9465")
    for x in [8,49]: box(x,y+2,1,1,ink)
for x in [2,52]:
    box(x,17,4,10,pine,ink)
png("lane_seat",[-51,-16,102,16],True)
(root/"world3q.json").write_text(json.dumps(meta,indent=1,ensure_ascii=False)+"\n")
