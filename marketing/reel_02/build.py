"""Sestaví index.html reelu 02 (pokrok). Spuštění z této složky: python build.py"""

SPLIT, AMBUSH, COVER, TABLE, DUR = 0.0, 5.5, 7.933, 11.1, 17.6
PAUSE, HIT = 2.3, 120 / 30
# Srovnání po řádcích: (první verze, teď).
ROWS = [("just walking", "attacks + HP"), ("no turns", "initiative + turns"),
        ("walls = scenery", "walls = cover"), ("no info", "hit odds + log")]
ROW_AT = [TABLE + 0.5 + 1.3 * k for k in range(len(ROWS))]


def clip(ident, src, start, dur, extra=""):
    return (f'<video id="{ident}" class="clip" src="assets/{src}.mp4" muted data-start="{round(start, 3)}" '
            f'data-duration="{round(dur, 3)}" data-track-index="{extra or 0}"></video>')


def cap(ident, start, end, top, text, cls=""):
    return (f'      <div id="{ident}" class="clip cap {cls}" style="top:{top}px" data-start="{round(start, 3)}" '
            f'data-duration="{round(end - start, 3)}" data-track-index="3"><div class="in">{text}</div></div>\n')


CAPS = [
    ("first", 0.0, AMBUSH, 240, "FIRST BUILD", "tag old"),
    ("now", 0.0, AMBUSH, 990, "NOW", "tag new"),
    ("c1", 1.3, AMBUSH, 325, "enemy just walks away", "small"),
    ("c2", PAUSE, HIT, 1075, "it's leaving!<br><em>hit it?</em>", "mid"),
    ("c3", HIT, AMBUSH, 1075, "free attack.", "mid red"),
    ("c4", AMBUSH, COVER, 330, "new:<br><span class='purple'>set a trap</span>", "mid2"),
    ("c5", COVER, TABLE, 330, "new:<br><span class='green'>walls = cover</span>", "mid2"),
    ("head", TABLE, DUR, 330, "<span class='old'>first build</span><br>vs <span class='green'>now</span>", ""),
    ("next", ROW_AT[-1] + 1.0, DUR, 1220, "what's <em>next?</em>", ""),
]
SFX = [
    ("whoosh-short", 0.0, 0.6, 0.6), ("impact-bass-1", PAUSE, 1.0, 0.7), ("impact-bass-2", HIT - 0.05, 1.1, 1.0),
    ("whoosh-short", AMBUSH - 0.05, 0.6, 0.6), ("click", AMBUSH + 0.5, 0.37, 1.0),
    ("impact-bass-1", AMBUSH + 1.52, 0.9, 1.0), ("whoosh-short", COVER - 0.05, 0.6, 0.6),
    ("error", COVER + 0.1, 0.9, 0.5), ("ping", COVER + 1.7, 1.0, 0.6),
    ("whoosh-short", TABLE - 0.05, 0.6, 0.6),
] + [("pop", at, 0.5, 0.8) for at in ROW_AT]

audio = "".join(
    f'      <audio id="s{k}" class="clip" src="assets/sfx/{f}.mp3" data-start="{round(s, 3)}" '
    f'data-duration="{round(min(d, DUR - s), 3)}" data-volume="{v}" data-track-index="{10 + k}"></audio>\n'
    for k, (f, s, d, v) in enumerate(SFX))
text = "".join(cap(*c) for c in CAPS)
rows = "".join(
    f'      <div id="r{k}" class="clip row" style="top:{540 + 165 * k}px" data-start="{round(at, 3)}" '
    f'data-duration="{round(DUR - at, 3)}" data-track-index="{30 + k}"><div class="in"><div class="was">{a}</div>'
    f'<div class="is">{b}</div></div></div>\n'
    for k, ((a, b), at) in enumerate(zip(ROWS, ROW_AT)))
audio_music = (f'      <audio id="music" class="clip" src="assets/music.mp3" data-start="0" data-duration="{DUR}" '
               f'data-volume="0.45" data-track-index="40"></audio>\n')
