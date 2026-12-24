#!/usr/bin/env python3
"""Monta docs/pages/regions.json a partir dos pacotes de região, assina cada arquivo e o próprio JSON com a
chave do feed (Ed25519) e grava os .sig. NÃO publica nada. Uso: scripts/assinar_regioes.py campinas,sao_paulo 12 [--out pasta]

Campinas entra no catálogo desde a 1.0: a build dos amigos não a traz embutida e a baixa na primeira abertura
(`base_region.dart`). KENOMA_FEED_PEM troca a chave, só para testar com um servidor local e uma chave de teste.

Os nomes dos arquivos saem da época em app/assets/data/epochs.json (region_packs, visual_packs, walkable.exclude_packs e, da
época 12 em diante, traffic_packs); os bytes, de app/assets/regions. Cada um aponta para a release `regioes-dev`, onde
scripts/subir_regioes.sh os põe. Com --out, o JSON e o
.sig vão para outra pasta (um rascunho), e docs/pages fica como está."""
import hashlib
import re
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
KEY = Path(os.environ.get("KENOMA_FEED_PEM") or Path.home() / ".kenoma-signing/publicacao_ed25519.pem")
OUT = ROOT / "pipeline/out/regions"
APP = ROOT / "app/assets/regions"
PAGES = ROOT / "docs/pages"
# A release que já guarda todos os pacotes de app/assets/regions (subir_regioes.sh): nada mais precisa subir.
RELEASE = "https://github.com/Numb4r/Kenoma/releases/download/regioes-dev/{file}"


def sign(path: Path) -> str:
    with tempfile.TemporaryDirectory() as tmp:
        sig = Path(tmp) / "sig.bin"
        subprocess.run(["openssl", "pkeyutl", "-sign", "-rawin", "-inkey", str(KEY), "-in", str(path), "-out", str(sig)], check=True)
        return sig.read_bytes().hex()


def _ref(data: Path) -> dict:
    d = data.read_bytes()
    return {"sha256": hashlib.sha256(d).hexdigest(), "bytes": len(d), "sig": sign(data)}


LOCAL = False


def _find(name: str) -> Path:
    """O pacote que o app usa; se não está lá, o que a pipeline gerou."""
    return next(p for p in (APP / name, OUT / name) if p.exists())


def _last(region: str, *suffixes: str) -> Path | None:
    """O arquivo mais novo da região com o primeiro sufixo que existir."""
    for suffix in suffixes:
        found = sorted((p for d in (APP, OUT) for p in d.glob(f"{region}_e*{suffix}")), key=lambda p: int(re.search(r"_e(\d+)", p.name).group(1)))
        if found:
            return found[-1]
    return None


def _url(name: str) -> str:
    if LOCAL:
        return name
    return RELEASE.format(file=name)


def main() -> None:
    args = sys.argv[1:]
    out_dir = PAGES
    # --local: url relativa (só o nome do arquivo), para testar com um servidor local (docs/assinatura.md); nada publicado.
    local = "--local" in args
    if local:
        args.remove("--local")
    if "--out" in args:
        i = args.index("--out")
        out_dir = Path(args[i + 1])
        del args[i:i + 2]
    global LOCAL
    LOCAL = local
    epoch = int(args[1])
    ep = next(e for e in json.loads((ROOT / "app/assets/data/epochs.json").read_text())["epochs"] if e["id"] == epoch)
    entries = [_entry(region, epoch, ep) for region in args[0].split(",")]
    out_dir.mkdir(parents=True, exist_ok=True)
    target = out_dir / "regions.json"
    target.write_text(json.dumps({"format": 1, "regions": entries}, indent=2, ensure_ascii=False) + "\n")
    (out_dir / "regions.json.sig").write_text(sign(target))
    for e in entries:
        every = [*e["files"].values(), *e["route_files"].values()]
        print(f"{e['name']}: {sum(f['bytes'] for f in every)} bytes em {len(every)} arquivos ({', '.join([*e['files'], *e['route_files']])})")
    print(f"{target} e .sig assinados. Nada foi publicado. Comando em docs/assinatura.md, seção Regiões.")


def _entry(region: str, epoch: int, ep: dict) -> dict:
    info = json.loads((ROOT / "pipeline/regions.json").read_text())[region]
    walkable = ep.get("walkable") or {}

    def ref(pin: dict | None, path: Path | None = None) -> dict | None:
        path = _find(pin["file"]) if pin else path
        if path is None:
            return None
        out = {"file": path.name, "url": _url(path.name), **_ref(path)}
        if pin and out["sha256"] != pin["sha256"]:
            sys.exit(f"{path.name}: SHA-256 diferente do da época {epoch}")
        return out

    # O que a época fixa: o app só aceita o arquivo com o nome e o SHA-256 dela.
    files = {
        "logic": ref(ep["region_packs"].get(region)),
        "visual": ref((ep.get("visual_packs") or {}).get(region)),
        "nowalk": ref((walkable.get("exclude_packs") or {}).get(region) or (walkable.get("exclude_pack") if region == "campinas" else None)),
        "relief": ref((ep.get("relief_packs") or {}).get(region)),
    }
    # Cenário e rota, fora das épocas (os pontos do OSM valem se a época lista o mesmo arquivo).
    route = {
        "access": ref(None, _last(region, "_noaccess.bin")),
        "traffic": ref((ep.get("traffic_packs") or {}).get(region)),
        "buildings": ref(None, _last(region, "_ov2_bldg.bin", "_bldg.bin")),
        "ground": ref(None, _last(region, "_ground.bin")),
        "cycle": ref(None, _last(region, "_cycle.bin")),
    }
    return {
        "id": region,
        "name": info["name"],
        "bbox": info["bbox"],
        "epoch": epoch,
        "files": {k: v for k, v in files.items() if v},
        "route_files": {k: v for k, v in route.items() if v},
    }


if __name__ == "__main__":
    main()
