# Grafika

Cíl: hezká a hlavně konzistentní. Všechny postavy, monstra a mapy musí vypadat jako z jedné hry.

## Směr
- Low-poly 3D, izometrická otočná kamera.
- Stylizované temnější fantasy: postavy s většími hlavami, tlumená paleta, výrazné světlo.
- Jen zdarma (CC0). Placené verze balíčků se můžou zvážit, až bude projekt vypadat nadějně.
- 3D modely se negenerují.

## Pravidla konzistence
- **Jedna rodina modelů.** Postavy, monstra i prostředí primárně z KayKit (CC0, sdílené animace). Jiný zdroj (např. Quaternius) jen po zkoušce vedle KayKit, že sedí proporce a styl.
- **Sjednocení v enginu.** Jeden společný materiál/shader a jedna paleta pro všechny modely, jedno nastavení světla a post-processingu.
- **Měřítko.** Jednotné vůči poli 5 ft a velikostním kategoriím.
- **Čitelnost.** Classa se pozná podle siluety a zbraně. Tým se značí barvou podstavce pod figurkou, model se nepřebarvuje. Efekty kouzel mají barvu podle typu poškození.

## Obsazení (zatím neověřené na stažených souborech)
| Role | Kandidát |
|---|---|
| Fighter | KayKit Adventurers: Knight |
| Rogue | KayKit Adventurers: Rogue |
| Wizard | KayKit Adventurers: Mage |
| Cleric | protějšek v balíčku nejspíš není; složit z jiného modelu + štít, palcát, barvy |
| Nepřátelé, první mise | KayKit Skeletons |

Nepřátelé se vybírají ze SRD podle toho, pro koho existuje model ve stejném stylu, ne naopak.

## Přijetí assetu
1. Zapsat do `ASSETS.md` (zdroj, licence).
2. Vložit do **lineup scény**: všechny postavy a monstra vedle sebe pod herním světlem.
3. Screenshot autorovi. Asset platí až po jeho schválení.

Lineup scénu udělat brzy, hned po milníku 1, aby se styl neřešil pozdě. Společný shader přijde s ní.

## Reference
Autorovi se líbí vzhled her XCOM, Tactical Breach Wizards a Day of the Shell. Screeny autor dodávat nebude. Konzistence napříč celou hrou je pro autora priorita.

## Zkouška: vlastní modely skriptem (nerozhodnuto)
Autor zvažuje, že by modely generoval Claude v Blenderu místo CC0 balíčků. To by změnilo `SPEC.md` §8 („3D modely negenerovat“), dokud autor nerozhodne, platí zbytek tohoto dokumentu.

- Skript: `tools/blender/lineup_test.py`, výsledek: `docs/art/lineup_test.png`.
- Ověřeno: statické figurky ze společných dílů a jedné palety, prostředí z bloků.
- Ověřeno 2026-12-26: rig, akce idle/walk/attack/death, export do `.glb` a přehrání v Godotu 4.7.2 (`tools/blender/animate_test.py`, `tools/godot_preview/`). Čeká na autorovo hodnocení pohybu.
- Neověřeno: nehumanoidní monstra, kouzlení, zásah, ostatní classy.
- Jak na to: díly mají značku kosti (`parts.bone()`), váhy jsou tuhé (jeden díl = jedna kost), pózy se zadávají v osách modelu.

## Zdroje
- https://kaylousberg.itch.io/kaykit-adventurers
- https://kaylousberg.itch.io/kaykit-skeletons
- https://quaternius.com/packs/ultimatemonsters.html
