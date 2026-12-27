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
4. Po větším pokroku vyrob bez vyzvání návrh reelu (`marketing/CLAUDE.md`).

## Závazné
- Když si nejsi jistý, co autor chce, zeptej se. Ptej se klidně často.
- Herní pravidla ověřuj v `docs/srd/`, nepiš je z paměti. Když tam něco není, řekni to.
- Nepoužívej obsah mimo SRD 5.2.1.
- Body označené [OTEVŘENÉ] nerozhoduj, zeptej se.
- `core/` nesmí záviset na scénách, UI ani grafice.
- Stav hry se mění jen přes Commandy. Náhoda jen přes seedovaný generátor.
- GDScript se statickými typy. Identifikátory anglicky.
- Všechny texty ve hře (GUI, tooltipy, log, chybové hlášky) jsou anglicky. Česky se mluví jen s autorem (komentáře v kódu a dokumentace zůstávají česky).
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
- Milník 2: iniciativa (seedovaná, skeletoni hází společně), tahy a kola, action/bonus action/reaction, Dash, HUD v `ui/hud.gd`, tooltip terénu po najetí. Autor ho vyzkoušel (2026-12-26). Nepřátele zatím ovládá hráč (AI je milník 7).
- Milník 3: útoky, HP, death saves, smrt, Dodge, Prone a vstávání, výhra a prohra, log, náhled zásahu v tooltipu. Data postav a nestvůr v `data/*.tres` (`UnitStats`, `AttackData`). Autor ho zkouší.
- Po připomínkách: zdi pod myší zprůhlední a klik jde skrz, otáčení tažením kolečka, kurzor pole, panel Combat log vpravo se součty a rozpisem po najetí (`core/log_entry.gd`). 
- Milník 4: line of sight a krytí (`core/line_of_sight.gd`), čára míření, postupné zprůhlednění zdí, barevné tečky dostřelu (zelená normal, oranžová long range), Javelin pro Fightera (aby šel long range na malé mapě vidět; munice se nepočítá). Autor ho zkouší.
- Milník 5: opportunity attack, Disengage, Ready (útok, hlídaná oblast 3×3, fialová pole), režim reakcí ask/auto/never (nepřátelé default auto), dotaz s najetím kamery, varování v tooltipu před pohybem. Nízké překážky `o` na testovací mapě, dostřel = ft / 10. Autor ho zatím neodehrál.
- `/code-review` milníku 5: všech 6 nálezů opraveno, 65 testů prochází. Potom `/code-review core game ui` celého kódu: 6 drobností, opraveno. 66 testů prochází.

- Milník 6a (2026-12-26): class features level 5 (Fighter: Second Wind, Action Surge, Extra Attack, Champion crit 19, Defense; Rogue: Sneak Attack, Cunning Action, Steady Aim, Cunning Strike Trip/Withdraw, Uncanny Dodge), Weapon Mastery (Sap, Slow, Vex, Push; Fighter dostal Warhammer), species v datech (Halfling Luck, Dwarven Toughness). 84 testů prochází. Autor neodehrál. Zjednodušení v `docs/DEVIATIONS.md`.

- UI po připomínkách (2026-12-26): ikony v `ui/icons/*.svg` (vlastní, jméno = id akce nebo útoku), panely Attacks / Class / General / Turn s pevným počtem míst, tooltipy na tlačítkách, % na zásah trvale nad nepřáteli. Autor: reakce a opportunity attacky mechanicky fungují dobře, graficky slabé (milník 8).

- Milník 6b a první spelly (2026-12-26): sloty 4/3/2, jeden slot za tah, Dex save, plocha, teleport, exhaustion. Sacred Flame, Guiding Bolt, Healing Word (Cleric), Magic Missile, Misty Step, Fireball (Wizard). 98 testů. Autor neodehrál.
- Milník 6c (2026-12-26): Bless, Spirit Guardians (concentration), Shield (reakce). Milník 6 je hotový kromě Counterspellu. 108 testů. Autor neodehrál.
- Rozhodnutí autora: čára míření i výpočet line of sight vedou ze středu útočníka (vyklánění později povoleno, viz Rozhodnuto). Sousedům roh zdi nekryje.

