# Reel 07: světlo a mlha

Stejná bitka jako v reelu 06. „Před“ je `reel_06/assets/new.mp4` (commit 2fad002), „po“ natočí `record.gd`:

    godot --path . --fixed-fps 30 --disable-vsync -s <abs>/record.gd -- <abs>/frames
    ffmpeg -framerate 30 -i frames/%04d.jpg -c:v libx264 -pix_fmt yuv420p -g 30 -crf 18 assets/new.mp4
    python build.py && render (jako reel 02)
