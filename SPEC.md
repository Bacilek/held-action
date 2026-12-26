# SPEC: taktická hra (XCOM-like + pravidla SRD 5.2.1)

Pracovní název: [OTEVŘENÉ]. Název ani obsah nesmí používat "D&D" ani "XCOM".

Značky: [OTEVŘENÉ] = nerozhodnuto, zeptej se. [ODHAD] = návrh k ověření hraním.

## 1. Cíl
- Komerčně životaschopná, vizuálně kvalitní hra pro PC (myš + klávesnice). Gamepad není cíl.
- Tahová taktika: malý tým, krytí, line of sight, trvalá smrt, kampaň.
- Hlavní háček: **reakce a Ready action** s přehledným ovládáním.
- Autor se chce učit průběžně, ale přednost má kvalitní produkt.

## 2. Pořadí vývoje
1. Jedna kvalitní mise (vertical slice)
2. Co-op
3. Krátká kampaň
4. Další kampaně
PvP není plánované.

## 3. Pravidla
Zdroj pravdy je SRD 5.2.1 v `docs/srd/`. Odchylky jsou jen ty z této sekce a zapisují se do `docs/DEVIATIONS.md`.

- Mřížka: čtverec = 5 ft.
- **Iniciativa** po jednotlivcích (ne tahy po týmech).
- Ekonomika tahu: pohyb, action, bonus action, reaction.
- Krytí: half (+2 AC a Dex save), three-quarters (+5), total. Určuje se z pozice útočníka.
- Základní útok: zbraň (melee, střelná, vrhací) nebo cantrip.
- **Ready:** hráč zvolí spouštěč a odpověď. Hra zvýrazní hlídaná pole, při spuštění přiblíží kameru.
- Reakce (opportunity attack, Shield, Counterspell): volba "ptát se / automaticky / nikdy" pro každou reakci.
- UI vždy před potvrzením ukáže šanci na zásah a rozpis bonusů.
- Dostřely zbraní a spellů jsou zkrácené: dostřel v polích = ft / 10. Může se později zvýšit.

### Smrt
- 0 HP: postava padne a hází death saves. Léčení (např. Healing Word) ji zvedne.
- Domácí pravidlo: každé zvednutí z 0 HP přidá 1 stupeň exhaustion.
- Tři neúspěšné death saves = trvalá smrt.
- Za mrtvou postavu přijde rekrut o level níž (nejméně level 1).

### Odpočinek
- Herní den = 2 až 3 mise. Mezi misemi short rest, na konci dne long rest.

## 4. Postavy
- Classy: Fighter, Rogue, Cleric, Wizard. Subclassy ze SRD: Champion, Thief, Life Domain, Evoker.
- Multiclassing ne (možná budoucí feature).
- **Strop levelu: 10** (spelly do 5. úrovně). [ODHAD] Když nebude stíhat, snížit na 9.
- Vertical slice: pevný level 5, bez levelování.
- Neimplementovat všechny spelly. [ODHAD] 4 až 6 na úroveň spellu a classu, vybrané podle toho, jak se hrají na mapě.
- Kampaň začíná na levelu 1, aby hráč hned nedostal subclassy. Postup na level 2 a 3 je rychlý.
- Postavy jsou předpřipravené (jméno, species, staty, vzhled dané hrou), bez tvorby postavy.
- Species (rozhodnuto 2026-12-26): Human Fighter, Halfling Rogue, Dwarf Cleric, Elf Wizard.
- První sada spellů pro level 5: Fire Bolt, Sacred Flame; Wizard Magic Missile, Shield, Misty Step, Fireball, Counterspell; Cleric Healing Word, Bless, Guiding Bolt, Spirit Guardians. Přidávají se po jednom.
- Weapon Mastery se používá (rozhodnuto 2026-12-26).
- [OTEVŘENÉ] Kontrolní spelly: přidávat po jednom a ověřit balanc.

