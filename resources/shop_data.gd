class_name ShopData
extends Resource
## A shop or market stall. Which tabs it shows depends on what it does.

@export var id: StringName
@export var display_name: String
@export var owner_name: String
@export var greeting: String
## Items for sale.
@export var stock: Array[ShopEntry] = []
## Buys any non-protected fish at market price (the fish market).
@export var buys_fish: bool = false
## Non-fish items this shop buys: item id -> price.
@export var buy_prices: Dictionary = {}
## Posts daily orders (Aling Rosa).
@export var has_orders: bool = false
## Recipes this shop can craft for you.
@export var recipes: Array[RecipeData] = []
