# core/

Pravidla hry bez scén, UI a grafiky. Testy v `tests/`.

- Stav mění jen `BattleState.apply(command)`. Nový příkaz dědí z `Command` v `commands/`.
- `Command.step()` provede jeden krok. Reakce se řadí přes `BattleState.queue_*` a `apply` je vyřeší mezi kroky; v režimu Ask zůstane příkaz rozpracovaný do `ResolveReactionCommand`. Příkaz musí po reakci sám zkontrolovat, že postava ještě stojí.
- `Grid` zná zdi, nízké překážky a těžký terén, obsazenost a spojence řeší `BattleState.enter_cost`.
- Class features jsou názvy v `UnitStats.features` (`Unit.has()`), čísla (počet útoků, crit, Sneak Attack, DC) jsou pole ve `.tres`. Hody postav přes `BattleState.d20_for()` (Halfling Luck).
- Uncanny Dodge je reakce, která drží zásah: poškození se uplatní až po odpovědi (`_decline` = plné).
- Spelly jsou `SpellData` v `data/spells/`. Cíle a sloty kontroluje `SpellRules` (ptá se UI i `CastSpellCommand`), spell útoky jdou přes `AttackCommand.resolve`, saves přes `BattleState.dex_save()`. Zvednutí z 0 HP přidá exhaustion.
- Zatím chybí: concentration, Incapacitated a velikosti při průchodu postavami.
- Náhoda jen přes `BattleState.roll()` / `roll_d20()` (seed v konstruktoru).
- Pohyb a akce nejdřív volají `BattleState.check_actor()`. Začátek tahu a death save řeší `BattleState.advance_turn()`.
- Čísla útoku (dosah, advantage, šance) počítá jen `AttackRules.preview()`, aby UI a `AttackCommand` nemohly ukazovat něco jiného.
- `BattleState.events` jsou jen pro animace (útok, kouzlo); zobrazení je čte a maže, pravidla je nepoužívají.
- Vidění řeší jen `Vision` (světlo, darkvision, paměť line of sight v `Grid`). Událost útoku nese pole cíle a stav po zásahu, aby šla přehrát uprostřed pohybu.
- Mise (`Mission` v `BattleState.mission`) přebírá `winner()`. Zajatci (`Unit.captive`) nehrají, nedávají vidění a nejdou napadnout. Nezalarmovaní (`aware = false`) nic nedělají; budí je `update_alerts()` po každém kroku a `damage()`.
- Do logu přes `BattleState.note()`. Hodnoty přidávej `LogEntry.add_value(součet, rozpis)`.
