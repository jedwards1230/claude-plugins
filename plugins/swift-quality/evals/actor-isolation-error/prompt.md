---
description: "Fix a Swift 6 main-actor isolation error"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

I'm getting `Main actor-isolated property 'items' can not be mutated from a nonisolated context` after switching to Swift 6 language mode:

```swift
final class FeedModel: ObservableObject {
    @Published var items: [Item] = []
    func load() {
        Task.detached { self.items = try await API.fetch() }
    }
}
```

How should I fix this?
