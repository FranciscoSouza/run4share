#!/usr/bin/env python3
"""Store phone screenshots for run4share: a headline and one line about
the feature, over the real screen in a phone frame, on brand blue.

Usage (from the repo root, Pillow installed):
  python3 tool/store/make_play_screenshots.py            # Google Play
  python3 tool/store/make_play_screenshots.py --apple    # App Store

Google Play: reads store/google-play/captures/<locale>/1.jpg ... 8.jpg
(Galaxy S22 captures, 1080 x 2340, in the order of SHOTS below) and writes
store/google-play/metadata/android/<locale>/images/phoneScreenshots/N.png
at 1080 x 1920 (9:16).

App Store: reads store/app-store/captures/<locale>/1.png ... 8.png (iPhone
screenshots, any size, same order) and writes
store/app-store/screenshots/<size>/<locale>/N.png at 1206 x 2622 (6.3",
"iPhone with Dynamic Island, medium display") and 1320 x 2868 (6.9"). Its captions are
APPLE_SHOTS; finished images (not phone screens) are drawn as cards.

A locale without its own capture falls back to en-US.
"""
import argparse
import glob
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LOCALES = ["en-US", "pt-BR", "es-ES", "fr-FR", "de-DE"]

# Layout is drawn 1080 wide; Apple's taller canvas is drawn at 1080 x 2347
# and scaled up to 1320 x 2868 when saved.
W = 1080
STORES = {
    "play": dict(captures="store/google-play/captures", ext="jpg",
                 out="store/google-play/metadata/android/{loc}/images/phoneScreenshots",
                 h=1920, size=None, phone_w=740),
    "apple": dict(captures="store/app-store/captures", ext="png",
                  out="store/app-store/screenshots/{size}/{loc}",
                  # 6.3" (iPhone with Dynamic Island, medium) and 6.9" (large).
                  h=2347, size={"6.3": (1206, 2622), "6.9": (1320, 2868)},
                  phone_w=840),
}
TOP = (0, 119, 189)        # brand blue #0077BD
BOTTOM = (0, 46, 74)       # deep blue
WHITE = (255, 255, 255)

# Status bar and navigation bar, as fractions of the capture's height:
# Android (Galaxy S22, 1080 x 2340: 96 and 150 px) and iPhone (status bar
# 59 pt of 874; the home indicator stays, it sits on the app's own bar).
CROP = {"play": (96 / 2340, 150 / 2340), "apple": (59 / 874, 0)}

