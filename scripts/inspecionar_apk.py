#!/usr/bin/env python3
"""Prova que o APK dos amigos não traz nada do debug (1.0, docs/distribuicao.md). Sai com 1 se achar algo.

Uso: scripts/inspecionar_apk.py APK_DOS_AMIGOS APK_DO_DONO [--com-mapa]

Procura no Dart compilado (libapp.so), no Kotlin (classes*.dex) e na lista de arquivos. O APK do dono é o controle: cada marca
procurada tem de aparecer nele; se uma não aparece, a busca é que está errada e o script falha também. --com-mapa: a variante com
Campinas embutida (sem ele, nenhum mapa pode estar no APK). Confere ainda a chave de assinatura, o endereço e a chave do feed.
"""
import os
import re
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# Texto do menu, nomes de classe e canais: o que só existe por causa do debug.
MARKS = [
    "kenoma/debug_cmd", "kenoma_cmd", "Menu de debug", "Usar simulador", "TuningDebugMenu", "SoundLabScreen",
    "VisualLabScreen", "assets/debug/som/", "assets/lab/", "SIMULADOR",
]
FILES = re.compile(r"assets/debug/|assets/lab/|sao_paulo_")
MAP = re.compile(r"assets/regions/campinas_.*\.bin$")


def code(apk: Path) -> bytes:
    """O Dart e o Kotlin do APK, mais as mesmas letras em UTF-16 (como o Dart guarda texto fora do Latin-1)."""
    with zipfile.ZipFile(apk) as z:
        raw = b"\n".join(z.read(n) for n in z.namelist() if n.endswith("libapp.so") or re.fullmatch(r"classes\d*\.dex", n))
    if b"libapp" not in raw and len(raw) < 1_000_000:
        sys.exit(f"{apk.name}: não achei o código (é uma build de debug?)")
    return raw


def has(blob: bytes, text: str) -> bool:
    return any(text.encode(e) in blob for e in ("utf-8", "latin-1", "utf-16-le"))


def signer(apk: Path) -> str:
    tools = sorted(Path(os.environ.get("ANDROID_HOME", Path.home() / "Android/Sdk"), "build-tools").iterdir())[-1]
    out = subprocess.run([tools / "apksigner", "verify", "--print-certs", apk], check=True, capture_output=True, text=True).stdout
    return re.search(r"certificate SHA-256 digest: (\w+)", out).group(1)


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    friends, owner = Path(args[0]), Path(args[1])
    with_map = "--com-mapa" in sys.argv
    problems = []
    blob, control = code(friends), code(owner)
    names = zipfile.ZipFile(friends).namelist()
    for m in MARKS:
        if not has(control, m):
            problems.append(f"controle: '{m}' não aparece nem no APK do dono; a busca não prova nada")
        if has(blob, m):
            problems.append(f"'{m}' está no APK dos amigos")
    problems += [f"arquivo do dono: {n}" for n in names if FILES.search(n)]
    maps = [n for n in names if MAP.search(n)]
    if bool(maps) != with_map:
        problems.append(f"mapas de Campinas no APK: {len(maps)}")
    if not any(n.endswith("flutter_assets/NOTICES.Z") for n in names):
        problems.append("faltam as licenças dos pacotes (NOTICES.Z)")
    config = (ROOT / "app/lib/net/feed_config.dart").read_text()
    for name in ("KENOMA_FEED", "KENOMA_FEED_KEY"):
        want = re.search(rf"'{name}', defaultValue: '([^']+)'", config).group(1)
        if not has(blob, want):
            problems.append(f"{name}: o valor de produção não está no APK (build de teste?)")
    registered = re.search(r"(?:[0-9A-F]{2}:){31}[0-9A-F]{2}", (ROOT / "docs/assinatura.md").read_text()).group(0).replace(":", "").lower()
    cert = signer(friends)
    if registered != cert:
        problems.append(f"assinatura {cert} diferente da registrada em docs/assinatura.md")
    print(f"{friends.name}: {len(names)} arquivos, {friends.stat().st_size / 1e6:.1f} MB, {len(maps)} mapas, assinatura {cert[:12]}…")
    print(f"{len(MARKS)} marcas do debug procuradas; todas estão no APK do dono: {not any(p.startswith('controle') for p in problems)}")
    for p in problems:
        print(f"REPROVADO: {p}")
    if problems:
        sys.exit(1)
    print("APROVADO: nada do debug no APK dos amigos.")


if __name__ == "__main__":
    main()
