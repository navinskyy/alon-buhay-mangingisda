class_name PhysicsLayers
extends RefCounted
## Bit values for the named 2D physics layers in project.godot.
## Always use these constants instead of raw numbers.

const WORLD: int = 1 << 0        ## Solid obstacles (buildings, trees, map bounds).
const PLAYER: int = 1 << 1       ## The player character.
const WATER: int = 1 << 2        ## Water tiles: block anyone on foot.
const INTERACTABLE: int = 1 << 3 ## Interactable areas.
const BOAT: int = 1 << 4         ## Boats.
const SHORE: int = 1 << 5        ## Land and dock tiles: block boats.
