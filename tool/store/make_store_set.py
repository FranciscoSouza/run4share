#!/usr/bin/env python3
"""Puts the store screenshots together: dark, one bright phrase each, the
app's own pictures coming out of the phone, and one route running through
the whole set.

  for lang in en pt es fr de: PIECES_LANG=$lang PIECES_DIR=<pieces>/$lang \\
      flutter test tool/store/render_pieces_test.dart
  python3 tool/store/make_store_set.py <pieces>            # both stores
  python3 tool/store/make_store_set.py <pieces> apple en   # one of them

App Store: 1320 x 2868 (6.9") and 1206 x 2622 (6.3"). Google Play:
1080 x 1920, with an Android phone and Health Connect. Needs Google Chrome
and Pillow.
"""
import os
import subprocess
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
LOCALES = {"en": "en-US", "pt": "pt-BR", "es": "es-ES", "fr": "fr-FR", "de": "de-DE"}
W = 1320
pieces = ""      # this language's folder
PLAY = False
H = 2868

# Per picture: first line, second line, the line under them.
TEXT = {
    "en": {
        "hero": ("Every workout", "has a story", "Turn runs, rides, hikes, walks and gym sessions into posts people stop for."),
        "wall": ("79 templates", "for every sport", "Pick one and your workout is already in it."),
        "map": ("Watch your route", "draw itself", "Distance, pace and splits count up as the line moves."),
        "video": ("35 videos", "with your numbers", "Runs, rides, hikes, walks and workouts. Ready for Stories."),
        "strava": ("Connect Strava", "and start creating", "Or use {hub}, or add a workout by hand."),
        "privacy": ("Share the run.", "Not where it starts.", "One switch hides the start and end of your route on everything you share."),
        "photo": ("Your photo.", "Your numbers.", "Put your pace, charts and splits on any picture."),
        "pro": "Some templates and styles need Pro.",
    },
    "pt": {
        "hero": ("Todo treino", "tem uma história", "Transforme corridas, pedaladas, trilhas, caminhadas e treinos em posts que fazem parar."),
        "wall": ("79 templates", "para todo esporte", "Escolha um e seu treino já está nele."),
        "map": ("Veja seu percurso", "se desenhar", "Distância, ritmo e parciais avançam junto com a linha."),
        "video": ("35 vídeos", "com seus números", "Corrida, bike, trilha, caminhada e academia. Prontos para os stories."),
        "strava": ("Conecte o Strava", "e comece a criar", "Ou use o {hub}, ou adicione um treino à mão."),
        "privacy": ("Mostre a corrida.", "Não onde começa.", "Um botão esconde o início e o fim do percurso em tudo o que você compartilha."),
        "photo": ("Sua foto.", "Seus números.", "Coloque ritmo, gráficos e parciais em qualquer foto."),
        "pro": "Alguns templates e estilos precisam do Pro.",
    },
    "es": {
        "hero": ("Cada entreno", "tiene una historia", "Convierte carreras, salidas en bici, rutas, paseos y gimnasio en posts que llaman la atención."),
        "wall": ("79 plantillas", "para cada deporte", "Elige una y tu entreno ya está dentro."),
        "map": ("Mira cómo tu ruta", "se dibuja sola", "Distancia, ritmo y parciales suben mientras avanza la línea."),
        "video": ("35 vídeos", "con tus números", "Correr, bici, senderismo, caminar y gimnasio. Listos para historias."),
        "strava": ("Conecta Strava", "y empieza a crear", "O usa {hub}, o añade un entreno a mano."),
        "privacy": ("Comparte la carrera.", "No dónde empieza.", "Un interruptor oculta el inicio y el final de tu ruta en todo lo que compartes."),
        "photo": ("Tu foto.", "Tus números.", "Pon tu ritmo, gráficos y parciales en cualquier foto."),
        "pro": "Algunas plantillas y estilos necesitan Pro.",
    },
    "fr": {
        "hero": ("Chaque séance", "a une histoire", "Transforme courses, sorties vélo, randos, marches et séances de sport en posts qui arrêtent le regard."),
        "wall": ("79 modèles", "pour chaque sport", "Choisis-en un : ta séance est déjà dedans."),
        "map": ("Regarde ton tracé", "se dessiner", "Distance, allure et splits défilent pendant que la ligne avance."),
        "video": ("35 vidéos", "avec tes chiffres", "Course, vélo, rando, marche et salle. Prêtes pour les stories."),
        "strava": ("Connecte Strava", "et lance-toi", "Ou utilise {hub}, ou ajoute une séance à la main."),
        "privacy": ("Partage ta course.", "Pas son départ.", "Un bouton masque le début et la fin du parcours sur tout ce que tu partages."),
        "photo": ("Ta photo.", "Tes chiffres.", "Mets ton allure, tes graphiques et tes splits sur n'importe quelle photo."),
        "pro": "Certains modèles et styles nécessitent Pro.",
    },
    "de": {
        "hero": ("Jedes Workout", "hat eine Story", "Mach aus Läufen, Radtouren, Wanderungen, Spaziergängen und Gym-Einheiten Posts, die auffallen."),
        "wall": ("79 Vorlagen", "für jeden Sport", "Wähl eine aus und dein Workout ist schon drin."),
        "map": ("Sieh zu, wie sich", "deine Route zeichnet", "Distanz, Pace und Splits zählen mit der Linie hoch."),
        "video": ("35 Videos", "mit deinen Zahlen", "Laufen, Rad, Wandern, Gehen und Gym. Fertig für Storys."),
        "strava": ("Verbinde Strava", "und leg los", "Oder nutze {hub} oder trag ein Workout von Hand ein."),
        "privacy": ("Teile den Lauf.", "Nicht den Start.", "Ein Schalter blendet Start und Ziel deiner Route überall aus, wo du teilst."),
        "photo": ("Dein Foto.", "Deine Zahlen.", "Pace, Diagramme und Splits auf jedem Foto."),
        "pro": "Einige Vorlagen und Stile brauchen Pro.",
    },
}


