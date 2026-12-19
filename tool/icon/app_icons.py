"""Custom app icons (Pro): renders every alternate icon from the default.

    python3 tool/icon/app_icons.py

Writes the iOS alternate icon sets, the Android adaptive icons and the
picker previews. The r4s colourways recolour the default icon pixel by
pixel; the sport icons draw Lucide glyphs (ISC licence), the same ones the
app uses. Keep the list in step with AppIconStyle (lib/features/app_icon/).
Needs Pillow and pycairo.
"""

import json
import math
import os
import re

import cairo
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

BG, WHITE, BLUE = (13, 12, 10), (255, 255, 255), (46, 146, 206)

# Lucide 24×24 paths.
GLYPHS = {
    'run': 'M4 16v-2.38C4 11.5 2.97 10.5 3 8c.03-2.72 1.49-6 4.5-6C9.37 2 10 3.8 10 5.5c0 3.11-2 5.66-2 8.68V16a2 2 0 1 1-4 0Z'
           'M20 20v-2.38c0-2.12 1.03-3.12 1-5.62-.03-2.72-1.49-6-4.5-6C14.63 6 14 7.8 14 9.5c0 3.11 2 5.66 2 8.68V20a2 2 0 1 0 4 0Z'
           'M16 17h4M4 13h4',
    'ride': 'M22 17.5a3.5 3.5 0 1 1-7 0a3.5 3.5 0 1 1 7 0Z M9 17.5a3.5 3.5 0 1 1-7 0a3.5 3.5 0 1 1 7 0Z'
            'M16 5a1 1 0 1 1-2 0a1 1 0 1 1 2 0Z M12 17.5V14l-3-3 4-3 2 3h2',
    'hike': 'm8 3 4 8 5-5 5 15H2L8 3z',
    'workout': 'M17.596 12.768a2 2 0 1 0 2.829-2.829l-1.768-1.767a2 2 0 0 0 2.828-2.829l-2.828-2.828a2 2 0 0 0-2.829 2.828l-1.767-1.768a2 2 0 1 0-2.829 2.829z'
               'M2.5 21.5l1.4-1.4 M20.1 3.9l1.4-1.4'
               'M5.343 21.485a2 2 0 1 0 2.829-2.828l1.767 1.768a2 2 0 1 0 2.829-2.829l-6.364-6.364a2 2 0 1 0-2.829 2.829l1.768 1.767a2 2 0 0 0-2.828 2.829z'
               'M9.6 14.4l4.8-4.8',
    'medal': 'M7.21 15 2.66 7.14a2 2 0 0 1 .13-2.2L4.4 2.8A2 2 0 0 1 6 2h12a2 2 0 0 1 1.6.8l1.6 2.14a2 2 0 0 1 .14 2.2L16.79 15'
             'M11 12 5.12 2.2 M13 12l5.88-9.8 M8 7h8 M17 17a5 5 0 1 1-10 0a5 5 0 1 1 10 0Z',
    'trophy': 'M6 9H4.5a2.5 2.5 0 0 1 0-5H6 M18 9h1.5a2.5 2.5 0 0 0 0-5H18 M4 22h16'
              'M10 14.66V17c0 .55-.47.98-.97 1.21C7.85 18.75 7 20.24 7 22'
              'M14 14.66V17c0 .55.47.98.97 1.21C16.15 18.75 17 20.24 17 22'
              'M18 2H6v7a6 6 0 0 0 12 0V2Z',
}

