# Grafika

Cíl: hezká a hlavně konzistentní. Všechny postavy, monstra a mapy musí vypadat jako z jedné hry.

## Směr
- Low-poly 3D, izometrická otočná kamera.
- Stylizované temnější fantasy: postavy s většími hlavami, tlumená paleta, výrazné světlo.
- **Vlastní modely generované Python skripty v Blenderu** (autor rozhodl 2026-12-26, koncept mu přijde nešpatný). Vzhled se bude ladit průběžně.
- Autorovi se líbí vzhled her XCOM, Tactical Breach Wizards a Day of the Shell. Screeny dodávat nebude.

## Pravidla konzistence
Konzistence napříč celou hrou je pro autora priorita.
- **Jeden zdroj.** Všechny postavy, monstra i prostředí ze skriptů v `tools/blender/`, se sdílenými díly, proporcemi a paletou (`PALETTE` v `lineup_test.py`). Žádné ruční úpravy `.blend`, co nejde zopakovat skriptem.
- **Jedna kostra** a sdílené animace pro všechny humanoidy.
- **Sjednocení v enginu.** Jedno nastavení světla a post-processingu.
- **Měřítko.** Jednotné vůči poli 5 ft a velikostním kategoriím.
- **Čitelnost.** Classa se pozná podle siluety a zbraně. Tým se značí barvou podstavce pod figurkou, model se nepřebarvuje. Efekty kouzel mají barvu podle typu poškození.
- **Cizí assety** jen výjimečně (CC0), po zkoušce vedle vlastních, se zápisem do `ASSETS.md`.

## Přijetí modelu
1. Vložit do **lineup scény**: všechny postavy a monstra vedle sebe pod herním světlem.
2. Screenshot autorovi. Model platí až po jeho schválení.

## Současný stav
- Pohyb má mít nápřah, prudkost a následek: nic nehraje konstantní rychlostí na místě. Časy doteku animací jsou v `UnitView` (SLICE, CHOP…), změřené z pohybu ruky; nový útok = změřit a přidat.
- **Ve hře jsou modely KayKit** (autor schválil 2026-12-27), `assets/kaykit/`, zobrazení `game/unit_view.gd` a `game/map_view.gd`. Nová postava = řádek v `UnitView.LOOKS`; Wight a Cleric vznikají přes `tools/blender/kitbash.py`.
- Autor počítá s tím, že budou i jiné druhy tvorů (slime, wolf, ogre…). Plán:
  - ogre a jiní velcí humanoidi: kitbash a zvětšení. Velikost Large (2×2 pole) zatím neumí `core/`.
  - slime a podobní: vlastní model, animace jen deformací (natahování, splácnutí).
  - wolf a jiná zvířata: zkusit CC0 modely od Quaternius (mají vlastní kostru a animace), jejich styl nejdřív porovnat vedle KayKit. Zatím neověřeno.
- Zkouška skládání nových postav z KayKit (2026-12-27): `tools/blender/kitbash.py` (Wight, Goblin, trpasličí Cleric), scéna `tools/godot_preview/kit.gd`, obrázek `docs/art/kitbash_test.png`. Funguje: textury jsou mřížka přechodů (přebarvení podle odstínu), doplňky se věší na kosti, animace zůstávají.
  - Humanoidi a nemrtví: z dílů KayKit. Terén: KayKit Dungeon Remastered a Halloween Bits (CC0), materiály ztlumit (`albedo_color`).
  - Nehumanoidní monstra (vlk, pavouk, drak, sliz) v packách ani v kostře nejsou: vlastní model i animace, nebo je nevybírat.
- Srovnání vlastních modelů s packy KayKit (2026-12-27): `tools/godot_preview/compare.gd`, obrázek `docs/art/compare_own_vs_kaykit.png`. **Autor ještě nevybral.**
  Spuštění: `blender -b --factory-startup -P tools/blender/export_lineup.py -- <abs>/tools/godot_preview/own`, `fighter.glb` zkopírovat jako `own/fighter_anim.glb`, do `kaykit/` postavy a zbraně z packů, potom `godot --path tools/godot_preview --fixed-fps 30 -s res://compare.gd -- <složka>`.
  Packy jsou mimo repo v `Desktop/held-action-assets/`.
- Zkouška vzhledu: `tools/blender/lineup_test.py`, výsledek `docs/art/lineup_test.png`.
- Zkouška animace: `tools/blender/animate_test.py` (Fighter, idle/walk/attack/death), prohlížeč v `tools/godot_preview/`.
- Díly mají značku kosti (`bone()`), váhy jsou tuhé (jeden díl = jedna kost), pózy se zadávají v osách modelu.

Známé slabiny: smrt padá jako prkno, v Godotu je obraz plošší a světlejší než v Blenderu, obličeje bez výrazu. Neověřeno: nehumanoidní monstra, animace kouzlení a zásahu.
