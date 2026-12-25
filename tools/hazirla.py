# Ham veriden oyunun haritasını üretir (GitHub Actions çalıştırır).
import json, math, os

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

G = 0.04
def deg(v): return [round(c*G, 3) for c in v]
def segs(r): return [tuple(sorted((r[i-1], r[i]))) for i in range(len(r))]

def simple(r):
    out, st, pos = [], [], {}
    for v in r:
        if v in pos:
            i = pos[v]; loop = st[i:]
            for w in loop[1:]: del pos[w]
            del st[i+1:]
            if len(loop) >= 3: out.append(loop)
        else:
            pos[v] = len(st); st.append(v)
    if len(st) >= 3: out.append(st)
    return out

units, edges = [], {}
for f in load('adm1.json'):
    p = {k.lower(): v for k, v in f['properties'].items()}
    rings = []
    for poly in polys(f['geometry']):
        out = []
        for q in poly[0]:
            v = (round(q[0]/G), round(q[1]/G))
            if not out or out[-1] != v: out.append(v)
        if len(out) > 1 and out[0] == out[-1]: out.pop()
        rings += simple(out)
    if not rings: continue
    big = max(rings, key=len)
    x = sum(v[0] for v in big)/len(big)*G
    y = sum(v[1] for v in big)/len(big)*G
    if y < -60: continue
    area = sum(abs(sum(r[i-1][0]*r[i][1]-r[i][0]*r[i-1][1] for i in range(len(r))))/2 for r in rings)
    area *= G*G*math.cos(math.radians(y))
    i = len(units)
    who = owner(x, y)[0]
    land = p.get('admin')
    name = p.get('name_tr') or p.get('name') or '?'
    if 'Turkey' in who: who = 'Turkey'
    if who == 'White Russia' and x < 27: who = 'Poland'
    if 'Soviet' in who or 'Russia' in who or 'Byelorus' in who or 'Ukrain' in who or who == 'USSR': who = 'USSR'
    if 'Prussia' in who: who = 'Germany'
    if land == 'Turkey' and name != 'Hatay': who = 'Turkey'
    if land in ('Armenia', 'Georgia', 'Azerbaijan', 'Kazakhstan', 'Uzbekistan', 'Turkmenistan', 'Tajikistan', 'Kyrgyzstan') or (land == 'Russia' and x > 45) or (land == 'Ukraine' and x > 29) or (land == 'Belarus' and x > 28):
        who = 'USSR'
    units.append({'n': name, 'o': who, 'r': rings, 'a': area, 'x': x, 'y': y})
    for r in rings:
        for e in segs(r): edges.setdefault(e, set()).add(i)

# Köşeleri yumuşat: ortak noktalar aynı yere taşındığı için aralarda boşluk kalmaz.
adj = {}
for a, b in edges:
    adj.setdefault(a, set()).add(b); adj.setdefault(b, set()).add(a)
soft = {v: v for v in adj}
for _ in range(2):
    soft = {v: (tuple(0.5*soft[v][k] + 0.25*sum(soft[n][k] for n in adj[v]) for k in (0, 1)) if len(adj[v]) == 2 else soft[v]) for v in adj}
def deg(v): return [round(c*G, 3) for i in range(0, len(v), 2) for c in soft[(v[i], v[i+1])]]

# Veri boşluklarından oluşan sahte gölleri doldur (büyük göller kalır).
open_edges = [e for e, s in edges.items() if len(s) == 1]
nbr = {}
for a, b in open_edges:
    nbr.setdefault(a, []).append(b); nbr.setdefault(b, []).append(a)
boxes = [[(min(v[0] for v in r), min(v[1] for v in r), max(v[0] for v in r), max(v[1] for v in r), r) for r in u['r']] for u in units]
done, filled = set(), 0
for a, b in open_edges:
    if (a, b) in done: continue
    done.add((a, b)); path = [a, b]
    while path[-1] != a:
        cur = path[-1]
        nxt = next((n for n in nbr[cur] if tuple(sorted((cur, n))) not in done), None)
        if nxt is None: break
        done.add(tuple(sorted((cur, nxt)))); path.append(nxt)
    if path[-1] != a: continue
    for loop in simple(path[:-1]):
        size_deg = abs(sum(loop[i-1][0]*loop[i][1]-loop[i][0]*loop[i-1][1] for i in range(len(loop))))/2*G*G
        if size_deg > 0.3: continue
        point = None
        for i in range(len(loop)):
            p, q = loop[i-1], loop[i]
            dx, dy = q[0]-p[0], q[1]-p[1]; n = math.hypot(dx, dy)
            for side in (0.2, -0.2):
                t = ((p[0]+q[0])/2 - dy/n*side, (p[1]+q[1])/2 + dx/n*side)
                if inside(t[0], t[1], loop): point = t; break
            if point: break
        if not point: continue
        x, y = point
        if any(x0 <= x <= x1 and y0 <= y <= y1 and inside(x, y, r) for bs in boxes for x0, y0, x1, y1, r in bs): continue
        keys = [k for k in segs(loop) if k in edges]
        if not keys: continue
        units[min(edges[keys[0]])]['r'].append(loop); filled += 1
        for k in keys: edges.pop(k, None)
