#!/usr/bin/env bash
# Run from inside your Ashira-senthal repo folder:  bash setup.sh
set -e
mkdir -p .github/workflows assets
cat > build.py <<'PYEOF'
#!/usr/bin/env python3
"""Terminal-style GitHub profile generator.

Writes assets/terminal.svg, assets/proj-<repo>.svg, assets/stats.json and README.md.
Usage:  python3 build.py [GITHUB_USERNAME]
Live stats need network access; GITHUB_TOKEN (set automatically in Actions) adds
contribution data. If fetching fails, the last good assets/stats.json is reused.
"""
import math, os, sys, json, urllib.request
from xml.sax.saxutils import escape as esc

USER = sys.argv[1] if len(sys.argv) > 1 else "Ashira-senthal"
HANDLE = "akroa"

# ---------------- edit these ----------------
INFO = [
    ("OS",        "Human 1.0 (Ludhiana, IN)"),
    ("Host",      "github.com/" + USER),
    ("Shell",     "bash / zsh"),
    ("Languages", "python, html, css, js"),
    ("Backend",   "flask, gunicorn"),
    ("ML/NLP",    "scikit-learn, nlpaug"),
    ("Payments",  "razorpay sdk"),
    ("Research",  "grey wolf optimizer"),
    ("Mood",      "compiling"),
]
ABOUT = [
    [("", "building things, breaking them, learning why.")],
    [("k", "orbiting   "), ("", "RALEK M2A — a storefront layer for AI shopping agents")],
    [("k", "ask about  "), ("", "flask apis · nlp intent classification · razorpay · metaheuristics")],
]
# name, role, texture, ring, seconds per rotation, probes [(seconds per orbit, glyph)]
STACK = [
    ("python",   "language", "bands",   True,  6.4, [(5.0, "-o-")]),
    ("flask",    "backend",  "craters", False, 8.0, [(3.6, "·"), (6.2, "-o-")]),
    ("sklearn",  "ml",       "storm",   False, 4.8, [(4.4, "-o-")]),
    ("nlp",      "tf-idf",   "spots",   True,  5.6, [(7.0, "·")]),
    ("razorpay", "payments", "bands",   False, 4.0, [(3.2, "-o-"), (5.4, "·")]),
    ("gsap",     "frontend", "craters", True,  7.2, [(4.8, "-o-")]),
]
PROJECTS = [
    ("RALEK", "dual-reality e-commerce infrastructure for the agentic web", "storm", True),
    ("Gray-wolf-optimization", "grey wolf optimizer · binary & multiclass runs on uci heart data", "craters", False),
]
QUOTE = "“Programs must be written for people to read.” — Abelson & Sussman"
# --------------------------------------------

BG, BAR, LINE, BONE, MUTE, DIM, OCHRE, SAGE = ("#14120f", "#1b1814", "#3a352e", "#d8cfc0",
                                               "#a89f8f", "#7d7566", "#b8956a", "#8f9a6a")
FONT = '"JetBrains Mono","SFMono-Regular",Menlo,Consolas,"DejaVu Sans Mono","Liberation Mono",monospace'
RAMP = " .,:;-=+*#%@"
CH = 0.6  # monospace advance / font size

# ---------------- data ----------------
def api(url, body=None):
    if not url.startswith("http"):
        url = "https://api.github.com/" + url
    h = {"Accept": "application/vnd.github+json", "User-Agent": "profile-build"}
    if os.environ.get("GITHUB_TOKEN"):
        h["Authorization"] = "Bearer " + os.environ["GITHUB_TOKEN"]
    req = urllib.request.Request(url, json.dumps(body).encode() if body else None, h)
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)

