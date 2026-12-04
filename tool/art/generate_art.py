# Generates the run4share template and onboarding illustrations (landscapes, no people) as SVG.
# Run: python3 tool/art/generate_art.py, then rsvg-convert -w 1080 -h 1920 X.svg -o X.png and save as JPG (quality 88). See docs/illustrations.md.
import math, random
W,H=360,640
def svg(body,bg): return f'<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1920" viewBox="0 0 {W} {H}"><rect width="{W}" height="{H}" fill="{bg}"/>{body}</svg>'
def bands(cols,y0,y1):
    n=len(cols);h=(y1-y0)/n
    return ''.join(f'<rect x="0" y="{y0+i*h:.1f}" width="{W}" height="{h+1:.1f}" fill="{c}"/>' for i,c in enumerate(cols))
def sun(x,y,r,c,halo=None):
    s=''
    if halo: s+=f'<circle cx="{x}" cy="{y}" r="{r*1.6}" fill="{halo}" opacity="0.35"/><circle cx="{x}" cy="{y}" r="{r*1.25}" fill="{halo}" opacity="0.4"/>'
    return s+f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'
def cloud(x,y,s,c,o=0.9):
    return f'<g fill="{c}" opacity="{o}"><ellipse cx="{x}" cy="{y}" rx="{28*s}" ry="{9*s}"/><ellipse cx="{x-12*s}" cy="{y-6*s}" rx="{13*s}" ry="{10*s}"/><ellipse cx="{x+8*s}" cy="{y-9*s}" rx="{15*s}" ry="{12*s}"/></g>'
def ridge(pts,c,base=H):
    d='M0 %s '%base+' '.join(f'L{x} {y}' for x,y in pts)+f' L{W} {base} Z'
    return f'<path d="{d}" fill="{c}"/>'
def hill(y,amp,c,phase=0,base=H,n=4):
    d=f'M0 {base} L0 {y}'
    for i in range(n):
        x0=W*i/n;x1=W*(i+1)/n;cy=y+(amp if (i+phase)%2 else -amp)
        d+=f' Q{(x0+x1)/2} {cy} {x1} {y}'
    return f'<path d="{d} L{W} {base} Z" fill="{c}"/>'
def pine(x,y,h,c): return f'<path d="M{x} {y-h} L{x+h*0.32} {y-h*0.35} L{x+h*0.18} {y-h*0.35} L{x+h*0.4} {y} L{x-h*0.4} {y} L{x-h*0.18} {y-h*0.35} L{x-h*0.32} {y-h*0.35} Z" fill="{c}"/>'
def tree(x,y,r,c,trunk): return f'<rect x="{x-1.5}" y="{y-r*0.4}" width="3" height="{r*1.2}" fill="{trunk}"/><circle cx="{x}" cy="{y-r}" r="{r}" fill="{c}"/>'
def snow(px,py,w,c='#F7F1E8'): return f'<path d="M{px} {py} L{px+w} {py+w*1.1} L{px+w*0.45} {py+w*0.8} L{px} {py+w*1.2} L{px-w*0.5} {py+w*0.85} L{px-w} {py+w*1.1} Z" fill="{c}"/>'
def limb(pts,c,w): return f'<polyline points="{" ".join(f"{a:.1f},{b:.1f}" for a,b in pts)}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def runner(x,y,s,c,flip=False,phase=0):
    # y = foot line; scale s ~ height/100
    f=-1 if flip else 1
    P=lambda a,b:(x+f*a*s,y+b*s)
    sw=9*s
    g=[]
    legs=[[P(-4,-52),P(8,-28),P(-2,-2)],[P(-4,-52),P(-18,-30),P(-34,-34)]] if phase==0 else [[P(-4,-52),P(4,-26),P(14,-4)],[P(-4,-52),P(-14,-28),P(-26,-12)]]
    arms=[[P(2,-86),P(16,-70),P(26,-80)],[P(2,-86),P(-14,-74),P(-20,-58)]]
    g.append(limb(legs[1],c,sw)); g.append(limb(arms[1],c,sw*0.8))
    g.append(limb([P(-4,-52),P(2,-88)],c,sw*1.5))
    g.append(limb(legs[0],c,sw)); g.append(limb(arms[0],c,sw*0.8))
    hx,hy=P(5,-100); g.append(f'<circle cx="{hx:.1f}" cy="{hy:.1f}" r="{8.5*s:.1f}" fill="{c}"/>')
    return ''.join(g)
def walker(x,y,s,c):
    P=lambda a,b:(x+a*s,y+b*s);sw=9*s
    return limb([P(0,-52),P(-8,-26),P(-12,0)],c,sw)+limb([P(0,-90),P(-10,-70),P(-12,-52)],c,sw*0.8)+limb([P(0,-52),P(2,-90)],c,sw*1.5)+limb([P(0,-52),P(10,-26),P(14,0)],c,sw)+limb([P(2,-88),P(12,-68),P(14,-52)],c,sw*0.8)+f'<circle cx="{x+3*s:.1f}" cy="{y-102*s:.1f}" r="{8.5*s:.1f}" fill="{c}"/>'
def hiker(x,y,s,c,pole='#2A2A28'):
    P=lambda a,b:(x+a*s,y+b*s);sw=9*s
    bx,by=P(-16,-92)
    return (limb([P(-2,-50),P(-10,-26),P(-18,0)],c,sw)+f'<rect x="{bx:.1f}" y="{by:.1f}" width="{16*s:.1f}" height="{34*s:.1f}" rx="{4*s:.1f}" fill="{c}"/>'
            +limb([P(-2,-50),P(2,-90)],c,sw*1.5)+limb([P(-2,-50),P(10,-28),P(12,0)],c,sw)+limb([P(2,-86),P(16,-66),P(22,-60)],c,sw*0.8)
            +limb([P(22,-60),P(30,0)],pole,3*s)+f'<circle cx="{x+5*s:.1f}" cy="{y-102*s:.1f}" r="{8.5*s:.1f}" fill="{c}"/>')
def cyclist(x,y,s,c,frame=None):
    frame=frame or c
    P=lambda a,b:(x+a*s,y+b*s);r=22*s
    w1=P(-36,-22);w2=P(36,-22)
    g=f'<circle cx="{w1[0]:.1f}" cy="{w1[1]:.1f}" r="{r:.1f}" fill="none" stroke="{c}" stroke-width="{5*s:.1f}"/><circle cx="{w2[0]:.1f}" cy="{w2[1]:.1f}" r="{r:.1f}" fill="none" stroke="{c}" stroke-width="{5*s:.1f}"/>'
    g+=limb([w1,P(-8,-52),P(22,-52),w2],frame,5*s)+limb([P(-8,-52),P(2,-22),P(22,-52)],frame,5*s)+limb([P(22,-52),P(18,-64),P(28,-66)],frame,4*s)+limb([P(-10,-56),P(-4,-60)],frame,5*s)
    g+=limb([P(-6,-60),P(4,-90)],c,13*s)+limb([P(-6,-60),P(10,-40),P(2,-22)],c,9*s)+limb([P(2,-88),P(16,-74),P(26,-66)],c,7*s)
    g+=f'<circle cx="{x+12*s:.1f}" cy="{y-100*s:.1f}" r="{8.5*s:.1f}" fill="{c}"/>'
    return g
def road(xc,ytop,wtop,wbot,c,line=None):
    s=f'<path d="M{xc-wtop/2} {ytop} L{xc+wtop/2} {ytop} L{xc+wbot/2} {H} L{xc-wbot/2} {H} Z" fill="{c}"/>'
    if line:
        for i in range(6):
            t0=i/6+0.04;t1=t0+0.07
            y0=ytop+(H-ytop)*t0**1.6;y1=ytop+(H-ytop)*t1**1.6
            s+=f'<path d="M{xc} {y0:.1f} L{xc} {y1:.1f}" stroke="{line}" stroke-width="{1+5*t1:.1f}"/>'
    return s
