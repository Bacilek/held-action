# Reel 06: před a po (válečky vs. KayKit)

1. `git worktree add --detach marketing/.work/old06 0dfc4e5`, v ní `godot --headless --path <ta složka> --import`.
2. Pro obě verze: `godot --path <verze> --fixed-fps 30 --disable-vsync -s <abs>/marketing/reel_06/record.gd -- <abs>/marketing/reel_06/frames/<old|new>`
3. `ffmpeg -framerate 30 -i frames/<v>/%04d.jpg -c:v libx264 -crf 17 -pix_fmt yuv420p -g 15 assets/<v>.mp4`, hudba jako u reelu 02 (`-ss 45`, 9,5 s), zvuky do `assets/sfx/`.
4. `python build.py`, `check`, `render`.

Verze „new“ potřebuje střely a zásahy (commit po d4de478). Časy akcí jsou v `record.gd` pevné, ať obě poloviny běží stejně.
