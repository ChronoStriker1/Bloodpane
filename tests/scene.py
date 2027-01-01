import io
import json
import random
import shutil
import struct
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageCms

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


def package(effect="shake", png=False, legacy=False, composite=False, movie=None):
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
    if composite:
        base = {"image": "model.json", "origin": "160 90 0", "size": "320 180"}
        overlay = dict(base, image="top.json", origin="80 135 0", scale="0.5 0.5 1", alpha=0.5)
        files["scene.json"] = {"general": {"orthogonalprojection": {"width": 320, "height": 180}},
                               "objects": [base, overlay, dict(base, visible={"value": False})]}
        files["top.json"] = {"material": "top-material.json"}
        files["top-material.json"] = {"passes": [{"shader": "genericimage2", "textures": ["top"]}]}
        if effect == "moving":
            overlay["effects"] = [dict(layer, file="effects/shake/effect.json")]
            files["materials/top.tex"] = files["materials/board.tex"]
        buffer = io.BytesIO()
        Image.new("RGBA", (320, 180), (0, 0, 255, 128)).save(buffer, "PNG")
        if effect != "moving":
            files["materials/top.tex"] = tex(0, buffer.getvalue(), 13)
    if effect == "fluidsimulation":
        layer["passes"] = [{} for _ in range(18)]
        layer["passes"][14] = {"textures": [None, None, None, "mask"],
                               "constantshadervalues": {"emitterPos0": "0.34 0.44", "emitterSpeed0": 3.7}}
        files["materials/mask.tex"] = tex(9, bytes([255]) * 320 * 180)
    if effect == "waterripple":
        base["effects"] = [layer]
        layer["passes"][0]["textures"] = [None, "mask", "effects/waterripplenormal"]
        files["materials/mask.tex"] = files["materials/board.tex"]
    if effect == "clouds":
        layer["passes"][0]["textures"] = [None, None, "mask"]
        files["materials/mask.tex"] = tex(9, bytes([255]) * 320 * 180)
    if effect == "glitter":
        layer["passes"] = [{}, {}]
    if effect == "variants":
        files["scene.json"]["objects"].insert(0, {"visible": {"value": False}})
        layer["file"] = "effects/shake/effect.json"
    if movie is not None:
        files["materials/board.tex"] = tex(0, movie)
    if effect == "snow" or movie is not None:
        files["scene.json"] = {"general": {"orthogonalprojection": {"width": 320, "height": 180}},
                               "objects": [{"image": "model.json", "origin": "160 90 0", "size": "320 180"},
                                           {"particle": "particles/presets/snowperspective.json"}]}
    if legacy:
        files["material.json"]["passes"][0]["shader"] = "genericimage2"
        for key in ["materials/board.tex", "materials/mask.tex"]:
            data = files[key]
            files[key] = data[:46] + b"TEXB0003" + data[54:63] + data[67:]
    header = packed(8) + (b"PKGV0011" if legacy else b"PKGV0023") + packed(len(files))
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
        (sample / "scene.pkg").write_bytes(package(png=True, legacy=True))
        assert subprocess.check_output([binary, "--scene-check", sample / "scene.pkg"], timeout=15) == lossless
        palette = json.loads(subprocess.check_output([binary, "--palette", sample / "scene.pkg"], timeout=15))
        assert palette["source"] == "metal"
        assert palette["accent"] == [255, 188, 45]
        (sample / "scene.pkg").write_bytes(package(png=True, composite=True))
        composite = subprocess.check_output([binary, "--scene-check", sample / "scene.pkg"], timeout=15)
        assert composite[:921600] == composite[921600:]
        assert composite[:4] == bytes([98, 141, 191, 255]), composite[:4]
        assert composite[1680:1684] == bytes([45, 188, 255, 255])
        assert composite[665600:665604] == bytes([45, 188, 255, 255])
        (sample / "scene.pkg").write_bytes(package("moving", png=True, composite=True))
        motion = subprocess.check_output([binary, "--scene-check", sample / "scene.pkg"], timeout=15)
        assert motion[:921600] != motion[921600:] and motion[665600:665604] == motion[1587200:1587204]
        for effect in ("snow", "clouds", "glitter", "variants", "fluidsimulation", "waterripple"):
            (sample / "scene.pkg").write_bytes(package(effect, png=True, composite=effect == "waterripple"))
            rendered = subprocess.check_output([binary, "--scene-check", sample / "scene.pkg"], timeout=15)
            assert len(rendered) == 1843200 and rendered[:921600] != rendered[921600:], effect
        if shutil.which("ffmpeg"):
            video = root / "bars.mp4"
            subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i", "testsrc2=size=320x180:rate=10",
                            "-t", "2", "-c:v", "libx264", video], check=True, timeout=15)
            archive = package("video", movie=video.read_bytes())
            (sample / "scene.pkg").write_bytes(archive)
            frames = subprocess.check_output([binary, "--scene-check", sample / "scene.pkg"], timeout=15)
            assert len(frames) == 1843200 and frames[:921600] != frames[921600:]
            assert (sample / "scene.pkg").read_bytes() == archive
        data = package(legacy=True)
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

    def luminance(rgb):
        channels = [v / 255 for v in rgb]
        r, g, b = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055)**2.4 for v in channels]
        return 0.2126*r + 0.7152*g + 0.0722*b

    with tempfile.TemporaryDirectory() as temp:
        path = Path(temp) / "color.png"
        for color in ["black", "white", "red", "gray", "blue", "lime", "yellow"]:
            image = Image.new("RGB", (32, 32), color)
            profile = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB"))
            image.save(path, icc_profile=profile.tobytes())
            palette = json.loads(subprocess.check_output([binary, "--palette", path], timeout=10))
            assert palette["source"] == "picture"
            assert palette["accent"] == list(image.getpixel((0, 0)))
            for mode in ("light", "dark"):
                series = palette[mode]
                assert len(series) == 16
                for i in range(1, 16):
                    if i == 8:
                        continue
                    low, high = sorted([luminance(series[0]), luminance(series[i])])
                    assert (high + 0.05) / (low + 0.05) >= 4.5, (color, mode, i)
    print("native palette contrast ok")

    with tempfile.TemporaryDirectory() as temp:
        folder = Path(temp)
        templates = json.loads((binary.parents[3] / "wal-templates.json").read_text())
        for name in templates:
            (folder / name).touch()
        rng = random.Random(9152)
        path = folder / "image 東京.png"
        for _ in range(6):
            Image.new("RGB", (32, 32), tuple(rng.randbytes(3))).save(path)
            palette = json.loads(subprocess.check_output([binary, "--palette", path], timeout=10))["light"]
            subprocess.run([binary, "--export-palette", path, folder], check=True, timeout=10)
            assert all((folder / name).stat().st_size for name in templates)
            assert [list(map(int, row.split(","))) for row in (folder / "colors-rgb").read_text().splitlines()] == palette
            assert (folder / "sequences").read_bytes().startswith(b"\x1b]P0")
            assert "background_opacity 0.88" in (folder / "colors-kitty.conf").read_text()
            assert str(path) in (folder / "colors.css").read_text()
    print("wal export round trips ok")