- Milník 7 (2026-12-27): AI nepřátel (`ai/`, viz `ai/CLAUDE.md`), v tazích nepřátel hráč nic neovládá. `-- --manual` nechá nepřátele hráči. 116 testů. Autor neodehrál.
- Simulace 200 soubojů: hrdinové vyhrají 100 %, v průměru za 2,6 kola bez ztrát. Souboj 4 heroes level 5 proti 4 Skeletonům je příliš lehký: otevřená otázka, jaké nepřátele a kolik.

- Testovací mise: navíc 2 Wightové (`data/wight.tres`, resistance, druhé poškození útoku). Simulace: hrdinové vyhrají 80 % (bez spellů), ~9 kol. AI po útoku zůstává stát. 118 testů. Autor neodehrál.

**Marketing**
- Instagram reels z vývoje dělá Claude, formát a pravidla v `marketing/CLAUDE.md` (akční devlog pokroku, srovnání staré a nové verze).
- Reel 02 (pokrok, 17,6 s, s hudbou): `marketing/reel_02/`, po první vlně připomínek přepracován, čeká na posouzení.
- U reelů: anglicky, jen hra, titulky a efekty, bez obličeje; TTS jen kdyby neznělo roboticky; hudba CC0 přímo ve videu. Název „Held Action“. Nikdy „D&D“ ani „XCOM“.
- Reel 01 (teaser, 12,8 s): `marketing/reel_01/` (postup v jeho `README.md`), video v `renders/` je jen lokální. Čeká na autorovo posouzení.

- Reel 03 (návrh, 11,5 s): `marketing/reel_03/`, spelly a ikony, čeká na posouzení.

- Reel 04 (návrh, 6,6 s): `marketing/reel_04/`, AI nepřátel a Wight, komponovaný pro mobil, čeká na posouzení.

- Reel 05 (návrh, 15 s): `marketing/reel_05/`, vlastní modely vs. KayKit („A or B?“), čeká na posouzení. Reel 04 autor odmítl (chybělo vysvětlení a dynamika).
- Vyklánění zpoza rohu (`LineOfSight.lean_cells`), 120 testů. Autor neodehrál.

- KayKit schválen a zapojen do hry (2026-12-27): animované postavy, dungeon dlaždice. Další druhy tvorů (slime, wolf, ogre) budou, plán v `docs/ART.md`. Autor neodehrál.

- Reel 08 (návrh, 14 s): `marketing/reel_08/`, příběh mise 1 na celou obrazovku, čeká na posouzení.

- Reel 07 (návrh, 9,5 s): `marketing/reel_07/`, stejná bitka bez a se světlem a mlhou, čeká na posouzení.

- Reel 06 (návrh, 9,5 s): `marketing/reel_06/`, stejná bitka před a po zapojení KayKit, čeká na posouzení. Je novější než reel 05 (ten už jako otázka „A or B“ tolik nedává smysl).

- Střely, záblesky a plovoucí čísla (`game/effects.gd`). Cíl reaguje a padá až při dopadu: pravidla hlásí `BattleState.events`, figurka drží starý stav (`UnitView.hold`). Autor neodehrál.

- Animace po připomínce („roboticky“): nápřah ≤0,34 s a prudký sek se zamrznutím, výpad, střídání útoků, finisher, odhození, záblesk, jiskry, běh, nabíjení kouzel, stopa za střelou (`game/unit_view.gd`, `game/effects.gd`). Mrtví zůstávají ležet bez textů a podstavce, chodí se po nich. 121 testů. Autor neposoudil.

- Světlo a vidění (2026-12-27): `core/vision.gd`, zdroje světla na testovací mapě (louče, ohniště, lucerna), darkvision, unseen attacker/target, spelly „that you can see“, fog of war pro hrdiny (`game/fog_view.gd`, `-- --nofog` ji vypne). AI útočí jen na viděné. Opportunity attack se přehrává před opuštěním pole. Zpoza rohu se vyklání figurka, čára je rovná. 128 testů. Autor neodehrál.
- Simulace po přidání tmy (30 soubojů, bez spellů): hrdinové vyhrají 67 % (dřív 80 %).

- Mise 1 (záchrana, 2026-12-27): plán a stav v `docs/MISSION_01.md`. Hra spouští misi, `-- --test-room` starou místnost. Fighter a Rogue osvobozují Cleric (do kola 14) a Wizarda (do kola 10) a vedou všechny k východu. 8 Skeletonů a Wight, nezalarmovaní (všimnou si do 6 polí). Kamera jde za postavou, WASD posouvá, Tab vrací, R R restart. Po nezávislé kontrole opraveno 8 nálezů. Simulace 72 %. Autor neodehrál.