def lights(x0,y0,w,h,c,rnd,step=9):
    s=''
    for xx in range(int(x0)+4,int(x0+w)-4,step):
        for yy in range(int(y0)+6,int(y0+h)-4,12):
            if rnd.random()<0.55: s+=f'<rect x="{xx}" y="{yy}" width="4" height="5" fill="{c}"/>'
    return s
runner=lambda *a,**k:'';walker=lambda *a,**k:'';hiker=lambda *a,**k:'';cyclist=lambda *a,**k:''
R=random.Random(7)
S={}
# 1 sunrise-half
S['templates/sunrise-half']=svg(bands(['#F7C58A','#F4B272','#F2A160'],0,330)+sun(250,250,46,'#FCE6B8','#FAD49A')+cloud(80,120,1.2,'#FBD9AE')+cloud(270,80,0.9,'#FBD9AE')
 +ridge([(0,320),(60,285),(110,300),(170,262),(230,290),(300,255),(360,280)],'#D9895A')+hill(345,14,'#B5643C',0)+hill(395,10,'#8E4A30',1)
 +road(180,350,10,250,'#4A2C24','#E9B07A')+runner(196,500,1.45,'#1E1411')+hill(560,6,'#6E3B2A',0,H,3),'#F2A160')
# 2 summit-day
S['templates/summit-day']=svg(bands(['#D6E6EE','#C9DDE6'],0,320)+cloud(90,90,1.3,'#FFFFFF',0.8)+cloud(290,140,0.9,'#FFFFFF',0.7)
 +ridge([(0,300),(70,210),(120,250),(200,150),(270,240),(320,200),(360,230)],'#9AB3B0')+snow(200,150,22)+snow(70,210,14)+snow(320,200,12)
 +ridge([(0,350),(90,280),(170,330),(250,270),(360,320)],'#6E8D7C')+''.join(pine(x,y,h,'#3E5A47') for x,y,h in [(20,380,70),(48,372,90),(300,370,85),(330,380,70),(350,368,95)])
 +hill(400,10,'#4E6B55',1)+f'<path d="M110 {H} C150 560 190 520 236 420" stroke="#D2BE92" stroke-width="26" fill="none" stroke-linecap="round"/>'+hiker(226,470,1.35,'#1A1A14')+hill(560,5,'#3A5240',0),'#C9DDE6')
# 3 mountain-climb
S['templates/mountain-climb']=svg(bands(['#A8D2F0','#8CC4EC'],0,330)+cloud(270,90,1.1,'#FFFFFF',0.85)+cloud(70,150,0.8,'#FFFFFF',0.7)
 +ridge([(0,300),(80,180),(140,250),(220,130),(300,230),(360,190)],'#6F8EA0')+snow(220,130,24)+snow(80,180,16)
 +ridge([(0,360),(120,300),(250,340),(360,300)],'#4F8A72')+hill(420,12,'#3F7A6A',0)
 +'<path d="M-10 620 C110 590 80 520 190 500 S320 450 370 440" stroke="#2C2C2A" stroke-width="30" fill="none"/><path d="M-10 620 C110 590 80 520 190 500 S320 450 370 440" stroke="#F7F1E8" stroke-width="1.5" stroke-dasharray="8 8" fill="none"/>'
 +cyclist(178,498,1.25,'#14181C','#C0533A'),'#8CC4EC')
# 4 final-score night run
cs='';xs=0
for w,h in [(52,250),(44,190),(62,280),(40,210),(56,300),(48,230),(58,260)]:
    cs+=f'<rect x="{xs}" y="{470-h}" width="{w}" height="{h}" fill="#2E3460"/>'+lights(xs,470-h,w,h-10,'#F5C76B',R);xs+=w+2
S['templates/final-score']=svg(bands(['#151935','#1B2042','#22284D'],0,470)+sun(290,90,22,'#F1E9D2')+''.join(f'<circle cx="{R.randint(5,355)}" cy="{R.randint(10,200)}" r="0.9" fill="#F1E9D2"/>' for _ in range(40))
 +cs+'<rect y="470" width="360" height="170" fill="#11132A"/><rect y="470" width="360" height="8" fill="#3B4C7A"/>'
 +''.join(f'<rect x="{x}" y="{485+i*14}" width="{18-i*2}" height="2" fill="#F5C76B" opacity="0.5"/>' for i,x in enumerate([60,120,200,270]))
 +''.join(f'<rect x="{x}" y="430" width="3" height="40" fill="#5A6496"/><circle cx="{x+1.5}" cy="428" r="5" fill="#F5C76B"/>' for x in [40,160,280])
 +runner(150,560,1.35,'#F7F1E8',phase=1),'#151935')
# 5 race-day track
lanes=''.join(f'<path d="M{150+i*12} 330 L{-260+i*110} {H}" stroke="#F7F1E8" stroke-width="2.5"/>' for i in range(9))
S['templates/race-day']=svg(bands(['#8EC7EA','#6FB6E2'],0,250)+cloud(80,80,1.0,'#FFFFFF',0.85)
 +'<rect y="230" width="360" height="70" fill="#4A4F66"/>'+''.join(f'<rect x="{x}" y="{238+r*10}" width="6" height="6" rx="3" fill="{R.choice(["#F59A1F","#E5E0D8","#0077BD","#C0533A","#F7F1E8"])}"/>' for x in range(4,360,9) for r in range(5))
 +'<rect y="300" width="360" height="30" fill="#2E7D4F"/><path d="M0 330 L360 330 L360 640 L0 640Z" fill="#C0533A"/>'+lanes
 +'<rect x="40" y="250" width="4" height="80" fill="#E5E0D8"/><rect x="316" y="250" width="4" height="80" fill="#E5E0D8"/><rect x="40" y="250" width="280" height="16" fill="#0077BD"/>'
 +runner(220,520,1.6,'#16100E'),'#6FB6E2')
# 6 run-receipt golden park
S['templates/run-receipt']=svg(bands(['#F6D9A0','#F3C983','#EFB86C'],0,340)+sun(80,260,40,'#FFF0C8','#FBE3A6')
 +hill(330,16,'#C9A35E',0)+''.join(tree(x,y,r,'#8C7A3E','#5C4A2A') for x,y,r in [(30,350,30),(90,340,24),(290,345,32),(345,352,22),(200,335,18)])
 +hill(380,8,'#A08848',1)+f'<path d="M60 {H} C120 540 200 460 250 380" stroke="#E8D3A2" stroke-width="40" fill="none"/>'
 +''.join(f'<rect x="{x}" y="{y}" width="3" height="{h}" fill="#4A4A35"/><circle cx="{x+1.5}" cy="{y}" r="4" fill="#FFF0C8"/>' for x,y,h in [(300,400,60),(40,430,70)])
 +runner(186,500,1.45,'#2A2418')+hill(580,5,'#7E6A36',0),'#EFB86C')
# 7 coast-walk
S['templates/coast-walk']=svg(bands(['#D3E6F0','#BFD9E8'],0,250)+cloud(240,90,1.1,'#FFFFFF',0.8)+sun(90,110,22,'#FFF6DE')
 +'<rect y="250" width="360" height="170" fill="#2E92CE"/>'+''.join(f'<path d="M{x} {y} q8 -4 16 0" stroke="#BFE0F4" stroke-width="2" fill="none"/>' for x,y in [(150,290),(220,320),(170,360),(260,380),(200,400)])
 +'<path d="M0 230 L60 205 L110 240 L130 640 L0 640Z" fill="#7A6A55"/><path d="M0 300 L90 290 L120 640 L0 640Z" fill="#5C4E3D"/>'
 +'<path d="M360 360 L300 300 L270 420 L360 430Z" fill="#6B5A46"/><path d="M120 640 L120 430 C200 410 280 440 360 420 L360 640Z" fill="#D8C49A"/>'
 +'<path d="M120 455 C200 440 280 462 360 448" stroke="#F7F1E8" stroke-width="3" fill="none" opacity="0.8"/>'+walker(228,560,1.4,'#1C1A16'),'#BFD9E8')
