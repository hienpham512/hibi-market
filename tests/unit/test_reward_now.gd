extends "res://tests/test_case.gd"
## Polish-02 #44: the reward card opens at once when a claim is accepted, even while another card is open, and above it.


func test_reward_card_opens_at_once_on_top() -> void:
	var play := GamePlay.new()  # (not in the tree: no game behind it; the card is made and placed at once)
	play._overlay_busy = true  # (another card is open)
	play.hold_overlays(5.0)  # (and an animation asked cards to wait)
	play._reward_card([["coins", "", 25]])
	var cards: Array = play.get_children().filter(func(n: Node) -> bool: return n is TradeCard)
	assert_eq(cards.size(), 1, "the reward card is there at once")
	assert_true(cards.size() == 1 and (cards[0] as TradeCard).layer > 46, "above every other card")
	play.free()
