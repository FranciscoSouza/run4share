import json,os,sys
S=os.path.dirname(os.path.abspath(__file__))
B={'font':'332f46cc15b894aac34be1759f512708','autumn-trail':'01db6ef2108d7e859881a51a3b58d138','coast-walk':'1f62518681c275be72cf1df32e6c1950','good-dog':'61b71cb570db9e51b7b2f28d57472e26','gym-hour':'ebaf86ece60381f3b96fb69f2beae03e','left-stack':'5a26880f190b0578e0d2eb5589e04055','mountain-climb':'b19dc057f8788bc992e422a4792608fb','race-day':'ffe0e6f61d912a72a7f08908d7851969','solo-sunrise':'dc0f16fc9a1e48ec77364f53ed49fe89','story-hero':'7653cbabc6d637066cea57c97ebd74b8','summit-day':'12ef599f5ec5f47bc7c86d6c95260cd0','sunrise-half':'f04438797e9738ee1d994c0c6a1f0618','sunset-beach':'27470d91fe01d8d599bae299220630cf','today-create':'8c84420e38000050554d251aca6f87f7','today-editor':'2c022265b16c74a28b9b69727613c1b7','today-home':'6a07ca24d045f90860f03c00b9a4643a'}
B.update({'v-above-the-clouds': '291cda74539a28f7e3f7a95ed62c0ac7', 'v-big-air': '0a46b55ca39f76f44fd8b8d9cca69639', 'v-depth': '9ef371df112ac7ed6d263bb54e420c83', 'v-fetch': '3d9b77a77e4b16b3a95f0af8754390bb', 'v-kettle-swing': 'caa8de1dbb01c900d4eb5038bfe82703', 'v-king': '3a08aa52dc81050a3d989b3e671200c0', 'v-lift-off': '8dc64b873a732961f14b17539a7944ed', 'v-map': 'ad77116e3ab52bdcb4ac08047de2cb04', 'v-neon-gym': 'b4ff99f165ec45d18166ea91ea89ea54', 'v-northern-lights': 'e7a242a9c158fa694180f823a24d1cee', 'v-on-top': '52c965f9fe374acd66b934da8d590002', 'v-open-road': '2527c5ca5ec9e41b706f22652c705a0a', 'v-race-morning': 'cd5bf7ebef5c5d43c1eac16fafac37e2', 'v-rio-sunrise': 'f987c28e563c83ad989a705ede973d3f', 'v-sunflower-sun': 'ce2db637d991fb2fa405263d463fc629', 'v-tulip-fields': '9f251baeacd104a3f70888dbe67d7f46', 'v-waterfall': '35fd898e3a5b125391ebdc7c19e83f97', 'old-welcome': '7fa72b7fb935e24e237f1bcfe21da6fc', 'old-first-home': '8ffa93b2764b117210082efe66fb6404'})
LOCAL=False
def url(n):
    if LOCAL: return f'file://{S}/assets/'+('lucide.ttf' if n=='font' else n+'.jpg')
    return '/_blob/'+B[n]