- Mise 1 „The Cells Below“ (2026-12-27, `docs/MISSION_01.md`): záchrana, Fighter a Rogue osvobozují Wizarda (do kola 10) a Cleric (do kola 14), nepřátelé nevědí o hrdinech, dokud je nezpozorují. Spouští se jako výchozí, testovací místnost `-- --test-room`. 144 testů, simulace 68 %. Autor neodehrál. Autor schválil agentní cyklus implementace a kontroly.

**Rozhodnuto**
- Animace mají být dynamické, ne „robotické a generické“ (2026-12-27). Kamera se netřese.
- Zpoza konce zdi se dá střílet vykloněním (2026-12-27, mění dřívější „žádné vyklánění“). Kdo se vyklání, může být zasažen (three-quarters cover).
- Autor povolil stahovat z netu, co je potřeba (assety vždy zapsat do `ASSETS.md`, ověřit licenci).
- Dostřely (i spellů) v polích = ft / 10, později se možná zvýší. Dosah nablízko a pohyb beze změny.
- Nízké překážky jsou neprůchozí; některé postavy je budou umět překonat (později).
- Ready hlídá vybranou oblast 3×3.
- Hra je celá anglicky.
- Remízy v iniciativě rozhoduje náhoda (seedovaná).
- Log ukazuje součty, rozpis hodů až po najetí.
- Cover jako v SRD (half, three-quarters, total) v milníku 4; tooltip po najetí ho bude ukazovat, stejně jako terén.
- `my_input/` je jen lokální (v `.gitignore`), píše do ní jen autor.
- Commity jdou pod e-mailem z globálního git configu.
- Grafika: stylizovaný temnější low-poly, vlastní modely z Blenderu, jen zdarma. Placené věci se můžou zvážit, až bude projekt vypadat nadějně. Detaily v `docs/ART.md`.

**Grafika**
- 2026-12-27: autor chce grafiku a animace co nejhezčí a konzistentní. Lineup render v Blenderu na jeho PC trvá 67 s (680M, 13 GB RAM). Čeká se na volbu: vlastní modely, CC0 packy, nebo zkouška obojího vedle sebe.
- Vlastní modely z Blenderu (rozhodnuto). Zkušební Godot projekt `tools/godot_preview/` není hra. Další práce na vzhledu až po hratelném základu.

**Prostředí**
- Blender 5.3.1 (přenosný): `C:\Users\Doupo\Desktop\blender-5.3.1\blender-5.3.1-windows-x64\blender.exe`
- Godot 4.7.2 (standard): `C:\Users\Doupo\Desktop\Godot_v4.7.2-stable_win64\Godot_v4.7.2-stable_win64_console.exe`. Není v `PATH`, v příkazech níže nahraď `godot` touhle cestou. Autor má i 4.6.3 mono, tu pro projekt nepoužívej.
- Na 4.8 se zatím nepřechází: GUT (nejnovější 9.7.1) je pro 4.7.
- Godot MCP se zatím nepoužívá, stačí příkazová řádka.

**Chybí**
- Staty hrdinů v `data/` jsou dočasné, dokud nebudou předpřipravené postavy. Chybí např. Channel Divinity, Arcane Recovery a volba vyššího slotu.
- Ready s jinými spouštěči a odpověďmi (pohyb, spell). Mapa je jen testovací místnost.
- Způsob určení krytí a zjednodušení jsou v `docs/DEVIATIONS.md`, nápady na později (rozbitelný terén) v `docs/IDEAS.md`.

**Otevřené body** (SPEC): název hry, kontrolní spelly (Web, Hold Person, až po bojovém základu), počet a délka misí.

**Další kroky**
0. Autor odehraje misi 1 a posoudí obtížnost, čitelnost tmy a ovládání; potom zvuk ve hře.
1. Autor odehraje hru s novou grafikou a milníky 5–7, posoudí reel 06.
2. Nepřátelský kouzelník ve skutečných misích (kvůli Counterspellu). Mise: viz `docs/IDEAS.md`.
3. Milník 8 pokračuje: efekty kouzel a projektily, zvuk ve hře, ladění zdí a světla, UI (stavový text se překrývá s jmenovkami).