# 8 story-hero forest trail
S['templates/story-hero']=svg(bands(['#E4EDE0','#D6E5D2'],0,330)
 +''.join(pine(x,330,h,'#A9C3A6') for x,h in [(10,140),(60,170),(110,150),(250,160),(300,180),(350,150)])
 +''.join(pine(x,400,h,'#6F9670') for x,h in [(0,200),(50,180),(300,210),(345,190)])
 +hill(400,8,'#557A57',0)+f'<path d="M120 {H} C150 560 190 480 190 400" stroke="#C9AE80" stroke-width="44" fill="none"/>'
 +''.join(pine(x,H,h,'#2F4A33') for x,h in [(10,260),(352,280)])+runner(176,500,1.45,'#1C2418'),'#D6E5D2')
# 9 top-line countryside ride
S['templates/top-line']=svg(bands(['#BEE0F4','#A9D4EE'],0,320)+cloud(100,100,1.2,'#FFFFFF',0.9)+cloud(280,150,0.8,'#FFFFFF',0.8)
 +hill(320,12,'#9CC27A',0)+hill(360,10,'#E2C25A',1)+hill(400,10,'#7FAE5E',0)
 +''.join(tree(x,y,r,'#4F7D3E','#5C4A2A') for x,y,r in [(40,330,12),(70,328,9),(300,322,14),(330,330,10)])
 +road(180,410,20,330,'#3C3A37','#F7F1E8')+cyclist(182,520,1.35,'#14181C','#0077BD'),'#A9D4EE')
# 10 left-stack bridge city day
S['templates/left-stack']=svg(bands(['#CFE3EF','#BCD8EA'],0,300)+cloud(260,90,1.0,'#FFFFFF',0.85)
 +''.join(f'<rect x="{x}" y="{300-h}" width="{w}" height="{h}" fill="{c}"/>' for x,w,h,c in [(0,40,120,'#9FB2C2'),(42,30,160,'#8EA3B5'),(76,50,100,'#A9BBCA'),(250,36,140,'#8EA3B5'),(290,44,180,'#9FB2C2'),(336,30,110,'#A9BBCA')])
 +'<rect y="300" width="360" height="120" fill="#5F9CC2"/>'+''.join(f'<path d="M{x} {y} q10 -4 20 0" stroke="#A9CFE6" stroke-width="2" fill="none"/>' for x,y in [(40,330),(260,350),(120,380),(300,400)])
 +'<path d="M0 420 L360 400 L360 412 L0 432Z" fill="#6B6762"/>'+''.join(f'<rect x="{x}" y="{380+x*-0.055:.0f}" width="3" height="30" fill="#4A4642"/>' for x in range(10,360,40))
 +'<path d="M0 432 L360 412 L360 640 L0 640Z" fill="#B9B2A8"/>'+runner(176,540,1.5,'#1A1A20'),'#BCD8EA')
# 11 race-poster evening race
crowd=''.join(runner(x,y,s,c,phase=p) for x,y,s,c,p in [(90,505,0.95,'#3A2440',1),(270,500,0.9,'#3A2440',0),(140,525,1.15,'#24162A',0),(220,520,1.1,'#24162A',1)])
S['templates/race-poster']=svg(bands(['#4A3A6E','#6B4E7A','#9A6178','#C07A5A'],0,380)+sun(180,330,40,'#F6C28A','#E9A37A')
 +''.join(f'<rect x="{x}" y="{380-h}" width="{w}" height="{h}" fill="#2A2235"/>' for x,w,h in [(0,50,140),(52,30,100),(84,44,170),(250,40,150),(292,30,110),(324,36,160)])
 +'<rect y="380" width="360" height="260" fill="#3A3048"/>'+road(180,380,120,520,'#2A2235')
 +'<rect x="70" y="250" width="8" height="140" fill="#F59A1F"/><rect x="282" y="250" width="8" height="140" fill="#F59A1F"/><rect x="70" y="250" width="220" height="22" rx="3" fill="#F59A1F"/>'
 +crowd+runner(184,575,1.45,'#140D18'),'#4A3A6E')
# onboarding p1 blue-hour lakeside
S['onboarding/page1']=svg(bands(['#5E7FA8','#7B98BD','#A3B6CF','#D9B8A4'],0,330)+sun(260,320,26,'#F6D2AE')
 +ridge([(0,320),(80,270),(150,300),(230,250),(300,290),(360,270)],'#4B5F80')+'<rect y="320" width="360" height="90" fill="#6E89AE"/>'
 +'<path d="M230 330 L290 330" stroke="#F6D2AE" stroke-width="2" opacity="0.7"/><path d="M240 345 L280 345" stroke="#F6D2AE" stroke-width="2" opacity="0.5"/>'
 +'<path d="M0 410 L360 395 L360 640 L0 640Z" fill="#3A465E"/>'+''.join(pine(x,410,h,'#2A3448') for x,h in [(14,90),(40,70),(330,100)])
 +runner(190,520,1.5,'#141820'),'#5E7FA8')
# p2 forest group
S['onboarding/page2']=svg(bands(['#CFDCC4','#BFD0B2'],0,300)+''.join(pine(x,330,h,'#93AE8A') for x,h in [(20,160),(70,190),(130,150),(240,170),(300,200),(350,160)])
 +''.join(tree(x,y,r,'#4F7350','#3C2E22') for x,y,r in [(30,380,40),(330,385,44)])+hill(380,6,'#6B8F62',0)
 +'<path d="M0 470 C120 440 240 480 360 450 L360 640 L0 640Z" fill="#B8A27A"/>'
 +runner(110,520,1.2,'#1E2418',phase=1)+runner(190,515,1.25,'#1E2418')+runner(270,522,1.2,'#1E2418',phase=1),'#BFD0B2')
# p3 urban street dusk
S['onboarding/page3']=svg(bands(['#E8B38A','#D99A7A','#B9807A'],0,300)
 +''.join(f'<rect x="{x}" y="{y}" width="{w}" height="{640-y}" fill="{c}"/>' for x,y,w,c in [(0,90,70,'#6B4E5A'),(290,70,70,'#6B4E5A'),(70,180,40,'#7E5E66'),(250,170,40,'#7E5E66')])
 +''.join(lights(x,y+10,w,200,'#F6D2AE',R,11) for x,y,w in [(0,90,70),(290,70,70)])
 +road(180,300,40,420,'#4A3A40','#F6D2AE')+'<path d="M110 640 L160 300 L140 300 L0 600Z" fill="#8E6E72"/><path d="M250 640 L200 300 L220 300 L360 600Z" fill="#8E6E72"/>'
 +runner(186,520,1.5,'#1A1216'),'#D99A7A')
# p4 night mountain headlamp
S['onboarding/page4']=svg(bands(['#0F1420','#151B2A','#1C2335'],0,360)+''.join(f'<circle cx="{R.randint(5,355)}" cy="{R.randint(10,260)}" r="{R.choice([0.7,0.9,1.2])}" fill="#E5E0D8"/>' for _ in range(70))
 +ridge([(0,330),(90,230),(160,290),(240,200),(320,280),(360,250)],'#2A3245')+ridge([(0,420),(120,360),(220,400),(360,350)],'#1F2533')
 +'<path d="M60 640 C130 560 200 520 230 430" stroke="#3A4152" stroke-width="30" fill="none"/>'
 +runner(200,500,1.4,'#0A0C12'),'#0F1420')
# gym-hour: gym at dawn on a dark wall (white text reads on the top third), window, dumbbell rack, bench, kettlebells
def dumbbell(x,y,c,plate):
    return f'<rect x="{x}" y="{y-3}" width="34" height="6" rx="3" fill="{c}"/><rect x="{x-3}" y="{y-11}" width="11" height="22" rx="3" fill="{plate}"/><rect x="{x+26}" y="{y-11}" width="11" height="22" rx="3" fill="{plate}"/>'
