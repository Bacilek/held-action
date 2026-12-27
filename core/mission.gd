class_name Mission
extends RefCounted
## Cíl mise: osvobodit zajatce a dovést živé hrdiny k východu, nebo vyčistit mapu
## (dokud někdo umírá, vyčištěná mapa nestačí).

var team: int = 0
var exit_cells: Array[Vector2i] = []


## Vítězný tým, nebo -1, dokud mise trvá.
func winner(state: BattleState) -> int:
	var captives_left: int = 0
	var standing: int = 0
	var outside: int = 0
	var dying: int = 0
	var enemy_team: int = 1 - team
	for unit: Unit in state.units.values():
		if unit.team != team:
			continue
		if unit.hostage and unit.dead:
			return enemy_team
		if unit.captive:
			captives_left += 1
			continue
		# Stabilizovaného v bezvědomí parta vynese s sebou, umírající musí vydržet.
		if unit.dead or unit.stable:
			continue
		if unit.is_down():
			dying += 1
		if not unit.is_down():
			standing += 1
		if unit.is_down() or not unit.cell in exit_cells:
			outside += 1
	if standing == 0:
		return enemy_team
	if captives_left == 0 and dying == 0 and not state.units.values().any(
			func(unit: Unit) -> bool: return unit.team == enemy_team and not unit.dead):
		return team
	return team if captives_left == 0 and outside == 0 else -1