def hexc(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

# id, iOS/Android name, background, letters, the 4, glyph, glyph colour
ICONS = [
    ('white', 'White', '#FEFAF6', '#0D0C0A', '#2E92CE', None, None),
    ('black', 'Black', '#000000', '#FFFFFF', '#FFFFFF', None, None),
    ('mono', 'Mono', '#FFFFFF', '#000000', '#000000', None, None),
    ('neon', 'Neon', '#0D0C0A', '#C6FF00', '#FEFAF6', None, None),
    ('brasil', 'Brasil', '#009C3B', '#FFDF00', '#FEFAF6', None, None),
    ('run', 'Run', '#0077BD', None, None, 'run', '#FEFAF6'),
    ('ride', 'Ride', '#0D0C0A', None, None, 'ride', '#5FACDB'),
    ('hike', 'Hike', '#2F6B3E', None, None, 'hike', '#FEFAF6'),
    ('workout', 'Workout', '#FF6659', None, None, 'workout', '#0D0C0A'),
    ('medal', 'Medal', '#F59A1F', None, None, 'medal', '#0D0C0A'),
    ('trophy', 'Trophy', '#FFC83D', None, None, 'trophy', '#0D0C0A'),
]


def tokens(d):
    return re.findall(r'[A-Za-z]|-?(?:\d+\.\d*|\.\d+|\d+)(?:e-?\d+)?', d)


def arc(ctx, x1, y1, rx, ry, phi, large, sweep, x2, y2):
    # SVG endpoint arc to centre form (rx == ry in Lucide, phi 0).
    if x1 == x2 and y1 == y2:
        return
    dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    r = rx
    d2 = dx * dx + dy * dy
    if d2 > r * r:
        r = math.sqrt(d2)
    q = math.sqrt(max(0.0, (r * r - d2) / d2))
    if large == sweep:
        q = -q
    cx = (x1 + x2) / 2 + q * dy
    cy = (y1 + y2) / 2 - q * dx
    a1 = math.atan2(y1 - cy, x1 - cx)
    a2 = math.atan2(y2 - cy, x2 - cx)
    (ctx.arc if sweep else ctx.arc_negative)(cx, cy, r, a1, a2)


def draw_path(ctx, d):
    t = tokens(d)
    i, cmd = 0, None
    x = y = sx = sy = 0.0
    lastc = None

    def num():
        nonlocal i
        v = float(t[i])
        i += 1
        return v

    while i < len(t):
        if t[i].isalpha():
            cmd = t[i]
            i += 1
        rel = cmd.islower()
        c = cmd.upper()
        ox, oy = (x, y) if rel else (0, 0)
        if c == 'M':
            x, y = num() + ox, num() + oy
            ctx.move_to(x, y)
            sx, sy = x, y
            cmd = 'l' if rel else 'L'
        elif c == 'L':
            x, y = num() + ox, num() + oy
            ctx.line_to(x, y)
        elif c == 'H':
            x = num() + ox
            ctx.line_to(x, y)
        elif c == 'V':
            y = num() + oy
            ctx.line_to(x, y)
        elif c == 'C':
            x1, y1, x2, y2 = num() + ox, num() + oy, num() + ox, num() + oy
            x, y = num() + ox, num() + oy
            ctx.curve_to(x1, y1, x2, y2, x, y)
            lastc = (x2, y2)
        elif c == 'A':
            rx, ry, phi, la, sw = num(), num(), num(), num(), num()
            nx, ny = num() + ox, num() + oy
            arc(ctx, x, y, rx, ry, phi, int(la), int(sw), nx, ny)
            x, y = nx, ny
        elif c == 'Z':
            ctx.close_path()
            x, y = sx, sy
        else:
            raise ValueError(c)


def glyph(size, name, colour, box, background=None):
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    ctx = cairo.Context(surface)
    if background:
        ctx.set_source_rgb(*[v / 255 for v in hexc(background)])
        ctx.paint()
    scale = size * box / 24
    ctx.translate((size - 24 * scale) / 2, (size - 24 * scale) / 2)
    ctx.scale(scale, scale)
    draw_path(ctx, GLYPHS[name])
    ctx.set_line_width(2)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    ctx.set_source_rgb(*[v / 255 for v in hexc(colour)])
    ctx.stroke()
    buf = bytes(surface.get_data())
    im = Image.frombuffer('RGBA', (size, size), buf, 'raw', 'BGRa', 0, 1)
    return im.copy()


def recolour(src, bg, letters, four):
    """Each pixel of the default is a mix of its background, white and
    blue; the same mix of the new colours."""
    src = src.convert('RGBA')
    out = []
    a, b = WHITE, BLUE
    ab = [b[k] - a[k] for k in range(3)]
    abl = sum(v * v for v in ab)
    for r, g, bl, al in src.getdata():
        c = (r, g, bl)
        # How blue, between white and blue.
        t = sum((c[k] - a[k]) * ab[k] for k in range(3)) / abl
        t = min(1.0, max(0.0, t))
        ink = [a[k] + ab[k] * t for k in range(3)]
        # How much ink over the background.
        den = sum((ink[k] - BG[k]) ** 2 for k in range(3))
        s = sum((c[k] - BG[k]) * (ink[k] - BG[k]) for k in range(3)) / den
        s = min(1.0, max(0.0, s))
        newink = [letters[k] + (four[k] - letters[k]) * t for k in range(3)]
        if bg is None:  # transparent foreground: ink alpha only
            out.append(tuple(round(v) for v in newink) + (al,))
        else:
            px = [bg[k] + (newink[k] - bg[k]) * s for k in range(3)]
            out.append(tuple(round(v) for v in px) + (255,))
    im = Image.new('RGBA', src.size)
    im.putdata(out)
    return im


def write(path, im):
    path = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


def main():
    ios_default = Image.open(os.path.join(
        ROOT, 'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png'))
    fg_default = Image.open(os.path.join(
        ROOT, 'android/app/src/main/res/drawable-xxxhdpi/ic_launcher_foreground.png'))
    res = 'android/app/src/main/res'
    write('assets/app_icons/standard.png', ios_default.convert('RGB').resize((180, 180), Image.LANCZOS))
    colours = []
    for id_, name, bg, letters, four, g, gc in ICONS:
        if g:
            big = glyph(1024, g, gc, 0.52, background=bg)
            fg = glyph(432, g, gc, 0.6)
            mono = glyph(432, g, '#FFFFFF', 0.6)
            write(f'{res}/drawable-nodpi/ic_launcher_{id_}_monochrome.png', mono)
            mono_ref = f'@drawable/ic_launcher_{id_}_monochrome'
        else:
            big = recolour(ios_default, hexc(bg), hexc(letters), hexc(four))
            fg = recolour(fg_default, None, hexc(letters), hexc(four))
            mono_ref = '@drawable/ic_launcher_monochrome'
        big = big.convert('RGB')  # App Store: no alpha
        iconset = f'ios/Runner/Assets.xcassets/AppIcon-{name}.appiconset'
        write(f'{iconset}/icon.png', big)
        with open(os.path.join(ROOT, iconset, 'Contents.json'), 'w') as f:
            json.dump({
                'images': [{'filename': 'icon.png', 'idiom': 'universal',
                            'platform': 'ios', 'size': '1024x1024'}],
                'info': {'author': 'xcode', 'version': 1},
            }, f, indent=2)
            f.write('\n')
        write(f'assets/app_icons/{id_}.png', big.resize((180, 180), Image.LANCZOS))
        write(f'{res}/drawable-nodpi/ic_launcher_{id_}_foreground.png', fg)
        colours.append(f'    <color name="ic_launcher_{id_}_background">{bg}</color>')
        with open(os.path.join(ROOT, res, f'mipmap-anydpi-v26/ic_launcher_{id_}.xml'), 'w') as f:
            f.write(f'''<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by tool/icon/app_icons.py. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
  <background android:drawable="@color/ic_launcher_{id_}_background"/>
  <foreground>
      <inset
          android:drawable="@drawable/ic_launcher_{id_}_foreground"
          android:inset="16%" />
  </foreground>
  <monochrome>
      <inset
          android:drawable="{mono_ref}"
          android:inset="16%" />
  </monochrome>
</adaptive-icon>
''')
    with open(os.path.join(ROOT, res, 'values/app_icons.xml'), 'w') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n'
                '<!-- Generated by tool/icon/app_icons.py. -->\n<resources>\n'
                + '\n'.join(colours) + '\n</resources>\n')
    print('names:', ' '.join(f'AppIcon-{i[1]}' for i in ICONS))


main()
