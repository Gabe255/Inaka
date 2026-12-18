"""INAKA pocket HUD & tabletop art. Run from project root."""
from PIL import Image,ImageDraw
from pathlib import Path

root=Path('assets/ui')
ink="#3a2a3a"
tan="#f5c37c"
milk="#fff3cf"
rust="#bd6950"
teal="#3a6661"
mint="#88c3a4"
blue="#6db4c7"
slate="#485474"
pink="#e27a72"


def begin(w=28,h=28):
    global im,d
    im=Image.new("RGBA",(w,h))
    d=ImageDraw.Draw(im)


def save(name,factor=2):
    im.resize((im.width*factor,im.height*factor),Image.Resampling.NEAREST).save(root/("pocket_"+name+".png"))


def rect(a,b,c,e,color,outline=None,r=0):
    d.rounded_rectangle([a,b,c,e],r,color,outline)


def ellipse(x,y,w,h,c,o=None):
    d.ellipse([x-w,y-h,x+w,y+h],c,o)


def line(coords,c,n=1):
    d.line(coords,c,n)


begin()
rect(6,2,21,26,teal,ink,3)
rect(6,1,20,24,pink,ink,3)
rect(8,4,18,20,slate,ink,1)
rect(9,5,17,18,blue)
line([9,13,13,9,13,11,17,7],milk,2)
ellipse(13,22,1,1,milk)
ellipse(20,5,4,4,rust,ink)
line([20,3,20,6],milk)
save("phone")
begin()
rect(8,2,18,11,rust,ink,3)
rect(11,4,15,7,milk,ink)
rect(2,13,25,23,teal,ink,2)
rect(5,5,22,25,rust,ink,5)
rect(6,6,20,22,tan,None,4)
rect(4,6,22,15,"#dc955c",ink,4)
rect(7,16,20,23,"#ae5945",ink,2)
line([8,18,19,18],milk)
rect(11,12,15,17,teal,ink,1)
rect(12,14,14,15,milk)
line([8,8,17,8],milk,2)
save("bag")
begin()
rect(4,6,25,24,rust,ink,3)
rect(3,4,23,21,milk,ink,3)
for y in [8,13,18]:
    rect(7,y-1,9,y+1,pink,ink)
    line([12,y,20,y],teal,2)
save("menu")
begin()
rect(9,4,18,9,slate,ink,1)
rect(2,7,25,23,teal,ink,3)
rect(3,8,24,13,tan)
ellipse(14,15,7,7,milk,ink)
ellipse(14,15,5,5,slate,ink)
ellipse(16,13,2,2,blue)
rect(5,9,8,10,milk)
save("camera")
for kind in ["clear","moon","rain","cloudy","snow","fog","storm"]:
    begin(36,36)
    ellipse(17,17,17,17,tan,ink)
    ellipse(17,17,15,15,slate if kind in ["moon","storm"] else blue,teal)
    if kind in ["clear","cloudy"]:
        ellipse(15,14,8,8,"#ffbc47",rust)
        ellipse(14,13,5,5,"#ffe777")
        rect(11,11,13,12,milk)
    if kind=="moon":
        ellipse(14,14,8,8,milk)
        ellipse(18,10,7,8,slate)
        for x,y in [(9,7),(24,14),(16,18),(26,10)]:rect(x,y,x+1,y+1,milk)
    h=24 if kind in ["clear","moon"] else 17
    for y,c in [(h+1,teal),(h,milk)]:
        ellipse(19,y-2,6,6,c)
        ellipse(12,y,5,4,c)
        ellipse(24,y,5,4,c)
        rect(12,y,24,y+4,c)
    if kind=="fog":
        for y in [23,26]: line([10,y,25,y],milk)
    if kind in ["rain","storm","snow"]:
        for x in [11,16,21,26]:
            line([x,23,x-2,26 if kind!="snow" else 24],milk,2)
    if kind=="storm":line([18,16,15,21,20,21,16,28],tan,2)
    save(kind)

