class_name ShopEntry
extends Resource
## One item for sale in a shop.

@export var item_id: StringName
## 0 = use the item's base_price.
@export var price: int = 0
## Reputation level needed before it's offered.
@export var min_level: int = 0
