"""Sestaví index.html reelu 07 (světlo a mlha). Spuštění z této složky: python build.py"""

DUR = 9.5
# Snímky z record.gd (30 fps).
HIT1, HIT2, WIGHT, BITE, SPELL = 60 / 30, 105 / 30, 150 / 30, 178 / 30, 222 / 30


def span(start, end):
    return f'data-start="{round(start, 3)}" data-duration="{round(end - start, 3)}"'


CAPS = [
    ("c1", 0.0, HIT1, "same fight,<br><span class='gold'>lights out</span>"),
    ("c2", HIT1, WIGHT, "<span class='gold'>torches</span> light<br>the dungeon"),
    ("c3", WIGHT, SPELL, "some heroes<br><span class='green'>see in the dark</span>"),
    ("c4", SPELL, 8.4, "fire bolt<br><span class='gold'>in the dark</span>"),
    ("c5", 8.4, DUR, "work in<br><span class='gold'>progress</span>"),
]
SFX = [("whoosh-short", 0.0, 0.6, 0.7), ("impact-bass-1", HIT1 + 0.4, 0.9, 1.0),
       ("impact-bass-2", HIT2 + 0.4, 1.1, 1.0), ("whoosh-short", WIGHT, 0.6, 0.7),
       ("impact-bass-2", BITE + 0.4, 1.1, 0.9), ("impact-bass-2", SPELL + 0.95, 0.5, 1.0),
       ("pop", SPELL, 0.5, 0.9)]

text = "".join(
    f'      <div id="{i}" class="clip cap" {span(a, b)} data-track-index="{3 + k}"><div class="in">{t}</div></div>\n'
    for k, (i, a, b, t) in enumerate(CAPS))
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
      html, body {{ width: 1080px; height: 1920px; overflow: hidden; background: #111219; }}
      #root {{ position: relative; width: 1080px; height: 1920px; overflow: hidden; font-family: Montserrat; color: #fff; }}
      .half {{ position: absolute; left: 0; width: 1080px; height: 640px; }}
      .half video {{ position: absolute; left: 0; top: 0; width: 1080px; height: 640px; }}
      .cap, .tag {{ position: absolute; font-family: "Archivo Black"; z-index: 5;
        text-shadow: 0 5px 0 #000, 0 0 24px rgba(0,0,0,.8), 3px 3px 0 #000, -3px -3px 0 #000, 3px -3px 0 #000, -3px 3px 0 #000; }}
      .cap {{ left: 60px; top: 190px; width: 840px; text-align: center; font-size: 74px; line-height: 1.1; }}
      .tag {{ left: 70px; font-size: 52px; }}
      .red {{ color: #ff5a52; }}
      .gold {{ color: #e8c15a; }}
      .green {{ color: #7dffc8; }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{DUR}" data-width="1080" data-height="1920">
      <div class="half" style="top:380px"><video id="old" class="clip" src="assets/old.mp4" muted {span(0, DUR)} data-track-index="0"></video></div>
      <div class="half" style="top:1030px"><video id="new" class="clip" src="assets/new.mp4" muted {span(0, DUR)} data-track-index="1"></video></div>
      <div id="before" class="clip tag" style="top:400px" {span(0, DUR)} data-track-index="12">before</div>
      <div id="after" class="clip tag gold" style="top:1050px" {span(0, DUR)} data-track-index="13">after</div>
{text}      <audio id="music" class="clip" src="assets/music.mp3" data-start="0" data-duration="{DUR}" data-volume="0.8" data-track-index="50"></audio>
{audio}    </div>
    <script>
      const tl = gsap.timeline({{ paused: true }});
      for (const [id, at] of {pops}) {{
        tl.fromTo("#" + id + " .in", {{ scale: 0.6 }}, {{ scale: 1, duration: 0.2, ease: "back.out(2.5)", immediateRender: false }}, at);
      }}
      window.__timelines["main"] = tl;
      tl.seek(0);
    </script>
  </body>
</html>
"""
open("index.html", "w", encoding="utf-8", newline="\n").write(html)