def kettlebell(x,y,r,c):
    return f'<path d="M{x-r*0.6} {y-r*0.55} Q{x-r*0.62} {y-r*1.65} {x} {y-r*1.65} Q{x+r*0.62} {y-r*1.65} {x+r*0.6} {y-r*0.55}" stroke="{c}" stroke-width="{r*0.3}" fill="none"/><circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'
S['templates/gym-hour']=svg(bands(['#3E3C42','#3A383E'],0,150)
 +'<defs><clipPath id="gw"><rect x="38" y="150" width="282" height="190"/></clipPath></defs>'
 +'<rect x="30" y="142" width="300" height="206" rx="4" fill="#2A292E"/>'
 +'<g clip-path="url(#gw)">'+bands(['#F7C98C','#F5BC7E','#F3B072','#F0A466'],150,300)
 +sun(250,300,40,'#FCE6B8','#FBD79A')
 +'<path d="M38 300 L90 284 L140 296 L200 278 L260 292 L320 282 L320 340 L38 340Z" fill="#B9705A"/>'
 +''.join(f'<rect x="{x}" y="{y}" width="{w}" height="{340-y}" fill="#8E5446"/>' for x,y,w in [(48,298,26),(84,288,18),(150,300,30),(214,290,22),(290,296,30)])
 +'</g>'+''.join(f'<rect x="{x}" y="150" width="6" height="190" fill="#2A292E"/>' for x in (104,176,248))
 +'<rect x="30" y="348" width="300" height="12" fill="#2A292E"/>'
 +'<rect y="360" width="360" height="110" fill="#4A484F"/>'
 +'<rect x="26" y="378" width="8" height="92" fill="#1E1E22"/><rect x="196" y="378" width="8" height="92" fill="#1E1E22"/>'
 +'<rect x="20" y="400" width="190" height="7" rx="3" fill="#26262A"/><rect x="20" y="440" width="190" height="7" rx="3" fill="#26262A"/>'
 +''.join(dumbbell(x,393,'#8A8A92',c) for x,c in [(36,'#C0533A'),(84,'#C0533A'),(132,'#2E92CE')])
 +''.join(dumbbell(x,433,'#8A8A92',c) for x,c in [(36,'#3F7A66'),(84,'#3F7A66'),(132,'#E0A23A')])
 +'<rect x="228" y="430" width="110" height="14" rx="6" fill="#1E1E22"/><rect x="240" y="444" width="8" height="26" fill="#1E1E22"/><rect x="318" y="444" width="8" height="26" fill="#1E1E22"/>'
 +'<rect y="470" width="360" height="170" fill="#8A6A55"/><rect y="470" width="360" height="8" fill="#6E5242"/>'
 +''.join(f'<rect x="{x}" y="478" width="2" height="162" fill="#7C5E4B"/>' for x in (60,150,240,330))
 +kettlebell(250,512,20,'#1E1E22')+kettlebell(300,518,14,'#C0533A')
 +'<rect x="40" y="504" width="130" height="14" rx="7" fill="#4E8A8C"/>','#3E3C42')
# studio-flow: calm studio on a deep sage wall, arched window at sunrise, plants, rolled mat, blocks
S['templates/studio-flow']=svg(bands(['#6F8C7A','#6A8775'],0,200)
 +'<defs><clipPath id="sw"><path d="M118 396 L118 272 A62 62 0 0 1 242 272 L242 396 Z"/></clipPath></defs>'
 +'<rect y="200" width="360" height="230" fill="#6A8775"/>'
 +'<path d="M108 404 L108 270 A72 72 0 0 1 252 270 L252 404 Z" fill="#587463"/>'
 +'<g clip-path="url(#sw)"><rect x="118" y="200" width="124" height="200" fill="#F4DDBC"/>'+sun(180,350,32,'#F9EBCD','#F7E2BB')
 +'<path d="M118 356 Q150 344 180 352 Q214 362 242 350 L242 396 L118 396 Z" fill="#C7D3B2"/>'
 +'<path d="M118 374 Q160 364 196 372 Q224 378 242 370 L242 396 L118 396 Z" fill="#A9BD95"/></g>'
 +'<rect x="177" y="200" width="6" height="196" fill="#587463"/><rect x="118" y="322" width="124" height="6" fill="#587463"/>'
 +'<rect x="100" y="396" width="160" height="12" rx="2" fill="#4E6858"/>'
 +'<rect x="300" y="356" width="40" height="74" rx="6" fill="#B8653A"/>'
 +''.join(f'<path d="M320 360 Q{320+dx} {300+dy} {320+dx*1.4} {250+dy}" stroke="#2F5E4E" stroke-width="7" fill="none" stroke-linecap="round"/>' for dx,dy in [(-30,10),(-10,-10),(14,-4),(32,14)])
 +'<rect x="22" y="372" width="30" height="58" rx="5" fill="#E7D8C4"/>'
 +''.join(f'<ellipse cx="{37+dx}" cy="{350+dy}" rx="9" ry="20" fill="#A9C7A0" transform="rotate({a} {37+dx} {350+dy})"/>' for dx,dy,a in [(-8,0,-25),(8,-2,25),(0,-10,0)])
 +'<rect y="430" width="360" height="210" fill="#C9AE8C"/><rect y="430" width="360" height="8" fill="#AE946F"/>'
 +''.join(f'<rect x="0" y="{y}" width="360" height="2" fill="#BCA07E"/>' for y in (480,540,600))
 +'<rect x="50" y="458" width="220" height="22" rx="4" fill="#4E8A8C"/>'
 +'<rect x="250" y="446" width="58" height="34" rx="17" fill="#3E7375"/><circle cx="279" cy="463" r="10" fill="#356466"/>'
 +'<rect x="70" y="490" width="34" height="22" rx="3" fill="#8FAF96"/><rect x="108" y="494" width="34" height="18" rx="3" fill="#A9C2AD"/>','#6F8C7A')
# ---- Dec 2026: more templates per sport (ride 7, hike 8, walk 4, workout 5). No people.
def bike(x,y,s,c,lw=None):
    r=13*s;w=lw or 2.6*s;cy=y-r;top=cy-16*s
    return (f'<g stroke="{c}" stroke-width="{w}" fill="none" stroke-linecap="round" stroke-linejoin="round">'
     f'<circle cx="{x-18*s}" cy="{cy}" r="{r}"/><circle cx="{x+18*s}" cy="{cy}" r="{r}"/>'
     f'<path d="M{x-18*s} {cy} L{x-5*s} {top} L{x+13*s} {top} L{x+18*s} {cy} M{x-18*s} {cy} L{x+3*s} {cy} L{x-5*s} {top} M{x+3*s} {cy} L{x+13*s} {top}'
     f' M{x-5*s} {top} L{x-7*s} {top-5*s} M{x-11*s} {top-5*s} L{x-3*s} {top-5*s} M{x+13*s} {top} L{x+11*s} {top-8*s} L{x+17*s} {top-9*s}"/></g>')
def spinbike(x,y,s,c,fly):
    return (f'<circle cx="{x+16*s}" cy="{y-14*s}" r="{12*s}" fill="{fly}"/><path d="M{x-22*s} {y} L{x+26*s} {y}" stroke="{c}" stroke-width="{5*s}" stroke-linecap="round"/>'
     f'<path d="M{x-14*s} {y} L{x-4*s} {y-36*s} M{x+16*s} {y-14*s} L{x+10*s} {y-40*s} L{x+20*s} {y-44*s} M{x-4*s} {y-36*s} L{x+10*s} {y-30*s}" stroke="{c}" stroke-width="{4*s}" fill="none" stroke-linecap="round"/>'
     f'<rect x="{x-12*s}" y="{y-41*s}" width="{14*s}" height="{4*s}" rx="{2*s}" fill="{c}"/>')
def tent(x,y,w,c,door):
    return f'<path d="M{x-w/2} {y} L{x} {y-w*0.7} L{x+w/2} {y}Z" fill="{c}"/><path d="M{x-w*0.12} {y} L{x} {y-w*0.36} L{x+w*0.12} {y}Z" fill="{door}"/>'
