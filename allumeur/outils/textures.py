"""Vraies textures photo (Poly Haven, licence CC0) préparées pour le jeu.
usage : python3 outils/textures.py <dossier des jpg d'origine>
Chaque photo est ramenée à une moyenne neutre : le jeu garde ses couleurs, la photo apporte la matière."""
import sys, os
import numpy as np
from PIL import Image, ImageFilter
S, D = sys.argv[1], os.path.join(os.path.dirname(__file__), '..', 'image', 'matieres')
# nom dans le jeu : (photo d'origine, taille, teinte gardée, aplanissement des grandes taches)
L = {'tole': ('green_metal_rust', 1024, .15, .5), 'usee': ('metal_plate_02', 1024, .5, .5), 'mur': ('blue_metal_plate', 1024, .05, .5), 'damier': ('metal_plate', 512, .12, .6),
     'roche': ('rock_boulder_dry', 1024, .5, .3), 'falaise': ('cliff_side', 1024, .35, .3), 'sable': ('sand_01', 1024, .3, .5), 'neige': ('snow_02', 1024, .2, .5), 'cendre': ('dark_rock_02', 1024, .4, .4), 'herbe': ('aerial_grass_rock', 1024, .5, .3), 'lune': ('moon_01', 1024, .3, .5), 'toile': ('rough_linen', 512, 0, .8)}
RUG = {'tole', 'usee', 'mur', 'damier'}
def boucle(a, r):  # flou qui se raccorde aux bords
    n = a.shape[0]; b = np.tile(a, (3, 3, 1)).clip(0, 1); im = Image.fromarray((b * 255).astype('uint8')).resize((n * 3 // 4,) * 2).filter(ImageFilter.GaussianBlur(r / 4)).resize((n * 3,) * 2, Image.BICUBIC); return np.asarray(im)[n:2 * n, n:2 * n].astype('f4') / 255
for nom, (src, n, teinte, plat) in L.items():
    lire = lambda t: Image.open(f'{S}/{src}-{t}.jpg').convert('RGB').resize((n, n), Image.LANCZOS)
    a = np.asarray(lire('diff')).astype('f4') / 255
    fl = boucle(a, n / 9); a = a * (1 - plat + plat * a.mean((0, 1)) / np.maximum(fl, .03))
    m = a.mean((0, 1)); neutre = a / m * .5; garde = a / m.mean() * .5; o = neutre * (1 - teinte) + garde * teinte
    e = o.std(); o = .5 + (o - .5) * min(1.9, max(1, .085 / max(e, 1e-3)))
    Image.fromarray((o.clip(0, 1) * 255).astype('uint8')).save(f'{D}/{nom}_c.webp', quality=80, method=6)
    lire('nor_gl').save(f'{D}/{nom}_n.webp', quality=82, method=6)
    if nom in RUG:
        r = np.asarray(lire('rough').convert('L')).astype('f4') / 255; r = .5 + (r - r.mean()) * 1.3; Image.fromarray((r.clip(0, 1) * 255).astype('uint8')).save(f'{D}/{nom}_r.webp', quality=78, method=6)
    print(nom, round(float(e), 3), o.mean((0, 1)).round(2), sum(os.path.getsize(f'{D}/{f}') for f in os.listdir(D) if f.startswith(nom + '_')) // 1024, 'Ko')
