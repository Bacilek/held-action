# Reel 08: mise 1, záchrana

Příběh mise v osmi záběrech (commit 155b43a). Scéna je v `record.gd` (seed 4, pevné pozice, postavy se mezi záběry přemisťují).

    godot --path . --fixed-fps 30 --disable-vsync -s <abs>/record.gd -- <abs>/frames
    ffmpeg -framerate 30 -i frames/%04d.jpg -c:v libx264 -pix_fmt yuv420p -g 30 -crf 18 assets/game.mp4
    python build.py && render (jako reel 02)

Hudba: „Chiptune Heist Music“ (ASSETS.md), `-ss 45 -t 14` + loudnorm. Zvuky z předchozích reelů.
