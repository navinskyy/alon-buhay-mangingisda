extends RefCounted
## Wallet: peso balance rules.


func test_starts_with_given_balance() -> String:
	var wallet := Wallet.new(100)
	return "" if wallet.balance == 100 else "expected 100, got %d" % wallet.balance


func test_negative_start_is_clamped() -> String:
	var wallet := Wallet.new(-5)
	return "" if wallet.balance == 0 else "expected 0, got %d" % wallet.balance


func test_deposit_adds() -> String:
	var wallet := Wallet.new(100)
	if not wallet.deposit(25):
		return "deposit returned false"
	return "" if wallet.balance == 125 else "expected 125, got %d" % wallet.balance


func test_rejects_invalid_amounts() -> String:
	var wallet := Wallet.new(100)
	if wallet.deposit(0) or wallet.deposit(-10) or wallet.withdraw(0) or wallet.withdraw(-3):
		return "zero/negative amounts must be rejected"
	return "" if wallet.balance == 100 else "balance changed to %d" % wallet.balance


func test_withdraw_requires_funds() -> String:
	var wallet := Wallet.new(100)
	if wallet.withdraw(150):
		return "overdraft allowed"
	if not wallet.withdraw(100):
		return "exact withdrawal refused"
	return "" if wallet.balance == 0 else "expected 0, got %d" % wallet.balance


func test_change_signal_reports_delta() -> String:
	var wallet := Wallet.new(10)
	var seen: Array[int] = []
	wallet.changed.connect(func(_balance: int, delta: int) -> void: seen.append(delta))
	wallet.deposit(5)
	wallet.withdraw(3)
	return "" if seen == [5, -3] else "deltas were %s" % [seen]


func test_format_pesos() -> String:
	var cases: Dictionary = {0: "₱0", 100: "₱100", 1500: "₱1,500", 1234567: "₱1,234,567", -2500: "-₱2,500"}
	for amount: int in cases.keys():
		var text: String = Wallet.format_pesos(amount)
		if text != cases[amount]:
			return "%d formatted as %s, expected %s" % [amount, text, cases[amount]]
	return ""