def img(name, style="", cls=""):
    path = name if name.startswith("/") else f"{pieces}/{name}.png"
    return f'<img class="{cls}" src="file://{path}" style="{style}">'


def card(name, x, y, w, rot=0, ratio=16 / 9, extra=""):
    return img(name, f"left:{x}px;top:{y}px;width:{w}px;height:{w * ratio:.0f}px;"
               f"transform:rotate({rot}deg);{extra}", "card")


def phone(screen, x, y, w, rot=0, dark=False):
    """A phone; the app's screen with the clock and camera drawn on top."""
    k = w / 440
    ink = "#fff" if dark else "#0D0C0A"
    camera = (f'<i style="left:{212 * k}px;top:{20 * k}px;width:{16 * k}px;height:{16 * k}px;border-radius:99px"></i>' if PLAY else
              f'<i style="left:{157 * k}px;top:{13 * k}px;width:{126 * k}px;height:{37 * k}px;border-radius:99px"></i>')
    return f'''<div class="phone" style="left:{x}px;top:{y}px;width:{w}px;height:{w * 956 / 440:.0f}px;
      border-radius:{62 * k}px;transform:rotate({rot}deg);--k:{k}">
      <div class="screen" style="border-radius:{54 * k}px">{img(screen)}
      <b style="color:{ink};left:{50 * k}px;top:{19 * k}px;font-size:{17 * k}px">9:41</b>
      {camera}
      <u style="border-color:{ink};right:{40 * k}px;top:{23 * k}px;width:{26 * k}px;height:{13 * k}px;border-width:{1.4 * k}px;border-radius:{4 * k}px"><s style="background:{ink};border-radius:{2 * k}px"></s></u>
      </div></div>'''


def film(content, x, y, w, rot=0):
    """A phone showing a finished post, edge to edge."""
    k = w / 440
    return f'''<div class="phone" style="left:{x}px;top:{y}px;width:{w}px;height:{w * 16 / 9:.0f}px;
      border-radius:{56 * k}px;transform:rotate({rot}deg)"><div class="screen" style="border-radius:{48 * k}px">{content}</div></div>'''


def wall():
    names = ["v-king", "p-race-day", "v-city-lights", "p-cat-nap", "v-neon-gym",
             "p-coast-walk", "v-in-bloom", "v-rio-sunrise", "p-gel-wall", "v-sunflower-sun",
             "v-fetch", "p-run-receipt", "v-northern-lights", "p-heavy-metal", "v-race-morning",
             "v-lavender-sunset", "p-desert-canyon", "v-loud", "p-sunrise-half", "v-velodrome",
             "p-hidden-lion", "v-above-the-clouds", "p-muddy-paws", "v-tulip-fields", "v-on-top"]
    w, gap, col = 372, 30, []
    for c in range(5):
        tiles = "".join(card(names[c * 5 + r], c * (w + gap),
                             r * (w * 16 / 9 + gap) + (-300 if c % 2 else -60), w) for r in range(5))
        col.append(tiles)
    return f'<div style="position:absolute;left:-290px;top:760px;width:1980px;height:2400px;transform:rotate(-9deg)">{"".join(col)}</div><div class="fade"></div>'


LOCK = '''<svg viewBox="0 0 24 24" fill="none" stroke="#06101C" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="11" width="16" height="10" rx="2.4"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>'''
PHOTOS = os.path.join(ROOT, "store/app-store/captures/en-US")


def tile(name, w, h):
    return f'<div style="position:absolute;inset:0">{img(name, "width:100%;height:100%;object-fit:cover")}</div>'


