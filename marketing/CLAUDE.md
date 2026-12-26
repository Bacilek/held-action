# marketing/

Instagram reels. Dělá je celé Claude (autor nestříhá).

## Formát (rozhodnutí autora)
- Akční krátký devlog: „takhle to teď vypadá“. Ne představování hry, ne dlouhé povídání.
- Anglicky. Hra, krátké titulky, efekty. Bez obličeje; TTS jen kdyby neznělo roboticky; hudbu přidá autor v Instagramu.
- **Po větším pokroku (mechanika, animace, grafika): přetoč scénu, která už v nějakém reelu byla, a ukaž starou a novou verzi vedle sebe** (v 9:16 nad sebou), stejné rozestavení a kamera.
- Nikdy „D&D“ ani „XCOM“.

## Pravidla výroby
- Scéna je skript (`record.gd`) s pevnými pozicemi, seedem a kamerou, ať jde kdykoliv zopakovat.
- Starou verzi natoč z gitu přes `git worktree` v `marketing/.work/` (postup v `reel_02/README.md`). U každé scény si drž commit, ze kterého je.
- Video, snímky a zvuky se necommitují (`.gitignore`).

## Natočené scény
| Scéna | Reel | Commit verze |
|---|---|---|
| chase (Skeleton kolem Fightera, opportunity attack) | 01, 02 | 87bdb32 (první), 86feef6 (teď) |
| ambush (Ready), cover (zeď a úhel) | 01, 02 | 86feef6 |
| hud (tooltip a combat log) | 02 | 86feef6 |