print(filled, 'boşluk dolduruldu')

cities = []
for f in load('cities.json'):
    p = {k.lower(): v for k, v in f['properties'].items()}
    x, y = f['geometry']['coordinates'][:2]
    cities.append({'n': p.get('name_tr') or p.get('name'), 'p': int(p.get('pop_max') or 0),
                   'c': p.get('featurecla', '').startswith('Admin-0 capital'), 'x': x, 'y': y})

near = [set() for _ in units]
for s in edges.values():
    for i in s: near[i] |= s - {i}

owners = {}
for i, q in enumerate(units): owners.setdefault(q['o'], []).append(i)
regions, shown = [], []
for o, ids in owners.items():
    total = sum(units[i]['a'] for i in ids)
    large = total > 40
    target = int(min(40, 30+(total-40)/40)) if large else int(min(15, 5+total/4))
    if o == 'Turkey': target = 22
    def gap(p, q):
        def mid(g):
            w = sum(units[i]['a'] for i in groups[g]) or 1
            return [sum(units[i][k]*units[i]['a'] for i in groups[g])/w for k in ('x', 'y')]
        return math.dist(mid(p), mid(q))
    groups = {i: [i] for i in ids}
    of = {i: i for i in ids}
    size = {i: units[i]['a'] for i in ids}
    frozen = set()
    while len(groups) > target:
        pool = [g for g in groups if g not in frozen]
        if not pool: break
        a = min(pool, key=size.get)
        nb = {of[j] for i in groups[a] for j in near[i] if j in of} - {a}
        if nb: b = min(nb, key=lambda g: (size[g] + size[a]) * (0.3 + gap(a, g))**2)
        else:
            d = lambda g: (units[g]['x']-units[a]['x'])**2+(units[g]['y']-units[a]['y'])**2
            close = [g for g in groups if g != a and d(g) < 100]
            if not close:
                frozen.add(a); continue
            b = min(close, key=d)
        for i in groups[a]: of[i] = b
        groups[b] += groups.pop(a)
        size[b] += size.pop(a)
    made = []
    for g in groups.values():
        rings = [r for i in g for r in units[i]['r']]
        xs = [v[0]*G for r in rings for v in r]; ys = [v[1]*G for r in rings for v in r]
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        inner = [c for c in cities if x0 <= c['x'] <= x1 and y0 <= c['y'] <= y1 and any(inside(c['x']/G, c['y']/G, r) for r in rings)]
        best = max(inner, key=lambda c: (c['c'], c['p']), default=None)
        main = max(g, key=lambda i: units[i]['a'])
        city = dict(best) if best else {'n': units[main]['n'], 'p': 0, 'c': False, 'x': units[main]['x'], 'y': units[main]['y']}
        if o == 'Turkey' and any(units[i]['n'] == 'Sivas' for i in g):
            sv = units[next(i for i in g if units[i]['n'] == 'Sivas')]
            city.update(n='Sivas', x=sv['x'], y=sv['y'], p=max(city['p'], 500000), c=False)
        count = {}
        for r in rings:
            for e in segs(r): count[e] = count.get(e, 0)+1
        made.append(({'n': city['n'], 'o': o, 's': o, 'r': [deg([c for v in r for c in v]) for r in rings],
                      'e': deg([c for e, k in count.items() if k == 1 for v in e for c in v]), 'u': False}, city, size[of[g[0]]]))
    k = max(1, round(len(made)*(0.30 if large else 0.15)))
    top = sorted(made, key=lambda m: (m[1]['n'] == 'Sivas', m[1]['c'], m[1]['p'], m[2]), reverse=True)[:k]
    for reg, city, _ in made:
        reg['u'] = city['u'] = any(reg is t[0] for t in top)
        regions.append(reg); shown.append(city)

borders, coast, outlines = [], [], {}
for e, s in edges.items():
    who = {units[i]['o'] for i in s}
    if len(s) == 1 or len(who) > 1:
        for o in who: outlines.setdefault(o, []).extend(deg([c for v in e for c in v]))
    flat = deg([c for v in e for c in v])
    if len(s) == 1: coast += flat
    elif len({units[i]['o'] for i in s}) > 1: borders += flat
shown.sort(key=lambda c: (not c['c'], not c['u'], -c['p']))
provs, cities = regions, shown

os.makedirs('data', exist_ok=True)
with open('data/map.json', 'w', encoding='utf-8') as f:
    json.dump({'provs': provs, 'borders': borders, 'coast': coast, 'cities': cities, 'outlines': outlines}, f, ensure_ascii=False, separators=(',', ':'))
print(len(provs), 'il,', len(cities), 'şehir')