# (headline, line about the feature) per screenshot, in capture order:
# 1 Home, 2 a Pro theme on a photo, 3 charts (Your data), 4 phrase and
# heart-rate chart in colour, 5 route, time and stamp, 6 photo effects,
# 7 share without watermark (Pro), 8 connect Strava.
SHOTS = {
    "en-US": [
        ("Make posts like these", "Templates for every kind of workout, ready in a tap."),
        ("Your photo. Your stats.", "Drag, resize, rotate and recolour every stat."),
        ("Charts from your real data", "Pace, heart rate, elevation and splits from your workouts."),
        ("Make it yours", "Phrases, colours and heart-rate charts on your photo."),
        ("Your route, your way", "Route, start time and stamps, in any colour."),
        ("Photo effects in one tap", "Black & white or high contrast, made for Stories."),
        ("Pay once. No watermark.", "Pro unlocks themes, charts, stickers and effects."),
        ("Connect Strava or Health Connect", "Your latest workouts, ready the moment you finish."),
    ],
    "pt-BR": [
        ("Crie posts como estes", "Modelos para todo tipo de treino, prontos num toque."),
        ("Sua foto. Seus números.", "Arraste, redimensione, gire e mude a cor de cada número."),
        ("Gráficos com seus dados reais", "Ritmo, frequência cardíaca, altimetria e parciais dos seus treinos."),
        ("Do seu jeito", "Frases, cores e gráficos de frequência cardíaca na sua foto."),
        ("Seu percurso, do seu jeito", "Percurso, horário e selos, na cor que quiser."),
        ("Efeitos de foto num toque", "Preto e branco ou alto contraste, feitos para stories."),
        ("Pague uma vez. Sem marca d'água.", "O Pro libera temas, gráficos, stickers e efeitos."),
        ("Conecte o Strava ou o Health Connect", "Seus treinos mais recentes, prontos assim que você termina."),
    ],
    "es-ES": [
        ("Crea publicaciones así", "Plantillas para cada tipo de entreno, listas en un toque."),
        ("Tu foto. Tus datos.", "Mueve, cambia el tamaño, gira y cambia el color de cada dato."),
        ("Gráficos con tus datos reales", "Ritmo, frecuencia cardiaca, desnivel y parciales de tus entrenos."),
        ("Hazlo tuyo", "Frases, colores y gráficos de frecuencia cardiaca en tu foto."),
        ("Tu ruta, a tu manera", "Ruta, hora de inicio y sellos, del color que quieras."),
        ("Efectos de foto en un toque", "Blanco y negro o alto contraste, hechos para historias."),
        ("Paga una vez. Sin marca de agua.", "Pro desbloquea temas, gráficos, stickers y efectos."),
        ("Conecta Strava o Health Connect", "Tus últimos entrenos, listos en cuanto terminas."),
    ],
    "fr-FR": [
        ("Crée des posts comme ceux-ci", "Des modèles pour chaque séance, prêts en un geste."),
        ("Ta photo. Tes stats.", "Déplace, redimensionne, fais pivoter et recolore chaque stat."),
        ("Des graphiques de tes vraies données", "Allure, fréquence cardiaque, dénivelé et temps intermédiaires."),
        ("À ta façon", "Phrases, couleurs et graphiques de fréquence cardiaque sur ta photo."),
        ("Ton tracé, à ta façon", "Tracé, heure de départ et tampons, dans la couleur de ton choix."),
        ("Des effets photo en un geste", "Noir et blanc ou contraste élevé, faits pour les stories."),
        ("Paie une fois. Sans filigrane.", "Pro débloque thèmes, graphiques, stickers et effets."),
        ("Connecte Strava ou Health Connect", "Tes dernières séances, prêtes dès que tu termines."),
    ],
    "de-DE": [
        ("Erstelle Posts wie diese", "Vorlagen für jedes Workout, mit einem Tipp bereit."),
        ("Dein Foto. Deine Werte.", "Jeden Wert verschieben, skalieren, drehen und umfärben."),
        ("Diagramme aus echten Daten", "Pace, Herzfrequenz, Höhenprofil und Splits deiner Workouts."),
        ("Mach es zu deinem", "Sprüche, Farben und Herzfrequenz-Diagramme auf deinem Foto."),
        ("Deine Strecke, dein Stil", "Strecke, Startzeit und Stempel, in jeder Farbe."),
        ("Fotoeffekte mit einem Tipp", "Schwarz-Weiß oder hoher Kontrast, gemacht für Stories."),
        ("Einmal zahlen. Kein Wasserzeichen.", "Pro schaltet Themes, Diagramme, Sticker und Effekte frei."),
        ("Verbinde Strava oder Health Connect", "Deine neuesten Workouts, bereit sobald du fertig bist."),
    ],
}


