"""Draws frames [from, to) of a web test film and writes each as a cleaned picture plus a mask of the object.
Usage: draw_frames.py <film> <size> <samples> <from> <to> <out folder> [name=value ...]"""
import os, pathlib, subprocess, sys, tempfile
import numpy as np
from PIL import Image
import clean

film, size, spp, a, b, out = sys.argv[1:7]
here = pathlib.Path(__file__).resolve().parent.parent
bundle, out = here / "bundle", pathlib.Path(out).resolve()
out.mkdir(parents=True, exist_ok=True)
frames = range(int(a), int(b))
with tempfile.TemporaryDirectory() as t:
    run = pathlib.Path(t); (run / "guides").mkdir(); (run / "frames").mkdir()
    env = dict(os.environ, PATH=f"{bundle}:{os.environ['PATH']}", LD_LIBRARY_PATH=str(bundle / "lib"), VK_DRIVER_FILES=str(bundle / "lvp.json"),
               BLOODSHOT_TRACE="cpu", BLOODSHOT_SPP=spp, BLOODSHOT_AOV_DIR=str(run / "guides"), BLOODSHOT_AOV="albedo,normal,matte",
               FILM_MATERIALS=str(here / "films" / film / "materiales"))
    subprocess.run([str(bundle / film), "--stills", "frames", "--at", ",".join(f"f{i}" for i in frames), "--size", size, "--scale", "1",
                    *[x for s in sys.argv[7:] for x in ("--set", s)]], check=True, cwd=run, env=env)
    w, h = map(int, size.split("x"))
    for i in frames:
        Image.frombytes("RGB", (w, h), clean.clean(run / f"frames/f{i}.png", run / "guides", bundle, run)).save(out / f"f{i:03}.webp", quality=93, method=4)
        m = clean.guide(run / f"guides/f{i}_matte.exr")[..., 0]
        Image.fromarray((np.clip(m, 0, 1) * 255 + 0.5).astype("uint8")).save(out / f"m{i:03}.png", optimize=True)
