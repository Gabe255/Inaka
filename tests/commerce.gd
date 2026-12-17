extends Node
const Commerce = preload("res://scripts/world3q/Commerce.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func _ready() -> void:
	var flags := {"unrelated": true}
	check(Commerce.wallet(flags) == 2500, "legacy saves get starter wallet")
	Commerce.buy(flags, "coffee")
	check(Commerce.wallet(flags) == 2380 and Commerce.count(flags, "coffee") == 1, "purchase updates wallet and inventory")
	check(flags.unrelated, "unrelated story data preserved")
	var before := flags.duplicate(true)
	Commerce.buy(flags, "invalid")
	check(flags == before, "invalid item no mutation")
	flags["wallet_yen"] = 0
	before = flags.duplicate(true)
	Commerce.buy(flags, "tea")
	check(flags == before, "insufficient funds no mutation")
	Commerce.consume(flags, "coffee")
	check(Commerce.count(flags, "coffee") == 0 and Commerce.wallet(flags) == 0, "consume does not change wallet")
	flags["wallet_yen"] = 2500
	flags["inventory_items"]["coffee"] = 99
	before = flags.duplicate(true)
	Commerce.buy(flags, "coffee")
	check(flags == before, "full stack no mutation")
	check("corn_soup" in Commerce.stock("vending", "Winter", 12), "winter selection")
	check("sakura" in Commerce.stock("cafe", "Spring", 12), "seasonal cafe stock")
	var restored = JSON.parse_string(JSON.stringify(flags))
	check(Commerce.wallet(restored) == 2500 and Commerce.count(restored, "coffee") == 99, "JSON round trip")
	get_tree().quit(1 if failures else 0)
