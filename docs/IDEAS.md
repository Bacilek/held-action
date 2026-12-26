# Nápady na později

## Rozbitelný a využitelný terén (autor, 2026-12-26)
Zatím neimplementovat, ale myslet na to v návrhu.
- S drženým Ctrl zaútočit na libovolné pole v dosahu zbraně (jako v BG3), nejen na nepřítele.
- Poškozením krytí zmenšit (total -> three-quarters -> half -> nic).
- Výbuchy, zhroucení terénu a jiné využití prostředí.
- Podklad v SRD: „Breaking Objects“ v `docs/srd/08-rules-glossary.txt` (AC a HP objektů).
- Dopad na kód: zdi v `Grid` budou objekty s HP a stupněm krytí, `AttackCommand` bude cílit na pole.

## Přeskakování překážek (autor, 2026-12-26)
Nízké překážky jsou pro všechny neprůchozí, některé postavy je později budou umět překonat.
