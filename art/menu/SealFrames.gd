extends RefCounted
## All silhouettes face left. The coordinates exclude the transparent mip gutters.
const SHEET = preload("res://art/menu/SealPup.png")
enum { REST, BEG, DIZZY, FLOP, LEAP, PADDLE, CATCH_FISH }
const FRAMES := [
	Rect2(16,16,553,515), Rect2(608,16,400,433), Rect2(1040,16,447,416),
	Rect2(1504,96,466,296), Rect2(176,592,448,384),
	Rect2(672,624,490,334), Rect2(1200,576,431,415)
]
