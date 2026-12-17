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
