#!/usr/bin/env python3
"""Generates blackhole.svg (animated ASCII black hole + fastfetch-style panel) and README.md.
Usage: python3 build.py YOUR_GITHUB_USERNAME
"""
import math, sys, os

USER = sys.argv[1] if len(sys.argv) > 1 else "YOUR_USERNAME"
NAME = USER

# ---- edit these: fastfetch panel ----
INFO = [
    ("OS",       "Human 1.0 (Ludhiana, IN)"),
    ("Host",     "github.com/" + USER),
    ("Shell",    "bash / zsh"),
    ("Languages","python, html, css, js"),
    ("Backend",  "flask, gunicorn"),
    ("ML/NLP",   "scikit-learn, nlpaug"),
    ("Payments", "razorpay sdk"),
    ("Research", "grey wolf optimizer"),
    ("Mood",     "compiling"),
]

BG, BONE, DIM, OCHRE = "#14120f", "#d8cfc0", "#7d7566", "#b8956a"
W, H, N = 62, 28, 36
RAMP = " .,:;-=+*#%@"

def hsh(i, j):
    return (i * 73856093 ^ j * 19349663) % 211

def frame(k):
    ph = 2 * math.pi * k / N
    rows = []
    for j in range(H):
        s = ""
        for i in range(W):
            x = (i - W / 2 + .5) / (W / 2)
            y = (j - H / 2 + .5) * 2 / (W / 2)
            d = math.hypot(x, y)
            b = 0.0
            yy = y / 0.22
            r = math.hypot(x, yy)
            disk = 0.0
            if 0.42 < r < 1.0:
                th = math.atan2(yy, x)
                pat = 0.5 + 0.5 * math.sin(3 * th - ph + r * 5)
                fall = (1 - (r - 0.42) / 0.58) ** 1.2
                dop = 0.7 + 0.3 * (x / 1.0)
                disk = (0.3 + 0.7 * pat) * fall * dop * 1.25
            if d < 0.30:
                b = disk if y > 0 else 0.0          # back half hidden by the hole
            else:
                b = disk
                halo = math.exp(-((d - 0.36) / 0.05) ** 2)
                lens = math.exp(-((d - 0.52) / 0.10) ** 2) * (1.0 if y < 0 else 0.35)
                lens *= 0.4 + 0.6 * (0.5 + 0.5 * math.sin(3 * math.atan2(y, x) - ph))
                b = max(b, 0.95 * halo, 0.8 * lens)
                if b < 0.05 and hsh(i, j) == 0:
                    b = 0.28 + 0.1 * ((k + i) % 3)   # sparse stars
            idx = max(0, min(len(RAMP) - 1, int(b * (len(RAMP) - 1) + 0.5)))
            s += RAMP[idx]
        rows.append(s.rstrip())
    return rows

LH, CW = 13, 6.6
ox, oy = 24, 34
px = ox + W * CW + 40
width, height = int(px + 330), int(oy + H * LH + 20)
dur = 4.2

out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">',
 '<style>',
 'text{font-family:"JetBrains Mono","SFMono-Regular",Menlo,Consolas,monospace;white-space:pre}',
 f'.f{{opacity:0;animation:s {dur}s linear infinite}}',
 f'@keyframes s{{0%{{opacity:1}}{100/N:.3f}%{{opacity:0}}100%{{opacity:0}}}}',
 '</style>',
 f'<rect width="100%" height="100%" rx="6" fill="{BG}"/>',
 f'<rect x=".5" y=".5" width="{width-1}" height="{height-1}" rx="6" fill="none" stroke="#3a352e"/>']
for k in range(N):
    out.append(f'<g class="f" style="animation-delay:{k*dur/N:.3f}s" fill="{BONE}" font-size="11">')
    for j, row in enumerate(frame(k)):
        if row.strip():
            out.append(f'<text x="{ox}" y="{oy + j*LH}" xml:space="preserve">{row}</text>')
    out.append('</g>')
