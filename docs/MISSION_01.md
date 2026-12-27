# Mise 1: záchrana (plán)

Zadání od autora (2026-12-27): první skutečná mise je záchrana. Začíná se s 1–2 hrdiny, ostatní se teprve zachraňují. Zbytek je návrh Claude [ODHAD], ladí se hraním.

## Příběh a cíl
Fighter a Rogue sestupují do kobek pro zajaté Cleric a Wizarda. Cíl: osvobodit oba a dovést všechny k východu.

- **Výhra:** oba zajatci osvobození a všichni žijící hrdinové stojí ve východu (na nohou).
- **Prohra:** všichni hrdinové leží, nebo zajatec zemře.
- **Tlak:** zajatce je potřeba osvobodit do určitého kola, jinak ho popraví (rituál). Limit zvlášť pro každého, vidět v HUD.
- Pobití všech nepřátel k výhře netřeba a nestačí.

## Zajatci
Stojí na místě (cela), nehrají, nepřátelé na ně neútočí. Hrdina vedle zajatce ho osvobodí akcí (Utilize, ověřit v `docs/srd/`). Osvobozený hraje od svého místa v iniciativě, hned s výbavou (zjednodušení do `docs/DEVIATIONS.md`), se sníženými HP.

## Nepřátelé a tma
- Ze začátku o hrdinech **nevědí** (stojí na stráži). Poplach: uvidí hrdinu (světlo a darkvision), dostanou zásah, nebo to samé potká někoho z jejich skupiny (místnosti).
- Nezalarmovaný ve svém tahu nic nedělá (hlídky s trasou až později).
- Alarm je pravidlo (`core/`), rozhodování zůstává v `ai/`.
- Obsazení odhadem: skupiny 1–2 Skeletonů na chodbách, Wight u poslední cely. Doladit simulací: cíl je výhra rozumně hrajícího hráče v 60–75 %.

## Mapa
Zhruba 22×16: vstupní místnost (start i východ), chodba se stráží, strážnice s ohništěm, dvě cely na opačných stranách, temná místa bez světla, nízké překážky a těžký terén, aspoň dvě cesty. Data v `data/missions/`, ne natvrdo v kódu scény. Testovací místnost zůstane na `-- --test-room`.

## Co musí přibýt v UI
Cíl mise a zbývající kola, značky východu a cel, tlačítko Free, obrazovka konce s Restart, kamera za hrdinou na tahu a posun mapy (WASD nebo šipky), zvýraznění zpozorovaných hrdinů (kdo o mně ví).

## Etapy
1. `core/`: cíle mise, zajatci, poplach, výhra a prohra. Testy.
2. Mapa a data mise, AI (nezalarmovaní stojí), simulace s hrdiny, kteří jdou po cíli.
3. UI a kamera, snímky.
4. Nezávislá kontrola (pravidla, hratelnost, chyby), opravy, znovu.

## Stav (2026-12-27)
Etapy 1–3 hotové: `core/mission.gd`, `FreeCommand`, poplach v `BattleState`, `data/missions/mission_01.tres`, `game/mission_loader.gd`, `ai/hero_ai.gd`, UI v `ui/hud.gd` a `game/battle.gd`.
Po nezávislé kontrole: strážci si všimnou jen do 6 polí, červená pole ukazují, odkud by hrdinu viděli; vstup prodloužen o chodbu, 8 Skeletonů a Wight; zadání na začátku, značky a šipky k zajatcům, `Tab` vrací kameru, dvakrát `R` restartuje; zajatec na 0 HP hází death saves; mise se vyhraje i vyčištěním mapy po osvobození.
Simulace 120 misí (`HeroAI`): výhra 72 %, v průměru osvobození 1,68 zajatce.

Etapa 4 (2026-12-27): dvě kola nezávislé kontroly, nálezy opraveny. Výsledná mapa má 8 Skeletonů a Wighta, nezalarmovaní si všimnou do 6 polí. Simulace 120 misí: výhra 68 %. Neodehráno autorem.
