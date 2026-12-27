# Reel 04: AI nepřátel (návrh)

Z kořene repa (`<abs>` = absolutní cesta k repu):

1. `godot --path . --fixed-fps 30 -s <abs>/marketing/reel_04/record.gd -- <abs>/marketing/reel_04/frames`
2. V této složce: `ffmpeg -framerate 30 -i frames/ai/%04d.jpg -c:v libx264 -crf 17 -pix_fmt yuv420p -g 15 assets/ai.mp4`, hudba jako u reelu 02 (`-ss 45`, délka záběru), zvuky do `assets/sfx/`.
3. `python build.py`, `check`, `render`, hlasitost jako u reelu 02.

Rozhodnutí v záběru dělá skutečná `EnemyAI`; naaranžované jsou pozice, HP a seed (všechny útoky trefí).
