class_name Wallet
extends RefCounted
## Pure peso balance logic (no nodes), so it can be unit tested and later
## validated on a server. Amounts are whole pesos.

signal changed(new_balance: int, delta: int)

var balance: int = 0


func _init(starting_balance: int = 0) -> void:
	balance = maxi(0, starting_balance)


func can_afford(amount: int) -> bool:
	return amount >= 0 and balance >= amount


## Adds a positive amount. Returns false for invalid amounts.
func deposit(amount: int) -> bool:
	if amount <= 0:
		return false
	balance += amount
	changed.emit(balance, amount)
	return true


## Removes an amount if affordable. Returns false (and changes nothing) otherwise.
func withdraw(amount: int) -> bool:
	if amount <= 0 or not can_afford(amount):
		return false
	balance -= amount
	changed.emit(balance, -amount)
	return true


func set_balance(value: int) -> void:
	var clamped: int = maxi(0, value)
	var delta: int = clamped - balance
	balance = clamped
	changed.emit(balance, delta)


static func format_pesos(amount: int) -> String:
	var digits: String = str(absi(amount))
	var grouped: String = ""
	var count: int = 0
	for i: int in range(digits.length() - 1, -1, -1):
		grouped = digits[i] + grouped
		count += 1
		if count % 3 == 0 and i > 0:
			grouped = "," + grouped
	return ("-" if amount < 0 else "") + "₱" + grouped
