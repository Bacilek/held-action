"""Sestaví index.html reelu. Spuštění z této složky: python build.py"""

W, H = 1080, 1920
# (záběr, počet snímků z record.gd)
SHOTS = [("chase", 111), ("ambush", 73), ("cover", 95), ("wide", 105)]
start, at = {}, 0.0
for name, frames in SHOTS:
    start[name] = (round(at, 3), round(frames / 30, 3))
    at += frames / 30
DUR = round(at, 3)
chase, ambush, cover, wide = (start[n][0] for n, _ in SHOTS)
HIT1, HIT2 = chase + 80 / 30, ambush + 47 / 30
PRESS = HIT1 - 0.14
CLEAR = cover + 51 / 30

# (id, od, do, třídy, text)
CAPS = [
    ("c1", 0.0, 1.15, "cap", "enemy turn."),
    ("c2", 1.15, HIT1, "cap", "you can<br><em>still act.</em>"),
    ("c3", HIT1, ambush, "cap big red", "DENIED."),
    ("c4", ambush, HIT2, "cap", "set a <span class='purple'>trap</span>"),
    ("c6", HIT2, cover, "cap big purple", "GOTCHA."),
    ("c7", cover, CLEAR, "cap", "walls are<br><em>real cover</em>"),
    ("c8", CLEAR, wide, "cap", "find the <span class='green'>angle</span>"),
]
# (soubor, čas, délka, hlasitost)
SFX = [
    ("whoosh-short", 0.0, 0.6, 0.6), ("impact-bass-1", 0.22, 1.6, 0.7), ("pop", 0.45, 0.5, 0.8),
    ("click", PRESS, 0.37, 1.0), ("impact-bass-2", HIT1 - 0.07, 1.1, 1.0),
    ("whoosh-short", ambush - 0.05, 0.6, 0.6), ("click", ambush + 0.5, 0.37, 1.0),
    ("impact-bass-1", HIT2 - 0.05, 0.9, 1.0), ("whoosh-short", cover - 0.05, 0.6, 0.6),
    ("error", cover + 0.1, 0.9, 0.5), ("ping", CLEAR, 1.0, 0.6),
    ("impact-bass-2", wide, 2.5, 0.9), ("pop", wide + 0.75, 0.5, 0.7),
]


def r(x):
    return round(x, 3)


video = "".join(
    f'      <div class="shot" id="{n}-shot"><video id="{n}" class="clip" src="assets/{n}.mp4" muted '
    f'data-start="{s}" data-duration="{d}" data-track-index="0"></video></div>\n'
    for n, (s, d) in start.items())
text = "".join(
    f'      <div id="{i}" class="clip {c}" style="top:330px" data-start="{r(a)}" data-duration="{r(b - a)}" '
    f'data-track-index="2"><div class="in">{t}</div></div>\n'
    for i, a, b, c, t in CAPS)
audio = "".join(
    f'      <audio id="s{k}" class="clip" src="assets/sfx/{f}.mp3" data-start="{r(s)}" '
    f'data-duration="{r(min(d, DUR - s))}" data-volume="{v}" data-track-index="{10 + k}"></audio>\n'
    for k, (f, s, d, v) in enumerate(SFX))
pops = [[i, r(a)] for i, a, *_ in CAPS if a > 0]
punches = [[n, s] for n, (s, _) in start.items()]
hits = [["chase", r(HIT1)], ["ambush", r(HIT2)]]

