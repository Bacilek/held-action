# marketing/

Instagram reels. Dělá je celé Claude (autor nestříhá).

## Formát (rozhodnutí autora)
- Akční krátký devlog: „takhle to teď vypadá“. Ne představování hry, ne dlouhé povídání.
- Anglicky. Hra, krátké titulky, efekty. Bez obličeje; TTS jen kdyby neznělo roboticky; hudba (volná, CC0) je přímo ve videu.
- **Po větším pokroku (mechanika, animace, grafika): přetoč scénu, která už v nějakém reelu byla, a ukaž starou a novou verzi vedle sebe** (v 9:16 nad sebou), stejné rozestavení a kamera.
- Cílem je mobil (Reels i TikTok), 1080×1920. Všechno důležité drž v bezpečné zóně x 60–900, y 220–1470, jinak to zakryjí tlačítka a popisek. Postavy a jmenovky co největší.
- Nikdy „D&D“ ani „XCOM“.

## Kdy vzniká
Po větším pokroku (nové mechaniky, postavy, grafika, implementace, změny) vyrob **návrh reelu sám, bez vyzvání**. Autor ho jen projde a buď smaže, upraví, nebo použije. Nikam ho nezveřejňuj. Na konci úkolu napiš cestu k videu.

## Připomínky autora, které platí pro další reely
- Titulek musí dávat smysl i tomu, kdo hru nezná. Ne „wait.“, ale co se děje.
- Žádné trhání kamery ani otřesy. Ve srovnání stojí kamera (vlastní `Camera3D`, hra svou posouvá).
- Text musí jít přečíst: málo slov, dost dlouho. Víc informací ukazuj po řádcích, ne obrazovku hry s drobným písmem.

- Reel musí mít vysvětlení (co divák vidí a proč ho to má zajímat), dynamiku (střihy po 1–2 s, pohyb v každém záběru) a slyšitelnou hudbu i zvuky. Reel 04 (statická mapa, čtyři krátké nápisy) autor odmítl jako „o ničem“.

## Pravidla výroby
- Hra teď spouští misi. Starší `record.gd` (reely 01–07) počítají se zkušební místností: přidej za cestu výstupu `--test-room`.
- Nahrávací skript volá `RenderingServer.force_draw(false)` místo čekání na `frame_post_draw`: s uspaným displejem se jinak nahrávání zasekne.
- Scéna je skript (`record.gd`) s pevnými pozicemi, seedem a kamerou, ať jde kdykoliv zopakovat.
- Starou verzi natoč z gitu přes `git worktree` v `marketing/.work/` (postup v `reel_02/README.md`). U každé scény si drž commit, ze kterého je.
- Video, snímky a zvuky se necommitují (`.gitignore`).

## Natočené scény
| Scéna | Reel | Commit verze |
|---|---|---|
| chase (Skeleton kolem Fightera, opportunity attack) | 01, 02 | 87bdb32 (první), 86feef6 (teď) |
| ambush (Ready), cover (zeď a úhel) | 01, 02 | 86feef6 |
| wide (přehled mapy, pozadí tabulky) | 01, 02 | 86feef6 |
| fireball (Wizard na 4 Skeletony), guardians (Skeleton vejde do aury), HUD s ikonami | 03 | Milník 6c |
| ai (Skeletoni hrají sami, Wizard padne) | 04 (odmítnut) | Milník 7 |
| srovnání vzhledu A/B (`tools/godot_preview/compare.gd`) | 05 | 2026-12-27 |
| před a po: Fighter vs. 2 Skeletoni a Wight | 06 | 0dfc4e5 (válečky), po d4de478 (KayKit se střelami) |
| před a po: stejná bitka se světlem a mlhou | 07 | 2fad002 (bez tmy), po commitu se světlem |
| příběh mise 1 v osmi záběrech (cela, plížení, červená pole, poplach, boj, osvobození, Fireball, útěk) | 08 | 155b43a |
