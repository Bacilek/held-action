# core/

Pravidla hry bez scén, UI a grafiky. Testy v `tests/`.

- Stav mění jen `BattleState.apply(command)`. Nový příkaz dědí z `Command` v `commands/`.
- `Command.step()` provede jeden krok, mezi kroky se v milníku 5 vloží reakce. `apply` ověřuje jen předem, takže po reakci bude potřeba zbytek cesty ověřit znovu.
- `Grid` zná zdi a těžký terén, obsazenost a spojence řeší `BattleState.enter_cost`.
- Zatím chybí: Incapacitated a velikosti při průchodu postavami, line of sight.
- Náhoda jen přes `BattleState.roll()` / `roll_d20()` (seed v konstruktoru).
- Pohyb a akce nejdřív volají `BattleState.check_actor()`. Začátek tahu a death save řeší `BattleState.advance_turn()`.
- Čísla útoku (dosah, advantage, šance) počítá jen `AttackRules.preview()`, aby UI a `AttackCommand` nemohly ukazovat něco jiného.
- Do logu přes `BattleState.note()`. Hodnoty přidávej `LogEntry.add_value(součet, rozpis)`.