IC=dict(gear=57684,back=57454,right=57455,plus=57661,x=57778,layers=58665,depth=58470,undo=58017,redo=58016,share=57685,download=57522,sticker=58114,chart=58893,video=57765,motion=58199,play=57660,dots=57526,vdots=57527,pulse=57400,grid=57599,star=57718,image=57590,story=57715,run=58297,bike=57810,hike=57905,walk=57886,gym=58273,edit=57849,trash=57742,down=57453,check=57452,refresh=57669,link=57602,resize=57797,A=58759,contrast=57501,heart=57586,ruler=57675,globe=57576,bell=57433,shield=57688,mail=57615,invite=57762,intro=58386)
def ic(n,s=24,c='inherit',x=''): return f'<span aria-hidden="true" style="font-family:Lucide;font-size:{s}px;line-height:1;font-weight:400;font-style:normal;color:{c};{x}">&#{IC[n]};</span>'
BC="'Barlow Condensed',sans-serif"
INK='#0D0C0A';MUT='#6B6762';LINE='#E5E0D8';BG='#FEFAF6';BLUE='#0077BD';P95='#E1F0F9';P30='#004A75';SAND='#F7F1E8'
DBG='#0D0C0A';PAN='#262421';TILE='#3D3A36';DMUT='#C9C4BD'
BTN='border:0;margin:0;padding:0;background:none;color:inherit;font:inherit;cursor:pointer;text-decoration:none;'
def page(name,w,h,title,body,dark=False,r=55):
    bg,fg=(DBG,'#fff') if dark else (BG,INK)
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Barlow+Condensed:ital,wght@0,600;0,700;0,800;1,800&amp;family=Inter:wght@400;500;600;700&amp;display=swap">
<style>
@font-face{{font-family:Lucide;src:url({url('font')})}}
body{{margin:0}}
a{{color:{BLUE}}}a:hover{{color:{P30}}}
</style>
</helmet>
<div style="position:relative;width:{w}px;height:{h}px;box-sizing:border-box;overflow:hidden;display:flex;background:{bg};color:{fg};font-family:Inter,system-ui,sans-serif;font-size:15px;line-height:1.4">
{body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{ return {{}}; }}
}}
</script>
</body>
</html>
'''
# ---- rail (76 wide)
def rbtn(icon,label,href=None,dark=False,kind='',show=True,h=54):
    c=('#fff' if dark else INK)
    box='width:44px;height:30px;border-radius:15px;display:flex;align-items:center;justify-content:center;'
    if kind=='on': c,box=('#fff' if dark else P30),box+f'background:{"#3D3A36" if dark else P95};'
    if kind=='mut': c=MUT if not dark else '#A9A49E'
    if kind in('primary','create'): box=f'width:48px;height:48px;border-radius:24px;display:flex;align-items:center;justify-content:center;background:{BLUE};color:#fff;'; h=70 if show else 50
    lab=f'<span style="font-size:11px;font-weight:600;line-height:14px">{label}</span>' if show else ''
    t='a' if href else 'button'; at=f'href="{href}.dc.html"' if href else 'type="button"'
    al='' if show else f' aria-label="{label}"'
    return f'<{t} {at}{al} style="{BTN}width:72px;min-height:{h}px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;color:{c}"><span style="{box}">{ic(icon,22)}</span>{lab}</{t}>'
def rail(top,bottom,dark=False,closed=False):
    bg=DBG if dark else BG; ln='#262421' if dark else LINE
    cam=f'<div style="width:76px;height:64px;flex:none;display:flex;align-items:center;justify-content:center"><div style="width:34px;height:34px;border-radius:17px;background:#000;box-shadow:0 0 0 1px {"#3D3A36" if dark else "#000"}"></div></div>' if closed else '<div style="height:30px;flex:none"></div>'
    pb=22 if closed else 26
    return f'<nav aria-label="Controls" style="width:76px;flex:none;height:100%;box-sizing:border-box;padding-bottom:{pb}px;display:flex;flex-direction:column;align-items:center;background:{bg};border-left:1px solid {ln}">{cam}<div style="display:flex;flex-direction:column;align-items:center;gap:2px">{"".join(top)}</div><div style="flex:1"></div><div style="display:flex;flex-direction:column;align-items:center;gap:6px">{"".join(bottom)}</div></nav>'
def tabs(on,home,create,creations): return [rbtn('pulse','Activities',home,kind='on' if on==0 else 'mut'),rbtn('plus','Create',create,kind='create'),rbtn('grid','Creations',creations,kind='on' if on==1 else 'mut')]
# ---- stickers, s = width/360
def num(v,u,fs,s,c='#fff',ls=0): return f'<span style="font-family:{BC};font-weight:700;font-size:{fs*s:.1f}px;line-height:1;color:{c};white-space:nowrap">{v}<span style="font-size:{fs*s*.48:.1f}px;font-weight:600">{(" " if u else "")+u}</span></span>'
def lab(t,fs,s,c='#fff',ls=.1): return f'<span style="font-weight:600;font-size:{fs*s:.1f}px;letter-spacing:{ls}em;line-height:1.2;color:{c};white-space:nowrap">{t}</span>'
def col(x,gap=0,al='flex-start'): return f'<div style="display:flex;flex-direction:column;align-items:{al};gap:{gap:.1f}px">{"".join(x)}</div>'
def row(x,gap=0,al='flex-start'): return f'<div style="display:flex;align-items:{al};gap:{gap:.1f}px">{"".join(x)}</div>'
def st_big(s,v='10.02',u='km',t='RUN · MONDAY',fs=96): return col([num(v,u,fs,s),lab(t,14,s,ls=.18)],8*s,'center')
M=[('DISTANCE','10.02','km'),('TIME','46:56',''),('PACE','4:41','/km')]
def st_inline(s,m=M,fs=36): return row([col([lab(a,11,s),num(v,u,fs,s)],3*s) for a,v,u in m],22*s)
def st_stack(s,m=M,fs=38): return col([col([lab(a,11,s),num(v,u,fs,s)],1*s) for a,v,u in m],10*s)
def st_poster(s): return col([f'<div style="background:#FFB74D;padding:{7*s:.1f}px {12*s:.1f}px;display:flex;flex-direction:column;width:{130*s:.1f}px;box-sizing:border-box">{lab(a,10,s,"#0D0C0A")}{num(v,u,34,s,"#0D0C0A")}</div>' for a,v,u in M],5*s)
def st_ring(s): return f'<div style="width:{170*s:.1f}px;height:{170*s:.1f}px;border-radius:50%;box-sizing:border-box;border:{11*s:.1f}px solid #FF6659;background:rgba(13,12,10,.55);display:flex;flex-direction:column;align-items:center;justify-content:center">{num("152","",60,s)}{lab("AVG HR",12,s)}</div>'
def st_week(s): return col([num('10.02','km',28,s),f'<span style="font-family:{BC};font-weight:800;font-size:{78*s:.1f}px;line-height:1;color:#fff">MONDAY</span>'],2*s,'center')
def st_tc(s): return col([col([lab('TIME',11,s),num('46:56','',56,s)],0,'center'),col([lab('CALORIES',11,s),num('640','kcal',56,s)],0,'center')],10*s,'center')
def st_pills(s): return col([f'<div style="border:{max(1,2*s):.1f}px solid #fff;border-radius:99px;padding:{5*s:.1f}px {16*s:.1f}px">{num(v,u,32,s)}</div>' for a,v,u in M],7*s,'center')
def st_log(s): return f'<div style="background:#F7F1E8;padding:{14*s:.1f}px;width:{190*s:.1f}px;box-sizing:border-box;display:flex;flex-direction:column;gap:{7*s:.1f}px">'+lab('Morning Run',15,s,INK,0)+''.join(f'<div style="display:flex;justify-content:space-between;align-items:flex-end;border-bottom:1px dotted #6B6762">{lab(a,10,s,INK)}{num(v,u,24,s,INK)}</div>' for a,v,u in M)+'</div>'
RP='M38 12C62 2 88 14 92 34C95 50 112 56 110 78C108 100 84 98 72 112C58 128 34 122 24 104C14 88 22 72 14 54C6 34 18 20 38 12Z'
def route(w,c='#5CFF8F',glow=True): return f'<svg role="img" aria-label="Route" viewBox="0 0 120 130" width="{w:.0f}" height="{w*1.08:.0f}" style="display:block;overflow:visible"><path d="{RP}" fill="none" stroke="{c}" stroke-width="3" stroke-linejoin="round"'+(f' style="filter:drop-shadow(0 0 4px {c})"' if glow else '')+'/></svg>'
def art(img,w,stick='',top=14,ratio=16/9,r=None,wm=True,badge='',extra='',bw=False,left=None,scrim=0,pos='center',attr=''):
    h=round(w*ratio); s=w/360; r=14 if r is None else r
    pl=f'left:{left}%' if left is not None else 'left:0;right:0;display:flex;justify-content:center'
    return f'<div style="position:relative;width:{w}px;height:{h}px;flex:none;border-radius:{r}px;overflow:hidden;background:#333 url({url(img)}) {pos}/cover{attr}">'.replace('url(','url(') + (f'<div style="position:absolute;inset:0;background:rgba(13,12,10,{scrim})"></div>' if scrim else '')+(f'<div style="position:absolute;top:{top}%;{pl};filter:drop-shadow(0 {2*s:.1f}px {5*s:.1f}px rgba(0,0,0,.35))">{stick}</div>' if stick else '')+extra+(f'<div style="position:absolute;right:{12*s:.1f}px;bottom:{10*s:.1f}px;font-family:{BC};font-weight:800;font-style:italic;font-size:{max(16*s,0):.1f}px;line-height:1;color:#fff">run4share</div>' if wm else '')+badge+'</div>'
def pro(x='top:8px;right:8px;position:absolute;'): return f'<span style="{x}background:#F59A1F;color:{INK};font-size:11px;font-weight:700;letter-spacing:.06em;line-height:1;padding:5px 8px;border-radius:99px">PRO</span>'
def playb(): return f'<span style="position:absolute;top:8px;left:8px;width:24px;height:24px;border-radius:12px;background:rgba(13,12,10,.7);color:#fff;display:flex;align-items:center;justify-content:center">{ic("play",12)}</span>'
# ---- light parts
LOGO=f'<span style="font-family:{BC};font-weight:800;font-style:italic;font-size:26px;line-height:1;letter-spacing:-.3px;color:{INK}">run<span style="color:{BLUE}">4</span>share</span>'
def h2(t,right=''): return f'<div style="display:flex;align-items:center;justify-content:space-between;min-height:44px"><h2 style="margin:0;font-family:{BC};font-weight:600;font-size:22px;line-height:1.15">{t}</h2>{right}</div>'
def link(t,href=None):
    return f'<a href="{href}.dc.html" style="color:#005F96;font-weight:600;text-decoration:none;min-height:44px;display:flex;align-items:center;white-space:nowrap">{t}</a>' if href else f'<button type="button" style="{BTN}color:#005F96;font-weight:600;min-height:44px;white-space:nowrap">{t}</button>'
def chips(items,on=0): return '<div style="display:flex;gap:8px;flex:none">'+''.join(f'<button type="button" style="{BTN}height:44px;padding:0 11px;border-radius:12px;border:1px solid {INK if i==on else LINE};background:{INK if i==on else "#fff"};color:{"#fff" if i==on else MUT};font-weight:600;font-size:14px;display:flex;align-items:center;gap:7px;white-space:nowrap">{ic(k,18,BLUE) if k else ""}{t}</button>' for i,(k,t) in enumerate(items))+'</div>'
def act(icon,name,sub,ms,href=None,sel=False,compact=False):
    mets=''.join(f'<div style="flex:1;display:flex;flex-direction:column;gap:2px">{lab(a,11,1,MUT)}<span style="font-family:{BC};font-weight:700;font-size:26px;line-height:1">{v}<span style="font-size:16px;font-weight:600;color:{MUT}"> {u}</span></span></div>' for a,v,u in ms)
    bd=f'2px solid {BLUE}' if sel else f'1px solid {LINE}'
    pd='11px 13px' if sel else '12px 14px'
    t,at=('a',f'href="{href}.dc.html"') if href else ('div','')
    cur=' aria-current="true"' if sel else ''
    return f'<{t} {at}{cur} style="text-decoration:none;color:{INK};flex:none;display:flex;flex-direction:column;gap:10px;background:{"#F3F9FD" if sel else "#fff"};border:{bd};border-radius:16px;padding:{pd}"><div style="display:flex;align-items:center;gap:12px"><span style="width:40px;height:40px;border-radius:10px;background:{P95};color:{P30};display:flex;align-items:center;justify-content:center;flex:none">{ic(icon,22)}</span><div style="flex:1;min-width:0"><div style="font-weight:600;font-size:17px;line-height:1.25">{name}</div><div style="font-size:13px;color:{MUT}">{sub}</div></div>{ic("vdots",20,MUT)}</div><div style="display:flex;gap:8px">{mets}</div></{t}>'
A=[('run','Morning Run','Strava · Mon 14 Dec · 07:00',M),
('bike','Coast Ride','Strava · Sun 13 Dec · 08:20',[('DISTANCE','64.3','km'),('TIME','2:16:05',''),('SPEED','28.3','km/h')]),
('gym','Strength','Apple Health · Sat 12 Dec · 18:05',[('TIME','52:14',''),('CALORIES','743','kcal'),('AVG HR','118','')]),
('hike','Summit Hike','Strava · Sun 6 Dec · 09:12',[('DISTANCE','14.6','km'),('TIME','4:32:10',''),('CLIMB','1,240','m')]),
('walk','Evening Walk','Apple Health · Fri 4 Dec · 17:40',[('DISTANCE','8.40','km'),('TIME','1:40:48',''),('PACE','12:00','/km')])]
def pbtn(t,icon='',href=None,kind='p',w='100%',dark=False):
    st=f'background:{BLUE};color:#fff;' if kind=='p' else (f'background:#fff;color:{INK};box-shadow:inset 0 0 0 1px #C9C4BD;' if not dark else 'background:#3D3A36;color:#fff;')
    tg,at=('a',f'href="{href}.dc.html"') if href else ('button','type="button"')
    return f'<{tg} {at} style="{BTN}{st}width:{w};min-height:52px;border-radius:14px;font-weight:600;font-size:16px;display:flex;align-items:center;justify-content:center;gap:10px;box-sizing:border-box">{ic(icon,20) if icon else ""}{t}</{tg}>'
def pane(w,body,pad='20px',bg='',gap=0,x=''): return f'<section style="width:{w}px;flex:none;height:100%;box-sizing:border-box;padding:{pad};display:flex;flex-direction:column;gap:{gap}px;overflow:hidden;{("background:"+bg+";") if bg else ""}{x}">{body}</section>'
def card(thumb,t,sub='',href=None):
    tg,at=('a',f'href="{href}.dc.html"') if href else ('div','')
    return f'<{tg} {at} style="text-decoration:none;color:{INK};display:flex;flex-direction:column;gap:6px;flex:none">{thumb}<div><div style="font-weight:600;font-size:15px;line-height:1.25">{t}</div>'+(f'<div style="font-size:13px;color:{MUT}">{sub}</div>' if sub else '')+f'</div></{tg}>'
def mapart(w,h):
    s=min(w/172,h/196)
    bars=''.join(f'<div style="flex:1;height:{x*s:.0f}px;background:{BLUE};border-top:2px solid {P30}"></div>' for x in [34,34,22,25,37,31,20,30,37,27])
    return f'<div style="position:relative;width:{w}px;height:{h}px;border-radius:14px;overflow:hidden;background:#DDEFF9;flex:none"><div style="position:absolute;left:{12*s:.0f}px;top:{12*s:.0f}px;font-family:{BC};font-weight:800;font-style:italic;font-size:{17*s:.0f}px;line-height:1;color:{P30}">MORNING RUN</div><div style="position:absolute;left:{12*s:.0f}px;right:{12*s:.0f}px;top:{40*s:.0f}px;display:flex;align-items:flex-end;gap:3px;height:{38*s:.0f}px">{bars}</div><div style="position:absolute;left:{12*s:.0f}px;bottom:{14*s:.0f}px">{col([num(v,u,18,s,P30) for a,v,u in M],6*s)}</div><div style="position:absolute;right:{14*s:.0f}px;bottom:{16*s:.0f}px">{route(74*s,BLUE,False)}</div></div>'
def crop(img,w,h,stick,top=16,extra=''): # fixed-height picture
    return f'<div style="position:relative;width:{w}px;height:{h}px;border-radius:14px;overflow:hidden;background:#333 url({url(img)}) center/cover;flex:none"><div style="position:absolute;left:0;right:0;top:{top}%;display:flex;justify-content:center;filter:drop-shadow(0 1px 3px rgba(0,0,0,.35))">{stick}</div>{extra}</div>'
def picks(): return f'<div style="position:absolute;left:10px;bottom:10px;display:flex;gap:6px">'+''.join(f'<span style="width:32px;height:32px;border-radius:16px;background:#fff;color:{P30};display:flex;align-items:center;justify-content:center">{ic(k,18)}</span>' for k in('image','video'))+'</div>'
# template thumbs
def T(n,w):
    s=w/360
    d={'solo':('solo-sunrise',st_big(s),12,playb()),'half':('sunrise-half',st_big(s),12,''),'story':('story-hero',st_big(s),9,''),'left':('left-stack',st_stack(s),20,''),'dog':('good-dog',st_big(s,fs=80),8,''),'coast':('coast-walk',st_big(s,'8.40','km','WALK · FRIDAY'),10,''),'summit':('summit-day',st_big(s,'14.6','km','HIKE · SUNDAY'),10,pro()),'race':('race-day',st_inline(s,fs=34),17 if w<150 else 12,pro()),'gym':('gym-hour',st_big(s,'52:14','','STRENGTH'),8,''),'beach':('sunset-beach',st_big(s,'8.40','km','WALK · FRIDAY'),10,pro()),'autumn':('autumn-trail',st_inline(s,fs=34),17 if w<150 else 12,pro()),'climb':('mountain-climb',st_inline(s,[('DISTANCE','64.3','km'),('TIME','2:16:05',''),('CLIMB','980','m')],30),8,pro())}[n]
    return art(d[0],w,d[1],d[2],badge=d[3],wm=w>150,left=12 if n=='left' else None)
# ---- editor canvas
def editor_art(w,sel=True,depth=False,ratio=16/9):
    s=w/360
    st=st_big(s)
    if sel:
        def hd(i,p,l): return f'<button type="button" aria-label="{l}" style="{BTN}position:absolute;{p};width:44px;height:44px;display:flex;align-items:center;justify-content:center"><span style="width:32px;height:32px;border-radius:16px;background:#fff;color:{INK};display:flex;align-items:center;justify-content:center;box-shadow:0 2px 6px rgba(0,0,0,.3)">{ic(i,18)}</span></button>'
        st=f'<div style="position:relative;padding:{14*s:.0f}px {18*s:.0f}px;border:2px dashed #fff">{st}'+hd('A','left:-23px;top:-23px','Text colour')+hd('trash','right:-23px;top:-23px','Remove')+hd('contrast','left:-23px;bottom:-23px','Surface')+hd('resize','right:-23px;bottom:-23px','Resize')+'</div>'
    ex=f'<div style="position:absolute;left:0;right:0;top:50%;display:flex;justify-content:center">{route(150*s)}</div>'
    return art('sunrise-half',w,st,10,ratio,r=12,extra=ex)
TOOLS=[('layers','Theme'),('sticker','Stickers'),('chart','Your data'),('image','Photo'),('depth','Depth'),('motion','Motion')]
def ed_rail(share,back,on=0,closed=False,toolhref=None):
    top=[rbtn('back','Back',back,dark=True,show=False,h=44),rbtn('share','Share',share,dark=True,kind='primary'),rbtn('undo','Undo',dark=True,show=False,h=44),rbtn('redo','Redo',dark=True,show=False,h=44,kind='mut')]
    bot=[rbtn(i,t,toolhref if k==0 else None,dark=True,kind='on' if k==on else '',h=50) for k,(i,t) in enumerate(TOOLS)]
    r=rail(top,bot,True,closed)
    return r.replace('gap:6px">','gap:3px">')
def st_bib(s): return f'<div style="background:#fff;width:{190*s:.1f}px;padding:{12*s:.1f}px;box-sizing:border-box;border-radius:{6*s:.1f}px;display:flex;flex-direction:column;align-items:center;gap:{3*s:.1f}px"><div style="display:flex;justify-content:space-between;width:100%">'+f'<span style="width:{9*s:.1f}px;height:{9*s:.1f}px;border-radius:50%;background:{INK}"></span>'*2+f'</div>{lab("MORNING RUN",12,s,INK)}{num("10.02","",78,s,INK)}{lab("46:56 · 4:41 /km",13,s,INK,0)}</div>'
def st_tick(s): return f'<div style="border:{max(1.2,3*s):.1f}px solid #fff;border-radius:{14*s:.1f}px;padding:{12*s:.1f}px {20*s:.1f}px;display:flex;flex-direction:column;align-items:center;gap:{4*s:.1f}px">{ic("run",round(34*s),"#fff")}{lab("MONDAY",15,s)}{num("14","",80,s)}</div>'
TH=[('Inline Top',st_inline,.30,44),('Vertical Stack',st_stack,.30,14),('Big Distance',st_big,.30,30),('Poster',st_poster,.30,10),('Heart Ring',st_ring,.42,18),('Weekday',st_week,.32,34),('Time &amp; Calories',st_tc,.38,16),('Pills',st_pills,.36,16),('Logbook',st_log,.42,16),('Receipt',st_log,.42,16),('Race Bib',st_bib,.42,18),('Day Ticket',st_tick,.42,16)]
def theme_tile(i,w,on=False):
    n,f,s,top=TH[i]; s=s*w/112
    return f'<button type="button" aria-pressed="{"true" if on else "false"}" style="{BTN}width:{w}px;display:flex;flex-direction:column;gap:7px;align-items:center;flex:none"><span style="display:block;position:relative;width:{w}px;height:{w}px;box-sizing:border-box;border-radius:14px;overflow:hidden;background:#333 url({url("sunrise-half")}) center 30%/cover;box-shadow:{"0 0 0 3px #5FACDB" if on else "none"}"><span style="position:absolute;left:0;right:0;top:{top}%;display:flex;justify-content:center;text-align:left">{f(s)}</span>{pro("position:absolute;top:6px;right:6px;") if i>=8 else ""}</span><span style="font-size:13px;font-weight:{600 if on else 500};color:{"#fff" if on else DMUT};white-space:nowrap">{n}</span></button>'
def theme_head(x=''): return f'<div style="display:flex;align-items:center;justify-content:space-between;min-height:44px;flex:none"><h2 style="margin:0;font-family:{BC};font-weight:600;font-size:22px">Theme</h2>{x}</div>'
def more(t): return f'<span style="font-size:13px;color:{DMUT}">{t}</span>'
def toolbar(on=-1,w=None): return '<div style="display:flex;justify-content:space-between;flex:none">'+''.join(f'<button type="button" style="{BTN}flex:1;min-height:72px;color:#fff;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px"><span style="width:44px;height:44px;border-radius:12px;background:{BLUE if k==on else TILE};display:flex;align-items:center;justify-content:center">{ic(i,22)}</span><span style="font-size:12px;font-weight:600;line-height:1.2">{t}</span></button>' for k,(i,t) in enumerate(TOOLS))+'</div>'
def switch(on=False): return f'<span style="width:50px;height:30px;border-radius:15px;background:{BLUE if on else "#6B6762"};display:flex;align-items:center;padding:3px;box-sizing:border-box;justify-content:{"flex-end" if on else "flex-start"}"><span style="width:24px;height:24px;border-radius:12px;background:#fff"></span></span>'
def share_opts(): return f'<div style="border-radius:16px;background:{PAN};flex:none"><button type="button" role="switch" aria-checked="false" style="{BTN}width:100%;box-sizing:border-box;padding:14px 16px;display:flex;align-items:center;gap:12px;text-align:left"><span style="flex:1"><span style="display:block;font-weight:600">Sticker only</span><span style="display:block;font-size:13px;color:{DMUT}">Transparent background, no photo</span></span>{switch()}</button><div style="height:1px;background:{TILE}"></div><button type="button" style="{BTN}width:100%;box-sizing:border-box;padding:14px 16px;display:flex;align-items:center;gap:12px;text-align:left"><span style="flex:1"><span style="display:block;font-weight:600">Remove watermark</span><span style="display:block;font-size:13px;color:{DMUT}">Included in Pro</span></span>{pro("")}{ic("right",20,DMUT)}</button></div>'
def spacer(n=None): return '<div style="flex:1"></div>' if n is None else f'<div style="height:{n}px;flex:none"></div>'
def seg(items,on): return f'<div style="display:flex;background:{DBG};border-radius:12px;padding:4px;gap:4px;flex:none">'+''.join(f'<button type="button" aria-pressed="{"true" if i==on else "false"}" style="{BTN}flex:1;height:44px;border-radius:9px;font-weight:600;font-size:14px;background:{TILE if i==on else "none"};color:{"#fff" if i==on else DMUT};display:flex;align-items:center;justify-content:center;gap:8px">{t}</button>' for i,t in enumerate(items))+'</div>'
F={}
def add(n,w,h,t,body,dark=False): F[n]=(w,h,t,body,dark)
# ================= OPEN WIDE 951x669 : 475 | 400 | 76
WT=lambda on:tabs(on,'Main','Open-Create','Open-Creations')
left=f'<div style="display:flex;align-items:center;justify-content:space-between;min-height:44px">{LOGO}<span style="font-size:13px;color:{MUT}">Synced 2 min ago</span></div>'+h2('Your activities',link('Add by hand'))+chips([('','All'),('run','Run'),('bike','Ride'),('hike','Hike'),('gym','Workout')])+spacer(12)+col([],0)+'<div style="display:flex;flex-direction:column;gap:10px;flex:none">'+''.join(act(*a,sel=i==0) for i,a in enumerate(A[:4]))+'</div>'
right=f'<div style="min-height:44px;display:flex;flex-direction:column;justify-content:center"><h1 style="margin:0;font-family:{BC};font-weight:700;font-size:30px;line-height:1.1">Morning Run</h1><div style="font-size:13px;color:{MUT}">10.02 km · 46:56 · Mon 14 Dec</div></div>'+spacer(6)+h2('Make your own')+'<div style="display:flex;gap:16px;flex:none">'+card(mapart(172,196),'Map video','Your route draws itself','Open-Map-video')+card(crop('race-day',172,196,num('10.02','km',96,172/360),9,picks()),'Your photo or video','Put your stats on it','Open-Editor')+'</div>'+spacer(8)+h2('Start from a template',link('See all','Open-Templates'))+'<div style="display:flex;gap:12px;flex:none">'+''.join(card(T(k,112),n,'',h) for k,n,h in [('solo','Solo Sunrise','Open-Templates'),('dog','Good Dog','Open-Templates'),('race','Race Day','Open-Templates')])+'</div>'
PL='24px 20px 0 28px'
add('Main',951,669,'Home, open',pane(475,left,PL)+pane(400,right,'24px 20px 0 20px','#fff',x=f'border-left:1px solid {LINE};')+rail([rbtn('gear','Settings','Open-Settings')],WT(0)))
# templates
tl=h2('Templates',f'<div style="display:flex;border-radius:22px;border:1px solid #C9C4BD;overflow:hidden">'+''.join(f'<button type="button" style="{BTN}height:44px;padding:0 16px;display:flex;align-items:center;gap:7px;font-weight:600;font-size:14px;background:{INK if o else "#fff"};color:{"#fff" if o else INK}">{ic(i,16)}{t}</button>' for i,t,o in [('video','Moving',0),('image','Still',1)])+'</div>')+spacer(10)+chips([('','All'),('run','Run'),('bike','Ride'),('hike','Hike'),('walk','Walk')])+spacer(12)+'<div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px 14px;flex:none">'
W3=133
for k,n in [('half','Sunrise Half'),('dog','Good Dog'),('story','Story Hero'),('left','Left Stack'),('race','Race Day'),('autumn','Autumn Trail')]:
    th=T(k,W3)
    if k=='half': th=f'<div style="border-radius:14px;box-shadow:0 0 0 3px {BLUE}">{th}</div>'
    tl+=card(th,n)
tl+='</div>'
tr=f'<div style="display:flex;justify-content:center;flex:none"><div style="border-radius:14px;box-shadow:0 10px 28px rgba(13,12,10,.18)">{T("half",238)}</div></div>'+spacer(14)+f'<h1 style="margin:0;font-family:{BC};font-weight:700;font-size:28px;line-height:1.1;text-align:center">Sunrise Half</h1><div style="font-size:13px;color:{MUT};text-align:center">Morning Run · 9:16 · shows distance</div>'+spacer()+'<div style="display:flex;align-items:center;gap:10px;justify-content:center;flex:none">'+''.join(f'<button type="button" aria-label="Picture {i+1}" style="{BTN}width:44px;height:56px;border-radius:10px;background:url({url(p)}) center/cover;box-shadow:{"0 0 0 3px "+BLUE if i==0 else "none"}"></button>' for i,p in enumerate(['sunrise-half','solo-sunrise','story-hero','left-stack']))+'</div>'+spacer()+pbtn('Use this template','', 'Open-Editor')
add('Open-Templates',951,669,'Templates, open',pane(475,tl,PL)+pane(400,tr,'24px 20px 26px 20px','#fff',x=f'border-left:1px solid {LINE};')+rail([rbtn('back','Back','Main')],WT(0)))
# editor
add('Open-Editor',951,669,'Editor, open',pane(475,editor_art(346),'27px 0 0 0',x='align-items:center;')+pane(400,theme_head(more('14 themes'))+spacer(8)+'<div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:16px 12px;flex:none">'+''.join(theme_tile(i,112,i==2) for i in range(12))+'</div>','20px 20px 0 20px',PAN)+ed_rail('Open-Share','Main'),True)
# editor redesign: picture left, every control right
def ed_left(w):
    s=w/360
    def hd(i,p,l): return f'<button type="button" aria-label="{l}" style="{BTN}position:absolute;{p};width:44px;height:44px;display:flex;align-items:center;justify-content:center"><span style="width:32px;height:32px;border-radius:16px;background:#fff;color:{INK};display:flex;align-items:center;justify-content:center;box-shadow:0 2px 6px rgba(0,0,0,.3)">{ic(i,18)}</span></button>'
    st=f'<div style="position:relative;padding:{14*s:.0f}px {18*s:.0f}px;border:2px dashed #fff">{st_big(s)}{hd("resize","right:-23px;bottom:-23px","Resize and rotate")}</div>'
    return art('sunrise-half',w,st,10,r=12,extra=f'<div style="position:absolute;left:0;right:0;top:50%;display:flex;justify-content:center">{route(150*s)}</div>')
def sw(n,c,on): return f'<button type="button" aria-label="{n}" aria-pressed="{"true" if on else "false"}" style="{BTN}width:44px;height:44px;border-radius:22px;background:{c};box-shadow:{"0 0 0 3px #262421,0 0 0 6px #5FACDB" if on else "inset 0 0 0 1px #6B6762"}"></button>'
def act3(i,t,c='#fff'): return f'<button type="button" style="{BTN}flex:1;height:48px;border-radius:12px;background:{TILE};color:{c};font-weight:600;font-size:14px;display:flex;align-items:center;justify-content:center;gap:8px">{ic(i,18)}{t}</button>'
slider=f'<div style="display:flex;align-items:center;gap:12px;flex:none;min-height:44px"><span style="width:84px;font-size:14px;font-weight:600">Background</span><div style="position:relative;flex:1;height:28px;border-radius:14px;background:linear-gradient(90deg,#fff,rgba(255,255,255,0) 50%,#000),{TILE};box-shadow:inset 0 0 0 1px #6B6762"><span style="position:absolute;left:50%;top:-4px;margin-left:-18px;width:36px;height:36px;border-radius:18px;background:#fff;box-shadow:0 2px 6px rgba(0,0,0,.45)"></span></div></div>'
edp=theme_head(more('14 themes'))+spacer(4)+'<div style="height:346px;margin:0 -20px;padding:4px 20px 0;overflow:hidden;flex:none"><div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px 12px">'+''.join(theme_tile(i,112,i==2) for i in range(9))+'</div></div>'+f'<div style="height:1px;background:{TILE};margin:6px -20px 8px;flex:none"></div>'+f'<div style="display:flex;align-items:center;justify-content:space-between;min-height:40px;flex:none"><h2 style="margin:0;font-family:{BC};font-weight:600;font-size:22px">Selected sticker</h2>{more("Big Distance")}</div>'+spacer(6)+'<div style="display:flex;justify-content:space-between;align-items:center;flex:none;padding:0 4px">'+''.join(sw(n,c,i==0) for i,(n,c) in enumerate([('White','#fff'),('Black','#0D0C0A'),('Amber','#FFB74D'),('Red','#FF6659'),('Blue','#5FACDB'),('Green','#4CC77A')]))+'</div>'+spacer(8)+slider+spacer(10)+'<div style="display:flex;gap:10px;flex:none">'+act3('contrast','Surface')+act3('layers','Layer')+act3('trash','Remove','#FFB4AB')+'</div>'
add('Open-Editor',951,669,'Editor, open',pane(475,ed_left(346),'27px 0 0 0',x='align-items:center;')+pane(400,edp,'20px 20px 0 20px',PAN)+ed_rail('Open-Share','Open-Create'),True)
# create, whole screen
def photo(n,w,h,inner='',lb=''): return f'<button type="button" aria-label="{lb}" style="{BTN}position:relative;width:{w}px;height:{h}px;border-radius:12px;overflow:hidden;background:#333 url({url(n)}) center 60%/cover;flex:none">{inner}</button>'
def stat(a,v,u): return f'<div style="flex:1;display:flex;flex-direction:column;gap:2px">{lab(a,11,1,MUT)}<span style="font-family:{BC};font-weight:700;font-size:24px;line-height:1">{v}<span style="font-size:14px;font-weight:600;color:{MUT}"> {u}</span></span></div>'
wk=f'<div style="background:#fff;border:1px solid {LINE};border-radius:16px;padding:8px 14px 12px;display:flex;flex-direction:column;gap:6px;flex:none"><div style="display:flex;align-items:center;gap:12px"><span style="width:40px;height:40px;border-radius:10px;background:{P95};color:{P30};display:flex;align-items:center;justify-content:center">{ic("run",22)}</span><div style="flex:1"><div style="font-weight:600;font-size:17px;line-height:1.25">Morning Run</div><div style="font-size:13px;color:{MUT}">Strava · Mon 14 Dec · 07:00</div></div>{link("Change","Main")}</div><div style="display:flex;gap:8px">{stat("DISTANCE","10.02","km")}{stat("TIME","46:56","")}{stat("PACE","4:41","/km")}{stat("AVG HR","152","")}</div></div>'
CL=f'<h1 style="margin:0;font-family:{BC};font-weight:700;font-size:30px;line-height:40px;flex:none">Create</h1>'+spacer(4)+wk+spacer(6)+h2('Make your own')+'<div style="display:flex;gap:15px;flex:none">'+card(mapart(206,190),'Map video','Your route draws itself','Open-Map-video')+card(crop('race-day',206,190,num('10.02','km',96,206/360),8,picks()),'Your photo or video','Put your stats on it','Open-Editor')+'</div>'+spacer(6)+h2('From this workout')+'<div style="display:flex;gap:12px;flex:none;margin-right:-20px;overflow:hidden">'+f'<button type="button" aria-label="Route on a background" style="{BTN}width:98px;height:112px;border-radius:12px;background:#0B2E45;display:flex;align-items:center;justify-content:center;flex:none">{route(66)}</button>'+photo('left-stack',98,112,lb='Strava photo 1')+photo('autumn-trail',98,112,lb='Strava photo 2')+photo('story-hero',98,112,lb='Strava photo 3')+photo('summit-day',98,112,lb='Strava photo 4')+'</div>'
CR=h2('Start from a template',link('See all','Open-Templates'))+spacer(2)+seg(['Moving','Still'],1).replace(f'background:{DBG};border-radius:12px','background:'+SAND+';border-radius:12px').replace(f'background:{TILE};color:#fff',f'background:{INK};color:#fff').replace(f'color:{DMUT}',f'color:{MUT}')+spacer(14)+'<div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px 12px;flex:none">'+''.join(card(T(k,112),n,'','Open-Templates') for k,n in [('half','Sunrise Half'),('dog','Good Dog'),('story','Story Hero'),('left','Left Stack'),('race','Race Day'),('autumn','Autumn Trail'),('solo','Solo Sunrise'),('beach','Sunset Beach'),('coast','Coast Walk')])+'</div>'
CR=CR.replace(playb(),'').replace('8.40','10.02').replace('WALK · FRIDAY','RUN · MONDAY')
add('Open-Create',951,669,'Create, open',pane(475,CL,PL)+pane(400,CR,'20px 20px 0 20px','#fff',x=f'border-left:1px solid {LINE};')+rail([rbtn('x','Close','Main')],WT(-1)))
# share
add('Open-Share',951,669,'Share, open',pane(475,editor_art(346,False),'27px 0 0 0',x='align-items:center;')+pane(400,f'<h1 style="margin:0;font-family:{BC};font-weight:700;font-size:34px;line-height:1.1">Share</h1><div style="font-size:13px;color:{DMUT}">Morning Run · 9:16 · Also kept in My Creations</div>'+spacer(22)+share_opts()+spacer()+'<div style="display:flex;flex-direction:column;gap:10px;flex:none">'+pbtn('Save to Photos','download')+pbtn('Instagram Stories','story',kind='s',dark=True)+pbtn('More','dots',kind='s',dark=True)+'</div>','28px 20px 28px 20px')+rail([rbtn('back','Back','Open-Editor',dark=True)],[rbtn('check','Done','Main',dark=True)],True),True)
# creations
def creat(w,tall=True):
    Q=w/360
    I=[('sunrise-half',st_big(Q),16/9,12,'Morning Run','Today'),('left-stack',st_inline(Q,[('DISTANCE','8.00','km'),('TIME','36:10',''),('PACE','4:31','/km')]),5/4,12,'Intervals','10 Dec'),('sunset-beach',st_big(Q,'8.40','km','WALK · FRIDAY',84),1,12,'Evening Walk','4 Dec'),('race-day',st_inline(Q,[('DISTANCE','10.00','km'),('TIME','43:58',''),('PACE','4:24','/km')]),16/9,10,'City 10K','29 Nov'),('summit-day',st_inline(Q,[('DISTANCE','14.6','km'),('TIME','4:32:10',''),('CLIMB','1,240','m')],32),5/4,10,'Summit Hike','6 Dec'),('good-dog',st_big(Q,'6.20','km','RUN · SUNDAY',84),16/9,8,'Dog Run','22 Nov'),('solo-sunrise',st_big(Q,'64.3','km','RIDE · SUNDAY'),16/9,10,'Coast Ride','15 Nov')]
    return [f'<div style="display:flex;flex-direction:column;gap:5px;flex:none"><div style="border-radius:14px;{("box-shadow:0 0 0 3px "+BLUE+";") if i==0 and tall else ""}">{art(im,w,f,t,ra)}</div><div style="font-size:13px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis"><b style="font-weight:600">{n}</b> <span style="color:{MUT}">· {d}</span></div></div>' for i,(im,f,ra,t,n,d) in enumerate(I)]
def cols(tiles,idx,gap=14): return f'<div style="display:flex;gap:{gap}px;flex:none;align-items:flex-start">'+''.join('<div style="display:flex;flex-direction:column;gap:14px">'+''.join(tiles[i] for i in c)+'</div>' for c in idx)+'</div>'
cnt=f'<span style="font-size:13px;color:{MUT}">7 creations</span>'
cl=f'<div style="display:flex;align-items:center;min-height:44px">{LOGO}</div>'+h2('My Creations',cnt)+spacer(6)+cols(creat(133),[[0,3],[1,4,5],[2,6]])
cr=f'<div style="display:flex;justify-content:center;flex:none"><div style="border-radius:14px;box-shadow:0 10px 28px rgba(13,12,10,.18)">{art("sunrise-half",262,st_big(262/360),10)}</div></div>'+spacer()+f'<div style="display:flex;align-items:center;justify-content:space-between"><div><h1 style="margin:0;font-size:17px;font-weight:600;line-height:1.25">Morning Run</h1><div style="font-size:13px;color:{MUT}">Today · 9:16</div></div><button type="button" aria-label="Delete" style="{BTN}width:44px;height:44px;color:#B50000">{ic("trash",22)}</button></div>'+spacer()+'<div style="display:flex;gap:12px;flex:none">'+pbtn('Share again','share','Open-Share',w='0;flex:1 1 0')+pbtn('Edit','', 'Open-Editor','s',w='0;flex:1 1 0')+'</div>'
add('Open-Creations',951,669,'My Creations, open',pane(475,cl,PL)+pane(400,cr,'24px 20px 26px 20px','#fff',x=f'border-left:1px solid {LINE};')+rail([rbtn('gear','Settings','Open-Settings')],WT(1)))
# map video
def mapbig(w):
    h=round(w*16/9); s=w/360
    sp=[('1','4:32',.80),('2','4:32',.80),('3','4:53',.62),('4','4:48',.66),('5','4:28',.84),('6','4:38',.74)]
    bars=''.join(f'<div style="flex:1;height:{int(96*s*x)}px;background:{BLUE};border-top:3px solid #5FACDB;display:flex;justify-content:center;padding-top:8px;box-sizing:border-box"><span style="writing-mode:vertical-rl;transform:rotate(180deg);height:max-content;font-family:{BC};font-weight:700;font-size:{17*s:.0f}px;line-height:1;color:#fff">{t}</span></div>' for n,t,x in sp)+''.join('<div style="flex:1;height:3px;background:#2B5C7A"></div>' for _ in range(4))
    d=f'<svg role="img" aria-label="Route being drawn" viewBox="0 0 120 130" width="{230*s:.0f}" height="{248*s:.0f}" style="display:block;overflow:visible"><path d="{RP}" fill="none" stroke="#2B5C7A" stroke-width="3"/><path d="{RP}" fill="none" stroke="#fff" stroke-width="3.4" pathLength="100" stroke-dasharray="58 100" stroke-linecap="round"/></svg>'
    return f'<div style="position:relative;width:{w}px;height:{h}px;border-radius:12px;overflow:hidden;background:#0B2E45;flex:none;color:#fff"><div style="position:absolute;left:{24*s:.0f}px;top:{26*s:.0f}px;font-family:{BC};font-weight:800;font-style:italic;font-size:{38*s:.0f}px;line-height:1">MORNING RUN</div><div style="position:absolute;left:{24*s:.0f}px;top:{70*s:.0f}px">{lab("DEC 14, 2026",12,s)}</div><div style="position:absolute;left:{24*s:.0f}px;right:{24*s:.0f}px;top:{104*s:.0f}px;height:{90*s:.0f}px;display:flex;align-items:flex-end;gap:4px">{bars}</div><div style="position:absolute;left:0;right:0;top:{226*s:.0f}px;display:flex;justify-content:center">{d}</div><div style="position:absolute;left:{24*s:.0f}px;bottom:{50*s:.0f}px">{st_inline(s,[("DISTANCE","5.81","km"),("TIME","27:12",""),("PACE","4:41","/km")],36)}</div><div style="position:absolute;right:{14*s:.0f}px;bottom:{14*s:.0f}px;font-family:{BC};font-weight:800;font-style:italic;font-size:{17*s:.0f}px;line-height:1">run4share</div></div>'
def dl(t): return f'<div style="font-weight:600;font-size:14px;margin:18px 0 8px;flex:none">{t}</div>'
mp=f'<h1 style="margin:0;font-family:{BC};font-weight:700;font-size:28px;line-height:1.1">Map video</h1>'+dl('Map')+seg(['Side map','Big map'],0)+dl('Background')+'<div style="display:flex;gap:10px;flex:none">'+''.join(f'<button type="button" aria-label="{n}" style="{BTN}width:52px;height:52px;border-radius:14px;background:{c};box-shadow:{"0 0 0 3px #262421,0 0 0 6px #5FACDB" if i==0 else "inset 0 0 0 1px #6B6762"}"></button>' for i,(n,c) in enumerate([('Navy','#0B2E45'),('Sky','#DDEFF9'),('Sand','#F7F1E8'),('Black','#0D0C0A'),('Red','#8E2B1D')]))+f'<button type="button" aria-label="Your photo" style="{BTN}width:52px;height:52px;border-radius:14px;background:{TILE}">{ic("image",22)}</button></div>'+dl('Length')+seg(['6 s','10 s','15 s'],1)+spacer(18)+f'<button type="button" role="switch" aria-checked="true" style="{BTN}text-align:left;display:flex;align-items:center;gap:12px;flex:none;min-height:56px"><span style="flex:1"><span style="display:block;font-weight:600">Hide start and end</span><span style="display:block;font-size:13px;color:{DMUT}">Keeps your home off the map</span></span>{switch(True)}</button>'+spacer()+pbtn('Next','', 'Open-Share')
add('Open-Map-video',951,669,'Map video, open',pane(475,mapbig(346),'27px 0 0 0',x='align-items:center;')+pane(400,mp,'28px 20px 26px 20px',PAN)+rail([rbtn('back','Back','Main',dark=True)],[rbtn('play','Play again',dark=True)],True),True)
# settings
def grp(t,rows):
    o=f'<div style="display:flex;flex-direction:column;gap:8px;flex:none"><div style="font-size:11px;font-weight:600;letter-spacing:.1em;color:{MUT}">{t}</div><div style="background:#fff;border:1px solid {LINE};border-radius:16px">'
    for i,(k,n,sub,r) in enumerate(rows): o+=(f'<div style="height:1px;background:{LINE}"></div>' if i else '')+f'<div style="display:flex;align-items:center;gap:12px;padding:0 14px;min-height:58px"><span style="width:36px;height:36px;border-radius:10px;background:{SAND};display:flex;align-items:center;justify-content:center;flex:none">{ic(k,19)}</span><div style="flex:1;min-width:0"><div style="font-weight:600">{n}</div>'+(f'<div style="font-size:13px;line-height:1.25;color:{MUT}">{sub}</div>' if sub else '')+f'</div>{r}</div>'
    return o+'</div></div>'
def pl(t,k=0): return f'<button type="button" style="{BTN}height:44px;padding:0 14px;border-radius:22px;font-weight:600;font-size:14px;background:{BLUE if k else P95};color:{"#fff" if k else P30}">{t}</button>'
ch=ic('right',20,MUT)
unit=f'<div style="display:flex;background:{SAND};border-radius:11px;padding:3px"><button type="button" style="{BTN}min-width:44px;height:40px;background:#fff;border-radius:9px;font-weight:600;font-size:14px">km</button><button type="button" style="{BTN}min-width:44px;height:40px;color:{MUT};font-weight:600;font-size:14px">mi</button></div>'
sl=f'<h1 style="margin:0;font-family:{BC};font-weight:700;font-size:34px;line-height:1.1">Settings</h1>'+grp('WORKOUT SOURCES',[('link','Strava','Connected',pl('Disconnect')),('pulse','Apple Health','Not connected',pl('Connect'))])+grp('PURCHASE',[('star','run4share Pro','Pay once, no subscription',pl('Unlock',1)),('refresh','Restore purchase','',ch)])+grp('PRIVACY',[('shield','Route privacy','Hide start and end: Medium',ch)])
sr=grp('PREFERENCES',[('ruler','Units','',unit),('globe','Language','English',ch),('bell','Workout reminders','When a new workout is ready',switch())])+grp('HELP',[('mail','Contact us','',ch),('intro','Show introduction again','',ch)])+grp('ABOUT',[('star','Rate run4share','',ch),('invite','Invite a friend','',ch)])
add('Open-Settings',951,669,'Settings, open',pane(475,sl,'28px 20px 0 28px',gap=20)+pane(400,sr,'28px 20px 0 20px',gap=20)+rail([rbtn('back','Back','Main')],WT(-1)))
# ================= CLOSED 466x678 : 390 | 76
CT=lambda on:tabs(on,'Closed-Home','Closed-Create','Closed-Creations')
def car():
    def c(k,w,op): return f'<div style="position:relative;flex:none;border-radius:14px;overflow:hidden">{T(k,w)}'+(f'<div style="position:absolute;inset:0;background:rgba(254,250,246,{op})"></div>' if op else '')+'</div>'
    return f'<div style="height:214px;margin:0 -16px;display:flex;align-items:center;justify-content:center;gap:12px;overflow:hidden;flex:none">{c("coast",98,.25)}{c("dog",120,0)}{c("half",98,.25)}</div>'
ch_=f'<div style="display:flex;align-items:center;min-height:44px">{LOGO}</div>'+h2('Make posts like these',link('See all'))+car()+f'<div style="text-align:center;padding-top:6px;flex:none"><div style="font-weight:600">Good Dog</div></div>'+h2('Your activities',link('Add by hand'))+chips([('','All'),('run','Run'),('bike','Ride'),('gym','Workout')])+spacer(10)+'<div style="display:flex;flex-direction:column;gap:10px;flex:none">'+act(*A[0],href='Closed-Create')+act(*A[1])+'</div>'
add('Closed-Home',466,678,'Home, closed',pane(390,ch_,'14px 16px 0 16px')+rail([rbtn('gear','Settings')],CT(0),closed=True))
cc=f'<h1 style="margin:0;font-family:{BC};font-weight:700;font-size:28px;line-height:44px">Create</h1>'+f'<div style="display:flex;align-items:center;gap:12px;background:#fff;border:1px solid {LINE};border-radius:16px;padding:8px 14px;flex:none"><span style="width:40px;height:40px;border-radius:10px;background:{P95};color:{P30};display:flex;align-items:center;justify-content:center">{ic("run",22)}</span><div style="flex:1"><div style="font-weight:600;font-size:17px;line-height:1.25">Morning Run</div><div style="font-size:13px;color:{MUT}">10.02 km · 46:56 · Mon 14 Dec</div></div>{link("Change")}</div>'+spacer(6)+h2('Make your own')+'<div style="display:flex;gap:14px;flex:none">'+card(mapart(172,220),'Map video','Your route draws itself')+card(crop('race-day',172,220,num('10.02','km',96,172/360),9,picks()),'Your photo or video','Put your stats on it','Closed-Editor')+'</div>'+spacer(6)+h2('Start from a template',link('See all'))+'<div style="display:flex;gap:12px;flex:none">'+''.join(card(T(k,110),n) for k,n in [('solo','Solo Sunrise'),('dog','Good Dog'),('race','Race Day')])+'</div>'
add('Closed-Create',466,678,'Create, closed',pane(390,cc,'14px 16px 0 16px')+rail([rbtn('x','Close','Closed-Home')],CT(-1),closed=True))
add('Closed-Editor',466,678,'Editor, closed',pane(390,editor_art(360),'19px 0 0 0',x='align-items:center;')+ed_rail('Closed-Share','Closed-Create',-1,True,'Closed-Editor-Theme'),True)
add('Closed-Editor-Theme',466,678,'Editor with Theme, closed',pane(390,f'<div style="flex:1;display:flex;align-items:center;justify-content:center">{editor_art(244)}</div>'+f'<div style="background:{PAN};border-radius:22px 22px 0 0;padding:6px 16px 22px;flex:none">{theme_head(f"""<a href="Closed-Editor.dc.html" aria-label="Close Theme" style="{BTN}width:44px;height:44px;display:flex;align-items:center;justify-content:flex-end;color:#fff">{ic("down",24)}</a>""")}<div style="display:flex;gap:12px;overflow:hidden;margin:0 -16px;padding:4px 16px">'+''.join(theme_tile(i,104,i==2) for i in (2,0,1,3))+'</div></div>','0')+ed_rail('Closed-Share','Closed-Create',0,True,'Closed-Editor'),True)
add('Closed-Share',466,678,'Share, closed',pane(390,f'<div style="flex:1;display:flex;align-items:center;justify-content:center">{editor_art(206,False)}</div>'+share_opts()+spacer(14)+'<div style="display:flex;gap:8px;flex:none">'+''.join(f'<button type="button" style="{BTN}flex:1;display:flex;flex-direction:column;align-items:center;gap:7px;color:#fff;font-size:12px;font-weight:600"><span style="width:52px;height:52px;border-radius:14px;background:{BLUE if p else TILE};display:flex;align-items:center;justify-content:center">{ic(i,24)}</span>{t}</button>' for i,t,p in [('download','Save to Photos',1),('story','Instagram Stories',0),('dots','More',0)])+'</div>','14px 16px 22px 16px')+rail([rbtn('back','Back','Closed-Editor',dark=True)],[rbtn('check','Done','Closed-Home',dark=True)],True,True),True)
add('Closed-Creations',466,678,'My Creations, closed',pane(390,f'<div style="display:flex;align-items:center;min-height:44px">{LOGO}</div>'+h2('My Creations',cnt)+spacer(4)+cols(creat(172,False),[[0,3],[1,2,5]]),'14px 16px 0 16px')+rail([rbtn('gear','Settings')],CT(1),closed=True))
# ================= OPEN TALL 669x951
def tallbar(): 
    def it(i,t,on): return f'<button type="button" style="{BTN}flex:1;height:68px;color:{"#005F96" if on else MUT};display:flex;flex-direction:column;align-items:center;justify-content:center;gap:5px;font-size:12px;font-weight:600">{ic(i,24)}{t}</button>'
    return f'<nav aria-label="Tabs" style="position:relative;height:88px;flex:none;border-top:1px solid {LINE};background:#fff;display:flex;padding:0 60px">{it("pulse","Activities",1)}<button type="button" style="{BTN}flex:1;height:68px;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;padding-bottom:8px;box-sizing:border-box;font-size:12px;font-weight:600;color:{MUT}"><span style="position:absolute;top:-20px;width:56px;height:56px;box-sizing:border-box;border-radius:28px;background:{BLUE};border:4px solid #fff;color:#fff;display:flex;align-items:center;justify-content:center">{ic("plus",26)}</span>Create</button>{it("grid","My Creations",0)}</nav>'
def big(k,n,s): return card(T(k,148),n,s)
th=f'<div style="display:flex;align-items:center;gap:14px;min-height:44px;flex:none"><button type="button" aria-label="Settings" style="{BTN}width:44px;height:44px">{ic("gear",24)}</button>{LOGO}</div>'+h2('Make posts like these',link('See all'))+spacer(6)+'<div style="display:flex;justify-content:space-between;flex:none">'+big('solo','Solo Sunrise','Ride · Video')+big('dog','Good Dog','Run')+big('half','Sunrise Half','Run')+big('beach','Sunset Beach','Walk')+'</div>'+spacer(38)+h2('Your activities',link('Add by hand'))+chips([('','All'),('run','Run'),('bike','Ride'),('hike','Hike'),('walk','Walk'),('gym','Workout')])+spacer(12)+'<div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px;flex:none">'+''.join(act(*a).replace('Apple Health · ','Health · ') for a in A[:4])+'</div>'
add('Tall-Home',669,951,'Home, open and tall',f'<div style="display:flex;flex-direction:column;width:100%;height:100%"><main style="flex:1;min-height:0;overflow:hidden;padding:34px 24px 0;display:flex;flex-direction:column">{th}</main>{tallbar()}</div>')
def edhead(): return f'<header style="display:flex;align-items:center;justify-content:space-between;height:52px;padding:0 20px;flex:none"><button type="button" aria-label="Back" style="{BTN}width:96px;height:44px;text-align:left">{ic("back",26)}</button><div style="display:flex;gap:8px"><button type="button" aria-label="Undo" style="{BTN}width:44px;height:44px">{ic("undo",22)}</button><button type="button" aria-label="Redo" style="{BTN}width:44px;height:44px;color:#A9A49E">{ic("redo",22)}</button></div><button type="button" style="{BTN}width:96px;height:44px;border-radius:22px;background:{BLUE};color:#fff;font-weight:600;display:flex;align-items:center;justify-content:center;gap:8px">{ic("share",18)}Share</button></header>'
strip='<div style="display:flex;gap:14px;flex:none;padding:4px">'+''.join(theme_tile(i,111,i==2) for i in (2,0,1,3,4))+'</div>'
add('Tall-Editor',669,951,'Editor, open and tall',f'<div style="display:flex;flex-direction:column;width:100%;height:100%;padding-top:26px;box-sizing:border-box">{edhead()}<div style="flex:1;min-height:0;display:flex;align-items:center;justify-content:center">{editor_art(300)}</div><section style="background:{PAN};border-radius:24px 24px 0 0;padding:10px 24px 18px;display:flex;flex-direction:column;gap:6px;flex:none">{theme_head(more("14 themes"))}{strip}{toolbar(0)}</section></div>',True)
grid2='<div style="display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:10px 12px;justify-items:center;flex:none;padding:4px 0">'+''.join(theme_tile(i,100,i==2) for i in range(10))+'</div>'
add('Laptop-Editor',669,951,'Editor, half-folded like a laptop',f'<div style="display:flex;flex-direction:column;width:100%;height:100%"><div style="height:475px;flex:none;display:flex;align-items:center;justify-content:center">{editor_art(236)}</div><section style="flex:1;background:{PAN};padding:16px 24px 22px;display:flex;flex-direction:column;box-sizing:border-box">{edhead().replace("padding:0 20px","padding:0")}{theme_head(more("14 themes"))}{grid2.replace("range","range")}{spacer()}{toolbar(0)}</section></div>',True)

# ================= FIRST TIME
def vid(n,w,turn=0,x=0,y=0,ring=False,lb='',r=None):
    r=round(w*.075) if r is None else r
    return f'<div style="position:absolute;left:{x:.0f}px;top:{y:.0f}px;width:{w:.0f}px;height:{w*16/9:.0f}px;border-radius:{r}px;background:url({url("v-"+n)}) center/cover;transform:rotate({turn}deg);{"box-shadow:0 0 0 "+str(max(4,round(w*.028)))+"px "+DBG if ring else ""}"></div>'
def wcard(n,icon,name,a,b,w):
    k=w/420
    return f'<div style="width:{w}px;box-sizing:border-box;display:flex;align-items:center;gap:{18*k:.0f}px;padding:{10*k:.0f}px {18*k:.0f}px {10*k:.0f}px {10*k:.0f}px;border-radius:{20*k:.0f}px;background:{PAN};border:1px solid {TILE}"><div style="width:{82*k:.0f}px;height:{146*k:.0f}px;border-radius:{10*k:.0f}px;background:url({url("v-"+n)}) center/cover;flex:none"></div><div style="flex:1"><div style="font-weight:600;font-size:{max(14,18*k):.0f}px;color:#fff">{name}</div><div style="display:flex;justify-content:space-between;margin-top:{6*k:.0f}px;font-family:{BC};font-weight:800;font-style:italic;font-size:{36*k:.0f}px;line-height:1.1;color:#fff;white-space:nowrap"><span>{a}</span><span>{b}</span></div></div></div>'
LBL={1:'Three workout videos, one in front of the others',2:'Three workouts, each with a picture ready',3:'A route drawing itself, with two moving scenes behind it',4:'A bike in front of the distance',5:'Six of the Pro videos'}
def obart(p,W,H):
    bx=lambda x,e='': f'<div role="img" aria-label="{LBL[p]}" style="position:relative;width:{W}px;height:{H}px;overflow:hidden;flex:none;{e}">{x}</div>'
    c=W/2
    if p==1:
        w=min(W*.6,H*.5); h=w*16/9; y=(H-h)/2; sw_=w*.86; sh=sw_*16/9
        return bx(vid('big-air',sw_,-8,c-w*.5-sw_*.46,(H-sh)/2+H*.03)+vid('sunflower-sun',sw_,8,c+w*.5-sw_*.54,(H-sh)/2+H*.03)+vid('rio-sunrise',w,0,c-w/2,y,True))
    if p==2:
        w=min(W-44,round((H-44)/3/168*420)); return bx('<div style="height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:'+str(round(H*.022))+'px">'+wcard('race-morning','run','Morning Run','10.02 km','46:56',w)+wcard('tulip-fields','bike','Evening Ride','64.30 km','2:16:05',w)+wcard('neon-gym','gym','Strength','52:14','743 kcal',w)+'</div>')
    if p==3:
        w=min(W*.62,H*.515); h=w*16/9; sw_=w*.76; sh=sw_*16/9
        return bx(vid('king',sw_,0,c-w*.5-sw_*.62,(H-sh)/2)+vid('on-top',sw_,0,c+w*.5-sw_*.38,(H-sh)/2)+vid('map',w,0,c-w/2,(H-h)/2,True))
    if p==4:
        if H>600: return bx('',f'background:url({url("v-depth")}) center 42%/cover')
        w=H/16*9; return bx(vid('depth',w,0,c-w/2,0))
    if H>600:
        w=(W-28*2-14*2)/3; w=150; g=14; x0=(W-3*w-2*g)/2; hh=w*16/9+g
        cols_=[['kettle-swing','waterfall','fetch'],['northern-lights','tulip-fields','king'],['race-morning','neon-gym','rio-sunrise']]
        return bx(''.join(vid(n,w,0,x0+i*(w+g),[-92,-30,-128][i]+j*hh) for i,cc in enumerate(cols_) for j,n in enumerate(cc)))
    w=(H-12)/2*9/16; g=min(20,(W-3*w)/2); x0=(W-3*w-2*g)/2
    return bx(''.join(vid(n,w,0,x0+(i%3)*(w+g),(i//3)*(w*16/9+12)) for i,n in enumerate(['kettle-swing','northern-lights','race-morning','waterfall','tulip-fields','neon-gym'])))
OB={1:('Your workout. Your story.','Turn it into an image, a video or a sticker worth sharing, with your photos or ours.'),2:('Ready the moment you finish','Connect Strava or Apple Health once. Your latest workouts are waiting here, ready to turn into a post.'),3:('Make it move','Watch your route draw itself, pick a moving scene, or add your stats to your own video.'),4:('Step in front of your numbers','Put your stats behind you or your bike. The photo is processed on your phone.'),5:('Pay once. Keep it forever.','Every video and template, charts, motion, depth, and no watermark. No subscription.')}
WLOGO=LOGO.replace(f'color:{INK}','color:#fff').replace(f'color:{BLUE}','color:#2E92CE')
def skip(home): return f'<a href="{home}.dc.html" style="color:{DMUT};font-weight:600;font-size:16px;text-decoration:none;min-width:52px;height:44px;display:flex;align-items:center;justify-content:flex-end">Skip</a>'
def dots(p): return f'<div role="img" aria-label="Page {p} of 5" style="display:flex;gap:8px;flex:none">'+''.join(f'<span style="width:{24 if i==p else 8}px;height:8px;border-radius:4px;background:{BLUE if i==p else "#6B6762"}"></span>' for i in range(1,6))+'</div>'
def obtext(p,fs): t,b=OB[p]; return f'<div style="flex:none"><h1 style="margin:0;font-family:{BC};font-weight:800;font-style:italic;font-size:{fs}px;line-height:1;text-transform:uppercase;text-wrap:balance">{t}</h1><p style="margin:14px 0 0;font-size:17px;line-height:1.45;color:{DMUT};text-wrap:pretty">{b}</p></div>'
def obnext(p,pre,home): 
    nx=home if p==5 else f'{pre}{p+1}'
    x=pbtn('Get started' if p==5 else 'Next','',nx)
    if p==5: x+=f'<button type="button" style="{BTN}width:100%;height:48px;font-weight:600;font-size:16px;color:#fff;flex:none">See what\'s in Pro</button>'
    return x
def obtop(p,home,x=''): return f'<header style="display:flex;align-items:center;justify-content:space-between;height:48px;flex:none;{x}">{WLOGO}{pro("") if p==5 else skip(home)}</header>'
for p in range(1,6):
    add(f'Welcome-{p}',951,669,f'Welcome {p}, open',pane(475,obart(p,475,669),'0')+pane(476,obtop(p,'First-Home')+spacer()+obtext(p,56)+spacer()+dots(p)+spacer(22)+obnext(p,'Welcome-','First-Home'),f'28px 44px {20 if p==5 else 36}px 40px'),True)
    cam=f'<div style="position:absolute;right:21px;top:15px;width:34px;height:34px;border-radius:17px;background:#000;box-shadow:0 0 0 1px {TILE}"></div>'
    add(f'Closed-Welcome-{p}',466,678,f'Welcome {p}, closed',cam+f'<div style="width:100%;box-sizing:border-box;display:flex;flex-direction:column;padding:8px 24px {8 if p==5 else 22}px">{obtop(p,"Closed-First-Home","padding-right:56px")}{spacer(10)}<div style="margin:0 -24px;flex:none">{obart(p,466,250 if p==5 else 300)}</div>{spacer()}{obtext(p,40)}{spacer()}<div style="display:flex;justify-content:center">{dots(p)}</div>{spacer(14)}{obnext(p,"Closed-Welcome-","Closed-First-Home")}</div>',True)
# tall: art above the fold, words below
add('Tall-Welcome',669,951,'Welcome, open and tall',f'<div style="display:flex;flex-direction:column;width:100%;height:100%"><div style="height:475px;flex:none;position:relative">{obart(1,669,475)}</div><section style="flex:1;box-sizing:border-box;padding:24px 48px 40px;display:flex;flex-direction:column">{obtop(1,"Tall-First-Home")}{spacer()}{obtext(1,60)}{spacer()}{dots(1)}{spacer(22)}{pbtn("Next")}</section></div>',True)
# ---- first Home
def src(icon,n,sub,primary,href):
    b=f'<a href="{href}.dc.html" aria-label="Connect {n}" style="{BTN}height:44px;padding:0 14px;border-radius:22px;font-weight:600;font-size:15px;display:flex;align-items:center;'+(f'background:{INK};color:#fff' if primary else f'box-shadow:inset 0 0 0 1px #C9C4BD;color:{INK}')+'">Connect</a>'
    return f'<div style="display:flex;align-items:center;gap:10px;padding:0 12px;min-height:70px"><span style="width:40px;height:40px;border-radius:10px;background:{SAND};display:flex;align-items:center;justify-content:center;flex:none">{ic(icon,21)}</span><div style="flex:1;min-width:0"><div style="font-weight:600;font-size:17px;line-height:1.25">{n}</div><div style="font-size:13px;color:{MUT};white-space:nowrap">{sub}</div></div>{b}</div>'
def srcs(href,side=False):
    a=src('link','Strava','Runs, rides and more',1,href); b=src('heart','Apple Health','On iPhone',0,href); bx=f'background:#fff;border:1px solid {LINE};border-radius:16px;'
    if side: return f'<div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px;flex:none"><div style="{bx}">{a}</div><div style="{bx}">{b}</div></div>'
    return f'<div style="{bx}flex:none">{a}<div style="height:1px;background:{LINE}"></div>{b}</div>'
def ghost(): return f'<div aria-hidden="true" style="border:1.5px dashed #C9C4BD;border-radius:16px;padding:12px 14px;display:flex;align-items:center;gap:12px;flex:none"><span style="width:40px;height:40px;border-radius:10px;background:{LINE}"></span><div style="flex:1;display:flex;flex-direction:column;gap:8px"><span style="width:38%;height:12px;border-radius:6px;background:{LINE}"></span><span style="width:60%;height:10px;border-radius:5px;background:#EFEAE2"></span></div></div>'
safe=f'<div style="display:flex;align-items:center;gap:12px;flex:none;padding:0 2px"><span style="color:{P30};display:flex">{ic("shield",22)}</span><div style="font-size:13px;line-height:1.4;color:{MUT}"><b style="font-weight:600;color:{INK}">Never posts for you.</b> run4share cannot write to your Strava account.</div></div>'
def vpic(n,w,badge=True,r=14): return f'<div style="position:relative;width:{w}px;height:{round(w*16/9)}px;border-radius:{r}px;background:url({url("v-"+n)}) center/cover;flex:none">{playb() if badge else ""}</div>'
def carousel(w,sw2,n='above-the-clouds',l='sunflower-sun',rr='fetch',pad=20):
    def side(k): return f'<div style="position:relative;flex:none;border-radius:14px;overflow:hidden">{vpic(k,sw2,False)}<div style="position:absolute;inset:0;background:rgba(255,255,255,.3)"></div></div>'
    return f'<div style="margin:0 -{pad}px;display:flex;align-items:center;justify-content:center;gap:16px;overflow:hidden;flex:none;padding:4px 0 10px">{side(l)}<a href="Open-Templates.dc.html" aria-label="Above the Clouds" style="flex:none;border-radius:14px;box-shadow:0 10px 24px rgba(13,12,10,.18)">{vpic(n,w)}</a>{side(rr)}</div>'
cdots='<div aria-hidden="true" style="display:flex;gap:6px;justify-content:center;flex:none">'+''.join(f'<span style="width:{18 if i==0 else 6}px;height:6px;border-radius:3px;background:{BLUE if i==0 else "#C9C4BD"}"></span>' for i in range(9))+'</div>'
addb=lambda: pbtn('Add activity manually','plus',kind='s')
fl=f'<div style="display:flex;align-items:center;min-height:44px;flex:none">{LOGO}</div>'+spacer(8)+f'<h1 style="margin:0;font-family:{BC};font-weight:700;font-size:34px;line-height:1.1;flex:none">Bring in your workouts</h1><p style="margin:6px 0 16px;color:{MUT};text-wrap:pretty;flex:none">Pull your latest workouts and turn them into images worth sharing.</p>'+srcs('Main')+spacer(12)+safe+spacer(14)+addb()+spacer(10)+h2('Your activities')+f'<p style="margin:0 0 10px;font-size:13px;color:{MUT};flex:none">No activities yet. Add one by hand or connect an app above.</p>'+ghost()+spacer(10)+ghost()
fr=h2('Make posts like these',link('See all','Open-Templates'))+spacer(6)+carousel(256,200)+spacer(8)+cdots+spacer(12)+f'<div style="text-align:center;flex:none"><div style="font-weight:600;font-size:17px">Above the Clouds</div><div style="font-size:13px;color:{MUT}">Run · Video</div></div>'
add('First-Home',951,669,'First Home, open',pane(475,fl,PL)+pane(400,fr,'24px 20px 0 20px','#fff',x=f'border-left:1px solid {LINE};')+rail([rbtn('gear','Settings','Open-Settings')],WT(0)))
fc=f'<div style="display:flex;align-items:center;min-height:44px;flex:none">{LOGO}</div>'+h2('Make posts like these',link('See all'))+carousel(124,104,pad=16)+cdots+f'<div style="text-align:center;padding-top:6px;flex:none;font-weight:600">Above the Clouds</div>'+h2('Bring in your workouts')+srcs('Closed-Home')+spacer(10)+addb()
add('Closed-First-Home',466,678,'First Home, closed',pane(390,fc,'12px 16px 0 16px')+rail([rbtn('gear','Settings')],CT(0),closed=True))
def vc(n,t,x): return card(vpic(n,148),t,x)
ft=f'<div style="display:flex;align-items:center;gap:14px;min-height:44px;flex:none"><button type="button" aria-label="Settings" style="{BTN}width:44px;height:44px">{ic("gear",24)}</button>{LOGO}</div>'+h2('Make posts like these',link('See all'))+spacer(6)+'<div style="display:flex;justify-content:space-between;flex:none">'+vc('above-the-clouds','Above the Clouds','Run · Video')+vc('fetch','Fetch','Walk · Video')+vc('open-road','Open Road','Ride · Video')+vc('lift-off','Lift Off','Workout · Video')+'</div>'+spacer(40)+h2('Bring in your workouts')+spacer(4)+srcs('Tall-Home',True)+spacer(14)+safe+spacer(16)+addb()+spacer(14)+h2('Your activities')+f'<p style="margin:0;font-size:13px;color:{MUT};flex:none">No activities yet. Add one by hand or connect an app above.</p>'
add('Tall-First-Home',669,951,'First Home, open and tall',f'<div style="display:flex;flex-direction:column;width:100%;height:100%"><main style="flex:1;min-height:0;overflow:hidden;padding:34px 24px 0;display:flex;flex-direction:column">{ft}</main>{tallbar()}</div>')
# ================= layout
G=80; boards={}; notes={}
def r(y,names,title,nid,tw=None):
    x=0
    for n in names:
        w,h=F[n][:2]; e=dict(x=x,y=y,w=w,h=h,title=F[n][2],radius=55)
        if 'href=' in F[n][3]: e['is_interactive']=True
        boards[n+'.dc.html']=e; x+=w+G
    notes[nid]=dict(x=0,y=y-250,text=title,kind='title1',maxW=max(x-G,1500))
    return x
for k,t in [('home','Home'),('create','Create'),('editor','Editor')]:
    F['Today-'+k.title()]=(951,669,'Today: '+t,f'<img src="{url("today-"+k)}" alt="{t} as it looks today on an open iPhone Duo" style="display:block;width:951px;height:669px">',False)
r(0,['Main','Open-Create','Open-Editor','Open-Templates','Open-Share','Open-Creations','Open-Map-video','Open-Settings'],'Open and wide: every screen splits at the fold','t1')
r(1100,['Closed-Home','Closed-Create','Closed-Editor','Closed-Editor-Theme','Closed-Share','Closed-Creations'],'Closed: the controls move to the side','t2')
r(2210,['Tall-Home','Tall-Editor','Laptop-Editor'],'Open and tall, and half-folded like a laptop','t3')
for k,t,im in [('Welcome','Welcome','old-welcome'),('First-home','First Home','old-first-home')]:
    F['Today-'+k]=(951,669,t,f'<img src="{url(im)}" alt="{t} as it looks today on an open iPhone Duo" style="display:block;width:951px;height:669px">',False)
for a,b in [('Welcome','Welcome-1'),('First-home','First-Home'),('Home','Main'),('Create','Open-Create'),('Editor','Open-Editor')]:
    w,h,t,bd,dk=F[b]; F['After-'+a]=(w,h,'NEW: '+a,bd,dk)
    o=F['Today-'+a]; F['Today-'+a]=(o[0],o[1],'OLD: '+a,o[3],o[4])
r(0,['Today-Create','Today-Editor','Today-Home','Today-Welcome','Today-First-home'],'OLD: the app today','t4')
r(1100,['After-Create','After-Editor','After-Home','After-Welcome','After-First-home'],'NEW: the redesign','t5')
r(0,[f'Welcome-{i}' for i in range(1,6)]+['First-Home'],'First time, open: welcome, then the first Home','t6')
r(1100,[f'Closed-Welcome-{i}' for i in range(1,6)]+['Closed-First-Home'],'First time, closed','t7')
r(2210,['Tall-Welcome','Tall-First-Home'],'First time, open and tall','t8')
FT={'First-Home','Closed-First-Home','Tall-First-Home','Tall-Welcome'}
for k,v in boards.items():
    v['page']='today' if k.startswith(('Today-','After-')) else 'first' if 'Welcome' in k or k[:-8] in FT else 'design'
for k,v in notes.items(): v['page']='today' if k in('t4','t5') else 'first' if k in('t6','t7','t8') else 'design'
def write(d):
    os.makedirs(d,exist_ok=True)
    for n,(w,h,t,b,dk) in F.items(): open(f'{d}/{n}.dc.html','w').write(page(n,w,h,t,b,dk))
write(S+'/project')
json.dump(dict(v=3,createdOnFiles=dict(v=1,at='2026-12-15T17:30:00Z'),title='run4share on iPhone Duo',launch=dict(view='canvas',page='design'),pages=[dict(id='design',name='New design'),dict(id='first',name='First time'),dict(id='today',name='Old and new')],boards=boards,order=list(boards),notes=notes,designSystems=[]),open(S+'/project/canvas.json','w'),indent=1,ensure_ascii=False)
