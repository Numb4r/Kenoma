"""Os bairros do OSM (`place=suburb`, `quarter` e `neighbourhood`) de cada região, com o centro de cada um, para o texto do
rumor da Entidade solta. Escreve `bairros` em `app/assets/data/mapa.json`, só esse campo; não muda o mundo nem os pacotes.

O mesmo nome a menos de 3 km é o mesmo bairro, e fica o de categoria mais alta (o "Centro" de cada cidade continua). A
menos de 350 m de outro mais importante, sai.
Uso: .venv/bin/python build_places.py"""
import json
import math
import re

import osmium

from build_region import ROOT, ensure_source

RANK = {"suburb": 0, "quarter": 1, "neighbourhood": 2}
MIN_GAP_M, SAME_NAME_M = 350, 3000
# Lugar fechado não é endereço de rumor.
PRIVATE = re.compile(r"(condom[ií]nio|loteamento|acampamento|residencial)\b", re.I)
OUT = ROOT / "app/assets/data/mapa.json"


def meters(a, b) -> float:
    return math.hypot((a[1] - b[1]) * 111320, (a[2] - b[2]) * 111320 * math.cos(math.radians(a[1])))


def places(pbf, bbox) -> list:
    min_lon, min_lat, max_lon, max_lat = bbox
    found = []
    for o in osmium.FileProcessor(str(pbf)).with_locations().with_filter(osmium.filter.KeyFilter("place")):
        rank, name = RANK.get(o.tags.get("place")), o.tags.get("name")
        if rank is None or not name:
            continue
        name = re.sub(r"^Jd\.? ", "Jardim ", " ".join(name.replace("\u00ad", "").split()))
        if PRIVATE.match(name):
            continue
        if o.is_node():
            lat, lon = o.location.lat, o.location.lon
        elif o.is_way():
            pts = [(n.location.lat, n.location.lon) for n in o.nodes if n.location.valid()]
            if not pts:
                continue
            lat, lon = (sum(p[i] for p in pts) / len(pts) for i in (0, 1))
        else:
            continue
        if min_lat <= lat <= max_lat and min_lon <= lon <= max_lon:
            found.append((rank, name, round(lat, 4), round(lon, 4)))
    out = []
    for rank, name, lat, lon in sorted(found):
        here = (name, lat, lon)
        if any(meters(here, x) < (SAME_NAME_M if x[0] == name else MIN_GAP_M) for x in out):
            continue
        out.append(here)
    return sorted(out)


def main() -> None:
    regions = json.loads((ROOT / "pipeline/regions.json").read_text())
    data = {k: places(ensure_source(r["source"]), r["bbox"]) for k, r in regions.items()}
    text = OUT.read_text(encoding="utf-8")
    body = ", ".join(f'"{k}": {json.dumps(v, ensure_ascii=False)}' for k, v in data.items())
    new, n = re.subn(r'^  "bairros": \{.*\}(,?)$', lambda m: f'  "bairros": {{{body}}}{m.group(1)}', text, flags=re.M)
    assert n == 1, "o campo bairros precisa estar numa linha só"
    json.loads(new)
    OUT.write_text(new, encoding="utf-8")
    print({k: len(v) for k, v in data.items()})


if __name__ == "__main__":
    main()