# App Store set (iPhone captures, 29 Nov 2026): 1 Home, 2 editor, 3-6
# finished images (heart-rate chart; phrase and start time; record label
# and route; race bib and splits), 7 My Creations, 8 connect Strava. A
# capture that isn't phone-shaped (a finished image) is drawn as a card,
# not inside a phone.
APPLE_SHOTS = {
    "en-US": [
        SHOTS["en-US"][0],
        SHOTS["en-US"][1],
        ("Charts from your real data", "Heart rate, pace, elevation and splits from your workouts."),
        ("Make it yours", "Phrases, start time and colours on your photo."),
        ("Your route, your records", "Your route and automatic labels like Record and Race day."),
        ("Themes for every run", "Race bib, receipt, scoreboard and more, with splits and charts."),
        ("Every image, kept for you", "Share again or edit anything you've made."),
        ("Connect Strava or Apple Health", "Your latest workouts, ready the moment you finish."),
    ],
    "pt-BR": [
        SHOTS["pt-BR"][0],
        SHOTS["pt-BR"][1],
        ("Gráficos com seus dados reais", "Frequência cardíaca, ritmo, altimetria e parciais dos seus treinos."),
        ("Do seu jeito", "Frases, horário de início e cores na sua foto."),
        ("Seu percurso, seus recordes", "Seu percurso e selos automáticos como Recorde e Dia de prova."),
        ("Temas para cada corrida", "Número de peito, recibo, placar e mais, com parciais e gráficos."),
        ("Todas as imagens guardadas", "Compartilhe de novo ou edite o que você já criou."),
        ("Conecte o Strava ou o Apple Health", "Seus treinos mais recentes, prontos assim que você termina."),
    ],
    "es-ES": [
        SHOTS["es-ES"][0],
        SHOTS["es-ES"][1],
        ("Gráficos con tus datos reales", "Frecuencia cardiaca, ritmo, desnivel y parciales de tus entrenos."),
        ("Hazlo tuyo", "Frases, hora de inicio y colores en tu foto."),
        ("Tu ruta, tus récords", "Tu ruta y etiquetas automáticas como Récord y Día de carrera."),
        ("Temas para cada carrera", "Dorsal, ticket, marcador y más, con parciales y gráficos."),
        ("Todas tus imágenes, guardadas", "Vuelve a compartir o edita lo que ya has creado."),
        ("Conecta Strava o Apple Health", "Tus últimos entrenos, listos en cuanto terminas."),
    ],
    "fr-FR": [
        SHOTS["fr-FR"][0],
        SHOTS["fr-FR"][1],
        ("Des graphiques de tes vraies données", "Fréquence cardiaque, allure, dénivelé et temps intermédiaires."),
        ("À ta façon", "Phrases, heure de départ et couleurs sur ta photo."),
        ("Ton tracé, tes records", "Ton tracé et des étiquettes automatiques comme Record et Jour de course."),
        ("Des thèmes pour chaque course", "Dossard, ticket, tableau d'affichage et plus, avec graphiques."),
        ("Toutes tes images, gardées", "Partage à nouveau ou modifie ce que tu as créé."),
        ("Connecte Strava ou Apple Health", "Tes dernières séances, prêtes dès que tu termines."),
    ],
    "de-DE": [
        SHOTS["de-DE"][0],
        SHOTS["de-DE"][1],
        ("Diagramme aus echten Daten", "Herzfrequenz, Pace, Höhenprofil und Splits deiner Workouts."),
        ("Mach es zu deinem", "Sprüche, Startzeit und Farben auf deinem Foto."),
        ("Deine Strecke, deine Rekorde", "Deine Strecke und automatische Labels wie Rekord und Wettkampftag."),
        ("Themes für jeden Lauf", "Startnummer, Kassenbon, Anzeigetafel und mehr, mit Splits."),
        ("Alle Bilder, gut aufbewahrt", "Teile erneut oder bearbeite alles, was du erstellt hast."),
        ("Verbinde Strava oder Apple Health", "Deine neuesten Workouts, bereit sobald du fertig bist."),
    ],
}


def font(name, size):
    return ImageFont.truetype(os.path.join(ROOT, "assets/fonts", name), size)


def wrap(draw, text, f, max_w):
    lines, line = [], ""
    for word in text.split():
        test = f"{line} {word}".strip()
        if draw.textlength(test, font=f) <= max_w or not line:
            line = test
        else:
            lines.append(line)
            line = word
    lines.append(line)
    return lines


def gradient(H):
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(TOP, BOTTOM)))
    # A soft light behind the phone.
    glow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(glow).ellipse((90, 520, W - 90, H - 220), fill=70)
    glow = glow.filter(ImageFilter.GaussianBlur(160))
    img.paste(Image.new("RGB", (W, H), (60, 170, 230)), (0, 0), glow)
    return img


def rounded_mask(size, radius):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius, fill=255)
    return mask


def phone(capture, width, crop):
    shot = Image.open(capture).convert("RGB")
    top, bottom = (round(shot.height * f) for f in crop)
    shot = shot.crop((0, top, shot.width, shot.height - bottom))
    scale = width / shot.width
    shot = shot.resize((width, int(shot.height * scale)), Image.LANCZOS)
    bezel, radius = 16, 56
    body = Image.new("RGBA", (shot.width + 2 * bezel, shot.height + 2 * bezel), (0, 0, 0, 0))
    ImageDraw.Draw(body).rounded_rectangle(
        (0, 0, body.width - 1, body.height - 1), radius + bezel, fill=(16, 18, 22, 255))
    body.paste(shot, (bezel, bezel), rounded_mask(shot.size, radius))
    return body