def fetch():
    path = "assets/stats.json"
    s = json.load(open(path)) if os.path.exists(path) else {}
    try:
        u = api(f"users/{USER}")
        repos = [r for r in api(f"users/{USER}/repos?per_page=100") if not r["fork"]]
        langs = {}
        for r in repos:
            for k, v in api(r["languages_url"]).items():
                langs[k] = langs.get(k, 0) + v
        s.update(repos=u["public_repos"], followers=u["followers"],
                 stars=sum(r["stargazers_count"] for r in repos),
                 langs=sorted(langs.items(), key=lambda kv: -kv[1])[:5],
                 meta={r["name"]: {"lang": r["language"], "stars": r["stargazers_count"],
                                   "forks": r["forks_count"]} for r in repos})
    except Exception as e:
        print("rest skipped:", e)
    try:
        q = ("query($u:String!){user(login:$u){contributionsCollection{contributionCalendar"
             "{totalContributions weeks{contributionDays{contributionCount}}}}}}")
        cal = api("graphql", {"query": q, "variables": {"u": USER}})["data"]["user"][
            "contributionsCollection"]["contributionCalendar"]
        days = [d["contributionCount"] for w in cal["weeks"] for d in w["contributionDays"]]
        cur = 0
        for i, c in enumerate(reversed(days)):
            if c: cur += 1
            elif i: break                      # an empty today doesn't break the streak
        best = run = 0
        for c in days:
            run = run + 1 if c else 0
            best = max(best, run)
        s.update(contrib=cal["totalContributions"], streak=cur, best=best,
                 weeks=[sum(d["contributionCount"] for d in w["contributionDays"]) for w in cal["weeks"]][-52:])
    except Exception as e:
        print("graphql skipped:", e)
    os.makedirs("assets", exist_ok=True)
    json.dump(s, open(path, "w"), indent=1)
    return s

# ---------------- svg helpers ----------------
def style(extra=""):
    return (f'<style>text{{font-family:{FONT};white-space:pre;fill:{BONE}}}'
            f'.b{{animation:b 1.1s step-end infinite}}@keyframes b{{50%{{opacity:0}}}}{extra}</style>')

def line(x, y, parts, size=13, weight=""):
    col = {"": BONE, "k": OCHRE, "d": DIM, "m": MUTE, "g": SAGE, "p": OCHRE}
    t = "".join(f'<tspan fill="{col[c]}">{esc(s)}</tspan>' for c, s in parts)
    w = f' font-weight="{weight}"' if weight else ""
    return f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}"{w} xml:space="preserve">{t}</text>'

def prompt(x, y, cmd, path="~"):
    return line(x, y, [("g", f"{HANDLE}@github"), ("d", ":"), ("k", path), ("d", "$ "), ("", cmd)])

def window(w, h, title):
    return [f'<rect width="{w}" height="{h}" rx="8" fill="{BG}"/>',
            f'<path d="M0 8a8 8 0 0 1 8-8h{w-16}a8 8 0 0 1 8 8v20H0z" fill="{BAR}"/>',
            f'<line x1="0" y1="28.5" x2="{w}" y2="28.5" stroke="{LINE}"/>',
            *[f'<circle cx="{16+i*16}" cy="14" r="4.5" fill="{c}"/>' for i, c in enumerate([LINE, DIM, OCHRE])],
            f'<text x="{w/2}" y="18.5" font-size="11" text-anchor="middle" fill="{DIM}">{esc(title)}</text>',
            f'<rect x=".5" y=".5" width="{w-1}" height="{h-1}" rx="8" fill="none" stroke="{LINE}"/>']

_css = []
def flipbook(frames, x, y, size, lh, dur, fill=BONE):
    """Frame-by-frame ASCII animation: exactly one frame visible at a time."""
    n, cls = len(frames), f"f{len(_css)}"
    _css.append(f".{cls}{{opacity:0;animation:{cls} {dur}s step-end infinite}}"
                f"@keyframes {cls}{{0%{{opacity:1}}{100/n:.4f}%{{opacity:0}}100%{{opacity:0}}}}")
    out = []
    for k, rows in enumerate(frames):
        out.append(f'<g class="{cls}" style="animation-delay:{k*dur/n:.3f}s">')
        for j, row in enumerate(rows):
            if row.strip():
                lead = len(row) - len(row.lstrip())
                out.append(f'<text x="{x+lead*size*CH:.1f}" y="{y+j*lh:.1f}" font-size="{size}" '
                           f'style="fill:{fill}" xml:space="preserve">{esc(row.strip())}</text>')
        out.append('</g>')
    return out

def hsh(i, j):
    return (i * 73856093 ^ j * 19349663) % 211

