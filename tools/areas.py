"""بيولّد assets/areas.json: حدود المحافظات اللي منخدمها (من geoBoundaries)."""
import json
import urllib.request

URL = ('https://github.com/wmgeolab/geoBoundaries/raw/main/releaseData/gbOpen/'
       'SYR/ADM1/geoBoundaries-SYR-ADM1.geojson')
# المحافظة: (رمز ISO، أسماء محتملة، نقطة لازم تكون جوّاها)
WANTED = {
    'درعا': ('SY-DR', ('dara', 'daraa', 'dar\'a'), (36.3000, 32.7450)),
    'دمشق': ('SY-DI', ('damascus', 'dimashq'), (36.2920, 33.5130)),
    'ريف دمشق': ('SY-RD', ('rural damascus', 'rif dimashq'), (36.4019, 33.5725)),
}


def simplify(points, tolerance=0.0008):
    """Douglas-Peucker بدون مكتبات."""
    keep = [False] * len(points)
    keep[0] = keep[-1] = True
    stack = [(0, len(points) - 1)]
    while stack:
        a, b = stack.pop()
        (x1, y1), (x2, y2) = points[a], points[b]
        dx, dy = x2 - x1, y2 - y1
        length = (dx * dx + dy * dy) ** 0.5
        far, index = 0, None
        for i in range(a + 1, b):
            x, y = points[i]
            d = (abs(dy * (x - x1) - dx * (y - y1)) / length if length
                 else ((x - x1) ** 2 + (y - y1) ** 2) ** 0.5)
            if d > far:
                far, index = d, i
        if index is not None and far > tolerance:
            keep[index] = True
            stack += [(a, index), (index, b)]
    return [p for p, k in zip(points, keep) if k]


def inside(point, ring):
    x, y = point
    result = False
    for (x1, y1), (x2, y2) in zip(ring, ring[1:] + ring[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            result = not result
    return result


data = json.load(urllib.request.urlopen(URL, timeout=90))
names = [(f['properties'].get('shapeName'), f['properties'].get('shapeISO'))
         for f in data['features']]
print(names)
out = {}
for arabic, (iso, aliases, sample) in WANTED.items():
    found = [f for f in data['features']
             if f['properties'].get('shapeISO') == iso
             or str(f['properties'].get('shapeName')).lower() in aliases]
    # إذا ما طابق الاسم، منختار المحافظة اللي جوّاها النقطة المعروفة
    if not found:
        for f in data['features']:
            g = f['geometry']
            polys = g['coordinates'] if g['type'] == 'MultiPolygon' else [g['coordinates']]
            if any(inside(sample, p[0]) for p in polys):
                found = [f]
    assert len(found) == 1, (arabic, names)
    g = found[0]['geometry']
    polys = g['coordinates'] if g['type'] == 'MultiPolygon' else [g['coordinates']]
    rings = [simplify([(round(x, 5), round(y, 5)) for x, y, *_ in p[0]]) for p in polys]
    assert any(inside(sample, r) for r in rings), ('نقطة التحقق برا', arabic)
    out[arabic] = rings
    print(arabic, [len(r) for r in rings])
json.dump(out, open('assets/areas.json', 'w'), ensure_ascii=False)
