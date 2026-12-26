class_name LogEntry
extends RefCounted
## Jeden záznam logu: text a hodnoty, u kterých se dá zobrazit rozpis.

## Prvek je buď String, nebo [String hodnota, String rozpis].
var parts: Array = []


func add(text: String) -> LogEntry:
	parts.append(text)
	return self


func add_value(value: int, breakdown: String) -> LogEntry:
	parts.append([str(value), breakdown])
	return self


func plain() -> String:
	var result: String = ""
	for part: Variant in parts:
		result += part if part is String else part[0]
	return result