def palm(x,y,h,c,trunk,lean=1):
    tx=x+lean*h*0.18;ty=y-h
    s=f'<path d="M{x} {y} Q{x+lean*h*0.05} {y-h*0.5} {tx} {ty}" stroke="{trunk}" stroke-width="{h*0.06}" fill="none" stroke-linecap="round"/>'
    for dx,dy in [(-0.45,0.15),(-0.3,-0.12),(0.05,-0.2),(0.35,-0.1),(0.45,0.18)]:
        s+=f'<path d="M{tx} {ty} Q{tx+dx*h*0.5} {ty+dy*h*0.5-h*0.12} {tx+dx*h} {ty+dy*h+h*0.12}" stroke="{c}" stroke-width="{h*0.07}" fill="none" stroke-linecap="round"/>'
    return s
def bunting(x0,y0,x1,y1,cols,n=10,sag=14):
    s=f'<path d="M{x0} {y0} Q{(x0+x1)/2} {(y0+y1)/2+sag} {x1} {y1}" stroke="#3A3A3A" stroke-width="1" fill="none"/>'
    for i in range(n):
        t=(i+0.5)/n;x=(1-t)**2*x0+2*(1-t)*t*(x0+x1)/2+t*t*x1;y=(1-t)**2*y0+2*(1-t)*t*((y0+y1)/2+sag)+t*t*y1
        s+=f'<path d="M{x-6} {y} L{x+6} {y} L{x} {y+11}Z" fill="{cols[i%len(cols)]}"/>'
    return s
def arch(x,y,w,h,c,banner,check=True):
    s=f'<rect x="{x-w/2}" y="{y-h}" width="10" height="{h}" fill="{c}"/><rect x="{x+w/2-10}" y="{y-h}" width="10" height="{h}" fill="{c}"/><rect x="{x-w/2}" y="{y-h-26}" width="{w}" height="30" fill="{banner}"/>'
    if check:
        for i in range(int(w/10)):
            for j in range(2):
                if (i+j)%2==0: s+=f'<rect x="{x-w/2+i*10}" y="{y-h-22+j*10}" width="10" height="10" fill="#1E1E22"/>'
    return s
def cactus(x,y,h,c):
    return f'<rect x="{x-6}" y="{y-h}" width="12" height="{h}" rx="6" fill="{c}"/><path d="M{x-6} {y-h*0.5} L{x-16} {y-h*0.5} L{x-16} {y-h*0.75}" stroke="{c}" stroke-width="9" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M{x+6} {y-h*0.38} L{x+15} {y-h*0.38} L{x+15} {y-h*0.62}" stroke="{c}" stroke-width="9" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
def leaves(x,y,r,c,n=6,rot=0):
    return ''.join(f'<ellipse cx="{x}" cy="{y-r*0.5}" rx="{r*0.22}" ry="{r*0.55}" fill="{c}" transform="rotate({rot+i*360/n} {x} {y})"/>' for i in range(n))
def flakes(n,c,rnd,y0=0,y1=640,r=(1.2,2.6)):
    return ''.join(f'<circle cx="{rnd.uniform(0,360):.1f}" cy="{rnd.uniform(y0,y1):.1f}" r="{rnd.uniform(*r):.1f}" fill="{c}" opacity="0.85"/>' for _ in range(n))
def window(x,y,w,h,frame,glass,mull=2):
    s=f'<rect x="{x-6}" y="{y-6}" width="{w+12}" height="{h+12}" rx="3" fill="{frame}"/><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{glass}"/>'
    for i in range(1,mull): s+=f'<rect x="{x+w*i/mull-3}" y="{y}" width="6" height="{h}" fill="{frame}"/>'
    return s
def plyo(x,y,w,h,c,edge): return f'<rect x="{x}" y="{y-h}" width="{w}" height="{h}" rx="3" fill="{c}"/><rect x="{x}" y="{y-h}" width="{w}" height="5" fill="{edge}"/>'
def barbell(x,y,w,c,plate,pc=3):
    s=f'<rect x="{x-w/2}" y="{y-2.5}" width="{w}" height="5" rx="2" fill="{c}"/>'
    for i in range(pc):
        hh=46-i*8
        s+=f'<rect x="{x-w/2+10+i*8}" y="{y-hh/2}" width="7" height="{hh}" rx="2" fill="{plate}"/><rect x="{x+w/2-17-i*8}" y="{y-hh/2}" width="7" height="{hh}" rx="2" fill="{plate}"/>'
    return s
def rower(x,y,s,c,acc):
    return f'<rect x="{x-50*s}" y="{y-8*s}" width="{100*s}" height="{6*s}" rx="3" fill="{c}"/><circle cx="{x+44*s}" cy="{y-20*s}" r="{14*s}" fill="{acc}"/><rect x="{x-20*s}" y="{y-16*s}" width="{22*s}" height="{8*s}" rx="3" fill="{c}"/><rect x="{x-52*s}" y="{y-3*s}" width="{6*s}" height="{6*s}" fill="{c}"/><rect x="{x+40*s}" y="{y-3*s}" width="{6*s}" height="{6*s}" fill="{c}"/>'
def treadmill(x,y,s,c,belt,screen):
    return (f'<path d="M{x-60*s} {y} L{x+50*s} {y} L{x+56*s} {y-10*s} L{x-56*s} {y-10*s}Z" fill="{belt}"/><path d="M{x+40*s} {y-10*s} L{x+52*s} {y-70*s}" stroke="{c}" stroke-width="{6*s}" stroke-linecap="round"/>'
     f'<rect x="{x+34*s}" y="{y-84*s}" width="{34*s}" height="{18*s}" rx="{3*s}" fill="{c}"/><rect x="{x+38*s}" y="{y-81*s}" width="{20*s}" height="{11*s}" fill="{screen}"/><path d="M{x+20*s} {y-60*s} L{x+48*s} {y-62*s}" stroke="{c}" stroke-width="{4*s}" stroke-linecap="round"/>')
def flowers(n,cols,rnd,y0,y1,x0=0,x1=360,r=3.2):
    return ''.join(f'<circle cx="{rnd.uniform(x0,x1):.1f}" cy="{rnd.uniform(y0,y1):.1f}" r="{r}" fill="{rnd.choice(cols)}"/>' for _ in range(n))
Q=random.Random(42)
# RIDE
S['templates/solo-sunrise']=svg(bands(['#F6C27A','#F3AE6C','#EE9A63','#E58A5E'],0,300)+sun(250,300,42,'#FCE3AE','#FBD18E')
 +hill(300,14,'#B9794E',0,640,3)+hill(340,18,'#8C6A3E',1)+hill(400,16,'#6E7A45',0)+hill(470,12,'#56703E',1)
 +'<path d="M150 640 C180 560 120 500 190 440 C230 405 210 380 240 360" stroke="#3B3632" stroke-width="40" fill="none"/>'
 +'<path d="M150 640 C180 560 120 500 190 440 C230 405 210 380 240 360" stroke="#F6E2B5" stroke-width="2.5" stroke-dasharray="10 12" fill="none"/>'
 +tree(70,520,26,'#3F5A32','#3A2A1E')+tree(300,480,22,'#3F5A32','#3A2A1E')+bike(270,575,1.4,'#1E1E22'),'#F6C27A')