# ---------------- black hole ----------------
def hole(k, N, W=62, H=28):
    ph = 2 * math.pi * k / N
    rows = []
    for j in range(H):
        s = ""
        for i in range(W):
            x = (i - W / 2 + .5) / (W / 2)
            y = (j - H / 2 + .5) * 2 / (W / 2)
            d = math.hypot(x, y)
            yy = y / 0.22
            r = math.hypot(x, yy)
            disk = 0.0
            if 0.42 < r < 1.0:
                th = math.atan2(yy, x)
                pat = 0.5 + 0.5 * math.sin(3 * th - ph + r * 5)
                disk = (0.3 + 0.7 * pat) * (1 - (r - 0.42) / 0.58) ** 1.2 * (0.7 + 0.3 * x) * 1.25
            if d < 0.30:
                b = disk if y > 0 else 0.0
            else:
                halo = math.exp(-((d - 0.36) / 0.05) ** 2)
                lens = math.exp(-((d - 0.52) / 0.10) ** 2) * (1.0 if y < 0 else 0.35)
                lens *= 0.4 + 0.6 * (0.5 + 0.5 * math.sin(3 * math.atan2(y, x) - ph))
                b = max(disk, 0.95 * halo, 0.8 * lens)
                if b < 0.05 and hsh(i, j) == 0:
                    b = 0.30 + 0.12 * math.sin(ph + hsh(j, i))
            s += RAMP[max(0, min(len(RAMP) - 1, int(b * (len(RAMP) - 1) + .5)))]
        rows.append(s.rstrip())
    return rows

# ---------------- planets ----------------
def texture(kind, lon, lat, seed):
    if kind == "bands":
        return 0.5 + 0.5 * math.sin(lat * 7 + 0.7 * math.sin(lon * 2 + seed))
    if kind == "spots":
        return 0.5 + 0.5 * math.sin(3 * lon + seed) * math.cos(3 * lat)
    if kind == "storm":
        dl = math.atan2(math.sin(lon - seed), math.cos(lon - seed))
        return 0.35 + 0.35 * math.sin(lat * 5) + 0.6 * math.exp(-(dl * dl + (lat - .35) ** 2) / .08)
    cell = int((lon % (2 * math.pi)) / (2 * math.pi) * 10), int((lat + 2) * 3)  # craters
    return 0.15 if hsh(cell[0] + int(seed * 7), cell[1]) % 5 == 0 else 0.9

def planet(k, n, R, kind, ring, seed):
    ph = 2 * math.pi * k / n
    rx = R / CH
    W = int(2 * rx * (1.62 if ring else 1)) + 2
    H = int(2 * R) + 2
    rows = []
    for j in range(H):
        s = ""
        for i in range(W):
            x = (i - W / 2 + .5) / rx
            y = (j - H / 2 + .5) / R
            r2 = x * x + y * y
            ch = " "
            if r2 < 1:
                z = math.sqrt(1 - r2)
                lon, lat = math.atan2(x, z) + ph, math.asin(y)
                light = max(0.0, -0.5 * x - 0.45 * y + 0.74 * z)
                b = 0.06 + 0.94 * light * (0.45 + 0.55 * texture(kind, lon, lat, seed))
                ch = RAMP[max(1, min(len(RAMP) - 1, int(b * (len(RAMP) - 1) + .5)))]
            if ring:
                v = (y + 0.16 * x) / 0.22
                d = math.hypot(x, v)
                if 1.22 < d < 1.58 and (r2 >= 1 or v > 0):
                    ch = "-" if abs(d - 1.4) > 0.1 else "="
            s += ch
        rows.append(s.rstrip())
    return rows, W, H

def planet_icon(cx, cy, kind, ring, rot, probes, seed, size=9, R=4.6, maxr=64):
    """Animated ASCII planet centred on (cx, cy) with probes on a tilted orbit."""
    n = 32
    frames, W, H = zip(*[planet(k, n, R, kind, ring, seed) for k in range(n)])
    W, H = W[0], H[0]
    x0 = cx - W * size * CH / 2
    y0 = cy - (H / 2 - .5) * size + size * .35
    prx, pry = R / CH * size * CH, R * size          # sphere radii in px
    out, front = [], []
    for p, (period, glyph) in enumerate(probes):
        orx = min(maxr, prx * (1.25 + 0.3 * p) + (10 if ring else 4))
        ory = orx * 0.28
        tilt = -14 + 22 * p
        path = (f"M{cx+orx:.1f},{cy:.1f}A{orx:.1f},{ory:.1f} 0 0 1 {cx-orx:.1f},{cy:.1f}"
                f"A{orx:.1f},{ory:.1f} 0 0 1 {cx+orx:.1f},{cy:.1f}")
        out.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{orx:.1f}" ry="{ory:.1f}" transform="rotate({tilt} {cx} {cy})" '
                   f'fill="none" stroke="#2a2621" stroke-dasharray="1 5"/>')
        begin = -((seed * 1.7 + p * 2.3) % period)
        def probe(vals):
            return (f'<g transform="rotate({tilt} {cx} {cy})"><text font-size="9" text-anchor="middle" dy="3" '
                    f'style="fill:{OCHRE}">{esc(glyph)}'
                    f'<animateMotion dur="{period}s" begin="{begin:.2f}s" repeatCount="indefinite" path="{path}"/>'
                    f'<animate attributeName="opacity" values="{vals}" keyTimes="0;0.5" calcMode="discrete" '
                    f'dur="{period}s" begin="{begin:.2f}s" repeatCount="indefinite"/></text></g>')
        out.append(probe("0;1"))        # back half: drawn before the planet, hidden behind it
        front.append(probe("1;0"))      # front half: drawn over the planet
    out.append(f'<ellipse cx="{cx}" cy="{cy - size*.05:.1f}" rx="{prx:.1f}" ry="{pry:.1f}" fill="{BG}"/>')
    out += flipbook(frames, x0, y0, size, size, rot)
    return out + front

