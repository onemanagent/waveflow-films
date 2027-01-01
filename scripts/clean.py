"""Cleans drawn frames with Intel Open Image Denoise, guided by each frame's color and surface, and sends them out as raw RGB.
Usage: clean.py <frames folder> <guides folder> <bundle> <from> <to> > raw video"""
import os, pathlib, subprocess, sys, tempfile
import numpy as np, OpenEXR
from PIL import Image

def pfm(a, path):
    with open(path, "wb") as f:
        f.write(b"PF\n%d %d\n-1.0\n" % (a.shape[1], a.shape[0])); f.write(a[::-1].astype("<f4").tobytes())

def guide(path):
    ch = OpenEXR.File(str(path)).channels()
    if len(ch) == 1: a = next(iter(ch.values())).pixels
    else: a = np.stack([ch[c].pixels for c in ("RGB" if "R" in ch else "XYZ")], -1)
    return np.nan_to_num(a[..., :3].astype("f4"))

def clean(frame, guides, bundle, tmp):
    im = np.asarray(Image.open(frame).convert("RGB"), np.float32) / 255
    n, (h, w) = frame.stem, im.shape[:2]
    pfm(im, tmp / "c.pfm")
    cmd = [str(bundle / "oidn/oidnDenoise"), "--ldr", "c.pfm", "--srgb", "-o", "o.pfm", "-q", "h"]
    for kind, flag in (("albedo", "--alb"), ("normal", "--nrm")):
        pfm(guide(guides / f"{n}_{kind}.exr"), tmp / f"{kind}.pfm"); cmd += [flag, f"{kind}.pfm"]
    subprocess.run(cmd, check=True, cwd=tmp, stdout=subprocess.DEVNULL, env={"LD_LIBRARY_PATH": str(bundle / "oidn")})
    out = np.frombuffer((tmp / "o.pfm").read_bytes()[-w * h * 12:], "<f4").reshape(h, w, 3)[::-1]
    return (np.clip(out, 0, 1) * 255 + 0.5).astype("uint8").tobytes()

if __name__ == "__main__":
    frames, guides, bundle = (pathlib.Path(p).resolve() for p in sys.argv[1:4])
    with tempfile.TemporaryDirectory() as t:
        for i in range(int(sys.argv[4]), int(sys.argv[5])): sys.stdout.buffer.write(clean(frames / f"f{i}.png", guides, bundle, pathlib.Path(t)))