S['templates/indoor-trainer']=svg(bands(['#22343F','#25394A'],0,420)
 +window(36,120,150,190,'#17242C','#E9915E',2)+''.join(f'<rect x="{x}" y="{y}" width="{w}" height="{310-y}" fill="#7B4E5C"/>' for x,y,w in [(40,230,30),(76,200,26),(108,250,36),(150,215,34)])
 +'<rect x="210" y="150" width="120" height="76" rx="6" fill="#0E171D"/><path d="M220 210 C240 180 262 200 280 172 C295 152 310 176 322 166" stroke="#5FD3F0" stroke-width="3" fill="none"/>'
 +'<rect y="420" width="360" height="220" fill="#6E5A4A"/><rect y="420" width="360" height="8" fill="#594738"/>'
 +'<circle cx="300" cy="330" r="34" fill="#2E3E48"/><circle cx="300" cy="330" r="6" fill="#9FB3BE"/>'+''.join(f'<path d="M300 330 L{300+30*math.cos(a)} {330+30*math.sin(a)}" stroke="#4F6370" stroke-width="10"/>' for a in (0.3,2.4,4.5))
 +'<rect x="296" y="364" width="8" height="70" fill="#2E3E48"/>'
 +bike(150,505,2.4,'#E7E2DA',5)+'<path d="M178 505 L198 470 L218 505Z" fill="#1E1E22"/><rect x="40" y="520" width="280" height="12" rx="6" fill="#3B3029"/>','#22343F')
S['templates/home-spin']=svg(bands(['#E8D6C2','#E3CDB6'],0,430)
 +'<rect x="30" y="90" width="90" height="120" rx="4" fill="#C9A98A"/><rect x="38" y="98" width="74" height="104" fill="#86A7A0"/><circle cx="74" cy="140" r="18" fill="#E9C46A"/>'
 +'<rect x="200" y="300" width="150" height="70" rx="14" fill="#7E8F6E"/><rect x="190" y="330" width="170" height="70" rx="14" fill="#6E7F5E"/><rect x="214" y="290" width="40" height="40" rx="8" fill="#E2B26A"/>'
 +'<rect x="30" y="350" width="34" height="80" rx="6" fill="#B8653A"/>'+leaves(47,330,46,'#3F7A66',7)
 +'<rect y="430" width="360" height="210" fill="#B48E6A"/><rect y="430" width="360" height="8" fill="#9C7756"/><rect x="40" y="470" width="280" height="80" rx="10" fill="#C7A27C"/>'
 +spinbike(150,500,2.2,'#26262A','#C0533A'),'#E8D6C2')
S['templates/cafe-stop']=svg(bands(['#BFDCEB','#AFD2E4'],0,220)+cloud(80,80,1.2,'#fff')+cloud(280,120,0.9,'#fff')
 +'<rect x="0" y="200" width="360" height="300" fill="#D9C4A8"/><rect x="40" y="290" width="280" height="150" fill="#3D3B44"/><rect x="50" y="300" width="120" height="130" fill="#F2D59E" opacity="0.85"/><rect x="190" y="300" width="120" height="130" fill="#F2D59E" opacity="0.85"/>'
 +''.join(f'<path d="M{20+i*40} 250 L{60+i*40} 250 L{60+i*40} 285 Q{40+i*40} 300 {20+i*40} 285Z" fill="{"#C0533A" if i%2==0 else "#F6EFE4"}"/>' for i in range(8))
 +'<rect y="500" width="360" height="140" fill="#9A9A96"/><rect y="500" width="360" height="6" fill="#7E7E7A"/>'
 +bike(70,505,1.5,'#2E92CE')+bike(170,505,1.5,'#C0533A')+bike(270,505,1.5,'#1E1E22')
 +'<rect x="150" y="560" width="70" height="8" rx="4" fill="#3A3A3E"/><rect x="182" y="568" width="6" height="40" fill="#3A3A3E"/><rect x="162" y="548" width="12" height="12" rx="2" fill="#F6EFE4"/><rect x="194" y="548" width="12" height="12" rx="2" fill="#F6EFE4"/>','#BFDCEB')
S['templates/mtb-trail']=svg(bands(['#CFE3E0','#BFD8D2'],0,260)+ridge([(0,240),(80,180),(150,220),(240,150),(360,210)],'#8FB0A0')
 +''.join(pine(x,y,h,c) for x,y,h,c in [(20,330,120,'#4F7A5E'),(80,310,100,'#5C876A'),(300,320,130,'#4F7A5E'),(350,330,110,'#5C876A')])
 +'<path d="M0 640 L0 380 Q180 330 360 370 L360 640Z" fill="#6B8F5E"/>'
 +'<path d="M250 380 C220 430 120 450 150 500 C175 540 60 580 90 640" stroke="#A97B52" stroke-width="34" fill="none" stroke-linecap="round"/>'
 +'<ellipse cx="240" cy="520" rx="22" ry="12" fill="#8A8E86"/><ellipse cx="40" cy="470" rx="16" ry="9" fill="#8A8E86"/>'
 +''.join(pine(x,y,h,'#2F5642') for x,y,h in [(300,600,140),(30,640,150)])+bike(150,560,1.6,'#E0A23A',4),'#CFE3E0')
S['templates/speed-lane']=svg(bands(['#3B2E5A','#5A3E6E','#8A4F6E','#C76E5E','#E8955E'],0,320)+sun(180,320,36,'#FBD28A')
 +'<rect y="320" width="360" height="320" fill="#2A2330"/>'+road(180,320,20,420,'#3A3440','#F6D2AE')
 +''.join(f'<path d="M{x} {y} L{x+60} {y}" stroke="#F6D2AE" stroke-width="2" opacity="0.6"/>' for x,y in [(20,380),(270,400),(40,450),(260,470),(10,520)])
 +ridge([(0,320),(70,300),(140,315),(220,295),(300,310),(360,300)],'#4A3550')+bike(180,600,1.6,'#F6D2AE',4),'#3B2E5A')
S['templates/finish-line']=svg(bands(['#9ACBEA','#B8DAEE'],0,260)+cloud(90,70,1.1,'#fff')
 +'<rect y="260" width="360" height="380" fill="#4A4A52"/>'+road(180,260,120,520,'#3A3A42')
 +''.join(f'<rect x="{x}" y="{y}" width="40" height="22" fill="{c}"/>' for x,y,c in [(0,330,'#2E92CE'),(0,380,'#E0A23A'),(0,430,'#2E92CE'),(0,480,'#E0A23A'),(320,330,'#2E92CE'),(320,380,'#E0A23A'),(320,430,'#2E92CE'),(320,480,'#E0A23A')])
 +arch(180,300,240,150,'#2A2A30','#F6EFE4')+bunting(0,120,360,110,['#C0533A','#E0A23A','#2E92CE','#3F7A66'],12)
 +'<path d="M120 600 L240 600" stroke="#F6EFE4" stroke-width="10" stroke-dasharray="10 10"/>'+bike(180,590,1.5,'#C0533A'),'#9ACBEA')
# HIKE
S['templates/autumn-trail']=svg(bands(['#F3D8B0','#EEC79A'],0,260)+sun(270,120,28,'#FBE7C2')
 +''.join(tree(x,y,r,c,'#4A3422') for x,y,r,c in [(30,330,60,'#C0533A'),(110,300,50,'#E0A23A'),(250,310,56,'#D9733A'),(340,330,60,'#B84A30')])
 +'<path d="M0 640 L0 360 Q180 320 360 360 L360 640Z" fill="#B9843F"/>'
 +'<path d="M180 360 C160 430 230 470 170 540 C130 590 200 620 190 640" stroke="#E6C48E" stroke-width="40" fill="none" stroke-linecap="round"/>'
 
 +flowers(40,['#C0533A','#E0A23A','#D9733A'],Q,380,640,r=3.5)+tree(60,640,70,'#A8462E','#4A3422'),'#F3D8B0')
S['templates/snowy-pass']=svg(bands(['#9FB8CF','#B4C8DA','#C9D7E3'],0,300)
 +ridge([(0,300),(90,170),(160,250),(250,140),(360,260)],'#E9EEF3')+ridge([(0,340),(120,250),(220,320),(360,250)],'#D4DEE8')
 +snow(90,170,22)+snow(250,140,26)
 +'<path d="M0 640 L0 400 Q180 360 360 400 L360 640Z" fill="#F3F6F9"/>'
 +''.join(pine(x,y,h,'#3E5A55')+snow(x,y-h,h*0.14,'#F3F6F9') for x,y,h in [(40,440,120),(90,420,90),(300,450,130),(250,430,90)])
 +'<path d="M180 400 C150 470 230 520 180 640" stroke="#D9E1EA" stroke-width="30" fill="none"/>'+flakes(80,'#FFFFFF',Q),'#9FB8CF')
