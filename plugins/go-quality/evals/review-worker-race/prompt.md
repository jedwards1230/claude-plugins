---
description: "Review a goroutine fan-out with a data race"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Can you look this over before I merge? Something feels off with the fan-out.

```go
func process(items []string) map[string]int {
	results := map[string]int{}
	var wg sync.WaitGroup
	for _, it := range items {
		wg.Add(1)
		go func() {
			results[it] = len(it)
			wg.Done()
		}()
	}
	wg.Wait()
	return results
}
```
