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

## Pravidla výroby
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
| ai (Skeletoni hrají sami, Wizard padne) | 04 | Milník 7 |
