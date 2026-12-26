# Vrais ciels et vrai éclairage de hangar (Poly Haven, CC0) : python3 ciels.py <dossier des .hdr>
# Chaque point est gardé en racine carrée (x = v² * 6) pour que le soleil reste éblouissant dans une image ordinaire.
import cv2, numpy as np, sys, os
S = sys.argv[1]; D = os.path.join(os.path.dirname(__file__), '..', 'image', 'ciels')
def code(a, mil): a = a / np.median(a[..., 1]) * mil; return (np.sqrt(np.clip(a / 6, 0, 1)) * 255 + .5).astype('uint8')
for n, f in dict(cumulus='sunflowers', braise='belfast_sunset', soir='evening_road_01', voile='kloppenheim_07', orage='table_mountain_2', crepuscule='industrial_sunset').items():
    a = cv2.imread(f'{S}/4k/{f}_puresky.hdr', -1); h, w = a.shape[:2]; g = cv2.GaussianBlur(a.mean(2)[:h // 2 + 8], (31, 31), 0); y, x = np.unravel_index(g.argmax(), g.shape)
    a = np.roll(a, w // 2 - x, 1)[:h // 2]; b = cv2.resize(a, (3072, 768), interpolation=cv2.INTER_AREA); cv2.imwrite(f'{D}/{n}.webp', code(b, .42), [cv2.IMWRITE_WEBP_QUALITY, 88]); print(n, 'soleil à', round(90 - y / h * 180), 'degrés', os.path.getsize(f'{D}/{n}.webp') // 1024, 'Ko')
a = cv2.resize(cv2.imread(f'{S}/hangar_interior.hdr', -1), (512, 256), interpolation=cv2.INTER_AREA); cv2.imwrite(f'{D}/hangar.webp', code(a, .3), [cv2.IMWRITE_WEBP_QUALITY, 92])
