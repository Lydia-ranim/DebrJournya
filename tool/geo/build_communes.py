"""Builds the commune list used by the app and the server.

Sources (download them into an empty folder, then run
`python3 -I tool/geo/build_communes.py <folder>`):

- names.json  — official 58-wilaya division, 1541 communes, French + Arabic names
  https://raw.githubusercontent.com/othmanus/algeria-cities/master/json/algeria_cities.json
- mit.json    — wilaya centres (+ some commune points), MIT licence, KHALDOUN Mohsen
  https://raw.githubusercontent.com/mohsenuss91/AlgerianAdministrativeDivision/master/Algeria.json
- wd_items.json / wd_labels.json — Wikidata (CC0), communes of Algeria (Q2989398):
  SELECT ?item ?coord ?p WHERE { ?item wdt:P31 wd:Q2989398 .
    OPTIONAL { ?item wdt:P625 ?coord } OPTIONAL { ?item wdt:P131 ?p } }
  SELECT ?item ?fr ?ar WHERE { ?item wdt:P31 wd:Q2989398 .
    OPTIONAL { ?item rdfs:label ?fr FILTER(LANG(?fr)="fr") }
    OPTIONAL { ?item rdfs:label ?ar FILTER(LANG(?ar)="ar") } }
- wd_wilayas.json — Wikidata provinces of Algeria (Q240601) with their point:
  SELECT ?w ?fr ?ar ?coord WHERE { ?w wdt:P31 wd:Q240601 .
    OPTIONAL { ?w rdfs:label ?fr FILTER(LANG(?fr)="fr") }
    OPTIONAL { ?w rdfs:label ?ar FILTER(LANG(?ar)="ar") } OPTIONAL { ?w wdt:P625 ?coord } }

Each commune gets the Wikidata point whose French or Arabic name matches, the
one nearest its wilaya centre (same names exist in several wilayas); else the
MIT point; else the wilaya centre. One « Autre commune » row per wilaya
(id 100000 + code) sits at the wilaya centre.

Writes assets/data/communes.json, read by the app and by the Cloud Functions
(functions/scripts/copy_geo.mjs copies it at build; the seed writes the
`wilayas` / `communes` collections from it).
"""
import json, math, re, sys, unicodedata
from pathlib import Path

src = Path(sys.argv[1])
WILAYA_FR = [
    'Adrar', 'Chlef', 'Laghouat', 'Oum El Bouaghi', 'Batna', 'Béjaïa', 'Biskra', 'Béchar',
    'Blida', 'Bouira', 'Tamanrasset', 'Tébessa', 'Tlemcen', 'Tiaret', 'Tizi Ouzou', 'Alger',
    'Djelfa', 'Jijel', 'Sétif', 'Saïda', 'Skikda', 'Sidi Bel Abbès', 'Annaba', 'Guelma',
    'Constantine', 'Médéa', 'Mostaganem', "M'Sila", 'Mascara', 'Ouargla', 'Oran', 'El Bayadh',
    'Illizi', 'Bordj Bou Arréridj', 'Boumerdès', 'El Tarf', 'Tindouf', 'Tissemsilt', 'El Oued',
    'Khenchela', 'Souk Ahras', 'Tipaza', 'Mila', 'Aïn Defla', 'Naâma', 'Aïn Témouchent',
    'Ghardaïa', 'Relizane', 'Timimoun', 'Bordj Badji Mokhtar', 'Ouled Djellal', 'Béni Abbès',
    'In Salah', 'In Guezzam', 'Touggourt', 'Djanet', "El M'Ghair", 'El Meniaa',
]
root = Path(__file__).resolve().parents[2]
OTHER = 100000
# Saharan / very large wilayas: their communes can be far from the capital.
LARGE = {1, 3, 8, 11, 17, 30, 32, 33, 37, 39, 45, 47, 49, 50, 52, 53, 54, 55, 56, 57, 58}


def nfr(s):
    s = re.sub(r'\(.*?\)', '', s or '')
    s = unicodedata.normalize('NFKD', s).encode('ascii', 'ignore').decode().lower()
    return re.sub(r'[^a-z]', '', s)


def nar(s):
    s = re.sub(r'\(.*?\)', '', s or '')
    s = re.sub(r'^بلدية\s+', '', s.strip())
    s = re.sub('[ً-ْـ]', '', s)
    for a, b in (('أ', 'ا'), ('إ', 'ا'), ('آ', 'ا'), ('ة', 'ه'), ('ى', 'ي'), ('ؤ', 'و'), ('ئ', 'ي')):
        s = s.replace(a, b)
    return re.sub(r'[^ء-ي]', '', s)


def point(s):
    m = re.match(r'Point\(([-\d.]+) ([-\d.]+)\)', s or '')
    return (float(m.group(2)), float(m.group(1))) if m else None


def km(a, b):
    la1, lo1, la2, lo2 = map(math.radians, (a[0], a[1], b[0], b[1]))
    h = math.sin((la2 - la1) / 2) ** 2 + math.cos(la1) * math.cos(la2) * math.sin((lo2 - lo1) / 2) ** 2
    return 2 * 6371 * math.asin(math.sqrt(h))