y = oy + 8
out.append(f'<text x="{px}" y="{y}" font-size="13" font-weight="bold"><tspan fill="{OCHRE}">{NAME}</tspan><tspan fill="{DIM}">@</tspan><tspan fill="{OCHRE}">github</tspan></text>')
out.append(f'<text x="{px}" y="{y+16}" font-size="13" fill="{DIM}">{"-"*(len(NAME)+7)}</text>')
for n, (key, val) in enumerate(INFO):
    yy = y + 40 + n * 20
    out.append(f'<text x="{px}" y="{yy}" font-size="13"><tspan fill="{OCHRE}" font-weight="bold">{key}</tspan><tspan fill="{DIM}">: </tspan><tspan fill="{BONE}">{val}</tspan></text>')
by = y + 40 + len(INFO) * 20 + 10
for n, c in enumerate(["#3a352e", "#5a5246", "#7d7566", "#a89f8f", "#b8956a", "#d8cfc0"]):
    out.append(f'<rect x="{px + n*26}" y="{by}" width="26" height="14" fill="{c}"/>')
out.append('</svg>')
open("blackhole.svg", "w").write("\n".join(out))

c = dict(bg="14120f", title="d8cfc0", text="a89f8f", icon="b8956a", border="3a352e")
q = f"bg_color={c['bg']}&title_color={c['title']}&text_color={c['text']}&icon_color={c['icon']}&border_color={c['border']}&hide_border=false"
readme = f"""<div align="center">

<img src="blackhole.svg" alt="ascii black hole" />

</div>

&nbsp;

```text
$ cat about.txt
  building things, breaking them, learning why.
  currently orbiting: RALEK M2A, a storefront layer for AI shopping agents
  ask me about: flask apis, nlp intent classification, razorpay, optimization algos
```

&nbsp;

### ── contributions / streak

<div align="center">

<img height="160" src="https://streak-stats.demolab.com?user={USER}&background={c['bg']}&ring={c['icon']}&fire={c['icon']}&currStreakLabel={c['title']}&sideLabels={c['text']}&currStreakNum={c['title']}&sideNums={c['title']}&dates={c['text']}&stroke={c['border']}&border={c['border']}" />

</div>

### ── stats / stars

<div align="center">

<img height="165" src="https://github-readme-stats.vercel.app/api?username={USER}&show_icons=true&hide_title=false&count_private=true&rank_icon=github&{q}" />
<img height="165" src="https://github-readme-stats.vercel.app/api/top-langs/?username={USER}&layout=compact&{q}" />

</div>

### ── achievements

<div align="center">

<a href="https://github.com/ryo-ma/github-profile-trophy"><img src="https://github-profile-trophy.vercel.app/?username={USER}&theme=gruvbox&no-frame=true&no-bg=true&margin-w=8&column=7" /></a>

</div>

### ── projects

<div align="center">

<a href="https://github.com/{USER}/RALEK"><img src="https://github-readme-stats.vercel.app/api/pin/?username={USER}&repo=RALEK&{q}" /></a>
<a href="https://github.com/{USER}/Gray-wolf-optimization"><img src="https://github-readme-stats.vercel.app/api/pin/?username={USER}&repo=Gray-wolf-optimization&{q}" /></a>

</div>

### ── skills

```text
┌───────────────┬──────────────────────────────────────────┐
│ languages     │ python · html · css · javascript         │
│ backend       │ flask · gunicorn · rest apis · .env cfg  │
│ ml / nlp      │ scikit-learn · tf-idf · logistic reg ·   │
│               │ nlpaug · tiktoken                        │
│ payments      │ razorpay python sdk                      │
│ frontend      │ gsap · chart.js                          │
│ research      │ metaheuristics (grey wolf optimizer)     │
│ deploy        │ render · heroku (procfile) · git         │
└───────────────┴──────────────────────────────────────────┘
```

### ── quote

> *"Programs must be written for people to read, and only incidentally for machines to execute."*
> — Harold Abelson & Gerald Sussman

&nbsp;

<sub>$ exit 0</sub>
"""
open("README.md", "w").write(readme)
print("built for", USER)
