"""Verify the character resources in a Godot 4.3 web export before sharing it."""
import sys
from struct import unpack_from
from zipfile import ZipFile

with ZipFile(sys.argv[1]) as archive:
    pack = archive.read("index.pck")
    for asset in ("index.html", "index.js", "index.wasm"):
        if not archive.read(asset):
            sys.exit(f"Empty {asset}")

if pack[:4] != b"GDPC":
    sys.exit("Expected Godot PCK")
# PCK v2 has a 96-byte header and length-prefixed, padded paths.
paths = set()
offset = 100
for _ in range(unpack_from("<I", pack, 96)[0]):
    size = unpack_from("<I", pack, offset)[0]
    offset += 4
    paths.add(pack[offset:offset + size].rstrip(b"\0").decode())
    offset += size + 36  # file offset, byte count, digest, flags

for actor in ("hana", "daichi", "mika", "ren", "fumi", "player_f", "denim"):
    folder = "denim" if actor == "denim" else "cast"
    path = f"res://assets/characters/{folder}/{actor}"
    for suffix in (".png.import", ".tres.remap"):
        if path + suffix not in paths:
            sys.exit(f"Missing {path}{suffix}. Re-export from the cast branch.")
    print("PASS", actor)
