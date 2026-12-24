# Ham veriden oyunun haritasını üretir (GitHub Actions çalıştırır).
import json, os

def load(n):
    with open('/tmp/' + n, encoding='utf-8') as f:
        return json.load(f)['features']

def polys(g):
    if not g: return []
    return g['coordinates'] if g['type'] == 'MultiPolygon' else [g['coordinates']]

def inside(x, y, r):
    c = False
    for i in range(len(r)):
        ax, ay = r[i][0], r[i][1]
        bx, by = r[i-1][0], r[i-1][1]
        if (ay > y) != (by > y) and x < (bx-ax)*(y-ay)/(by-ay)+ax:
            c = not c
    return c

old = []
for f in load('old.json'):
    p = f['properties']
    for poly in polys(f['geometry']):
        r = poly[0]
        xs = [q[0] for q in r]; ys = [q[1] for q in r]
        name = p.get('NAME') or p.get('SUBJECTO')
        if name:
            old.append((name, p.get('SUBJECTO') or name, r, min(xs), min(ys), max(xs), max(ys)))

def owner(x, y):
    for n, s, r, a, b, c, d in old:
        if a <= x <= c and b <= y <= d and inside(x, y, r):
            return n, s
    best = min(old, key=lambda o: min((q[0]-x)**2+(q[1]-y)**2 for q in o[2]))
    return best[0], best[1]

G = 0.06  # sadeleştirme: komşu illerin sınırları birbirine tam oturur
provs, edges = [], {}
for f in load('adm1.json'):
    p = {k.lower(): v for k, v in f['properties'].items()}
    rings = []
    for poly in polys(f['geometry']):
        out = []
        for q in poly[0]:
            v = (round(q[0]/G), round(q[1]/G))
            if not out or out[-1] != v: out.append(v)
        if len(out) > 1 and out[0] == out[-1]: out.pop()
        if len(out) >= 3: rings.append(out)
    if not rings: continue
    big = max(rings, key=len)
    x = sum(v[0] for v in big)/len(big)*G
    y = sum(v[1] for v in big)/len(big)*G
    if y < -60: continue
    n, s = owner(x, y)
    for r in rings:
        for i in range(len(r)):
            edges.setdefault(tuple(sorted((r[i-1], r[i]))), set()).add(n)
    provs.append({'n': p.get('name_tr') or p.get('name') or '?', 'o': n, 's': s,
                  'r': [[round(c*G, 2) for v in r for c in v] for r in rings]})

borders = [round(c*G, 2) for e, o in edges.items() if len(o) > 1 for v in e for c in v]

cities = []
for f in load('cities.json'):
    p = {k.lower(): v for k, v in f['properties'].items()}
    cap = p.get('featurecla', '').startswith('Admin-0 capital')
    pop = int(p.get('pop_max') or 0)
    if cap or pop > 30000 or p.get('featurecla', '').startswith('Admin-1'):
        x, y = f['geometry']['coordinates'][:2]
        cities.append({'n': p.get('name_tr') or p.get('name'), 'p': pop, 'c': cap, 'x': x, 'y': y})
cities.sort(key=lambda c: (not c['c'], -c['p']))

os.makedirs('data', exist_ok=True)
with open('data/map.json', 'w', encoding='utf-8') as f:
    json.dump({'provs': provs, 'borders': borders, 'cities': cities}, f, ensure_ascii=False, separators=(',', ':'))
print(len(provs), 'il,', len(cities), 'şehir')
