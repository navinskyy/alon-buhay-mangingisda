extends Node
## Owns the player's money. Phase 1 holds only the wallet; market prices,
## transactions and shops arrive in Phase 3.

signal money_changed(new_amount: int, delta: int)

const STARTING_MONEY: int = 100

var wallet: Wallet = Wallet.new(STARTING_MONEY)


func _ready() -> void:
	wallet.changed.connect(_on_wallet_changed)


func get_money() -> int:
	return wallet.balance


func reset() -> void:
	wallet.set_balance(STARTING_MONEY)


func earn(amount: int) -> bool:
	return wallet.deposit(amount)


func spend(amount: int) -> bool:
	return wallet.withdraw(amount)


func to_save_data() -> Dictionary:
	return {"money": wallet.balance}


func load_save_data(data: Dictionary) -> void:
	wallet.set_balance(int(data.get("money", STARTING_MONEY)))


func _on_wallet_changed(new_balance: int, delta: int) -> void:
	money_changed.emit(new_balance, delta)
