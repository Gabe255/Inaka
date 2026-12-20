# Hand-built pixel sprite in INAKA's character style (64x96, 1px plum ink, 2-3 tones, cream highlights)
from PIL import Image
import random, math
random.seed(7)
W,H=64,96
INK=(20,18,29)
lab=[[None]*W for _ in range(H)]   # region name per pixel
order=[]
P={ # base, light, shadow
 'hair':((92,58,44),(128,84,60),(60,36,32)),
 'skin':((255,208,157),(255,226,190),(233,169,119)),
 'coat':((240,190,60),(255,223,82),(196,140,40)),
 'sleeve':((240,190,60),(255,223,82),(196,140,40)),
 'coatd':((196,140,40),(240,190,60),(150,100,36)),
 'tights':((56,54,62),(73,70,82),(37,35,44)),
 'boot':((190,60,62),(226,96,86),(132,40,52)),
 'sole':((255,250,240),(255,250,240),(169,177,192)),
 'eye':((37,35,44),(37,35,44),(20,18,29)),
 'bag':((83,109,137),(121,149,175),(53,71,100)),
 'strap':((53,71,100),(83,109,137),(36,52,89)),
 'button':((255,250,240),(255,250,240),(217,224,232)),
 'blush':((240,150,130),(240,150,130),(240,150,130)),
 'clip':((255,250,240),(255,250,240),(217,224,232)),
}
def put(x,y,r):
    if 0<=x<W and 0<=y<H: lab[y][x]=r
def ell(cx,cy,rx,ry,r,cond=lambda x,y:True):
    for y in range(H):
        for x in range(W):
            if ((x+.5-cx)/rx)**2+((y+.5-cy)/ry)**2<=1 and cond(x,y): put(x,y,r)
def poly(pts,r):
    ys=[p[1] for p in pts]
    for y in range(int(min(ys)),int(max(ys))+1):
        xs=[]
        n=len(pts)
        for i in range(n):
            (x1,y1),(x2,y2)=pts[i],pts[(i+1)%n]
            if (y1<=y+.5<y2) or (y2<=y+.5<y1):
                xs.append(x1+(y+.5-y1)*(x2-x1)/(y2-y1))
        xs.sort()
        for a,b in zip(xs[::2],xs[1::2]):
            for x in range(int(round(a)),int(round(b))): put(x,y,r)
def rect(x0,y0,x1,y1,r):
    for y in range(y0,y1):
        for x in range(x0,x1): put(x,y,r)

# --- back hair (bob that falls to the jaw)
ell(32,27,19,18,'hair')
rect(13,27,51,46,'hair'); ell(32,46,19,3,'hair')
# --- boots / legs first (body overlaps)
rect(24,74,31,84,'tights'); rect(34,74,41,84,'tights')
poly([(22,82),(31,82),(32,90),(21,90)],'boot'); poly([(34,82),(43,82),(44,90),(33,90)],'boot')
rect(21,89,32,92,'sole'); rect(33,89,45,92,'sole')
# --- raincoat body (A-line) + arms
poly([(21,46),(43,46),(48,77),(16,77)],'coat')
poly([(15,48),(22,47),(22,68),(13,68)],'sleeve'); poly([(42,47),(49,48),(51,68),(42,68)],'sleeve')
rect(14,66,21,69,'coatd'); rect(43,66,51,69,'coatd')           # cuffs
ell(17.5,71,3,2.6,'skin'); ell(46.5,71,3,2.6,'skin')            # hands
poly([(31,47),(33,47),(33,77),(31,77)],'coatd')                  # front placket
rect(16,75,48,77,'coatd')                                          # hem band
for y in (53,60,67): put(30,y,'button'); put(34,y,'button')
# hood collar behind neck
poly([(19,44),(45,44),(43,49),(21,49)],'coatd')
# cross-body bag
for i in range(26):
    x=int(22+i*0.55); y=int(46+i*0.66)
    put(x,y,'strap'); put(x+1,y,'strap')
poly([(34,63),(45,63),(46,72),(33,72)],'bag'); rect(35,65,44,66,'strap')
for (cx,cy,rx,ry) in((24,10,4,4),(31,8,4,4),(38,9,4,4),(44,13,3.5,4),(18,15,3.5,4),(49,20,3,4),(14,22,3,4)):
    ell(cx,cy,rx,ry,'hair')
for x in(12,13): 
    for y in range(30,46,3): put(x,y,'hair')
for x in(51,52):
    for y in range(29,46,3): put(x,y,'hair')
