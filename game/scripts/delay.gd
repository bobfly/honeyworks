class_name Delay
## Waits that belong to a node: `await Delay.on(self, 1.5)`.
## The timer is a child of `node`, so if the node is freed (level change) the timer
## goes with it and the waiting code simply never resumes: no
## "resumed after instance gone" errors and nothing left running in the tree.

static func on(node: Node, seconds: float) -> Signal:
	var t := Timer.new()
	t.one_shot = true
	t.process_callback = Timer.TIMER_PROCESS_IDLE
	t.timeout.connect(t.queue_free)
	node.add_child(t)
	t.start(maxf(seconds, 0.001))
	return t.timeout
