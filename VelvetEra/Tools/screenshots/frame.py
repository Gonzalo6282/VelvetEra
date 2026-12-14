"""Frames raw app screens into App Store screenshots (headline, line, screen) with headless Chrome.
Usage: python3 frame.py <shots dir>
Reads <dir>/{iphone,ipad}-raw/<screen>.png and writes <dir>/framed/{iphone,ipad}/NN-<screen>.png
(iPhone 6.9": 1320 x 2868, iPhone 6.3" (required): 1206 x 2622, iPad 13": 2064 x 2752).
Rules (from the Vox research): short headline, the first 3 look clearly different, never the word "free"."""
import os, subprocess, sys

D = sys.argv[1]
CHROME = os.environ.get("CHROME", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")

SHOTS = {  # screen: (headline with <em>, line)
    "today":   ("Your glow up,<br><em>one day at a time</em>", "A short list made for you, with skincare, streaks and your own tasks"),
    "audit":   ("Rate your life,<br><em>find your focus</em>", "A 2-minute audit picks the 3 areas to work on"),
    "era":     ("Pick your era<br><em>for the year</em>", "Soft life, career it girl, wellness girl or your own"),
    "plan":    ("A year plan,<br><em>quarter by quarter</em>", "Reset, then your look, then career and money"),
    "board":   ("Your vision board,<br><em>your photos</em>", "Style, wellness, career, people and home in one place"),
    "closet":  ("Reset your closet<br><em>to 12 favourites</em>", "Keep, donate or sell, then add only what you love"),
    "capsule": ("Outfits from<br><em>what you own</em>", "Your era capsule, built from your 12 pieces"),
    "eracard": ("Share<br><em>your era</em>", "A card for your story, made from your plan"),
    "widgets": ("Your glow up on<br><em>your Lock Screen</em>", "Tick tasks from your Home Screen and keep your streak in sight"),
}
ORDER = ["today", "widgets", "audit", "era", "plan", "board", "closet", "capsule", "eracard"]
SIZE = {"iphone": (1320, 2868), "iphone63": (1206, 2622), "ipad": (2064, 2752)}
PARAMS = {
    "iphone": dict(pt=170, px=80, hs=124, ps=50, gap=36, dt=110, dw=1010, r=120, b=12),
    "iphone63": dict(pt=155, px=72, hs=113, ps=46, gap=33, dt=100, dw=922, r=110, b=11),
    "ipad": dict(pt=140, px=140, hs=128, ps=54, gap=34, dt=96, dw=1480, r=60, b=12),
}

CSS = """
*{margin:0;padding:0;box-sizing:border-box}
html,body{width:%(w)dpx;height:%(h)dpx;overflow:hidden}
body{background:radial-gradient(110%% 55%% at 50%% 0%%,#F3DCDD 0%%,rgba(243,220,221,0) 70%%),#F6EFE7;
 display:flex;flex-direction:column;align-items:center;color:#3B2A2A}
.top{padding:%(pt)dpx %(px)dpx 0;text-align:center}
h1{font-family:'Iowan Old Style','Palatino',Georgia,serif;font-weight:600;font-size:%(hs)dpx;line-height:1.04;letter-spacing:-.015em}
h1 em{font-style:italic;font-weight:500;color:#8E4F57}
p{margin-top:%(gap)dpx;font-family:-apple-system,'SF Pro Text','Helvetica Neue',sans-serif;font-weight:500;font-size:%(ps)dpx;
 line-height:1.28;color:#6E5A57}
.dev{margin-top:%(dt)dpx;width:%(dw)dpx;border-radius:%(r)dpx;overflow:hidden;background:#fff;
 box-shadow:0 0 0 %(b)dpx #FFFFFF,0 0 0 %(b2)dpx #E5D8CC,0 50px 120px rgba(59,42,42,.18)}
.dev img{display:block;width:100%%}
"""

for dev in ("iphone", "iphone63", "ipad"):
    w, h = SIZE[dev]
    out = os.path.join(D, "framed", dev)
    os.makedirs(out, exist_ok=True)
    prm = dict(PARAMS[dev]); prm["b2"] = prm["b"] + 3
    css = CSS % dict(w=w, h=h, **prm)
    for n, name in enumerate(ORDER, 1):
        raw = "iphone" if dev.startswith("iphone") else dev
        img = os.path.join(D, f"{raw}-raw", f"{name}.png")
        if not os.path.exists(img):
            print("missing", img); continue
        head, line = SHOTS[name]
        html = f"<!doctype html><html><head><meta charset='utf-8'><style>{css}</style></head><body>" \
               f"<div class='top'><h1>{head}</h1><p>{line}</p></div><div class='dev'><img src='file://{os.path.abspath(img)}'></div></body></html>"
        page = os.path.join(out, f"{n:02d}-{name}.html")
        open(page, "w").write(html)
        png = os.path.join(out, f"{n:02d}-{name}.png")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                        "--allow-file-access-from-files", f"--window-size={w},{h}", f"--screenshot={png}", f"file://{page}"],
                       capture_output=True)
        os.remove(page)
        print(png)
