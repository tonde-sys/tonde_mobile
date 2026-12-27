from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageFilter

# Mêmes helpers que compose.py (lot 1-7), repris pour générer uniquement les
# captures RDV/créneaux sans recomposer les autres images.
# Chemins relatifs au dépôt : fonctionne en local comme sur CI.
ROOT = Path(__file__).resolve().parents[2]
F = str(ROOT / 'assets' / 'fonts') + '/'
G = str(Path(__file__).resolve().parent / 'rdv-mobile' / 'goldens') + '/'
OUT = str(Path(__file__).resolve().parent / 'rdv-mobile') + '/'


def font(n, s):
    return ImageFont.truetype(F + n, s)


W, H = 1800, 1600
PH = 1130
PW = int(780 * PH / 1688)
BLUE = (37, 99, 235)
INK = (17, 24, 39)
MUTED = (100, 110, 125)
RED = (220, 38, 38)
ORANGE = (194, 120, 3)
GREEN = (22, 140, 90)
ROSE = (204, 70, 110)


def bg():
    im = Image.new('RGB', (W, H))
    top = (244, 246, 252)
    bot = (226, 233, 250)
    d = ImageDraw.Draw(im)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)],
               fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)))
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
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, PW - 1, PH - 1], r - b, fill=255)
    frame.paste(shot, (b, b), mask)
    return frame


def shadow(im, frame, x, y):
    s = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ImageDraw.Draw(s).rounded_rectangle(
        [x + 10, y + 30, x + frame.width - 10, y + frame.height + 20], 60,
        fill=(30, 40, 80, 70))
    s = s.filter(ImageFilter.GaussianBlur(28))
    im.alpha_composite(s)
    im.alpha_composite(frame, (x, y))


def pill(d, cx, y, text, color):
    f = font('Inter-SemiBold.ttf', 30)
    tw = d.textlength(text, font=f)
    d.rounded_rectangle([cx - tw / 2 - 30, y, cx + tw / 2 + 30, y + 60], 30,
                        fill=color)
    d.text((cx, y + 30), text, font=f, fill='white', anchor='mm')


def arrow(d, cx, cy, label):
    d.ellipse([cx - 46, cy - 46, cx + 46, cy + 46], fill=BLUE)
    d.line([(cx - 20, cy), (cx + 16, cy)], fill='white', width=8)
    d.polygon([(cx + 24, cy), (cx + 6, cy - 16), (cx + 6, cy + 16)],
              fill='white')
    f = font('Inter-Medium.ttf', 26)
    y = cy + 76
    for line in label:
        d.text((cx, y), line, font=f, fill=MUTED, anchor='mm')
        y += 36


def compose(name, title, subtitle, left, right, trans):
    im = bg().convert('RGBA')
    d = ImageDraw.Draw(im)
    d.text((90, 70), 'TONDE', font=font('Inter-Bold.ttf', 30), fill=BLUE)
    d.text((90, 112), title, font=font('InterDisplay-Bold.ttf', 62), fill=INK)
    d.text((90, 196), subtitle, font=font('Inter-Regular.ttf', 32), fill=MUTED)
    fl, fr = phone(left[0]), phone(right[0])
    gap = W - 2 * fl.width
    xl = int(W / 2 - fl.width - 150)
    xr = int(W / 2 + 150)
    y = 280
    shadow(im, fl, xl, y)
    shadow(im, fr, xr, y)
    d = ImageDraw.Draw(im)
    for (lbl, col), x, f in ((left[1:], xl, fl), (right[1:], xr, fr)):
        pill(d, x + f.width / 2, y + f.height + 40, lbl, col)
    arrow(d, W // 2, y + f.height // 2, trans)
    im.convert('RGB').save(OUT + name, optimize=True)
    print(name)


# ── Lot B : Rendez-vous & créneaux (captures réelles, 2 écrans par image) ──
compose('01.png', 'Mes rendez-vous, puis le détail confirmé',
        'L’onglet Rendez-vous centralise les réservations ; le détail confirmé '
        'affiche l’horaire, le statut et les actions.',
        ('rdv_list.png', '1  ·  Mes rendez-vous', BLUE),
        ('booking_detail_confirmed.png', '2  ·  Détail confirmé', GREEN),
        ['Rendez-vous', 'confirmé'])

compose('02.png', 'Nouveau rendez-vous : agence, puis créneaux',
        'Le flux de réservation guide l’agence, puis le service et les '
        'créneaux disponibles du jour.',
        ('new_booking_agencies.png', '1  ·  Choix de l’agence', BLUE),
        ('new_booking_slots.png', '2  ·  Créneaux disponibles', GREEN),
        ['Choix d’', 'agence'])

compose('03.png', 'Rendez-vous confirmé, puis annulé',
        'Le statut du rendez-vous est visible et explicite : confirmé, '
        'ou annulé, avec la raison et l’horaire.',
        ('booking_detail_confirmed.png', '1  ·  Confirmé', GREEN),
        ('booking_detail_cancelled.png', '2  ·  Annulés', RED),
        ['Confirmé', 'ou annulé'])

compose('04.png', 'Mes rendez-vous : clair ou sombre',
        'L’application suit le thème du téléphone, sans rien perdre en '
        'lisibilité sur l’onglet Rendez-vous.',
        ('rdv_list.png', '1  ·  Thème clair', BLUE),
        ('rdv_list_dark.png', '2  ·  Thème sombre', INK),
        ['Thème du', 'téléphone'])
