"""Sestaví index.html reelu 02 (pokrok). Spuštění z této složky: python build.py"""

SPLIT, AMBUSH, COVER, HUD, DUR = 0.0, 4.5, 6.933, 10.1, 13.1
PAUSE, HIT = 2.3, 100 / 30
ZOOM = HUD + 0.8
# Výřezy z obrazovky hry 1280x720: tooltip a combat log.
OX, OY, OW, OH = 620, 30, 296, 80
LX, LY, LW, LH = 952, 270, 264, 98
OK, LK = 768 / OW, 768 / LW


def clip(ident, src, start, dur, extra=""):
    return (f'<video id="{ident}" class="clip" src="assets/{src}.mp4" muted data-start="{round(start, 3)}" '
            f'data-duration="{round(dur, 3)}" data-track-index="{extra or 0}"></video>')


def cap(ident, start, end, top, text, cls=""):
    return (f'      <div id="{ident}" class="clip cap {cls}" style="top:{top}px" data-start="{round(start, 3)}" '
            f'data-duration="{round(end - start, 3)}" data-track-index="3"><div class="in">{text}</div></div>\n')


CAPS = [
    ("first", 0.0, AMBUSH, 295, "FIRST BUILD", "tag old"),
    ("now", 0.0, AMBUSH, 990, "NOW", "tag new"),
    ("c1", HIT, AMBUSH, 385, "walks right past", "small"),
    ("c2", PAUSE, HIT, 1080, "wait.", "gold"),
    ("c3", HIT, AMBUSH, 1080, "not anymore.", "red"),
    ("c4", AMBUSH, COVER, 330, "+ <span class='purple'>traps</span>", "big"),
    ("c5", COVER, HUD, 330, "+ <span class='green'>cover</span>", "big"),
    ("c6", HUD, HUD + 1.8, 360, "+ hit odds<br>&amp; combat log", ""),
    ("c7", HUD + 1.8, DUR, 360, "what should<br>we add <em>next?</em>", ""),
]
SFX = [
    ("whoosh-short", 0.0, 0.6, 0.6), ("impact-bass-1", PAUSE, 1.0, 0.7), ("impact-bass-2", HIT - 0.05, 1.1, 1.0),
    ("whoosh-short", AMBUSH - 0.05, 0.6, 0.6), ("click", AMBUSH + 0.5, 0.37, 1.0),
    ("impact-bass-1", AMBUSH + 1.52, 0.9, 1.0), ("whoosh-short", COVER - 0.05, 0.6, 0.6),
    ("error", COVER + 0.1, 0.9, 0.5), ("ping", COVER + 1.7, 1.0, 0.6),
    ("whoosh-short", HUD - 0.05, 0.6, 0.6), ("pop", HUD + 0.7, 0.5, 0.8), ("pop", HUD + 1.8, 0.5, 0.7),
]

audio = "".join(
    f'      <audio id="s{k}" class="clip" src="assets/sfx/{f}.mp3" data-start="{round(s, 3)}" '
    f'data-duration="{round(min(d, DUR - s), 3)}" data-volume="{v}" data-track-index="{10 + k}"></audio>\n'
    for k, (f, s, d, v) in enumerate(SFX))
