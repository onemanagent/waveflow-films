"""Turns any SVG into plain filled paths: strokes become shapes, styles, groups and metadata go. Usage: clean_logo.py in.svg out.svg"""
import re, sys
from picosvg.svg import SVG
MAX = 200_000

def fail(why): raise SystemExit(f"logo: {why}")

def clean(text):
    if len(text.encode()) > MAX: fail("the file is over 200 KB")
    if "<!DOCTYPE" in text or "<!ENTITY" in text: text = re.sub(r"<!DOCTYPE[^>\[]*>", "", text)
    if "<!ENTITY" in text or "<!DOCTYPE" in text: fail("this SVG uses entities, which are not supported")
    try: svg = SVG.fromstring(text).topicosvg(drop_unsupported=True)
    except Exception as e: fail(f"this SVG could not be read ({type(e).__name__})")
    shapes = [s for s in svg.shapes() if s.opacity > 0 and s.fill_opacity > 0]
    boxes = [s.bounding_box() for s in shapes]
    shapes = [(s, b) for s, b in zip(shapes, boxes) if b.w > 0 and b.h > 0]
    if not shapes: fail("it has no shapes. Turn text and pictures into outlines first")
    x0, y0 = min(b.x for _, b in shapes), min(b.y for _, b in shapes)
    w, h = max(b.x + b.w for _, b in shapes) - x0, max(b.y + b.h for _, b in shapes) - y0
    # A plain background behind everything would turn the mark into a slab.
    first, b = shapes[0]
    if len(shapes) > 1 and b.w >= w * 0.98 and b.h >= h * 0.98 and is_box(first): shapes = shapes[1:]
    paths = "".join(f'<path fill="#000" fill-rule="{s.fill_rule}" d="{s.as_path().d}"/>' for s, _ in shapes)
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x0:g} {y0:g} {w:g} {h:g}">{paths}</svg>'

def is_box(s):
    """Four corners and nothing drawn inside, rounded or not."""
    b = s.bounding_box(); cmds = [c for c, _ in s.as_path().as_cmd_seq()]
    return len([c for c in cmds if c in "Mm"]) == 1 and len(cmds) <= 10 and all(c in "MLHVCAZmlhvcaz" for c in cmds) and len([c for c in cmds if c in "LlHhVv"]) >= 3

if __name__ == "__main__":
    out = clean(open(sys.argv[1], encoding="utf-8", errors="replace").read())
    open(sys.argv[2], "w", encoding="utf-8").write(out)