# ---------------- terminal.svg ----------------
def bar(frac, n=28):
    f = round(frac * n)
    return "█" * f + "░" * (n - f)

def spark(vals):
    blocks = " ▁▂▃▄▅▆▇█"
    m = max(vals) or 1
    return "".join(blocks[min(8, math.ceil(v / m * 8))] for v in vals)

def terminal(s):
    global _css
    _css = []
    Wd, px, lh = 860, 24, 21
    out, y = [], 56

    out.append(prompt(px, y, "./blackhole --render && fastfetch"))
    y += 16
    N, dur = 96, 7.68
    out += flipbook([hole(k, N) for k in range(N)], px, y + 12, 11, 13, dur)
    fx, fy = px + 62 * 11 * CH + 34, y + 40
    out.append(line(fx, fy, [("k", HANDLE), ("d", "@"), ("k", "github")], 13, "bold"))
    out.append(line(fx, fy + 16, [("d", "-" * (len(HANDLE) + 7))]))
    for n, (k, v) in enumerate(INFO):
        out.append(line(fx, fy + 40 + n * 20, [("k", k), ("d", ": "), ("", v)]))
    by = fy + 40 + len(INFO) * 20 - 4
    for n, c in enumerate([LINE, "#5a5246", DIM, MUTE, OCHRE, BONE]):
        out.append(f'<rect x="{fx + n*26}" y="{by}" width="26" height="14" fill="{c}"/>')
    y += 26 * 13 + 18

    out.append(prompt(px, y, "cat about.txt"))
    for row in ABOUT:
        y += lh
        out.append(line(px + 16, y, row))
    y += lh * 1.9

    out.append(prompt(px, y, "ls ~/stack"))
    cw = (Wd - 2 * px) / len(STACK)
    cy = y + 72
    for n, (name, role, kind, ring, rot, probes) in enumerate(STACK):
        cx = px + cw * (n + .5)
        out += planet_icon(cx, cy, kind, ring, rot, probes, seed=n * 1.3 + .4)
        out.append(f'<text x="{cx:.1f}" y="{cy + 70:.1f}" font-size="12" text-anchor="middle" style="fill:{BONE}">{name}/</text>')
        out.append(f'<text x="{cx:.1f}" y="{cy + 86:.1f}" font-size="10" text-anchor="middle" style="fill:{DIM}">{role}</text>')
    y = cy + 86 + lh * 1.9

    out.append(prompt(px, y, f"gh stats --user {USER}"))
    have = "repos" in s
    v = lambda key: str(s[key]) if key in s else "--"
    y += lh
    out.append(line(px + 16, y, [("k", "repos     "), ("", v("repos").ljust(8)), ("k", "stars     "),
                                 ("", v("stars").ljust(8)), ("k", "followers "), ("", v("followers"))]))
    y += lh
    if "contrib" in s:
        out.append(line(px + 16, y, [("k", "commits   "), ("", f"{s['contrib']} in the last year".ljust(26)),
                                     ("k", "streak "), ("", f"{s['streak']}d "), ("d", f"(best {s['best']}d)")]))
        y += lh
        out.append(line(px + 16, y, [("k", "activity  "), ("g", spark(s["weeks"])), ("d", "  52w")]))
    else:
        out.append(line(px + 16, y, [("k", "commits   "), ("d", "syncs with the daily github action")]))
    if have and s.get("langs"):
        tot = sum(b for _, b in s["langs"])
        for name, b in s["langs"]:
            y += lh
            out.append(line(px + 16, y, [("k", name.lower()[:10].ljust(10)), ("k", bar(b / tot)),
                                         ("d", f" {100*b/tot:5.1f}%")]))
    elif not have:
        y += lh
        out.append(line(px + 16, y, [("d", "# no data yet — run the 'build profile' action once")]))
    y += lh * 1.9

    out.append(prompt(px, y, "ls ~/projects"))
    y += lh
    out.append(line(px + 16, y, [("k", "   ".join(p[0] + "/" for p in PROJECTS)), ("d", "    ↓ open a pane")]))
    y += lh * 1.9
    out.append(line(px, y, [("d", "# " + QUOTE)]))
    y += lh * 1.6
    out.append(prompt(px, y, ""))
    cx = px + (len(HANDLE) + len("@github:~$ ")) * 13 * CH
    out.append(f'<rect class="b" x="{cx:.1f}" y="{y-12}" width="8" height="15" fill="{OCHRE}"/>')
    H = int(y + 24)
    head = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{Wd}" height="{H}" viewBox="0 0 {Wd} {H}">',
            style("".join(_css))]
    return "\n".join(head + window(Wd, H, f"{HANDLE}@github: ~ — zsh — {Wd//8}×{H//18}") + out + ["</svg>"])

