"""Sestaví index.html reelu 05 (srovnání vzhledu A/B). Spuštění z této složky: python build.py"""

DUR = 15.0
CUTS = [0, 1.8, 3.6, 5.2, 7.0, 8.2, 9.4, 10.8, 12.0, DUR]
# Titulek nahoře pro každý záběr: (velký, malý).
TEXT = [
    ("which look for<br>my <span class='gold'>tactics game?</span>", "same scene, same light"),
    ("<span class='red'>attack</span>", "one Fighter, two styles"),
    ("walk", "B comes with 70+ animations"),
    ("death", "both can fall"),
    ("Rogue", "A has no animations yet"),
    ("Cleric", "B is a stand-in: no cleric in the pack"),
    ("Wizard", "B can already cast"),
    ("Skeleton", "cute or scary?"),
    ("<span class='gold'>A or B?</span>", "tell me in the comments"),
]
SFX = [("whoosh-short", t, 0.5, 0.7) for t in CUTS[1:-2]] + [
    ("impact-bass-1", 0.0, 0.9, 0.9), ("impact-bass-2", 2.45, 1.1, 0.9), ("impact-bass-2", 6.1, 1.1, 1.0),
    ("pop", 10.0, 0.5, 0.9), ("impact-bass-1", 12.0, 0.9, 1.0)]


def span(start, end):
    return f'data-start="{round(start, 3)}" data-duration="{round(end - start, 3)}"'


def tag(ident, letter, what, x, y, start, end, track):
    return (f'      <div id="{ident}" class="clip tag" style="left:{x - 170}px;top:{y}px" {span(start, end)} '
            f'data-track-index="{track}"><b>{letter}</b><small>{what}</small></div>\n')


text = ""
for k, (big, small) in enumerate(TEXT):
    text += (f'      <div id="c{k}" class="clip cap" {span(CUTS[k], CUTS[k + 1])} data-track-index="{3 + k}">'
             f'<div class="in">{big}<small>{small}</small></div></div>\n')
text += tag("ta", "A", "my own models", 271, 1190, 0, 12.0, 13)
text += tag("tb", "B", "free asset pack", 760, 1190, 0, 12.0, 14)
text += tag("fa", "A", "", 190, 510, 12.0, DUR, 15)
text += tag("fb", "B", "", 190, 970, 12.0, DUR, 16)
audio = "".join(
    f'      <audio id="s{k}" class="clip" src="assets/sfx/{f}.mp3" {span(s, min(s + d, DUR))} data-volume="{v}" '
    f'data-track-index="{20 + k}"></audio>\n' for k, (f, s, d, v) in enumerate(SFX))
pops = [[f"c{k}", CUTS[k]] for k in range(1, len(TEXT))]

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
      .cap, .tag {{ position: absolute; text-align: center; font-family: "Archivo Black"; z-index: 5;
        text-shadow: 0 6px 0 #000, 0 0 24px rgba(0,0,0,.8), 3px 3px 0 #000, -3px -3px 0 #000, 3px -3px 0 #000, -3px 3px 0 #000; }}
      .cap {{ left: 60px; top: 250px; width: 840px; font-size: 76px; line-height: 1.12; }}
      .cap small {{ display: block; margin-top: 22px; font-family: Montserrat; font-weight: 800; font-size: 44px; }}
      .tag {{ width: 340px; font-size: 120px; line-height: 1; }}
      .tag small {{ display: block; margin-top: 8px; font-size: 36px; }}
      .red {{ color: #ff5a52; }}
      .gold {{ color: #e8c15a; }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{DUR}" data-width="1080" data-height="1920">
      <div class="full"><video id="cmp" class="clip" src="assets/cmp.mp4" muted {span(0, DUR)} data-track-index="0"></video></div>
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
