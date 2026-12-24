#!/usr/bin/env python3
"""Choisit où poser la garnison de chaque lieu, d'après les mesures de tools/sites_forts.gd.
usage : place_forts.py mesures0.json mesures1.json ...   (réécrit la rubrique « lieux » de data/forts.json)
Un lieu marqué "main": true garde ses positions choisies à la main."""
import json, math, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
PATH = os.path.join(HERE, '..', 'data', 'forts.json')
SIZE = {'petit': dict(lieutenants=1, gardes=1, coffres=2, cachettes=3), 'moyen': dict(lieutenants=2, gardes=2, coffres=3, cachettes=4), 'grand': dict(lieutenants=2, gardes=3, coffres=3, cachettes=6)}


def d(a, b):
    return math.dist(a[:3], b[:3])


# mauvais emplacements constatés en jeu (essai « forts »), et compléments choisis à la main
EXCLU = {'crypte': [[-0.45, 0.2, -23.2]], 'citadelle_celeste': [[17.53, 0.2, -4.22]]}
AJOUT = {'tour_balise': {'documents': [[-0.6, 0.2, -4.8, 0.0]]}}


def key(p):
    return (p[0], p[1], p[2])


def along(p, road, gap, tall):
    """L'objet p, haut de tall, gêne-t-il ce trajet ? Le dernier mètre et demi ne compte pas pour son propre accès."""
    for a, c in zip(road, road[1:]):
        v = [c[i] - a[i] for i in range(3)]
        h = (v[0] ** 2 + v[2] ** 2) or 1e-9
        t = max(0.0, min(1.0, ((p[0] - a[0]) * v[0] + (p[2] - a[2]) * v[2]) / h))
        q = [a[i] + v[i] * t for i in range(3)]
        if math.hypot(p[0] - q[0], p[2] - q[2]) < gap and -2.4 < q[1] - p[1] < tall:  # un objet haut bouche aussi la volée du dessus
            return True
    return False


def near_road(p, m, gap, tall=3.6):
    return any(along(p, r, gap, tall) for r in m['roads'] + [m['road']])


