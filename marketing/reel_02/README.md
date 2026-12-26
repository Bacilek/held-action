# Reel 02: pokrok (první verze vs. teď)

Z kořene repa (`<abs>` = absolutní cesta k repu):

1. Stará verze: `git worktree add --detach marketing/.work/first 87bdb32`, v ní `godot --headless --path marketing/.work/first --import`.
2. `godot --path marketing/.work/first --fixed-fps 30 -s <abs>/marketing/reel_02/record_old.gd -- <abs>/marketing/reel_02/frames/first`
3. `godot --path . --fixed-fps 30 -s <abs>/marketing/reel_02/record.gd -- <abs>/marketing/reel_02/frames`
4. V této složce `ffmpeg -framerate 30 -i frames/<záběr>/%04d.jpg -c:v libx264 -crf 17 -pix_fmt yuv420p -g 15 assets/<záběr>.mp4` (first, chase). `ambush.mp4`, `cover.mp4` a `wide.mp4` jsou z reelu 01. Zvuky do `assets/sfx/` jako u reelu 01.
5. Hudba: „Chiptune Heist Music“ (odkaz v `ASSETS.md`) do `marketing/.work/music/heist.mp3`, potom `ffmpeg -ss 45 -t 17.6 -i ... -af "afade=t=in:d=0.3,afade=t=out:st=16.4:d=1.2,loudnorm=I=-18:TP=-2" assets/music.mp3`.
6. `python build.py`, `npx hyperframes check`, `npx hyperframes render`, potom hlasitost: `ffmpeg -i <render> -c:v copy -af "volume=2dB,alimiter=limit=0.84:level=false" -c:a aac renders/held-action-reel-02.mp4`.
7. `git worktree remove --force marketing/.work/first`
