"""Original Komorebi counter sprites. Run at project root with Pillow."""
from PIL import Image, ImageDraw
from pathlib import Path

out = Path("assets/ui")
ink, bean, oak, gold, milk = "#302539", "#693d42", "#a86346", "#f3ad62", "#ffe9bf"
teal, mint, red = "#3d6262", "#85beb1", "#d36750"

def start(w,h):
    global art,d
    art=Image.new("RGBA",(w,h))
    d=ImageDraw.Draw(art)

def save(id):
    art.resize((art.width*3,art.height*3),Image.Resampling.NEAREST).save(out/("brew_"+id+".png"))

def r(x,y,w,h,c,o=None):
    d.rectangle((x,y,x+w-1,y+h-1),c,o)

def oval(x,y,w,h,c,o=None):
    d.ellipse((x-w,y-h,x+w,y+h),c,o)

start(180,86)
r(0,0,180,86,bean)
for y in range(0,62,7):
    for x in range(-8 if y%2 else 0,180,16):
        r(x,y,15,6,"#8c5152")
        r(x,y,15,1,"#ac6c5e")
for x in [0,131]:
    r(x,0,49,53,ink)
    for y in [5,27]:
        for i,c in enumerate([teal,red,oak]):
            u=x+4+i*14
            r(u,y+2,11,14,c,bean)
            r(u+1,y,9,3,gold,bean)
            r(u+1,y+7,9,5,milk)
            oval(u+5,y+9,1,1,c)
        r(x,y+16,49,4,oak,ink)
        r(x+1,y+16,47,1,gold)
r(0,54,180,32,oak)
for y in range(54,86,8):
    r(0,y,180,1,bean)
    r(0,y+1,180,1,"#ce8757")
    for x in [12,52,124,163]:
        r(x+y%7,y+4,11,1,"#94523e")
for x in [22,90,158]:
    oval(x,74,21,6,bean)
    oval(x,73,20,5,gold,ink)
    oval(x,73,16,3,teal)
r(57,0,66,61,teal,ink)
r(60,4,60,51,ink)
r(62,5,56,48,"#483043")
for x in range(63,118,4): r(x,5,2,47,"#37283a")
r(53,0,74,18,red,ink)
r(55,1,70,2,"#f89763")
for x in [60,119]:
    oval(x,9,4,4,milk,ink)
    d.line((x,9,x+1,6),red)
r(79,16,22,6,gold,ink)
r(86,21,8,5,teal,ink)
r(69,8,42,4,bean,ink)
for x in range(71,110,6): r(x,9,4,2,gold)
save("counter")

for i,c in enumerate([mint,"#b6dbea",milk]):
    start(38,34)
    if i!=1:
        oval(30,16,7,9,c,ink)
        oval(30,16,4,5,ink)
    r(4,5,24,26,c,ink)
    r(6,29,20,4,c,ink)
    r(6,6,2,22,milk)
    r(24,5,3,24,teal)
    oval(16,5,12,4,c,ink)
    oval(16,5,10,2,bean)
    r(9,9,15,19,ink)
    save(str(i))

# Back wall and fittings are native two-world-pixel sprites.
def furniture(id):
    art.resize((art.width*2,art.height*2),Image.Resampling.NEAREST).save(Path("assets/world3q")/("komorebi_"+id+".png"))

start(336,65)
r(0,0,336,65,bean,ink)
for x in range(2,333,6):
    r(x,2,5,60,oak)
    r(x,4,1,57,"#d58859")
r(2,6,332,39,"#eab680",bean)
for x in [5,93,181,213,312]:
    r(x,0,5,65,bean,ink)
    r(x+1,2,2,61,oak)
for x in [17,105]:
    r(x,7,65,38,teal,ink)
    r(x+2,9,61,32,"#91b8b1",bean)
    for j in range(13):
        oval(x+5+j*4,37,5,4+j%4,[teal,"#718c5e",mint][j%3])
    for j in [17,33,49]: r(x+j,8,2,34,bean)
    r(x+1,20,62,2,bean)
    r(x-3,42,71,4,oak,ink)
    for j in range(16):r(x+j*4,7,5,7,red if j%2 else milk,bean)
    for j in [5,49]:
        r(x+j,37,7,6,red,ink)
        oval(x+j+3,35,5,4,teal)
        oval(x+j+1,33,3,2,mint)
for x in [198,326]:
    oval(x,19,6,6,milk,ink)
    d.line([x,15,x,19,x+3,20],bean)
for x in range(223,307,11):
    for y in [13,27]:
        r(x,y,8,10,teal if x%2 else red,bean)
        r(x+1,y,6,2,gold)
        r(x+2,y+4,4,3,milk)
for y in [23,37]:r(221,y,86,3,oak,ink)
for y in [0,45,61]:
    r(0,y,336,4,bean,ink)
    r(0,y+1,336,1,"#da975e")
furniture("wall")
start(108,62)
r(0,28,108,34,teal,ink)
for x in range(2,105,6):r(x,35,4,23,"#527879",ink)
r(0,24,108,12,oak,ink)
r(1,25,106,3,"#edaa66")
r(6,7,52,24,"#60838b",ink)
for y in [16,27]:
    for x in [10,25,40]:
        r(x,y-6,12,6,gold,bean)
        r(x,y-5,12,2,milk)
        oval(x+5,y-7,2,2,red)
    r(7,y,50,2,milk,bean)
for x in [10,36]:
    d.line([x,24,x+9,9],"#a1d1c6",2)
r(67,4,34,27,red,ink)
r(69,7,30,7,teal,ink)
r(69,16,30,12,ink)
for x in [74,87]:
    oval(x+3,10,2,2,gold)
    r(x,22,8,6,milk,bean)
    r(x+2,23,4,1,oak)
furniture("bar")
start(52,49)
r(11,16,5,31,oak,ink)
r(36,16,5,31,oak,ink)
oval(26,23,25,14,bean,ink)
oval(26,20,25,14,"#d48c59",ink)
for x in [13,33]:
    oval(x,23,8,4,milk,bean)
    r(x-4,16,9,8,teal,ink)
    oval(x,16,4,2,bean,milk)
r(21,7,8,10,mint,ink)
for x,y in [(20,5),(29,6),(24,3)]:oval(x,y,3,3,red,milk)
furniture("table")

import json
catalog = Path("assets/world3q/world3q.json")
meta = json.loads(catalog.read_text())
for name,size,foot in [("bar",[216,124],[-106,-34,212,34]),("table",[104,98],[-47,-32,94,32])]:
    meta["props"]["komorebi_"+name] = dict(size=size,foot=foot,lit=False,occluder=True,
        interact=None,label=name,license="Original INAKA pixel artwork (tools/coffee.py)")
catalog.write_text(json.dumps(meta,indent=1,ensure_ascii=False)+"\n")