# --- face
ell(32,33,13,11.5,'skin')
# --- bangs: jagged fringe over forehead
ell(32,23,17,13,'hair')
fringe=[30,33,36,31,34,37,33,30,35,36,32,34,37,31,33,36,34,30,33,35,32,30,29,31,35,30,28]
for i,yb in enumerate(fringe):
    x=19+i
    for y in range(18,yb): put(x,y,'hair')
# side locks frame the face
poly([(15,24),(21,26),(20,45),(14,44)],'hair'); poly([(43,26),(49,24),(50,44),(44,45)],'hair')
# hair clip
rect(40,24,44,26,'clip')
# --- eyes (dark, under bangs, tiny highlight), blush
rect(25,36,28,40,'eye'); rect(36,36,39,40,'eye')
put(23,41,'blush'); put(24,41,'blush'); put(40,41,'blush'); put(41,41,'blush')

# --- render with region shading
img=Image.new('RGBA',(W,H),(0,0,0,0))
px=img.load()
def inside(x,y,r): return 0<=x<W and 0<=y<H and lab[y][x]==r
bounds={}
for y in range(H):
    for x in range(W):
        r=lab[y][x]
        if r: b=bounds.setdefault(r,[x,y,x,y]); b[0]=min(b[0],x);b[1]=min(b[1],y);b[2]=max(b[2],x);b[3]=max(b[3],y)
for y in range(H):
    for x in range(W):
        r=lab[y][x]
        if not r: continue
        base,lt,sh=P[r]
        c=base
        x0,y0,x1,y1=bounds[r]
        fx=(x-x0)/max(1,x1-x0); fy=(y-y0)/max(1,y1-y0)
        if r in('hair','coat','tights','boot','bag','coatd','sleeve'):
            if not inside(x+1,y,r) or not inside(x,y+1,r) or fx>0.72 or (r!='hair' and fy>0.86): c=sh
            elif (not inside(x-1,y,r) or not inside(x,y-1,r)) and fx<0.6: c=lt
            # fabric grain, like the hoodie
            if r in('coat','tights','sleeve') and c==base and random.random()<0.06: c=sh
        if r=='hair':
            # strand highlights: a soft arc across the crown
            if c==base and abs(math.hypot(x-27,y-30)-13)<0.8 and y<26: c=lt
            if c==base and (x*7+y//3*3)%11==0 and y>14: c=sh
        if r=='skin':
            if inside(x,y-1,'hair') or inside(x,y-2,'hair'): c=sh   # bangs cast a shadow
        px[x,y]=c+(255,)
# eye highlight
px[25,37]=(255,250,240,255); px[36,37]=(255,250,240,255)
# mouth
px[32,43]=(185,119,89,255)
# shoe shine
for (x,y) in((23,84),(24,84),(36,84),(37,84)): px[x,y]=(255,250,240,255)
# internal ink lines between hair and face/coat, and between body parts
src=img.copy(); sp=src.load()
LINE={('skin','hair'),('coat','hair'),('coat','skin'),('tights','coat'),('boot','tights'),('bag','coat'),('coatd','hair'),('skin','coat'),('skin','coatd'),('sleeve','coat'),('sleeve','hair'),('bag','sleeve'),('coat','sleeve')}
for y in range(H):
    for x in range(W):
        r=lab[y][x]
        if not r: continue
        for dx,dy in((1,0),(0,1),(-1,0),(0,-1)):
            if 0<=x+dx<W and 0<=y+dy<H:
                q=lab[y+dy][x+dx]
                if q and q!=r and (r,q) in LINE and r!='eye':
                    px[x,y]=(37,35,44,255) if r!='skin' else (185,119,89,255); break
# outer outline
out=img.copy(); op=out.load()
for y in range(H):
    for x in range(W):
        if px[x,y][3]==0 and any(0<=x+dx<W and 0<=y+dy<H and px[x+dx,y+dy][3] for dx,dy in((1,0),(-1,0),(0,1),(0,-1))):
            op[x,y]=INK+(255,)
out.save('/tmp/claude-0/s/501492526652/scratchpad/style/hana_style.png')
# preview: next to the protagonist, on the lavender of the refs
den=Image.open('/home/user/inaka/assets/characters/denim/denim.png').convert('RGBA').crop((0,0,64,96))
pv=Image.new('RGBA',(140,100),(120,110,140,255))
sh=Image.new('RGBA',(30,6),(0,0,0,0))
pv.alpha_composite(den,(4,2)); pv.alpha_composite(out,(72,2))
pv.resize((840,600),Image.NEAREST).save('/tmp/claude-0/s/501492526652/scratchpad/style/preview.png')
