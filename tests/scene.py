import io
import json
import random
import struct
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

binary = Path(__file__).resolve().parents[1] / "Bloodpane.app/Contents/MacOS/Bloodpane"


def packed(*values):
    return struct.pack("<" + "I" * len(values), *values)


def tex(kind, data, codec=2):
    size = len(data)
    if kind:
        extra = size - 15
        data = b"\xf0" + b"\xff" * (extra // 255) + bytes([extra % 255]) + data
    return (b"TEXV0005\0TEXI0001\0" + packed(kind, 2, 320, 180, 320, 180, 0) +
            b"TEXB0004\0" + packed(1, 0xffffffff if kind else codec, 0, 1, 320, 180,
            int(bool(kind)), size if kind else 0, len(data)) + data)


def package(effect="shake", png=False):
    image = Image.new("RGB", (320, 180))
    image.putdata([(26, 75, 150) if (x // 20 + y // 20) % 2 else (255, 188, 45)
                   for y in range(180) for x in range(320)])
    buffer = io.BytesIO()
    image.save(buffer, "PNG" if png else "JPEG", quality=95)
    layer = {"file": f"effects/{effect}/effect.json", "passes": [
        {"textures": [None, "mask"], "constantshadervalues": {"strength": 0.22}}]}
    files = {
        "scene.json": {"objects": [{"image": "model.json", "effects": [layer]}]},
        "model.json": {"material": "material.json"},
        "material.json": {"passes": [{"shader": "genericimage4", "textures": ["board"]}]},
        "materials/board.tex": tex(0, buffer.getvalue(), 13 if png else 2),
        "materials/mask.tex": tex(8, (bytes([127, 127]) * 160 + bytes([255, 127]) * 160) * 180)
    }
    header = packed(8) + b"PKGV0023" + packed(len(files))
    content = b""
    for key, value in files.items():
        data = value if isinstance(value, bytes) else json.dumps(value).encode()
        header += packed(len(key)) + key.encode() + packed(len(content), len(data))
        content += data
    return header + content


def fixture(folder):
    (folder / "project.json").write_text(json.dumps({"type": "scene", "file": "scene.json"}))
    (folder / "scene.pkg").write_bytes(package())


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp)
        sample = root / "board"
        sample.mkdir()
        fixture(sample)
        frames = subprocess.check_output([binary, "--scene-check", sample / "scene.pkg"], timeout=15)
        assert len(frames) == 1843200
        start, later = (Image.frombytes("RGBA", (640, 360), frames[i:i+921600], "raw", "BGRA")
                        for i in (0, 921600))
        assert start.getpixel((20, 20))[0] > 240
        assert start.getpixel((60, 20))[2] > 130
        assert start.crop((0, 0, 310, 360)).tobytes() == later.crop((0, 0, 310, 360)).tobytes()
        assert later.getpixel((380, 20))[0] > 240 and start.getpixel((380, 20))[0] < 45
        (sample / "scene.pkg").write_bytes(package(png=True))
        lossless = subprocess.check_output([binary, "--scene-check", sample / "scene.pkg"], timeout=15)
        assert lossless[:4] == bytes([45, 188, 255, 255])
        assert lossless[:921600] != lossless[921600:]
        data = package()
        rng = random.Random(61082)
        for n in range(160):
            folder = root / str(n)
            folder.mkdir()
            (folder / "project.json").write_bytes((sample / "project.json").read_bytes())
            blob = bytearray(data[:rng.randrange(0, len(data))])
            if len(blob) > 4:
                pos = rng.randrange(0, min(190, len(blob)-3))
                blob[pos:pos+4] = rng.randbytes(4)
            (folder / "scene.pkg").write_bytes(package("unknown") if n == 0 else blob)
        rows = json.loads(subprocess.check_output([binary, "--library", root, '{"type":"scene"}'], timeout=15))
        assert len(rows) == 161 and [r["id"] for r in rows if r["state"] == "scene"] == ["board"]
    print("scene parser, masked motion and Metal readback ok")