def card(capture, width):
    """A finished image (not a screen), as a rounded card with a white rim."""
    shot = Image.open(capture).convert("RGB")
    shot = shot.resize((width, round(shot.height * width / shot.width)), Image.LANCZOS)
    rim, radius = 10, 40
    body = Image.new("RGBA", (shot.width + 2 * rim, shot.height + 2 * rim), (0, 0, 0, 0))
    ImageDraw.Draw(body).rounded_rectangle(
        (0, 0, body.width - 1, body.height - 1), radius + rim, fill=(255, 255, 255, 255))
    body.paste(shot, (rim, rim), rounded_mask(shot.size, radius))
    return body


def screenshot(store, loc, n, capture, out):
    cfg = STORES[store]
    H = cfg["h"]
    img = gradient(H)
    d = ImageDraw.Draw(img)
    headline, line = (APPLE_SHOTS if store == "apple" else SHOTS)[loc][n - 1]

    size = 100
    f = font("BarlowCondensed-ExtraBoldItalic.ttf", size)
    lines = wrap(d, headline.upper(), f, W - 120)
    while len(lines) > 2 and size > 70:
        size -= 6
        f = font("BarlowCondensed-ExtraBoldItalic.ttf", size)
        lines = wrap(d, headline.upper(), f, W - 120)
    y = 110
    for text in lines:
        w = d.textlength(text, font=f)
        d.text(((W - w) / 2, y), text, font=f, fill=WHITE)
        y += int(size * 0.98)

    fs = font("Inter-Medium.ttf", 38)
    y += 22
    for text in wrap(d, line, fs, W - 170):
        w = d.textlength(text, font=fs)
        d.text(((W - w) / 2, y), text, font=fs, fill=(225, 238, 247))
        y += 52

    with Image.open(capture) as probe:
        phone_shaped = probe.height / probe.width > 1.8
    if phone_shaped:
        body = phone(capture, cfg["phone_w"], CROP[store])
    else:
        body = card(capture, min(W - 140, int((H - y - 170) * probe.width / probe.height)))
    top = max(y + 50, 470)
    if not phone_shaped:  # centred in the space under the caption
        top = y + (H - y - body.height) // 2
    shadow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(shadow).rounded_rectangle(
        ((W - body.width) // 2 + 10, top + 30, (W + body.width) // 2 - 10, top + body.height + 30),
        80, fill=150)
    shadow = shadow.filter(ImageFilter.GaussianBlur(40))
    img.paste(Image.new("RGB", (W, H), (0, 20, 35)), (0, 0), shadow)
    img.paste(body, ((W - body.width) // 2, top), body)
    if not cfg["size"]:
        img.save(out, optimize=True)
        return
    # App Store: one file per display size App Store Connect asks for.
    for label, size in cfg["size"].items():
        os.makedirs(os.path.dirname(out.format(size=label)), exist_ok=True)
        img.resize(size, Image.LANCZOS).save(out.format(size=label), optimize=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apple", action="store_true", help="App Store screenshots")
    store = "apple" if ap.parse_args().apple else "play"
    cfg = STORES[store]
    captures = os.path.join(ROOT, cfg["captures"])
    for loc in LOCALES:
        dest = os.path.join(ROOT, cfg["out"].format(loc=loc, size="{size}"))
        for label in cfg["size"] or [""]:
            folder = dest.format(size=label)
            os.makedirs(folder, exist_ok=True)
            for old in glob.glob(os.path.join(folder, "*.png")):
                os.remove(old)
        made = 0
        for n in range(1, len(SHOTS[loc]) + 1):  # 8 in both stores
            src = os.path.join(captures, loc, f"{n}.{cfg['ext']}")
            if not os.path.exists(src):
                src = os.path.join(captures, "en-US", f"{n}.{cfg['ext']}")
            if not os.path.exists(src):
                print(f"  missing capture {n}: {src}")
                continue
            screenshot(store, loc, n, src, os.path.join(dest, f"{n}.png"))
            made += 1
        print(f"{loc}: {made} screenshots")


if __name__ == "__main__":
    main()
