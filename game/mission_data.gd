class_name MissionData
extends Resource
## Data jedné mise (data/missions/*.tres).
## Mapa: . volné, # zeď, o nízká překážka, ~ těžký terén, X východ,
## F Fighter, R Rogue, C zajatý Cleric, Z zajatý Wizard, E Skeleton, W Wight.

@export var title: String
@export var briefing: String
@export var rows: PackedStringArray
## Místnosti: nepřátelé ve stejném obdélníku se zalarmují naráz.
@export var rooms: Array[Rect2i] = []
## Zdroje světla jako Vector3i(x, y, druh): 0 louče, 1 ohniště, 2 lucerna.
@export var lights: Array[Vector3i] = []
## Kolo, do kterého je potřeba zajatce osvobodit.
@export var cleric_deadline: int = 0
@export var wizard_deadline: int = 0
## S kolika HP zajatci začínají (podíl maxima).
@export var captive_health: float = 0.5