# App stamps. Keep the same dark edge and two-pixel highlights as the HUD.
begin()
rect(2,3,25,21,"#88c3a4",ink,7)
rect(3,3,24,19,milk,None,6)
d.polygon([(8,17),(7,25),(15,19)],ink)
d.polygon([(9,16),(8,23),(15,18)],milk)
for x in [8,14,20]: ellipse(x,12,1,1,rust)
save("messages")
begin()
d.polygon([(2,6),(9,3),(17,6),(25,3),(25,21),(17,24),(9,21),(2,24)],mint,ink)
d.polygon([(9,4),(17,7),(17,23),(9,20)],"#5f9f85")
line([3,11,14,16,24,13],milk,3)
d.polygon([(9,10),(20,10),(15,18)],pink,ink)
ellipse(15,8,6,6,pink,ink)
ellipse(15,8,2,2,milk)
save("map")
begin()
rect(3,2,24,25,milk,ink,1)
rect(6,5,21,19,blue,ink)
ellipse(16,10,3,3,tan)
d.polygon([(7,18),(11,11),(15,15),(19,13),(20,18)],teal)
line([10,22,17,22],rust)
save("photos")
begin()
ellipse(14,14,12,12,slate,ink)
for r in [10,8,6]:ellipse(14,14,r,r,None,ink)
ellipse(14,14,5,5,pink)
ellipse(14,14,1,1,milk)
line([5,12,10,6],milk)
save("music")
begin()
rect(4,2,23,25,rust,ink,3)
rect(5,3,22,23,pink,ink,2)
rect(9,6,19,13,milk,ink)
line([11,9,17,9],teal)
for y in [6,12,18]:rect(2,y,6,y+2,tan,ink)
line([18,18,18,25],milk,2)
save("journal")
begin()
ellipse(13,16,11,8,blue,ink)
ellipse(17,10,7,7,blue,ink)
ellipse(18,9,1,1,ink)
d.polygon([(23,9),(27,11),(23,13)],tan,ink)
ellipse(9,16,5,3,mint,teal)
line([4,5,8,9],milk,2)
save("feed")
begin()
rect(2,5,25,23,rust,ink,3)
ellipse(12,8,6,6,tan,ink)
rect(2,10,25,24,"#de9352",ink,3)
rect(16,13,26,20,rust,ink,2)
ellipse(20,16,1,1,milk)
save("wallet")
begin()
for x,y in [(13,6),(21,12),(18,20),(9,20),(6,12)]:
    ellipse(x,y,5,5,"#ffadab",ink)
for x,y in [(13,8),(18,12),(16,17),(11,17),(9,12)]:
    ellipse(x,y,4,4,"#ffd4be")
ellipse(13,13,3,3,tan,rust)
save("flower")

# A sunset view from the hill, for the phone and the menu.
begin(192,72)
for i,c in enumerate(["#8082ae","#9c88ad","#c78ca4","#ec9b91","#f3b389","#ffcb8c"]):
    rect(0,i*12,191,i*12+11,c)
ellipse(146,29,17,17,"#ffdda2")
ellipse(146,28,14,14,milk)
for x,y in [(11,32),(39,21),(108,14),(153,24),(104,38),(70,34)]:
    rect(x-10,y+1,x+23,y+2,"#f8c3a6")
    rect(x-2,y-1,x+13,y,"#ffdec3")
    rect(x,y-3,x+7,y-2,"#ffdec3")
for i,c in enumerate(["#98768b","#726685","#4e5672"]):
    y=37+i*10
    d.polygon([(0,72),(0,y),(18,y-8),(51,y+9),(80,y-4),(118,y+12),(157,y+6),(192,y-8),(192,72)],c)
for x,y in [(7,50),(22,58),(32,52),(65,63),(81,53),(105,60),(112,56),(132,63),(172,53),(182,46)]:
    rect(x,y,x+12,71,"#36445a")
    rect(x-2,y-2,x+14,y,"#293746")
    for a in [x+2,x+6,x+9]:
        rect(a,y+3,a+1,y+5,tan)
for x,y in [(73,23),(164,42)]:
    rect(x,y,x+2,71,ink)
    for k in [2,7]:rect(x-6,y+k,x+8,y+k+1,ink)
for y in [25,30]:
    line([0,y+5,23,y+8,44,y+7,74,y,104,y+15,131,y+21,165,y+19,191,y+23],ink)
for x,y in [(119,22),(129,17),(110,17)]:line([x-2,y-1,x,y+1,x+2,y-1],ink)
save("hill")
