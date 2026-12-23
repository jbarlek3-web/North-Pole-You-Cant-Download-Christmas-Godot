class_name G
## Shared references.
static var world: World
static var land: Terrain
static var day: Day
static var cam: Camera3D
static var dog: Dog
static var pal: Companion
static var ui: Hud
static var sfx: Sfx
static var train: Train
static var sleigh: Sleigh
static var npcs: Array[Npc] = []
static var deer: Array[Reindeer] = []
static var right := Vector3.RIGHT


static func ground(x: float, z: float) -> float:
	return land.h(x, z)


static func flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