def panels():
    return [
        ("hero", "#0E7CC4", film(tile("m-full-big-1-6.5", 1, 1), 250, 880, 820)
         + card("v-king", -90, 1990, 400, -9) + card("v-neon-gym", 1010, 1870, 400, 8), True),
        ("wall", "#B03C98", wall(), True),
        ("map", "#0F9A70", phone("s-map", 235, 850, 850, 0, True)
         + card("m-full-side-4-9.5", -110, 1350, 380, -8) + card("m-full-big-2-6.5", 1040, 1230, 380, 8), True),
        ("video", "#C9501B", card("v-fetch", -110, 1120, 480, -10) + card("v-on-top", 950, 1120, 480, 10)
         + card("v-northern-lights", -40, 2080, 440, -5) + card("v-velodrome", 930, 2080, 440, 5)
         + film(tile("v-king", 1, 1), 280, 960, 760) + '<div class="play"></div>', True),
        ("strava", "#E0560C", phone("s-home", 470, 830, 860, 5) + phone("s-connect", 60, 1150, 690, -6), False),
        ("privacy", "#0E7CC4", film(tile("m-hidden-big-1-9.5", 1, 1), 270, 880, 780)
         + f'<div class="lock" style="left:860px;top:1500px">{LOCK}</div>'
         + '<div class="sheet">' + img("s-privacy-row", "display:block;width:1140px;margin:0 30px") + '</div>', False),
        ("photo", "#8C7A12", card(f"{PHOTOS}/6.png", 560, 800, 700, 6, 1.25)
         + card(f"{PHOTOS}/3.png", 50, 1140, 740, -6, 1.25)
         + card(f"{PHOTOS}/4.png", 520, 1800, 740, 4, 1.0), True),
    ]


# One route through every picture (set coordinates, W per picture).
ROUTE = ("M -60 2500 C 260 2700 240 1500 120 1180 S 900 560 1320 860 S 1900 640 2640 700 "
         "S 2900 2000 2760 2300 S 3300 2860 3960 2560 S 4300 900 4700 860 S 5200 2400 5280 2520 "
         "S 5700 2820 6000 2300 S 6500 700 6600 900 S 6900 2600 7300 2640 S 7800 1900 7920 1760 "
         "S 8300 700 8700 900 S 9200 1700 9340 1500")

def css():
    return f'''
@font-face{{font-family:B;src:url(file://{ROOT}/assets/fonts/BarlowCondensed-ExtraBoldItalic.ttf)}}
@font-face{{font-family:I;src:url(file://{ROOT}/assets/fonts/Inter-Medium.ttf)}}
@font-face{{font-family:IB;src:url(file://{ROOT}/assets/fonts/Inter-SemiBold.ttf)}}
*{{box-sizing:border-box}}body{{margin:0;width:{W}px;height:{H}px;overflow:hidden;background:#060A12;position:relative}}
.glow{{position:absolute;inset:0;background:radial-gradient(1100px 1300px at 50% 58%,var(--g),transparent 72%);opacity:1}}
h1{{position:absolute;left:50px;right:50px;top:130px;margin:0;text-align:center;font:162px/0.98 B;text-transform:uppercase;color:#fff;letter-spacing:-1px}}
h1 span{{display:inline-block;padding:0 14px;background:linear-gradient(95deg,#C6FF4D,#54E3C2 55%,#3FB8FF);-webkit-background-clip:text;color:transparent}}
p{{position:absolute;left:150px;right:150px;top:490px;margin:0;text-align:center;font:46px/1.36 I;color:#C9D6E2;text-wrap:balance}}
.card{{position:absolute;border-radius:44px;object-fit:cover;box-shadow:0 40px 90px rgba(0,0,0,.55),0 0 0 3px rgba(255,255,255,.14)}}
.phone{{position:absolute;background:#0b0d11;padding:17px;box-shadow:0 60px 140px rgba(0,0,0,.65),0 0 0 3px #39414d,inset 0 0 0 3px #1b2027}}
.screen{{position:relative;width:100%;height:100%;overflow:hidden}}.screen>img{{width:100%;height:100%;object-fit:cover;display:block}}
.screen b{{position:absolute;font-family:IB;font-weight:400}}.screen i{{position:absolute;background:#000}}
.screen u{{position:absolute;border-style:solid;padding:3px}}.screen s{{display:block;width:100%;height:100%}}
.fade{{position:absolute;inset:0;background:linear-gradient(#060A12 {630 if H == 2868 else 660}px,transparent 975px,transparent 86%,rgba(6,10,18,.92) 97%)}}
.route{{position:absolute;top:0;left:0}}
.play{{position:absolute;left:580px;top:2060px;width:160px;height:160px;border-radius:50%;background:rgba(255,255,255,.94);box-shadow:0 20px 60px rgba(0,0,0,.5)}}
.play:after{{content:"";position:absolute;left:62px;top:46px;border-left:56px solid #0D0C0A;border-top:34px solid transparent;border-bottom:34px solid transparent}}
.lock{{position:absolute;width:190px;height:190px;border-radius:50%;background:linear-gradient(135deg,#C6FF4D,#3FB8FF);padding:46px;box-shadow:0 0 0 18px rgba(198,255,77,.18),0 30px 70px rgba(0,0,0,.5)}}
.sheet{{position:absolute;left:60px;top:2110px;width:1200px;border-radius:40px;padding:6px 0;overflow:hidden;background:#fff;box-shadow:0 50px 120px rgba(0,0,0,.6)}}
.pro{{position:absolute;z-index:9;left:0;right:0;bottom:44px;text-align:center;font:30px I;color:rgba(255,255,255,.72);text-shadow:0 2px 12px #000}}
'''