pops = [[c[0], round(c[1], 3)] for c in CAPS if c[1] > 0] + [[f"r{k}", round(at, 3)] for k, at in enumerate(ROW_AT)]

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
      .half {{ position: absolute; left: 0; width: 1080px; height: 960px; overflow: hidden; }}
      .half video {{ position: absolute; left: 0; width: 1080px; height: 1920px; }}
      #top video {{ top: -150px; }}
      #bottom video {{ top: -330px; }}
      #top {{ top: 0; }}
      #bottom {{ top: 960px; }}
      #divider {{ position: absolute; left: 0; top: 955px; width: 1080px; height: 10px; background: #e8c15a; z-index: 3; }}
      .full, .full video {{ position: absolute; left: 0; top: 0; width: 1080px; height: 1920px; }}
      #dim {{ position: absolute; inset: 0; background: rgba(12,12,24,.82); z-index: 2; }}
      .row {{ position: absolute; left: 120px; width: 768px; height: 150px; z-index: 4; text-align: center; }}
      .was {{ font-weight: 700; font-size: 40px; color: #b9bbc9; text-decoration: line-through; }}
      .is {{ font-family: "Archivo Black"; font-size: 58px; color: #9ee686; }}
      .cap {{ position: absolute; left: 120px; width: 768px; text-align: center; font-family: "Archivo Black"; font-size: 76px; line-height: 1.08; z-index: 5;
        text-shadow: 0 6px 0 #000, 0 0 24px rgba(0,0,0,.8), 3px 3px 0 #000, -3px -3px 0 #000, 3px -3px 0 #000, -3px 3px 0 #000; }}
      .cap em {{ font-style: normal; color: #e8c15a; }}
      .tag {{ font-size: 62px; }}
      .old {{ color: #b9bbc9; }}
      .new {{ color: #9ee686; }}
      .small {{ font-size: 50px; }}
      .mid {{ font-size: 64px; }}
      .mid2 {{ font-size: 80px; }}
      .big {{ font-size: 120px; }}
      .gold {{ color: #e8c15a; }}
      .red {{ color: #ff5a52; }}
      .purple {{ color: #c795ff; }}
      .green {{ color: #9ee686; }}
      #mark {{ position: absolute; left: 120px; width: 768px; top: 1200px; text-align: center; font-weight: 700; font-size: 34px; color: #e8c15a; z-index: 5; text-shadow: 0 3px 0 #000; }}
      #flash {{ position: absolute; inset: 0; z-index: 6; background: #fff; opacity: 0; pointer-events: none; }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{DUR}" data-width="1080" data-height="1920">
      <div class="half" id="top">{clip("first", "first", SPLIT, AMBUSH)}</div>
      <div class="half" id="bottom">{clip("chase", "chase", SPLIT, AMBUSH)}</div>
      <div id="divider" class="clip" data-start="0" data-duration="{AMBUSH}" data-track-index="1"></div>
      <div class="full" id="ambush-shot">{clip("ambush", "ambush", AMBUSH, COVER - AMBUSH)}</div>
      <div class="full" id="cover-shot">{clip("cover", "cover", COVER, TABLE - COVER)}</div>
      <div class="full" id="table-bg">{clip("wide", "wide", TABLE, DUR - TABLE).replace("muted", 'muted data-playback-rate="0.5"')}</div>
      <div id="dim" class="clip" data-start="{TABLE}" data-duration="{round(DUR - TABLE, 3)}" data-track-index="2"></div>
{text.replace('id="first" class="clip', 'id="tag-first" class="clip').replace('id="now" class="clip', 'id="tag-now" class="clip')}{rows}      <div id="flash" class="clip" data-start="0" data-duration="{DUR}" data-track-index="5" data-layout-allow-overlap></div>
{audio}{audio_music}    </div>
    <script>
      const tl = gsap.timeline({{ paused: true }});
      for (const [id, at] of {pops}) {{
        tl.fromTo("#" + id + " .in", {{ scale: 0.55, rotation: -4 }}, {{ scale: 1, rotation: 0, duration: 0.22, ease: "back.out(2.5)", immediateRender: false }}, at);
      }}
      for (const [id, at] of [["ambush", {AMBUSH}], ["cover", {COVER}]]) {{
        tl.fromTo("#" + id + "-shot", {{ scale: 1.14 }}, {{ scale: 1, duration: 0.35, ease: "power3.out", immediateRender: false }}, at);
      }}
      for (const [id, at] of [["ambush-shot", {round(AMBUSH + 1.567, 3)}]]) {{
        tl.fromTo("#flash", {{ opacity: 0.7 }}, {{ opacity: 0, duration: 0.22, immediateRender: false }}, at);
        tl.fromTo("#" + id, {{ x: 34 }}, {{ x: 0, duration: 0.45, ease: "elastic.out(1.2, 0.25)", immediateRender: false }}, at);
      }}
      // Zásah ve srovnání jen blikne, bez otřesu záběru.
      tl.fromTo("#flash", {{ opacity: 0.45 }}, {{ opacity: 0, duration: 0.2, immediateRender: false }}, {round(HIT, 3)});
      window.__timelines["main"] = tl;
      tl.seek(0);
    </script>
  </body>
</html>
"""
open("index.html", "w", encoding="utf-8", newline="\n").write(html)
