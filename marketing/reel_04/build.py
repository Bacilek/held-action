"""Sestaví index.html reelu 04 (AI nepřátel). Spuštění z této složky: python build.py"""

DUR = 6.6
SHOT, SECOND, WIGHT, BOW, DOWN = 32 / 30, 58 / 30, 72 / 30, 84 / 30, 110 / 30


def span(start, end):
    return f'data-start="{round(start, 3)}" data-duration="{round(end - start, 3)}"'


CAPS = [  # id, od, do, top, text
    ("c1", 0.0, WIGHT, 260, "new:<br>enemies <span class='red'>play back</span>"),
    ("c2", WIGHT, DOWN, 260, "meet the <span class='gold'>Wight</span>"),
    ("c3", DOWN, 5.1, 260, "<span class='red'>no mercy</span>"),
    ("c4", 5.1, DUR, 260, "<span class='gold'>your move.</span>"),
]
SFX = [("whoosh-short", 0.0, 0.6, 0.6), ("click", SHOT, 0.37, 1.0), ("click", SECOND, 0.37, 1.0),
       ("impact-bass-1", BOW, 0.9, 1.0), ("impact-bass-2", DOWN, 1.1, 1.0), ("pop", 5.1, 0.5, 0.9)]

text = "".join(
    f'      <div id="{i}" class="clip cap" style="top:{top}px" {span(a, b)} data-track-index="{3 + k}">'
    f'<div class="in">{t}</div></div>\n' for k, (i, a, b, top, t) in enumerate(CAPS))
audio = "".join(
    f'      <audio id="s{k}" class="clip" src="assets/sfx/{f}.mp3" {span(s, min(s + d, DUR))} data-volume="{v}" '
    f'data-track-index="{20 + k}"></audio>\n' for k, (f, s, d, v) in enumerate(SFX))
pops = [[c[0], round(c[1], 3)] for c in CAPS if c[1] > 0]

html = f"""<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=1080, height=1920" />
    <script src="https://cdn.jsdelivr.net/npm/gsap@3.15.0/dist/gsap.min.js"></script>
    <style>
      * {{ margin: 0; padding: 0; box-sizing: border-box; }}
      html, body {{ width: 1080px; height: 1920px; overflow: hidden; background: #20222e; }}
      #root {{ position: relative; width: 1080px; height: 1920px; overflow: hidden; font-family: Montserrat; color: #fff; }}
      .full, .full video {{ position: absolute; left: 0; top: 0; width: 1080px; height: 1920px; }}
      .full {{ top: 150px; }}
      .cap {{ position: absolute; left: 120px; width: 768px; text-align: center; font-family: "Archivo Black"; font-size: 72px; line-height: 1.12; z-index: 5;
        text-shadow: 0 6px 0 #000, 0 0 24px rgba(0,0,0,.8), 3px 3px 0 #000, -3px -3px 0 #000, 3px -3px 0 #000, -3px 3px 0 #000; }}
      .red {{ color: #ff5a52; }}
      .gold {{ color: #e8c15a; }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{DUR}" data-width="1080" data-height="1920">
      <div class="full"><video id="ai" class="clip" src="assets/ai.mp4" muted {span(0, DUR)} data-track-index="0"></video></div>
{text}      <audio id="music" class="clip" src="assets/music.mp3" data-start="0" data-duration="{DUR}" data-volume="0.45" data-track-index="40"></audio>
{audio}    </div>
    <script>
      const tl = gsap.timeline({{ paused: true }});
      for (const [id, at] of {pops}) {{
        tl.fromTo("#" + id + " .in", {{ scale: 0.55 }}, {{ scale: 1, duration: 0.22, ease: "back.out(2.5)", immediateRender: false }}, at);
      }}
      window.__timelines["main"] = tl;
      tl.seek(0);
    </script>
  </body>
</html>
"""
open("index.html", "w", encoding="utf-8", newline="\n").write(html)
