import math, sys
from PIL import Image, ImageDraw

OUT = sys.argv[1]
S = 1024
K = 4                      # super-amostragem para bordas suaves
W = S * K

TOP = (0x00, 0xB0, 0x8A)   # verde-esmeralda claro
BOT = (0x00, 0x4D, 0x40)   # verde-petróleo escuro
WHITE = (255, 255, 255, 255)
GOLD = (0xF5, 0xB7, 0x01, 255)

def gradient(size):
    img = Image.new('RGB', (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x * 0.35 + y) / (size * 1.35)
            px[x, y] = tuple(round(TOP[i] + (BOT[i] - TOP[i]) * t) for i in range(3))
    return img

def thick_line(d, a, b, w, fill):
    (x1, y1), (x2, y2) = a, b
    dx, dy = x2 - x1, y2 - y1
    L = math.hypot(dx, dy)
    nx, ny = -dy / L * w / 2, dx / L * w / 2
    d.polygon([(x1 + nx, y1 + ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny), (x1 - nx, y1 - ny)], fill=fill)
    r = w / 2
    for (x, y) in (a, b):
        d.ellipse([x - r, y - r, x + r, y + r], fill=fill)

def draw_mark(img, scale=1.0, offset=(0, 0)):
    """Desenha o 'K' com seta. Coordenadas pensadas para 1024 px."""
    d = ImageDraw.Draw(img)
    cx, cy = 512, 512
    def P(x, y):
        return ((cx + (x - cx) * scale + offset[0]) * K, (cy + (y - cy) * scale + offset[1]) * K)
    w = 104 * scale * K
    # Haste vertical
    thick_line(d, P(340, 300), P(340, 724), w, WHITE)
    # Braço inferior
    thick_line(d, P(430, 585), P(650, 724), w, WHITE)
    # Braço superior em seta (dourado)
    a, b = P(352, 600), P(612, 362)
    thick_line(d, a, b, w, GOLD)
    # Ponta da seta
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy); ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    head_len, head_w = 170 * scale * K, 128 * scale * K
    tip = (b[0] + ux * head_len * 0.55, b[1] + uy * head_len * 0.55)
    base = (tip[0] - ux * head_len, tip[1] - uy * head_len)
    d.polygon([tip, (base[0] + nx * head_w, base[1] + ny * head_w), (base[0] - nx * head_w, base[1] - ny * head_w)], fill=GOLD)

def down(img):
    return img.resize((S, S), Image.LANCZOS)

# 1) Ícone completo (iOS / Play Store / Android legado): fundo + marca
full = gradient(W).convert('RGBA')
draw_mark(full, offset=(20, 0))
down(full).convert('RGB').save(f'{OUT}/icon.png')

# 2) Android adaptativo: primeiro plano transparente na zona segura (~66%)
fg = Image.new('RGBA', (W, W), (0, 0, 0, 0))
draw_mark(fg, scale=0.62, offset=(12, 0))
down(fg).save(f'{OUT}/icon_foreground.png')

# 3) Fundo do adaptativo
down(gradient(W)).save(f'{OUT}/icon_background.png')

# Pré-visualização em vários tamanhos (para conferir legibilidade)
prev = Image.new('RGB', (1024 + 512 + 180 + 96 + 120, 1024), (240, 240, 240))
x = 0
for size in (1024, 512, 180, 96, 48):
    im = Image.open(f'{OUT}/icon.png').resize((size, size), Image.LANCZOS)
    mask = Image.new('L', (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=int(size * 0.225), fill=255)
    prev.paste(im, (x, (1024 - size) // 2), mask)
    x += size + 24
prev.save(f'{OUT}/preview.png')
