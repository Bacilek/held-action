# core/

Pravidla hry bez scén, UI a grafiky. Testy v `tests/`.

- Stav mění jen `BattleState.apply(command)`. Nový příkaz dědí z `Command` v `commands/`.
- `Command.step()` provede jeden krok, mezi kroky se v milníku 5 vloží reakce. `apply` ověřuje jen předem, takže po reakci bude potřeba zbytek cesty ověřit znovu.
- `Grid` zná zdi a těžký terén, obsazenost a spojence řeší `BattleState.enter_cost`.
- Zatím chybí: Incapacitated a velikosti při průchodu postavami. 
- Náhoda jen přes `BattleState.roll_d20()` (seed v konstruktoru).
- Pohyb a akce smí jen `current_unit()`. Začátek tahu řeší `Unit.start_turn()`.
