"""Checks a job and prints what the workflow needs. Nothing outside these lists ever reaches a command line."""
import json, re, sys
MATERIALS = {
    "planet": ["rock", "candy", "ice"], "showroom": ["gold", "chrome", "clay", "glossy"],
    "swarm": ["beads", "pearl", "metal"], "reveal": ["silk", "velvet", "satin"],
}
SIZES = {"draft": {"16:9": "640x360", "9:16": "360x640", "1:1": "480x480"}, "final": {"16:9": "1920x1080", "9:16": "1080x1920", "1:1": "1440x1440"}}
SAMPLES = {"draft": 8, "final": 16}
PARTS = {"draft": 2, "final": 12}
FRAMES = 120

def read(raw):
    j = json.loads(raw)
    def need(ok, what):
        if not ok: raise SystemExit(f"job: {what}")
    need(isinstance(j, dict), "not an object")
    t, q, a = j.get("template"), j.get("quality"), j.get("aspect")
    need(t in MATERIALS, "template"); need(j.get("material") in MATERIALS[t], "material")
    need(q in SIZES, "quality"); need(a in SIZES[q], "aspect")
    for k in ("color", "back"): need(isinstance(j.get(k), str) and re.fullmatch(r"#[0-9a-fA-F]{6}", j[k]), k)
    need(type(j.get("amount")) is int and 0 <= j["amount"] <= 100, "amount")
    cb = j.get("callback", "")
    need(cb == "" or (isinstance(cb, str) and re.fullmatch(r"https://[a-z0-9.-]+/[A-Za-z0-9/_-]{1,200}", cb)), "callback")
    n = PARTS[q]
    return {**{k: j[k] for k in ("template", "material", "color", "back", "amount")}, "size": SIZES[q][a], "spp": SAMPLES[q], "callback": cb,
            "parts": [[i, FRAMES * i // n, FRAMES * (i + 1) // n] for i in range(n)]}

if __name__ == "__main__":
    print(json.dumps(read(sys.argv[1]), separators=(",", ":")))