html = f"""<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width={W}, height={H}" />
    <script src="https://cdn.jsdelivr.net/npm/gsap@3.15.0/dist/gsap.min.js"></script>
    <style>
      :root {{ --ground: #20222e; --ink: #ffffff; --gold: #e8c15a; --red: #ff5a52; --purple: #c795ff; --green: #9ee686; }}
      * {{ margin: 0; padding: 0; box-sizing: border-box; }}
      html, body {{ width: {W}px; height: {H}px; overflow: hidden; background: var(--ground); }}
      #root {{ position: relative; width: {W}px; height: {H}px; overflow: hidden; font-family: Montserrat; color: var(--ink); }}
      .shot, .shot video {{ position: absolute; left: 0; top: 0; width: {W}px; height: {H}px; }}
      .cap {{ position: absolute; left: 120px; width: 768px; text-align: center; font-family: "Archivo Black"; font-size: 76px; line-height: 1.08; z-index: 5;
        text-shadow: 0 6px 0 #000, 0 0 24px rgba(0,0,0,.8), 3px 3px 0 #000, -3px -3px 0 #000, 3px -3px 0 #000, -3px 3px 0 #000; }}
      .cap em {{ font-style: normal; color: var(--gold); }}
      .big {{ font-size: 130px; }}
      .red {{ color: var(--red); }}
      .purple {{ color: var(--purple); }}
      .green {{ color: var(--green); }}
      #dim {{ position: absolute; inset: 0; background: radial-gradient(circle at 50% 46%, rgba(0,0,0,0) 26%, rgba(8,8,20,.75) 70%); }}
      #prompt {{ position: absolute; left: 190px; width: 628px; top: 975px; z-index: 4; }}
      #card {{ background: #15161e; border: 5px solid var(--gold); border-radius: 28px; padding: 24px; text-align: center; }}
      #card h2 {{ font-family: "Archivo Black"; font-size: 52px; color: var(--gold); margin-bottom: 16px; }}
      .key {{ display: inline-block; width: 200px; margin: 0 14px; padding: 10px 0; border-radius: 16px; font-weight: 900; font-size: 44px; background: #33364a; }}
      #flash {{ position: absolute; inset: 0; z-index: 6; background: #fff; opacity: 0; pointer-events: none; }}
      #end {{ position: absolute; inset: 0; z-index: 4; background: linear-gradient(rgba(10,10,22,.88) 0, rgba(10,10,22,.82) 30%, rgba(10,10,22,.35) 55%, rgba(10,10,22,.35) 100%); }}
      #endtext {{ position: absolute; left: 120px; width: 768px; top: 330px; text-align: center; }}
      #endtext h1 {{ font-family: "Archivo Black"; font-size: 124px; line-height: 1; text-shadow: 0 10px 0 #000; }}
      #endtext h1 span {{ color: var(--gold); }}
      #sub {{ margin-top: 30px; font-weight: 700; font-size: 44px; }}
      #dev {{ position: absolute; left: 160px; width: 600px; top: 1110px; text-align: center; font-weight: 700; font-size: 36px; color: var(--gold); }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{DUR}" data-width="{W}" data-height="{H}">
{video}      <div id="freeze" class="clip" data-start="0.2" data-duration="{r(HIT1 - 0.2)}" data-track-index="1" style="position:absolute;inset:0;z-index:2"><div id="dim"></div></div>
      <div id="prompt" class="clip" data-start="0.45" data-duration="{r(HIT1 - 0.45)}" data-track-index="3"><div id="card"><h2>REACTION?</h2><span class="key" id="yes">Y</span><span class="key">N</span></div></div>
{text}      <div id="end" class="clip" data-start="{wide}" data-duration="{r(DUR - wide)}" data-track-index="4">
        <div id="endtext"><h1 id="title">HELD<br><span>ACTION</span></h1><p id="sub">tactics where you<br>interrupt the enemy</p></div>
        <p id="dev">in development · follow along</p>
      </div>
      <div id="flash" class="clip" data-start="0" data-duration="{DUR}" data-track-index="5" data-layout-allow-overlap></div>
{audio}    </div>
    <script>
      const tl = gsap.timeline({{ paused: true }});
      // Titulky naskočí s přestřelením.
      for (const [id, at] of {pops}) {{
        tl.fromTo("#" + id + " .in", {{ scale: 0.55, rotation: -4 }}, {{ scale: 1, rotation: 0, duration: 0.22, ease: "back.out(2.5)", immediateRender: false }}, at);
      }}
      // Punch-in na začátku záběru, otřes a záblesk při zásahu.
      for (const [id, at] of {punches}) {{
        tl.fromTo("#" + id + "-shot", {{ scale: 1.14 }}, {{ scale: 1, duration: 0.35, ease: "power3.out", immediateRender: false }}, at);
      }}
      for (const [id, at] of {hits}) {{
        tl.fromTo("#flash", {{ opacity: 0.85 }}, {{ opacity: 0, duration: 0.22, immediateRender: false }}, at);
        tl.fromTo("#" + id + "-shot", {{ x: 34, scale: 1.1 }}, {{ x: 0, scale: 1, duration: 0.45, ease: "elastic.out(1.2, 0.25)", immediateRender: false }}, at);
      }}
      tl.fromTo("#card", {{ scale: 0.3, opacity: 0 }}, {{ scale: 1, opacity: 1, duration: 0.25, ease: "back.out(2)" }}, 0.45);
      tl.to("#card", {{ scale: 1.05, duration: 0.35, yoyo: true, repeat: 3 }}, 0.8);
      tl.to("#yes", {{ backgroundColor: "#e8c15a", color: "#15161e", scale: 0.85, duration: 0.08 }}, {r(PRESS)});
      tl.fromTo("#title", {{ scale: 2.4, opacity: 0 }}, {{ scale: 1, opacity: 1, duration: 0.3, ease: "power4.in" }}, {r(wide)});
      tl.fromTo("#sub", {{ y: 40, opacity: 0 }}, {{ y: 0, opacity: 1, duration: 0.3 }}, {r(wide + 0.55)});
      tl.fromTo("#dev", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.3 }}, {r(wide + 1.0)});
      window.__timelines["main"] = tl;
      tl.seek(0);
    </script>
  </body>
</html>
"""
open("index.html", "w", encoding="utf-8", newline="\n").write(html)