text = "".join(cap(*c) for c in CAPS)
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
      .half {{ position: absolute; left: 0; width: 1080px; height: 960px; overflow: hidden; }}
      .half video {{ position: absolute; left: 0; width: 1080px; height: 1920px; }}
      #top video {{ top: -220px; }}
      #bottom video {{ top: -330px; }}
      #top {{ top: 0; }}
      #bottom {{ top: 960px; }}
      #divider {{ position: absolute; left: 0; top: 955px; width: 1080px; height: 10px; background: #e8c15a; z-index: 3; }}
      .full, .full video {{ position: absolute; left: 0; top: 0; width: 1080px; height: 1920px; }}
      #screen {{ position: absolute; left: 0; top: 640px; width: 1080px; height: 608px; }}
      #screen video {{ position: absolute; left: 0; top: 0; width: 1080px; height: 608px; }}
      .zoom {{ position: absolute; left: 120px; width: 768px; overflow: hidden; border: 5px solid #e8c15a; border-radius: 20px; box-sizing: content-box; margin: -5px; }}
      .zoom video {{ position: absolute; }}
      #odds {{ top: 620px; height: {round(OH * OK)}px; }}
      #odds video {{ left: {round(-OX * OK)}px; top: {round(-OY * OK)}px; width: {round(1280 * OK)}px; height: {round(720 * OK)}px; }}
      #logzoom {{ top: 880px; height: {round(LH * LK)}px; }}
      #logzoom video {{ left: {round(-LX * LK)}px; top: {round(-LY * LK)}px; width: {round(1280 * LK)}px; height: {round(720 * LK)}px; }}
      .cap {{ position: absolute; left: 120px; width: 768px; text-align: center; font-family: "Archivo Black"; font-size: 76px; line-height: 1.08; z-index: 5;
        text-shadow: 0 6px 0 #000, 0 0 24px rgba(0,0,0,.8), 3px 3px 0 #000, -3px -3px 0 #000, 3px -3px 0 #000, -3px 3px 0 #000; }}
      .cap em {{ font-style: normal; color: #e8c15a; }}
      .tag {{ font-size: 62px; }}
      .old {{ color: #b9bbc9; }}
      .new {{ color: #9ee686; }}
      .small {{ font-size: 46px; }}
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
      <div class="full" id="cover-shot">{clip("cover", "cover", COVER, HUD - COVER)}</div>
      <div id="screen">{clip("hud", "hud", HUD, ZOOM - HUD)}</div>
      <div class="zoom" id="odds">{clip("hud-odds", "hud", ZOOM, DUR - ZOOM).replace('data-duration', 'data-media-start="0.8" data-duration')}</div>
      <div class="zoom" id="logzoom">{clip("hud-log", "hud", ZOOM, DUR - ZOOM, 2).replace('data-duration', 'data-media-start="0.8" data-duration')}</div>
{text.replace('id="first" class="clip', 'id="tag-first" class="clip').replace('id="now" class="clip', 'id="tag-now" class="clip')}      <p id="mark" class="clip" data-start="{round(ZOOM, 3)}" data-duration="{round(DUR - ZOOM, 3)}" data-track-index="4">Held Action · work in progress</p>
      <div id="flash" class="clip" data-start="0" data-duration="{DUR}" data-track-index="5" data-layout-allow-overlap></div>
{audio}    </div>
    <script>
      const tl = gsap.timeline({{ paused: true }});
      for (const [id, at] of {pops}) {{
        tl.fromTo("#" + id + " .in", {{ scale: 0.55, rotation: -4 }}, {{ scale: 1, rotation: 0, duration: 0.22, ease: "back.out(2.5)", immediateRender: false }}, at);
      }}
      for (const [id, at] of [["ambush", {AMBUSH}], ["cover", {COVER}]]) {{
        tl.fromTo("#" + id + "-shot", {{ scale: 1.14 }}, {{ scale: 1, duration: 0.35, ease: "power3.out", immediateRender: false }}, at);
      }}
      for (const [id, at] of [["bottom", {round(HIT, 3)}], ["ambush-shot", {round(AMBUSH + 1.567, 3)}]]) {{
        tl.fromTo("#flash", {{ opacity: 0.7 }}, {{ opacity: 0, duration: 0.22, immediateRender: false }}, at);
        tl.fromTo("#" + id, {{ x: 34 }}, {{ x: 0, duration: 0.45, ease: "elastic.out(1.2, 0.25)", immediateRender: false }}, at);
      }}
      for (const id of ["odds", "logzoom"]) {{
        tl.fromTo("#" + id, {{ opacity: 0 }}, {{ opacity: 0, duration: 0.01, immediateRender: true }}, 0);
        tl.fromTo("#" + id, {{ scale: 0.6, opacity: 0 }}, {{ scale: 1, opacity: 1, duration: 0.3, ease: "back.out(2)", immediateRender: false }}, {round(ZOOM, 3)});
      }}
      window.__timelines["main"] = tl;
      tl.seek(0);
    </script>
  </body>
</html>
"""
open("index.html", "w", encoding="utf-8", newline="\n").write(html)
