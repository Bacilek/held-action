# Pravidla projektu

Tahová taktická hra v Godotu s pravidly SRD 5.2.1. Zadání je v `SPEC.md`, přečti relevantní část před prací. Repo: https://github.com/Bacilek/held-action (veřejné, větev `main`).

## Začátek každé session
Autor mezi prompty dává `/clear`, takže nic z minulé konverzace nevíš.
1. Přečti sekci **Stav** níže.
2. Projdi `my_input/`: autorovy recenze, poznatky, screeny a zprávy. Zajímá tě, co je nové od posledního záznamu ve Stavu. Do složky nezapisuj.
3. Teprve potom pracuj.

## Konec každého úkolu
1. Aktualizuj sekci **Stav**: co je hotové, co se rozhodlo a proč, co je další krok.
2. Nové trvalé pravidlo nebo kontext zapiš sem, do `docs/` nebo do `CLAUDE.md` v příslušné podsložce. `CLAUDE.md` můžeš kdykoliv zakládat a přepisovat.
3. Commit a push.

## Závazné
- Když si nejsi jistý, co autor chce, zeptej se. Ptej se klidně často.
- Herní pravidla ověřuj v `docs/srd/`, nepiš je z paměti. Když tam něco není, řekni to.
- Nepoužívej obsah mimo SRD 5.2.1.
- Body označené [OTEVŘENÉ] nerozhoduj, zeptej se.
- `core/` nesmí záviset na scénách, UI ani grafice.
- Stav hry se mění jen přes Commandy. Náhoda jen přes seedovaný generátor.
- GDScript se statickými typy. Identifikátory anglicky.
- Nevymýšlej Godot API. Když si nejsi jistý, ověř v dokumentaci pro použitou verzi.
- Neimplementuj nic mimo aktuální úkol.
- Grafika se řídí `docs/ART.md`. Každý cizí asset zapiš do `ASSETS.md`.
- Repo je veřejné. Nic z `my_input/` do něj nekopíruj doslova ani jako soubor, jen vlastní shrnutí.

## Kontrola
- Po přidání nové `class_name` spusť nejdřív `godot --headless --path . --import`.
- Snímek scény: `godot --path . -- --capture <soubor.png>` (bez `--headless`).
- Ke každému pravidlu napiš test (GUT).
- Spuštění testů: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`
- "Hotovo" hlas až s výstupem testů. U vizuálních změn přidej screenshot nebo popiš, co má autor zkontrolovat.

## Komunikace
- Česky, stručně. Před větší změnou napiš, co a proč.
- Autor se učí: u nových konceptů Godotu přidej krátké vysvětlení.

## Stav
Poslední aktualizace: 2026-12-26.

**Hotovo**
- Založené repo a dokumentace (`README.md`, `docs/ART.md`, `ASSETS.md`). SRD 5.2.1 jako text v `docs/srd/` (rozcestník v `README.md`). 
- Milník 1: projekt, mřížka, pohyb, GUT 9.7.1 v `addons/`.  `core/` pravidla, `game/battle.tscn` hratelná scéna s dočasnými figurkami, mapa natvrdo v `game/test_map.gd` (do `data/` přijde později). Autor ji odehrál (2026-12-26): pohyb funguje. Nepoznal, že hnědožlutá plocha je těžký terén.
- Milník 2: iniciativa (seedovaná, skeletoni hází společně), tahy a kola, action/bonus action/reaction, Dash, HUD v `ui/hud.gd`, tooltip terénu po najetí. 25 testů prochází. Autor ho zatím neodehrál. Nepřátele zatím ovládá hráč (AI je milník 7).

**Rozhodnuto**
- Cover jako v SRD (half, three-quarters, total) v milníku 4; tooltip po najetí ho bude ukazovat, stejně jako terén.
- `my_input/` je jen lokální (v `.gitignore`), píše do ní jen autor.
- Commity jdou pod e-mailem z globálního git configu.
- Grafika: stylizovaný temnější low-poly, vlastní modely z Blenderu, jen zdarma. Placené věci se můžou zvážit, až bude projekt vypadat nadějně. Detaily v `docs/ART.md`.

**Grafika**
- Vlastní modely z Blenderu (rozhodnuto). Zkušební Godot projekt `tools/godot_preview/` není hra. Další práce na vzhledu až po hratelném základu.

**Prostředí**
- Blender 5.3.1 (přenosný): `C:\Users\Doupo\Desktop\blender-5.3.1\blender-5.3.1-windows-x64\blender.exe`
- Godot 4.7.2 (standard): `C:\Users\Doupo\Desktop\Godot_v4.7.2-stable_win64\Godot_v4.7.2-stable_win64_console.exe`. Není v `PATH`, v příkazech níže nahraď `godot` touhle cestou. Autor má i 4.6.3 mono, tu pro projekt nepoužívej.
- Na 4.8 se zatím nepřechází: GUT (nejnovější 9.7.1) je pro 4.7.
- Godot MCP se zatím nepoužívá, stačí příkazová řádka.

**Chybí**
- Dodge a Disengage (přijdou s útoky a reakcemi).
- Volba pořadí hráčem při remíze iniciativy (viz `docs/DEVIATIONS.md`).
- Bonusy iniciativy hrdinů v `game/test_map.gd` jsou vymyšlené, dokud nebudou předpřipravené postavy.

**Otevřené body** (SPEC): název hry, species předpřipravených postav, kontrolní spelly, počet a délka misí.

**Další kroky**
1. Autor odehraje milník 2 a pošle připomínky.
2. Milník 3: útoky, HP, smrt (přidá Dodge; po něm má být hratelný souboj).
3. Lineup scéna s modely (`docs/ART.md`) po hratelném základu.
