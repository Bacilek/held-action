# TODO na další běh

Zapsáno 2026-12-27 po autorově zkoušení. Vyřízené mazat.

## Světlo a vidění
- Fog of war.
- Vidění a jeho dosah.
- Zdroje světla jako věci na mapě: torche, ohně, lampy, lucerny.
- Darkvision u species, které ho mají (pravidla světla a vidění ověřit v `docs/srd/`).

## Chyby
- **Opportunity attack se ukáže pozdě:** zásah je vidět, až když postava dojde na místo. Má přijít ve chvíli, kdy opouští dosah. Pravděpodobná příčina (z kódu, neověřeno ve hře): `MoveCommand` se v režimu Auto vyřeší celý najednou a `battle.gd` přehraje `BattleState.events` až po animaci pohybu. Události potřebují vědět, na kterém poli cesty vznikly. Totéž nejspíš platí pro Ready.
- **Míření zpoza rohu:** čára dělá divnou kličku (krátká čára od figurky k místu vyklonění a teprve od něj k cíli, `_update_aim`). Udělat čitelněji, třeba vyklonit samotnou figurku a vést jednu rovnou čáru. Pravidlo v `LineOfSight` beze změny, pokud autor neřekne jinak.
