class_name QuestObjective
extends Resource
## One step of a quest. Progress counts up to `count`.

enum Kind {
	CATCH,     ## Keep fish (any species, or `target`), optionally in `region` and at least `min_weight` kg.
	SELL,      ## Earn `count` pesos selling anything.
	DELIVER,   ## Bring `count` of item or fish species `target` to the quest giver (taken on turn-in).
	TALK,      ## Talk to NPC `target`.
	RELEASE,   ## Release protected or undersized fish (any, or species `target`).
	DISCOVER,  ## Find discovery `target` (counts if it was already found before the quest).
}

@export var kind: Kind = Kind.CATCH
## Species id, item id, NPC id or discovery id, depending on the kind. Empty = any.
@export var target: StringName = &""
@export var count: int = 1
@export var region: StringName = &""
@export var min_weight: float = 0.0
## Shown in the tracker, e.g. "Catch 3 fish".
@export var text: String = ""
