# Reel 01: teaser

9:16, asi 13 s. Z kořene repa:

1. `godot --path . --fixed-fps 30 -s <abs>/marketing/reel_01/record.gd -- <abs>/marketing/reel_01/frames` (natočí záběry ze hry)
2. V této složce pro každý záběr: `ffmpeg -framerate 30 -i frames/<záběr>/%04d.jpg -c:v libx264 -crf 17 -pix_fmt yuv420p -g 15 assets/<záběr>.mp4`
3. Zvuky ze skillu `media-use` (`audio/assets/sfx/`) do `assets/sfx/`.
4. `python build.py`, potom `npx hyperframes check` a `npx hyperframes render`.

`index.html` se generuje, upravuj `build.py`.
