# Reel 03: spelly a ikony (návrh)

Z kořene repa (`<abs>` = absolutní cesta k repu):

1. `godot --path . --fixed-fps 30 -s <abs>/marketing/reel_03/record.gd -- <abs>/marketing/reel_03/frames`
2. `godot --path . -s <abs>/marketing/reel_03/record_hud.gd -- <abs>/marketing/reel_03/assets/hud_new.png`
3. Starý HUD: `git worktree add --detach marketing/.work/old 86feef6`, `--import`, stejný `record_hud.gd` s `--path marketing/.work/old` do `assets/hud_old.png`.
4. V této složce: ffmpeg snímků na `assets/{fireball,guardians}.mp4` (jako u reelu 01), výřezy `old_bar.png` (`crop=280:34:214:634,scale=768:-1`) a `new_bar.png` (`crop=300:90:507:577,scale=768:-1`), hudba `-ss 45 -t 11.5` jako u reelu 02.
5. `python build.py`, `check`, `render`, hlasitost jako u reelu 02.

Do hry není nic přikresleno: jen pád figurek a záblesk ve střihu. Efekty kouzel hra zatím nemá, takže tenhle záběr se hodí jako „před“, až přibudou.