S['templates/coastal-cliffs']=svg(bands(['#9DD0EE','#B9DDF2'],0,230)+cloud(260,80,1,'#fff')
 +'<rect y="230" width="360" height="410" fill="#2E86BF"/>'+''.join(f'<path d="M{x} {y} q8 -4 16 0" stroke="#BFE3F6" stroke-width="2" fill="none"/>' for x,y in [(40,280),(120,320),(60,380),(150,420)])
 +'<path d="M160 640 L170 300 L230 260 L360 250 L360 640Z" fill="#8C6E54"/><path d="M200 640 L210 330 L260 290 L360 285 L360 640Z" fill="#6E9A5A"/>'
 +'<path d="M220 640 C230 520 250 420 300 300" stroke="#E6D2A8" stroke-width="12" fill="none" stroke-linecap="round"/>'
 +'<rect x="300" y="200" width="18" height="70" fill="#F6EFE4"/><rect x="300" y="220" width="18" height="12" fill="#C0533A"/><rect x="300" y="250" width="18" height="12" fill="#C0533A"/><path d="M296 200 L322 200 L309 186Z" fill="#3A3A3E"/>','#9DD0EE')
S['templates/jungle-trek']=svg(bands(['#3F6E4E','#356245'],0,640)
 +'<rect x="150" y="80" width="60" height="420" fill="#BFE6EE"/>'
 +''.join(f'<path d="M{150+i*12} 90 L{150+i*12} 490" stroke="#FFFFFF" stroke-width="3" opacity="0.6"/>' for i in range(5))
 +'<ellipse cx="180" cy="510" rx="90" ry="24" fill="#8FD0DE"/>'
 +''.join(leaves(x,y,r,c,7,a) for x,y,r,c,a in [(30,160,90,'#1F4A33',10),(330,200,100,'#24553A',30),(60,420,110,'#2B6343',0),(320,450,110,'#1F4A33',20),(180,30,90,'#2B6343',15)])
 +'<path d="M0 640 L0 560 Q180 520 360 560 L360 640Z" fill="#3E2E22"/>'+''.join(leaves(x,620,60,'#3F8A55',6,a) for x,a in [(40,0),(140,20),(250,10),(340,30)]),'#3F6E4E')
S['templates/desert-canyon']=svg(bands(['#7FC2E8','#A6D4EE'],0,200)
 +'<path d="M0 640 L0 150 L60 160 L80 260 L120 280 L130 640Z" fill="#B5532E"/><path d="M360 640 L360 130 L300 150 L280 240 L240 270 L230 640Z" fill="#A84A2A"/>'
 +'<path d="M120 640 L130 300 L230 290 L240 640Z" fill="#D98A54"/><path d="M0 360 L130 380 M230 380 L360 360 M0 450 L130 470 M230 470 L360 450" stroke="#8E3E22" stroke-width="4"/>'
 +'<path d="M180 300 C160 380 210 450 170 540 C150 590 190 620 180 640" stroke="#E9B67A" stroke-width="26" fill="none" stroke-linecap="round"/>'
 +cactus(70,600,60,'#3F7A55')+cactus(300,590,50,'#3F7A55'),'#7FC2E8')
S['templates/base-camp']=svg(bands(['#2D4C7A','#4A6FA0','#7E9EC6'],0,300)+''.join(f'<circle cx="{Q.randint(5,355)}" cy="{Q.randint(5,120)}" r="0.9" fill="#fff"/>' for _ in range(30))
 +ridge([(0,330),(80,260),(180,90),(260,230),(360,280)],'#E6ECF4')+'<path d="M180 90 L215 180 L196 170 L180 200 L160 165 L140 180Z" fill="#FFFFFF"/>'+'<path d="M180 90 L260 230 L360 280 L360 330 L180 330Z" fill="#C3CEDC" opacity="0.7"/>'
 +ridge([(0,400),(100,330),(200,380),(300,320),(360,360)],'#8A97A8')
 +'<path d="M0 640 L0 440 Q180 410 360 440 L360 640Z" fill="#A8A29A"/>'
 +bunting(20,380,340,390,['#2E92CE','#F6EFE4','#C0533A','#3F7A66','#E0A23A'],14,24)
 +tent(110,520,70,'#E0A23A','#7A4A10')+tent(220,540,80,'#C0533A','#6A1E10')+tent(300,500,50,'#E0A23A','#7A4A10'),'#2D4C7A')
S['templates/trail-race']=svg(bands(['#BFE0E8','#D3EAEF'],0,260)+ridge([(0,280),(90,190),(170,240),(270,160),(360,250)],'#8FB49B')
 +'<path d="M0 640 L0 330 Q180 300 360 330 L360 640Z" fill="#7FA36A"/>'
 +'<path d="M300 330 C260 380 120 400 160 470 C190 520 80 560 110 640" stroke="#C9A472" stroke-width="30" fill="none" stroke-linecap="round"/>'
 +''.join(f'<path d="M{x} {y} L{x} {y-40}" stroke="#2A2A2A" stroke-width="3"/><path d="M{x} {y-40} L{x+18} {y-33} L{x} {y-26}Z" fill="#E0532A"/>' for x,y in [(250,380),(90,440),(220,520),(60,600)])
 +arch(170,640,200,70,'#2A2A30','#E0532A',False),'#BFE0E8')
S['templates/spring-lake']=svg(bands(['#CDE6F2','#DCEEF6'],0,260)+ridge([(0,280),(100,180),(190,240),(280,170),(360,240)],'#9DB7C9')+snow(100,180,16)+snow(280,170,18)
 +'<rect y="280" width="360" height="110" fill="#6FB1D6"/>'+'<path d="M40 320 L120 320 M200 350 L300 350" stroke="#CFE8F4" stroke-width="3"/>'
 +'<path d="M0 640 L0 380 Q180 360 360 380 L360 640Z" fill="#8CC27A"/>'+flowers(120,['#F2A6C0','#F7E27A','#FFFFFF','#C9A0E6'],Q,400,640)
 +tree(60,420,50,'#F2B8CC','#5A3E2A')+tree(300,410,44,'#F2B8CC','#5A3E2A'),'#CDE6F2')
# WALK
S['templates/garden-stroll']=svg(bands(['#D6ECF2','#E2F1F5'],0,280)+cloud(260,90,1,'#fff')
 +'<rect y="280" width="360" height="360" fill="#7FB46A"/>'+''.join(f'<rect x="{x}" y="300" width="70" height="60" rx="30" fill="#4F8A4E"/>' for x in (0,290))
 +'<path d="M120 640 L160 360 L200 360 L240 640Z" fill="#E6D2A8"/>'
 +'<path d="M140 360 L140 250 Q180 200 220 250 L220 360" stroke="#F6EFE4" stroke-width="8" fill="none"/>'+''.join(f'<circle cx="{x}" cy="{y}" r="7" fill="{c}"/>' for x,y,c in [(140,280,'#E26A8A'),(150,240,'#F2A6C0'),(180,222,'#E26A8A'),(210,240,'#F2A6C0'),(220,280,'#E26A8A'),(140,320,'#F2A6C0'),(220,320,'#F2A6C0')])
 +flowers(70,['#E26A8A','#F7E27A','#FFFFFF','#C9A0E6'],Q,380,640,0,110)+flowers(70,['#E26A8A','#F7E27A','#FFFFFF','#C9A0E6'],Q,380,640,250,360),'#D6ECF2')
