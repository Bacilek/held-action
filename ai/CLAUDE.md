# ai/

Rozhodování postav řízených počítačem. Závisí jen na `core/` (a `game/test_map.gd` v `AIBattle`).

- `EnemyAI.next_command(state)` vrací po jednom stejné Commandy jako hráč, null = konec tahu. Bez náhody.
- Umí: vstát, vybrat pole, cíl a zbraň podle očekávaného poškození (bonus za zabití a concentration, trest za opportunity attacky a auru), přiblížit se, Dash, Dodge. Padlé ignoruje.
- Neumí: spelly, schopnosti class, Ready, Disengage, ustupovat do krytí po útoku.
- Balanc: `godot --headless --path . -s tools/sim/simulate.gd -- 200` (200 soubojů ≈ 80 s). Hrdinové v simulaci hrají jen útoky.
