"""Compose les planches « Institution discovery » (Lot 1) dans docs/images.

Lit les goldens déjà copiés dans `docs/images/rdv-mobile/goldens/` et produit
`05.png`, `06.png`, `07.png` à côté de la série RDV existante (`01`..`04`).

Usage (depuis la racine du dépôt mobile) :
    python docs/images/compose_discovery.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
F = str(ROOT / 'assets' / 'fonts') + '/'
G = str(HERE / 'rdv-mobile' / 'goldens') + '/'
OUT = str(HERE / 'rdv-mobile') + '/'


def font(n, s):
    return ImageFont.truetype(F + n, s)


W, H = 1800, 1600
PH = 1130
PW = int(780 * PH / 1688)
BLUE = (37, 99, 235)
INK = (17, 24, 39)
MUTED = (100, 110, 125)
GREEN = (22, 140, 90)
SLATE = (30, 41, 59)


def bg():
    im = Image.new('RGB', (W, H))
    top = (244, 246, 252)
    bot = (226, 233, 250)
    d = ImageDraw.Draw(im)
    for y in range(H):
        t = y / H
        d.line(
            [(0, y), (W, y)],
            fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)),
        )
    return im


def phone(path):
    shot = Image.open(G + path).convert('RGB').resize((PW, PH), Image.LANCZOS)
    b = 16
    r = 58
    fw, fh = PW + 2 * b, PH + 2 * b
    frame = Image.new('RGBA', (fw, fh), (0, 0, 0, 0))
    d = ImageDraw.Draw(frame)
    d.rounded_rectangle([0, 0, fw - 1, fh - 1], r, fill=(20, 22, 28, 255))
    mask = Image.new('L', (PW, PH), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, PW - 1, PH - 1], r - b, fill=255
    )
    frame.paste(shot, (b, b), mask)
    return frame


def shadow(im, frame, x, y):
    s = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ImageDraw.Draw(s).rounded_rectangle(
        [x + 10, y + 30, x + frame.width - 10, y + frame.height + 20],
        60,
        fill=(30, 40, 80, 70),
    )
    s = s.filter(ImageFilter.GaussianBlur(28))
    im.alpha_composite(s)
    im.alpha_composite(frame, (x, y))


def pill(d, cx, y, text, color):
    f = font('Inter-SemiBold.ttf', 30)
    tw = d.textlength(text, font=f)
    d.rounded_rectangle(
        [cx - tw / 2 - 30, y, cx + tw / 2 + 30, y + 60],
        30,
        fill=color,
    )
    d.text((cx, y + 30), text, font=f, fill='white', anchor='mm')


def arrow(d, cx, cy, label):
    d.ellipse([cx - 46, cy - 46, cx + 46, cy + 46], fill=BLUE)
    d.line([(cx - 20, cy), (cx + 16, cy)], fill='white', width=8)
    d.polygon([(cx + 24, cy), (cx + 6, cy - 16), (cx + 6, cy + 16)], fill='white')
    f = font('Inter-Medium.ttf', 25)
    y = cy + 76
    for line in label:
        d.text((cx, y), line, font=f, fill=MUTED, anchor='mm')
        y += 34


def wrap_text(d, text, font_obj, max_width):
    words = text.split()
    lines = []
    current = ''
    for word in words:
        trial = (current + ' ' + word).strip()
        if d.textlength(trial, font=font_obj) <= max_width or not current:
            current = trial
        else:
            lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines


def compose(name, title, subtitle, left, right, trans):
    im = bg().convert('RGBA')
    d = ImageDraw.Draw(im)
    d.text((90, 66), 'TONDE', font=font('Inter-Bold.ttf', 30), fill=BLUE)
    d.text(
        (90, 106),
        title,
        font=font('InterDisplay-Bold.ttf', 58),
        fill=INK,
    )
    sub_font = font('Inter-Regular.ttf', 29)
    for i, line in enumerate(wrap_text(d, subtitle, sub_font, W - 180)):
        d.text((90, 190 + i * 38), line, font=sub_font, fill=MUTED)
    fl, fr = phone(left[0]), phone(right[0])
    xl = int(W / 2 - fl.width - 150)
    xr = int(W / 2 + 150)
    y = 296
    shadow(im, fl, xl, y)
    shadow(im, fr, xr, y)
    d = ImageDraw.Draw(im)
    for (lbl, col), x, f in ((left[1:], xl, fl), (right[1:], xr, fr)):
        pill(d, x + f.width / 2, y + f.height + 40, lbl, col)
    arrow(d, W // 2, y + fl.height // 2 - 40, trans)
    im.convert('RGB').save(OUT + name, optimize=True)
    print(name)


compose(
    '05.png',
    'Créneaux : l’entreprise d’abord, puis le service',
    'Chaque institution présente son logo, son état Ouvert/Fermé, un aperçu de '
    'ses services avec le nombre de pièces à fournir et son prochain créneau.',
    ('discovery_slots_institutions.png', '1  ·  Par institution', BLUE),
    ('discovery_slots_services.png', '2  ·  Par service', GREEN),
    ['Logo, Ouvert/Fermé', 'et pièces à prévoir'],
)

compose(
    '06.png',
    'Fiche entreprise : tout savoir avant de se déplacer',
    'L’institution expose ses services, le nombre de pièces exigées par '
    'service, le choix de l’agence et les horaires jour par jour.',
    ('discovery_org_services.png', '1  ·  Onglet Services', BLUE),
    ('discovery_org_hours.png', '2  ·  Onglet Horaires', GREEN),
    ['Agences, services', 'et horaires'],
)

compose(
    '07.png',
    'Fiche service : savoir quoi apporter et comment ça se passe',
    'Les pièces à apporter forment une checklist interactive qui mémorise la '
    'progression du client, suivie des étapes du service. Flèche retour en haut à gauche.',
    ('discovery_service_detail.png', '1  ·  Checklist 2/4 prêtes', BLUE),
    ('discovery_service_detail_dark.png', '2  ·  Thème sombre', SLATE),
    ['Checklist des', 'pièces à apporter'],
)

compose(
    '08.png',
    'Navigation et coordonnées : toujours un retour visible',
    'Chaque écran secondaire garde une flèche de retour en haut à gauche. La fiche '
    'entreprise regroupe aussi les coordonnées, l’itinéraire et les services par agence.',
    ('discovery_agency_services.png', '1  ·  Services par agence', BLUE),
    ('discovery_org_info.png', '2  ·  Onglet Infos & contact', GREEN),
    ['Retour toujours', 'accessible'],
)