S['templates/city-walk']=svg(bands(['#F2D9C2','#EFCFB4'],0,200)
 +''.join(f'<rect x="{x}" y="{y}" width="{w}" height="{640-y}" fill="{c}"/>'+lights(x,y,w,400,'#F7E2B5',Q,10) for x,y,w,c in [(0,120,80,'#8C5E5A'),(80,180,60,'#A9746A'),(220,150,70,'#7E5A64'),(290,100,70,'#9A6A60')])
 +'<rect y="470" width="360" height="170" fill="#8E8A86"/>'+''.join(f'<rect x="{30+i*44}" y="560" width="26" height="80" fill="#F6EFE4"/>' for i in range(8))
 +''.join(tree(x,470,22,'#5E8A4E','#4A3422') for x in (40,320))+'<rect x="180" y="380" width="4" height="90" fill="#2A2A2E"/><circle cx="182" cy="378" r="8" fill="#F7E2B5"/>','#F2D9C2')
S['templates/treadmill-walk']=svg(bands(['#3A3F48','#353A43'],0,440)+window(40,90,280,200,'#2A2E36','#9CC7E2',3)
 +''.join(f'<rect x="{x}" y="{y}" width="{w}" height="{290-y}" fill="#6F8FB0"/>' for x,y,w in [(50,200,40),(100,170,30),(150,210,50),(220,180,40),(270,220,40)])
 +'<rect y="440" width="360" height="200" fill="#55525A"/><rect y="440" width="360" height="6" fill="#47444C"/>'
 +treadmill(170,520,1.9,'#1E1E22','#2A2A30','#5FD3F0'),'#3A3F48')
S['templates/sunset-beach']=svg(bands(['#5A3E7A','#A4547A','#E07A6A','#F2A66A'],0,300)+sun(180,300,50,'#FBD28A','#F7B57A')
 +'<rect y="300" width="360" height="130" fill="#4E5A8E"/>'+''.join(f'<rect x="{150-i*8}" y="{310+i*16}" width="{60+i*16}" height="4" fill="#F7C98A" opacity="0.8"/>' for i in range(6))
 +'<path d="M0 640 L0 430 Q180 410 360 430 L360 640Z" fill="#E8C49A"/>'
 +palm(50,520,170,'#2A3A2E','#3A2A22',1)+palm(320,540,140,'#2A3A2E','#3A2A22',-1)
 +''.join(f'<ellipse cx="{x}" cy="{y}" rx="5" ry="3" fill="#C9A47A"/>' for x,y in [(150,620),(170,590),(160,560),(180,530),(172,500),(190,470)]),'#5A3E7A')
# WORKOUT
S['templates/crossfit-wod']=svg(bands(['#2B2B30','#303036'],0,470)
 +'<rect x="30" y="80" width="140" height="100" rx="4" fill="#1C1C20"/>'+''.join(f'<rect x="44" y="{96+i*16}" width="{60+((i*37)%50)}" height="5" fill="#E9E5DE" opacity="0.8"/>' for i in range(5))
 +'<path d="M200 470 L200 160 L340 160 L340 470 M200 220 L340 220" stroke="#C0533A" stroke-width="8" fill="none"/>'
 +'<path d="M240 220 L240 290 M300 220 L300 290" stroke="#9A9A9E" stroke-width="2"/><circle cx="240" cy="300" r="10" fill="none" stroke="#E0A23A" stroke-width="4"/><circle cx="300" cy="300" r="10" fill="none" stroke="#E0A23A" stroke-width="4"/>'
 +'<rect y="470" width="360" height="170" fill="#4A4A50"/>'+plyo(30,520,70,60,'#6E4A30','#8A6040')+plyo(90,520,60,44,'#6E4A30','#8A6040')
 +''.join(f'<circle cx="{x}" cy="515" r="14" fill="{c}"/>' for x,c in [(200,'#2E92CE'),(232,'#C0533A'),(264,'#E0A23A')])+barbell(180,590,220,'#B9B9BE','#1E1E22'),'#2B2B30')
S['templates/kettlebell']=svg(bands(['#8C8A86','#85837F'],0,430)+window(220,70,110,250,'#5E5C58','#F3D9A6',2)
 +'<path d="M220 320 L120 640 L360 640 L360 320Z" fill="#F3D9A6" opacity="0.18"/>'
 +'<rect y="430" width="360" height="210" fill="#5E5A55"/><rect x="20" y="470" width="320" height="90" rx="8" fill="#3E5A6E"/>'
 +''.join(kettlebell(x,520,r,c) for x,r,c in [(60,12,'#C0533A'),(110,15,'#E0A23A'),(165,18,'#2E92CE'),(225,21,'#3F7A66'),(290,24,'#1E1E22')]),'#8C8A86')
S['templates/hyrox']=svg(bands(['#141821','#1A1F2A'],0,360)+''.join(f'<rect x="{30+i*80}" y="60" width="50" height="16" rx="3" fill="{c}"/>' for i,c in enumerate(['#F2D32E','#2A2F3A','#F2D32E','#2A2F3A']))
 +''.join(f'<circle cx="{40+i*70}" cy="40" r="10" fill="#F7F1D2" opacity="0.8"/>' for i in range(5))
 +'<rect y="360" width="360" height="280" fill="#2A3A5A"/>'+''.join(f'<path d="M0 {400+i*40} L360 {380+i*40}" stroke="#F6EFE4" stroke-width="2" opacity="0.6"/>' for i in range(6))
 +'<path d="M40 340 L110 340 L120 360 L30 360Z" fill="#F2D32E"/><path d="M50 340 L60 300 M100 340 L95 300" stroke="#F2D32E" stroke-width="5"/>'
 +rower(250,355,1.2,'#1E1E22','#3A4A6A')+'<rect x="160" y="200" width="40" height="40" rx="20" fill="none" stroke="#F2D32E" stroke-width="6"/><rect x="178" y="240" width="4" height="120" fill="#5A5F6A"/>'
 +'<circle cx="180" cy="560" r="20" fill="#3A3A3E"/><circle cx="230" cy="580" r="16" fill="#F2D32E"/>','#141821')
S['templates/iron-gym']=svg(bands(['#3B3533','#36302E'],0,460)
 +'<rect x="20" y="120" width="320" height="200" fill="#5A6670" opacity="0.45"/><rect x="20" y="120" width="320" height="200" fill="none" stroke="#2A2422" stroke-width="6"/>'
 +''.join(f'<circle cx="{40+i*38}" cy="360" r="{18-(i%3)*3}" fill="#1E1E22"/><circle cx="{40+i*38}" cy="360" r="4" fill="#8A8A8E"/>' for i in range(8))
 +'<path d="M90 460 L90 220 M270 460 L270 220" stroke="#1E1E22" stroke-width="10"/><path d="M80 260 L100 260 M260 260 L280 260" stroke="#C0533A" stroke-width="8"/>'+barbell(180,260,300,'#C9C9CE','#C0533A')
 +'<rect y="460" width="360" height="180" fill="#2A2624"/>'+''.join(f'<rect x="{x}" y="460" width="2" height="180" fill="#36302E"/>' for x in (90,180,270))
 +'<rect x="110" y="520" width="140" height="18" rx="8" fill="#1E1E22"/><rect x="130" y="538" width="8" height="40" fill="#1E1E22"/><rect x="222" y="538" width="8" height="40" fill="#1E1E22"/>','#3B3533')
S['templates/cardio-room']=svg(bands(['#E6EEF2','#DCE6EC'],0,440)+window(20,70,320,230,'#BCC8D0','#F2B97A',4)
 +''.join(f'<rect x="{x}" y="{y}" width="{w}" height="{300-y}" fill="#B06A5A"/>' for x,y,w in [(30,200,40),(80,180,40),(130,230,50),(200,170,40),(260,210,60)])+sun(300,190,22,'#FCE3AE')
 +'<rect y="440" width="360" height="200" fill="#8A9AA6"/><rect y="440" width="360" height="6" fill="#7A8A96"/>'
 +rower(90,520,1.0,'#1E2A36','#2E92CE')+rower(270,520,1.0,'#1E2A36','#2E92CE')+spinbike(90,600,1.2,'#1E2A36','#C0533A')+spinbike(270,600,1.2,'#1E2A36','#C0533A'),'#E6EEF2')
for k,v in S.items():
    import os; os.makedirs(os.path.dirname(k),exist_ok=True); open(k+'.svg','w').write(v)
print(len(S))
