"""Sestaví index.html reelu 08 (mise 1: záchrana). Spuštění z této složky: python build.py"""

DUR = 14.0
# Hranice záběrů = snímky z record.gd (30 fps).
CUTS = [0, 45, 96, 147, 198, 246, 294, 354]
T = [round(f / 30, 3) for f in CUTS] + [DUR]


def span(start, end):
    return f'data-start="{round(start, 3)}" data-duration="{round(end - start, 3)}"'


CAPS = [
    "your friends are<br><span class='gold'>locked up</span>",
    "sneak in<br>through the dark",
    "<span class='red'>red tiles</span>: the guard<br>will see you",
    "<span class='red'>ALARM!</span>",
    "fight your<br>way in",
    "<span class='green'>free</span> the Wizard",
    "<span class='gold'>FIREBALL</span>",
    "now get<br>everyone out",
]
SFX = [("whoosh-short", at, 0.5, 0.6) for at in T[:-1]] + [
    ("impact-bass-1", 5.15, 1.0, 1.0), ("impact-bass-2", 7.2, 0.9, 1.0),
    ("pop", 8.6, 0.5, 1.0), ("impact-bass-1", 11.0, 1.2, 1.0),
]

text = "".join(
    f'      <div id="c{k}" class="clip cap" {span(T[k], T[k + 1])} data-track-index="{3 + k}"><div class="in">{t}</div></div>\n'
    for k, t in enumerate(CAPS))
audio = "".join(
    f'      <audio id="s{k}" class="clip" src="assets/sfx/{f}.mp3" {span(s, min(s + d, DUR))} data-volume="{v}" '
    f'data-track-index="{20 + k}"></audio>\n' for k, (f, s, d, v) in enumerate(SFX))
pops = [[f"c{k}", T[k]] for k in range(1, len(CAPS))]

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
      video {{ position: absolute; left: 0; top: 0; width: 1080px; height: 1920px; }}
      .cap, .title {{ position: absolute; left: 60px; width: 840px; text-align: center; z-index: 5;
        font-family: "Archivo Black"; line-height: 1.1;
        text-shadow: 0 5px 0 #000, 0 0 30px rgba(0,0,0,.9), 3px 3px 0 #000, -3px -3px 0 #000, 3px -3px 0 #000, -3px 3px 0 #000; }}
      .cap {{ top: 250px; font-size: 80px; }}
      .title {{ top: 470px; font-size: 96px; }}
      .title small {{ display: block; font-size: 40px; margin-top: 14px; color: #c9cbe0; }}
      .red {{ color: #ff5a52; }}
      .gold {{ color: #e8c15a; }}
      .green {{ color: #7dffc8; }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{DUR}" data-width="1080" data-height="1920">
      <video id="game" class="clip" src="assets/game.mp4" muted {span(0, DUR)} data-track-index="0"></video>
{text}      <div id="title" class="clip title" {span(T[-2] + 0.6, DUR)} data-track-index="12"><div class="in">HELD ACTION<small>work in progress</small></div></div>
      <audio id="music" class="clip" src="assets/music.mp3" {span(0, DUR)} data-volume="0.8" data-track-index="50"></audio>
{audio}    </div>
    <script>
      const tl = gsap.timeline({{ paused: true }});
      for (const [id, at] of {pops + [["title", round(T[-2] + 0.6, 3)]]}) {{
        tl.fromTo("#" + id + " .in", {{ scale: 0.6 }}, {{ scale: 1, duration: 0.2, ease: "back.out(2.5)", immediateRender: false }}, at);
      }}
      window.__timelines["main"] = tl;
      tl.seek(0);
    </script>
  </body>
</html>
"""
open("index.html", "w", encoding="utf-8", newline="\n").write(html)