def place(m, f, nom):
    n = SIZE[f['taille']]
    b = m['bounds']
    inside = lambda p, g=0.0: b[0] + g <= p[0] <= b[3] - g and b[1] <= p[1] <= b[4] and b[2] + g <= p[2] <= b[5] - g
    pts = [p for p in m['points'] if inside(p, 0.8) and all(d(p, a) > a[3] for a in m['avoid'])]
    pts = [p for p in pts if all(d(p, e) > 1.6 for e in EXCLU.get(nom, []))]
    top = max(p[3] for p in pts)
    # encombrement de chaque objet : (hauteur, écart à garder avec tout trajet)
    ALARM, LOOKOUT, CHEST, DESK, RELIC, TRUNK = (3.6, 1.8), (3.0, 1.3), (2.0, 1.4), (2.0, 1.35), (2.4, 1.35), (2.0, 1.65)

    def clear(p, kind):
        return p[9] < 0.3 and p[8] >= 2 * kind[1] - 0.8 and not near_road(p, m, kind[1], kind[0])

    roomy = {k: {key(p) for p in pts if clear(p, k)} for k in (ALARM, LOOKOUT, CHEST, DESK, RELIC, TRUNK)}
    print(f['alarme'], len(pts), 'points,', [len(v) for v in roomy.values()], 'pour les objets')
    used = []
    placed = []  # objets solides : (point, hauteur, écart)
    trips = []  # trajets à garder libres pour y accéder

    def pick(score, ok, gap=3.0, solid=False):
        for loose in (1.0, 0.7, 0.45):
            best = [p for p in pts if (not solid or key(p) in roomy[solid]) and all(d(p, u) > gap * loose for u in used)]
            best = [p for p in best if not any(along(o, p[10], k[1], k[0]) for o, k in placed)]  # rien ne barre son accès
            if solid:
                best = [p for p in best if not any(along(p, r, solid[1], solid[0]) for r in trips)]
            strict = [p for p in best if ok(p)]
            if strict:
                best = strict
                break
        if not best:
            return None
        p = max(best, key=score)
        used.append(p)
        trips.append(p[10])
        if solid:
            placed.append((p, solid))
        return p

    out = {}
    cap = pick(lambda p: p[3] / top + 0.12 * p[4], lambda p: p[4] >= 2.0 and p[3] < top * 0.97, 0)
    out['capitaine'] = [cap, step(pts, cap, m)]
    al = pick(lambda p: -abs(p[3] / top - 0.62) * 3 - abs(d(p, cap) - 11) * 0.08 + 0.1 * p[4], lambda p: p[4] >= 1.2 and p[8] > 4.4 and d(p, cap) > 5, solid=ALARM)
    out['alarme'] = al
    for role, frac in (('lieutenants', (0.72, 0.45)), ('gardes', (0.3, 0.55, 0.82))):
        out[role] = []
        for i in range(n[role]):
            p = pick(lambda p: -abs(p[3] / top - frac[i]) * 4 + 0.15 * p[4], lambda p: p[4] >= 1.2 and p[3] > 9, 4.5)
            out[role].append([p, step(pts, p, m)])
    guards = [r[0] for k in ('lieutenants', 'gardes') for r in out[k]]
    wall = lambda p: 0.35 < p[5] < 1.15
    high = max(p[1] for p in pts)
    safe = [p for p in pts if key(p) in roomy[LOOKOUT]]
    high = max(p[1] for p in safe)
    seen = [p for p in safe if p[1] > high - 0.6 and all(d(p, u) > 2.5 for u in used)]
    seen = seen or [p for p in safe if all(d(p, u) > 2.0 for u in used)]
    free = [p for p in seen if not any(along(o, p[10], k[1], k[0]) for o, k in placed) and not any(along(p, r, LOOKOUT[1], LOOKOUT[0]) for r in trips)]
    free = free or [p for p in safe if not any(along(o, p[10], k[1], k[0]) for o, k in placed) and not any(along(p, r, LOOKOUT[1], LOOKOUT[0]) for r in trips)]
    seen = free or seen
    look = max(seen, key=lambda p: -p[3] if high - min(q[1] for q in pts) > 2 else (-abs(p[3] - 9)))
    used.append(look)
    trips.append(look[10])
    placed.append((look, LOOKOUT))
    out['guet'] = look
    out['coffres'] = [pick(lambda p: p[3] / top + min([d(p, u) for u in out.get('coffres', []) if u] + [14]) * 0.05 - 0.6 * abs(p[3] / top - fr), wall, 4.0, CHEST) for fr in (1.0, 0.6, 0.35)[:n['coffres']]]
    out['prisonnier'] = pick(lambda p: p[3] / top + 0.04 * min(d(p, cap), 10), lambda p: wall(p) and p[3] > top * 0.5, 3.5, RELIC)
    out['documents'] = [pick(lambda p: -abs(p[3] / top - fr), wall, 3.5, DESK) for fr in (0.25, 0.65)[:len(f['documents'])]]
    out['cachettes'] = []
    for i in range(n['cachettes']):
        fr = (i + 0.7) / n['cachettes']
        out['cachettes'].append(pick(lambda p: -abs(p[3] / top - fr) * 3 - 0.06 * abs(min(d(p, g) for g in guards) - 6), lambda p: p[4] <= 1.2 and p[5] < 1.6, 3.2, TRUNK))
    s = m['spawn']
    door = [p for p in pts if 1.5 < p[3] < 14 and p[4] >= 1.2]
    out['renforts'] = sorted(door or pts, key=lambda p: abs(p[3] - 6))[:2]
    out['grille'] = gate(m)
    for k in ('coffres', 'documents', 'cachettes'):  # un petit lieu en porte moins
        out[k] = [p for p in out[k] if p]
    out.update(AJOUT.get(nom, {}))
    return {k: tidy(v) for k, v in out.items()}


def step(pts, p, m):
    """Second point de ronde : à 4-8 m, au même niveau, dégagé."""
    c = [q for q in pts if 3.5 < d(p, q) < 9 and abs(q[1] - p[1]) < 0.4 and q[4] >= 1.2 and abs(q[3] - p[3]) < 9]
    return max(c, key=lambda q: d(p, q)) if c else p


def gate(m):
    """Le passage le plus étroit des 14 premiers mètres, au moins 2,5 m après l'entrée."""
    road = m['road']
    best = None
    run = 0.0
    P = m['points']
    b = m['bounds']
    for a, c in zip(road, road[1:]):
        L = d(a, c)
        k = max(1, int(L / 0.5))
        for i in range(k):
            q = [a[j] + (c[j] - a[j]) * i / k for j in range(3)]
            s = run + L * i / k
            if not (2.5 < s < 16) or abs(c[1] - a[1]) > 0.35 * L or not (b[0] <= q[0] <= b[3] and b[2] <= q[2] <= b[5]):
                continue
            best = best or q
        run += L
    return best or []


def r3(p):
    return [round(v, 2) for v in p[:3]] + ([p[7]] if len(p) > 7 else [])  # x, y, z, orientation (dos au mur)


def tidy(v):
    if v and isinstance(v[0], list):
        return [tidy(q) for q in v]
    return r3(v) if v else v


if __name__ == '__main__':
    data = json.load(open(PATH))
    m = {}
    for f in sys.argv[1:]:
        m.update(json.load(open(f)))
    for id, f in data['forts'].items():
        if not f.get('main'):
            f['lieux'] = place(m[id], f, id)
            print(id, json.dumps(f['lieux'], ensure_ascii=False))
    json.dump(data, open(PATH, 'w'), ensure_ascii=False, indent=1)
