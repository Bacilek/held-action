# Held Action

Tahová taktická hra pro PC: malý tým, krytí, line of sight, trvalá smrt a kampaň, na pravidlech SRD 5.2.1. Hlavní nápad jsou **reakce a Ready action** s přehledným ovládáním.

*Held Action* je pracovní název repozitáře, název hry ještě není rozhodnutý.

## Stav
Milník 1: pohyb po mřížce se zdmi a těžkým terénem, zatím s dočasnými figurkami.

Spuštění: otevři `project.godot` v Godotu 4.7 a dej F5. Ovládání: levé tlačítko výběr a pohyb, pravé zrušit, Q/E otočit kameru, kolečko zoom, mezerník obnoví pohyb.

## Plán
Nejdřív jedna kvalitní mise (4 hrdinové proti 4 až 6 nepřátelům), potom co-op, krátká kampaň a další kampaně.

1. Projekt, mřížka, pohyb, testy
2. Iniciativa a ekonomika tahu
3. Útoky, HP, smrt
4. Line of sight a krytí
5. Reakce a Ready
6. Čtyři classy a jejich spelly
7. AI nepřátel
8. Grafika, animace, UI, zvuk
9. Uložení hry, menu, playtest demo

## Technologie
- Godot 4.x, GDScript se statickými typy
- GUT pro testy
- Low-poly 3D, vlastní modely generované v Blenderu

## Struktura
| Cesta | Obsah |
|---|---|
| `SPEC.md` | zadání hry |
| `CLAUDE.md` | pravidla pro vývoj s Claude Code a aktuální stav |
| `core/`, `game/`, `tests/` | pravidla, scény, testy |
| `docs/srd/` | SRD 5.2.1 jako text |
| `docs/ART.md` | pravidla grafiky |
| `ASSETS.md` | seznam cizích assetů a licencí |
| `tools/` | skripty pro modely a zkušební prohlížeč |
| `my_input/` | autorovy podklady (obsah se necommituje) |

## Licence a zdroje
Hra bude vycházet ze System Reference Document 5.2.1 („SRD 5.2.1“) od Wizards of the Coast LLC, dostupného na https://www.dndbeyond.com/srd. SRD 5.2.1 je licencováno pod [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/legalcode).

Pro vlastní kód a obsah projektu zatím není zvolená žádná licence.
