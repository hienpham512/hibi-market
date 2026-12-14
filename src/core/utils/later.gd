class_name Later
extends RefCounted
## D561 (the owner's log: "Lambda capture at index 0 was freed"): a one-shot wait that belongs to `owner`. A
## SceneTree timer outlives everything; when its lambda held a node freed meanwhile (a customer who left, or the whole
## game after a reload), the engine raised that error. This Timer is the owner's child: freed with it, it never fires.
##   Later.after(self, 1.5).connect(func() -> void: …)


static func after(owner: Node, seconds: float) -> Signal:
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = maxf(seconds, 0.001)
	t.autostart = true
	t.timeout.connect(t.queue_free)
	owner.add_child(t)
	return t.timeout
