"""Sestaví index.html reelu 03 (spelly a ikony). Spuštění z této složky: python build.py"""

FIRE, SPIRIT, UI, DUR = 0.0, 3.5, 7.5, 11.5
BOOM = FIRE + 55 / 30
DOWN = SPIRIT + 92 / 30


def span(start, end):
    return f'data-start="{round(start, 3)}" data-duration="{round(end - start, 3)}"'


CAPS = [  # id, od, do, top, text, třída
    ("c1", FIRE, SPIRIT, 330, "new:<br><span class='fire'>fireball</span>", ""),
    ("c2", BOOM + 0.2, SPIRIT, 1180, "4 down.", "red"),
    ("c3", SPIRIT, UI, 330, "new:<br><span class='gold'>holy aura</span>", ""),
    ("c4", SPIRIT + 1.8, UI, 1180, "walk in?<br><span class='red'>you fall.</span>", ""),
    ("c5", UI, DUR, 330, "buttons<br><span class='green'>got icons</span>", ""),
    ("c6", UI, DUR, 620, "before", "tag old"),
    ("c7", UI + 0.6, DUR, 820, "now", "tag green"),
    ("c8", UI + 2.0, DUR, 1220, "what's <span class='gold'>next?</span>", ""),
]
SFX = [("whoosh-short", FIRE, 0.6, 0.6), ("click", 20 / 30, 0.37, 1.0), ("impact-bass-2", BOOM, 1.1, 1.0),
       ("whoosh-short", SPIRIT - 0.05, 0.6, 0.6), ("ping", SPIRIT + 20 / 30, 1.0, 0.7),
       ("impact-bass-1", DOWN, 0.9, 1.0), ("whoosh-short", UI - 0.05, 0.6, 0.6), ("pop", UI + 0.6, 0.5, 0.9),
       ("pop", UI + 2.0, 0.5, 0.9)]

text = "".join(
    f'      <div id="{i}" class="clip cap {cls}" style="top:{top}px" {span(a, b)} data-track-index="{3 + k}">'
    f'<div class="in">{t}</div></div>\n' for k, (i, a, b, top, t, cls) in enumerate(CAPS))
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
      .bar {{ position: absolute; left: 120px; width: 768px; border: 4px solid #44475c; border-radius: 14px; }}
      .cap {{ position: absolute; left: 120px; width: 768px; text-align: center; font-family: "Archivo Black"; font-size: 84px; line-height: 1.1; z-index: 5;
        text-shadow: 0 6px 0 #000, 0 0 24px rgba(0,0,0,.8), 3px 3px 0 #000, -3px -3px 0 #000, 3px -3px 0 #000, -3px 3px 0 #000; }}
      .tag {{ font-size: 52px; }}
      .old {{ color: #b9bbc9; }}
      .fire {{ color: #ff9a4a; }}
      .gold {{ color: #e8c15a; }}
      .red {{ color: #ff5a52; }}
      .green {{ color: #9ee686; }}
      #flash {{ position: absolute; inset: 0; z-index: 4; background: #ffb060; opacity: 0; pointer-events: none; }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{DUR}" data-width="1080" data-height="1920">
      <div class="full"><video id="fire" class="clip" src="assets/fireball.mp4" muted {span(FIRE, SPIRIT)} data-track-index="0"></video></div>
      <div class="full"><video id="spirit" class="clip" src="assets/guardians.mp4" muted {span(SPIRIT, UI)} data-track-index="0"></video></div>
      <img id="oldbar" class="clip bar" style="top:700px" src="assets/old_bar.png" {span(UI, DUR)} data-track-index="1" />
      <img id="newbar" class="clip bar" style="top:900px" src="assets/new_bar.png" {span(UI + 0.6, DUR)} data-track-index="2" />
{text}      <div id="flash" class="clip" data-start="0" data-duration="{DUR}" data-track-index="15" data-layout-allow-overlap></div>
      <audio id="music" class="clip" src="assets/music.mp3" data-start="0" data-duration="{DUR}" data-volume="0.45" data-track-index="40"></audio>
{audio}    </div>
    <script>
      const tl = gsap.timeline({{ paused: true }});
      for (const [id, at] of {pops}) {{
        tl.fromTo("#" + id + " .in", {{ scale: 0.55 }}, {{ scale: 1, duration: 0.22, ease: "back.out(2.5)", immediateRender: false }}, at);
      }}
      tl.fromTo("#flash", {{ opacity: 0.6 }}, {{ opacity: 0, duration: 0.3, immediateRender: false }}, {round(BOOM, 3)});
      window.__timelines["main"] = tl;
      tl.seek(0);
    </script>
  </body>
</html>
"""
open("index.html", "w", encoding="utf-8", newline="\n").write(html)
