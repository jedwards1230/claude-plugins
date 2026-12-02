---
description: "Review a continuation bridge that can hang"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Review this continuation bridge, I think it hangs sometimes:

```swift
func connect() async throws -> Session {
    try await withCheckedThrowingContinuation { cont in
        client.connect { result in
            if case .success(let s) = result { cont.resume(returning: s) }
        }
    }
}
```
