class_name Command
extends RefCounted
## Jedna akce. Běží po krocích, aby ji mohly přerušit reakce (milník 5).


## Prázdný řetězec = příkaz lze provést.
func validate(_state: BattleState) -> String:
	return ""


## Provede další krok a vrátí true, když je hotovo.
func step(_state: BattleState) -> bool:
	return true