# A headline line too wide for the picture makes the whole headline smaller.
FIT = '''<script>document.fonts.ready.then(()=>{const h=document.querySelector("h1");h.style.whiteSpace="nowrap";
let f=162;while(f>90&&[...h.childNodes].some(n=>{const r=document.createRange();r.selectNodeContents(n);return r.getBoundingClientRect().width>1200})){f-=3;h.style.fontSize=f+"px"}})</script>'''


def page(i, key, glow, body, pro, lang):
    words = TEXT[lang]
    a, b, sub = words[key]
    sub = sub.format(hub="Health Connect" if PLAY else "Apple Health")
    first = key in ("wall", "video", "strava")
    head = f"<span>{a}</span><br>{b}" if first else f"{a}<br><span>{b}</span>"
    top = 230 if H < 2868 else 0  # clear of the words on the shorter picture
    route = f'''<svg class="route" style="top:{top}px" width="{W}" height="{H - top}" viewBox="{i * W} 0 {W} 2868" preserveAspectRatio="none">
      <g fill="none" stroke-linecap="round"><path d="{ROUTE}" stroke="#C6FF4D" stroke-width="58" opacity=".10"/>
      <path d="{ROUTE}" stroke="#C6FF4D" stroke-width="34" opacity=".20"/><path d="{ROUTE}" stroke="#C6FF4D" stroke-width="14"/></g></svg>'''
    # The shorter Google Play picture: everything under the words is smaller.
    if key != "wall" and H < 2868:
        k = (H - 620) / (2868 - 620)
        body = f'<div style="position:absolute;inset:0;transform-origin:660px 700px;transform:scale({k:.3f})">{body}</div>'
    back = body if key == "wall" else route + body
    return f'''<!doctype html><meta charset=utf8><style>{css()}</style><body style="--g:{glow}">
      <div class="glow"></div>{back}<h1>{head}</h1><p>{sub}</p>{f'<div class="pro">{words["pro"]}</div>' if pro else ''}{FIT}'''


def render(store, lang, folder):
    global pieces, PLAY, H
    pieces = os.path.join(os.path.abspath(sys.argv[1]), lang)
    PLAY = store == "play"
    H = 2347 if PLAY else 2868
    loc = LOCALES[lang]
    if PLAY:
        outs = {f"{folder}/store/google-play/metadata/android/{loc}/images/phoneScreenshots": (1080, 1920)}
    else:
        outs = {f"{folder}/store/app-store/screenshots/6.9/{loc}": (1320, 2868),
                f"{folder}/store/app-store/screenshots/6.3/{loc}": (1206, 2622)}
    for out in outs:
        os.makedirs(out, exist_ok=True)
        for old in os.listdir(out):
            if old.endswith(".png"):
                os.remove(f"{out}/{old}")
    first = next(iter(outs))
    for i, (key, glow, body, pro) in enumerate(panels()):
        html, shot = f"{first}/.page.html", f"{first}/.shot.png"
        with open(html, "w") as f:
            f.write(page(i, key, glow, body, pro, lang))
        subprocess.run([CHROME, "--headless", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        "--force-device-scale-factor=1", f"--window-size={W},{H}", "--virtual-time-budget=4000",
                        f"--screenshot={shot}", f"file://{html}"], check=True, capture_output=True)
        with Image.open(shot) as im:
            im = im.convert("RGB")
            for out, size in outs.items():
                (im if im.size == size else im.resize(size, Image.LANCZOS)).save(f"{out}/{i + 1}.png", optimize=True)
        os.remove(html)
        os.remove(shot)
    print(store, loc)


if __name__ == "__main__":
    stores = [sys.argv[2]] if len(sys.argv) > 2 else ["apple", "play"]
    langs = [sys.argv[3]] if len(sys.argv) > 3 else list(LOCALES)
    for one in stores:
        for language in langs:
            render(one, language, ROOT)