## 5. Vertical slice (první milník)
- 1 mapa s rohy a zdmi, které přerušují line of sight.
- 4 hrdinové proti 4 až 6 nepřátelům ze SRD.
- Cíl: porazit všechny nepřátele.
- Hotovo, když: mise jde dohrát od začátku do konce, vyhrát i prohrát; testy pravidel prochází; fungují krytí, Ready, opportunity attack, spell sloty, death saves.

## 6. Kampaň (později)
- Struktura jako XCOM: mise, mezi nimi správa týmu a odpočinek.
- Příběh dodá autor. Nevymýšlej ho.
- [OTEVŘENÉ] Počet misí, délka mise (orientačně jako XCOM).

## 7. Co-op (po vertical slice)
- Volitelný, hru jde hrát sólo. Ovládání postav se dělí, např. 2+2.
- Každá postava má `owner_id`.
- Nejdřív lokální co-op na jednom PC (pro hraní na dálku Steam Remote Play Together). Vlastní online režim až při zájmu.

## 8. Tech stack
- **Godot 4.7.x + GDScript se statickými typy.** Novější je 4.8 (prosinec 2026), ale u GUT jsem podporu pro 4.8 nenašel. Na začátku to ověř.
- Testy: **GUT 9.7.1** (pro Godot 4.7).
- Verze: Git, pro binární assety Git LFS.
- Grafika: low-poly 3D, izometrická otočná kamera. Vlastní modely generované skripty v Blenderu (rozhodnuto 2026-12-26), pravidla v `docs/ART.md`. Cizí assety jen výjimečně (CC0) a zapsat do `ASSETS.md` (zdroj, licence).
- Volitelně Godot MCP server (komunitní, před instalací prověřit).

## 9. Architektura (návrh)
- `core/`: pravidla bez závislosti na scénách a grafice. Jde spustit a testovat headless.
- `game/`: scény, animace, kamera, zvuk. Jen zobrazuje stav a posílá příkazy.
- `ui/`: HUD, náhledy zásahu, dotazy na reakce.
- `ai/`: rozhodování nepřátel, používá stejné příkazy jako hráč.
- `data/`: classy, spelly, zbraně, monstra jako Resources, ne natvrdo v kódu.
- `tests/`
- Každá akce je **Command** (kdo, co, kam). Stav se mění jen přes příkazy.
- Náhoda jen přes jeden seedovaný generátor, aby šel boj přehrát.
- Reakce: akce se dá přerušit, vyřešit reakci a pokračovat. Navrhnout od začátku.

## 10. Milníky
1. Projekt, mřížka, pohyb, GUT
2. Iniciativa a ekonomika tahu
3. Útoky, HP, smrt
4. Line of sight a krytí
5. Reakce a Ready
6. Čtyři classy a jejich spelly
7. AI nepřátel
8. Grafika, animace, UI, zvuk
9. Uložení hry, menu, playtest demo
Po 3. milníku musí existovat hratelný souboj, klidně s krychlemi místo postav.
Balanc (melee vs. ranged) ověřovat simulacemi AI vs. AI od 7. milníku a ručním hraním.

## 11. Postup práce s Claude Code (pro autora)
1. Do `docs/srd/` ulož SRD 5.2.1 (dndbeyond.com/srd). Licence CC-BY-4.0 vyžaduje uvedení zdroje.
2. První session: nech se vyptat na [OTEVŘENÉ] body a doplnit SPEC.md.
3. Jedna session = jeden úkol. Mezi úkoly `/clear`.
4. Před větší změnou plan mode (`Shift+Tab` přepíná režimy).
5. Chtěj důkaz: výstup testů, screenshot.
6. Po funkčním kroku commit. Po milníku `/code-review`.
7. Po dvou neúspěšných opravách `/clear` a lepší zadání.
8. `/model`: Opus na architekturu a pravidla, Sonnet na rutinu. `/usage` na spotřebu.
9. Každý milník sám odehraj. Testy nepoznají, jestli je hra zábavná.