def tidy_fr(s):
    s = re.sub(r'\s*\(.*?\)\s*', ' ', s).strip()
    return s[:1].upper() + s[1:]


names = json.loads((src / 'names.json').read_text())
mit = json.loads((src / 'mit.json').read_text())
wd = {}
for r in json.loads((src / 'wd_items.json').read_text())['results']['bindings']:
    e = wd.setdefault(r['item']['value'], {})
    if 'coord' in r:
        e['p'] = point(r['coord']['value'])
for r in json.loads((src / 'wd_labels.json').read_text())['results']['bindings']:
    e = wd.setdefault(r['item']['value'], {})
    for k in ('fr', 'ar'):
        if k in r:
            e[k] = r[k]['value']

by_fr, by_ar = {}, {}
for e in wd.values():
    if not e.get('p'):
        continue
    if e.get('fr'):
        by_fr.setdefault(nfr(e['fr']), []).append(e)
    if e.get('ar'):
        by_ar.setdefault(nar(e['ar']), []).append(e)

mit_centre = {int(w['matricule']): (w['latitude'], w['longitude']) for w in mit
              if w.get('latitude') and abs(w['latitude']) > 1}


wd_wilaya = {}
for r in json.loads((src / 'wd_wilayas.json').read_text())['results']['bindings']:
    if 'ar' in r and 'coord' in r:
        wd_wilaya[nar(re.sub(r'^ولاية\s+', '', r['ar']['value']))] = point(r['coord']['value'])
wil_ar = {int(c['wilaya_code']): c['wilaya_name'].strip() for c in names}


def capital_point(code):
    """The wilaya's capital commune (same name) from Wikidata, checked against
    Wikidata's own point for the wilaya (homonyms exist in the north)."""
    region = wd_wilaya.get(nar(wil_ar[code])) or mit_centre.get(code)
    key = 'algercentre' if code == 16 else nfr(WILAYA_FR[code - 1])
    for c in names:
        if int(c['wilaya_code']) == code and (
                nfr(c['commune_name_ascii']) == key
                or nar(c['commune_name']) == nar(wil_ar[code])):
            cands = (by_fr.get(nfr(c['commune_name_ascii']), [])
                     + by_fr.get(key, []) + by_ar.get(nar(c['commune_name']), []))
            if cands and region:
                best = min(cands, key=lambda e: km(e['p'], region))['p']
                if km(best, region) < (700 if code in LARGE else 250):
                    return best
            elif cands:
                return cands[0]['p']
    return region


centre = {code: capital_point(code) for code in range(1, 59)}
assert all(centre.values()), [c for c, p in centre.items() if not p]
wil_fr = {i + 1: n for i, n in enumerate(WILAYA_FR)}
mit_commune = {(int(w['matricule']), nfr(c['french'])): (c['latitude'], c['longitude'])
               for w in mit for d in w['Dairas'] for c in d['Baladiyas'] if c.get('latitude')}

wilayas, communes, seen_ids = {}, [], set()
for c in names:
    code = int(c['wilaya_code'])
    wilayas.setdefault(code, (wil_fr[code].strip(), c['wilaya_name'].strip()))
    fr_key, ar_key = nfr(c['commune_name_ascii']), nar(c['commune_name'])
    cands = by_fr.get(fr_key, []) + by_ar.get(ar_key, [])
    best = min(cands, key=lambda e: km(e['p'], centre[code])) if cands else None
    if best is not None and km(best['p'], centre[code]) > (600 if code in LARGE else 150):
        best = None  # a homonym elsewhere
    fr = c['commune_name_ascii']
    if best is not None:
        p = best['p']
        if best.get('fr') and nfr(best['fr']) == fr_key:
            fr = tidy_fr(best['fr'])  # keeps the accents (Sétif, Koléa…)
    else:
        p = mit_commune.get((code, fr_key), centre[code])
    assert c['id'] not in seen_ids
    seen_ids.add(c['id'])
    communes.append([c['id'], code, fr.strip(), c['commune_name'].strip(), round(p[0], 4), round(p[1], 4)])

for code, (fr, ar) in wilayas.items():
    lat, lng = centre[code]
    communes.append([OTHER + code, code, 'Autre commune', 'بلدية أخرى', round(lat, 4), round(lng, 4)])
communes.sort(key=lambda r: (r[1], r[0] >= OTHER, nfr(r[2])))
wil_rows = [[code, fr, ar, round(centre[code][0], 4), round(centre[code][1], 4)]
            for code, (fr, ar) in sorted(wilayas.items())]

out = {'wilayas': wil_rows, 'communes': communes}
(root / 'assets/data/communes.json').write_text(json.dumps(out, ensure_ascii=False, separators=(',', ':')) + '\n')

far = [(round(km((r[4], r[5]), centre[r[1]])), r[1], r[2]) for r in communes
       if km((r[4], r[5]), centre[r[1]]) > 300]
print(len(wil_rows), 'wilayas,', len(communes), 'communes; far from their wilaya centre:', sorted(far, reverse=True))