# ---------------- project panes ----------------
def wrap(text, n):
    lines, cur = [], ""
    for w in text.split():
        if len(cur) + len(w) + 1 > n:
            lines.append(cur)
            cur = w
        else:
            cur = (cur + " " + w).strip()
    return lines + [cur]

def project(name, desc, kind, ring, meta, idx):
    global _css
    _css = []
    Wd, H = 430, 172
    out = window(Wd, H, f"~/projects/{name}")
    out += planet_icon(76, 100, kind, ring, 6.0 + idx, [(4.6 + idx, "-o-")], seed=idx * 2.1 + 1, size=8, R=4.4, maxr=60)
    tx, ty = 150, 58
    out.append(prompt(tx, ty, "cat README", "~/" + name[:8]).replace('font-size="13"', 'font-size="11"'))
    out.append(line(tx, ty + 24, [("k", name if len(name) <= 22 else name[:21] + "…")], 14, "bold"))
    for n, l in enumerate(wrap(desc, 36)[:2]):
        out.append(line(tx, ty + 46 + n * 17, [("m", l)], 12))
    parts = [("k", "● "), ("", meta.get("lang") or "repo")]
    if meta:
        parts += [("d", "   ★ "), ("", str(meta.get("stars", 0))), ("d", "   ⑂ "), ("", str(meta.get("forks", 0)))]
    out.append(line(tx, H - 16, parts, 12))
    out.append(line(Wd - 16, H - 16, [("d", "open →")], 11).replace("<text ", '<text text-anchor="end" '))
    head = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{Wd}" height="{H}" viewBox="0 0 {Wd} {H}">',
            style("".join(_css))]
    return "\n".join(head + out + ["</svg>"])

# ---------------- main ----------------
if __name__ == "__main__":
    os.makedirs("assets", exist_ok=True)
    s = fetch()
    open("assets/terminal.svg", "w").write(terminal(s))
    panes = []
    for i, (name, desc, kind, ring) in enumerate(PROJECTS):
        open(f"assets/proj-{name}.svg", "w").write(project(name, desc, kind, ring, s.get("meta", {}).get(name, {}), i))
        panes.append(f'<a href="https://github.com/{USER}/{name}"><img src="assets/proj-{name}.svg" width="49.8%" alt="{name}" /></a>')
    open("README.md", "w").write(
        '<div align="center">\n\n'
        f'<img src="assets/terminal.svg" width="100%" alt="{HANDLE}@github terminal" />'
        + "".join(panes) + "\n\n</div>\n")
    print("built for", USER, "| live data:", "yes" if "repos" in s else "no")
PYEOF
cat > .github/workflows/build.yml <<'YMLEOF'
name: build profile
on:
  schedule: [{cron: "17 3 * * *"}]
  workflow_dispatch:
  push: {paths: [build.py, .github/workflows/build.yml]}
permissions: {contents: write}
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with: {python-version: "3.12"}
      - run: python build.py ${{ github.repository_owner }}
        env: {GITHUB_TOKEN: "${{ secrets.GITHUB_TOKEN }}"}
      - run: |
          git config user.name "github-actions[bot]"
          git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
          git add -A assets README.md
          git diff --cached --quiet || (git commit -m "profile: refresh terminal" && git push)
YMLEOF
git rm -q --ignore-unmatch blackhole.svg
python3 build.py Ashira-senthal || true
git add -A && git commit -m "Terminal-style profile with ASCII planets" && git push
echo "done - the action will fill in live stats in a minute or two"
